// Pruebas de las marcas del visor propio (desde la 0.48; main/VISOR.md §7b y §8). Sin PDFium, Marcas.swift: la regla de los
// colores (ColorMarca, con los casos sacados de la de mesa.js, su copia: ver_mesa.js prueba la de la página con el aviso
// «marcas»), el color con que se dibuja cada clase, el mensaje para un agente, el id de respaldo, juntar las de varias
// páginas, la marca bajo un punto, el ancla, la caja y la zona de la página web y la letra del /DA. Con PDFium, el motor con
// el PDF de CasosMarcas.swift (scripts/visor/casos_marcas.py): las marcas de una página con el dibujo de la Mesa
// (DocumentoPDFium.marcas), las del documento con el de su programa (MotorPDFium.leerMarcas, por tandas, juntas) y unos
// píxeles de la página dibujada (AnotacionesPDFium.homogeneizar). Desde la 0.48.1, sin PDFium, los renglones de un
// resaltado como los pinta la Mesa (Marcas.franjas, con los casos de la copia en Python) y lo que pinta PintorMarcas en un
// mapa como el del motor (sin rayas en las juntas, el negro sigue negro, dos marcas que se pisan sí se suman); con PDFium,
// un resaltado de renglones que se pisan, pintado una sola vez.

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
    ("Ink", "#FFC100", "", "", 0), ("Squiggly", "#FFC100", "", "", 0),
    // 0.51: las notas, con el color de la Mesa más parecido, opaco; los cuadros de texto, con el de su letra (o la tinta)
    ("Text", "#FFFF00", "", "#F2C94C", 1), ("Text", "#56CCF2", "Mensaje para un agente: no cuenta", "#56CCF2", 1),
    ("Text", "", "", "#F2C94C", 1), ("FreeText", "#1C1C1F", "", "#1C1C1F", 1), ("FreeText", "#ff0000", "", "#FF0000", 1),
    ("FreeText", "", "", "#1C1C1F", 1),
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

/// 0.48.1: un mapa BGRA en blanco como el del motor (32 bits en orden pequeño, alfa premultiplicado, filas de arriba abajo),
/// para ver lo que pinta PintorMarcas sin PDFium
private final class MapaPruebaMarcas {
    let ancho: Int
    let alto: Int
    let fila: Int
    let memoria: UnsafeMutableRawPointer

    init(ancho: Int, alto: Int) {
        self.ancho = ancho
        self.alto = alto
        fila = ancho * 4
        memoria = UnsafeMutableRawPointer.allocate(byteCount: fila * alto, alignment: 16)
        memoria.initializeMemory(as: UInt8.self, repeating: 0xFF, count: fila * alto)
    }

    deinit { memoria.deallocate() }

    func poner(_ x: Int, _ y: Int, _ rojo: UInt8, _ verde: UInt8, _ azul: UInt8) {
        let p = memoria.assumingMemoryBound(to: UInt8.self) + (y * fila + x * 4)
        p[0] = azul
        p[1] = verde
        p[2] = rojo
        p[3] = 255
    }

    func color(_ x: Int, _ y: Int) -> (Int, Int, Int) {
        let p = memoria.assumingMemoryBound(to: UInt8.self) + (y * fila + x * 4)
        return (Int(p[2]), Int(p[1]), Int(p[0]))
    }
}

/// Si un color está a `t` o menos de otro en cada parte
private func colorParecido(_ a: (Int, Int, Int), _ b: (Int, Int, Int), _ t: Int) -> Bool {
    abs(a.0 - b.0) <= t && abs(a.1 - b.1) <= t && abs(a.2 - b.2) <= t
}

/// 0.48.1: los renglones de un resaltado (Marcas.franjas) y lo que pinta PintorMarcas, sin PDFium
private func probarFranjas(_ r: inout ResultadoPruebas) {
    var malos: [String] = []
    for (k, (entrada, esperado)) in casosFranjas.enumerated() {
        let sale = Marcas.franjas(entrada)
        if sale.count != esperado.count || !zip(sale, esperado).allSatisfy({ mismaCaja($0, $1) }) {
            malos.append("caso \(k): \(sale.map { "\($0)" }.joined(separator: " "))")
        }
    }
    r.comprobar(malos.isEmpty, "0.48.1: los renglones de un resaltado como los pinta la Mesa (Marcas.franjas), como su copia "
                + "de casos_marcas.py: \(malos)")
    malos = []
    for (k, (entrada, _)) in casosFranjas.enumerated() {
        let una = Marcas.franjas(entrada)
        let dos = Marcas.franjas(una)
        if dos.count != una.count || !zip(dos, una).allSatisfy({ mismaCaja($0, $1) }) { malos.append("caso \(k): cambia otra vez") }
        for i in una.indices {
            for j in una.indices where j > i {
                let x = una[i].intersection(una[j])
                if !x.isNull && x.width * x.height > 1e-6 { malos.append("caso \(k): \(i) y \(j) se pisan") }
            }
        }
    }
    r.comprobar(malos.isEmpty, "0.48.1: las franjas de un resaltado no se pisan, y pasarlas otra vez por la regla no las "
                + "cambia: \(malos)")

    // Del espacio PDF al mapa: la página vista en `tamano` píxeles desde `origen`, como FPDF_RenderPageBitmap
    let recta = GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 60, height: 40), giro: 0)
    let girada = GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 40, height: 60), giro: 90)
    let a = PintorMarcas.enMapa(CGRect(x: 5, y: 25, width: 40, height: 10), geometria: recta, origen: .zero,
                                tamano: CGSize(width: 60, height: 40))
    let b = PintorMarcas.enMapa(CGRect(x: 0, y: 0, width: 10, height: 20), geometria: girada, origen: CGPoint(x: -5, y: -2),
                                tamano: CGSize(width: 120, height: 80))
    let c = PintorMarcas.enMapa(CGRect(x: 0, y: 0, width: 10, height: 20),
                                geometria: GeometriaPagina(caja: .zero, giro: 0), origen: .zero, tamano: CGSize(width: 10, height: 10))
    r.comprobar(mismaCaja(a, CGRect(x: 5, y: 5, width: 40, height: 10)) && mismaCaja(b, CGRect(x: -5, y: -2, width: 40, height: 20))
                && c.isNull,
                "0.48.1: una franja del PDF en el mapa (de arriba abajo; girada 90°, al doble y desde un origen; sin página, "
                + "nada): \(a), \(b), \(c)")

    // Lo que pinta: una marca de dos franjas que se tocan y otra marca que pisa a la primera, en un mapa de 60 × 40 a un
    // píxel por punto; un píxel negro debajo
    let mapa = MapaPruebaMarcas(ancho: 60, alto: 40)
    mapa.poner(10, 12, 0, 0, 0)
    let una = MarcaPintada(forma: .resaltado, franjas: [CGRect(x: 5, y: 25, width: 40, height: 10),
                                                        CGRect(x: 5, y: 15, width: 40, height: 10)], hex: "#F2C94C", opacidad: 0.45)
    let otra = MarcaPintada(forma: .resaltado, franjas: [CGRect(x: 40, y: 20, width: 10, height: 10)], hex: "#F2C94C", opacidad: 0.45)
    let fuera = MarcaPintada(forma: .resaltado, franjas: [CGRect(x: 100, y: 100, width: 5, height: 5)], hex: "#F2C94C", opacidad: 0.45)
    let pintadas = PintorMarcas.pintar([una, otra, fuera], en: mapa.memoria, ancho: mapa.ancho, alto: mapa.alto,
                                       fila: mapa.fila, geometria: recta, origen: .zero, tamano: CGSize(width: 60, height: 40),
                                       espacio: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB())
    let vez = (249, 231, 174)            // blanco × (1 − 0,45 + 0,45 × #F2C94C)
    let dos = (243, 209, 119)            // dos veces
    let p1 = mapa.color(20, 10), p2 = mapa.color(20, 14), p3 = mapa.color(20, 15), p4 = mapa.color(20, 20)
    let negro = mapa.color(10, 12), blanco = mapa.color(55, 35), doble = mapa.color(42, 12), sola = mapa.color(47, 12)
    let sinRaya = colorParecido(p1, vez, 3) && colorParecido(p2, vez, 3) && colorParecido(p3, vez, 3) && colorParecido(p4, vez, 3)
    let enBlanco: Bool = blanco.0 == 255 && blanco.1 == 255 && blanco.2 == 255
    let sumadas = colorParecido(doble, dos, 4) && colorParecido(sola, vez, 3)
    r.comprobar(pintadas == 2 && sinRaya && colorParecido(negro, (0, 0, 0), 2) && enBlanco && sumadas,
                "0.48.1: PintorMarcas pinta cada marca de una vez (sin raya donde se tocan sus franjas: \(p1), \(p2), \(p3), "
                + "\(p4)), multiplicando (el negro sigue negro: \(negro)), y dos marcas que se pisan se suman (\(doble), "
                + "\(sola)); fuera, nada (\(blanco); pintadas \(pintadas))")
}

/// 0.49: el diario de las marcas sin guardar (DiarioMarcas y Marcas.aplicar), lo que se pide al hacer una (claseDe,
/// franjasPorPagina, pintada) y lo que pinta PintorMarcas de un subrayado y un tachado (la raya de PDFium), sin PDFium
private func probarDiario(_ r: inout ResultadoPruebas) {
    func ma(_ id: String, _ clase: String, _ tipo: String, _ cajas: [(Int, CGRect)], color: String = "#F2C94C",
            comentario: String = "", texto: String = "", autor: String = "") -> MarcaPDF {
        MarcaPDF(id: id, clase: clase, tipo: tipo, lineas: cajas.map { LineaMarca(pagina: $0.0, caja: $0.1) }, color: color,
                 comentario: comentario, texto: texto, autor: autor, tamano: nil)
    }
    let a = ma("a", "Highlight", "resaltado", [(1, CGRect(x: 10, y: 10, width: 50, height: 12))], texto: "debajo", autor: "Ana")
    let b = ma("b", "Underline", "subrayado", [(1, CGRect(x: 10, y: 40, width: 50, height: 12))])
    let c = ma("c", "Text", "nota", [(2, CGRect(x: 5, y: 5, width: 20, height: 20))], comentario: "vieja")
    let lista = [a, b, c]
    var d = DiarioMarcas()
    r.comprobar(d.vacio && Marcas.aplicar(d, a: lista) == lista && d.dibujos.isEmpty,
                "0.49: sin diario, las marcas del PDF tal cual")
    let verde = ma("a", "Highlight", "resaltado", [(1, CGRect(x: 10, y: 10, width: 50, height: 12))], color: "#6FCF97")
    let nueva = ma("n", "StrikeOut", "tachado", [(2, CGRect(x: 0, y: 0, width: 30, height: 10))], color: "#E03131")
    d.poner("n", .dibujo(nueva))
    d.poner("a", .dibujo(verde))
    d.poner("b", .borrada)
    d.poner("c", .comentario("nueva"))
    var verde2 = verde
    verde2.texto = "debajo"
    verde2.autor = "Ana"
    var c2 = c
    c2.comentario = "nueva"
    let puesto = Marcas.aplicar(d, a: lista)
    r.comprobar(puesto == [verde2, c2, nueva] && d.dibujos == [nueva, verde] && d.orden == ["n", "a", "b", "c"]
                && d["b"] == .borrada && d["zz"] == nil,
                "0.49: con el diario, la cambiada en su sitio (con el texto de debajo y el autor de antes), la borrada fuera, el "
                + "comentario nuevo y la nueva al final; los dibujos, en el orden en que se hicieron: \(puesto.map { $0.id })")
    var azul = nueva
    azul.color = "#56CCF2"
    d.poner("n", .dibujo(azul))
    d.quitar("b")
    d.quitar("zz")
    r.comprobar(d.orden == ["n", "a", "c"] && d.cambios.count == 3 && d.dibujos == [azul, verde]
                && Marcas.aplicar(d, a: lista).map({ $0.id }) == ["a", "b", "c", "n"],
                "0.49: poner otra vez una marca no la cambia de sitio en el diario; quitarla (una nueva borrada) la saca de él, "
                + "y quitar una que no está no hace nada")
    r.comprobar(Marcas.claseDe(tipo: "resaltado") == "Highlight" && Marcas.claseDe(tipo: "mensaje") == "Highlight"
                && Marcas.claseDe(tipo: "encargo") == "Highlight" && Marcas.claseDe(tipo: "subrayado") == "Underline"
                && Marcas.claseDe(tipo: "tachado") == "StrikeOut" && Marcas.claseDe(tipo: "nota") == "Text"
                && Marcas.claseDe(tipo: "texto") == "FreeText" && Marcas.claseDe(tipo: "otra") == nil
                && FormaMarca.de(clase: "Highlight") == .resaltado
                && FormaMarca.de(clase: "Underline") == .subrayado && FormaMarca.de(clase: "StrikeOut") == .tachado
                && FormaMarca.de(clase: "Text") == .nota && FormaMarca.de(clase: "FreeText") == .texto
                && FormaMarca.de(clase: "Squiggly") == nil && FormaMarca.resaltado.deRenglones && !FormaMarca.nota.deRenglones
                && !FormaMarca.texto.deRenglones,
                "0.49: la clase del PDF de cada tipo de la página, y la forma de las que pinta la Mesa (desde la 0.51, también "
                + "las notas y los cuadros de texto)")
    let r1 = CGRect(x: 0, y: 20, width: 50, height: 15), r2 = CGRect(x: 0, y: 0, width: 40, height: 10)
    let r3 = CGRect(x: 0, y: 8, width: 50, height: 15)
    let porPagina = Marcas.franjasPorPagina([LineaMarca(pagina: 2, caja: r1), LineaMarca(pagina: 1, caja: r2),
                                             LineaMarca(pagina: 2, caja: r3)])
    let dos = porPagina.filter({ $0.pagina == 2 }).map({ $0.caja })
    let una = porPagina.filter({ $0.pagina == 1 }).map({ $0.caja })
    let esperadas = Marcas.franjas([r1, r3])
    r.comprobar(porPagina.map({ $0.pagina }) == [2, 2, 1] && dos.count == esperadas.count
                && zip(dos, esperadas).allSatisfy({ mismaCaja($0, $1) }) && una.count == 1 && mismaCaja(una[0], r2),
                "0.49: los renglones de un resaltado nuevo, por la regla de la Mesa página a página: \(porPagina)")
    let pv = Marcas.pintada(verde, pagina: 1), pn = Marcas.pintada(nueva, pagina: 2)
    let pm = Marcas.pintada(ma("m", "Highlight", "mensaje", [(1, r2)], comentario: "Mensaje para un agente: hola"), pagina: 1)
    r.comprobar(pv == MarcaPintada(forma: .resaltado, franjas: Marcas.franjas([CGRect(x: 10, y: 10, width: 50, height: 12)]),
                                   hex: "#6FCF97", opacidad: 0.45)
                && pn == MarcaPintada(forma: .tachado, franjas: [CGRect(x: 0, y: 0, width: 30, height: 10)], hex: "#E03131", opacidad: 1)
                && pm?.hex == "#D6336C" && Marcas.pintada(nueva, pagina: 1) == nil
                && Marcas.pintada(c, pagina: 2) == MarcaPintada(forma: .nota, franjas: [CGRect(x: 5, y: 5, width: 20, height: 20)],
                                                                hex: "#F2C94C", opacidad: 1)
                && Marcas.pintada(ma("o", "Ink", "otra", [(1, r2)]), pagina: 1) == nil,
                "0.49: una marca del diario como la pinta la Mesa en una página (el mensaje, en magenta; nada sin renglones en "
                + "ella ni si no es de las suyas; desde la 0.51, una nota, su recuadro): \(String(describing: pv)), "
                + "\(String(describing: pn))")

    // La raya de un subrayado y de un tachado: 1 punto, a 0,5–1,5 del pie del renglón o en su mitad, de lado a lado
    let sub = MarcaPintada(forma: .subrayado, franjas: [CGRect(x: 10, y: 20, width: 30, height: 12)], hex: "#E03131", opacidad: 1)
    let tac = MarcaPintada(forma: .tachado, franjas: [CGRect(x: 10, y: 5, width: 30, height: 10)], hex: "#2B8A3E", opacidad: 1)
    let ts = PintorMarcas.trazos(sub), tt = PintorMarcas.trazos(tac)
    r.comprobar(ts.count == 1 && mismaCaja(ts[0], CGRect(x: 10, y: 20.5, width: 30, height: 1))
                && tt.count == 1 && mismaCaja(tt[0], CGRect(x: 10, y: 9.5, width: 30, height: 1))
                && PintorMarcas.trazos(MarcaPintada(forma: .resaltado, franjas: [r1, r2], hex: "#F2C94C", opacidad: 0.45)) == [r1, r2],
                "0.49: lo que rellena la Mesa de un subrayado, un tachado y un resaltado, como PDFium: \(ts), \(tt)")
    // a dos píxeles por punto, cada raya ocupa justo dos filas; opaca: encima de un píxel negro, su color
    let mapa = MapaPruebaMarcas(ancho: 120, alto: 80)
    mapa.poner(30, 38, 0, 0, 0)
    let n = PintorMarcas.pintar([sub, tac], en: mapa.memoria, ancho: mapa.ancho, alto: mapa.alto, fila: mapa.fila,
                                geometria: GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 60, height: 40), giro: 0),
                                origen: .zero, tamano: CGSize(width: 120, height: 80),
                                espacio: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB())
    let rojo = (224, 49, 49), verdeRaya = (43, 138, 62), blanco = (255, 255, 255)
    let vistos = [mapa.color(30, 37), mapa.color(30, 38), mapa.color(30, 36), mapa.color(30, 39), mapa.color(85, 37),
                  mapa.color(30, 59), mapa.color(30, 60), mapa.color(30, 61)]
    let quiero = [rojo, rojo, blanco, blanco, blanco, verdeRaya, verdeRaya, blanco]
    r.comprobar(n == 2 && zip(vistos, quiero).allSatisfy({ colorParecido($0, $1, 2) }),
                "0.49: PintorMarcas pinta la raya de un subrayado y de un tachado opaca, en sus dos filas y nada más: \(vistos)")
}

/// 0.50.1: la insignia del cursor sobre el texto con cada herramienta de la paleta (CursorHerramienta.insignia) y si su
/// símbolo va en blanco o en casi negro. El cursor mismo, que necesita la pantalla, no se prueba aquí
private func probarCursorHerramienta(_ r: inout ResultadoPruebas) {
    typealias Insignia = (simbolos: [String], hex: String)
    func es(_ x: Insignia?, _ simbolos: [String], _ hex: String) -> Bool { x.map { $0.simbolos == simbolos && $0.hex == hex } == true }
    func ver(_ x: Insignia?) -> String { x.map { "\($0.simbolos.first ?? "?") \($0.hex)" } ?? "nada" }
    let resaltar = ["highlighter", "paintbrush.pointed"]
    var malos: [String] = []
    for (color, hex) in [("amarillo", "#F2C94C"), ("verde", "#6FCF97"), ("azul", "#56CCF2"), ("rojo", "#E03131")] {
        let x = CursorHerramienta.insignia(herramienta: "resaltador", modo: "resaltar", color: color)
        if !es(x, resaltar, hex) { malos.append("resaltar \(color): \(ver(x))") }
    }
    r.comprobar(malos.isEmpty, "0.50.1: con el Resaltador al resaltar, el rotulador de la paleta con el color del resaltado: \(malos)")
    malos = []
    for (color, raya) in [("amarillo", "#D4A106"), ("verde", "#2B8A3E"), ("azul", "#1971C2"), ("rojo", "#E03131")] {
        let s = CursorHerramienta.insignia(herramienta: "resaltador", modo: "subrayar", color: color)
        let t = CursorHerramienta.insignia(herramienta: "resaltador", modo: "tachar", color: color)
        if !es(s, ["underline"], raya) { malos.append("subrayar \(color): \(ver(s))") }
        if !es(t, ["strikethrough"], "#E03131") { malos.append("tachar \(color): \(ver(t))") }
    }
    r.comprobar(malos.isEmpty, "0.50.1: al subrayar, el color de la raya; al tachar, siempre el rojo, como el tachado: \(malos)")
    let agente = CursorHerramienta.insignia(herramienta: "agente", modo: "resaltar", color: "verde")
    let comentario = CursorHerramienta.insignia(herramienta: "comentario", modo: "tachar", color: "azul")
    let conInsignia = ["seleccionar", "texto", "recortar", "", "otra"].filter {
        CursorHerramienta.insignia(herramienta: $0, modo: "resaltar", color: "amarillo") != nil
    }
    r.comprobar(es(agente, ["sparkles", "wand.and.stars"], "#D6336C") && es(comentario, ["text.bubble", "bubble.left"], "#D1D1D6")
                && conInsignia.isEmpty,
                "0.50.1: el Agente, sus chispas en magenta; el Comentario, el bocadillo en gris; Seleccionar, Texto, Recortar y "
                + "las demás, la I sola: \(ver(agente)), \(ver(comentario)), \(conInsignia)")
    let raro = CursorHerramienta.insignia(herramienta: "resaltador", modo: "ondular", color: "morado")
    r.comprobar(es(raro, resaltar, "#F2C94C"), "0.50.1: un modo o un color que no conoce, como resaltar en amarillo: \(ver(raro))")
    let blancos = ["#F2C94C", "#6FCF97", "#56CCF2", "#D4A106", "#2B8A3E", "#1971C2", "#E03131", "#D6336C", "#D1D1D6", "nada"]
        .map { CursorHerramienta.simboloBlanco(sobre: $0) }
    r.comprobar(blancos == [false, false, false, false, true, true, true, true, false, false],
                "0.50.1: el símbolo, en casi negro sobre los colores claros (los resaltados, la raya amarilla y el gris) y en "
                + "blanco sobre los oscuros (las rayas verde y azul, el rojo y el magenta): \(blancos)")
}

/// 0.50: guardar, de prueba, en una copia (MesaLectura.destinoGuardado y esCopiaMesa) y lo que queda sin guardar después
/// (DiarioMarcas.trasGuardar)
private func probarGuardado(_ r: inout ResultadoPruebas) {
    let carpeta = URL(fileURLWithPath: "/Users/prueba/CECO/Parte B", isDirectory: true)
    let original = carpeta.appendingPathComponent("9 - Tema (CECO).pdf")
    func nombre(_ u: URL) -> String { u.lastPathComponent }
    var hay = Set<String>()
    let existe: (URL) -> Bool = { hay.contains($0.lastPathComponent) }
    let a = MesaLectura.destinoGuardado(original, existe: existe)
    hay.insert("9 - Tema (CECO) (copia Mesa).pdf")
    let b = MesaLectura.destinoGuardado(original, existe: existe)
    hay.insert("9 - Tema (CECO) (copia Mesa 2).pdf")
    let c = MesaLectura.destinoGuardado(original, existe: existe)
    let enCopia = MesaLectura.destinoGuardado(carpeta.appendingPathComponent("9 - Tema (CECO) (copia Mesa 2).pdf"), existe: existe)
    let mayusculas = MesaLectura.destinoGuardado(carpeta.appendingPathComponent("Libro.v2.PDF"), existe: { _ in false })
    r.comprobar(nombre(a.destino) == "9 - Tema (CECO) (copia Mesa).pdf" && a.copiar && a.destino.deletingLastPathComponent().path == carpeta.path
                && nombre(b.destino) == "9 - Tema (CECO) (copia Mesa 2).pdf" && b.copiar
                && nombre(c.destino) == "9 - Tema (CECO) (copia Mesa 3).pdf" && c.copiar
                && enCopia.destino.lastPathComponent == "9 - Tema (CECO) (copia Mesa 2).pdf" && !enCopia.copiar
                && nombre(mayusculas.destino) == "Libro.v2 (copia Mesa).PDF",
                "0.50: la copia, junto al original y sin pisar ninguna; en una copia, ella misma: \(nombre(a.destino)), "
                + "\(nombre(b.destino)), \(nombre(c.destino)), \(nombre(enCopia.destino)), \(nombre(mayusculas.destino))")
    r.comprobar(MesaLectura.esCopiaMesa("Tema (copia Mesa)") && MesaLectura.esCopiaMesa("Tema (copia Mesa 12)")
                && !MesaLectura.esCopiaMesa("Tema (copia Mesa) final") && !MesaLectura.esCopiaMesa("Tema (copia)")
                && !MesaLectura.esCopiaMesa("Tema (copia Mesa x)") && !MesaLectura.esCopiaMesa("(copia Mesa)"),
                "0.50: qué nombres son de una copia de la Mesa")

    func ma(_ id: String, _ color: String) -> MarcaPDF {
        MarcaPDF(id: id, clase: "Highlight", tipo: "resaltado", lineas: [LineaMarca(pagina: 1, caja: CGRect(x: 10, y: 10, width: 40, height: 12))],
                 color: color, comentario: "", texto: "", autor: "", tamano: nil)
    }
    var antes = DiarioMarcas()
    antes.poner("igual", .dibujo(ma("igual", "#F2C94C")))
    antes.poner("cambiada", .dibujo(ma("cambiada", "#F2C94C")))
    antes.poner("nueva-borrada", .dibujo(ma("nueva-borrada", "#F2C94C")))
    antes.poner("del-pdf", .borrada)
    antes.poner("nota", .comentario("hola"))
    var ahora = antes
    ahora.poner("cambiada", .dibujo(ma("cambiada", "#6FCF97")))        // mientras se guardaba
    ahora.quitar("nueva-borrada")                                      // era nueva y se borró mientras se guardaba
    ahora.poner("otra", .dibujo(ma("otra", "#56CCF2")))                // nueva mientras se guardaba
    let queda = ahora.trasGuardar(antes)
    r.comprobar(queda.orden == ["cambiada", "otra", "nueva-borrada"] && queda["cambiada"] == .dibujo(ma("cambiada", "#6FCF97"))
                && queda["otra"] == .dibujo(ma("otra", "#56CCF2")) && queda["nueva-borrada"] == .borrada
                && queda["igual"] == nil && queda["del-pdf"] == nil && queda["nota"] == nil
                && antes.trasGuardar(antes).vacio && DiarioMarcas().trasGuardar(antes).cambios.count == 3,
                "0.50: tras guardar, sin guardar solo lo cambiado mientras tanto (una nueva que se guardó y se borró después, "
                + "borrada): \(queda.orden)")
}

/// 0.51: las notas y los cuadros de texto del visor propio, sin PDFium: lo que no se pinta mientras se arrastra o se escribe
/// encima (DiarioMarcas.ocultas), el icono de las notas (IconoNota) y su sitio, el sitio de un cuadro de texto (CajaTexto,
/// como MesaMac.cuadroDeTexto), movido y ensanchado, el asa de su ancho, y lo que pinta PintorMarcas de unos y otros
private func probarNotasYCuadros(_ r: inout ResultadoPruebas) {
    // Lo que no se pinta: no es un cambio, no sale de `aPintar` y sigue tras guardar
    let nota = MarcaPDF(id: "n", clase: "Text", tipo: "nota", lineas: [LineaMarca(pagina: 1, caja: CGRect(x: 5, y: 5, width: 20, height: 20))],
                        color: "#F2C94C", comentario: "", texto: "", autor: "", tamano: nil)
    var d = DiarioMarcas()
    d.ocultar("x", true)
    let vacioConOcultas = d.vacio && d.ocultas == ["x"] && d.aPintar.isEmpty
    d.poner("n", .dibujo(nota))
    d.ocultar("n", true)
    let sinPintar = d.dibujos == [nota] && d.aPintar.isEmpty
    let guardado = d.trasGuardar(d)
    d.ocultar("n", false)
    d.ocultar("x", false)
    r.comprobar(vacioConOcultas && sinPintar && guardado.ocultas == ["x", "n"] && guardado.vacio && d.aPintar == [nota]
                && d.ocultas.isEmpty,
                "0.51: las marcas que no se pintan mientras se arrastran o se escribe encima no son un cambio (el diario sigue "
                + "vacío), no se pintan y siguen sin pintarse tras guardar; al soltarlas, otra vez")

    // El icono de una nota: arriba a la izquierda de su recuadro; una nueva, de 20 × 20 donde se hizo clic, dentro de la página
    let pagina = CGRect(x: 0, y: 0, width: 612, height: 792)
    let i1 = IconoNota.cuadrado(CGRect(x: 10, y: 10, width: 20, height: 20))
    let i2 = IconoNota.cuadrado(CGRect(x: 10, y: 10, width: 40, height: 30))
    let i3 = IconoNota.cuadrado(CGRect(x: 10, y: 10, width: 5, height: 5))
    let i4 = IconoNota.cuadrado(CGRect(x: 0, y: 0, width: 100, height: 100))
    r.comprobar(mismaCaja(i1, CGRect(x: 10, y: 10, width: 20, height: 20)) && mismaCaja(i2, CGRect(x: 10, y: 10, width: 30, height: 30))
                && mismaCaja(i3, CGRect(x: 10, y: 5, width: 10, height: 10)) && mismaCaja(i4, CGRect(x: 0, y: 68, width: 32, height: 32)),
                "0.51: el icono de una nota, en la esquina de arriba a la izquierda de su recuadro, del lado más corto (de 10 a "
                + "32 puntos): \(i1), \(i2), \(i3), \(i4)")
    let n1 = IconoNota.recuadroNuevo(arriba: CGPoint(x: 100, y: 700), limites: pagina)
    let n2 = IconoNota.recuadroNuevo(arriba: CGPoint(x: 605, y: 5), limites: pagina)
    let n3 = IconoNota.recuadroNuevo(arriba: CGPoint(x: -50, y: 900), limites: pagina)
    let n4 = IconoNota.recuadroNuevo(arriba: CGPoint(x: 605, y: 5), limites: nil)
    r.comprobar(mismaCaja(n1, CGRect(x: 100, y: 680, width: 20, height: 20)) && mismaCaja(n2, CGRect(x: 590, y: 2, width: 20, height: 20))
                && mismaCaja(n3, CGRect(x: 2, y: 770, width: 20, height: 20)) && mismaCaja(n4, CGRect(x: 605, y: -15, width: 20, height: 20)),
                "0.51: una nota nueva, de 20 × 20 con su esquina de arriba a la izquierda donde se hizo clic, dentro de la página "
                + "con 2 puntos de margen (MesaMac.marcar): \(n1), \(n2), \(n3), \(n4)")

    // El tamaño de la letra y el sitio de un cuadro de texto (MesaMac.cuadroDeTexto)
    r.comprobar(CajaTexto.tamano(nil) == 12 && CajaTexto.tamano(0) == 12 && CajaTexto.tamano(3) == 6 && CajaTexto.tamano(100) == 72
                && CajaTexto.tamano(9.5) == 9.5 && CajaTexto.tamano(.nan) == 12 && CajaTexto.tamano(-4) == 12,
                "0.51: la letra de un cuadro de texto: 12 puntos si no se dice, entre 6 y 72")
    let corto = CajaTexto.caja("Hola", arriba: CGPoint(x: 100, y: 700), ancho: nil, tam: 12, limites: pagina)
    let mCorto = CajaTexto.medir("Hola", ancho: 296, tam: 12)
    let unRenglon = CajaTexto.medir("Hola", ancho: 296, tam: 12).height
    let largo = String(repeating: "palabra ", count: 60).trimmingCharacters(in: .whitespaces)
    let ancho = CajaTexto.caja(largo, arriba: CGPoint(x: 100, y: 700), ancho: nil, tam: 12, limites: pagina)
    let fijo = CajaTexto.caja(largo, arriba: CGPoint(x: 100, y: 700), ancho: 150, tam: 12, limites: pagina)
    let dos = CajaTexto.caja("uno\ndos", arriba: CGPoint(x: 100, y: 700), ancho: nil, tam: 12, limites: pagina)
    let vacio = CajaTexto.caja("", arriba: CGPoint(x: 100, y: 700), ancho: nil, tam: 12, limites: pagina)
    let esquina = CajaTexto.caja("Hola", arriba: CGPoint(x: 600, y: 10), ancho: nil, tam: 12, limites: pagina)
    r.comprobar(corto.width == ceil(mCorto.width) + 6 && corto.height == ceil(mCorto.height) + 4 && corto.minX == 100
                && corto.maxY == 700 && corto.width < 60 && unRenglon > 10 && unRenglon < 20,
                "0.51: un cuadro de texto corto: tan ancho como su texto (más 6) y tan alto (más 4), con su esquina de arriba a la "
                + "izquierda donde se pidió: \(corto), medido \(mCorto)")
    r.comprobar(ancho.width <= 300 && ancho.width > 250 && ancho.height > 4 * unRenglon && fijo.width == 150 && fijo.height > ancho.height
                && dos.height > 1.8 * unRenglon && dos.height < 2.6 * unRenglon + 4 && vacio.height > 4 && vacio.width >= 6,
                "0.51: un cuadro de texto largo, de 300 puntos como mucho y en varios renglones; con su ancho, más alto; con dos "
                + "renglones, el doble de alto; vacío, de un renglón: \(ancho), \(fijo), \(dos), \(vacio)")
    r.comprobar(esquina.maxX <= 610 + 0.001 && esquina.minY >= 2 - 0.001 && esquina.width == corto.width,
                "0.51: un cuadro de texto pegado al borde de la página, dentro de ella con 2 puntos de margen: \(esquina)")

    // Movido y ensanchado (MesaMac.arrastrar)
    let o = CGRect(x: 100, y: 680, width: 80, height: 20)
    let m1 = CajaTexto.movida(o, dx: 10, dy: -30, limites: pagina)
    let m2 = CajaTexto.movida(o, dx: 1000, dy: 1000, limites: pagina)
    let m3 = CajaTexto.movida(o, dx: -1000, dy: -1000, limites: pagina)
    r.comprobar(mismaCaja(m1, CGRect(x: 110, y: 650, width: 80, height: 20)) && mismaCaja(m2, CGRect(x: 532, y: 772, width: 80, height: 20))
                && mismaCaja(m3, CGRect(x: 0, y: 0, width: 80, height: 20)),
                "0.51: una nota o un cuadro movidos, lo que se mueve el ratón en el espacio del PDF, dentro de la página: "
                + "\(m1), \(m2), \(m3)")
    let frase = "una frase de unas cuantas palabras"
    let e1 = CajaTexto.ensanchada(frase, original: o, dx: -100, tam: 12, limites: pagina)
    let e2 = CajaTexto.ensanchada(frase, original: o, dx: 1000, tam: 12, limites: pagina)
    let e3 = CajaTexto.ensanchada("Hola", original: o, dx: 20, tam: 12, limites: pagina)
    r.comprobar(e1.width == 24 && e1.minX == 100 && e1.maxY == 700 && e1.height > e2.height && e2.width == 510
                && e2.maxY == 700 && e3.width == 100 && e3.height == corto.height,
                "0.51: un cuadro ensanchado por su asa: de 24 puntos hasta el borde de la página (menos 2), con su esquina de "
                + "arriba a la izquierda en su sitio y el texto otra vez en renglones: \(e1), \(e2), \(e3)")

    // El asa del ancho (RecuadroMesa.asa y MesaMac.sobreAsa), en la pantalla
    let enPantalla = CGRect(x: 100, y: 50, width: 80, height: 30)
    r.comprobar(mismaCaja(CajaTexto.asa(de: enPantalla), CGRect(x: 178, y: 58, width: 10, height: 14))
                && CajaTexto.sobreAsa(enPantalla, CGPoint(x: 180, y: 65)) && CajaTexto.sobreAsa(enPantalla, CGPoint(x: 184.5, y: 52))
                && CajaTexto.sobreAsa(enPantalla, CGPoint(x: 190, y: 65)) && !CajaTexto.sobreAsa(enPantalla, CGPoint(x: 192, y: 65))
                && !CajaTexto.sobreAsa(enPantalla, CGPoint(x: 150, y: 65)) && !CajaTexto.sobreAsa(enPantalla, CGPoint(x: 183, y: 90)),
                "0.51: el asa del ancho de un cuadro de texto, en su borde derecho, con 3 puntos de margen (y 5 a lo largo de "
                + "su borde)")
    r.comprobar(MesaLectura.cajaVista(nota, nota.lineas[0]) == IconoNota.cuadrado(nota.lineas[0].caja)
                && MesaLectura.cajaVista(MarcaPDF(id: "t", clase: "FreeText", tipo: "texto", lineas: [LineaMarca(pagina: 1, caja: o)],
                                                  color: "", comentario: "", texto: "x", autor: "", tamano: 12), LineaMarca(pagina: 1, caja: o)) == o,
                "0.51: lo que se ve de una nota (su icono) y de un cuadro de texto (su recuadro), para su contorno")

    // Del espacio del PDF al mapa como transformación: lo mismo que enMapa, también en una página girada
    let recta = GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 60, height: 40), giro: 0)
    let girada = GeometriaPagina(caja: CGRect(x: 10, y: 20, width: 40, height: 60), giro: 90)
    var malos: [String] = []
    for (g, origen, tamano) in [(recta, CGPoint.zero, CGSize(width: 120, height: 80)),
                                (girada, CGPoint(x: -5, y: -2), CGSize(width: 120, height: 80))] {
        guard let t = PintorMarcas.transformacion(geometria: g, origen: origen, tamano: tamano) else {
            malos.append("sin transformación")
            continue
        }
        for c in [CGRect(x: 15, y: 25, width: 10, height: 20), CGRect(x: 30, y: 60, width: 5, height: 7)] {
            let a = c.applying(t), b = PintorMarcas.enMapa(c, geometria: g, origen: origen, tamano: tamano)
            if !mismaCaja(a, b) { malos.append("\(g.giro)°: \(a) en vez de \(b)") }
        }
    }
    r.comprobar(malos.isEmpty && PintorMarcas.transformacion(geometria: GeometriaPagina(caja: .zero, giro: 0), origen: .zero,
                                                             tamano: CGSize(width: 10, height: 10)) == nil,
                "0.51: del espacio del PDF al mapa como transformación, lo mismo que enMapa (también girada); sin página, "
                + "ninguna: \(malos)")

    // Lo que pinta: una nota en un mapa de 120 × 80 (2 píxeles por punto), su relleno, un renglón y fuera; un cuadro de texto,
    // su letra dentro de su recuadro y nada fuera, también en una página girada
    let espacio = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    let mapa = MapaPruebaMarcas(ancho: 120, alto: 80)
    let icono = MarcaPintada(forma: .nota, franjas: [CGRect(x: 10, y: 10, width: 20, height: 20)], hex: "#F2C94C", opacidad: 1)
    let pintadaNota = PintorMarcas.pintar([icono], en: mapa.memoria, ancho: mapa.ancho, alto: mapa.alto, fila: mapa.fila,
                                          geometria: recta, origen: .zero, tamano: CGSize(width: 120, height: 80), espacio: espacio)
    // el icono va de (20, 20) a (60, 60) en el mapa; por dentro, a 1,2 píxeles: (21,2; 21,2) y 37,6 de lado
    let relleno = mapa.color(40, 27), renglon = mapa.color(40, 32), fuera = mapa.color(58, 58), lejos = mapa.color(100, 10)
    r.comprobar(pintadaNota == 1 && colorParecido(relleno, (242, 201, 76), 3) && colorParecido(renglon, (145, 121, 46), 4)
                && fuera == (255, 255, 255) && lejos == (255, 255, 255),
                "0.51: el icono de una nota, de su color (\(relleno)), con sus renglones más oscuros (\(renglon)); fuera, nada "
                + "(\(fuera), \(lejos))")
    func oscuros(_ m: MapaPruebaMarcas, dentro z: CGRect) -> (dentro: Int, fuera: Int) {
        var a = 0, b = 0
        for y in 0..<m.alto {
            for x in 0..<m.ancho {
                let c = m.color(x, y)
                guard c.0 < 160 && c.1 < 160 && c.2 < 160 else { continue }
                if z.contains(CGPoint(x: Double(x) + 0.5, y: Double(y) + 0.5)) { a += 1 } else { b += 1 }
            }
        }
        return (a, b)
    }
    var casos: [String] = []
    for (g, tamano) in [(recta, CGSize(width: 240, height: 160)),
                        (GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 60, height: 40), giro: 90), CGSize(width: 160, height: 240))] {
        let m = MapaPruebaMarcas(ancho: Int(tamano.width), alto: Int(tamano.height))
        let caja = CGRect(x: 5, y: 5, width: 50, height: 30)
        let cuadro = MarcaPintada(forma: .texto, franjas: [caja], hex: "#1C1C1F", opacidad: 1, texto: "WWW ooo\nWWW", tamano: 12)
        let k = PintorMarcas.pintar([cuadro], en: m.memoria, ancho: m.ancho, alto: m.alto, fila: m.fila, geometria: g,
                                    origen: .zero, tamano: tamano, espacio: espacio)
        let z = PintorMarcas.enMapa(caja, geometria: g, origen: .zero, tamano: tamano)
        let cuenta = oscuros(m, dentro: z)
        if k != 1 || cuenta.dentro < 40 || cuenta.fuera > 0 {
            casos.append("\(g.giro)°: pintadas \(k), oscuros dentro \(cuenta.dentro), fuera \(cuenta.fuera)")
        }
    }
    let nada = MarcaPintada(forma: .texto, franjas: [CGRect(x: 5, y: 5, width: 50, height: 30)], hex: "#1C1C1F", opacidad: 1, texto: "")
    let blanco = MapaPruebaMarcas(ancho: 120, alto: 80)
    _ = PintorMarcas.pintar([nada], en: blanco.memoria, ancho: blanco.ancho, alto: blanco.alto, fila: blanco.fila, geometria: recta,
                            origen: .zero, tamano: CGSize(width: 120, height: 80), espacio: espacio)
    r.comprobar(casos.isEmpty && oscuros(blanco, dentro: .zero).fuera == 0,
                "0.51: la letra de un cuadro de texto, dentro de su recuadro y nada fuera (también en una página girada); sin "
                + "texto, nada: \(casos)")
}

/// 0.52: deshacer y rehacer. El historial es de la página (mesa.js; lo prueba app/pruebas/ver_mesa.js); aquí, lo que cuenta la
/// página para el menú Edición (HistorialMesa), el sitio de una nota al deshacer su arrastre (MesaLectura.sitioPedido) y si
/// el documento tiene que ir a lo deshecho para enseñarlo (MesaLectura.irHasta)
private func probarDeshacer(_ r: inout ResultadoPruebas) {
    let h = HistorialMesa(["activo": true, "deshacer": "  Resaltar ", "rehacer": ""])
    let largo = HistorialMesa(["activo": NSNumber(value: true), "deshacer": "Cambiar\nel color" + String(repeating: "x", count: 80)])
    r.comprobar(h.activo && h.deshacer == "Resaltar" && h.rehacer.isEmpty && largo.activo && !largo.deshacer.contains("\n")
                && largo.deshacer.count == 60 && largo.deshacer.hasPrefix("Cambiar el color")
                && !HistorialMesa(["activo": "sí", "deshacer": 3]).activo && HistorialMesa(["deshacer": 3]).deshacer.isEmpty
                && HistorialMesa() == HistorialMesa([:]),
                "0.52: lo que cuenta la página para el menú (mesaHistorial): si le toca a la Mesa y el nombre de cada paso, en un "
                + "renglón y como mucho de 60 letras; lo que no es eso, nada: \(h), \(largo.deshacer)")
    r.comprobar(HistorialMesa.titulo(rehacer: false, nombre: "Resaltar") == "Deshacer Resaltar"
                && HistorialMesa.titulo(rehacer: true, nombre: "Mover la nota") == "Rehacer Mover la nota"
                && HistorialMesa.titulo(rehacer: false, nombre: "") == "Deshacer" && HistorialMesa.titulo(rehacer: true, nombre: "") == "Rehacer",
                "0.52: Edición › Deshacer y Rehacer, con el nombre del paso («Deshacer Resaltar»); sin paso, solo el verbo")

    let caja = CGRect(x: 100, y: 500, width: 20, height: 20)
    let nota = MarcaPDF(id: "n", clase: "Text", tipo: "nota", lineas: [LineaMarca(pagina: 2, caja: caja)], color: "#F2C94C",
                        comentario: "", texto: "", autor: "", tamano: nil)
    func pedida(_ p: Int, _ c: CGRect) -> [[String: Any]] { [Marcas.caja(c, pagina: p)] }
    let otra = MesaLectura.sitioPedido(nota, pedida(2, CGRect(x: 140, y: 460, width: 20, height: 20)), paginas: 12)
    let otraPagina = MesaLectura.sitioPedido(nota, pedida(3, caja), paginas: 12)
    r.comprobar(MesaLectura.sitioPedido(nota, pedida(2, caja), paginas: 12) == nil
                && MesaLectura.sitioPedido(nota, pedida(2, caja.offsetBy(dx: 0.004, dy: -0.004)), paginas: 12) == nil
                && otra.map({ $0.pagina == 2 && mismaCaja($0.caja, CGRect(x: 140, y: 460, width: 20, height: 20)) }) == true
                && otraPagina.map({ $0.pagina == 3 && mismaCaja($0.caja, caja) }) == true
                && MesaLectura.sitioPedido(nota, pedida(2, CGRect(x: 140, y: 460, width: 0, height: 0)), paginas: 12) == nil
                && MesaLectura.sitioPedido(nota, pedida(13, caja), paginas: 12) == nil
                && MesaLectura.sitioPedido(nota, nil, paginas: 12) == nil && MesaLectura.sitioPedido(nota, "nada", paginas: 12) == nil,
                "0.52: al deshacer o rehacer el arrastre de una nota, va al sitio que manda la página si es otro (también en otra "
                + "página); el mismo (a menos de una centésima), uno sin tamaño o fuera del documento, nada: "
                + "\(String(describing: otra)), \(String(describing: otraPagina))")

    // lo que se ve: 0…800 × 1000…1600 del lienzo
    let zona = CGRect(x: 0, y: 1000, width: 800, height: 600)
    let dentro = CGRect(x: 100, y: 1200, width: 200, height: 20)
    let abajo = CGRect(x: 100, y: 2400, width: 200, height: 20)
    let alta = CGRect(x: 100, y: 2400, width: 200, height: 700)
    let ancha = CGRect(x: 900, y: 1200, width: 100, height: 20)
    let margen = { (c: CGRect) in c.insetBy(dx: -20, dy: -60) }
    let a = MesaLectura.irHasta(caja: abajo, conMargen: margen(abajo), zona: zona)
    let b = MesaLectura.irHasta(caja: alta, conMargen: margen(alta), zona: zona)
    let c = MesaLectura.irHasta(caja: ancha, conMargen: margen(ancha), zona: zona)
    let medio = MesaLectura.irHasta(caja: CGRect(x: 100, y: 1580, width: 200, height: 40), conMargen: margen(CGRect(x: 100, y: 1580, width: 200, height: 40)), zona: zona)
    r.comprobar(MesaLectura.irHasta(caja: dentro, conMargen: margen(dentro), zona: zona) == nil
                && a.map({ $0.y == 2340 && $0.centroX == nil }) == true && b.map({ $0.y == 2340 && $0.centroX == nil }) == true
                && c.map({ $0.y == 1140 && $0.centroX == 950 }) == true && medio.map({ $0.y == 1520 }) == true,
                "0.52: lo deshecho, a la vista: si ya se ve entero, el documento no se mueve; si no, como al ir a una marca de la "
                + "lista (con 60 puntos encima; si no cabe, a 60 de arriba; a lo ancho, centrado): \(String(describing: a)), "
                + "\(String(describing: b)), \(String(describing: c)), \(String(describing: medio))")
}

/// 0.53: Recortar (Recorte.swift), lo que no necesita PDFium: el recuadro y si es un recuadro o un clic, la zona dentro de su
/// página, el tamaño que cabe, lo que va al portapapeles y la miniatura de la tarjeta, y dónde va la tarjeta
private func probarRecorte(_ r: inout ResultadoPruebas) {
    let rr = Recorte.recuadro(CGPoint(x: 50, y: 80), CGPoint(x: 10, y: 20))
    r.comprobar(rr == CGRect(x: 10, y: 20, width: 40, height: 60)
                && Recorte.esRecuadro(CGRect(x: 0, y: 0, width: 6, height: 6), zoom: 1)
                && !Recorte.esRecuadro(CGRect(x: 0, y: 0, width: 5.9, height: 80), zoom: 1)
                && Recorte.esRecuadro(CGRect(x: 0, y: 0, width: 3, height: 3), zoom: 2)
                && !Recorte.esRecuadro(CGRect(x: 0, y: 0, width: 10, height: 2), zoom: 2),
                "0.53: el recuadro entre dos puntos, y un recuadro de 6 puntos de la pantalla o más a lo ancho y a lo alto (si no, un "
                + "clic), con el zoom: \(rr)")
    let caja = CGRect(x: 0, y: 0, width: 300, height: 200)
    let dentro = Recorte.zona(CGRect(x: 250, y: 150, width: 100, height: -100), caja: caja)
    r.comprobar(dentro == CGRect(x: 250, y: 50, width: 50, height: 100)
                && Recorte.zona(CGRect(x: 299, y: 10, width: 50, height: 50), caja: caja) == nil
                && Recorte.zona(CGRect(x: 400, y: 10, width: 50, height: 50), caja: caja) == nil
                && Recorte.zona(CGRect(x: 10, y: 10, width: 2, height: 2), caja: caja) == CGRect(x: 10, y: 10, width: 2, height: 2),
                "0.53: la zona, dentro de su página; de menos de 2 puntos de lado (o fuera), ninguna: \(String(describing: dentro))")
    r.comprobar(Recorte.cabe(ancho: 6324, alto: 6324) && !Recorte.cabe(ancho: 6325, alto: 6325)
                && Recorte.cabe(ancho: 40_000_000, alto: 1) && !Recorte.cabe(ancho: 40_000_001, alto: 1)
                && !Recorte.cabe(ancho: 0, alto: 10) && !Recorte.cabe(ancho: 10, alto: 0)
                && Recorte.cabe(ancho: 100, alto: 100, maximo: 10_000) && !Recorte.cabe(ancho: 101, alto: 100, maximo: 10_000)
                && Recorte.escala == 3 && Recorte.maximoPixeles == 40_000_000,
                "0.53: la imagen, a 3 píxeles por punto y de 40 Mpx como mucho (como el visor de Apple)")
    let t1 = Recorte.tamanoMiniatura(ancho: 1000, alto: 500)
    let t2 = Recorte.tamanoMiniatura(ancho: 100, alto: 50)
    let t3 = Recorte.tamanoMiniatura(ancho: 400, alto: 2000)
    let t0 = Recorte.tamanoMiniatura(ancho: 0, alto: 0)
    r.comprobar(t1.ancho == 368 && t1.alto == 184 && t2.ancho == 100 && t2.alto == 50 && t3.ancho == 52 && t3.alto == 260
                && t0.ancho == 1 && t0.alto == 1,
                "0.53: la miniatura de la tarjeta, dentro de 368 × 260 píxeles y sin agrandar: \(t1), \(t2), \(t3)")
    // una imagen de 30 × 20, roja: su PNG (la firma de PNG), su TIFF y la miniatura, del mismo tamaño (no se agranda)
    var hecho: Recorte.Hecho? = nil
    if let espacio = CGColorSpace(name: CGColorSpace.sRGB),
       let ctx = CGContext(data: nil, width: 30, height: 20, bitsPerComponent: 8, bytesPerRow: 0, space: espacio,
                           bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 30, height: 20))
        if let img = ctx.makeImage() { hecho = Recorte.preparar(img) }
    }
    let firma = hecho.map { Array($0.png.prefix(4)) } ?? []
    r.comprobar(firma == [0x89, 0x50, 0x4E, 0x47] && (hecho?.tiff?.count ?? 0) > 0 && hecho?.ancho == 30 && hecho?.alto == 20
                && hecho?.miniatura?.width == 30 && hecho?.miniatura?.height == 20,
                "0.53: lo que va al portapapeles: la imagen en PNG y en TIFF, y la miniatura de la tarjeta: \(firma)")
    let zona = CGRect(x: 0, y: 0, width: 800, height: 600)
    let tam = CGSize(width: 200, height: 174)
    let libre = Recorte.sitioTarjeta(tam, en: zona, paleta: CGRect(x: 740, y: 14, width: 40, height: 200))
    let alLado = Recorte.sitioTarjeta(tam, en: zona, paleta: CGRect(x: 740, y: 380, width: 40, height: 200))
    let encima = Recorte.sitioTarjeta(tam, en: zona, paleta: CGRect(x: 150, y: 380, width: 640, height: 200))
    let sinPaleta = Recorte.sitioTarjeta(tam, en: zona, paleta: nil)
    r.comprobar(libre == CGPoint(x: 578, y: 408) && sinPaleta == libre && alLado == CGPoint(x: 528, y: 408)
                && encima == CGPoint(x: 578, y: 194),
                "0.53: la tarjeta, abajo a la derecha; si pisa la paleta, a su izquierda o, si no cabe, encima: \(libre), "
                + "\(alLado), \(encima)")
    // 0.54: cuánto se queda la tarjeta, como la miniatura de ⇧⌘4: 5 s; con el puntero encima, no se va; al salir, al cabo de 1 s
    var plazo = PlazoTarjeta(ahora: 100)
    let cinco = !plazo.seVa(ahora: 104.9) && plazo.seVa(ahora: 105) && plazo.falta(ahora: 101) == 4
    plazo.entra()
    let encimaNo = !plazo.seVa(ahora: 200) && plazo.falta(ahora: 200) == nil
    plazo.sale(ahora: 200)
    let trasSalir = !plazo.seVa(ahora: 200.5) && plazo.seVa(ahora: 201) && plazo.falta(ahora: 200.5) == 0.5
    r.comprobar(cinco && encimaNo && trasSalir && PlazoTarjeta.dura == 5 && PlazoTarjeta.trasSalir == 1,
                "0.54: la tarjeta del recorte se va a los 5 s; con el puntero encima, no; al salir, al cabo de 1 s")
    var paso = PlazoTarjeta(ahora: 0)
    paso.entra()
    paso.sale(ahora: 1.5)
    var otraVez = paso
    otraVez.sale(ahora: 3)
    r.comprobar(paso.hasta == 5 && !paso.seVa(ahora: 4.9) && paso.seVa(ahora: 5) && otraVez == paso,
                "0.54: si el puntero solo pasa por encima, siguen los 5 s; salir sin estar encima no cambia nada")
}

func probarMarcas(_ r: inout ResultadoPruebas) {
    probarFranjas(&r)
    probarDiario(&r)
    probarDeshacer(&r)
    probarRecorte(&r)
    probarCursorHerramienta(&r)
    probarGuardado(&r)
    probarNotasYCuadros(&r)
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
    let da4 = Marcas.letra(deDA: "/Helv 10 Tf\r\n0.5 g")
    let da5 = Marcas.letra(deDA: "1 0 0 rg\r/Helv 8 Tf\n")
    r.comprobar(da4.tamano == 10 && da4.color == "#808080" && da5.tamano == 8 && da5.color == "#FF0000",
                "0.57.1: la letra de un /DA con renglones de Windows («\\r\\n») o de los Mac antiguos («\\r»): \(da4) \(da5)")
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
                + "de la Mesa, el mensaje en magenta, el escondido sin dibujar y, desde la 0.48.1, pintados por la Mesa: el de "
                + "renglones que se pisan, una sola vez; desde la 0.49, también la raya del subrayado y la del tachado, y el "
                + "trazo a mano, de PDFium): \(distintos)")

    // 0.53: el recorte de Recortar, sin las marcas: la página 1 entera, como la vista previa de un enlace (con ellas: donde
    // hay una, su color) y sin ellas (ahí, solo el papel o la letra, grises: la página de prueba no tiene más que letra negra)
    let gp = geometriasMarcasPrueba[1] ?? GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 300, height: 200), giro: 0)
    let entera = gp.aVista(gp.caja)
    let conMarcas = motor.esperando { doc.recorte(pagina: 1, escala: escalaPixelesMarcas, zona: entera) }
    let sinMarcas = motor.esperando {
        doc.recorte(pagina: 1, escala: escalaPixelesMarcas, zona: entera, marcas: false, maximo: Recorte.maximoPixeles)
    }
    let grande = motor.esperando {
        doc.recorte(pagina: 1, escala: 40, zona: entera, marcas: false, maximo: Recorte.maximoPixeles)
    }
    if case .success(let con) = conMarcas, case .success(let sin) = sinMarcas {
        var malos: [String] = []
        let gris = { (c: (Int, Int, Int)) in abs(c.0 - c.1) <= 8 && abs(c.1 - c.2) <= 8 }
        for (que, x, y, rr, gg, bb) in pixelesMarcasPrueba where !gris((rr, gg, bb)) {
            guard let a = pixel(con, x, y), let b = pixel(sin, x, y) else {
                malos.append("\(que): fuera de la imagen")
                continue
            }
            if gris(a) { malos.append("\(que), con las marcas, sin color: \(a)") }
            if !gris(b) { malos.append("\(que), sin las marcas, con color: \(b)") }
        }
        var hizoGrande = false
        if case .success = grande { hizoGrande = true }
        r.comprobar(malos.isEmpty && sin.width == con.width && sin.height == con.height && sin.width == 600 && !hizoGrande,
                    "0.53: el recorte sin las marcas (sin las de PDFium ni las que pinta la Mesa), del tamaño del de siempre, "
                    + "y uno de más de 40 Mpx no se hace: \(malos)")
    } else {
        r.comprobar(false, "0.53: el recorte de la página 1 del PDF de las marcas: \(conMarcas), \(sinMarcas)")
    }

    // 0.49: la página otra vez, con un diario: el resaltado de Acrobat cambiado a verde; el mensaje y el trazo a mano
    // borrados (el trazo, ya dibujado: PDFium le ha agrandado el /Rect, y su id es el de antes); un tachado nuevo; y el
    // comentario de una nota (no cambia el dibujo). Luego, sin diario: como al principio
    func comparar(_ img: CGImage, _ casos: [(String, Int, Int, Int, Int, Int)]) -> [String] {
        var malos: [String] = []
        for (que, x, y, rr, gg, bb) in casos {
            guard let p = pixel(img, x, y) else {
                malos.append("\(que): fuera de la imagen")
                continue
            }
            if abs(p.0 - rr) > 4 || abs(p.1 - gg) > 4 || abs(p.2 - bb) > 4 { malos.append("\(que): \(p) en vez de (\(rr), \(gg), \(bb))") }
        }
        return malos
    }
    motor.esperando { doc.ponerDiario(diarioMarcasPrueba, paginas: [1]) }
    let conDiario = motor.esperando { doc.imagen(pagina: 1, escala: escalaPixelesMarcas) }
    let cuenta = motor.esperando { doc.marcasHomogeneizadas }
    if case .success(let img2) = conDiario {
        let malos = comparar(img2, pixelesDiarioPrueba)
        r.comprobar(malos.isEmpty && cuenta == homogeneizadasPagina1Prueba,
                    "0.49: la página dibujada otra vez con el diario (la marca cambiada, como dice él; las borradas, también el "
                    + "trazo a mano, sin dibujar; la nueva, encima) y sin contar otra vez las del PDF (\(cuenta)): \(malos)")
    } else {
        r.comprobar(false, "0.49: no se pudo dibujar la página 1 con el diario: \(conDiario)")
    }
    motor.esperando { doc.ponerDiario(DiarioMarcas(), paginas: nil) }
    let sinDiario = motor.esperando { doc.imagen(pagina: 1, escala: escalaPixelesMarcas) }
    if case .success(let img3) = sinDiario {
        let malos = comparar(img3, pixelesMarcasPrueba)
        r.comprobar(malos.isEmpty, "0.49: sin diario, la página vuelve a ser la del PDF (lo borrado, otra vez; su /F, el de "
                    + "antes): \(malos)")
    } else {
        r.comprobar(false, "0.49: no se pudo dibujar la página 1 sin el diario: \(sinDiario)")
    }
}
