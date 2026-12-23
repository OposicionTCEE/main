// La app del iPad (0.58, F6; main/VISOR.md §13) · El registro y lo que queda si se cae.
//
// RegistroTactil: una línea por cosa que hace el visor («lectura abrir», «lectura vaciar»…), como RegistroMesa en el Mac
// (TCEE.swift), solo con cuentas y tiempos, nunca el texto ni el nombre de un PDF. En el simulador va al Mac, a
// ~/.tcee/ipad.log (la carpeta de casa del Mac la da SIMULATOR_HOST_HOME), donde Claude lo lee por el puente; si allí no se
// puede escribir, y en un iPad de verdad, a Library/Logs/ipad.log de la app.
// FallosTactil: como Fallos en el Mac, lo que dice Swift al caerse y la pila de llamadas, en ~/.tcee/ipad-fallos.log (o junto
// al registro). Lo que pasa antes de que arranque la app (una biblioteca que falta) lo recoge el guion del simulador
// (scripts/instalar_ipad.sh, en ~/.tcee/ipad-salida.log).

import Foundation
import CoreGraphics

enum RegistroTactil {
    private static let cola = DispatchQueue(label: "tcee.ipad.registro")
    /// El fichero del registro (se decide una vez, la primera vez que se usa)
    static let fichero: URL = RegistroTactil.elegir("ipad.log")
    private static let formato: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    /// La carpeta ~/.tcee del Mac si la app corre en el simulador y se puede escribir en ella; si no, Library/Logs de la app
    static func elegir(_ nombre: String) -> URL {
        if let casa = ProcessInfo.processInfo.environment["SIMULATOR_HOST_HOME"], !casa.isEmpty {
            let u = URL(fileURLWithPath: casa).appendingPathComponent(".tcee", isDirectory: true).appendingPathComponent(nombre)
            if RegistroTactil.sePuedeEscribir(u) { return u }
        }
        let biblioteca = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        return biblioteca.appendingPathComponent("Logs", isDirectory: true).appendingPathComponent(nombre)
    }

    private static func sePuedeEscribir(_ u: URL) -> Bool {
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        } catch {
            return false
        }
        if fm.fileExists(atPath: u.path) { return fm.isWritableFile(atPath: u.path) }
        return fm.createFile(atPath: u.path, contents: nil)
    }

    static func anotar(_ texto: String) {
        let cuando = Date()
        cola.async {
            let linea = "\(formato.string(from: cuando)) \(texto)\n"
            guard let datos = linea.data(using: .utf8) else { return }
            try? FileManager.default.createDirectory(at: fichero.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard let h = try? FileHandle(forWritingTo: fichero) else {
                try? datos.write(to: fichero)
                return
            }
            h.seekToEndOfFile()
            h.write(datos)
            let tam = h.offsetInFile
            try? h.close()
            if tam > 400_000, let todo = try? Data(contentsOf: fichero) { try? Data(todo.suffix(200_000)).write(to: fichero) }
        }
    }

    /// Un número con dos decimales, con punto (el registro se lee con programas)
    static func dos(_ x: CGFloat) -> String {
        return String(format: "%.2f", Double(x))
    }
}

/// Si la app se cae: lo que dice Swift («Fatal error: …», que va a la salida de errores) y la pila de llamadas, como Fallos en
/// el Mac (TCEE.swift, 0.12)
enum FallosTactil {
    private static var fd: Int32 = -1
    /// reservada antes: al caerse no se puede pedir memoria
    private static let pila = UnsafeMutablePointer<UnsafeMutableRawPointer?>.allocate(capacity: 128)

    static func vigilar() {
        let u = RegistroTactil.elegir("ipad-fallos.log")
        let ruta = u.path
        if let a = try? FileManager.default.attributesOfItem(atPath: ruta), let t = a[.size] as? NSNumber, t.intValue > 200_000,
           let d = FileManager.default.contents(atPath: ruta) {
            try? Data(d.suffix(100_000)).write(to: u)
        }
        guard freopen(ruta, "a", stderr) != nil else { return }
        setvbuf(stderr, nil, _IONBF, 0)
        fd = fileno(stderr)
        _ = pila
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        fputs("\n--- TCEE \(version) (iPad), abierta el \(Date()) ---\n", stderr)
        NSSetUncaughtExceptionHandler { e in
            fputs("*** Excepción sin atrapar: \(e.name.rawValue): \(e.reason ?? "")\n\(e.callStackSymbols.joined(separator: "\n"))\n", stderr)
        }
        // al caerse: solo lo que se puede hacer en ese momento (escribir en el fichero ya abierto y la pila), y luego, lo de siempre
        for senal in [SIGABRT, SIGILL, SIGSEGV, SIGBUS, SIGTRAP, SIGFPE] {
            signal(senal) { s in
                let aviso: StaticString = "\n*** TCEE (iPad) se ha caído. Pila de llamadas:\n"
                _ = write(FallosTactil.fd, aviso.utf8Start, aviso.utf8CodeUnitCount)
                let n = backtrace(FallosTactil.pila, 128)
                backtrace_symbols_fd(FallosTactil.pila, n, FallosTactil.fd)
                signal(s, SIG_DFL)
                raise(s)
            }
        }
    }
}
