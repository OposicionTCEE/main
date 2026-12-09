// Dónde va cada página en el lienzo de la vista de lectura (0.19, F2). Sin AppKit ni PDFium: se prueba en PruebasLectura.swift.
//
// Una columna de páginas centradas, de arriba abajo, con un margen alrededor y un hueco entre páginas. En puntos de la página
// (escala 1; el zoom lo pone la vista de desplazamiento, con su aumento) y con el origen arriba a la izquierda, como el lienzo,
// que está volteado.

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
