// Visor propio · Recortar (F4, desde la 0.53; main/VISOR.md §7b, «Recortar (0.53)»). Como la herramienta Recortar del visor de
// Apple (MesaMac.copiarRecorte e imagen, en TCEE.swift; «F4 copia la Mesa tal cual»): un recuadro arrastrado, o lo
// seleccionado o una marca desde su menú, como imagen al portapapeles, para pegarla en GoodNotes o donde se quiera. La imagen,
// a 3 píxeles por punto (216 por pulgada, sea cual sea el zoom), sobre blanco y sin las marcas, derecha aunque la página vaya
// girada y de 40 Mpx como mucho; en PNG y en TIFF. Desde la 0.54, como ⇧⌘4 del Mac (el usuario, 22/12/2026): al soltar, el
// recuadro se va, y la tarjeta (TarjetaRecorte, de la app, por ControlesMesa) se queda 5 s abajo a la derecha con su
// miniatura; con el puntero encima no se va (PlazoTarjeta). Ya no se mira el portapapeles.
//
// Aquí, lo que no necesita PDFium ni la pantalla, para probarlo (PruebasMarcas.swift, probarRecorte): el recuadro y si es un
// recuadro o un clic, la zona dentro de su página, si la imagen cabe, lo que va al portapapeles y la miniatura de la tarjeta,
// dónde va la tarjeta y cuánto se queda (PlazoTarjeta, 0.54); y la vista del recuadro (VistaZonaRecorte). El dibujo lo hace
// el motor (DocumentoPDFium.recorte, con `marcas` false: sin FPDF_ANNOT ni las marcas de la Mesa, I1) y lo demás,
// MesaLectura (bloque «Recortar»).

import Foundation
import CoreGraphics
#if canImport(AppKit)
import AppKit
#endif

enum Recorte {
    /// Píxeles por punto de la imagen (MesaMac.imagen)
    static let escala: Double = 3
    /// Lo más que puede tener la imagen, en píxeles (MesaMac.imagen)
    static let maximoPixeles = 40_000_000
    /// Lo menos que mide una zona, en puntos del PDF (MesaMac.zonaDe)
    static let minimoPuntos: CGFloat = 2
    /// Lo menos que se arrastra a lo ancho y a lo alto, en puntos de la pantalla, para que sea un recuadro y no un clic
    /// (MesaMac, al soltar el gesto .recuadro)
    static let umbralPantalla: CGFloat = 6
    /// La miniatura de la tarjeta: el doble de lo que se ve en ella (TarjetaRecorte: 184 × 130 puntos como mucho), para que
    /// salga nítida en las pantallas Retina sin guardar la imagen entera
    static let miniaturaMaxima = CGSize(width: 368, height: 260)
    /// El recuadro entre dos puntos
    static func recuadro(_ a: CGPoint, _ b: CGPoint) -> CGRect {
        CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// Si lo arrastrado (en puntos del lienzo, con `zoom`) es un recuadro: de 6 puntos de la pantalla o más a lo ancho y a lo
    /// alto. Si no, es un clic
    static func esRecuadro(_ r: CGRect, zoom: CGFloat) -> Bool {
        r.width * zoom >= umbralPantalla && r.height * zoom >= umbralPantalla
    }

    /// La zona dentro de su página (espacio del PDF; `caja`, la de la página); nil si queda de menos de 2 puntos de lado
    static func zona(_ z: CGRect, caja: CGRect) -> CGRect? {
        let r = z.standardized.intersection(caja.standardized)
        guard !r.isNull, r.width >= minimoPuntos, r.height >= minimoPuntos else { return nil }
        return r
    }

    /// Si cabe una imagen de ese tamaño (en píxeles): como mucho `maximo` píxeles en total
    static func cabe(ancho: Int, alto: Int, maximo: Int = maximoPixeles) -> Bool {
        ancho > 0 && alto > 0 && ancho <= maximo / alto
    }

    /// Lo que va al portapapeles: la imagen en PNG y en TIFF (los dos, como MesaMac: unos programas leen uno y otros el
    /// otro), y la miniatura de la tarjeta
    struct Hecho {
        let png: Data
        let tiff: Data?
        let miniatura: CGImage?
        let ancho: Int
        let alto: Int
    }

    #if canImport(AppKit)
    /// La imagen, lista para el portapapeles (fuera del hilo principal: con una grande, tarda). Solo en el Mac (0.57: fuera del
    /// núcleo, VISOR.md §3)
    static func preparar(_ img: CGImage) -> Hecho? {
        let rep = NSBitmapImageRep(cgImage: img)
        guard let png = rep.representation(using: .png, properties: [:]) else { return nil }
        return Hecho(png: png, tiff: rep.tiffRepresentation, miniatura: miniatura(img), ancho: img.width, alto: img.height)
    }
    #endif

    /// El tamaño de la miniatura: la imagen entera dentro de `miniaturaMaxima`, sin agrandarla
    static func tamanoMiniatura(ancho: Int, alto: Int) -> (ancho: Int, alto: Int) {
        guard ancho > 0, alto > 0 else { return (1, 1) }
        let f = min(1, Double(miniaturaMaxima.width) / Double(ancho), Double(miniaturaMaxima.height) / Double(alto))
        return (max(1, Int((Double(ancho) * f).rounded())), max(1, Int((Double(alto) * f).rounded())))
    }

    /// La imagen, en pequeño (tamanoMiniatura), para la tarjeta
    static func miniatura(_ img: CGImage) -> CGImage? {
        let t = tamanoMiniatura(ancho: img.width, alto: img.height)
        guard let espacio = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: t.ancho, height: t.alto, bitsPerComponent: 8, bytesPerRow: 0, space: espacio,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: t.ancho, height: t.alto))
        return ctx.makeImage()
    }

    /// Dónde va la tarjeta (de tamaño `tam`) en la capa de los controles, de arriba abajo: abajo a la derecha de `caja`; si pisa
    /// la paleta, a su izquierda o, si no cabe, encima de ella (VistaMesa.colocarTarjeta)
    static func sitioTarjeta(_ tam: CGSize, en caja: CGRect, paleta: CGRect?) -> CGPoint {
        var o = CGPoint(x: max(caja.minX + 4, caja.maxX - tam.width - 22), y: max(caja.minY + 4, caja.maxY - tam.height - 18))
        if let p = paleta, CGRect(origin: o, size: tam).insetBy(dx: -8, dy: -8).intersects(p) {
            if p.minX - tam.width - 12 >= caja.minX + 4 {
                o.x = p.minX - tam.width - 12
            } else if p.minY - tam.height - 12 >= caja.minY + 4 {
                o.y = p.minY - tam.height - 12
            }
        }
        return o
    }
}

/// 0.54: cuánto se queda la tarjeta del recorte, como la miniatura de ⇧⌘4 del Mac: `dura` (5 s) desde el recorte; con el
/// puntero encima no se va, y al salir de ella, al cabo de `trasSalir` (1 s, para que no parpadee al pasar por encima) o de
/// lo que quede de los 5 s, si es más. Un recorte nuevo empieza otro plazo. Sin reloj propio: se le da la hora (segundos de
/// un reloj que solo avanza), para probarlo
struct PlazoTarjeta: Equatable {
    static let dura: TimeInterval = 5
    static let trasSalir: TimeInterval = 1

    /// Cuándo se va, si el puntero no está encima
    private(set) var hasta: TimeInterval
    private(set) var encima = false

    init(ahora: TimeInterval) {
        hasta = ahora + PlazoTarjeta.dura
    }

    /// El puntero entra en la tarjeta: mientras siga encima, no se va
    mutating func entra() {
        encima = true
    }

    /// El puntero sale de la tarjeta (si no estaba encima, nada)
    mutating func sale(ahora: TimeInterval) {
        guard encima else { return }
        encima = false
        hasta = max(hasta, ahora + PlazoTarjeta.trasSalir)
    }

    /// Si toca quitarla ya
    func seVa(ahora: TimeInterval) -> Bool {
        !encima && ahora >= hasta
    }

    /// Lo que falta para quitarla (0 si ya toca); nil con el puntero encima: hasta que salga
    func falta(ahora: TimeInterval) -> TimeInterval? {
        encima ? nil : max(0, hasta - ahora)
    }
}

// 0.57 (F6): la vista del Mac (NSView), fuera del núcleo (VISOR.md §3)
#if canImport(AppKit)
/// El recuadro de Recortar, como RecuadroMesa en el visor de Apple: el color de acento del Mac al 8 % y un filo discontinuo de
/// 1 punto (4 y 3), en la capa de los controles (en puntos de la pantalla), mientras se arrastra (desde la 0.54, al soltar se
/// va, como en ⇧⌘4: lo recortado ya no queda marcado). No recibe el ratón
final class VistaZonaRecorte: NSView {
    private let filo = CAShapeLayer()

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

    override func setFrameSize(_ tam: NSSize) {
        super.setFrameSize(tam)
        needsDisplay = true
    }

    override func updateLayer() {
        guard let capa = layer else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)   // sin animar el filo mientras se arrastra
        capa.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.08).cgColor
        if filo.superlayer !== capa { capa.addSublayer(filo) }
        filo.frame = capa.bounds
        filo.path = CGPath(rect: capa.bounds.insetBy(dx: 0.5, dy: 0.5), transform: nil)
        filo.fillColor = nil
        filo.strokeColor = NSColor.controlAccentColor.cgColor
        filo.lineWidth = 1
        filo.lineDashPattern = [4, 3]
        CATransaction.commit()
    }
}
#endif
