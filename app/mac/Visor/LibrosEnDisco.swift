// Libros en disco (0.32; main/VISOR.md §9, «Libros en disco»): de los últimos libros puestos en pantalla, sus versiones
// pequeñas (las que se ven borrosas mientras llega la nítida, y las miniaturas), en JPEG, y su texto plegado (R7, para buscar),
// en ~/.tcee/visor/libros/<huella>/. Así, al bajar deprisa, las pequeñas llegan del disco (1–2 ms cada una, fuera de la cola
// del motor) y no las dibuja PDFium, y la primera búsqueda no tiene que leer el texto de cada página.
//
// La huella es el SHA-256 del fichero: si cambia un byte del PDF (también al guardar marcas en él), es otro libro. Solo se
// quedan los `maximo` libros puestos en pantalla más recientemente (usuario, 11/12/2026: «mantener únicamente las últimas dos
// o tres leídas (puestas en pantalla)»); los demás se borran: es la caché de la app, no los PDF del usuario.
//
// Dentro de cada libro: `uso` (su fecha dice cuándo se puso en pantalla por última vez), `texto-v1.json` y la carpeta de
// las pequeñas (`pequenas-400`; desde la 0.48, `pequenas-400-marcas`, con el dibujo de la Mesa en las marcas; desde la
// 0.48.1, `pequenas-400-resaltados`, con los resaltados que pinta la Mesa), con
// `NNNN.jpg` por página. La 0.32 tenía otra para las letras más negras (`pequenas-400-negras`); desde la 0.33, `preparar`
// borra cualquier otra carpeta de pequeñas. Escribir, borrar y la
// huella van por `colaEscribir`; leer, por `colaLeer`; `LibroEnDisco.pequenas` y `tieneTexto`, solo en el hilo
// principal. Sin AppKit ni PDFium.

import Foundation
import CoreGraphics
import ImageIO
import CryptoKit

/// Lo que se sabe de un libro en disco (en el hilo principal)
final class LibroEnDisco {
    let huella: String
    let carpeta: URL
    let carpetaPequenas: URL
    /// páginas con su versión pequeña en disco
    var pequenas: Set<Int>
    var tieneTexto: Bool
    /// 0.33: las carpetas de pequeñas de otra forma de dibujar que borró `LibrosEnDisco.preparar` y lo que ocupaban
    var otrasBorradas: [String] = []
    var bytesOtrasBorradas: Int64 = 0

    init(huella: String, carpeta: URL, variante: String, pequenas: Set<Int>, tieneTexto: Bool) {
        self.huella = huella
        self.carpeta = carpeta
        self.carpetaPequenas = carpeta.appendingPathComponent(variante, isDirectory: true)
        self.pequenas = pequenas
        self.tieneTexto = tieneTexto
    }

    func urlPequena(_ p: Int) -> URL {
        return carpetaPequenas.appendingPathComponent(LibrosEnDisco.nombrePequena(p))
    }

    var urlTexto: URL { carpeta.appendingPathComponent(LibrosEnDisco.nombreTexto) }

    /// Su carpeta se ha borrado (otro libro ocupó su sitio): nada en disco
    func olvidarTodo() {
        pequenas = []
        tieneTexto = false
    }
}

enum LibrosEnDisco {
    /// Cuántos libros se quedan en disco (los últimos puestos en pantalla)
    static let maximo = 3
    static let nombreTexto = "texto-v1.json"
    static let nombreUso = "uso"
    static let calidadJPEG = 0.8
    static let colaEscribir = DispatchQueue(label: "tcee.visor.disco.escribir", qos: .utility)
    static let colaLeer = DispatchQueue(label: "tcee.visor.disco.leer", qos: .userInitiated)

    static var raizPorDefecto: URL {
        #if os(macOS)
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".tcee/visor/libros", isDirectory: true)
        #else
        // 0.57 (F6): fuera del Mac no hay carpeta de usuario; la de cachés de la app (el iPad, desde la 0.58)
        return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("visor/libros", isDirectory: true)
        #endif
    }

    /// La carpeta de las pequeñas: `pequenas-400` (lado de 400 px). Hasta la 0.33 había otra con las letras más negras.
    /// Desde la 0.48, `pequenas-400-marcas`: con las marcas con el dibujo de la Mesa (VISOR.md §7b); las de antes, con el de
    /// su programa, se borran al preparar el libro, como las negras. Desde la 0.48.1, `pequenas-400-resaltados`: los
    /// resaltados los pinta la Mesa, sin las bandas que dejaba PDFium donde se pisaban dos renglones
    static func variante(lado: Double) -> String {
        return "pequenas-\(Int(lado))-resaltados"
    }

    static func nombrePequena(_ p: Int) -> String {
        return String(format: "%04d.jpg", p)
    }

    /// El número de página de un fichero de pequeña («0007.jpg» → 7), o nil
    static func paginaDe(_ nombre: String) -> Int? {
        guard nombre.hasSuffix(".jpg") else { return nil }
        return Int(nombre.dropLast(4))
    }

    // MARK: - Huella

    /// SHA-256 del fichero, en hexadecimal (64 letras), leyéndolo por partes de 4 MB; nil si no se puede leer
    static func huella(de url: URL) -> String? {
        guard let f = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? f.close() }
        var h = SHA256()
        var bien = true
        while bien {
            let seguir: Bool = autoreleasepool {
                do {
                    guard let datos = try f.read(upToCount: 4 << 20), !datos.isEmpty else { return false }
                    h.update(data: datos)
                    return true
                } catch {
                    bien = false
                    return false
                }
            }
            if !seguir { break }
        }
        guard bien else { return nil }
        return h.finalize().map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Abrir, usar y recortar (en colaEscribir)

    /// Lo que hay en disco de un libro, con su carpeta (y la de sus pequeñas) creada y marcada como usada ahora; desde la
    /// 0.33, sin otras carpetas de pequeñas (`borrarOtrasVariantes`)
    static func preparar(huella: String, variante: String, raiz: URL) -> LibroEnDisco {
        let fm = FileManager.default
        let carpeta = raiz.appendingPathComponent(huella, isDirectory: true)
        let pequenasURL = carpeta.appendingPathComponent(variante, isDirectory: true)
        try? fm.createDirectory(at: pequenasURL, withIntermediateDirectories: true)
        marcarUso(carpeta)
        let otras = borrarOtrasVariantes(carpeta: carpeta, variante: variante)
        var hay = Set<Int>()
        for nombre in (try? fm.contentsOfDirectory(atPath: pequenasURL.path)) ?? [] {
            if let p = paginaDe(nombre) { hay.insert(p) }
        }
        let texto = fm.fileExists(atPath: carpeta.appendingPathComponent(nombreTexto).path)
        let libro = LibroEnDisco(huella: huella, carpeta: carpeta, variante: variante, pequenas: hay, tieneTexto: texto)
        libro.otrasBorradas = otras.nombres
        libro.bytesOtrasBorradas = otras.bytes
        return libro
    }

    /// 0.33: borra de la carpeta de un libro las carpetas de pequeñas que no son `variante` (la de las letras más negras de
    /// la 0.32, `pequenas-400-negras`) y devuelve sus nombres, en orden, y lo que ocupaban. Solo las que empiezan por
    /// `pequenas-`: nada más del libro.
    @discardableResult
    static func borrarOtrasVariantes(carpeta: URL, variante: String) -> (nombres: [String], bytes: Int64) {
        let fm = FileManager.default
        var nombres: [String] = []
        var bytes: Int64 = 0
        for n in (try? fm.contentsOfDirectory(atPath: carpeta.path)) ?? [] where n.hasPrefix("pequenas-") && n != variante {
            let c = carpeta.appendingPathComponent(n, isDirectory: true)
            let b = tamano(c)
            if (try? fm.removeItem(at: c)) != nil {
                nombres.append(n)
                bytes += b
            }
        }
        return (nombres.sorted(), bytes)
    }

    /// Pone la fecha de ahora en `uso` (el libro se ha puesto en pantalla); crea la carpeta si se había borrado
    static func marcarUso(_ carpeta: URL, fecha: Date = Date()) {
        let fm = FileManager.default
        try? fm.createDirectory(at: carpeta, withIntermediateDirectories: true)
        let uso = carpeta.appendingPathComponent(nombreUso)
        if !fm.fileExists(atPath: uso.path) { fm.createFile(atPath: uso.path, contents: Data()) }
        try? fm.setAttributes([.modificationDate: fecha], ofItemAtPath: uso.path)
    }

    /// Deja solo los `maximo` libros usados más recientemente (por la fecha de `uso`; sin ella, la de la carpeta) y devuelve
    /// las huellas de los que borra
    @discardableResult
    static func recortar(raiz: URL, maximo: Int = LibrosEnDisco.maximo) -> [String] {
        let fm = FileManager.default
        guard let nombres = try? fm.contentsOfDirectory(atPath: raiz.path) else { return [] }
        var libros: [(nombre: String, fecha: Date)] = []
        for n in nombres where !n.hasPrefix(".") {
            let c = raiz.appendingPathComponent(n, isDirectory: true)
            var esCarpeta: ObjCBool = false
            guard fm.fileExists(atPath: c.path, isDirectory: &esCarpeta), esCarpeta.boolValue else { continue }
            let uso = c.appendingPathComponent(nombreUso)
            let a = (try? fm.attributesOfItem(atPath: uso.path)) ?? (try? fm.attributesOfItem(atPath: c.path))
            libros.append((n, (a?[.modificationDate] as? Date) ?? .distantPast))
        }
        libros.sort { $0.fecha > $1.fecha }
        var fuera: [String] = []
        for l in libros.dropFirst(max(0, maximo)) {
            if (try? fm.removeItem(at: raiz.appendingPathComponent(l.nombre, isDirectory: true))) != nil { fuera.append(l.nombre) }
        }
        return fuera
    }

    /// Cuántos libros hay en disco y cuántos bytes ocupan
    static func cuenta(raiz: URL) -> (libros: Int, bytes: Int64) {
        let fm = FileManager.default
        guard let nombres = try? fm.contentsOfDirectory(atPath: raiz.path) else { return (0, 0) }
        var libros = 0
        var bytes: Int64 = 0
        for n in nombres where !n.hasPrefix(".") {
            let c = raiz.appendingPathComponent(n, isDirectory: true)
            var esCarpeta: ObjCBool = false
            guard fm.fileExists(atPath: c.path, isDirectory: &esCarpeta), esCarpeta.boolValue else { continue }
            libros += 1
            bytes += tamano(c)
        }
        return (libros, bytes)
    }

    /// Lo que ocupan los ficheros de una carpeta (con sus subcarpetas)
    static func tamano(_ carpeta: URL) -> Int64 {
        let fm = FileManager.default
        guard let e = fm.enumerator(at: carpeta, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var total: Int64 = 0
        for case let u as URL in e {
            total += Int64((try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }

    // MARK: - Pequeñas

    /// Guarda una imagen en JPEG, primero con otro nombre y luego en su sitio (si algo falla, no queda un fichero a medias).
    /// No crea la carpeta: si se borró (otro libro ocupó su sitio), no se guarda.
    static func guardarPequena(_ img: CGImage, en url: URL) -> Bool {
        let temporal = url.appendingPathExtension("tmp")
        guard let destino = CGImageDestinationCreateWithURL(temporal as CFURL, "public.jpeg" as CFString, 1, nil) else {
            return false
        }
        CGImageDestinationAddImage(destino, img, [kCGImageDestinationLossyCompressionQuality: calidadJPEG] as CFDictionary)
        guard CGImageDestinationFinalize(destino) else {
            try? FileManager.default.removeItem(at: temporal)
            return false
        }
        if rename(temporal.path, url.path) != 0 {
            try? FileManager.default.removeItem(at: temporal)
            return false
        }
        return true
    }

    /// Lee una pequeña ya descodificada (lista para pintar), o nil si no está o no se puede leer
    static func leerPequena(_ url: URL) -> CGImage? {
        guard let fuente = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(fuente, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
    }

    // MARK: - Texto (R7)

    private struct TextoGuardado: Codable {
        let v: Int
        let paginas: Int
        let texto: [String]
    }

    /// Guarda el texto plegado de las `paginas` páginas (las que falten, vacías). No crea la carpeta.
    static func guardarTexto(_ plegados: [Int: [Unicode.Scalar]], paginas: Int, en url: URL) -> Bool {
        guard paginas > 0, FileManager.default.fileExists(atPath: url.deletingLastPathComponent().path) else { return false }
        var textos: [String] = []
        textos.reserveCapacity(paginas)
        for p in 1...paginas {
            var v = String.UnicodeScalarView()
            v.append(contentsOf: plegados[p] ?? [])
            textos.append(String(v))
        }
        guard let datos = try? JSONEncoder().encode(TextoGuardado(v: 1, paginas: paginas, texto: textos)) else { return false }
        return (try? datos.write(to: url, options: .atomic)) != nil
    }

    /// El texto plegado guardado, si es de un libro de `paginas` páginas
    static func leerTexto(_ url: URL, paginas: Int) -> [Int: [Unicode.Scalar]]? {
        guard let datos = try? Data(contentsOf: url),
              let g = try? JSONDecoder().decode(TextoGuardado.self, from: datos),
              g.v == 1, g.paginas == paginas, g.texto.count == paginas else { return nil }
        var res: [Int: [Unicode.Scalar]] = [:]
        for (i, s) in g.texto.enumerated() { res[i + 1] = Array(s.unicodeScalars) }
        return res
    }
}
