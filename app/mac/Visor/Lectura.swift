// Vista de lectura del visor propio (0.19, F2): el documento en una columna que se desplaza, con zoom (pellizco, ⌘+ y ⌘−,
// ajustar al ancho). La pinta con las imágenes que le da MesaLectura, que las pide al motor y las guarda en el cupo (R1).
// AppKit, sin PDFium. No depende de TCEE.swift (I2).
//
// Nitidez (0.19.1, I12): lo desplazado, el sitio de la vista y cada página caen en píxeles enteros de la pantalla, y la imagen
// buena de una página se pinta píxel a píxel, sin suavizar (Encaje, en Disposicion.swift). En la 0.19 las páginas caían entre
// píxeles y se pedía suavizado (aunque la imagen decía que no; no se sabe cuál mandaba), y se veía algo más borrosa que con el
// visor de Apple. La 0.19.1 sacaba la escala de `ctm`, que no lleva el zoom (daba 1): nada se pintaba píxel a píxel. Desde la
// 0.19.2, el encaje se hace en los píxeles del contexto (`convertToDeviceSpace`). Desde la 0.34, la imagen que no cae
// píxel a píxel y hay que encoger (durante un zoom, hasta que llega la exacta) se pinta con el suavizado bajo, que cuesta
// lo que su sitio; con el alto costaba lo que la imagen, y alejar con pellizco se enganchaba (`LienzoLectura.suavizado`).
// Desde la 0.35, esa imagen se recorta a lo que cae en lo que se pinta (`LienzoLectura.recorte`): AppKit pinta el lienzo
// por partes y CoreGraphics procesaba la imagen entera en cada una (VISOR.md §9, «Resultado de la 0.34»).
// Desde la 0.37, el lienzo por capas (LienzoCapas.swift) es una subclase de LienzoLectura (que deja de ser `final`); la vista
// lo usa si se lo piden (`porCapas`, al renovar el lienzo) y le avisa al desplazar o hacer zoom. Nada más cambia aquí.
// Desde la 0.40 (F3), el ratón: el lienzo cuenta a MesaLectura cuándo se pulsa, se arrastra y se suelta (`alRaton`), y pinta
// lo seleccionado que le da (`seleccionDe`), encima de la página, multiplicando, como lo hallado.
// Desde la 0.55 (F5), solo queda el lienzo por capas: LienzoLectura ya no pinta (se quitaron su dibujo, el suavizado de la
// 0.34 y el recorte de la 0.35, que solo usaba él) y se queda como la base de LienzoCapas, con lo que MesaLectura le pone y
// el ratón; también se quitaron las medidas de prueba (`alMedir` y la línea «nitidez», `alPintar`, `alPintarEnBlanco` y
// `ClipCentrado.desvioAntes`). El encaje en píxeles enteros (I12) se queda.

import AppKit

/// La vista de desplazamiento centra el lienzo cuando es más estrecho (o más bajo) que ella, como Vista Previa, y deja lo que
/// se ve empezando en un píxel entero de la pantalla (0.19.1)
final class ClipCentrado: NSClipView {
    override func constrainBoundsRect(_ propuesto: NSRect) -> NSRect {
        var r = super.constrainBoundsRect(propuesto)
        guard let documento = documentView else { return r }
        let f = documento.frame
        if r.width > f.width { r.origin.x = f.minX - (r.width - f.width) / 2 }
        if r.height > f.height { r.origin.y = f.minY - (r.height - f.height) / 2 }
        // en píxeles enteros con el zoom de r (el ancho del marco entre el de r): si no, la pantalla mezcla los píxeles de
        // las páginas con sus vecinos al ponerlas en su sitio
        if r.width > 0, frame.width > 0 {
            let escala = frame.width / r.width * (window?.backingScaleFactor ?? 1)
            if r.width < f.width {
                r.origin.x = Encaje.alPixel(r.origin.x, escala, dentroDe: f.minX, f.maxX - r.width)
            } else {
                r.origin.x = Encaje.alPixel(r.origin.x, escala)
            }
            if r.height < f.height {
                r.origin.y = Encaje.alPixel(r.origin.y, escala, dentroDe: f.minY, f.maxY - r.height)
            } else {
                r.origin.y = Encaje.alPixel(r.origin.y, escala)
            }
        }
        return r
    }
}

/// 0.40: lo que cuenta el lienzo del ratón (el botón izquierdo)
enum GestoRaton {
    case pulsar
    case arrastrar
    case soltar
}

/// La base del lienzo: todas las páginas, una debajo de otra (DisposicionPaginas), con lo que MesaLectura le pone (las
/// imágenes, los trozos, lo hallado, lo seleccionado y los adornos de las marcas de cada página) y el ratón. Desde la 0.55
/// (F5) no pinta: lo hace su subclase, el lienzo por capas (LienzoCapas.swift), con una vista por página. Hasta la 0.54
/// pintaba todas las páginas en un solo lienzo con el procesador (el lienzo «de antes», de reserva desde la 0.39).
class LienzoLectura: NSView {
    var disposicion = DisposicionPaginas(tamanos: [])
    /// La imagen que pintar en una página (desde 1); la da MesaLectura, que la busca en el cupo
    var imagenDe: (Int) -> CGImage? = { _ in nil }
    /// 0.27: los trozos de una página a la escala de la pantalla (la página entera a esa escala, en píxeles, y cada trozo con
    /// su sitio en ella), que se pintan encima de la página entera, píxel a píxel
    var trozosDe: (Int) -> (ancho: Int, alto: Int, trozos: [(CGImage, CGRect)])? = { _ in nil }
    /// 0.29: lo hallado al buscar en una página: cada recuadro en la página vista (puntos desde su esquina de arriba a la
    /// izquierda) y si es el hallazgo actual. Se pinta encima, como un rotulador (multiplicando: la letra se sigue leyendo)
    var hallazgosDe: (Int) -> [(CGRect, Bool)] = { _ in [] }
    static let colorHallazgo = CGColor(srgbRed: 1, green: 0.87, blue: 0.3, alpha: 1)
    static let colorHallazgoActual = CGColor(srgbRed: 1, green: 0.62, blue: 0.2, alpha: 1)
    /// 0.40: lo seleccionado en una página, cada recuadro en la página vista (puntos desde su esquina de arriba a la
    /// izquierda), como lo hallado
    var seleccionDe: (Int) -> [CGRect] = { _ in [] }
    /// 0.40: el ratón sobre el lienzo: pulsar, arrastrar y soltar el botón izquierdo, con el punto en puntos del lienzo
    var alRaton: (GestoRaton, CGPoint, NSEvent) -> Void = { _, _, _ in }
    /// 0.48 (F4): lo que se pinta encima de una página por las marcas (el contorno de la elegida y la señal de un
    /// comentario: Marcas.swift), en la página vista, encima de lo seleccionado
    var adornosDe: (Int) -> [AdornoMarca] = { _ in [] }
    /// 0.48: el botón derecho del ratón (el clic secundario), con el punto en puntos del lienzo
    var alSecundario: (CGPoint, NSEvent) -> Void = { _, _ in }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    // 0.40: el ratón, a MesaLectura (el teclado sigue en la página web: el lienzo no se lo queda)
    override func mouseDown(with evento: NSEvent) {
        alRaton(.pulsar, convert(evento.locationInWindow, from: nil), evento)
    }

    override func mouseDragged(with evento: NSEvent) {
        alRaton(.arrastrar, convert(evento.locationInWindow, from: nil), evento)
    }

    override func mouseUp(with evento: NSEvent) {
        alRaton(.soltar, convert(evento.locationInWindow, from: nil), evento)
    }

    // 0.48: el botón derecho, a MesaLectura (el menú de la marca o de lo seleccionado, como en Vista Previa y PDF Expert)
    override func rightMouseDown(with evento: NSEvent) {
        alSecundario(convert(evento.locationInWindow, from: nil), evento)
    }

    /// 0.48: los adornos de las marcas cambiaron en esas páginas (nil: en todas las que se ven): se repintan (el lienzo por
    /// capas, en cambio, pone al día sus vistas)
    func adornosCambiados(_ paginas: Set<Int>?) {
        guard let ps = paginas else {
            needsDisplay = true
            return
        }
        for p in ps { setNeedsDisplay(disposicion.marco(p).insetBy(dx: -12, dy: -12)) }
    }

    /// 0.40: lo seleccionado cambió en esas páginas: se repintan (el lienzo por capas, en cambio, pone al día sus vistas)
    func seleccionCambiada(_ paginas: Set<Int>) {
        for p in paginas { setNeedsDisplay(disposicion.marco(p).insetBy(dx: -3, dy: -3)) }
    }
}

/// La vista entera: una vista de desplazamiento con zoom, con el lienzo dentro. Cuenta a MesaLectura cuándo se mueve y cuándo
/// empieza y acaba un pellizco (mientras dura, no se piden imágenes nuevas: se estiran las que hay). Se ve mientras la Mesa
/// está a la vista aunque no haya documento (entonces, transparente), para recibir los PDF que se sueltan.
final class VistaLectura: NSView {
    let desplazamiento = NSScrollView()
    /// 0.22.2: se cambia por uno nuevo con renovarLienzo. Desde la 0.55, siempre el lienzo por capas (hasta la 0.54, el de
    /// antes o el por capas, según `porCapas`)
    private(set) var lienzo = LienzoCapas(frame: .zero)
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

    /// Los ficheros del Mac que trae lo que se arrastra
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

    @objc private func movido(_ aviso: Notification) {
        lienzo.actualizar()         // 0.37: las vistas de página, al día con lo que se ve
        alMoverse()
    }
    @objc private func empiezaZoom(_ aviso: Notification) { alEmpezarZoom() }
    @objc private func acabaZoom(_ aviso: Notification) { alAcabarZoom() }

    /// La ventana pasa a otra pantalla (con Retina o sin ella), 0.19.1: el sitio de la vista y lo desplazado, otra vez en
    /// píxeles enteros, y las imágenes, a la escala nueva (las pide MesaLectura al moverse)
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        guard window != nil else { return }
        if let encima = superview { frame = encima.backingAlignedRect(frame, options: .alignAllEdgesNearest) }
        irA(y: zonaVisible.minY)
        alMoverse()
    }

    /// Pone otro documento (o ninguno): el lienzo, del tamaño de su disposición
    func poner(_ d: DisposicionPaginas) {
        lienzo.disposicion = d
        lienzo.frame = NSRect(origin: .zero, size: d.tamano)
        lienzo.needsDisplay = true
    }

    /// 0.22.2: cambia el lienzo por uno nuevo, sin nada dibujado. AppKit sigue teniendo las imágenes que el lienzo dibujó (lo
    /// que se ve y lo que prepara arriba y abajo) hasta que lo redibuja entero, y oculto no lo redibuja (VISOR.md §9, «Las
    /// imágenes vivas»): con el lienzo viejo se van. El nuevo saca las imágenes del mismo sitio; se queda sin disposición:
    /// después hay que ponérsela (poner) y colocar el zoom y la posición.
    func renovarLienzo() {
        let nuevo = LienzoCapas(frame: .zero)
        nuevo.imagenDe = lienzo.imagenDe
        nuevo.trozosDe = lienzo.trozosDe
        nuevo.hallazgosDe = lienzo.hallazgosDe
        nuevo.seleccionDe = lienzo.seleccionDe      // 0.40
        nuevo.alRaton = lienzo.alRaton
        nuevo.adornosDe = lienzo.adornosDe          // 0.48
        nuevo.alSecundario = lienzo.alSecundario
        lienzo = nuevo
        desplazamiento.documentView = nuevo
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
        irA(y: y, centroX: nil)
    }

    /// Lo mismo y, desde la 0.23.1, si se da, `centroX` (en puntos del lienzo) en medio de lo que se ve a lo ancho, sin salirse;
    /// si el lienzo es más estrecho que lo que se ve, queda centrado, como siempre (ClipCentrado)
    func irA(y: CGFloat, centroX: CGFloat?) {
        let clip = desplazamiento.contentView
        let x = VistaLectura.origenX(centro: centroX, ancho: clip.bounds.width, actual: clip.bounds.origin.x)
        let propuesto = NSRect(origin: NSPoint(x: x, y: y), size: clip.bounds.size)
        let r = clip.constrainBoundsRect(propuesto)
        clip.scroll(to: r.origin)
        desplazamiento.reflectScrolledClipView(clip)
    }

    /// 0.23.1: dónde empieza a lo ancho lo que se ve para que `centro` quede en medio; sin centro, donde está ahora
    static func origenX(centro: CGFloat?, ancho: CGFloat, actual: CGFloat) -> CGFloat {
        guard let c = centro else { return actual }
        return c - ancho / 2
    }

    /// Baja (o sube, con negativos) `puntos` de la pantalla
    func bajar(_ puntos: CGFloat) {
        let z = max(VistaLectura.zoomMinimo, desplazamiento.magnification)
        irA(y: zonaVisible.minY + puntos / z)
    }

    /// 0.42: mueve lo que se ve `dx`, `dy` puntos del lienzo, sin salirse (el encaje al píxel lo pone ClipCentrado); para
    /// desplazar al llegar al borde arrastrando (MesaLectura)
    func desplazarPor(dx: CGFloat, dy: CGFloat) {
        let clip = desplazamiento.contentView
        let o = clip.bounds.origin
        let propuesto = NSRect(origin: NSPoint(x: o.x + dx, y: o.y + dy), size: clip.bounds.size)
        let r = clip.constrainBoundsRect(propuesto)
        guard r.origin != o else { return }
        clip.scroll(to: r.origin)
        desplazamiento.reflectScrolledClipView(clip)
    }

    /// Alto de lo que se ve, en puntos de la pantalla
    var altoPantalla: CGFloat { desplazamiento.contentSize.height }
}
