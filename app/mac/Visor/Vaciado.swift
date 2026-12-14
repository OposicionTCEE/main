// R3 del visor propio (0.22, F2; VISOR.md §9, «Memoria»): vaciar las pestañas que llevan un rato sin estar a la vista. Sin
// AppKit ni PDFium: se prueba en PruebasLectura.swift con un reloj de mentira y con imágenes hechas a mano.
//
// Cada pestaña que deja de estar a la vista apunta cuándo; si sigue sin verse `espera` segundos seguidos, toca vaciarla
// (MesaLectura cierra su documento en PDFium y suelta sus imágenes del cupo; se queda con la foto). Si vuelve antes, se
// borra la cuenta. Las fotos (`FotoPestana`) son copias pequeñas de las páginas que se veían, fuera del cupo: al volver a
// una pestaña vaciada se ven al instante, estiradas, hasta que llega cada página nítida.

import CoreGraphics
import Foundation
import IOSurface

/// R3: cuándo toca vaciar cada pestaña. Los momentos, en segundos de un reloj que solo avanza (MesaLectura usa
/// `ProcessInfo.systemUptime`). Solo en el hilo principal.
final class VaciadoPestanas {
    /// La espera de R3 en producción (VISOR.md §9)
    static let esperaProduccion: TimeInterval = 120
    /// La espera de las versiones de prueba (0.22): el usuario la pidió el 10/12/2026 para ver R3 sin esperar dos minutos
    /// («luego lo aumentamos»). En F5, `MesaLectura.esperaVaciar` vuelve a `esperaProduccion` (VISOR.md §1).
    static let esperaPrueba: TimeInterval = 5

    let espera: TimeInterval
    /// Las pestañas que no están a la vista y aún no se han vaciado: desde cuándo
    private var desde: [Int: TimeInterval] = [:]

    init(espera: TimeInterval) {
        self.espera = espera
    }

    /// La pestaña `n` deja de estar a la vista en `ahora`. Si ya contaba, sigue contando desde antes.
    func dejaDeVerse(_ n: Int, ahora: TimeInterval) {
        if desde[n] == nil { desde[n] = ahora }
    }

    /// La pestaña `n` vuelve a estar a la vista (o se cierra): se borra su cuenta
    func vuelve(_ n: Int) {
        desde.removeValue(forKey: n)
    }

    /// Todo fuera (al reiniciar la Mesa)
    func olvidarTodo() {
        desde = [:]
    }

    /// Si la pestaña está contando (no está a la vista y aún no le ha tocado)
    func cuenta(_ n: Int) -> Bool {
        return desde[n] != nil
    }

    /// Las que en `ahora` llevan `espera` segundos o más sin verse, de menor a mayor. Dejan de contar: quien llama las vacía.
    func tocaVaciar(ahora: TimeInterval) -> [Int] {
        var ya: [Int] = []
        for (n, t) in desde where ahora - t >= espera { ya.append(n) }
        ya.sort()
        for n in ya { desde.removeValue(forKey: n) }
        return ya
    }

    /// Segundos que faltan, desde `ahora`, para que le toque a la primera; nil si no cuenta ninguna
    func siguiente(ahora: TimeInterval) -> TimeInterval? {
        guard let primera = desde.values.min() else { return nil }
        return max(0, primera + espera - ahora)
    }
}

/// R3: la foto de una pestaña que deja de estar a la vista: de cada página que se veía, una copia pequeña de su imagen.
enum FotoPestana {
    /// Lo más que ocupan todas las fotos de una pestaña (R3: ~1 MB, fuera del cupo)
    static let maximo = 1_048_576

    /// La imagen reducida para que ocupe como mucho `bytes` (4 por píxel), con la misma forma; si ya cabe, la misma. En el
    /// mismo espacio de color y con los bytes en el mismo orden que las del motor (MotorPDFium.imagen): los colores no
    /// cambian. nil si no se puede hacer.
    static func reducir(_ imagen: CGImage, bytes: Int) -> CGImage? {
        let ancho = imagen.width
        let alto = imagen.height
        guard ancho > 0, alto > 0, bytes >= 4 else { return nil }
        if imagen.bytesPerRow * alto <= bytes { return imagen }
        let factor = (Double(bytes / 4) / (Double(ancho) * Double(alto))).squareRoot()
        // el ancho, múltiplo de 16 píxeles (filas de 64 bytes): así CoreGraphics no tiene por qué añadir relleno a las filas
        // y la foto no se pasa de `bytes`; el alto, del ancho, para que no cambie la forma
        var w = Int((Double(ancho) * factor).rounded(.down))
        if w >= 16 { w -= w % 16 }
        w = max(1, w)
        let h = max(1, Int((Double(w) * Double(alto) / Double(ancho)).rounded(.down)))
        let orden = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: MotorPDFium.espacioColor, bitmapInfo: orden) else { return nil }   // 0.43: sRGB
        ctx.interpolationQuality = .medium
        // 0.43.2: si la imagen está en una IOSurface, se lee con ella bloqueada para leer, como pide Apple
        let superficie = Superficies.de(imagen)
        if let s = superficie { IOSurfaceLock(s, .readOnly, nil) }
        ctx.draw(imagen, in: CGRect(x: 0, y: 0, width: w, height: h))
        if let s = superficie { IOSurfaceUnlock(s, .readOnly, nil) }
        return ctx.makeImage()
    }

    /// Bytes de una imagen (para la línea del registro)
    static func bytes(_ imagen: CGImage) -> Int {
        return imagen.bytesPerRow * imagen.height
    }
}
