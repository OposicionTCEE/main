// TCEE: la app propia de la oposición (main/APP.md). Envoltura nativa mínima de macOS: una ventana con las pantallas web de
// main/app/ui, que se leen de la carpeta cada vez que se abre la app (para ver un cambio basta con reabrirla o pulsar ⌘R).
// Se fabrica con scripts/instalar_app.sh: swiftc -parse-as-library (el arranque es el @main del final).
//
// Fase visual: la app lee la carpeta TCEE y nunca escribe en ella. Todo pasa por el esquema tcee:// (un único origen):
//   tcee://tcee/app/<ruta>     → main/app/ui/<ruta>
//   tcee://tcee/datos/<ruta>   → <TCEE>/<ruta>                 (?hasta=N: solo los N primeros bytes;
//                                                               ?opcional=1: si no existe, respuesta vacía 204, no un error)
//   tcee://tcee/lista/<ruta>   → lo que hay en una carpeta de <TCEE>, en JSON: [{"nombre", "carpeta"}]
// La carpeta TCEE la deja el instalador (scripts/instalar_app.sh) en Info.plist, clave TCEERaiz.
import Cocoa
import WebKit

final class Esquema: NSObject, WKURLSchemeHandler {
    let raiz: URL
    let ui: URL

    init(raiz: URL) {
        self.raiz = raiz.standardizedFileURL.resolvingSymlinksInPath()
        self.ui = self.raiz.appendingPathComponent("main/app/ui", isDirectory: true)
    }

    func webView(_ webView: WKWebView, start tarea: WKURLSchemeTask) {
        guard let url = tarea.request.url, let partes = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            responder(tarea, 400, Data("Petición no válida".utf8), "text/plain; charset=utf-8")
            return
        }
        var trozos = partes.path.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        guard !trozos.isEmpty else {
            responder(tarea, 404, Data("Sin ruta".utf8), "text/plain; charset=utf-8")
            return
        }
        let tipo = trozos.removeFirst()
        let resto = trozos.joined(separator: "/")
        switch tipo {
        case "app":
            servirFichero(tarea, base: ui, rel: resto.isEmpty ? "index.html" : resto, hasta: nil, opcional: false)
        case "datos":
            let hasta = partes.queryItems?.first(where: { $0.name == "hasta" })?.value.flatMap { Int($0) }
            let opcional = partes.queryItems?.contains(where: { $0.name == "opcional" }) ?? false
            servirFichero(tarea, base: raiz, rel: resto, hasta: hasta, opcional: opcional)
        case "lista":
            servirLista(tarea, rel: resto)
        default:
            responder(tarea, 404, Data("No existe: \(tipo)".utf8), "text/plain; charset=utf-8")
        }
    }

    func webView(_ webView: WKWebView, stop tarea: WKURLSchemeTask) {}

    /// La ruta pedida, solo si queda dentro de base (ni «..» ni enlaces que lleven fuera)
    private func dentro(_ base: URL, _ rel: String) -> URL? {
        let destino = base.appendingPathComponent(rel).standardizedFileURL.resolvingSymlinksInPath()
        let prefijo = base.path.hasSuffix("/") ? base.path : base.path + "/"
        return (destino.path == base.path || destino.path.hasPrefix(prefijo)) ? destino : nil
    }

    private func servirFichero(_ tarea: WKURLSchemeTask, base: URL, rel: String, hasta: Int?, opcional: Bool) {
        guard let fichero = dentro(base, rel) else {
            responder(tarea, 403, Data("Fuera de la carpeta TCEE".utf8), "text/plain; charset=utf-8")
            return
        }
        var esCarpeta: ObjCBool = false
        guard FileManager.default.fileExists(atPath: fichero.path, isDirectory: &esCarpeta), !esCarpeta.boolValue else {
            if opcional { responder(tarea, 204, Data(), "text/plain; charset=utf-8") }
            else { responder(tarea, 404, Data("No existe".utf8), "text/plain; charset=utf-8") }
            return
        }
        do {
            let datos: Data
            if let n = hasta, n > 0 {
                let manejador = try FileHandle(forReadingFrom: fichero)
                defer { try? manejador.close() }
                datos = manejador.readData(ofLength: n)
            } else {
                datos = try Data(contentsOf: fichero, options: .mappedIfSafe)
            }
            responder(tarea, 200, datos, tipoMime(fichero.pathExtension))
        } catch {
            responder(tarea, 500, Data("\(error.localizedDescription)".utf8), "text/plain; charset=utf-8")
        }
    }

    private func servirLista(_ tarea: WKURLSchemeTask, rel: String) {
        guard let carpeta = dentro(raiz, rel) else {
            responder(tarea, 403, Data("Fuera de la carpeta TCEE".utf8), "text/plain; charset=utf-8")
            return
        }
        let fm = FileManager.default
        guard let nombres = try? fm.contentsOfDirectory(atPath: carpeta.path) else {
            responder(tarea, 404, Data("No existe".utf8), "text/plain; charset=utf-8")
            return
        }
        var lista: [[String: Any]] = []
        for nombre in nombres.sorted() where !nombre.hasPrefix(".") {
            var esCarpeta: ObjCBool = false
            _ = fm.fileExists(atPath: carpeta.appendingPathComponent(nombre).path, isDirectory: &esCarpeta)
            lista.append(["nombre": nombre, "carpeta": esCarpeta.boolValue])
        }
        let json = (try? JSONSerialization.data(withJSONObject: lista)) ?? Data("[]".utf8)
        responder(tarea, 200, json, "application/json; charset=utf-8")
    }

    private func responder(_ tarea: WKURLSchemeTask, _ codigo: Int, _ datos: Data, _ tipo: String) {
        guard let url = tarea.request.url,
              let respuesta = HTTPURLResponse(url: url, statusCode: codigo, httpVersion: "HTTP/1.1",
                                              headerFields: ["Content-Type": tipo,
                                                             "Content-Length": String(datos.count),
                                                             "Cache-Control": "no-store"]) else { return }
        tarea.didReceive(respuesta)
        tarea.didReceive(datos)
        tarea.didFinish()
    }

    private func tipoMime(_ ext: String) -> String {
        switch ext.lowercased() {
        case "html": return "text/html; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "js", "mjs": return "text/javascript; charset=utf-8"
        case "json": return "application/json; charset=utf-8"
        case "svg": return "image/svg+xml"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "pdf": return "application/pdf"
        case "woff2": return "font/woff2"
        default: return "text/plain; charset=utf-8"
        }
    }
}

final class Delegado: NSObject, NSApplicationDelegate, WKNavigationDelegate {
    var ventana: NSWindow!
    var web: WKWebView!
    var esquema: Esquema!   // se guarda aquí para que viva tanto como la app

    func applicationDidFinishLaunching(_ aviso: Notification) {
        let configuracion = WKWebViewConfiguration()
        esquema = Esquema(raiz: Delegado.carpetaTCEE())
        configuracion.setURLSchemeHandler(esquema, forURLScheme: "tcee")
        configuracion.preferences.setValue(true, forKey: "developerExtrasEnabled")   // inspector: clic derecho › Inspeccionar

        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1280, height: 820), configuration: configuracion)
        web.navigationDelegate = self
        web.setValue(false, forKey: "drawsBackground")   // sin destello blanco al abrir en modo oscuro
        if #available(macOS 13.3, *) { web.isInspectable = true }

        ventana = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 820),
                           styleMask: [.titled, .closable, .miniaturizable, .resizable],
                           backing: .buffered, defer: false)
        ventana.isReleasedWhenClosed = false   // la ventana la guarda esta clase: sin esto, cerrarla la liberaría dos veces
        ventana.title = "TCEE"
        ventana.titleVisibility = .hidden
        ventana.titlebarAppearsTransparent = true
        // la franja de arriba (la de los botones de la ventana) con el mismo color que el papel de la app
        ventana.backgroundColor = NSColor(name: nil) { apariencia in
            apariencia.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(srgbRed: 0.098, green: 0.098, blue: 0.106, alpha: 1)
                : NSColor(srgbRed: 0.984, green: 0.984, blue: 0.980, alpha: 1)
        }
        ventana.minSize = NSSize(width: 880, height: 560)
        ventana.contentView = web
        if !ventana.setFrameUsingName("TCEE.ventana") { ventana.center() }
        _ = ventana.setFrameAutosaveName("TCEE.ventana")
        ventana.makeKeyAndOrderFront(nil)

        NSApp.mainMenu = Delegado.menu()
        if let inicio = URL(string: "tcee://tcee/app/index.html") { web.load(URLRequest(url: inicio)) }
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    /// Carpeta TCEE: la que dejó el instalador; si no hay, ~/TCEE
    static func carpetaTCEE() -> URL {
        if let ruta = Bundle.main.object(forInfoDictionaryKey: "TCEERaiz") as? String, !ruta.isEmpty {
            return URL(fileURLWithPath: ruta, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("TCEE", isDirectory: true)
    }

    @objc func recargar(_ emisor: Any?) { web.reloadFromOrigin() }

    // Los enlaces a internet se abren en el navegador, nunca dentro de la app
    func webView(_ webView: WKWebView, decidePolicyFor accion: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = accion.request.url, let protocolo = url.scheme, protocolo == "http" || protocolo == "https" {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    static func menu() -> NSMenu {
        let principal = NSMenu()
        func submenu(_ titulo: String, _ elementos: [NSMenuItem]) {
            let contenedor = NSMenuItem()
            let menu = NSMenu(title: titulo)
            for elemento in elementos { menu.addItem(elemento) }
            contenedor.submenu = menu
            principal.addItem(contenedor)
        }
        func elemento(_ titulo: String, _ accion: Selector?, _ tecla: String,
                      _ modificadores: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let e = NSMenuItem(title: titulo, action: accion, keyEquivalent: tecla)
            e.keyEquivalentModifierMask = modificadores
            return e
        }
        submenu("TCEE", [
            elemento("Acerca de TCEE", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""),
            NSMenuItem.separator(),
            elemento("Ocultar TCEE", #selector(NSApplication.hide(_:)), "h"),
            elemento("Ocultar las demás", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            NSMenuItem.separator(),
            elemento("Salir de TCEE", #selector(NSApplication.terminate(_:)), "q"),
        ])
        submenu("Edición", [
            elemento("Deshacer", Selector(("undo:")), "z"),
            elemento("Rehacer", Selector(("redo:")), "z", [.command, .shift]),
            NSMenuItem.separator(),
            elemento("Cortar", #selector(NSText.cut(_:)), "x"),
            elemento("Copiar", #selector(NSText.copy(_:)), "c"),
            elemento("Pegar", #selector(NSText.paste(_:)), "v"),
            elemento("Seleccionar todo", #selector(NSText.selectAll(_:)), "a"),
        ])
        submenu("Visualización", [
            elemento("Recargar", #selector(Delegado.recargar(_:)), "r"),
            elemento("Pantalla completa", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ])
        submenu("Ventana", [
            elemento("Minimizar", #selector(NSWindow.performMiniaturize(_:)), "m"),
            elemento("Cerrar", #selector(NSWindow.performClose(_:)), "w"),
        ])
        return principal
    }
}

// Arranque. Todo corre en el hilo principal (@MainActor), como pide AppKit. NSApplication guarda el delegado sin retenerlo:
// withExtendedLifetime lo mantiene vivo mientras la app esté abierta.
@main
enum Arranque {
    @MainActor static func main() {
        let aplicacion = NSApplication.shared
        let delegado = Delegado()
        aplicacion.delegate = delegado
        aplicacion.setActivationPolicy(.regular)
        withExtendedLifetime(delegado) { aplicacion.run() }
    }
}
