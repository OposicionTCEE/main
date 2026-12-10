// Trozos de una página para el zoom alto (0.27; VISOR.md §9, R1: «páginas, mosaicos y miniaturas»). Sin AppKit ni PDFium:
// se prueba en PruebasLectura.swift.
//
// Por encima de MotorPDFium.ladoMaximo la página entera no cabe: se pide a la escala que cabe y se estira. Con la 0.27, lo que
// se ve de ella se pide además a la escala de la pantalla, en trozos de `lado` píxeles: una cuadrícula fija desde la esquina
// de arriba a la izquierda de la página entera a esa escala (en píxeles, redondeada como medidasMapa pero sin tope), con la y
// hacia abajo, como el mapa de bits de PDFium. El trozo n (desde 1) es el de la columna (n − 1) % columnas y la fila
// (n − 1) / columnas; en ClaveImagen, `trozo` 0 es la página entera.

import CoreGraphics

struct Trozos {
    static let lado = 1024

    /// La página entera a esta escala, en píxeles
    let anchoPagina: Int
    let altoPagina: Int

    init(tamano: CGSize, escala: Double) {
        anchoPagina = max(1, Int((Double(tamano.width) * escala).rounded()))
        altoPagina = max(1, Int((Double(tamano.height) * escala).rounded()))
    }

    var columnas: Int { (anchoPagina + Trozos.lado - 1) / Trozos.lado }
    var filas: Int { (altoPagina + Trozos.lado - 1) / Trozos.lado }

    /// Dónde cae un trozo (desde 1) en la página entera, en píxeles; nil si no existe
    func rect(_ trozo: Int) -> (x: Int, y: Int, ancho: Int, alto: Int)? {
        guard trozo >= 1, trozo <= columnas * filas else { return nil }
        let x = ((trozo - 1) % columnas) * Trozos.lado
        let y = ((trozo - 1) / columnas) * Trozos.lado
        return (x, y, min(Trozos.lado, anchoPagina - x), min(Trozos.lado, altoPagina - y))
    }

    /// Los trozos que tocan una zona de la página entera (en píxeles, y hacia abajo), fila a fila
    func trozos(en zona: CGRect) -> [Int] {
        guard zona.width > 0, zona.height > 0 else { return [] }
        let x0 = max(0, Int(zona.minX.rounded(.down)))
        let y0 = max(0, Int(zona.minY.rounded(.down)))
        let x1 = min(anchoPagina, Int(zona.maxX.rounded(.up)))
        let y1 = min(altoPagina, Int(zona.maxY.rounded(.up)))
        guard x1 > x0, y1 > y0 else { return [] }
        var res: [Int] = []
        for j in (y0 / Trozos.lado)...((y1 - 1) / Trozos.lado) {
            for i in (x0 / Trozos.lado)...((x1 - 1) / Trozos.lado) {
                res.append(j * columnas + i + 1)
            }
        }
        return res
    }
}
