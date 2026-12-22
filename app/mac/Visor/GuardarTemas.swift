// Guardado de los temas que el Editor de la app tiene abiertos (desde la 0.56; main/EDICION_SIMULTANEA.md, «En la app», y
// main/APP.md §8). No es del visor: vive en Visor/ para que el instalador lo compile también con las pruebas
// (Pruebas/PruebasGuardar.swift), que lo prueban en el disco del Mac de verdad. No depende de TCEE.swift (I2).
//
// Lo de la página (la fusión por palabras y cuándo guardar) está en app/ui/js/guardado.js. Aquí, lo que solo puede hacer la
// envoltura:
//  - leer un tema con su huella de git (TemaDisco.leer, huella);
//  - guardar sin pisar nada (TemaDisco.guardar): un fichero temporal completo en la misma carpeta y, en un solo gesto del
//    sistema, el intercambio con el del tema (renamex_np con RENAME_SWAP). El sistema deja en el temporal lo que había justo
//    antes; se lee (esperando si alguien lo estaba escribiendo a medias), se borra y, si no era lo esperado (alguien escribió
//    en esa fracción de segundo), se devuelve a la página para que lo junte. Si el disco no admite el intercambio, se
//    comprueba que el tema sigue como se esperaba y se cambia de nombre (guardarSinIntercambio), y se apunta;
//  - la regla de «completo»: \end{document} en los 2 últimos KB (los 146 temas lo tienen);
//  - la firma de autoría, como el panel (main/AUTORIA.md §2): la marca de «guardando» justo antes de escribir y la firma en
//    usuario.tsv con la huella de git después, solo si temario/.git/autoria/modo dice «automatico» (FirmaAutoria);
//  - cuándo avisar a la página de un cambio de fuera (VigiaTema) y el registro del Editor (~/.tcee/editor.log, solo cuentas).

import Foundation
import CryptoKit

enum TemaDisco {
    static let fin = Data("\\end{document}".utf8)

    /// La huella de git de un contenido (sha1 de «blob <tamaño>\0<contenido>»), la misma que `git hash-object`
    static func huella(_ datos: Data) -> String {
        var h = Insecure.SHA1()
        h.update(data: Data("blob \(datos.count)\u{0}".utf8))
        h.update(data: datos)
        return h.finalize().map { String(format: "%02x", $0) }.joined()
    }

    /// ¿Parece completo? \end{document} en sus 2 últimos KB
    static func completo(_ datos: Data) -> Bool {
        datos.suffix(2048).range(of: fin) != nil
    }

    struct Lectura {
        let datos: Data
        let firma: FirmaFichero
        var texto: String { String(decoding: datos, as: UTF8.self) }
    }

    /// El contenido y la firma de un tema (nil si no está o no se puede leer). La firma es la de antes de leer, y se vuelve a
    /// leer si cambia mientras tanto: así lo leído es, como poco, tan nuevo como la firma (si alguien sigue escribiendo, la
    /// siguiente mirada ve otra firma y lo vuelve a leer)
    static func leer(_ url: URL) -> Lectura? {
        for _ in 0..<5 {
            guard let antes = FirmaFichero.de(url), let datos = try? Data(contentsOf: url) else { return nil }
            if FirmaFichero.de(url) == antes { return Lectura(datos: datos, firma: antes) }
            Thread.sleep(forTimeInterval: 0.02)
        }
        guard let antes = FirmaFichero.de(url), let datos = try? Data(contentsOf: url) else { return nil }
        return Lectura(datos: datos, firma: antes)
    }

    struct Resultado {
        var ok = false
        /// se ha escrito en el tema (false: no se escribió, porque sin intercambio el tema tenía otra cosa)
        var escrito = false
        /// lo que había no era lo esperado: en `apartado`, para juntarlo
        var cambiado = false
        var huella = ""
        var apartado: Data? = nil
        var huellaApartado = ""
        /// «intercambio» o «renombrar»
        var metodo = ""
        /// «falta» (el tema ya no está) o «error»
        var codigo = ""
        var error = ""
        var firma: FirmaFichero? = nil
        /// lo que hubo que esperar a lo apartado a medias (segundos)
        var espera: TimeInterval = 0
    }

    private typealias Renamex = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UInt32) -> Int32
    /// renamex_np (macOS 10.12): se busca en el sistema al usarlo, para no depender de cómo lo trae cada SDK
    private static let renamex: Renamex? = {
        guard let h = dlopen(nil, RTLD_NOW), let s = dlsym(h, "renamex_np") else { return nil }
        return unsafeBitCast(s, to: Renamex.self)
    }()
    static let renameSwap: UInt32 = 0x0000_0002

    /// Intercambia de un solo gesto los ficheros de dos rutas (0 si lo hace; si no, el errno)
    static func intercambiar(_ a: URL, _ b: URL) -> Int32 {
        guard let f = renamex else { return ENOTSUP }
        return a.path.withCString { pa in b.path.withCString { pb in f(pa, pb, renameSwap) == 0 ? 0 : errno } }
    }

    private static var contador = 0
    private static let cerrojo = NSLock()
    private static func siguiente() -> Int {
        cerrojo.lock(); defer { cerrojo.unlock() }
        contador += 1
        return contador
    }

    /// El fichero temporal de un tema. El intercambio solo pide que esté en el mismo disco: si el tema está en el temario, va
    /// en temario/.git/autoria/editor (git nunca guarda lo que hay en .git, así que si la app se cae a medias no queda nada
    /// que pueda acabar en el temario); si no, junto al tema y oculto
    static func temporal(de url: URL) -> URL {
        let nombre = ".\(url.lastPathComponent).tcee-\(getpid())-\(siguiente()).tmp"
        if let s = FirmaAutoria.situar(url) {
            let d = s.raiz.appendingPathComponent(".git/autoria/editor", isDirectory: true)
            if (try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)) != nil {
                return d.appendingPathComponent(nombre)
            }
        }
        return junto(url, nombre)
    }

    private static func junto(_ url: URL, _ nombre: String? = nil) -> URL {
        url.deletingLastPathComponent().appendingPathComponent(nombre ?? ".\(url.lastPathComponent).tcee-\(getpid())-\(siguiente()).tmp")
    }

    /// Lo apartado a medias: se espera a que esté completo y quieto o, si no llega a tener \end{document}, a que lleve
    /// `quietoIncompleto` sin cambiar (la misma regla que para lo que llega de fuera, VigiaTema), como mucho `esperaMaxima`
    static let quietoIncompleto: TimeInterval = 2
    static let esperaMaxima: TimeInterval = 10

    /// Guarda `datos` en `url` sin pisar nada (ver arriba). `esperado`: la huella de lo que la página cree que hay. `escrito`: se
    /// llama en cuanto lo nuevo está en el tema, antes de leer lo apartado (la firma de autoría, que el gancho de Claude Code
    /// espera como mucho 1,5 s tras la marca)
    static func guardar(_ url: URL, _ datos: Data, esperado: String, espera: TimeInterval = esperaMaxima, intercambio: Bool = true,
                        escrito: (() -> Void)? = nil) -> Resultado {
        let r = intentar(url, datos, esperado: esperado, espera: espera, intercambio: intercambio, tmp: temporal(de: url), escrito: escrito)
        // si .git estuviera en otro disco, otra vez con el temporal junto al tema
        if r.codigo == "otroDisco" {
            return intentar(url, datos, esperado: esperado, espera: espera, intercambio: intercambio, tmp: junto(url), escrito: escrito)
        }
        return r
    }

    private static func intentar(_ url: URL, _ datos: Data, esperado: String, espera: TimeInterval, intercambio: Bool, tmp: URL,
                                 escrito: (() -> Void)?) -> Resultado {
        var r = Resultado()
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.path) else { r.codigo = "falta"; r.error = "El fichero del tema ya no está."; return r }
        do {
            try datos.write(to: tmp)
            if let a = try? fm.attributesOfItem(atPath: url.path), let p = a[.posixPermissions] {
                try? fm.setAttributes([.posixPermissions: p], ofItemAtPath: tmp.path)
            }
        } catch {
            try? fm.removeItem(at: tmp)
            r.codigo = "error"
            r.error = "No se ha podido escribir el fichero temporal: \(error.localizedDescription)"
            return r
        }
        r.huella = huella(datos)
        // la firma de lo escrito, del temporal y antes del intercambio: el cambio de nombre no cambia el fichero (ni su número
        // ni su fecha), y así, si alguien lo sustituye justo después, su firma ya no es esta (VigiaTema lo ve)
        r.firma = FirmaFichero.de(tmp)
        if intercambio {
            let e = intercambiar(tmp, url)
            if e == 0 {
                r.metodo = "intercambio"
                r.escrito = true
                escrito?()
                // lo que había justo antes está ahora en el temporal; si alguien lo estaba escribiendo a medias (dentro de ese
                // mismo fichero), sigue haciéndolo allí: se espera a que esté completo y quieto, como mucho `espera`
                let (apartado, tardo) = leerApartado(tmp, espera: espera)
                r.espera = tardo
                try? fm.removeItem(at: tmp)
                r.huellaApartado = huella(apartado)
                r.cambiado = r.huellaApartado != esperado
                if r.cambiado { r.apartado = apartado }
                r.ok = true
                return r
            }
            if e == ENOENT {
                try? fm.removeItem(at: tmp)
                r.codigo = "falta"
                r.error = "El fichero del tema ya no está."
                return r
            }
            if e == EXDEV {
                try? fm.removeItem(at: tmp)
                r.codigo = "otroDisco"
                return r
            }
            if e != ENOTSUP && e != EINVAL {
                try? fm.removeItem(at: tmp)
                r.codigo = "error"
                r.error = "No se ha podido guardar (error \(e) del sistema)."
                return r
            }
        }
        return guardarSinIntercambio(url, tmp: tmp, huellaNueva: r.huella, firmaNueva: r.firma, esperado: esperado, escrito: escrito)
    }

    /// Lee lo apartado por el intercambio (en `tmp`). Quien lo estuviera escribiendo dentro (un guion que abre el fichero y lo
    /// reescribe) sigue haciéndolo allí: se espera a que esté completo y quieto (dos lecturas iguales seguidas) o, sin
    /// \end{document}, a que lleve `quietoIncompleto` sin cambiar; como mucho `espera`. Devuelve lo leído y lo que tardó
    static func leerApartado(_ tmp: URL, espera: TimeInterval) -> (Data, TimeInterval) {
        let empezar = Date()
        var firma = FirmaFichero.de(tmp)   // la firma antes que los datos: si cambia mientras se lee, la siguiente mirada lo ve
        var datos = (try? Data(contentsOf: tmp)) ?? Data()
        var quietoDesde = Date()
        while Date().timeIntervalSince(empezar) < espera {
            if completo(datos) {
                // completo: una mirada más para ver que no sigue cambiando
                Thread.sleep(forTimeInterval: 0.05)
                let f = FirmaFichero.de(tmp)
                if f == firma { break }
                firma = f
                datos = (try? Data(contentsOf: tmp)) ?? datos
                quietoDesde = Date()
                continue
            }
            if Date().timeIntervalSince(quietoDesde) >= quietoIncompleto { break }
            Thread.sleep(forTimeInterval: 0.05)
            let f = FirmaFichero.de(tmp)
            if f != firma {
                firma = f
                datos = (try? Data(contentsOf: tmp)) ?? datos
                quietoDesde = Date()
            }
        }
        return (datos, Date().timeIntervalSince(empezar))
    }

    /// Sin intercambio (un disco que no lo admite): se comprueba que el tema sigue como se esperaba y se cambia de nombre. Si
    /// tenía otra cosa, no se escribe y se devuelve para juntarlo. Entre comprobar y cambiar de nombre queda una fracción de
    /// segundo sin cubrir: por eso se usa solo si no hay intercambio, y se apunta
    static func guardarSinIntercambio(_ url: URL, tmp: URL, huellaNueva: String, firmaNueva: FirmaFichero?, esperado: String,
                                      escrito: (() -> Void)? = nil) -> Resultado {
        var r = Resultado()
        r.metodo = "renombrar"
        r.huella = huellaNueva
        let fm = FileManager.default
        guard let actual = try? Data(contentsOf: url) else {
            try? fm.removeItem(at: tmp)
            r.codigo = "falta"
            r.error = "El fichero del tema ya no está."
            return r
        }
        let ha = huella(actual)
        if ha != esperado {
            try? fm.removeItem(at: tmp)
            r.ok = true
            r.escrito = false
            r.cambiado = true
            r.apartado = actual
            r.huellaApartado = ha
            return r
        }
        if rename(tmp.path, url.path) != 0 {
            let e = errno
            try? fm.removeItem(at: tmp)
            r.codigo = e == EXDEV ? "otroDisco" : "error"
            r.error = "No se ha podido guardar (error \(e) del sistema)."
            return r
        }
        escrito?()
        r.ok = true
        r.escrito = true
        r.huellaApartado = ha
        r.firma = firmaNueva
        return r
    }
}

/// La firma de autoría de lo que el usuario guarda en el Editor, como la del panel (extension/autoria.js; main/AUTORIA.md §2)
enum FirmaAutoria {
    /// La carpeta del temario que contiene `url` (la primera hacia arriba llamada «temario» con .git) y la ruta dentro, con
    /// «/» y en NFC, como la da git en el Mac. nil fuera del temario, en .git o en .build
    static func situar(_ url: URL) -> (raiz: URL, rel: String)? {
        let fm = FileManager.default
        let real = url.resolvingSymlinksInPath().standardizedFileURL
        var d = real.deletingLastPathComponent()
        var esDir: ObjCBool = false
        var vueltas = 0
        while d.path != "/" && !d.path.isEmpty && vueltas < 64 {
            vueltas += 1
            if d.lastPathComponent == "temario", fm.fileExists(atPath: d.appendingPathComponent(".git").path, isDirectory: &esDir), esDir.boolValue {
                let base = d.path.hasSuffix("/") ? d.path : d.path + "/"
                guard real.path.hasPrefix(base) else { return nil }
                let rel = String(real.path.dropFirst(base.count)).precomposedStringWithCanonicalMapping
                if rel.isEmpty || rel == ".git" || rel.hasPrefix(".git/") || rel.contains("/.build/") || rel.hasPrefix(".build/") { return nil }
                return (d, rel)
            }
            d = d.deletingLastPathComponent()
        }
        return nil
    }

    /// ¿Manda la autoría automática? (temario/.git/autoria/modo, que escribe el panel 0.58)
    static func automatica(_ raiz: URL) -> Bool {
        let f = raiz.appendingPathComponent(".git/autoria/modo")
        guard let t = try? String(contentsOf: f, encoding: .utf8) else { return false }
        return t.trimmingCharacters(in: .whitespacesAndNewlines) == "automatico"
    }

    static func lineaMarca(_ rel: String, _ segundos: Int) -> String { "\(rel)\t\(segundos)\n" }
    static func lineaFirma(_ huella: String, _ rel: String, _ segundos: Int) -> String { "\(huella)\t\(rel)\t\(segundos)\tapp\n" }

    private static func anotar(_ raiz: URL, _ fichero: String, _ linea: String) {
        let carpeta = raiz.appendingPathComponent(".git/autoria", isDirectory: true)
        try? FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        let f = carpeta.appendingPathComponent(fichero)
        guard let datos = linea.data(using: .utf8) else { return }
        if let h = try? FileHandle(forWritingTo: f) {
            h.seekToEndOfFile()
            h.write(datos)
            try? h.close()
        } else {
            try? datos.write(to: f)
        }
    }

    private static var segundos: Int { Int(Date().timeIntervalSince1970) }

    /// Justo antes de escribir: «lo va a escribir el usuario» (el gancho de Claude Code espera a la firma si lo ve)
    static func marcar(_ url: URL) {
        guard let s = situar(url), automatica(s.raiz) else { return }
        anotar(s.raiz, "guardando.tsv", lineaMarca(s.rel, segundos))
    }

    /// Después de escribir: la firma de esa versión, a nombre del usuario
    static func firmar(_ url: URL, huella: String) {
        guard let s = situar(url), automatica(s.raiz) else { return }
        anotar(s.raiz, "usuario.tsv", lineaFirma(huella, s.rel, segundos))
    }
}

/// Cuándo avisar a la página de que un tema abierto en el Editor ha cambiado fuera. Se le da la firma de cada mirada y la hora
/// de un reloj que solo avanza; sin disco ni reloj propio, para probarlo
struct VigiaTema: Equatable {
    /// Un fichero sin \end{document} se entrega igual si lleva esto sin cambiar (un tema nuevo, o uno que se está rehaciendo);
    /// y un fichero que falta se da por desaparecido si sigue sin estar este rato (quien lo cambia borrándolo y escribiéndolo
    /// otra vez no debe parar el guardado)
    static let quietoIncompleto: TimeInterval = 2

    enum Paso: Equatable { case nada, leer, falta }

    /// Lo último escrito por la app o entregado a la página: no es un cambio
    private(set) var conocida: FirmaFichero?
    private(set) var vista: FirmaFichero?
    private(set) var desde: TimeInterval = 0
    private(set) var faltaDesde: TimeInterval? = nil
    /// Se avisó de que faltaba: lo que aparezca después se entrega aunque tenga la firma conocida (la página vuelve a guardar)
    private(set) var faltaAvisada = false

    init(conocida: FirmaFichero?) { self.conocida = conocida }

    mutating func conocer(_ f: FirmaFichero?) {
        conocida = f
        vista = nil
        faltaDesde = nil
        faltaAvisada = false
    }

    /// Al guardar, el fichero no estaba (la página deja de guardar): lo que aparezca después se entrega, aunque tenga la firma
    /// conocida (lo movieron y lo devolvieron), para que la página vuelva a guardar; y no se vuelve a avisar de que falta
    mutating func darPorPerdido() {
        faltaAvisada = true
        faltaDesde = nil
    }

    /// Lo que toca con la firma de ahora (nil: el fichero no está)
    mutating func mirar(_ firma: FirmaFichero?, ahora: TimeInterval) -> Paso {
        guard let f = firma else {
            if faltaAvisada { return .nada }
            if faltaDesde == nil { faltaDesde = ahora }
            if let d = faltaDesde, ahora - d >= VigiaTema.quietoIncompleto {
                faltaAvisada = true
                return .falta
            }
            return .nada
        }
        faltaDesde = nil
        if f == conocida && !faltaAvisada { return .nada }
        if f != vista { vista = f; desde = ahora }
        return .leer
    }

    /// Tras leerlo: ¿se entrega? Completo, sí; si no, cuando lleva `quietoIncompleto` sin cambiar
    func entregar(completo: Bool, ahora: TimeInterval) -> Bool {
        completo || ahora - desde >= VigiaTema.quietoIncompleto
    }
}

/// El registro del Editor (~/.tcee/editor.log): guardados, cambios de fuera y lo que se juntó, solo con cuentas (nunca texto de
/// un tema). Se recorta solo: pasados 400 KB, se queda la mitad más reciente. Lo lee Claude por el puente si algo falla
enum RegistroEditor {
    private static let cola = DispatchQueue(label: "tcee.editor.registro")
    private static let fichero = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee/editor.log")
    private static let formato: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    static func anotar(_ texto: String) {
        let linea = "\(formato.string(from: Date())) \(texto)\n"
        cola.async {
            guard let datos = linea.data(using: .utf8) else { return }
            try? FileManager.default.createDirectory(at: fichero.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard let h = try? FileHandle(forWritingTo: fichero) else { try? datos.write(to: fichero); return }
            h.seekToEndOfFile()
            h.write(datos)
            let tam = h.offsetInFile
            try? h.close()
            if tam > 400_000, let todo = try? Data(contentsOf: fichero) { try? Data(todo.suffix(200_000)).write(to: fichero) }
        }
    }

    static func esperar() { cola.sync {} }
}
