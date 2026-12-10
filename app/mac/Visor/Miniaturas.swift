// Miniaturas del visor propio (0.28, F2): las páginas del documento a la vista, en pequeño, en una columna dentro del panel
// lateral de la Mesa, en el hueco que deja la página web (como PDFThumbnailView en el visor de Apple, 0.11). La página que se
// lee va marcada y el panel la sigue (desde la 0.28.1, en medio del panel); un clic lleva a su página (desde la 0.28.2,
// si la pulsada se veía a medias, el panel se mueve lo justo para enseñarla entera). Cada imagen es la
// versión pequeña de la página
// (MesaLectura.ladoPequeno, 0.26): la misma del cupo (R1), pedida al motor por la misma cola. Esta vista solo la pinta.
//
// DisposicionMiniaturas no usa AppKit y se prueba en PruebasLectura.swift. No depende de TCEE.swift (I2): el color de fondo
// lo pone la envoltura (`fondo`).

import AppKit

/// Dónde va cada miniatura (0.28): una columna de arriba abajo, cada miniatura centrada y con su número debajo. En puntos de
/// la vista, con el origen arriba a la izquierda (la vista está volteada). Sin AppKit, para probarlo.
struct DisposicionMiniaturas {
    /// La caja de cada miniatura, la misma que tenía PDFThumbnailView en el visor de Apple (150 × 196): una A4 queda de
    /// 139 × 196 puntos, que en una pantalla ×2 son casi los 400 píxeles de la versión pequeña
    static let anchoMaximo: CGFloat = 150
    static let altoMaximo: CGFloat = 196
    /// Arriba, abajo y, como mínimo, a los lados
    static let margen: CGFloat = 12
    /// De la miniatura a su número (deja sitio a la marca de la página que se lee)
    static let alNumero: CGFloat = 7
    static let altoNumero: CGFloat = 14
    /// Entre una celda y la siguiente
    static let hueco: CGFloat = 10

    /// Índice 0: la página 1. Solo la miniatura, sin el número
    let marcos: [CGRect]
    /// El lienzo entero
    let tamano: CGSize

    init(tamanos: [CGSize], ancho: CGFloat) {
        let anchoVista = max(1, ancho)
        let cajaAncho = max(1, min(DisposicionMiniaturas.anchoMaximo, anchoVista - 2 * DisposicionMiniaturas.margen))
        let cajaAlto = DisposicionMiniaturas.altoMaximo
        let debajo = DisposicionMiniaturas.alNumero + DisposicionMiniaturas.altoNumero + DisposicionMiniaturas.hueco
        var y = DisposicionMiniaturas.margen
        var lista: [CGRect] = []
        lista.reserveCapacity(tamanos.count)
        for t in tamanos {
            let w = max(1, t.width)
            let h = max(1, t.height)
            let s = min(cajaAncho / w, cajaAlto / h)
            let mw = max(1, (w * s).rounded())
            let mh = max(1, (h * s).rounded())
            lista.append(CGRect(x: ((anchoVista - mw) / 2).rounded(), y: y, width: mw, height: mh))
            y += mh + debajo
        }
        marcos = lista
        if lista.isEmpty {
            tamano = CGSize(width: anchoVista, height: 2 * DisposicionMiniaturas.margen)
        } else {
            tamano = CGSize(width: anchoVista, height: y - DisposicionMiniaturas.hueco + DisposicionMiniaturas.margen)
        }
    }

    var paginas: Int { marcos.count }

    /// La miniatura de una página (desde 1); vacío si no existe
    func marco(_ pagina: Int) -> CGRect {
        guard pagina >= 1, pagina <= marcos.count else { return .zero }
        return marcos[pagina - 1]
    }

    /// La celda de una página, de lado a lado: la miniatura, su número y medio hueco arriba y abajo (para el clic y para
    /// repintar); vacío si no existe
    func celda(_ pagina: Int) -> CGRect {
        let m = marco(pagina)
        guard m.width > 0 else { return .zero }
        let mitad = DisposicionMiniaturas.hueco / 2
        let alto = m.height + DisposicionMiniaturas.alNumero + DisposicionMiniaturas.altoNumero + DisposicionMiniaturas.hueco
        return CGRect(x: 0, y: m.minY - mitad, width: tamano.width, height: alto)
    }

    /// Las páginas (desde 1) cuya celda toca la zona, de arriba abajo
    func paginas(en zona: CGRect) -> [Int] {
        guard !marcos.isEmpty, zona.width > 0, zona.height > 0 else { return [] }
        // la primera cuya celda no acaba por encima de la zona (búsqueda binaria: las celdas van de arriba abajo)
        var bajo = 0
        var alto = marcos.count
        while bajo < alto {
            let medio = (bajo + alto) / 2
            if celda(medio + 1).maxY <= zona.minY {
                bajo = medio + 1
            } else {
                alto = medio
            }
        }
        var res: [Int] = []
        var i = bajo
        while i < marcos.count {
            let c = celda(i + 1)
            if c.minY >= zona.maxY { break }
            if c.intersects(zona) { res.append(i + 1) }
            i += 1
        }
        return res
    }

    /// La página cuya celda contiene el punto; 0 si ninguna
    func pagina(en punto: CGPoint) -> Int {
        guard punto.x >= 0, punto.x <= tamano.width else { return 0 }
        for p in paginas(en: CGRect(x: 0, y: punto.y - 0.5, width: max(1, tamano.width), height: 1)) {
            let c = celda(p)
            if punto.y >= c.minY && punto.y < c.maxY { return p }
        }
        return 0
    }
}

/// El lienzo de las miniaturas: de cada página, el papel, su imagen (la versión pequeña, ajustada a la caja) y su número; la
/// que se lee, marcada. Sin imagen, la página en blanco hasta que llega. Un clic en una celda: `alElegir`.
final class LienzoMiniaturas: NSView {
    var disposicion = DisposicionMiniaturas(tamanos: [], ancho: 1)
    /// La imagen de una página (desde 1); la da MesaLectura, que la busca en el cupo
    var imagenDe: (Int) -> CGImage? = { _ in nil }
    var alElegir: (Int) -> Void = { _ in }
    /// La página que se lee (0: ninguna)
    var actual = 0

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    /// El primer clic, aunque la ventana no esté delante, ya lleva a la página
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ zona: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let borde = NSColor(calibratedWhite: 0, alpha: 0.14)
        let estilo = NSMutableParagraphStyle()
        estilo.alignment = .center
        let letra = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        let letraActual = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold)
        for p in disposicion.paginas(en: zona) {
            let m = disposicion.marco(p)
            if p == actual {
                let marca = NSBezierPath(roundedRect: m.insetBy(dx: -4, dy: -4), xRadius: 4, yRadius: 4)
                marca.lineWidth = 3
                NSColor.controlAccentColor.setStroke()
                marca.stroke()
            }
            borde.setFill()
            NSBezierPath(rect: m.insetBy(dx: -0.75, dy: -0.75)).fill()
            NSColor.white.setFill()
            NSBezierPath(rect: m).fill()
            if let imagen = imagenDe(p) {
                // el lienzo está volteado: la imagen se endereza alrededor de su sitio
                ctx.saveGState()
                ctx.interpolationQuality = CGInterpolationQuality.high
                ctx.translateBy(x: m.minX, y: m.maxY)
                ctx.scaleBy(x: 1, y: -1)
                ctx.draw(imagen, in: CGRect(x: 0, y: 0, width: m.width, height: m.height))
                ctx.restoreGState()
            }
            let atributos: [NSAttributedString.Key: Any] = [
                .font: p == actual ? letraActual : letra,
                .foregroundColor: p == actual ? NSColor.labelColor : NSColor.secondaryLabelColor,
                .paragraphStyle: estilo,
            ]
            let sitio = NSRect(x: 0, y: m.maxY + DisposicionMiniaturas.alNumero, width: bounds.width,
                               height: DisposicionMiniaturas.altoNumero)
            (String(p) as NSString).draw(in: sitio, withAttributes: atributos)
        }
    }

    override func mouseDown(with evento: NSEvent) {
        let p = disposicion.pagina(en: convert(evento.locationInWindow, from: nil))
        if p > 0 { alElegir(p) }
    }
}

/// La vista de las miniaturas: una vista de desplazamiento vertical con el lienzo dentro. Avisa a MesaLectura cuando se mueve
/// (para pedir las imágenes que faltan) y, como la de lectura, recibe los PDF que se sueltan encima.
final class VistaMiniaturas: NSView {
    let desplazamiento = NSScrollView()
    private(set) var lienzo = LienzoMiniaturas(frame: .zero)
    var alMoverse: () -> Void = {}
    var alSoltar: ([URL]) -> Void = { _ in }
    private var tamanos: [CGSize] = []

    override init(frame: NSRect) {
        super.init(frame: frame)
        desplazamiento.documentView = lienzo
        desplazamiento.hasVerticalScroller = true
        desplazamiento.hasHorizontalScroller = false
        desplazamiento.autohidesScrollers = true
        desplazamiento.drawsBackground = true
        desplazamiento.frame = bounds
        desplazamiento.autoresizingMask = [.width, .height]
        desplazamiento.contentView.postsBoundsChangedNotifications = true
        addSubview(desplazamiento)
        registerForDraggedTypes([.fileURL])
        NotificationCenter.default.addObserver(self, selector: #selector(movido(_:)), name: NSView.boundsDidChangeNotification,
                                               object: desplazamiento.contentView)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    /// El color de fondo del panel (lo pone la envoltura: el papel de la Mesa, como las otras vistas del panel)
    var fondo: NSColor {
        get { desplazamiento.backgroundColor }
        set { desplazamiento.backgroundColor = newValue }
    }

    /// Pone las páginas de otro documento (sus tamaños, en puntos; ninguna: vacía) y vuelve arriba
    func poner(_ tamanos: [CGSize]) {
        self.tamanos = tamanos
        lienzo.actual = 0
        recolocar()
        let clip = desplazamiento.contentView
        clip.scroll(to: .zero)
        desplazamiento.reflectScrolledClipView(clip)
        lienzo.needsDisplay = true
    }

    /// Tras cambiar el tamaño de la vista (lo llama MesaLectura al colocarla): si cambió el ancho, las miniaturas se
    /// vuelven a disponer y la que se lee vuelve al medio
    func ajustarAncho() {
        let ancho = desplazamiento.contentSize.width
        guard ancho > 0, abs(ancho - lienzo.disposicion.tamano.width) > 0.5 else { return }
        recolocar()
        if lienzo.actual > 0 { centrar(lienzo.actual) }
        lienzo.needsDisplay = true
    }

    private func recolocar() {
        let d = DisposicionMiniaturas(tamanos: tamanos, ancho: desplazamiento.contentSize.width)
        lienzo.disposicion = d
        lienzo.frame = NSRect(origin: .zero, size: d.tamano)
    }

    /// Marca la página que se lee y, si `seguir`, la lleva al medio del panel (0.28.1; en la 0.28, lo justo para verla)
    func marcar(_ pagina: Int, seguir: Bool) {
        let antes = lienzo.actual
        if pagina != antes {
            lienzo.actual = pagina
            if antes > 0 { repintar(antes) }
            if pagina > 0 { repintar(pagina) }
        }
        if seguir && pagina > 0 { centrar(pagina) }
    }

    /// 0.28.1: desplaza el panel para que la celda de la página quede en medio de lo que se ve; al principio y al final del
    /// documento, lo más cerca que se pueda. Pedido por el usuario (10/12/2026): en la 0.28 se quedaba pegada al borde.
    private func centrar(_ pagina: Int) {
        let c = lienzo.disposicion.celda(pagina)
        guard c.height > 0 else { return }
        let clip = desplazamiento.contentView
        let zona = clip.bounds
        guard zona.height > 0 else { return }
        let y = VistaMiniaturas.origenCentrado(celda: c, alto: zona.height, altoLienzo: lienzo.frame.height)
        guard abs(y - zona.minY) > 0.5 else { return }
        clip.scroll(to: NSPoint(x: zona.minX, y: y))
        desplazamiento.reflectScrolledClipView(clip)
    }

    /// 0.28.1: dónde empieza lo que se ve (en puntos del lienzo) para que `celda` quede en medio de una vista de `alto`, sin
    /// salirse de un lienzo de `altoLienzo`. Sin estado, para probarlo.
    static func origenCentrado(celda: CGRect, alto: CGFloat, altoLienzo: CGFloat) -> CGFloat {
        let tope = max(0, altoLienzo - alto)
        return min(tope, max(0, (celda.midY - alto / 2).rounded()))
    }

    /// 0.28.2: lo que sobra alrededor de la celda al enseñarla entera (para que se vea también la marca, que sobresale)
    static let margenEntera: CGFloat = 4

    /// 0.28.2: al pulsar una miniatura que se ve a medias, el panel se mueve lo justo para enseñarla entera; si ya se ve
    /// entera, no se mueve (0.28.1: al pulsar, el panel no se mueve bajo el ratón)
    func mostrarEntera(_ pagina: Int) {
        let c = lienzo.disposicion.celda(pagina)
        guard c.height > 0 else { return }
        let clip = desplazamiento.contentView
        let zona = clip.bounds
        guard zona.height > 0 else { return }
        let y = VistaMiniaturas.origenParaVerEntera(celda: c, arriba: zona.minY, alto: zona.height,
                                                    altoLienzo: lienzo.frame.height)
        guard abs(y - zona.minY) > 0.5 else { return }
        clip.scroll(to: NSPoint(x: zona.minX, y: y))
        desplazamiento.reflectScrolledClipView(clip)
    }

    /// 0.28.2: dónde empieza lo que se ve para que `celda` (con `margenEntera` alrededor) se vea entera moviendo lo menos
    /// posible desde `arriba`, en una vista de `alto` y sin salirse de un lienzo de `altoLienzo`; si ya se ve entera, `arriba`.
    /// Si no cabe, su parte de arriba. Sin estado, para probarlo.
    static func origenParaVerEntera(celda: CGRect, arriba: CGFloat, alto: CGFloat, altoLienzo: CGFloat) -> CGFloat {
        let m = margenEntera
        let desde = celda.minY - m
        let hasta = celda.maxY + m
        var y = arriba
        if hasta - desde >= alto || desde < arriba {
            y = desde
        } else if hasta > arriba + alto {
            y = hasta - alto
        }
        let tope = max(0, altoLienzo - alto)
        return min(tope, max(0, y.rounded()))
    }

    /// Repinta la celda de una página (al llegar su imagen o al cambiar la marca), con lo que la marca sobresale
    func repintar(_ pagina: Int) {
        let c = lienzo.disposicion.celda(pagina)
        guard c.height > 0 else { return }
        lienzo.setNeedsDisplay(c.insetBy(dx: 0, dy: -4))
    }

    /// Lo que se ve del lienzo, en sus puntos; nil si la vista no se ve o no tiene tamaño
    var zonaVisible: CGRect? {
        guard !isHidden, bounds.width > 1, bounds.height > 1 else { return nil }
        return desplazamiento.contentView.bounds
    }

    /// Como VistaLectura.renovarLienzo (0.22.2): cambia el lienzo por uno nuevo, con las mismas páginas, la misma marca y en
    /// el mismo sitio, para que AppKit suelte las imágenes que pintó el viejo (oculta, la vista no se redibuja)
    func renovarLienzo() {
        let origen = desplazamiento.contentView.bounds.origin
        let nuevo = LienzoMiniaturas(frame: .zero)
        nuevo.imagenDe = lienzo.imagenDe
        nuevo.alElegir = lienzo.alElegir
        nuevo.actual = lienzo.actual
        lienzo = nuevo
        desplazamiento.documentView = nuevo
        recolocar()
        let clip = desplazamiento.contentView
        clip.scroll(to: origen)
        desplazamiento.reflectScrolledClipView(clip)
    }

    @objc private func movido(_ aviso: Notification) { alMoverse() }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        return VistaLectura.ficheros(sender).isEmpty ? [] : .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let u = VistaLectura.ficheros(sender)
        guard !u.isEmpty else { return false }
        alSoltar(u)
        return true
    }
}
