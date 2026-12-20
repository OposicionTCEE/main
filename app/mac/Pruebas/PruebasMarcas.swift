// Pruebas de las marcas del visor propio (desde la 0.48; main/VISOR.md §7b y §8). Sin PDFium, Marcas.swift: la regla de los
// colores (ColorMarca, con los casos sacados de la de mesa.js, su copia: ver_mesa.js prueba la de la página con el aviso
// «marcas»), el color con que se dibuja cada clase, el mensaje para un agente, el id de respaldo, juntar las de varias
// páginas, la marca bajo un punto, el ancla, la caja y la zona de la página web y la letra del /DA. Con PDFium, el motor con
// el PDF de CasosMarcas.swift (scripts/visor/casos_marcas.py): las marcas de una página con el dibujo de la Mesa
// (DocumentoPDFium.marcas), las del documento con el de su programa (MotorPDFium.leerMarcas, por tandas, juntas) y unos
// píxeles de la página dibujada (AnotacionesPDFium.homogeneizar).

import Foundation
import CoreGraphics

/// (color, tipo, nombre, color con que se dibuja): sacados de la regla de mesa.js (nombreColor y hexDe) el 20/12/2026
let casosColorMarca: [(String, String, String, String)] = [
    ("#FFC100", "resaltado", "amarillo", "#F2C94C"), ("#F2C94C", "resaltado", "amarillo", "#F2C94C"),
    ("#DB3425", "resaltado", "rojo", "#E03131"), ("#DB3424", "subrayado", "rojo", "#E03131"),
    ("#F86464", "tachado", "rojo", "#E03131"), ("#F86363", "tachado", "rojo", "#E03131"),
    ("#6FCF97", "subrayado", "verde", "#2B8A3E"), ("#1971C2", "subrayado", "azul", "#1971C2"),
    ("#FF8000", "resaltado", "amarillo", "#F2C94C"), ("#9B59B6", "resaltado", "#9B59B6", "#9B59B6"),
    ("#808080", "resaltado", "#808080", "#808080"), ("#d6336c", "resaltado", "magenta", "#D6336C"),
    ("#00CC66", "resaltado", "verde", "#6FCF97"), ("#40E0D0", "resaltado", "azul", "#56CCF2"),
    ("#E8A0B0", "resaltado", "rojo", "#E03131"), ("#3050FF", "subrayado", "#3050FF", "#3050FF"),
    ("#202020", "resaltado", "#202020", "#202020"), ("zzz", "tachado", "rojo", "#E03131"),
    ("", "resaltado", "amarillo", "#F2C94C"), ("#FFFF00", "nota", "amarillo", "#F2C94C"),
]

/// ColorMarca.paraDibujar: (clase, color, comentario, color esperado o "" si se queda con el suyo, opacidad)
let casosDibujoMarca: [(String, String, String, String, Double)] = [
    ("Highlight", "#FFC100", "", "#F2C94C", 0.45), ("Highlight", "#DB3425", "", "#E03131", 0.45),
    ("Underline", "#DB3425", "", "#E03131", 1), ("Underline", "#FFC100", "", "#D4A106", 1),
    ("StrikeOut", "#F86464", "", "#E03131", 1), ("StrikeOut", "#56CCF2", "", "#E03131", 1),
    ("Highlight", "#FFC100", "Mensaje para un agente [3.A.43]: revisar", "#D6336C", 0.45),
    ("Highlight", "#6FCF97", "mensaje para el agente: sin temas", "#D6336C", 0.45),
    ("Underline", "#FFC100", "Encargo para el 3.B.12: x", "#D6336C", 1),
    ("StrikeOut", "#F86464", "Mensaje para un agente: tachado", "#E03131", 1),
    ("Highlight", "#9B59B6", "", "#9B59B6", 0.45), ("Highlight", "#FFC100", "Un mensaje para un agente: no", "#F2C94C", 0.45),
    ("Ink", "#FFC100", "", "", 0), ("FreeText", "#1C1C1F", "", "", 0), ("Text", "#FFFF00", "", "", 0),
    ("Squiggly", "#FFC100", "", "", 0),
]

private func mismaCaja(_ a: CGRect, _ b: CGRect, _ e: CGFloat = 0.01) -> Bool {
    abs(a.minX - b.minX) <= e && abs(a.minY - b.minY) <= e && abs(a.maxX - b.maxX) <= e && abs(a.maxY - b.maxY) <= e
}

/// Si dos listas de marcas son iguales (los recuadros, con un margen de una centésima)
private func iguales(_ a: [MarcaPDF], _ b: [MarcaPDF]) -> String? {
    guard a.count == b.count else { return "\(a.count) marcas en vez de \(b.count)" }
    for (x, y) in zip(a, b) {
        guard x.id == y.id, x.clase == y.clase, x.tipo == y.tipo, x.color == y.color, x.comentario == y.comentario,
              x.texto == y.texto, x.autor == y.autor, x.tamano == y.tamano, x.oculta == y.oculta,
              x.lineas.count == y.lineas.count,
              zip(x.lineas, y.lineas).allSatisfy({ $0.pagina == $1.pagina && mismaCaja($0.caja, $1.caja) }) else {
            return "\(x.id) [\(x.tipo), \(x.color), «\(x.texto.prefix(30))», \(x.lineas.count) renglones] en vez de "
                + "\(y.id) [\(y.tipo), \(y.color), «\(y.texto.prefix(30))», \(y.lineas.count) renglones]"
        }
    }
    return nil
}

/// El color de un píxel (desde arriba a la izquierda) de una imagen, dibujándola en un contexto RGBA conocido
private func pixel(_ img: CGImage, _ x: Int, _ y: Int) -> (Int, Int, Int)? {
    let w = img.width, h = img.height
    guard x >= 0, y >= 0, x < w, y < h,
          let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                              space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    guard let datos = ctx.data else { return nil }
    let p = datos.assumingMemoryBound(to: UInt8.self)
    let k = y * w * 4 + x * 4
    return (Int(p[k]), Int(p[k + 1]), Int(p[k + 2]))
}

func probarMarcas(_ r: inout ResultadoPruebas) {
    // La regla de los colores (mesa.js: nombreColor y hexDe)
    var malos: [String] = []
    for (hex, tipo, nombre, dibujo) in casosColorMarca {
        let n = ColorMarca.nombre(hex, tipo: tipo)
        let d = ColorMarca.hexDe(tipo: tipo, color: n)
        if n != nombre || d != dibujo { malos.append("\(hex) \(tipo): \(n) \(d)") }
    }
    r.comprobar(malos.isEmpty, "0.48: los colores de otros programas, como los nombra y dibuja la página (mesa.js): \(malos)")
    r.comprobar(ColorMarca.tonoDe("#FF0000") == 0 && ColorMarca.tonoDe("#00FF00") == 120 && ColorMarca.tonoDe("#0000FF") == 240
                && ColorMarca.tonoDe("#FF00FF") == 300 && ColorMarca.tonoDe("#808080") == nil && ColorMarca.tonoDe("#202020") == nil
                && ColorMarca.tonoDe("nada") == nil,
                "0.48: el tono de un color vivo (0–360); de un gris, de uno oscuro o de lo que no es un color, ninguno")
    malos = []
    for (clase, hex, comentario, esperado, opacidad) in casosDibujoMarca {
        let d = ColorMarca.paraDibujar(clase: clase, color: hex, comentario: comentario)
        let bien = esperado.isEmpty ? d == nil : (d?.hex == esperado && d.map { abs($0.opacidad - opacidad) < 1e-9 } == true)
        if !bien { malos.append("\(clase) \(hex) «\(comentario)»: \(String(describing: d))") }
    }
    r.comprobar(malos.isEmpty, "0.48: el dibujo de la Mesa: resaltados (0,45), subrayados y tachados (siempre rojos), los "
                + "mensajes en magenta; las demás clases, con el suyo: \(malos)")
    r.comprobar(ColorMarca.esMensaje("Mensaje para un agente [3.A.43, 3.B.12]: algo\nen dos renglones")
                && ColorMarca.esMensaje("ENCARGO PARA EL TEMA 4.B.7: x") && !ColorMarca.esMensaje("Un mensaje para un agente:")
                && !ColorMarca.esMensaje(""),
                "0.48: el mensaje para un agente, como lo lee la página (MENSAJE y ENCARGO de mesa.js)")
    r.comprobar(ColorMarca.hex(0.11, 0.11, 0.12) == "#1C1C1F" && ColorMarca.hex(1, 0.757, 0) == "#FFC100"
                && ColorMarca.hex(2, -1, .nan) == "#FF0000",
                "0.48: un color con sus partes de 0 a 1, en #RRGGBB")

    // El id de respaldo, como MesaMac.idDeRespaldo y mesa_guardar.py
    let id1 = Marcas.idDeRespaldo(pagina: 2, clase: "StrikeOut", CGRect(x: 10, y: 20.06, width: 30.5, height: -5))
    let id2 = Marcas.idDeRespaldo(pagina: 1, clase: "Highlight", CGRect(x: -0.0, y: 0, width: 5, height: 5))
    r.comprobar(id1 == "p2-StrikeOut-10.0,15.1,40.5,20.1" && id2 == "p1-Highlight-0.0,0.0,5.0,5.0",
                "0.48: el id de una anotación sin /NM, con su /Rect normalizado y un decimal: \(id1), \(id2)")

    // Juntar, buscar bajo un punto, por páginas y el ancla
    func m(_ id: String, _ tipo: String, _ lineas: [(Int, CGRect)], texto: String = "", oculta: Bool = false) -> MarcaPDF {
        MarcaPDF(id: id, clase: "Highlight", tipo: tipo, lineas: lineas.map { LineaMarca(pagina: $0.0, caja: $0.1) },
                 color: "#FFC100", comentario: "", texto: texto, autor: "", tamano: nil, oculta: oculta)
    }
    let a1 = m("a", "resaltado", [(1, CGRect(x: 10, y: 100, width: 100, height: 12))], texto: "uno")
    let b1 = m("b", "resaltado", [(1, CGRect(x: 10, y: 80, width: 50, height: 12)), (1, CGRect(x: 10, y: 60, width: 30, height: 12))])
    let a2 = m("a", "resaltado", [(2, CGRect(x: 10, y: 700, width: 80, height: 12))], texto: "dos")
    let c1 = m("c", "resaltado", [(1, CGRect(x: 40, y: 95, width: 30, height: 20))])
    let oculta = m("o", "resaltado", [(1, CGRect(x: 0, y: 0, width: 500, height: 500))], oculta: true)
    let juntas = Marcas.juntar([a1, b1, a2, c1])
    r.comprobar(juntas.map { $0.id } == ["a", "b", "c"] && juntas[0].lineas.count == 2 && juntas[0].texto == "uno dos"
                && juntas[0].paginas == [1, 2] && Marcas.juntar([a1, b1, c1], maximo: 2).map { $0.id } == ["a", "b"],
                "0.48: las de varias páginas con el mismo id, juntas (renglones y texto), en el orden en que salen, hasta el máximo")
    let lista = [oculta, a1, b1, c1]
    let indices = Marcas.porPagina(lista)[1] ?? []
    r.comprobar(Marcas.enPunto(lista, indices: indices, pagina: 1, CGPoint(x: 50, y: 105))?.id == "c"
                && Marcas.enPunto(lista, indices: indices, pagina: 1, CGPoint(x: 20, y: 105))?.id == "a"
                && Marcas.enPunto(lista, indices: indices, pagina: 1, CGPoint(x: 55, y: 70)) == nil
                && Marcas.enPunto(lista, indices: indices, pagina: 1, CGPoint(x: 38, y: 70))?.id == "b"
                && Marcas.enPunto(lista, indices: indices, pagina: 1, CGPoint(x: 111.5, y: 100))?.id == "a"
                && Marcas.enPunto(lista, indices: indices, pagina: 1, CGPoint(x: 300, y: 300)) == nil
                && Marcas.enPunto(lista, indices: indices, pagina: 2, CGPoint(x: 20, y: 105)) == nil,
                "0.48: la marca bajo un punto: la de más arriba, por sus renglones (no por su recuadro), con 2 puntos de holgura; "
                + "las escondidas no cuentan")
    r.comprobar(Marcas.porPagina(Marcas.juntar([a1, b1, a2])) == [1: [0, 1], 2: [0]],
                "0.48: las marcas de cada página, por su número en la lista")
    let anc = Marcas.ancla(Marcas.juntar([b1, a2]).first!)
    r.comprobar(anc?.pagina == 1 && anc.map { mismaCaja($0.caja, CGRect(x: 10, y: 60, width: 50, height: 32)) } == true,
                "0.48: el ancla del menú de una marca: sus renglones de la primera página, unidos")
    let caja = Marcas.caja(CGRect(x: 10.004, y: 20, width: -5, height: 3.3333), pagina: 3)
    let zona = Marcas.zona(["pagina": 3, "x": 5.0, "y": 20.0, "ancho": 5.0, "alto": 3.33])
    r.comprobar((caja["pagina"] as? Int) == 3 && (caja["x"] as? Double) == 5 && (caja["ancho"] as? Double) == 5
                && (caja["alto"] as? Double) == 3.33 && zona?.pagina == 3 && zona.map { mismaCaja($0.caja, CGRect(x: 5, y: 20, width: 5, height: 3.33)) } == true
                && Marcas.zona(["pagina": 0, "x": 1.0, "y": 1.0, "ancho": 1.0, "alto": 1.0]) == nil
                && Marcas.zona(["pagina": 1, "x": 1.0, "y": 1.0, "ancho": -1.0, "alto": 1.0]) == nil,
                "0.48: la caja para la página web (normalizada, dos decimales) y la zona que manda ella")
    let da1 = Marcas.letra(deDA: "/Helv 12 Tf 0.11 0.11 0.12 rg")
    let da2 = Marcas.letra(deDA: "0 g /Helv 9.5 Tf")
    let da3 = Marcas.letra(deDA: "")
    r.comprobar(da1.tamano == 12 && da1.color == "#1C1C1F" && da2.tamano == 9.5 && da2.color == "#000000"
                && da3.tamano == nil && da3.color == nil,
                "0.48: la letra de un cuadro de texto (su tamaño y su color) en su /DA")
    let dic = Marcas.diccionario(juntas[0])
    r.comprobar((dic["id"] as? String) == "a" && (dic["tipo"] as? String) == "resaltado" && (dic["clase"] as? String) == "Highlight"
                && ((dic["lineas"] as? [[String: Any]])?.count ?? 0) == 2 && dic["tamano"] == nil,
                "0.48: una marca para la página, como MesaMac.marcasLeidas")

    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    guard let datos = Data(base64Encoded: pdfMarcasBase64) else {
        r.comprobar(false, "0.48: el PDF de prueba de las marcas no se puede leer del base64")
        return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-marcas-\(getpid()).pdf")
    do {
        try datos.write(to: url)
    } catch {
        r.comprobar(false, "0.48: no se pudo escribir el PDF de prueba de las marcas: \(error)")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }

    // El documento entero, por tandas de una página (como LectorMarcas, en otro FPDF_DOCUMENT), con el color de su programa
    let antes = motor.esperando { motor.documentosAbiertos }
    var sueltas: [MarcaPDF] = []
    var geometrias: [Int: GeometriaPagina] = [:]
    var paginas = 0
    var fallo: String? = nil
    for desde in 1...2 {
        switch motor.esperando({ motor.leerMarcas(url: url, desde: desde, hasta: desde) }) {
        case .success(let t):
            sueltas += t.marcas
            geometrias.merge(t.geometrias) { x, _ in x }
            paginas = t.paginas
        case .failure(let f):
            fallo = "\(f)"
        }
    }
    let documento = Marcas.juntar(sueltas)
    r.comprobar(fallo == nil && paginas == 2 && iguales(documento, marcasDocumentoPrueba) == nil
                && geometrias == geometriasMarcasPrueba && motor.esperando({ motor.documentosAbiertos }) == antes,
                "0.48: las marcas del documento, por tandas y juntas, con el color de su programa (del /C o de su dibujo), "
                + "su texto de debajo, su comentario y su autor; sin dejar documentos abiertos: "
                + "\(fallo ?? iguales(documento, marcasDocumentoPrueba) ?? "geometrías \(geometrias)")")
    let fuera = motor.esperando { motor.leerMarcas(url: url, desde: 5, hasta: 9) }
    if case .success(let t) = fuera {
        r.comprobar(t.marcas.isEmpty && t.paginas == 2, "0.48: leer marcas más allá de la última página no da nada")
    } else {
        r.comprobar(false, "0.48: leer marcas más allá de la última página tenía que valer: \(fuera)")
    }
    let noEsta = motor.esperando { motor.leerMarcas(url: URL(fileURLWithPath: "/no/esta.pdf"), desde: 1, hasta: 1) }
    if case .failure(let f) = noEsta, case .abrir = f {
        r.comprobar(true, "0.48: leer las marcas de un PDF que no está dice que no se pudo abrir")
    } else {
        r.comprobar(false, "0.48: leer las marcas de un PDF que no está tenía que fallar al abrir: \(noEsta)")
    }

    // La página 1 en su documento: al cargarla, el dibujo de la Mesa (homogeneizar); luego, sus marcas y la página dibujada
    guard case .success(let doc) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "0.48: no se pudo abrir el PDF de prueba de las marcas")
        return
    }
    defer { motor.esperando { doc.cerrar() } }
    let pagina1 = motor.esperando { doc.marcas(pagina: 1) }
    let cambiadas = motor.esperando { doc.marcasHomogeneizadas }
    if case .success(let lista) = pagina1 {
        r.comprobar(iguales(lista, marcasPagina1Prueba) == nil && cambiadas == homogeneizadasPagina1Prueba,
                    "0.48: las marcas de la página 1 con el dibujo de la Mesa (sus colores, los de la Mesa) y cuántas cambió "
                    + "(\(cambiadas)): \(iguales(lista, marcasPagina1Prueba) ?? "bien")")
    } else {
        r.comprobar(false, "0.48: las marcas de la página 1: \(pagina1)")
    }
    let otraVez = motor.esperando { () -> Int in
        _ = doc.marcas(pagina: 1)
        return doc.marcasHomogeneizadas
    }
    r.comprobar(otraVez == homogeneizadasPagina1Prueba, "0.48: una página se cambia una sola vez por documento (\(otraVez))")
    let imagen = motor.esperando { doc.imagen(pagina: 1, escala: escalaPixelesMarcas) }
    guard case .success(let img) = imagen else {
        r.comprobar(false, "0.48: no se pudo dibujar la página 1 del PDF de las marcas: \(imagen)")
        return
    }
    var distintos: [String] = []
    for (que, x, y, rr, gg, bb) in pixelesMarcasPrueba {
        guard let p = pixel(img, x, y) else {
            distintos.append("\(que): fuera de la imagen")
            continue
        }
        if abs(p.0 - rr) > 4 || abs(p.1 - gg) > 4 || abs(p.2 - bb) > 4 { distintos.append("\(que): \(p) en vez de (\(rr), \(gg), \(bb))") }
    }
    r.comprobar(distintos.isEmpty, "0.48: la página dibujada con el dibujo de la Mesa (el resaltado de Acrobat con el amarillo "
                + "de la Mesa, el mensaje en magenta, el escondido sin dibujar): \(distintos)")
}
