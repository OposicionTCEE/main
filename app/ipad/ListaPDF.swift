// La app del iPad (0.58, F6; main/VISOR.md §13) · La lista de los PDF que hay en los Documentos de la app.
//
// En el simulador, los copia ahí scripts/instalar_ipad.sh (los PDF compilados de unos temas); en el iPad, también se pueden
// añadir con la app Archivos (En mi iPad › TCEE: Info.plist lleva UIFileSharingEnabled). Un toque abre el PDF en una pestaña
// (o pone la suya, si ya está abierto: lleva una marca). Se vuelve a leer al volver a la lista, al tirar de ella hacia abajo y
// al volver la app al frente.
// Desde la 0.61.1, debajo, los PDF de una carpeta de iCloud Drive que elige el usuario (ICloudTactil.swift): la primera fila
// la elige (o elige otra; deslizándola, se olvida); los PDF que aún no están en el iPad llevan la nube y se descargan al
// abrirlos (mientras, la rueda). Se leen aparte, en la cola de iCloud, porque pueden tardar.

import UIKit

/// Un PDF de la carpeta: dónde está, su nombre sin «.pdf», su carpeta dentro de Documentos («» si está en ella), sus bytes y
/// su fecha
struct DocumentoListado {
    let url: URL
    let nombre: String
    let carpeta: String
    let bytes: Int64
    let fecha: Date?
}

enum DocumentosTactil {
    /// Los Documentos de la app
    static var carpeta: URL {
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    /// Como mucho, cuántos se listan
    static let maximo = 2000

    /// Los PDF de `carpeta` y de sus carpetas (sin los ocultos), por nombre, como los ordena el Finder
    static func lista(en carpeta: URL) -> [DocumentoListado] {
        let fm = FileManager.default
        let claves: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]
        guard let recorrido = fm.enumerator(at: carpeta, includingPropertiesForKeys: claves,
                                            options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return [] }
        let base = carpeta.standardizedFileURL.path
        var res: [DocumentoListado] = []
        for case let u as URL in recorrido {
            guard u.pathExtension.lowercased() == "pdf" else { continue }
            let v = try? u.resourceValues(forKeys: Set(claves))
            guard v?.isRegularFile == true else { continue }
            let dentro = u.standardizedFileURL.deletingLastPathComponent().path
            var relativa = ""
            if dentro.hasPrefix(base) {
                relativa = String(dentro.dropFirst(base.count)).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            }
            res.append(DocumentoListado(url: u, nombre: u.deletingPathExtension().lastPathComponent, carpeta: relativa,
                                        bytes: Int64(v?.fileSize ?? 0), fecha: v?.contentModificationDate))
            if res.count >= maximo { break }
        }
        res.sort { $0.nombre.localizedStandardCompare($1.nombre) == .orderedAscending }
        return res
    }

    /// «2,4 MB» o «850 KB»
    static func tamano(_ bytes: Int64) -> String {
        let mb = Double(bytes) / 1_048_576
        if mb >= 1 { return String(format: "%.1f MB", mb).replacingOccurrences(of: ".", with: ",") }
        return "\(max(1, Int((Double(bytes) / 1024).rounded()))) KB"
    }
}

final class ListaPDF: UIView, UITableViewDataSource, UITableViewDelegate {
    var alElegir: (URL) -> Void = { _ in }
    /// 0.61.1: un PDF de la carpeta de iCloud elegido, elegir la carpeta (u otra) y olvidarla
    var alElegirICloud: (DocumentoICloud) -> Void = { _ in }
    var alElegirCarpeta: () -> Void = {}
    var alOlvidarCarpeta: () -> Void = {}
    private let tabla = UITableView(frame: .zero, style: .insetGrouped)
    private var documentos: [DocumentoListado] = []
    private var abiertos = Set<String>()
    private static let identificador = "pdf"
    /// 0.61.1: la carpeta de iCloud (nil: sin elegir), sus PDF, si se está leyendo, lo que falló al leerla, la vez de la
    /// última lectura (lo de una lectura vieja no vale) y los PDF que se están trayendo de iCloud
    private var carpetaICloud: URL?
    private var deICloud: [DocumentoICloud] = []
    private var leyendoICloud = false
    private var falloICloud: String?
    private var vezICloud = 0
    private var trayendo = Set<String>()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.systemGroupedBackground
        tabla.dataSource = self
        tabla.delegate = self
        tabla.register(UITableViewCell.self, forCellReuseIdentifier: ListaPDF.identificador)
        let refresco = UIRefreshControl()
        refresco.addTarget(self, action: #selector(refrescar(_:)), for: .valueChanged)
        tabla.refreshControl = refresco
        addSubview(tabla)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        tabla.frame = bounds
    }

    /// Cuántos PDF hay en la lista (los del iPad)
    var cuenta: Int { documentos.count }

    /// Vuelve a leer la carpeta; `abiertos`, las rutas de los PDF que ya tienen pestaña (llevan una marca). Desde la 0.61.1,
    /// también la de iCloud, aparte
    func recargar(abiertos: Set<String>) {
        self.abiertos = abiertos
        documentos = DocumentosTactil.lista(en: DocumentosTactil.carpeta)
        tabla.reloadData()
        leerICloud()
    }

    /// 0.61.1: la carpeta de iCloud, en la cola de iCloud; al acabar, su sección
    private func leerICloud() {
        vezICloud += 1
        let vez = vezICloud
        let nueva = ICloudTactil.carpeta()
        if nueva?.standardizedFileURL != carpetaICloud?.standardizedFileURL {
            deICloud = []               // otra carpeta: fuera las filas de la de antes mientras se lee la nueva
            falloICloud = nil
        }
        carpetaICloud = nueva
        guard let c = carpetaICloud else {
            deICloud = []
            leyendoICloud = false
            falloICloud = nil
            tabla.reloadData()
            return
        }
        leyendoICloud = true
        tabla.reloadData()
        let t0 = Medidas.ahora()
        ICloudTactil.cola.async { [weak self] in
            let r = ICloudTactil.lista(en: c)
            let ms = Medidas.ahora() - t0
            DispatchQueue.main.async { [weak self] in
                guard let self = self, self.vezICloud == vez else { return }
                self.deICloud = r.documentos
                self.falloICloud = r.error
                self.leyendoICloud = false
                let sinBajar = r.documentos.filter { !$0.descargado }.count
                RegistroTactil.anotar("icloud lista: \(r.documentos.count) PDF (\(sinBajar) sin descargar) en \(Medidas.ms(ms))"
                                      + (r.error == nil ? "" : "; no se pudo leer entera"))
                self.tabla.reloadData()
            }
        }
    }

    /// 0.61.1: un PDF de iCloud que se está trayendo (la rueda en su fila) o ya no
    func ponerTrayendo(_ url: URL, _ si: Bool) {
        let r = MesaTactil.ruta(url)
        if si { trayendo.insert(r) } else { trayendo.remove(r) }
        tabla.reloadData()
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        return 2
    }

    /// 0.61.1: en la de iCloud, la primera fila elige la carpeta; después, sus PDF (o, mientras se lee, una fila que lo dice)
    private var filasICloud: Int {
        guard carpetaICloud != nil else { return 1 }
        if leyendoICloud && deICloud.isEmpty { return 2 }
        return 1 + deICloud.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 0 ? documentos.count : filasICloud
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if section == 0 { return "Documentos del iPad: \(documentos.count) PDF" }
        guard let c = carpetaICloud else { return "iCloud Drive" }
        let cuantos = leyendoICloud && deICloud.isEmpty ? "leyendo…" : "\(deICloud.count) PDF"
        return "iCloud: \(ICloudTactil.nombre(c)) · \(cuantos)"
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        if section == 0 {
            if documentos.isEmpty {
                return "Aún no hay ningún PDF en el iPad. La tarea del simulador copia aquí los de unos temas; también se pueden "
                    + "añadir con la app Archivos: En mi iPad › TCEE."
            }
            return "Un toque abre el PDF en una pestaña. Para añadir más: la app Archivos, En mi iPad › TCEE."
        }
        if let f = falloICloud { return "No se ha podido leer entera la carpeta: \(f)" }
        guard carpetaICloud != nil else {
            return "Elige una carpeta de iCloud Drive (la de los PDF de los temas, por ejemplo) para abrir sus PDF desde aquí."
        }
        return "De prueba, como la Mesa del Mac hasta la 0.60.2: el original no se toca; las marcas se guardan en «… (copia iPad)», "
            + "junto a él, y la pestaña pasa a ser esa copia. Los de la nube se descargan al abrirlos."
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let celda = tableView.dequeueReusableCell(withIdentifier: ListaPDF.identificador, for: indexPath)
        celda.accessoryView = nil
        if indexPath.section == 1 {
            return celdaICloud(celda, indexPath.row)
        }
        guard indexPath.row < documentos.count else { return celda }
        let d = documentos[indexPath.row]
        var c = celda.defaultContentConfiguration()
        c.text = d.nombre
        var detalle = DocumentosTactil.tamano(d.bytes)
        if !d.carpeta.isEmpty { detalle = d.carpeta + " · " + detalle }
        c.secondaryText = detalle
        c.image = UIImage(systemName: "doc.richtext")
        celda.contentConfiguration = c
        celda.accessoryType = abiertos.contains(MesaTactil.ruta(d.url)) ? .checkmark : .disclosureIndicator
        return celda
    }

    /// 0.61.1: una fila de la sección de iCloud
    private func celdaICloud(_ celda: UITableViewCell, _ fila: Int) -> UITableViewCell {
        var c = celda.defaultContentConfiguration()
        celda.accessoryType = .none
        if fila == 0 {
            c.text = carpetaICloud == nil ? "Elegir una carpeta de iCloud…" : "Elegir otra carpeta…"
            c.textProperties.color = tintColor
            c.image = UIImage(systemName: "folder.badge.plus")
            celda.contentConfiguration = c
            return celda
        }
        let i = fila - 1
        guard i < deICloud.count else {
            c.text = "Leyendo la carpeta de iCloud…"
            c.textProperties.color = UIColor.secondaryLabel
            celda.contentConfiguration = c
            let rueda = UIActivityIndicatorView(style: .medium)
            rueda.startAnimating()
            celda.accessoryView = rueda
            return celda
        }
        let d = deICloud[i]
        c.text = d.nombre
        var detalle = d.descargado ? DocumentosTactil.tamano(d.bytes) : "En iCloud: se descarga al abrirlo"
        if !d.carpeta.isEmpty { detalle = d.carpeta + " · " + detalle }
        c.secondaryText = detalle
        c.image = UIImage(systemName: d.descargado ? "doc.richtext" : "icloud.and.arrow.down")
        celda.contentConfiguration = c
        let r = MesaTactil.ruta(d.url)
        if trayendo.contains(r) {
            let rueda = UIActivityIndicatorView(style: .medium)
            rueda.startAnimating()
            celda.accessoryView = rueda
        } else {
            celda.accessoryType = abiertos.contains(r) ? .checkmark : .disclosureIndicator
        }
        return celda
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 1 {
            if indexPath.row == 0 {
                alElegirCarpeta()
            } else if indexPath.row - 1 < deICloud.count {
                let d = deICloud[indexPath.row - 1]
                if !trayendo.contains(MesaTactil.ruta(d.url)) { alElegirICloud(d) }
            }
            return
        }
        guard indexPath.row < documentos.count else { return }
        alElegir(documentos[indexPath.row].url)
    }

    /// 0.61.1: deslizar la fila de la carpeta de iCloud: olvidarla
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard indexPath.section == 1, indexPath.row == 0, carpetaICloud != nil else { return nil }
        let olvidar = UIContextualAction(style: .destructive, title: "Olvidar") { [weak self] _, _, hecho in
            self?.alOlvidarCarpeta()
            hecho(true)
        }
        return UISwipeActionsConfiguration(actions: [olvidar])
    }

    @objc private func refrescar(_ r: UIRefreshControl) {
        recargar(abiertos: abiertos)
        r.endRefreshing()
    }
}
