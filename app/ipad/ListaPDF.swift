// La app del iPad (0.58, F6; main/VISOR.md §13) · La lista de los PDF que hay en los Documentos de la app.
//
// En el simulador, los copia ahí scripts/instalar_ipad.sh (los PDF compilados de unos temas); en el iPad, también se pueden
// añadir con la app Archivos (En mi iPad › TCEE: Info.plist lleva UIFileSharingEnabled). Un toque abre el PDF en una pestaña
// (o pone la suya, si ya está abierto: lleva una marca). Se vuelve a leer al volver a la lista, al tirar de ella hacia abajo y
// al volver la app al frente.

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
    private let tabla = UITableView(frame: .zero, style: .insetGrouped)
    private let vacio = UILabel()
    private var documentos: [DocumentoListado] = []
    private var abiertos = Set<String>()
    private static let identificador = "pdf"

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
        vacio.numberOfLines = 0
        vacio.textAlignment = .center
        vacio.textColor = UIColor.secondaryLabel
        vacio.font = UIFont.preferredFont(forTextStyle: .body)
        vacio.text = "Aún no hay ningún PDF.\n\nLa tarea «Probar la app en el simulador de iPad» copia aquí los de unos temas. "
            + "También se pueden añadir con la app Archivos: En mi iPad › TCEE."
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        tabla.frame = bounds
    }

    /// Cuántos PDF hay en la lista
    var cuenta: Int { documentos.count }

    /// Vuelve a leer la carpeta; `abiertos`, las rutas de los PDF que ya tienen pestaña (llevan una marca)
    func recargar(abiertos: Set<String>) {
        self.abiertos = abiertos
        documentos = DocumentosTactil.lista(en: DocumentosTactil.carpeta)
        tabla.backgroundView = documentos.isEmpty ? vacio : nil
        tabla.reloadData()
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return documentos.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return documentos.isEmpty ? nil : "Documentos del iPad: \(documentos.count) PDF"
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        guard !documentos.isEmpty else { return nil }
        return "Un toque abre el PDF en una pestaña. Para añadir más: la app Archivos, En mi iPad › TCEE."
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let celda = tableView.dequeueReusableCell(withIdentifier: ListaPDF.identificador, for: indexPath)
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

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row < documentos.count else { return }
        alElegir(documentos[indexPath.row].url)
    }

    @objc private func refrescar(_ r: UIRefreshControl) {
        recargar(abiertos: abiertos)
        r.endRefreshing()
    }
}
