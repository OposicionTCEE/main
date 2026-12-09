// Vista de lectura del visor propio (0.19, F2): el documento en una columna que se desplaza, con zoom (pellizco, ⌘+ y ⌘−,
// ajustar al ancho). La pinta con las imágenes que le da MesaLectura, que las pide al motor y las guarda en el cupo (R1).
// AppKit, sin PDFium. No depende de TCEE.swift (I2).

import AppKit

/// La vista de desplazamiento centra el lienzo cuando es más estrecho (o más bajo) que ella, como Vista Previa
final class ClipCentrado: NSClipView {
    override func constrainBoundsRect(_ propuesto: NSRect) -> NSRect {
        var r = super.constrainBoundsRect(propuesto)
        guard let documento = documentView else { return r }
        let f = documento.frame
        if r.width > f.width { r.origin.x = f.minX - (r.width - f.width) / 2 }
        if r.height > f.height { r.origin.y = f.minY - (r.height - f.height) / 2 }
        return r
    }
}

/// El lienzo: todas las páginas, una debajo de otra (DisposicionPaginas). De cada página que toca lo que hay que pintar,
/// el papel y la mejor imagen que haya (la de la escala buena o, mientras llega, otra estirada); sin ninguna, la página en
/// blanco.
final class LienzoLectura: NSView {
    var disposicion = DisposicionPaginas(tamanos: [])
    /// La imagen que pintar en una página (desde 1); la da MesaLectura, que la busca en el cupo
    var imagenDe: (Int) -> CGImage? = { _ in nil }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    override func draw(_ zona: NSRect) {
        let borde = NSColor(calibratedWhite: 0, alpha: 0.14)
        let calidad: [NSImageRep.HintKey: Any] = [.interpolation: NSNumber(value: NSImageInterpolation.high.rawValue)]
        for p in disposicion.paginas(en: zona) {
            let m = disposicion.marco(p)
            borde.setFill()
            NSBezierPath(rect: m.insetBy(dx: -0.75, dy: -0.75)).fill()
            NSColor.white.setFill()
            NSBezierPath(rect: m).fill()
            if let img = imagenDe(p) {
                let imagen = NSImage(cgImage: img, size: m.size)
                imagen.draw(in: m, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: calidad)
            }
        }
    }
}

/// La vista entera: una vista de desplazamiento con zoom, con el lienzo dentro. Cuenta a MesaLectura cuándo se mueve y cuándo
/// empieza y acaba un pellizco (mientras dura, no se piden imágenes nuevas: se estiran las que hay). Como VistaMesa, se ve
/// mientras la Mesa está a la vista aunque no haya documento (entonces, transparente), para recibir los PDF que se sueltan.
final class VistaLectura: NSView {
    let desplazamiento = NSScrollView()
    let lienzo = LienzoLectura(frame: .zero)
    var alMoverse: () -> Void = {}
    var alEmpezarZoom: () -> Void = {}
    var alAcabarZoom: () -> Void = {}
    var alSoltar: ([URL]) -> Void = { _ in }

    /// Con documento se ve la vista de desplazamiento; sin él, nada (la página web enseña lo suyo debajo)
    var hayDocumento = false {
        didSet { desplazamiento.isHidden = !hayDocumento }
    }

    static let zoomMinimo: CGFloat = 0.1
    static let zoomMaximo: CGFloat = 8
    static let pasoZoom: CGFloat = 1.25

    override init(frame: NSRect) {
        super.init(frame: frame)
        let clip = ClipCentrado(frame: .zero)
        clip.drawsBackground = false
        clip.postsBoundsChangedNotifications = true
        desplazamiento.contentView = clip
        desplazamiento.documentView = lienzo
        desplazamiento.hasVerticalScroller = true
        desplazamiento.hasHorizontalScroller = true
        desplazamiento.autohidesScrollers = true
        desplazamiento.allowsMagnification = true
        desplazamiento.minMagnification = VistaLectura.zoomMinimo
        desplazamiento.maxMagnification = VistaLectura.zoomMaximo
        desplazamiento.drawsBackground = true
        desplazamiento.frame = bounds
        desplazamiento.autoresizingMask = [.width, .height]
        desplazamiento.isHidden = true
        addSubview(desplazamiento)
        registerForDraggedTypes([.fileURL])
        let centro = NotificationCenter.default
        centro.addObserver(self, selector: #selector(movido(_:)), name: NSView.boundsDidChangeNotification, object: clip)
        centro.addObserver(self, selector: #selector(empiezaZoom(_:)), name: NSScrollView.willStartLiveMagnifyNotification,
                           object: desplazamiento)
        centro.addObserver(self, selector: #selector(acabaZoom(_:)), name: NSScrollView.didEndLiveMagnifyNotification,
                           object: desplazamiento)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    /// Los ficheros del Mac que trae lo que se arrastra (como VistaMesa.ficheros)
    static func ficheros(_ info: NSDraggingInfo) -> [URL] {
        let opciones: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        return (info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: opciones) as? [URL]) ?? []
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        return VistaLectura.ficheros(sender).isEmpty ? [] : .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let u = VistaLectura.ficheros(sender)
        guard !u.isEmpty else { return false }
        alSoltar(u)
        return true
    }

    @objc private func movido(_ aviso: Notification) { alMoverse() }
    @objc private func empiezaZoom(_ aviso: Notification) { alEmpezarZoom() }
    @objc private func acabaZoom(_ aviso: Notification) { alAcabarZoom() }

    /// Pone otro documento (o ninguno): el lienzo, del tamaño de su disposición
    func poner(_ d: DisposicionPaginas) {
        lienzo.disposicion = d
        lienzo.frame = NSRect(origin: .zero, size: d.tamano)
        lienzo.needsDisplay = true
    }

    /// Lo que se ve, en puntos del lienzo
    var zonaVisible: CGRect { desplazamiento.contentView.bounds }

    /// El zoom (1: un punto de la página, un punto de la pantalla)
    var zoom: CGFloat { desplazamiento.magnification }

    /// Píxeles de la pantalla por punto de la página, con el zoom de ahora
    var pixelesPorPunto: CGFloat {
        let pantalla = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        return desplazamiento.magnification * pantalla
    }

    /// Cambia el zoom sin moverse del centro de lo que se ve
    func ponerZoom(_ z: CGFloat) {
        let nuevo = min(VistaLectura.zoomMaximo, max(VistaLectura.zoomMinimo, z))
        let zona = zonaVisible
        desplazamiento.setMagnification(nuevo, centeredAt: NSPoint(x: zona.midX, y: zona.midY))
    }

    /// El zoom con el que el lienzo (sus márgenes incluidos) cabe a lo ancho
    var zoomAlAncho: CGFloat {
        let ancho = desplazamiento.contentSize.width
        let lienzoAncho = lienzo.disposicion.tamano.width
        guard ancho > 0, lienzoAncho > 0 else { return 1 }
        return min(VistaLectura.zoomMaximo, max(VistaLectura.zoomMinimo, ancho / lienzoAncho))
    }

    /// Lleva la altura `y` del lienzo a lo alto de lo que se ve (sin salirse)
    func irA(y: CGFloat) {
        let clip = desplazamiento.contentView
        let propuesto = NSRect(origin: NSPoint(x: clip.bounds.origin.x, y: y), size: clip.bounds.size)
        let r = clip.constrainBoundsRect(propuesto)
        clip.scroll(to: r.origin)
        desplazamiento.reflectScrolledClipView(clip)
    }

    /// Baja (o sube, con negativos) `puntos` de la pantalla
    func bajar(_ puntos: CGFloat) {
        let z = max(VistaLectura.zoomMinimo, desplazamiento.magnification)
        irA(y: zonaVisible.minY + puntos / z)
    }

    /// Alto de lo que se ve, en puntos de la pantalla
    var altoPantalla: CGFloat { desplazamiento.contentSize.height }
}
