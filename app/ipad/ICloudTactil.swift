// La app del iPad (0.61.1, F6; main/VISOR.md §13) · Los PDF de una carpeta de iCloud Drive, con la cuenta gratuita.
//
// La cuenta gratuita de Apple no puede pedir iCloud para la app (sus contenedores), pero sí lo que puede cualquier app: que el
// usuario elija una carpeta con el selector de documentos de iPadOS (UIDocumentPickerViewController, la de Archivos). De esa
// carpeta se guarda un marcador (bookmarkData, en UserDefaults) que vale también al abrir la app otra vez, y mientras se usa,
// el permiso para entrar en ella (startAccessingSecurityScopedResource, siempre emparejado con stop). Todo lo que se lee o se
// escribe allí va coordinado (NSFileCoordinator), como pide Apple, y en su cola (`cola`): un PDF que aún no está en el iPad lo
// descarga iCloud al leerlo coordinado (y antes se le pide con startDownloadingUbiquitousItem), y eso puede tardar.
// - Abrir: el PDF se copia, coordinado, a la caché de la app (`cache`) y la pestaña lee esa copia: si iCloud cambia el fichero
//   mientras se lee, PDFium no lo ve a medias.
// - Guardar, de prueba, como en el Mac desde la 0.50 hasta la 0.60.2: el original no se toca nunca. Las marcas se guardan en la
//   copia de la caché (GuardadoTactil, como siempre) y esa copia se lleva a la carpeta como «<nombre> (copia iPad).pdf», junto
//   al original (`copia`); la pestaña pasa a ser esa copia, y las siguientes veces se guarda en ella. Un PDF que ya es una
//   copia del iPad se guarda en sí mismo. «(copia iPad)», no «(copia Mesa)»: el guion del Mac que lleva a la Papelera las
//   copias de prueba de la Mesa (scripts/papelera_copias_mesa.sh) no las toca.
// Lo que dice el registro: cuántos PDF y cuánto tarda; nunca sus nombres.

import UIKit
import UniformTypeIdentifiers

/// Un PDF de la carpeta de iCloud: dónde está, su nombre sin «.pdf», su carpeta dentro de la elegida («» si está en ella), sus
/// bytes (0 si no se sabe), su fecha y si ya está en el iPad (si no, se descarga al abrirlo)
struct DocumentoICloud: Equatable {
    let url: URL
    let nombre: String
    let carpeta: String
    let bytes: Int64
    let fecha: Date?
    let descargado: Bool
}

/// De dónde viene el PDF de una pestaña abierta de iCloud: la carpeta elegida, el fichero de iCloud del que se trajo y adónde
/// se guarda (el mismo si ya es una copia del iPad; si no, su «(copia iPad)», elegida al abrirlo, que existe desde la primera
/// vez que se guarda)
struct OrigenICloud: Equatable {
    let carpeta: URL
    let original: URL
    var destino: URL
    /// Si la pestaña ya es la copia (se guardó en ella alguna vez, o se abrió una copia)
    var enCopia: Bool

    /// El título de la pestaña: el nombre de su fichero en iCloud, sin «.pdf»
    var titulo: String { (enCopia ? destino : original).deletingPathExtension().lastPathComponent }
}

enum ICloudTactil {
    /// Donde se recuerda el marcador de la carpeta elegida
    static let claveMarcador = "TCEE.carpetaICloud"
    /// La señal de las copias de prueba del iPad
    static let senal = " (copia iPad)"
    /// Como mucho, cuántos PDF se listan
    static let maximo = 2000
    /// Lo que se lee y se escribe en iCloud, en orden y fuera del hilo principal (puede esperar a que iCloud descargue)
    static let cola = DispatchQueue(label: "es.oposiciontcee.ipad.icloud", qos: .userInitiated)

    // MARK: - La carpeta elegida

    /// La carpeta elegida, del marcador; nil si no hay ninguna o ya no se puede usar (se movió o se borró). Si el marcador
    /// está viejo (iPadOS lo dice), se hace otro
    static func carpeta() -> URL? {
        guard let datos = UserDefaults.standard.data(forKey: claveMarcador) else { return nil }
        var viejo = false
        guard let url = try? URL(resolvingBookmarkData: datos, options: [], relativeTo: nil, bookmarkDataIsStale: &viejo) else {
            RegistroTactil.anotar("icloud: el marcador de la carpeta ya no vale")
            return nil
        }
        if viejo {
            let dentro = url.startAccessingSecurityScopedResource()
            defer { if dentro { url.stopAccessingSecurityScopedResource() } }
            if let nuevo = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
                UserDefaults.standard.set(nuevo, forKey: claveMarcador)
            }
        }
        return url
    }

    /// La carpeta que ha elegido el usuario en el selector: su marcador, recordado. false si iPadOS no lo da
    static func elegir(_ url: URL) -> Bool {
        let dentro = url.startAccessingSecurityScopedResource()
        defer { if dentro { url.stopAccessingSecurityScopedResource() } }
        guard let datos = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) else {
            RegistroTactil.anotar("icloud: no se ha podido guardar el marcador de la carpeta")
            return false
        }
        UserDefaults.standard.set(datos, forKey: claveMarcador)
        RegistroTactil.anotar("icloud: carpeta elegida")
        return true
    }

    /// Olvidar la carpeta (sus PDF dejan de listarse; los de iCloud siguen como estaban)
    static func olvidar() {
        UserDefaults.standard.removeObject(forKey: claveMarcador)
    }

    /// El nombre de la carpeta, para la lista
    static func nombre(_ carpeta: URL) -> String {
        return FileManager.default.displayName(atPath: carpeta.path)
    }

    /// Lo que se haga dentro de `carpeta` (con su permiso, que se suelta al acabar)
    static func dentro<T>(_ carpeta: URL, _ hacer: () -> T) -> T {
        let ok = carpeta.startAccessingSecurityScopedResource()
        defer { if ok { carpeta.stopAccessingSecurityScopedResource() } }
        return hacer()
    }

    // MARK: - Listar

    /// El nombre de verdad de un PDF que aún no está en el iPad, como lo dejaba iCloud Drive antes de iPadOS 17
    /// («.Tema 3.pdf.icloud» → «Tema 3.pdf»); nil si no lo es
    static func nombreSinDescargar(_ fichero: String) -> String? {
        guard fichero.hasPrefix("."), fichero.lowercased().hasSuffix(".pdf.icloud") else { return nil }
        let sin = String(fichero.dropFirst().dropLast(".icloud".count))
        return sin.isEmpty ? nil : sin
    }

    /// Si un PDF es una copia de prueba del iPad («… (copia iPad).pdf» o «… (copia iPad 2).pdf»)
    static func esCopia(_ url: URL) -> Bool {
        let n = url.deletingPathExtension().lastPathComponent
        if n.hasSuffix(senal) { return true }
        guard let r = n.range(of: " (copia iPad ", options: .backwards), n.hasSuffix(")") else { return false }
        let numero = n[r.upperBound..<n.index(before: n.endIndex)]
        return !numero.isEmpty && numero.allSatisfy { $0.isNumber }
    }

    /// Adónde se guarda un PDF de iCloud: él mismo, si ya es una copia del iPad; si no, una copia libre junto a él
    /// (`copiaLibre`). Se decide al abrirlo, una vez: así, guardar varias veces seguidas no hace varias copias. Dentro de la
    /// carpeta, con su permiso, en `cola`
    static func destino(de original: URL) -> URL {
        return esCopia(original) ? original : copiaLibre(de: original)
    }

    /// Los PDF de la carpeta y de las de dentro (sin los ocultos, salvo los de iCloud sin descargar, con su nombre), por
    /// nombre, como los ordena el Finder. Coordinado y con permiso: en `cola`, nunca en el hilo principal
    static func lista(en carpeta: URL) -> (documentos: [DocumentoICloud], error: String?) {
        return dentro(carpeta) {
            var res: [DocumentoICloud] = []
            var fallo: NSError?
            var error: String?
            NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: carpeta, options: [.immediatelyAvailableMetadataOnly],
                                                             error: &fallo) { c in
                let fm = FileManager.default
                let claves: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey,
                                                .ubiquitousItemDownloadingStatusKey, .isHiddenKey]
                guard let recorrido = fm.enumerator(at: c, includingPropertiesForKeys: claves, options: [.skipsPackageDescendants]) else {
                    error = "no se puede recorrer la carpeta"
                    return
                }
                let base = c.standardizedFileURL.path
                var vistos = Set<String>()
                for case let u as URL in recorrido {
                    let fichero = u.lastPathComponent
                    let v = try? u.resourceValues(forKeys: Set(claves))
                    var real = u
                    var sinBajar = false
                    if let n = nombreSinDescargar(fichero) {
                        real = u.deletingLastPathComponent().appendingPathComponent(n)
                        sinBajar = true
                    } else if fichero.hasPrefix(".") {
                        if v?.isRegularFile != true { recorrido.skipDescendants() }     // carpetas ocultas, fuera
                        continue
                    }
                    guard real.pathExtension.lowercased() == "pdf", sinBajar || v?.isRegularFile == true else { continue }
                    let clave = real.standardizedFileURL.path
                    guard !vistos.contains(clave) else { continue }
                    vistos.insert(clave)
                    if !sinBajar, let estado = v?.ubiquitousItemDownloadingStatus, estado == .notDownloaded { sinBajar = true }
                    let dentroDe = real.standardizedFileURL.deletingLastPathComponent().path
                    var relativa = ""
                    if dentroDe.hasPrefix(base) {
                        relativa = String(dentroDe.dropFirst(base.count)).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                    }
                    res.append(DocumentoICloud(url: real, nombre: real.deletingPathExtension().lastPathComponent, carpeta: relativa,
                                               bytes: Int64(v?.fileSize ?? 0), fecha: v?.contentModificationDate,
                                               descargado: !sinBajar))
                    if res.count >= maximo { break }
                }
            }
            if let f = fallo { error = f.localizedDescription }
            res.sort { a, b in
                if a.carpeta != b.carpeta { return a.carpeta.localizedStandardCompare(b.carpeta) == .orderedAscending }
                return a.nombre.localizedStandardCompare(b.nombre) == .orderedAscending
            }
            return (documentos: res, error: error)
        }
    }

    // MARK: - Traer y llevar

    /// La copia de la caché de un PDF de iCloud (la que lee la pestaña): una carpeta por fichero de iCloud (por su ruta), con
    /// el nombre del fichero
    static func cache(para url: URL) -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("TCEE-iCloud")
        var h: UInt64 = 1469598103934665603             // FNV-1a de la ruta: un nombre de carpeta corto y fijo
        for b in url.standardizedFileURL.path.utf8 {
            h ^= UInt64(b)
            h = h &* 1099511628211
        }
        return base.appendingPathComponent(String(h, radix: 36)).appendingPathComponent(url.lastPathComponent)
    }

    /// Trae `url` (de `carpeta`) a `local`, coordinado: si no está en el iPad, iCloud lo descarga antes (puede tardar). nil si
    /// salió bien; si no, lo que pasó. En `cola`
    static func traer(_ url: URL, carpeta: URL, a local: URL) -> String? {
        return dentro(carpeta) {
            let fm = FileManager.default
            try? fm.startDownloadingUbiquitousItem(at: url)
            var fallo: NSError?
            var error: String?
            NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: url, options: [.withoutChanges], error: &fallo) { c in
                do {
                    try fm.createDirectory(at: local.deletingLastPathComponent(), withIntermediateDirectories: true)
                    let temporal = local.deletingLastPathComponent().appendingPathComponent(".llegando-" + UUID().uuidString)
                    try fm.copyItem(at: c, to: temporal)
                    guard GuardarMarcas.pareceUnPDF(temporal) else {
                        try? fm.removeItem(at: temporal)
                        error = "lo que ha llegado de iCloud no parece un PDF entero"
                        return
                    }
                    if fm.fileExists(atPath: local.path) {
                        _ = try fm.replaceItemAt(local, withItemAt: temporal)
                    } else {
                        try fm.moveItem(at: temporal, to: local)
                    }
                } catch let e {
                    error = e.localizedDescription
                }
            }
            if let f = fallo { error = f.localizedDescription }
            return error
        }
    }

    /// El sitio de la primera copia de un original: «<nombre> (copia iPad).pdf» o, si ya hay uno (en el iPad o aún en la
    /// nube), «<nombre> (copia iPad 2).pdf», «… 3»…, como hacía la Mesa del Mac. Dentro de la carpeta, con su permiso
    static func copiaLibre(de original: URL) -> URL {
        let fm = FileManager.default
        let carpeta = original.deletingLastPathComponent()
        let nombre = original.deletingPathExtension().lastPathComponent
        for k in 1...999 {
            let n = nombre + (k == 1 ? senal : " (copia iPad \(k))")
            let u = carpeta.appendingPathComponent(n + ".pdf")
            let nube = carpeta.appendingPathComponent("." + n + ".pdf.icloud")
            if !fm.fileExists(atPath: u.path) && !fm.fileExists(atPath: nube.path) { return u }
        }
        return carpeta.appendingPathComponent(nombre + senal + " " + String(UUID().uuidString.prefix(8)) + ".pdf")
    }

    /// Lleva `local` (la copia de la caché, ya con las marcas guardadas) a iCloud, a la copia de la pestaña (`destino`, que
    /// la primera vez se crea). Coordinado: escribe al lado y sustituye de una vez (si sale mal a medias, lo de antes sigue
    /// entero). Adónde ha ido, o lo que pasó. En `cola`
    static func llevar(_ local: URL, origen o: OrigenICloud) -> (destino: URL?, error: String?) {
        return dentro(o.carpeta) {
            let fm = FileManager.default
            let destino = o.destino
            var fallo: NSError?
            var error: String?
            NSFileCoordinator(filePresenter: nil).coordinate(writingItemAt: destino, options: [.forReplacing], error: &fallo) { c in
                do {
                    let temporal = c.deletingLastPathComponent().appendingPathComponent(".tcee-" + UUID().uuidString + ".pdf")
                    try fm.copyItem(at: local, to: temporal)
                    if fm.fileExists(atPath: c.path) {
                        _ = try fm.replaceItemAt(c, withItemAt: temporal)
                    } else {
                        try fm.moveItem(at: temporal, to: c)
                    }
                } catch let e {
                    error = e.localizedDescription
                }
            }
            if let f = fallo { error = f.localizedDescription }
            return (destino: error == nil ? destino : nil, error: error)
        }
    }
}
