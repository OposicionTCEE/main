// Lo que el visor propio enseña de los enlaces (desde la 0.47; main/VISOR.md §7, «Enlaces (0.47)»): abajo a la izquierda,
// adónde lleva el enlace que tiene el ratón encima (RotuloEnlace, como la burbuja de Chrome) y, tras un salto, el botón para
// volver (BotonVolver, como el de Zotero en el iPad); junto al enlace, la vista previa de su destino (VistaPrevia, como en
// Zotero 7 y Skim). Vistas de AppKit sin estado propio, encima de la vista de desplazamiento de VistaLectura: las pone, las
// coloca y las quita MesaLectura.

import AppKit

/// Una etiqueta pequeña, de una línea, con fondo de ayuda
final class RotuloEnlace: NSVisualEffectView {
    private let texto = NSTextField(labelWithString: "")

    override init(frame: NSRect) {
        super.init(frame: frame)
        material = .toolTip
        blendingMode = .withinWindow
        state = .active
        wantsLayer = true
        layer?.cornerRadius = 5
        layer?.masksToBounds = true
        texto.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        texto.textColor = .labelColor
        texto.lineBreakMode = .byTruncatingMiddle
        texto.maximumNumberOfLines = 1
        addSubview(texto)
        isHidden = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// El ratón la atraviesa: lo de debajo (el enlace, la rueda) sigue llegando al documento (revisión de la 0.47)
    override func hitTest(_ point: NSPoint) -> NSView? {
        return nil
    }

    /// Lo que dice; se ajusta a ello, con `anchoMaximo` puntos como mucho
    func poner(_ t: String, anchoMaximo: CGFloat) {
        texto.stringValue = t
        let medida = texto.intrinsicContentSize
        let ancho = min(max(40, anchoMaximo), ceil(medida.width) + 12)
        let alto = ceil(medida.height) + 6
        setFrameSize(NSSize(width: ancho, height: alto))
        texto.frame = NSRect(x: 6, y: 3, width: ancho - 12, height: ceil(medida.height))
    }

    /// Lo que dice ahora (para las pruebas y el registro)
    var dice: String { texto.stringValue }
}

/// El botón «← Volver a la página N»: hace lo mismo que la orden Volver (MesaLectura.volver). No se queda con el teclado: lo
/// tiene la página web, que reparte los atajos de toda la app
final class BotonVolver: NSButton {
    var alPulsar: () -> Void = {}

    override init(frame: NSRect) {
        super.init(frame: frame)
        bezelStyle = .rounded
        controlSize = .regular
        refusesFirstResponder = true
        target = self
        action = #selector(pulsado(_:))
        isHidden = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    @objc private func pulsado(_ sender: Any?) {
        alPulsar()
    }

    /// La rueda y el pellizco sobre el botón, al documento (el botón es hermano de la vista de desplazamiento, no hijo)
    override func scrollWheel(with evento: NSEvent) {
        (superview as? VistaLectura)?.desplazamiento.scrollWheel(with: evento)
    }

    override func magnify(with evento: NSEvent) {
        (superview as? VistaLectura)?.desplazamiento.magnify(with: evento)
    }

    /// El texto, con la página a la que se vuelve, y el tamaño justo para él
    func poner(pagina: Int) {
        title = "← Volver a la página \(pagina)"
        sizeToFit()
    }
}

/// La vista previa del destino de un enlace interno: su franja de página, dibujada por el motor, con borde y sombra
final class VistaPrevia: NSView {
    private let imagen = CALayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        let sombra = NSShadow()
        sombra.shadowBlurRadius = 8
        sombra.shadowOffset = NSSize(width: 0, height: -2)
        sombra.shadowColor = NSColor.black.withAlphaComponent(0.35)
        shadow = sombra
        imagen.backgroundColor = NSColor.white.cgColor
        imagen.borderColor = NSColor.black.withAlphaComponent(0.25).cgColor
        imagen.borderWidth = 1
        imagen.cornerRadius = 6
        imagen.masksToBounds = true
        imagen.contentsGravity = .resize
        layer?.addSublayer(imagen)
        isHidden = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// Como el rótulo, el ratón la atraviesa
    override func hitTest(_ point: NSPoint) -> NSView? {
        return nil
    }

    /// La imagen del recorte, a `tamano` puntos de la pantalla
    func poner(_ img: CGImage, tamano: NSSize) {
        setFrameSize(tamano)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        imagen.frame = bounds
        imagen.contents = img
        CATransaction.commit()
    }

    /// Fuera, con su imagen (vuelve al sistema)
    func quitar() {
        isHidden = true
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        imagen.contents = nil
        CATransaction.commit()
    }

    /// Si enseña algo ahora (para las pruebas)
    var tieneImagen: Bool { imagen.contents != nil }
}
