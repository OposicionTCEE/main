// TCEE: la app propia de la oposición (main/APP.md). Envoltura nativa mínima de macOS: una ventana con las pantallas web de
// main/app/ui, que se leen de la carpeta cada vez que se abre la app (para ver un cambio basta con reabrirla o pulsar ⌘R).
// Se fabrica con scripts/instalar_app.sh: swiftc -parse-as-library (el arranque es el @main del final).
//
// La app lee la carpeta TCEE y nunca escribe en ella. Todo pasa por el esquema tcee:// (un único origen):
//   tcee://tcee/app/<ruta>      → main/app/ui/<ruta>
//   tcee://tcee/datos/<ruta>    → <TCEE>/<ruta>                 (?hasta=N: solo los N primeros bytes;
//                                                                ?opcional=1: si no existe, respuesta vacía 204, no un error;
//                                                                con la cabecera Range, solo ese trozo: audios de las clases)
//   tcee://tcee/lista/<ruta>    → lo que hay en una carpeta de <TCEE>, en JSON: [{"nombre", "carpeta", "modificado", "tamano"}]
//   tcee://tcee/audio/<fichero> → un audio de los cantes, de su carpeta (la misma que usa el panel: carpetaAudio), por trozos
//                                 (cabecera Range) para poder escucharlo y saltar; 503 si iCloud aún lo está bajando
// La carpeta TCEE la deja el instalador (scripts/instalar_app.sh) en Info.plist, clave TCEERaiz.
//
// Puente con la página (clase Puente, main/APP.md §13): la página manda {op, id, …} por window.webkit.messageHandlers.tcee y
// la envoltura contesta con window.Nativo.respuesta({id, ok, …}). Sirve para el Calendario del Mac (EventKit, clase
// CalendarioMac): publicar el plan de estudio en un calendario «TCEE» de iCloud, leer las citas de los demás calendarios y
// decir qué calendarios hay. Es lo único que escribe la app, y solo en ese calendario suyo.
// Desde la 0.3: la orden Visualización › Mostrar u ocultar el menú lateral (⌥S) y el panel de abrir de macOS para los
// <input type="file"> de la página (la app solo lee lo elegido).
// Desde la 0.4 (clase GitMac, main/APP.md §15): git del Mac para leer el estado de los repositorios, comprobar GitHub y el historial
// de un tema, y «Sincronizar», que ejecuta el mismo script que la tarea de VS Code (scripts/sincronizar_todo.sh): lo único que
// escribe en la carpeta TCEE, y solo cuando el usuario lo pide. Y TCEE › Ajustes… (⌘,).
import Cocoa
import WebKit
import EventKit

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
        case "audio":
            servirAudio(tarea, nombre: resto)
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
        if hasta == nil, let rango = tarea.request.value(forHTTPHeaderField: "Range"), rango.hasPrefix("bytes=") {
            servirTrozo(tarea, fichero, tipoMime(fichero.pathExtension))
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
            let ruta = carpeta.appendingPathComponent(nombre).path
            var esCarpeta: ObjCBool = false
            _ = fm.fileExists(atPath: ruta, isDirectory: &esCarpeta)
            var entrada: [String: Any] = ["nombre": nombre, "carpeta": esCarpeta.boolValue]
            // fecha de la última modificación (milisegundos, como en JavaScript) y tamaño: la app no relee lo que no ha cambiado
            if let atributos = try? fm.attributesOfItem(atPath: ruta) {
                if let fecha = atributos[.modificationDate] as? Date { entrada["modificado"] = (fecha.timeIntervalSince1970 * 1000).rounded() }
                if let tamano = atributos[.size] as? NSNumber { entrada["tamano"] = tamano.int64Value }
            }
            lista.append(entrada)
        }
        let json = (try? JSONSerialization.data(withJSONObject: lista)) ?? Data("[]".utf8)
        responder(tarea, 200, json, "application/json; charset=utf-8")
    }

    /// Carpeta de los audios del cante, la misma que usa el panel (extension/cante.js, carpetaAudio): la que diga
    /// ~/.tcee_carpeta_cantes si existe; si no, «OPO - TCEE/Cantes» en iCloud Drive; si no, <TCEE>/.cantes-audio
    private func carpetaAudio() -> URL {
        let casa = FileManager.default.homeDirectoryForCurrentUser
        let conf = casa.appendingPathComponent(".tcee_carpeta_cantes")
        if let texto = try? String(contentsOf: conf, encoding: .utf8) {
            var ruta = texto.trimmingCharacters(in: .whitespacesAndNewlines)
            if ruta.hasPrefix("~") { ruta = casa.path + String(ruta.dropFirst()) }
            if !ruta.isEmpty { return URL(fileURLWithPath: ruta, isDirectory: true) }
        }
        let icloud = casa.appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs/OPO - TCEE", isDirectory: true)
        if FileManager.default.fileExists(atPath: icloud.path) { return icloud.appendingPathComponent("Cantes", isDirectory: true) }
        return raiz.appendingPathComponent(".cantes-audio", isDirectory: true)
    }

    /// Un audio del cante, entero o el trozo que pida la cabecera Range («bytes=inicio-fin», «bytes=inicio-» o «bytes=-últimos»)
    private func servirAudio(_ tarea: WKURLSchemeTask, nombre: String) {
        let tipos = ["m4a": "audio/mp4", "mp4": "audio/mp4", "mp3": "audio/mpeg", "wav": "audio/wav", "aac": "audio/aac",
                     "opus": "audio/ogg", "ogg": "audio/ogg", "caf": "audio/x-caf"]
        let ext = (nombre as NSString).pathExtension.lowercased()
        guard !nombre.isEmpty, !nombre.contains("/"), !nombre.hasPrefix("."), let tipo = tipos[ext] else {
            responder(tarea, 403, Data("No es un audio del cante".utf8), "text/plain; charset=utf-8")
            return
        }
        let fm = FileManager.default
        let carpeta = carpetaAudio()
        let fichero = carpeta.appendingPathComponent(nombre)
        // iCloud Drive puede tenerlo solo en la nube: se le pide que lo baje y la página vuelve a probar al rato
        let marcador = carpeta.appendingPathComponent("." + nombre + ".icloud")
        var enLaNube = !fm.fileExists(atPath: fichero.path) && fm.fileExists(atPath: marcador.path)
        if !enLaNube, let valores = try? fichero.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]),
           let estado = valores.ubiquitousItemDownloadingStatus, estado == .notDownloaded {
            enLaNube = true
        }
        if enLaNube {
            try? fm.startDownloadingUbiquitousItem(at: fichero)
            responder(tarea, 503, Data("Bajando el audio de iCloud".utf8), "text/plain; charset=utf-8")
            return
        }
        guard fm.fileExists(atPath: fichero.path) else {
            responder(tarea, 404, Data("No está el audio".utf8), "text/plain; charset=utf-8")
            return
        }
        servirTrozo(tarea, fichero, tipo)
    }

    /// Un fichero entero o, si la petición trae la cabecera Range («bytes=inicio-fin», «bytes=inicio-» o «bytes=-últimos»),
    /// solo ese trozo (206 con Content-Range): es como pide el audio y el vídeo el reproductor de WebKit
    private func servirTrozo(_ tarea: WKURLSchemeTask, _ fichero: URL, _ tipo: String) {
        guard let atributos = try? FileManager.default.attributesOfItem(atPath: fichero.path),
              let numero = atributos[.size] as? NSNumber else {
            responder(tarea, 404, Data("No existe".utf8), "text/plain; charset=utf-8")
            return
        }
        let tamano = numero.int64Value
        var inicio: Int64 = 0
        var fin: Int64 = tamano - 1
        var parcial = false
        if let rango = tarea.request.value(forHTTPHeaderField: "Range"), rango.hasPrefix("bytes=") {
            let partes = rango.dropFirst(6).split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
                .map { String($0).trimmingCharacters(in: .whitespaces) }
            if partes.count == 2 {
                if partes[0].isEmpty, let ultimos = Int64(partes[1]) {
                    inicio = max(0, tamano - ultimos)
                    parcial = true
                } else if let a = Int64(partes[0]) {
                    inicio = a
                    if let b = Int64(partes[1]) { fin = min(b, tamano - 1) }
                    parcial = true
                }
            }
        }
        if tamano <= 0 || inicio > fin || inicio >= tamano {
            responder(tarea, 416, Data(), "text/plain; charset=utf-8", ["Content-Range": "bytes */\(tamano)"])
            return
        }
        do {
            let manejador = try FileHandle(forReadingFrom: fichero)
            defer { try? manejador.close() }
            try manejador.seek(toOffset: UInt64(inicio))
            let datos = manejador.readData(ofLength: Int(fin - inicio + 1))
            var extra = ["Accept-Ranges": "bytes"]
            if parcial { extra["Content-Range"] = "bytes \(inicio)-\(inicio + Int64(datos.count) - 1)/\(tamano)" }
            responder(tarea, parcial ? 206 : 200, datos, tipo, extra)
        } catch {
            responder(tarea, 500, Data("\(error.localizedDescription)".utf8), "text/plain; charset=utf-8")
        }
    }

    private func responder(_ tarea: WKURLSchemeTask, _ codigo: Int, _ datos: Data, _ tipo: String, _ extra: [String: String] = [:]) {
        var cabeceras = ["Content-Type": tipo, "Content-Length": String(datos.count), "Cache-Control": "no-store"]
        for (clave, valor) in extra { cabeceras[clave] = valor }
        guard let url = tarea.request.url,
              let respuesta = HTTPURLResponse(url: url, statusCode: codigo, httpVersion: "HTTP/1.1", headerFields: cabeceras) else { return }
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
        case "m4a", "mp4": return "audio/mp4"
        case "mp3": return "audio/mpeg"
        case "wav": return "audio/wav"
        case "opus", "ogg": return "audio/ogg"
        default: return "text/plain; charset=utf-8"
        }
    }
}

/// El Calendario del Mac (EventKit): el permiso, el calendario «TCEE» con el plan de estudio y las citas de los demás calendarios.
/// Los eventos de la app llevan la dirección tcee://calendario/<día> (y una frase fija en las notas): solo esos se cambian o se borran.
final class CalendarioMac {
    private var almacen = EKEventStore()
    private let claveCalendario = "TCEE.calendario"
    private let firmaNotas = "Lo pone al día la app TCEE"
    private let formatoDia: DateFormatter
    private let formatoHora: DateFormatter

    init() {
        let d = DateFormatter()
        d.locale = Locale(identifier: "en_US_POSIX")
        d.calendar = Calendar(identifier: .gregorian)
        d.dateFormat = "yyyy-MM-dd"
        formatoDia = d
        let h = DateFormatter()
        h.locale = Locale(identifier: "en_US_POSIX")
        h.dateFormat = "HH:mm"
        formatoHora = h
    }

    /// 'sin-pedir' | 'concedido' | 'denegado' | 'restringido' | 'solo-escritura'
    /// (3 es «authorized» hasta macOS 13 y «fullAccess» desde macOS 14: los dos valen)
    func permiso() -> String {
        switch EKEventStore.authorizationStatus(for: .event).rawValue {
        case 0: return "sin-pedir"
        case 1: return "restringido"
        case 3: return "concedido"
        case 4: return "solo-escritura"
        default: return "denegado"
        }
    }

    func estado() -> [String: Any] {
        var r: [String: Any] = ["ok": true, "permiso": permiso()]
        if permiso() == "concedido", let cal = buscarCalendario(nombre: "TCEE") { r["calendario"] = describir(cal) }
        return r
    }

    /// Pide permiso (el Mac enseña su aviso la primera vez). listo se llama en cualquier hilo: quien lo usa vuelve al principal
    func pedirPermiso(_ listo: @escaping () -> Void) {
        if #available(macOS 14.0, *) {
            almacen.requestFullAccessToEvents { _, _ in listo() }
        } else {
            almacen.requestAccess(to: .event) { _, _ in listo() }
        }
    }

    /// Tras dar el permiso, un almacén nuevo ve ya los calendarios
    func renovar() { almacen = EKEventStore() }

    private func describir(_ cal: EKCalendar) -> [String: Any] {
        return ["id": cal.calendarIdentifier, "titulo": cal.title, "fuente": cal.source?.title ?? ""]
    }

    /// El calendario de la app: el que se guardó; si no, uno que se llame así y se pueda cambiar (mejor el de iCloud)
    private func buscarCalendario(nombre: String) -> EKCalendar? {
        if let id = UserDefaults.standard.string(forKey: claveCalendario), let cal = almacen.calendar(withIdentifier: id) {
            return cal
        }
        let candidatos = almacen.calendars(for: .event).filter { $0.title == nombre && $0.allowsContentModifications }
        let elegido = candidatos.first(where: { $0.source?.sourceType == .calDAV }) ?? candidatos.first
        if let cal = elegido { UserDefaults.standard.set(cal.calendarIdentifier, forKey: claveCalendario) }
        return elegido
    }

    /// Uno nuevo, en la cuenta de iCloud si la hay (si no, en la de los eventos nuevos o en la local)
    private func crearCalendario(nombre: String) throws -> EKCalendar {
        let fuentes = almacen.sources
        let icloud = fuentes.first(where: { $0.sourceType == .calDAV && $0.title.lowercased().contains("icloud") })
        guard let fuente = icloud ?? almacen.defaultCalendarForNewEvents?.source ?? fuentes.first(where: { $0.sourceType == .local }) else {
            throw NSError(domain: "TCEE", code: 1, userInfo: [NSLocalizedDescriptionKey: "No hay ninguna cuenta de calendarios en este Mac."])
        }
        let cal = EKCalendar(for: .event, eventStore: almacen)
        cal.title = nombre
        cal.source = fuente
        cal.cgColor = NSColor(srgbRed: 0.69, green: 0.07, blue: 0.24, alpha: 1).cgColor   // carmesí, como los títulos del editor
        try almacen.saveCalendar(cal, commit: true)
        UserDefaults.standard.set(cal.calendarIdentifier, forKey: claveCalendario)
        return cal
    }

    private func dia(_ texto: String?) -> Date? {
        guard let t = texto else { return nil }
        formatoDia.timeZone = TimeZone.current
        return formatoDia.date(from: t)
    }

    /// Deja en el calendario «TCEE», entre desde y hasta (días AAAA-MM-DD), los eventos de día entero que manda la página
    /// ({dia, titulo, notas}): crea los que faltan, cambia los distintos y borra los de la app que ya no tocan. Lo demás no se toca.
    func publicar(_ cuerpo: [String: Any]) -> [String: Any] {
        guard permiso() == "concedido" else {
            return ["ok": false, "codigo": "permiso", "error": "Sin permiso para el Calendario del Mac."]
        }
        let nombre = (cuerpo["nombre"] as? String) ?? "TCEE"
        guard let desde = dia(cuerpo["desde"] as? String), let ultimo = dia(cuerpo["hasta"] as? String),
              let hasta = Calendar.current.date(byAdding: .day, value: 1, to: ultimo) else {
            return ["ok": false, "error": "Faltan las fechas."]
        }
        let eventos = (cuerpo["eventos"] as? [[String: Any]]) ?? []
        do {
            let cal: EKCalendar
            if let existente = buscarCalendario(nombre: nombre) { cal = existente } else { cal = try crearCalendario(nombre: nombre) }
            formatoDia.timeZone = TimeZone.current
            let predicado = almacen.predicateForEvents(withStart: desde, end: hasta, calendars: [cal])
            var existentes: [String: EKEvent] = [:]
            var sobran: [EKEvent] = []
            for ev in almacen.events(matching: predicado) {
                let deLaApp = ev.url?.scheme == "tcee" || (ev.notes ?? "").contains(firmaNotas)
                guard deLaApp, let inicio = ev.startDate else { continue }
                let clave = ev.url?.scheme == "tcee" ? (ev.url?.lastPathComponent ?? "") : formatoDia.string(from: inicio)
                if existentes[clave] == nil { existentes[clave] = ev } else { sobran.append(ev) }
            }
            var creados = 0
            var cambiados = 0
            var borrados = 0
            var vistos = Set<String>()
            for e in eventos {
                guard let clave = e["dia"] as? String, let inicio = dia(clave) else { continue }
                let titulo = (e["titulo"] as? String) ?? ""
                let notas = (e["notas"] as? String) ?? ""
                vistos.insert(clave)
                if let ev = existentes[clave] {
                    let igual = (ev.title ?? "") == titulo && (ev.notes ?? "") == notas && ev.isAllDay && ev.url?.scheme == "tcee"
                    if !igual {
                        ev.title = titulo
                        ev.notes = notas
                        ev.isAllDay = true
                        ev.startDate = inicio
                        ev.endDate = inicio
                        ev.url = URL(string: "tcee://calendario/\(clave)")
                        try almacen.save(ev, span: .thisEvent, commit: false)
                        cambiados += 1
                    }
                } else {
                    let ev = EKEvent(eventStore: almacen)
                    ev.calendar = cal
                    ev.title = titulo
                    ev.notes = notas
                    ev.isAllDay = true
                    ev.startDate = inicio
                    ev.endDate = inicio
                    ev.url = URL(string: "tcee://calendario/\(clave)")
                    try almacen.save(ev, span: .thisEvent, commit: false)
                    creados += 1
                }
            }
            for (clave, ev) in existentes where !vistos.contains(clave) {
                try almacen.remove(ev, span: .thisEvent, commit: false)
                borrados += 1
            }
            for ev in sobran {
                try almacen.remove(ev, span: .thisEvent, commit: false)
                borrados += 1
            }
            try almacen.commit()
            return ["ok": true, "creados": creados, "cambiados": cambiados, "borrados": borrados, "calendario": describir(cal)]
        } catch {
            almacen.reset()
            return ["ok": false, "error": error.localizedDescription]
        }
    }

    /// Los calendarios de eventos del Mac, para elegir cuáles se ven en la app: [{id, titulo, fuente, color, propio}]
    func calendarios() -> [String: Any] {
        guard permiso() == "concedido" else {
            return ["ok": false, "codigo": "permiso", "error": "Sin permiso para el Calendario del Mac."]
        }
        let propio = buscarCalendario(nombre: "TCEE")?.calendarIdentifier
        var lista: [[String: Any]] = []
        for cal in almacen.calendars(for: .event) {
            let entrada: [String: Any] = [
                "id": cal.calendarIdentifier,
                "titulo": cal.title,
                "fuente": cal.source?.title ?? "",
                "color": hex(cal.cgColor),
                "propio": cal.calendarIdentifier == propio,
            ]
            lista.append(entrada)
        }
        return ["ok": true, "calendarios": lista]
    }

    /// Las citas de los demás calendarios entre desde y hasta (días AAAA-MM-DD), sin las canceladas
    func citas(_ cuerpo: [String: Any]) -> [String: Any] {
        guard permiso() == "concedido" else {
            return ["ok": false, "codigo": "permiso", "error": "Sin permiso para el Calendario del Mac."]
        }
        guard let desde = dia(cuerpo["desde"] as? String), let ultimo = dia(cuerpo["hasta"] as? String),
              let hasta = Calendar.current.date(byAdding: .day, value: 1, to: ultimo) else {
            return ["ok": false, "error": "Faltan las fechas."]
        }
        let propio = buscarCalendario(nombre: "TCEE")?.calendarIdentifier
        let otros = almacen.calendars(for: .event).filter { $0.calendarIdentifier != propio }
        var lista: [[String: Any]] = []
        if !otros.isEmpty {
            formatoDia.timeZone = TimeZone.current
            formatoHora.timeZone = TimeZone.current
            let predicado = almacen.predicateForEvents(withStart: desde, end: hasta, calendars: otros)
            for ev in almacen.events(matching: predicado) {
                guard ev.status != .canceled, let inicio = ev.startDate, let fin = ev.endDate else { continue }
                let ultimoInstante = fin > inicio ? fin.addingTimeInterval(-1) : inicio
                lista.append([
                    "titulo": ev.title ?? "",
                    "dia": formatoDia.string(from: inicio),
                    "diaFin": formatoDia.string(from: ultimoInstante),
                    "hora": ev.isAllDay ? "" : formatoHora.string(from: inicio),
                    "horaFin": ev.isAllDay ? "" : formatoHora.string(from: fin),
                    "todoElDia": ev.isAllDay,
                    "calendario": ev.calendar?.title ?? "",
                    "calendarioId": ev.calendar?.calendarIdentifier ?? "",
                    "color": hex(ev.calendar?.cgColor),
                ])
                if lista.count >= 3000 { break }
            }
        }
        return ["ok": true, "citas": lista]
    }

    private func hex(_ color: CGColor?) -> String {
        guard let c = color, let n = NSColor(cgColor: c)?.usingColorSpace(.sRGB) else { return "" }
        let canal = { (x: CGFloat) -> Int in max(0, min(255, Int((x * 255).rounded()))) }
        return String(format: "#%02X%02X%02X", canal(n.redComponent), canal(n.greenComponent), canal(n.blueComponent))
    }
}

/// git del Mac (main/APP.md §15). Lee (estado de cada repositorio, GitHub, historial y versiones de un tema) y, solo cuando el
/// usuario pulsa «Sincronizar», ejecuta scripts/sincronizar_todo.sh, el mismo de la tarea de VS Code, que guarda, baja y sube
/// cumpliendo las reglas de la autoría (main/AUTORIA.md). Nunca pide contraseñas: usa las del llavero del Mac y, si faltan, falla.
final class GitMac {
    let raiz: URL
    static let repositorios = ["main", "temario", "progreso", "test", "idiomas"]

    init(raiz: URL) { self.raiz = raiz }

    struct Resultado {
        let codigo: Int32
        let salida: String
        let error: String
    }

    /// Ejecuta un programa (git, por defecto) en una carpeta y espera a que acabe (como mucho «espera» segundos).
    /// La salida de errores va a un fichero temporal: leerla a la vez que la normal pediría dos hilos.
    func ejecutar(_ argumentos: [String], en carpeta: URL, espera: TimeInterval = 30, programa: String = "/usr/bin/git") -> Resultado {
        let proceso = Process()
        proceso.executableURL = URL(fileURLWithPath: programa)
        proceso.arguments = argumentos
        proceso.currentDirectoryURL = carpeta
        var entorno = ProcessInfo.processInfo.environment
        entorno["GIT_TERMINAL_PROMPT"] = "0"   // sin contraseña guardada, falla en vez de quedarse esperando
        entorno["GIT_OPTIONAL_LOCKS"] = "0"    // git status sin tocar el índice (no choca con VS Code ni con la autoría)
        entorno["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"   // como en la Terminal
        proceso.environment = entorno
        let tubo = Pipe()
        proceso.standardOutput = tubo
        proceso.standardInput = FileHandle.nullDevice
        let ficheroError = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tcee-git-\(UUID().uuidString).txt")
        FileManager.default.createFile(atPath: ficheroError.path, contents: nil)
        let manejadorError = FileHandle(forWritingAtPath: ficheroError.path)
        if let m = manejadorError { proceso.standardError = m }
        defer {
            try? manejadorError?.close()
            try? FileManager.default.removeItem(at: ficheroError)
        }
        do {
            try proceso.run()
        } catch let fallo {
            return Resultado(codigo: -1, salida: "", error: "No se pudo ejecutar \(programa): \(fallo.localizedDescription)")
        }
        let reloj = DispatchWorkItem { if proceso.isRunning { proceso.terminate() } }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + espera, execute: reloj)
        let datos = tubo.fileHandleForReading.readDataToEndOfFile()
        proceso.waitUntilExit()
        reloj.cancel()
        let textoError = (try? String(contentsOf: ficheroError, encoding: .utf8)) ?? ""
        return Resultado(codigo: proceso.terminationStatus, salida: String(decoding: datos, as: UTF8.self), error: textoError)
    }

    private func carpeta(_ nombre: String) -> URL { raiz.appendingPathComponent(nombre, isDirectory: true) }
    private func esRepositorio(_ nombre: String) -> Bool {
        FileManager.default.fileExists(atPath: carpeta(nombre).appendingPathComponent(".git").path)
    }

    /// Estado local de cada repositorio, sin red: rama, lo que hay por subir y por bajar (según lo último que se bajó) y lo
    /// pendiente de guardar. Un solo «git status --porcelain=v2 --branch» por repositorio.
    func estado() -> [String: Any] {
        var repos: [[String: Any]] = []
        for nombre in GitMac.repositorios {
            var r: [String: Any] = ["nombre": nombre, "existe": esRepositorio(nombre)]
            if esRepositorio(nombre) {
                let st = ejecutar(["status", "--porcelain=v2", "--branch"], en: carpeta(nombre), espera: 20)
                var pendientes = 0
                for linea in st.salida.split(separator: "\n") {
                    if linea.hasPrefix("# branch.head ") { r["rama"] = String(linea.dropFirst(14)) }
                    else if linea.hasPrefix("# branch.oid ") { r["cabeza"] = String(linea.dropFirst(13)) }
                    else if linea.hasPrefix("# branch.upstream ") { r["arriba"] = String(linea.dropFirst(18)) }
                    else if linea.hasPrefix("# branch.ab ") {
                        let partes = linea.dropFirst(12).split(separator: " ")
                        if partes.count == 2 {
                            r["porSubir"] = Int(partes[0].dropFirst()) ?? 0
                            r["porBajar"] = Int(partes[1].dropFirst()) ?? 0
                        }
                    } else if !linea.hasPrefix("#") && !linea.isEmpty { pendientes += 1 }
                }
                r["sinGuardar"] = pendientes
                if st.codigo != 0 { r["error"] = st.error.trimmingCharacters(in: .whitespacesAndNewlines) }
                let url = ejecutar(["remote", "get-url", "origin"], en: carpeta(nombre), espera: 10)
                r["url"] = url.salida.trimmingCharacters(in: .whitespacesAndNewlines)
                let ultimo = ejecutar(["log", "-1", "--format=%ct"], en: carpeta(nombre), espera: 10)
                r["ultimo"] = Int(ultimo.salida.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
            }
            repos.append(r)
        }
        let usuario = ejecutar(["config", "--global", "user.name"], en: raiz, espera: 10).salida.trimmingCharacters(in: .whitespacesAndNewlines)
        return ["ok": true, "repos": repos, "usuario": usuario]
    }

    /// GitHub, sin bajar nada: lo que tiene cada repositorio allí (git ls-remote) frente a lo de este Mac, los cinco a la vez.
    /// porSubir: guardados de aquí que GitHub no tiene (-1: no se sabe); porBajar: GitHub tiene algo que aquí no está.
    func remoto() -> [String: Any] {
        let nombres = GitMac.repositorios.filter { esRepositorio($0) }
        let caja = Caja(nombres.count)
        DispatchQueue.concurrentPerform(iterations: nombres.count) { k in
            let r = self.remotoDe(nombres[k])
            caja.poner(k, r)
        }
        return ["ok": true, "repos": caja.todos()]
    }

    /// Resultados de varios hilos, cada uno en su casilla
    final class Caja {
        private var casillas: [[String: Any]]
        private let cerrojo = NSLock()
        init(_ n: Int) { casillas = Array(repeating: [:], count: n) }
        func poner(_ k: Int, _ r: [String: Any]) { cerrojo.lock(); casillas[k] = r; cerrojo.unlock() }
        func todos() -> [[String: Any]] { cerrojo.lock(); defer { cerrojo.unlock() }; return casillas }
    }

    private func contar(_ argumentos: [String], _ nombre: String) -> Int {
        Int(ejecutar(argumentos, en: carpeta(nombre), espera: 20).salida.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    private func remotoDe(_ nombre: String) -> [String: Any] {
        var r: [String: Any] = ["nombre": nombre]
        let rama = ejecutar(["rev-parse", "--abbrev-ref", "HEAD"], en: carpeta(nombre), espera: 10).salida.trimmingCharacters(in: .whitespacesAndNewlines)
        let lr = ejecutar(["ls-remote", "origin", "refs/heads/\(rama.isEmpty || rama == "HEAD" ? "main" : rama)"], en: carpeta(nombre), espera: 25)
        if lr.codigo != 0 {
            r["conectado"] = false
            r["error"] = lr.error.trimmingCharacters(in: .whitespacesAndNewlines)
            return r
        }
        r["conectado"] = true
        let sha = String(lr.salida.split(separator: "\t").first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let cabeza = ejecutar(["rev-parse", "HEAD"], en: carpeta(nombre), espera: 10).salida.trimmingCharacters(in: .whitespacesAndNewlines)
        r["remoto"] = sha
        if sha.isEmpty {
            r["porBajar"] = false
            r["porSubir"] = contar(["rev-list", "--count", "HEAD"], nombre)
        } else if sha == cabeza {
            r["porBajar"] = false
            r["porSubir"] = 0
        } else if ejecutar(["merge-base", "--is-ancestor", sha, "HEAD"], en: carpeta(nombre), espera: 20).codigo == 0 {
            r["porBajar"] = false
            r["porSubir"] = contar(["rev-list", "--count", "\(sha)..HEAD"], nombre)
        } else {
            r["porBajar"] = true
            let conocido = ejecutar(["cat-file", "-e", "\(sha)^{commit}"], en: carpeta(nombre), espera: 10).codigo == 0
            r["porSubir"] = conocido ? contar(["rev-list", "--count", "\(sha)..HEAD"], nombre) : -1
        }
        return r
    }

    /// Carpeta de un tema dentro del temario (Ejercicio-3/Parte-A/3.A.13) y su main.tex: nada más se deja pedir
    private func carpetaTema(_ ruta: String?) -> String? {
        guard let r = ruta, r.range(of: "^Ejercicio-[34]/Parte-[AB]/[34]\\.[AB]\\.[0-9]+$", options: .regularExpression) != nil else { return nil }
        return r
    }
    private func rutaTema(_ ruta: String?) -> String? {
        guard let r = ruta, r.range(of: "^Ejercicio-[34]/Parte-[AB]/[34]\\.[AB]\\.[0-9]+/main\\.tex$", options: .regularExpression) != nil else { return nil }
        return r
    }
    private func esHuella(_ x: String?) -> Bool {
        guard let h = x else { return false }
        return h.range(of: "^[0-9a-f]{7,40}$", options: .regularExpression) != nil
    }

    /// Historial de un tema (su carpeta: el texto y las figuras): cada guardado con su autor, fecha, mensaje y, por fichero,
    /// las líneas añadidas y quitadas; los más recientes primero
    func historial(_ cuerpo: [String: Any]) -> [String: Any] {
        guard let ruta = carpetaTema(cuerpo["carpeta"] as? String) else { return ["ok": false, "codigo": "ruta", "error": "Carpeta de tema no válida."] }
        let tope = max(1, min(5000, (cuerpo["max"] as? NSNumber)?.intValue ?? 2000))
        let r = ejecutar(["-c", "core.quotepath=false", "log", "-n", "\(tope)", "--format=%x1e%H%x1f%an%x1f%ct%x1f%s", "--numstat", "--", ruta],
                         en: carpeta("temario"), espera: 60)
        if r.codigo != 0 { return ["ok": false, "codigo": "git", "error": r.error.trimmingCharacters(in: .whitespacesAndNewlines)] }
        return ["ok": true, "texto": r.salida]
    }

    /// El main.tex de un tema tal como quedó en un guardado (o justo antes de él, con padre: true).
    /// Si entonces no existía, texto vacío y existe: false
    func version(_ cuerpo: [String: Any]) -> [String: Any] {
        guard let ruta = rutaTema(cuerpo["ruta"] as? String) else { return ["ok": false, "codigo": "ruta", "error": "Ruta de tema no válida."] }
        guard let sha = cuerpo["sha"] as? String, esHuella(sha) else { return ["ok": false, "codigo": "sha", "error": "Guardado no válido."] }
        let padre = (cuerpo["padre"] as? Bool) ?? false
        let r = ejecutar(["show", "\(sha)\(padre ? "^" : ""):\(ruta)"], en: carpeta("temario"), espera: 30)
        if r.codigo != 0 { return ["ok": true, "texto": "", "existe": false] }
        return ["ok": true, "texto": r.salida, "existe": true]
    }

    /// Quién escribió cada línea del main.tex en una sesión (git blame --incremental, del guardado anterior a «primero» hasta «ultimo»)
    func autoria(_ cuerpo: [String: Any]) -> [String: Any] {
        guard let ruta = rutaTema(cuerpo["ruta"] as? String) else { return ["ok": false, "codigo": "ruta", "error": "Ruta de tema no válida."] }
        guard let primero = cuerpo["primero"] as? String, esHuella(primero),
              let ultimo = cuerpo["ultimo"] as? String, esHuella(ultimo) else { return ["ok": false, "codigo": "sha", "error": "Guardado no válido."] }
        var r = ejecutar(["blame", "--incremental", "\(primero)^..\(ultimo)", "--", ruta], en: carpeta("temario"), espera: 60)
        if r.codigo != 0 {   // «primero» es el primer guardado del repositorio: sin anterior
            r = ejecutar(["blame", "--incremental", ultimo, "--", ruta], en: carpeta("temario"), espera: 60)
        }
        if r.codigo != 0 { return ["ok": false, "codigo": "git", "error": r.error.trimmingCharacters(in: .whitespacesAndNewlines)] }
        return ["ok": true, "texto": r.salida]
    }

    /// «Sincronizar»: el script de siempre, con su informe. Puede tardar (hasta 10 minutos)
    func sincronizar() -> [String: Any] {
        let guion = raiz.appendingPathComponent("main/scripts/sincronizar_todo.sh").path
        guard FileManager.default.fileExists(atPath: guion) else { return ["ok": false, "codigo": "guion", "error": "No encuentro main/scripts/sincronizar_todo.sh."] }
        let r = ejecutar([guion], en: raiz, espera: 600, programa: "/bin/bash")
        return ["ok": true, "codigo": Int(r.codigo), "salida": r.salida, "error": r.error]
    }
}

/// Puente con la página: recibe {op, id, …} y contesta con window.Nativo.respuesta({id, ok, …}) (main/APP.md §13)
final class Puente: NSObject, WKScriptMessageHandler {
    weak var web: WKWebView?
    let calendario = CalendarioMac()
    let git: GitMac
    private var sincronizando = false

    init(raiz: URL) {
        git = GitMac(raiz: raiz)
        super.init()
    }

    /// Lo de git, fuera del hilo principal (git puede tardar) y con la respuesta de vuelta en él
    private func enSegundoPlano(_ id: Int, _ trabajo: @escaping () -> [String: Any]) {
        DispatchQueue.global(qos: .userInitiated).async {
            let r = trabajo()
            DispatchQueue.main.async { self.contestar(id, r) }
        }
    }

    func userContentController(_ controlador: WKUserContentController, didReceive mensaje: WKScriptMessage) {
        guard let cuerpo = mensaje.body as? [String: Any], let op = cuerpo["op"] as? String else { return }
        let id = (cuerpo["id"] as? NSNumber)?.intValue ?? 0
        switch op {
        case "estado":
            contestar(id, calendario.estado())
        case "permiso":
            calendario.pedirPermiso {
                DispatchQueue.main.async {
                    self.calendario.renovar()
                    self.contestar(id, self.calendario.estado())
                }
            }
        case "publicar":
            contestar(id, calendario.publicar(cuerpo))
        case "citas":
            contestar(id, calendario.citas(cuerpo))
        case "calendarios":
            contestar(id, calendario.calendarios())
        case "ajustes":
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                _ = NSWorkspace.shared.open(url)
            }
            contestar(id, ["ok": true])
        case "info":
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
            contestar(id, ["ok": true, "version": version, "raiz": git.raiz.path])
        case "gitEstado":
            let g = git
            enSegundoPlano(id) { g.estado() }
        case "gitRemoto":
            let g = git
            enSegundoPlano(id) { g.remoto() }
        case "gitHistorial":
            let g = git
            enSegundoPlano(id) { g.historial(cuerpo) }
        case "gitVersion":
            let g = git
            enSegundoPlano(id) { g.version(cuerpo) }
        case "gitAutoria":
            let g = git
            enSegundoPlano(id) { g.autoria(cuerpo) }
        case "gitSincronizar":
            if sincronizando {
                contestar(id, ["ok": false, "codigo": "ocupado", "error": "Ya se está sincronizando."])
                return
            }
            sincronizando = true
            let g = git
            DispatchQueue.global(qos: .userInitiated).async {
                let r = g.sincronizar()
                DispatchQueue.main.async {
                    self.sincronizando = false
                    self.contestar(id, r)
                }
            }
        default:
            contestar(id, ["ok": false, "codigo": "op", "error": "La app no sabe hacer «\(op)»."])
        }
    }

    private func contestar(_ id: Int, _ datos: [String: Any]) {
        var respuesta = datos
        respuesta["id"] = id
        guard JSONSerialization.isValidJSONObject(respuesta),
              let json = try? JSONSerialization.data(withJSONObject: respuesta),
              let texto = String(data: json, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.Nativo && window.Nativo.respuesta(\(texto))", completionHandler: nil)
    }
}

final class Delegado: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate {
    var ventana: NSWindow!
    var web: WKWebView!
    var esquema: Esquema!   // se guarda aquí para que viva tanto como la app
    var puente: Puente!

    func applicationDidFinishLaunching(_ aviso: Notification) {
        let configuracion = WKWebViewConfiguration()
        esquema = Esquema(raiz: Delegado.carpetaTCEE())
        configuracion.setURLSchemeHandler(esquema, forURLScheme: "tcee")
        puente = Puente(raiz: Delegado.carpetaTCEE())
        configuracion.userContentController.add(puente, name: "tcee")
        configuracion.preferences.setValue(true, forKey: "developerExtrasEnabled")   // inspector: clic derecho › Inspeccionar

        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1280, height: 820), configuration: configuracion)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.setValue(false, forKey: "drawsBackground")   // sin destello blanco al abrir en modo oscuro
        if #available(macOS 13.3, *) { web.isInspectable = true }
        puente.web = web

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

    /// Visualización › Mostrar u ocultar el menú lateral (⌥S; queda solo el botón del menú): lo hace la página (app.js, App.alternarMenu)
    @objc func alternarMenu(_ emisor: Any?) {
        web.evaluateJavaScript("window.App && window.App.alternarMenu && window.App.alternarMenu()", completionHandler: nil)
    }

    /// TCEE › Ajustes… (⌘,): la ventanita de ajustes de la página (ajustes.js), en la pestaña de la sección a la vista
    @objc func abrirAjustes(_ emisor: Any?) {
        web.evaluateJavaScript("window.App && window.App.abrirAjustes && window.App.abrirAjustes()", completionHandler: nil)
    }

    // <input type="file"> de la página: el panel de abrir de macOS. La app solo lee lo elegido; no lo mueve ni lo cambia
    func webView(_ webView: WKWebView, runOpenPanelWith parametros: WKOpenPanelParameters,
                 initiatedByFrame marco: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = parametros.allowsMultipleSelection
        panel.beginSheetModal(for: ventana) { respuesta in
            completionHandler(respuesta == .OK ? panel.urls : nil)
        }
    }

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
            elemento("Ajustes…", #selector(Delegado.abrirAjustes(_:)), ","),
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
            elemento("Mostrar u ocultar el menú lateral", #selector(Delegado.alternarMenu(_:)), "s", [.option]),
            NSMenuItem.separator(),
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
