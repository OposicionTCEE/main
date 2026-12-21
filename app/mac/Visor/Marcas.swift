// Visor propio · Marcas (F4, desde la 0.48; main/VISOR.md §7b). Sin PDFium: lo que el visor sabe de las marcas que ya trae
// un PDF (las anotaciones de Acrobat, de Vista Previa o de la Mesa) y cómo se dibujan.
//
// - MarcaPDF: una marca leída del PDF, como la cuenta MesaMac.marcasLeidas a la página (el mismo id: su /NM o, sin él,
//   «p<página>-<Tipo>-<x0>,<y0>,<x1>,<y1>», el que busca scripts/mesa_guardar.py), en el espacio del PDF (I3). Las lee el
//   motor (Motor.swift, `DocumentoPDFium.marcas` y `LectorMarcas`); `Marcas` las junta, las busca bajo un punto y las pasa
//   al puente.
// - ColorMarca: la regla de los colores de la página (mesa.js, `nombreColor` y `hexDe`), copiada tal cual: el usuario pidió
//   el 20/12/2026 que una marca se vea igual venga de donde venga («mostrarlo de la forma en la que se haría si este se
//   hiciese en nuestro visor»), así que el motor quita a los subrayados y tachados el dibujo de su programa y PDFium los
//   dibuja con el color de la Mesa que les da esta regla (solo en la memoria: el fichero no cambia). Las dos copias de la
//   regla se prueban con los mismos casos (PruebasMarcas.swift y app/pruebas/ver_mesa.js).
// - Resaltados (desde la 0.48.1): no los dibuja PDFium, sino la Mesa, encima de la página que dibuja PDFium: cada marca de
//   una vez, con sus renglones cortados a mitad de lo que se pisan (`Marcas.franjas`, `MarcaPintada`, `PintorMarcas`).
//   PDFium pintaba renglón a renglón, y donde dos se pisaban el color iba dos veces (las bandas de los escaneados con OCR).
//   Desde la 0.49, también los subrayados y los tachados, con la raya de PDFium (1 punto; el subrayado, a 1 punto del borde
//   de abajo del renglón; el tachado, en su mitad), y las marcas sin guardar: `CambioMarca` y `DiarioMarcas` (lo que ha
//   cambiado de cada una) y `Marcas.aplicar` (la lista con el diario puesto).
// - AdornoMarca, VistaContorno y VistaSenal: lo que el visor dibuja encima de la página (el contorno de la marca elegida y la
//   señal de las que tienen comentario).
// - ControlesMesa y CapaControles: la paleta y el menú de la Mesa son de la app (TCEE.swift: PaletaMesa, MenuMesa); por I2
//   entran por este protocolo, y el visor los pone en su capa, encima de la página.

import AppKit

/// 0.48: un renglón de una marca (o el recuadro de una nota, un cuadro de texto o una marca de otro tipo), con su página
/// (desde 1), en el espacio del PDF
struct LineaMarca: Equatable {
    let pagina: Int
    let caja: CGRect
}

/// 0.48: una marca del PDF: una anotación o, si varias de varias páginas llevan el mismo /NM, todas juntas
struct MarcaPDF: Equatable {
    var id: String
    /// El /Subtype: Highlight, Underline, StrikeOut, FreeText, Text, Squiggly, Ink…
    var clase: String
    /// resaltado, subrayado, tachado, texto (un cuadro de texto), nota u otra, como MesaMac.marcasLeidas
    var tipo: String
    var lineas: [LineaMarca]
    /// #RRGGBB: el de su programa (en un cuadro de texto, el de la letra); "" si no se sabe
    var color: String
    var comentario: String
    /// El texto de debajo (las de renglones) o el suyo (un cuadro de texto)
    var texto: String
    var autor: String
    /// La letra de un cuadro de texto
    var tamano: Double?
    /// Escondida en el PDF (/F con el bit Hidden): se lista, pero no se pulsa
    var oculta: Bool = false

    var paginas: [Int] { Array(Set(lineas.map { $0.pagina })).sorted() }
}

enum Marcas {
    /// Las clases que lee la Mesa y su tipo (MesaMac.marcasLeidas); las demás (enlaces, campos, ventanitas…), fuera
    static let tipos: [String: String] = [
        "Highlight": "resaltado", "Underline": "subrayado", "StrikeOut": "tachado", "FreeText": "texto", "Text": "nota",
        "Squiggly": "otra", "Ink": "otra", "Square": "otra", "Circle": "otra", "Line": "otra",
        "Polygon": "otra", "PolyLine": "otra", "Stamp": "otra", "Caret": "otra",
    ]
    static let deLineas: Set<String> = ["resaltado", "subrayado", "tachado"]
    /// Como MesaMac.marcasLeidas: como mucho tantas marcas por documento
    static let maximo = 3000

    /// El id de una anotación sin /NM: su página, su clase y su /Rect con un decimal (MesaMac.idDeRespaldo y `uno` de
    /// mesa_guardar.py, que además la encuentra con un punto de margen)
    static func idDeRespaldo(pagina: Int, clase: String, _ r: CGRect) -> String {
        let b = r.standardized
        return "p\(pagina)-\(clase)-" + [b.minX, b.minY, b.maxX, b.maxY].map { String(format: "%.1f", Double($0) + 0.0) }
            .joined(separator: ",")
    }

    /// Junta las de varias páginas con el mismo id (en el orden en que salen), con sus renglones y su texto, como
    /// MesaMac.marcasLeidas; como mucho `maximo`
    static func juntar(_ sueltas: [MarcaPDF], maximo: Int = Marcas.maximo) -> [MarcaPDF] {
        var lista: [MarcaPDF] = []
        var sitio: [String: Int] = [:]
        for m in sueltas {
            if let k = sitio[m.id] {
                lista[k].lineas += m.lineas
                if !m.texto.isEmpty { lista[k].texto += (lista[k].texto.isEmpty ? "" : " ") + m.texto }
                continue
            }
            guard lista.count < maximo else { continue }
            sitio[m.id] = lista.count
            lista.append(m)
        }
        return lista
    }

    /// La marca de una página bajo un punto (espacio del PDF): la de más arriba (la última), con `holgura` puntos de margen;
    /// las de renglones, por sus renglones (no por el recuadro entero, que en un párrafo coge el principio y el final de
    /// renglones sin marcar). Las escondidas no cuentan.
    static func enPunto(_ marcas: [MarcaPDF], indices: [Int], pagina: Int, _ p: CGPoint, holgura: CGFloat = 2) -> MarcaPDF? {
        for k in indices.reversed() where k >= 0 && k < marcas.count {
            let m = marcas[k]
            guard !m.oculta else { continue }
            for l in m.lineas where l.pagina == pagina && l.caja.standardized.insetBy(dx: -holgura, dy: -holgura).contains(p) {
                return m
            }
        }
        return nil
    }

    /// Las marcas de cada página: sus números en la lista (para buscar bajo un punto sin recorrerlas todas)
    static func porPagina(_ marcas: [MarcaPDF]) -> [Int: [Int]] {
        var r: [Int: [Int]] = [:]
        for (k, m) in marcas.enumerated() {
            for p in m.paginas { r[p, default: []].append(k) }
        }
        return r
    }

    /// Lo de una página (sus renglones) unido: el ancla del menú de una marca, como `anclaDe` de mesa.js
    static func ancla(_ m: MarcaPDF) -> LineaMarca? {
        guard let p = m.lineas.first?.pagina else { return nil }
        let cajas = m.lineas.filter { $0.pagina == p }.map { $0.caja.standardized }
        guard let primera = cajas.first else { return nil }
        return LineaMarca(pagina: p, caja: cajas.dropFirst().reduce(primera) { $0.union($1) })
    }

    /// Un recuadro de una página para la página web: {pagina, x, y, ancho, alto}, con dos decimales (MesaMac.caja)
    static func caja(_ r: CGRect, pagina: Int) -> [String: Any] {
        func d(_ v: CGFloat) -> Double {
            let x = Double(v)
            return x.isFinite ? (x * 100).rounded() / 100 : 0
        }
        let b = r.standardized
        return ["pagina": pagina, "x": d(b.minX), "y": d(b.minY), "ancho": d(b.width), "alto": d(b.height)]
    }

    /// {pagina, x, y, ancho, alto} de la página web → página (desde 1) y recuadro del PDF (MesaMac.zona); nil si falta algo
    static func zona(_ d: [String: Any]) -> LineaMarca? {
        func num(_ k: String) -> CGFloat? {
            guard let v = (d[k] as? NSNumber)?.doubleValue, v.isFinite else { return nil }
            return CGFloat(v)
        }
        guard let k = (d["pagina"] as? NSNumber)?.intValue, k >= 1, let x = num("x"), let y = num("y"),
              let w = num("ancho"), let h = num("alto"), w >= 0, h >= 0 else { return nil }
        return LineaMarca(pagina: k, caja: CGRect(x: x, y: y, width: w, height: h))
    }

    /// Una marca como la cuenta MesaMac.marcasLeidas a la página (deLaEnvoltura de mesa.js)
    static func diccionario(_ m: MarcaPDF) -> [String: Any] {
        var e: [String: Any] = ["id": m.id, "tipo": m.tipo, "clase": m.clase, "color": m.color,
                                "lineas": m.lineas.map { caja($0.caja, pagina: $0.pagina) },
                                "texto": String(m.texto.prefix(4000)), "comentario": m.comentario, "autor": m.autor]
        if m.tipo == "texto" { e["tamano"] = m.tamano ?? 12 }
        return e
    }

    /// El tamaño de la letra y su color en el /DA de un cuadro de texto («/Helv 12 Tf 0.11 0.11 0.12 rg»); nil lo que no esté
    static func letra(deDA da: String) -> (tamano: Double?, color: String?) {
        let partes = da.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\r" || $0 == "\t" }).map(String.init)
        var tamano: Double? = nil
        var color: String? = nil
        for (i, x) in partes.enumerated() {
            if x == "Tf", i >= 1, let v = Double(partes[i - 1]), v > 0, v < 1000 { tamano = v }
            if x == "rg", i >= 3, let r = Double(partes[i - 3]), let g = Double(partes[i - 2]), let b = Double(partes[i - 1]) {
                color = ColorMarca.hex(r, g, b)
            }
            if x == "g", i >= 1, let v = Double(partes[i - 1]) { color = ColorMarca.hex(v, v, v) }
        }
        return (tamano, color)
    }

    /// 0.49: la clase (/Subtype) de un tipo de la página web, para las que pinta la Mesa (un mensaje es un resaltado; en 0.9 se
    /// llamaba encargo); nil en las demás (notas y cuadros de texto: 0.51)
    static func claseDe(tipo: String) -> String? {
        switch tipo {
        case "resaltado", "mensaje", "encargo": return "Highlight"
        case "subrayado": return "Underline"
        case "tachado": return "StrikeOut"
        default: return nil
        }
    }

    /// 0.49: la lista de marcas de un documento con su diario puesto: las del PDF sin las borradas, con su versión nueva
    /// (que conserva el texto de debajo y el autor, si la nueva no los trae) o su comentario nuevo, y después las nuevas, en
    /// el orden en que se hicieron
    static func aplicar(_ d: DiarioMarcas, a lista: [MarcaPDF]) -> [MarcaPDF] {
        guard !d.vacio else { return lista }
        var r: [MarcaPDF] = []
        var vistas = Set<String>()
        for m in lista {
            vistas.insert(m.id)
            switch d[m.id] {
            case .none:
                r.append(m)
            case .some(.borrada):
                continue
            case .some(.comentario(let c)):
                var x = m
                x.comentario = c
                r.append(x)
            case .some(.dibujo(let x)):
                var y = x
                if y.texto.isEmpty { y.texto = m.texto }
                if y.autor.isEmpty { y.autor = m.autor }
                r.append(y)
            }
        }
        for m in d.dibujos where !vistas.contains(m.id) { r.append(m) }
        return r
    }

    /// 0.49: los renglones de un resaltado, página a página (en el orden en que salen), como los pinta la Mesa (`franjas`)
    static func franjasPorPagina(_ lineas: [LineaMarca]) -> [LineaMarca] {
        var paginas: [Int] = []
        var cajas: [Int: [CGRect]] = [:]
        for l in lineas {
            if cajas[l.pagina] == nil { paginas.append(l.pagina) }
            cajas[l.pagina, default: []].append(l.caja)
        }
        var r: [LineaMarca] = []
        for p in paginas {
            for c in franjas(cajas[p] ?? []) { r.append(LineaMarca(pagina: p, caja: c)) }
        }
        return r
    }

    /// 0.49: una marca nueva o cambiada (del diario) tal como la pinta la Mesa en una página; nil si no es de texto o no
    /// tiene renglones en ella
    static func pintada(_ m: MarcaPDF, pagina p: Int) -> MarcaPintada? {
        guard let forma = FormaMarca.de(clase: m.clase),
              let d = ColorMarca.paraDibujar(clase: m.clase, color: m.color, comentario: m.comentario) else { return nil }
        let cajas = m.lineas.filter { $0.pagina == p }.map { $0.caja }
        guard !cajas.isEmpty else { return nil }
        return MarcaPintada(forma: forma, franjas: forma == .resaltado ? franjas(cajas) : cajas, hex: d.hex, opacidad: d.opacidad)
    }

    /// 0.48.1: los renglones de un resaltado tal como los pinta la Mesa (VISOR.md §7b, «Dibujo de los resaltados»), en el
    /// espacio del PDF, de arriba abajo y de izquierda a derecha:
    /// - los trozos de un mismo renglón (se pisan en altura al menos la mitad del más bajo de los dos) van en una franja, con
    ///   la altura de todos juntos y sus tramos unidos donde se tocan;
    /// - dos renglones que se pisan, también a lo ancho, se parten por la mitad de lo que se pisan, antes los más cercanos.
    /// Así ningún punto se pinta dos veces y cada renglón acaba a mitad de camino del de al lado: en los escaneados con OCR,
    /// Acrobat guarda renglones mucho más altos que el hueco entre ellos (22,4 puntos para 13 en el tema 9 de CECO). La
    /// misma regla, en Python, en scripts/visor/casos_marcas.py (`franjas`): si cambia aquí, cambia allí.
    static func franjas(_ cajas: [CGRect]) -> [CGRect] {
        struct Renglon {
            var abajo: CGFloat
            var arriba: CGFloat
            var tramos: [(CGFloat, CGFloat)]
            let orden: Int
        }
        var grupos: [Renglon] = []
        for c in cajas.prefix(2000) {
            let r = c.standardized
            guard r.width > 0, r.height > 0, r.minX.isFinite, r.maxX.isFinite, r.minY.isFinite, r.maxY.isFinite else { continue }
            var dentro = false
            for k in grupos.indices {
                let pisa = min(grupos[k].arriba, r.maxY) - max(grupos[k].abajo, r.minY)
                let menor = min(r.height, grupos[k].arriba - grupos[k].abajo)
                if pisa >= 0.5 * menor {
                    grupos[k].abajo = min(grupos[k].abajo, r.minY)
                    grupos[k].arriba = max(grupos[k].arriba, r.maxY)
                    grupos[k].tramos.append((r.minX, r.maxX))
                    dentro = true
                    break
                }
            }
            if !dentro {
                grupos.append(Renglon(abajo: r.minY, arriba: r.maxY, tramos: [(r.minX, r.maxX)], orden: grupos.count))
            }
        }
        for k in grupos.indices {
            let ordenados = grupos[k].tramos.sorted { a, b in a.0 != b.0 ? a.0 < b.0 : a.1 < b.1 }
            var unidos: [(CGFloat, CGFloat)] = []
            for t in ordenados {
                if let u = unidos.last, t.0 <= u.1 {
                    unidos[unidos.count - 1].1 = max(u.1, t.1)
                } else {
                    unidos.append(t)
                }
            }
            grupos[k].tramos = unidos
        }
        // de arriba abajo (el centro más alto primero); a igualdad, en el orden en que salieron
        grupos.sort { a, b in
            let ca = a.abajo + a.arriba
            let cb = b.abajo + b.arriba
            return ca != cb ? ca > cb : a.orden < b.orden
        }
        func aLoAncho(_ a: Renglon, _ b: Renglon) -> Bool {
            for x in a.tramos {
                for y in b.tramos where min(x.1, y.1) - max(x.0, y.0) > 0 { return true }
            }
            return false
        }
        // los pares que se pueden pisar (sus centros, a menos del renglón más alto), los más cercanos primero
        let maxAlto = grupos.map { $0.arriba - $0.abajo }.max() ?? 0
        var pares: [(CGFloat, Int, Int)] = []
        for i in grupos.indices {
            var j = i + 1
            while j < grupos.count {
                let d = (grupos[i].abajo + grupos[i].arriba - grupos[j].abajo - grupos[j].arriba) / 2
                if d > maxAlto { break }
                pares.append((d, i, j))
                j += 1
            }
        }
        pares.sort { a, b in a.0 != b.0 ? a.0 < b.0 : (a.1 != b.1 ? a.1 < b.1 : a.2 < b.2) }
        for (_, i, j) in pares where grupos[i].abajo < grupos[j].arriba && aLoAncho(grupos[i], grupos[j]) {
            let m = (grupos[i].abajo + grupos[j].arriba) / 2
            grupos[i].abajo = m
            grupos[j].arriba = m
        }
        var res: [CGRect] = []
        for g in grupos where g.arriba > g.abajo {
            for t in g.tramos where t.1 > t.0 {
                res.append(CGRect(x: t.0, y: g.abajo, width: t.1 - t.0, height: g.arriba - g.abajo))
            }
        }
        return res
    }
}

/// 0.49: cómo pinta la Mesa una marca de texto
enum FormaMarca: Equatable {
    case resaltado, subrayado, tachado

    /// La de un /Subtype (Highlight, Underline, StrikeOut); nil si no es una marca de texto
    static func de(clase: String) -> FormaMarca? {
        switch clase {
        case "Highlight": return .resaltado
        case "Underline": return .subrayado
        case "StrikeOut": return .tachado
        default: return nil
        }
    }
}

/// 0.48.1 (desde la 0.49, también subrayados y tachados): una marca de texto tal como la pinta la Mesa encima de la página
/// de PDFium: su forma, sus renglones en el espacio del PDF (en un resaltado, sus `Marcas.franjas`; en un subrayado o un
/// tachado, los del fichero o los de la página web), su color (#RRGGBB) y su opacidad (ColorMarca.paraDibujar)
struct MarcaPintada: Equatable {
    let forma: FormaMarca
    let franjas: [CGRect]
    let hex: String
    let opacidad: Double
}

/// 0.49: lo que ha cambiado de una marca sin guardar
enum CambioMarca: Equatable {
    /// La pinta la Mesa así: nueva, o una del PDF cambiada (resaltado, mensaje, subrayado o tachado)
    case dibujo(MarcaPDF)
    /// Solo su comentario: una nota o una marca de otro programa que ya traía el PDF (su dibujo no cambia)
    case comentario(String)
    /// Borrada: una que ya traía el PDF (las nuevas, al borrarlas, salen del diario)
    case borrada
}

/// 0.49: las marcas sin guardar de un documento y el orden en que se hicieron (el de pintarlas encima). Lo guarda la pestaña
/// (MesaLectura: sigue tras vaciarla, R3) y se lo da a su documento (DocumentoPDFium.ponerDiario: sigue tras reciclarlo, R2)
struct DiarioMarcas: Equatable {
    private(set) var cambios: [String: CambioMarca] = [:]
    private(set) var orden: [String] = []

    var vacio: Bool { cambios.isEmpty }

    subscript(id: String) -> CambioMarca? { cambios[id] }

    mutating func poner(_ id: String, _ c: CambioMarca) {
        if cambios[id] == nil { orden.append(id) }
        cambios[id] = c
    }

    mutating func quitar(_ id: String) {
        guard cambios.removeValue(forKey: id) != nil else { return }
        orden.removeAll { $0 == id }
    }

    /// Las nuevas o cambiadas que pinta la Mesa, en el orden en que se hicieron
    /// 0.50: lo que sigue sin guardar después de guardar en el fichero lo que había en `antes` (el diario al pedir guardar):
    /// lo cambiado mientras se guardaba. Lo que sigue igual ya está en el fichero; una marca dibujada en `antes` (guardada) y
    /// quitada del diario mientras tanto (era nueva y se borró) queda borrada, porque ahora sí está en él
    func trasGuardar(_ antes: DiarioMarcas) -> DiarioMarcas {
        var r = DiarioMarcas()
        for id in orden {
            guard let c = cambios[id], c != antes[id] else { continue }
            r.poner(id, c)
        }
        for id in antes.orden where cambios[id] == nil {
            if case .dibujo? = antes[id] { r.poner(id, .borrada) }
        }
        return r
    }

    var dibujos: [MarcaPDF] {
        orden.compactMap { id -> MarcaPDF? in
            if case .dibujo(let m)? = cambios[id] { return m }
            return nil
        }
    }
}

/// 0.48.1: pinta las marcas de texto en el mapa de bits en el que PDFium acaba de dibujar una página (BGRA de 32 bits en
/// orden pequeño, alfa premultiplicado, filas de arriba abajo: el de MotorPDFium). Cada marca, de una vez: lo suyo en un solo
/// trazado, relleno una sola vez. Un resaltado, sus franjas, multiplicando su color con su opacidad (como la apariencia de
/// Acrobat, un grupo transparente; ni bandas donde se tocaban ni rayas en las juntas); desde la 0.49, un subrayado o un
/// tachado, una raya de 1 punto por renglón, opaca, donde la pone PDFium (medido con la 8193: la del subrayado, de 0,5 a
/// 1,5 puntos sobre el borde de abajo del renglón; la del tachado, de 0,5 por debajo a 0,5 por encima de su mitad). Dos marcas
/// distintas que se pisan sí se suman, como en Acrobat. Sin PDFium: lo usa el motor tras cada FPDF_RenderPageBitmap y se
/// prueba solo (PruebasMarcas.swift).
enum PintorMarcas {
    static let formato = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
    /// 0.49: el grueso de la raya de un subrayado o un tachado, en puntos, y lo que sube la del subrayado (su centro) sobre el
    /// borde de abajo del renglón: los de PDFium (`GenerateUnderlineAP` y `GenerateStrikeOutAP`)
    static let grueso: CGFloat = 1
    static let subida: CGFloat = 1

    /// 0.49: lo que se rellena de una marca, en el espacio del PDF: las franjas de un resaltado; la raya de cada renglón de
    /// un subrayado o un tachado
    static func trazos(_ m: MarcaPintada) -> [CGRect] {
        switch m.forma {
        case .resaltado:
            return m.franjas
        case .subrayado:
            return m.franjas.map { CGRect(x: $0.minX, y: $0.minY + subida - grueso / 2, width: $0.width, height: grueso) }
        case .tachado:
            return m.franjas.map { CGRect(x: $0.minX, y: $0.midY - grueso / 2, width: $0.width, height: grueso) }
        }
    }

    /// Un recuadro del espacio PDF en el mapa: la página vista ocupa `tamano` píxeles desde `origen`, como en
    /// FPDF_RenderPageBitmap con start = origen, size = tamano y rotate = 0 (con su escala en cada eje, por si el redondeo
    /// del tamaño las deja algo distintas). .null si la página no tiene tamaño.
    static func enMapa(_ r: CGRect, geometria g: GeometriaPagina, origen: CGPoint, tamano: CGSize) -> CGRect {
        let visto = g.tamanoVisto
        guard visto.width > 0, visto.height > 0 else { return .null }
        let sx = tamano.width / visto.width
        let sy = tamano.height / visto.height
        let v = g.aVista(r)
        return CGRect(x: origen.x + v.minX * sx, y: origen.y + v.minY * sy, width: v.width * sx, height: v.height * sy)
    }

    /// Pinta `marcas` en `memoria` (`ancho` × `alto` píxeles, `fila` bytes por fila), en su orden. Devuelve cuántas pintó
    /// (las que caen fuera del mapa no cuentan).
    @discardableResult
    static func pintar(_ marcas: [MarcaPintada], en memoria: UnsafeMutableRawPointer, ancho: Int, alto: Int, fila: Int,
                       geometria: GeometriaPagina, origen: CGPoint, tamano: CGSize, espacio: CGColorSpace) -> Int {
        guard !marcas.isEmpty, ancho > 0, alto > 0, fila >= ancho * 4,
              let ctx = CGContext(data: memoria, width: ancho, height: alto, bitsPerComponent: 8, bytesPerRow: fila,
                                  space: espacio, bitmapInfo: formato) else { return 0 }
        // de arriba abajo, como el mapa de PDFium (la primera fila de la memoria es la de arriba)
        ctx.translateBy(x: 0, y: CGFloat(alto))
        ctx.scaleBy(x: 1, y: -1)
        ctx.setShouldAntialias(true)
        let mapa = CGRect(x: 0, y: 0, width: CGFloat(ancho), height: CGFloat(alto))
        var pintadas = 0
        for r in marcas {
            guard let rgb = ColorMarca.rgb(r.hex) else { continue }
            let camino = CGMutablePath()
            for f in trazos(r) {
                let c = enMapa(f, geometria: geometria, origen: origen, tamano: tamano)
                if !c.isNull, c.width > 0, c.height > 0, c.intersects(mapa) { camino.addRect(c) }
            }
            guard !camino.isEmpty else { continue }
            let partes: [CGFloat] = [CGFloat(rgb.0 / 255), CGFloat(rgb.1 / 255), CGFloat(rgb.2 / 255),
                                     CGFloat(max(0, min(1, r.opacidad)))]
            guard let color = CGColor(colorSpace: espacio, components: partes) else { continue }
            ctx.setBlendMode(r.forma == .resaltado ? .multiply : .normal)
            ctx.setFillColor(color)
            ctx.addPath(camino)
            ctx.fillPath(using: .winding)
            pintadas += 1
        }
        return pintadas
    }
}

/// 0.48: la regla de los colores de las marcas de la página (mesa.js: COLORES, RAYAS, PINCEL, nombreColor, hexDe y el
/// mensaje para un agente de deLaEnvoltura), copiada tal cual. Desde la 0.48, con el rojo entre los del pincel (el usuario,
/// 20/12/2026: «La mesa también debe tener color rojo») y con el tono, además de la distancia, para que los colores de otros
/// programas pasen a los de la Mesa (el amarillo de Acrobat y de Vista Previa, #FFC100, al de la Mesa).
enum ColorMarca {
    /// En el orden de mesa.js (cuenta para los empates de `nombre`)
    static let colores: [(String, String)] = [("amarillo", "#F2C94C"), ("verde", "#6FCF97"), ("azul", "#56CCF2"),
                                              ("magenta", "#D6336C"), ("rojo", "#E03131")]
    /// Las rayas de subrayar y tachar: el mismo color, más oscuro
    static let rayas: [(String, String)] = [("amarillo", "#D4A106"), ("verde", "#2B8A3E"), ("azul", "#1971C2"),
                                            ("magenta", "#C2255C"), ("rojo", "#E03131")]
    static let pincel = ["amarillo", "verde", "azul", "rojo"]
    static let tinta = "#1C1C1F"
    /// La de los resaltados de la Mesa (mesa_guardar.py, OPACIDAD; TCEE.swift, ColoresMesa.alfaSubrayado)
    static let opacidadResaltado = 0.45
    /// La distancia (en RGB) con la que un color ya es uno de la Mesa, y el tono (en grados), desde la 0.48
    static let distancia = 48.0
    static let tono = 25.0

    static func de(_ tabla: [(String, String)], _ nombre: String) -> String? { tabla.first { $0.0 == nombre }?.1 }

    /// #RRGGBB de un color con sus partes de 0 a 1
    static func hex(_ r: Double, _ g: Double, _ b: Double) -> String {
        func c(_ x: Double) -> Int { x.isFinite ? max(0, min(255, Int((x * 255).rounded()))) : 0 }
        return String(format: "#%02X%02X%02X", c(r), c(g), c(b))
    }

    static func esHex(_ s: String) -> Bool {
        let t = s.uppercased()
        guard t.count == 7, t.hasPrefix("#") else { return false }
        return t.dropFirst().allSatisfy { "0123456789ABCDEF".contains($0) }
    }

    /// Sus partes, de 0 a 255; nil si no es #RRGGBB
    static func rgb(_ s: String) -> (Double, Double, Double)? {
        guard esHex(s), let v = UInt32(s.dropFirst(), radix: 16) else { return nil }
        return (Double((v >> 16) & 0xFF), Double((v >> 8) & 0xFF), Double(v & 0xFF))
    }

    /// El tono (0–360) de un color lo bastante vivo (saturación y brillo de al menos 0,3); nil si es gris, oscuro o no es
    /// #RRGGBB. tonoDe de mesa.js
    static func tonoDe(_ s: String) -> Double? {
        guard let c = rgb(s) else { return nil }
        let r = c.0 / 255, g = c.1 / 255, b = c.2 / 255
        let mx = max(r, g, b), mn = min(r, g, b), d = mx - mn
        guard mx >= 0.3, d / mx >= 0.3 else { return nil }
        var h: Double
        if mx == r {
            h = ((g - b) / d).truncatingRemainder(dividingBy: 6)
        } else if mx == g {
            h = (b - r) / d + 2
        } else {
            h = (r - g) / d + 4
        }
        h *= 60
        if h < 0 { h += 360 }
        return h
    }

    /// El nombre de un color de la Mesa si el de la anotación se le parece; si no, el suyo (#RRGGBB). nombreColor de mesa.js:
    /// primero el más cercano de los de la Mesa (de resaltar y de rayas) si está a menos de `distancia`; si no (0.48), el del
    /// pincel de tono más cercano, si no se aparta más de `tono` grados
    static func nombre(_ hexOriginal: String, tipo: String) -> String {
        let h = hexOriginal.uppercased()
        guard let a = rgb(h) else { return tipo == "tachado" ? "rojo" : "amarillo" }
        var mejor: String? = nil
        var dist = Double.infinity
        for tabla in [colores, rayas] {
            for (n, c) in tabla {
                guard let b = rgb(c) else { continue }
                let dd = ((a.0 - b.0) * (a.0 - b.0) + (a.1 - b.1) * (a.1 - b.1) + (a.2 - b.2) * (a.2 - b.2)).squareRoot()
                if dd < dist {
                    dist = dd
                    mejor = n
                }
            }
        }
        if dist < distancia, let m = mejor { return m }
        if let t = tonoDe(h) {
            var cerca: String? = nil
            var dt = Double.infinity
            for n in pincel {
                guard let c = de(colores, n), let u = tonoDe(c) else { continue }
                let x = min(abs(t - u), 360 - abs(t - u))
                if x < dt {
                    dt = x
                    cerca = n
                }
            }
            if dt <= tono, let c = cerca { return c }
        }
        return h
    }

    /// El color con que se dibuja una marca de la página (hexDe de mesa.js), con su tipo y su color (nombre o #RRGGBB)
    static func hexDe(tipo: String, color: String) -> String {
        if tipo == "texto" { return esHex(color) ? color.uppercased() : tinta }
        if tipo == "mensaje" { return de(colores, "magenta")! }
        if tipo == "tachado" { return de(rayas, "rojo")! }
        let tabla = tipo == "subrayado" ? rayas : colores
        if let c = de(tabla, color) { return c }
        return esHex(color) ? color.uppercased() : de(tabla, "amarillo")!
    }

    /// Un mensaje para un agente: un resaltado (o un subrayado) cuyo comentario lo dice (MENSAJE y ENCARGO de mesa.js)
    static func esMensaje(_ comentario: String) -> Bool {
        let opciones: NSRegularExpression.Options = [.caseInsensitive, .dotMatchesLineSeparators]
        for patron in [#"^Mensaje para (?:un|el) agente(?:\s*\[([^\]]*)\])?:\s*(.*)$"#,
                       #"^Encargo para el (?:tema )?([34]\.[AB]\.\d+):\s*(.*)$"#] {
            guard let re = try? NSRegularExpression(pattern: patron, options: opciones) else { continue }
            if re.firstMatch(in: comentario, options: [], range: NSRange(comentario.startIndex..., in: comentario)) != nil {
                return true
            }
        }
        return false
    }

    /// 0.48: el color (#RRGGBB) y la opacidad con que el visor propio dibuja una anotación de la Mesa en vez del dibujo de su
    /// programa: lo que le haría la página (deLaEnvoltura, nombre y hexDe). Solo los resaltados, subrayados y tachados; las
    /// demás (cuadros de texto, notas, trazos, formas…) se quedan con el suyo: nil
    static func paraDibujar(clase: String, color: String, comentario: String) -> (hex: String, opacidad: Double)? {
        let tipo: String
        switch clase {
        case "Highlight": tipo = "resaltado"
        case "Underline": tipo = "subrayado"
        case "StrikeOut": tipo = "tachado"
        default: return nil
        }
        let opacidad = tipo == "resaltado" ? opacidadResaltado : 1
        if tipo != "tachado" && esMensaje(comentario) { return (de(colores, "magenta")!, opacidad) }
        return (hexDe(tipo: tipo, color: nombre(color, tipo: tipo)), opacidad)
    }
}

/// 0.48: lo que el visor pinta encima de una página por las marcas: el contorno de la elegida y la señal de un comentario
/// (un punto de su color al final de la marca, como SenalComentario de TCEE.swift). Recuadros en la página vista (puntos
/// desde su esquina de arriba a la izquierda), como lo seleccionado
struct AdornoMarca: Equatable {
    enum Clase: Equatable {
        case contorno
        case senal(String)      // #RRGGBB
    }
    let caja: CGRect
    let clase: Clase
}

/// 0.48: el contorno de la marca elegida, encima de todo: un filo del color de acento del Mac (1,5 puntos), sin relleno,
/// como RecuadroMesa en el visor de Apple. Lo dibuja el servidor de ventanas (sin imagen)
final class VistaContorno: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        needsDisplay = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override var wantsUpdateLayer: Bool { true }
    override var isOpaque: Bool { false }
    override func hitTest(_ punto: NSPoint) -> NSView? { nil }

    override func updateLayer() {
        guard let capa = layer else { return }
        capa.backgroundColor = nil
        capa.borderColor = NSColor.controlAccentColor.cgColor
        capa.borderWidth = 1.5
        capa.cornerRadius = 2
    }
}

/// 0.48: la señal de comentario: un punto de 8 puntos de su color con un filo blanco (SenalComentario de TCEE.swift)
final class VistaSenal: NSView {
    /// Su color (#RRGGBB)
    var hex = "#F2C94C" {
        didSet { if hex != oldValue { needsDisplay = true } }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        needsDisplay = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override var wantsUpdateLayer: Bool { true }
    override var isOpaque: Bool { false }
    override func hitTest(_ punto: NSPoint) -> NSView? { nil }

    override func updateLayer() {
        guard let capa = layer else { return }
        capa.backgroundColor = VistaSenal.color(hex)
        capa.borderColor = CGColor(gray: 1, alpha: 0.95)
        capa.borderWidth = 1
        capa.cornerRadius = bounds.width / 2
    }

    /// El color de un #RRGGBB (el amarillo de la Mesa si no lo es)
    static func color(_ hex: String) -> CGColor {
        guard let c = ColorMarca.rgb(hex) else { return CGColor(srgbRed: 0.95, green: 0.79, blue: 0.3, alpha: 1) }
        return CGColor(srgbRed: CGFloat(c.0 / 255), green: CGFloat(c.1 / 255), blue: CGFloat(c.2 / 255), alpha: 1)
    }
}

/// 0.48: la paleta y el menú de la Mesa (de la app, TCEE.swift: los mismos que con el visor de Apple). El visor los pone en
/// su capa de controles (CapaControles, volteada como VistaMesa) y les dice dónde ir; lo que se pulsa en ellos lo cuenta la
/// app a la página («herramienta» y «menu»), sin pasar por el visor
protocol ControlesMesa: AnyObject {
    var paleta: NSView { get }
    var menu: NSView { get }
    /// Si el menú está puesto (aunque se esté desvaneciendo, no)
    var menuVisible: Bool { get }
    /// La herramienta de la paleta, como la decide la página (mesaHerramienta)
    func ponerHerramienta(_ herramienta: String, modo: String, color: String)
    /// Los botones del menú, como los manda la página (mesaMenu)
    func ponerMenu(_ botones: [[String: Any]], modo: String, color: String)
    func aparecerMenu(animado: Bool)
    func ocultarMenu()
    /// Dónde puede ir la paleta al moverla (en la capa) y qué hacer al soltarla
    var limitesPaleta: (() -> NSRect)? { get set }
    var alMoverPaleta: (() -> Void)? { get set }
    /// El ratón (en la capa) sobre la paleta o el menú: ilumina el botón de debajo (nil: fuera de todos)
    func ratonEncima(_ punto: NSPoint?, en capa: NSView)
    /// Si el punto (en la capa) está en el asa de la paleta (para la mano abierta)
    func sobreAsa(_ punto: NSPoint, en capa: NSView) -> Bool
}

/// 0.48: la capa de los controles del visor (la paleta y el menú), encima de la vista de desplazamiento: volteada, como
/// VistaMesa (la paleta se mueve en coordenadas volteadas), y sin quedarse con el ratón fuera de sus controles
final class CapaControles: NSView {
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    override func hitTest(_ punto: NSPoint) -> NSView? {
        let v = super.hitTest(punto)
        return v === self ? nil : v
    }
}
