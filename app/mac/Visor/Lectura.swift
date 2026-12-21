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

import AppKit

/// La vista de desplazamiento centra el lienzo cuando es más estrecho (o más bajo) que ella, como Vista Previa, y deja lo que
/// se ve empezando en un píxel entero de la pantalla (0.19.1)
final class ClipCentrado: NSClipView {
    /// Lo más que se apartaba de un píxel entero lo desplazado antes de encajarlo, para la línea «nitidez» (la lee y la pone
    /// a 0 MesaLectura; de prueba, se quita en F5)
    var desvioAntes: CGFloat = 0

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
            desvioAntes = max(desvioAntes, Encaje.desvio(r.origin.x * escala), Encaje.desvio(r.origin.y * escala))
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

/// Cómo cayó en los píxeles una página pintada con su imagen (0.19.1), para la línea «nitidez» del registro. De prueba: se
/// quita en F5 con las demás líneas de medida.
struct MedidaNitidez {
    /// Píxeles por punto de la pantalla (1 sin Retina, 2 con Retina)
    var pantalla: CGFloat
    /// Píxeles por punto del lienzo al pintar, según el contexto (toda su transformación, base incluida; 0.19.2)
    var escala: CGFloat
    /// La parte que enseña `ctm`, sin la base (la que se usó, por error, en la 0.19.1)
    var escalaCTM: CGFloat
    /// La escala de las imágenes: el zoom por la de la pantalla
    var esperada: CGFloat
    /// La imagen se pintó píxel a píxel, sin suavizar
    var exacta: Bool
    /// Lo que la esquina de la página se apartaría de un píxel entero sin encajarla, y lo que se aparta encajada (0: justa)
    var desvioAntes: CGFloat
    var desvioPagina: CGFloat
    /// Lo mismo, del lienzo en la ventana (con lo desplazado)
    var desvioLienzo: CGFloat
    /// 0.33: la imagen pintada, en píxeles (para las vueltas largas: VigiaVueltas.anotarPagina)
    var ancho = 0
    var alto = 0
    /// 0.34: se encogió con el suavizado bajo (LienzoLectura.suavizado)
    var encogida = false
    /// 0.35: los píxeles de la imagen que se usaron de verdad (lo recortado; la imagen entera si no se recortó; 0 si no se
    /// dibujó por no caer en lo que se pintaba)
    var usados = 0
}

/// 0.40: lo que cuenta el lienzo del ratón (el botón izquierdo)
enum GestoRaton {
    case pulsar
    case arrastrar
    case soltar
}

/// El lienzo: todas las páginas, una debajo de otra (DisposicionPaginas). De cada página que toca lo que hay que pintar,
/// el papel y la mejor imagen que haya (la de la escala buena, píxel a píxel; mientras llega, otra estirada); sin ninguna, la
/// página en blanco.
class LienzoLectura: NSView {
    var disposicion = DisposicionPaginas(tamanos: [])
    /// La imagen que pintar en una página (desde 1); la da MesaLectura, que la busca en el cupo
    var imagenDe: (Int) -> CGImage? = { _ in nil }
    /// Cada página pintada con imagen, para la línea «nitidez» (0.19.1; de prueba)
    var alMedir: (MedidaNitidez) -> Void = { _ in }
    /// Lo que tardó cada pintado, en ms, para la línea «medida desplazar» (0.25; de prueba, en F5 fuera)
    var alPintar: (Double) -> Void = { _ in }
    /// Cada página pintada sin imagen, en blanco, para la misma línea (0.26; de prueba, en F5 fuera)
    var alPintarEnBlanco: () -> Void = { }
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

    /// 0.48: el color de acento del Mac, para el contorno de la marca elegida en este lienzo
    static func colorContorno() -> CGColor {
        return NSColor.controlAccentColor.usingColorSpace(.sRGB)?.cgColor ?? CGColor(srgbRed: 0, green: 0.48, blue: 1, alpha: 1)
    }

    /// 0.40: lo seleccionado cambió en esas páginas: se repintan (el lienzo por capas, en cambio, pone al día sus vistas)
    func seleccionCambiada(_ paginas: Set<Int>) {
        for p in paginas { setNeedsDisplay(disposicion.marco(p).insetBy(dx: -3, dy: -3)) }
    }

    /// 0.40: el color de lo seleccionado en este lienzo, que multiplica: el de selección del Mac, opaco
    static func colorSeleccion() -> CGColor {
        return NSColor.selectedTextBackgroundColor.usingColorSpace(.sRGB)?.cgColor
            ?? CGColor(srgbRed: 0.7, green: 0.84, blue: 1, alpha: 1)
    }

    /// 0.34: el suavizado con el que se pinta la imagen de una página. Ninguno si cae píxel a píxel (I12). Si hay que
    /// encogerla (tiene más píxeles que su sitio: solo durante un zoom y hasta que llega la exacta), el bajo, que cuesta lo
    /// que su sitio y no lo que la imagen: con el alto, cada repintado al alejar con pellizco tardaba hasta 0,33 s en el
    /// hilo principal (VISOR.md §9, «Resultado de la 0.33»). Si hay que agrandarla, el alto, como siempre. `sitio`, en
    /// píxeles del contexto. Sin estado, para probarlo.
    static func suavizado(exacta: Bool, imagen: CGSize, sitio: CGSize) -> CGInterpolationQuality {
        if exacta { return CGInterpolationQuality.none }
        let ancho = abs(sitio.width)
        let alto = abs(sitio.height)
        if imagen.width > ancho * 1.01 || imagen.height > alto * 1.01 { return .low }
        return .high
    }

    /// 0.35: el trozo de la imagen de una página que cae en lo que se pinta (`pintado`, en puntos del lienzo), con `margen`
    /// píxeles más por cada lado para el suavizado, y dónde va en el lienzo; nil si conviene dibujar la imagen entera (lo que
    /// se pinta abarca casi toda la página, o no toca la página). `sitio`: donde va la página entera; `imagen`: su tamaño en
    /// píxeles. La fila 0 de la imagen es la de arriba del sitio (el lienzo está volteado), como en `CGImage.cropping`. El
    /// trozo se pinta con la misma escala que la imagen entera: se ven los mismos píxeles. Sin estado, para probarlo.
    static func recorte(sitio: CGRect, pintado: CGRect, imagen: CGSize, margen: CGFloat = 4) -> (fuente: CGRect, destino: CGRect)? {
        guard sitio.width > 0, sitio.height > 0, imagen.width > 0, imagen.height > 0 else { return nil }
        let v = sitio.intersection(pintado)
        guard !v.isNull, v.width > 0, v.height > 0 else { return nil }
        if v.width * v.height >= 0.9 * sitio.width * sitio.height { return nil }
        let sx = imagen.width / sitio.width
        let sy = imagen.height / sitio.height
        let x0 = max(0, ((v.minX - sitio.minX) * sx).rounded(.down) - margen)
        let x1 = min(imagen.width, ((v.maxX - sitio.minX) * sx).rounded(.up) + margen)
        let y0 = max(0, ((v.minY - sitio.minY) * sy).rounded(.down) - margen)
        let y1 = min(imagen.height, ((v.maxY - sitio.minY) * sy).rounded(.up) + margen)
        guard x1 > x0, y1 > y0 else { return nil }
        let fuente = CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
        let destino = CGRect(x: sitio.minX + x0 / sx, y: sitio.minY + y0 / sy, width: (x1 - x0) / sx, height: (y1 - y0) / sy)
        return (fuente, destino)
    }

    override func draw(_ zona: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let inicio = Medidas.ahora()
        defer { alPintar(Medidas.ahora() - inicio) }
        let borde = NSColor(calibratedWhite: 0, alpha: 0.14)
        // Píxeles por punto del lienzo al pintar, con la transformación entera del contexto (0.19.2). AppKit guarda el zoom y
        // los píxeles de la pantalla en la base del contexto, que `ctm` no enseña: en la 0.19.1, con `ctm`, salía 1 y ninguna
        // página se pintaba píxel a píxel (VISOR.md §11).
        let d = ctx.userSpaceToDeviceSpaceTransform
        let escala = (d.a * d.a + d.b * d.b).squareRoot()
        let t = ctx.ctm
        let escalaCTM = (t.a * t.a + t.b * t.b).squareRoot()
        let pantalla = window?.backingScaleFactor ?? 0
        let esperada = (enclosingScrollView?.magnification ?? 1) * pantalla
        let enVentana = convert(NSPoint.zero, to: nil)
        let desvioLienzo = max(Encaje.desvio(enVentana.x * pantalla), Encaje.desvio(enVentana.y * pantalla))
        // 0.35: lo que se pinta de verdad en esta llamada (AppKit pinta el lienzo por partes): la zona dentro del recorte
        let clip = ctx.boundingBoxOfClipPath
        let enClip = zona.intersection(clip)
        let pintado = (enClip.isNull || enClip.isEmpty) ? zona : enClip
        // un poco más que la zona: el sitio encajado de una página puede pasar de su marco hasta un píxel
        for p in disposicion.paginas(en: zona.insetBy(dx: -2, dy: -2)) {
            let m = disposicion.marco(p)
            let img = imagenDe(p)
            let tam = img.map { CGSize(width: $0.width, height: $0.height) }
            // el encaje, en los píxeles del propio contexto (escala 1), y de vuelta a puntos del lienzo
            let enPixeles = ctx.convertToDeviceSpace(m)
            let (sitioPx, exacta) = Encaje.sitio(enPixeles, escala: 1, imagen: tam)
            let sitio = ctx.convertToUserSpace(sitioPx)
            borde.setFill()
            NSBezierPath(rect: sitio.insetBy(dx: -0.75, dy: -0.75)).fill()
            NSColor.white.setFill()
            NSBezierPath(rect: sitio).fill()
            let trozos = trozosDe(p)
            if let imagen = img {
                // el lienzo está volteado: la imagen se endereza alrededor de su sitio
                ctx.saveGState()
                let suavizado = LienzoLectura.suavizado(exacta: exacta,
                                                        imagen: CGSize(width: imagen.width, height: imagen.height),
                                                        sitio: sitioPx.size)
                ctx.interpolationQuality = suavizado
                var usados = imagen.width * imagen.height
                if exacta {
                    // píxel a píxel (I12): entera, como siempre (no cuesta)
                    ctx.translateBy(x: sitio.minX, y: sitio.maxY)
                    ctx.scaleBy(x: 1, y: -1)
                    ctx.draw(imagen, in: CGRect(x: 0, y: 0, width: sitio.width, height: sitio.height))
                } else if !sitio.intersects(pintado) {
                    usados = 0      // 0.35: no cae en lo que se pinta: nada que dibujar
                } else if let r = LienzoLectura.recorte(sitio: sitio, pintado: pintado,
                                                        imagen: CGSize(width: imagen.width, height: imagen.height)),
                          let trozo = imagen.cropping(to: r.fuente) {
                    // 0.35: solo el trozo que cae en lo que se pinta, a la misma escala
                    ctx.translateBy(x: r.destino.minX, y: r.destino.maxY)
                    ctx.scaleBy(x: 1, y: -1)
                    ctx.draw(trozo, in: CGRect(x: 0, y: 0, width: r.destino.width, height: r.destino.height))
                    usados = trozo.width * trozo.height
                } else {
                    ctx.translateBy(x: sitio.minX, y: sitio.maxY)
                    ctx.scaleBy(x: 1, y: -1)
                    ctx.draw(imagen, in: CGRect(x: 0, y: 0, width: sitio.width, height: sitio.height))
                }
                ctx.restoreGState()
                let despues = ctx.convertToDeviceSpace(sitio)
                alMedir(MedidaNitidez(pantalla: pantalla, escala: escala, escalaCTM: escalaCTM, esperada: esperada,
                                      exacta: exacta,
                                      desvioAntes: max(Encaje.desvio(enPixeles.minX), Encaje.desvio(enPixeles.minY)),
                                      desvioPagina: max(Encaje.desvio(despues.minX), Encaje.desvio(despues.minY)),
                                      desvioLienzo: desvioLienzo, ancho: imagen.width, alto: imagen.height,
                                      encogida: suavizado == .low, usados: usados))
            } else if trozos == nil {
                alPintarEnBlanco()
            }
            // 0.27: los trozos, encima, en el sitio encajado de la página entera a la escala de la pantalla: cada uno cae en
            // píxeles enteros y junto al de al lado, sin costura. Si la escala ya no es la de la pantalla (un pellizco), no se
            // pintan: se ve la página entera estirada
            if let tz = trozos {
                let (sitioTrozos, exactos) = Encaje.sitio(enPixeles, escala: 1,
                                                          imagen: CGSize(width: tz.ancho, height: tz.alto))
                if exactos {
                    let entera = ctx.convertToUserSpace(sitioTrozos)
                    let porPixel = entera.width / CGFloat(tz.ancho)
                    for (imagenTrozo, r) in tz.trozos {
                        let u = CGRect(x: entera.minX + r.minX * porPixel, y: entera.minY + r.minY * porPixel,
                                       width: r.width * porPixel, height: r.height * porPixel)
                        ctx.saveGState()
                        ctx.interpolationQuality = CGInterpolationQuality.none
                        ctx.translateBy(x: u.minX, y: u.maxY)
                        ctx.scaleBy(x: 1, y: -1)
                        ctx.draw(imagenTrozo, in: CGRect(x: 0, y: 0, width: u.width, height: u.height))
                        ctx.restoreGState()
                    }
                }
            }
            // 0.29: lo hallado, encima de la página
            let hallados = hallazgosDe(p)
            if !hallados.isEmpty {
                ctx.saveGState()
                ctx.setBlendMode(.multiply)
                for (r, esActual) in hallados {
                    ctx.setFillColor(esActual ? LienzoLectura.colorHallazgoActual : LienzoLectura.colorHallazgo)
                    ctx.fill(CGRect(x: m.minX + r.minX, y: m.minY + r.minY, width: r.width, height: r.height))
                }
                ctx.restoreGState()
            }
            // 0.40: lo seleccionado, encima, también multiplicando (la letra sigue negra)
            let seleccionados = seleccionDe(p)
            if !seleccionados.isEmpty {
                ctx.saveGState()
                ctx.setBlendMode(.multiply)
                ctx.setFillColor(LienzoLectura.colorSeleccion())
                for r in seleccionados {
                    ctx.fill(CGRect(x: m.minX + r.minX, y: m.minY + r.minY, width: r.width, height: r.height))
                }
                ctx.restoreGState()
            }
            // 0.48: los adornos de las marcas, encima de todo
            let adornos = adornosDe(p)
            if !adornos.isEmpty {
                ctx.saveGState()
                for a in adornos {
                    let r = CGRect(x: m.minX + a.caja.minX, y: m.minY + a.caja.minY, width: a.caja.width, height: a.caja.height)
                    switch a.clase {
                    case .contorno:
                        ctx.setStrokeColor(LienzoLectura.colorContorno())
                        ctx.setLineWidth(1.5)
                        ctx.stroke(r)
                    case .sobre:            // 0.51
                        ctx.setStrokeColor(LienzoLectura.colorContorno().copy(alpha: 0.55) ?? LienzoLectura.colorContorno())
                        ctx.setLineWidth(1)
                        ctx.stroke(r)
                    case .asa:              // 0.51
                        guard r.width > 0, r.height > 0 else { continue }
                        let radio = min(r.width, r.height) / 2
                        let pastilla = CGPath(roundedRect: r, cornerWidth: radio, cornerHeight: radio, transform: nil)
                        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
                        ctx.addPath(pastilla)
                        ctx.fillPath()
                        ctx.setStrokeColor(LienzoLectura.colorContorno())
                        ctx.setLineWidth(1.5)
                        ctx.addPath(pastilla)
                        ctx.strokePath()
                    case .senal(let hex):
                        ctx.setFillColor(VistaSenal.color(hex))
                        ctx.fillEllipse(in: r.insetBy(dx: 1, dy: 1))
                        ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.95))
                        ctx.setLineWidth(1)
                        ctx.strokeEllipse(in: r.insetBy(dx: 1, dy: 1))
                    }
                }
                ctx.restoreGState()
            }
        }
    }
}

/// La vista entera: una vista de desplazamiento con zoom, con el lienzo dentro. Cuenta a MesaLectura cuándo se mueve y cuándo
/// empieza y acaba un pellizco (mientras dura, no se piden imágenes nuevas: se estiran las que hay). Como VistaMesa, se ve
/// mientras la Mesa está a la vista aunque no haya documento (entonces, transparente), para recibir los PDF que se sueltan.
final class VistaLectura: NSView {
    let desplazamiento = NSScrollView()
    private(set) var lienzo = LienzoLectura(frame: .zero)  // 0.22.2: se cambia por uno nuevo con renovarLienzo
    /// 0.37: el lienzo por capas (LienzoCapas) en vez del de ahora, desde el próximo renovarLienzo
    var porCapas = false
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

    @objc private func movido(_ aviso: Notification) {
        (lienzo as? LienzoCapas)?.actualizar()      // 0.37: las vistas de página, al día con lo que se ve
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
    /// imágenes vivas»): con el lienzo viejo se van. El nuevo saca las imágenes del mismo sitio y avisa al mismo al medir; se
    /// queda sin disposición: después hay que ponérsela (poner) y colocar el zoom y la posición.
    func renovarLienzo() {
        let nuevo: LienzoLectura = porCapas ? LienzoCapas(frame: .zero) : LienzoLectura(frame: .zero)     // 0.37
        nuevo.imagenDe = lienzo.imagenDe
        nuevo.alMedir = lienzo.alMedir
        nuevo.alPintar = lienzo.alPintar
        nuevo.alPintarEnBlanco = lienzo.alPintarEnBlanco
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
