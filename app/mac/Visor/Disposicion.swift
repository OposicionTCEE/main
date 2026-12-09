// Dónde va cada página en el lienzo de la vista de lectura (0.19, F2). Sin AppKit ni PDFium: se prueba en PruebasLectura.swift.
//
// Una columna de páginas centradas, de arriba abajo, con un margen alrededor y un hueco entre páginas. En puntos de la página
// (escala 1; el zoom lo pone la vista de desplazamiento, con su aumento) y con el origen arriba a la izquierda, como el lienzo,
// que está volteado. Desde la 0.19.1, Encaje: cómo llevar cada página y lo desplazado a píxeles enteros de la pantalla (I12).

import CoreGraphics

struct DisposicionPaginas {
    static let margen: CGFloat = 16
    static let hueco: CGFloat = 12

    /// Índice 0: la página 1
    let marcos: [CGRect]
    /// El lienzo entero
    let tamano: CGSize

    init(tamanos: [CGSize]) {
        var anchoMayor: CGFloat = 0
        for t in tamanos where t.width > anchoMayor { anchoMayor = t.width }
        let ancho = max(1, anchoMayor) + 2 * DisposicionPaginas.margen
        var y = DisposicionPaginas.margen
        var lista: [CGRect] = []
        lista.reserveCapacity(tamanos.count)
        for t in tamanos {
            let w = max(1, t.width)
            let h = max(1, t.height)
            lista.append(CGRect(x: (ancho - w) / 2, y: y, width: w, height: h))
            y += h + DisposicionPaginas.hueco
        }
        marcos = lista
        if lista.isEmpty {
            tamano = CGSize(width: ancho, height: 2 * DisposicionPaginas.margen)
        } else {
            tamano = CGSize(width: ancho, height: y - DisposicionPaginas.hueco + DisposicionPaginas.margen)
        }
    }

    var paginas: Int { marcos.count }

    /// El marco de una página (desde 1); vacío si no existe
    func marco(_ pagina: Int) -> CGRect {
        guard pagina >= 1, pagina <= marcos.count else { return .zero }
        return marcos[pagina - 1]
    }

    /// Las páginas (desde 1) que tocan la zona, de arriba abajo
    func paginas(en zona: CGRect) -> [Int] {
        guard !marcos.isEmpty, zona.width > 0, zona.height > 0 else { return [] }
        // la primera cuyo borde de abajo no queda por encima de la zona (búsqueda binaria: los marcos van de arriba abajo)
        var bajo = 0
        var alto = marcos.count
        while bajo < alto {
            let medio = (bajo + alto) / 2
            if marcos[medio].maxY < zona.minY {
                bajo = medio + 1
            } else {
                alto = medio
            }
        }
        var res: [Int] = []
        var i = bajo
        while i < marcos.count, marcos[i].minY <= zona.maxY {
            if marcos[i].intersects(zona) { res.append(i + 1) }
            i += 1
        }
        return res
    }

    /// La página que más se ve en la zona (la de más alto visible; a igualdad, la de más arriba); 0 si no se ve ninguna
    func actual(en zona: CGRect) -> Int {
        var mejor = 0
        var altoMejor: CGFloat = 0
        for p in paginas(en: zona) {
            let h = marcos[p - 1].intersection(zona).height
            if h > altoMejor {
                altoMejor = h
                mejor = p
            }
        }
        return mejor
    }

    /// Dónde cae una altura del lienzo: en qué página y a qué fracción de su alto (desde arriba; antes de la página, 0).
    /// Para volver al mismo sitio aunque cambie el zoom.
    func posicion(arriba y: CGFloat) -> (pagina: Int, fraccion: CGFloat) {
        guard !marcos.isEmpty else { return (1, 0) }
        var p = 1
        for (i, m) in marcos.enumerated() {
            if m.minY - DisposicionPaginas.hueco <= y { p = i + 1 } else { break }
        }
        let m = marcos[p - 1]
        let f = (y - m.minY) / m.height
        return (p, min(1, max(0, f)))
    }

    /// La altura del lienzo de una posición (la inversa de `posicion`)
    func altura(de posicion: (pagina: Int, fraccion: CGFloat)) -> CGFloat {
        let m = marco(min(max(1, posicion.pagina), max(1, marcos.count)))
        return m.minY + m.height * min(1, max(0, posicion.fraccion))
    }
}

/// Nitidez (0.19.1, VISOR.md §4, I12): cada página, justa en los píxeles de la pantalla. Si cae entre dos píxeles, la pantalla
/// mezcla cada uno con sus vecinos y la página se ve algo borrosa. `escala`: píxeles de la pantalla por punto del lienzo (el
/// zoom por los píxeles por punto de la pantalla: 1 sin Retina, 2 con Retina).
enum Encaje {
    /// Lo que puede apartarse el tamaño de la imagen (en píxeles) del de la página a esa escala para pintarla píxel a píxel:
    /// la imagen se hace con la escala en milésimas y su ancho y su alto se redondean
    static let holgura: CGFloat = 1.5

    /// Un valor del lienzo (en puntos) llevado al píxel entero de la pantalla más cercano
    static func alPixel(_ v: CGFloat, _ escala: CGFloat) -> CGFloat {
        guard escala > 0, escala.isFinite else { return v }
        return (v * escala).rounded() / escala
    }

    /// Como alPixel, sin sacar de [desde, hasta] un valor que estaba dentro (al llegar al final del documento, redondear hacia
    /// fuera dejaría ver un trocito de fondo). Lo que ya estaba fuera (el rebote al pasarse del final) solo se redondea.
    static func alPixel(_ v: CGFloat, _ escala: CGFloat, dentroDe desde: CGFloat, _ hasta: CGFloat) -> CGFloat {
        guard escala > 0, escala.isFinite else { return v }
        var e = alPixel(v, escala)
        if v <= hasta, e > hasta { e = (hasta * escala).rounded(.down) / escala }
        if v >= desde, e < desde { e = (desde * escala).rounded(.up) / escala }
        return e
    }

    /// Lo que un valor en píxeles se aparta del píxel entero más cercano: 0 si cae justo; 0,5 como mucho
    static func desvio(_ v: CGFloat) -> CGFloat {
        return abs(v - v.rounded())
    }

    /// El sitio donde pintar la página `m` (en puntos del lienzo). Con una imagen hecha a la escala de la pantalla (`imagen`,
    /// su tamaño en píxeles, casi el de `m` por `escala`), el sitio empieza en un píxel entero y mide lo que la imagen, para
    /// pintarla píxel a píxel, sin suavizar (`exacta`). Si no (la imagen es de otra escala mientras llega la buena, la página
    /// pasa de ladoMaximo o no hay imagen), los cuatro bordes van al píxel entero más cercano y la imagen se estira.
    static func sitio(_ m: CGRect, escala: CGFloat, imagen: CGSize?) -> (marco: CGRect, exacta: Bool) {
        guard escala > 0, escala.isFinite else { return (m, false) }
        let x = alPixel(m.minX, escala)
        let y = alPixel(m.minY, escala)
        if let i = imagen, abs(i.width - m.width * escala) <= holgura, abs(i.height - m.height * escala) <= holgura {
            return (CGRect(x: x, y: y, width: i.width / escala, height: i.height / escala), true)
        }
        let derecha = alPixel(m.maxX, escala)
        let abajo = alPixel(m.maxY, escala)
        return (CGRect(x: x, y: y, width: max(0, derecha - x), height: max(0, abajo - y)), false)
    }
}
