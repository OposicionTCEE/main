// La app del iPad (0.58, F6; main/VISOR.md §13) · La vista de lectura: el documento en una columna que se desplaza, con zoom.
//
// Como VistaLectura y el lienzo por capas del Mac (Lectura.swift y LienzoCapas.swift), pero con UIKit: una UIScrollView con
// zoom (el pellizco, el doble toque y, en el simulador, el ratón y el trackpad hacen de dedos) y, dentro, el lienzo, que mide
// el documento a zoom 1 (DisposicionPaginas, del núcleo) y que la vista de desplazamiento escala. Cada página que se ve, y
// media pantalla más arriba y abajo, es una PaginaTactil con la imagen de la página como contenido de su capa: el zoom lo
// hace la tarjeta gráfica y, cuando la página sale, su vista se vacía. Encima de su página, los trozos del zoom alto.
//
// Nitidez (I12): con la vista quieta, lo desplazado cae en píxeles enteros (`encajar`), el lienzo, centrado, también
// (DesplazamientoTactil, como el ejemplo PhotoScroller de Apple) y cada página empieza en un píxel entero y mide lo que su
// imagen (Encaje.sitio, del núcleo, con la escala de la pantalla por el zoom): la imagen buena cae píxel a píxel. Mientras se
// pellizca, las imágenes se estiran hasta que llegan las del zoom nuevo. Sin PDFium: las imágenes las da MesaTactil.
//
// Desde la 0.59, lo de seleccionar, buscar y los enlaces (VISOR.md §13): en el lienzo, encima de las páginas, los recuadros
// de lo hallado y, encima, los de lo seleccionado (RecuadroTactil, en dos capas propias para que nunca los tape una página);
// encima de la vista de desplazamiento, las asas de lo seleccionado, el botón «Volver a la página N» y la vista previa de un
// enlace (SeleccionTactil.swift); y el menú de edición del sistema (UIEditMenuInteraction) con «Copiar». Los gestos, en la
// vista de desplazamiento: un toque (un enlace, quitar lo seleccionado), el doble toque (la palabra o, fuera del texto, el
// zoom de la 0.58), el triple (el párrafo) y mantener pulsado (la palabra y, arrastrando, por palabras; en un enlace interno,
// su vista previa). Qué hace cada uno lo decide MesaTactil, con las reglas del núcleo; aquí solo se dice dónde, en puntos
// del lienzo (y de la vista, para desplazar al llegar al borde).

import UIKit

/// Una página (o un trozo del zoom alto) del lienzo: su capa enseña la imagen, estirada o encogida al tamaño de la vista,
/// sobre papel blanco con un borde gris fino. Como VistaPagina en el Mac, pero con la imagen y no con su IOSurface
/// (VISOR.md §13, «Decisiones»)
final class PaginaTactil: UIView {
    /// La imagen que enseña; nil: la página en blanco
    var imagen: CGImage? {
        didSet { if imagen !== oldValue { layer.contents = imagen } }
    }
    /// Un trozo, no una página: sin papel ni borde, encima de su página
    var esTrozo = false {
        didSet { if esTrozo != oldValue { ponerAspecto() } }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        layer.contentsGravity = .resize
        layer.minificationFilter = .linear
        layer.magnificationFilter = .linear
        ponerAspecto()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    private func ponerAspecto() {
        backgroundColor = esTrozo ? nil : UIColor.white
        layer.borderColor = UIColor(white: 0, alpha: 0.14).cgColor
        layer.borderWidth = esTrozo ? 0 : 0.5
    }

    /// Fuera del lienzo: sin imagen, también en la capa (que la suelte ya)
    func vaciar() {
        imagen = nil
        layer.contents = nil
    }
}

/// Qué trozo de qué página enseña una vista de trozo (a la escala de la página en píxeles: `ancho`), como ClaveVistaTrozo
struct ClaveTrozoTactil: Hashable {
    let pagina: Int
    let ancho: Int
    let x: Int
    let y: Int
}

/// El lienzo: todas las páginas, una debajo de otra, a zoom 1 (la vista de desplazamiento lo escala). Solo tiene vistas para
/// las páginas de la zona; las demás no gastan nada.
final class LienzoTactil: UIView {
    /// Otro documento (o ninguno): fuera las vistas de antes
    var disposicion = DisposicionPaginas(tamanos: []) {
        didSet { quitarTodas() }
    }
    /// La imagen que pintar en una página (desde 1); la da MesaTactil, que la busca en el cupo
    var imagenDe: (Int) -> CGImage? = { _ in nil }
    /// Los trozos de una página a la escala de la pantalla (la página entera a esa escala, en píxeles, y cada trozo con su
    /// sitio en ella), que se ponen encima de la página entera
    var trozosDe: (Int) -> (ancho: Int, alto: Int, trozos: [(CGImage, CGRect)])? = { _ in nil }
    /// 0.59: lo seleccionado de una página (sus recuadros en la página vista, en puntos desde su esquina de arriba a la
    /// izquierda) y lo hallado al buscar (cada recuadro y si es del hallazgo actual); los da MesaTactil
    var seleccionDe: (Int) -> [CGRect] = { _ in [] }
    var hallazgosDe: (Int) -> [(CGRect, Bool)] = { _ in [] }

    private var vistas: [Int: PaginaTactil] = [:]
    private var vistasTrozos: [ClaveTrozoTactil: PaginaTactil] = [:]
    private var reserva: [PaginaTactil] = []
    /// Cuántas vistas vacías se guardan para volver a usarlas
    static let reservaMaxima = 24
    /// 0.59: las capas de los recuadros, siempre encima de las páginas (lo hallado debajo de lo seleccionado), con sus vistas
    /// y las vacías para volver a usarlas (una página entera seleccionada son unos 50 renglones, como en el Mac)
    private let capaHallazgos = UIView()
    private let capaSeleccion = UIView()
    private var recuadrosHallazgo: [ClaveRecuadroTactil: RecuadroTactil] = [:]
    private var recuadrosSeleccion: [ClaveRecuadroTactil: RecuadroTactil] = [:]
    private var reservaRecuadros: [RecuadroTactil] = []
    static let reservaRecuadrosMaxima = 160
    /// 0.59: lo que se veía la última vez (para poner al día solo los recuadros)
    private var ultimaVisible = CGRect.zero
    /// 0.59: los colores, los del Mac: el de las selecciones, transparente (VistaSeleccion: 0,3), y el del rotulador y el
    /// naranja del hallazgo actual (VistaHallazgo, LienzoLectura.colorHallazgo y colorHallazgoActual: 0,4)
    static let colorSeleccion = UIColor.systemBlue.withAlphaComponent(0.3)
    static let colorHallazgo = UIColor(red: 1, green: 0.87, blue: 0.3, alpha: 0.4)
    static let colorHallazgoActual = UIColor(red: 1, green: 0.62, blue: 0.2, alpha: 0.4)

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = nil
        // sin tamaño y sin recortar: sus recuadros se ven igual, en los puntos del lienzo
        for c in [capaHallazgos, capaSeleccion] {
            c.frame = .zero
            c.clipsToBounds = false
            c.isUserInteractionEnabled = false
            addSubview(c)
        }
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// Las páginas con vista: las que tocan lo que se ve y media pantalla más arriba y abajo (como LienzoCapas.zona)
    static func zona(visible: CGRect) -> CGRect {
        return visible.insetBy(dx: 0, dy: -visible.height / 2)
    }

    /// Dónde va un trozo en el lienzo (como LienzoCapas.sitioTrozo): `sitioPagina`, el sitio de la página entera a la escala
    /// de los trozos (`ancho` píxeles de ancho); `r`, el trozo en píxeles de esa página, desde su esquina de arriba
    static func sitioTrozo(_ sitioPagina: CGRect, ancho: Int, _ r: CGRect) -> CGRect {
        let porPixel = sitioPagina.width / CGFloat(max(1, ancho))
        return CGRect(x: sitioPagina.minX + r.minX * porPixel, y: sitioPagina.minY + r.minY * porPixel,
                      width: r.width * porPixel, height: r.height * porPixel)
    }

    /// Cuántas vistas tiene ahora (páginas y trozos)
    var cuentaVistas: Int { vistas.count + vistasTrozos.count }

    /// Pone al día las vistas: quita las que ya no tocan la zona, añade las que faltan, coloca cada una en su sitio con la
    /// escala de ahora (`escala`: píxeles de la pantalla por punto del lienzo) y le da la mejor imagen que haya. Barato: solo
    /// cambia lo que cambió.
    func actualizar(visible: CGRect, escala: CGFloat) {
        guard visible.width > 0, visible.height > 0, !disposicion.marcos.isEmpty else {
            quitarTodas()
            return
        }
        ultimaVisible = visible
        let paginas = disposicion.paginas(en: LienzoTactil.zona(visible: visible))
        defer { ponerRecuadros(en: paginas) }      // 0.59: lo hallado y lo seleccionado, encima
        let quedan = Set(paginas)
        for (p, v) in vistas where !quedan.contains(p) { soltar(p, v) }
        var trozosQueridos = Set<ClaveTrozoTactil>()
        for p in paginas {
            let v: PaginaTactil
            if let ya = vistas[p] {
                v = ya
            } else {
                v = tomar()
                vistas[p] = v
            }
            let img = imagenDe(p)
            let tam = img.map { CGSize(width: $0.width, height: $0.height) }
            let marco = disposicion.marco(p)
            let (sitio, _) = Encaje.sitio(marco, escala: escala, imagen: tam)
            if v.frame != sitio { v.frame = sitio }
            v.imagen = img
            // los trozos, encima de su página, solo si caen píxel a píxel con la escala de ahora (durante un pellizco, no: se
            // ve la página entera estirada)
            guard let tz = trozosDe(p) else { continue }
            let (sitioTrozos, exactos) = Encaje.sitio(marco, escala: escala, imagen: CGSize(width: tz.ancho, height: tz.alto))
            guard exactos else { continue }
            for (imagenTrozo, r) in tz.trozos {
                let k = ClaveTrozoTactil(pagina: p, ancho: tz.ancho, x: Int(r.minX), y: Int(r.minY))
                trozosQueridos.insert(k)
                let t: PaginaTactil
                if let ya = vistasTrozos[k] {
                    t = ya
                } else {
                    t = tomarTrozo(encimaDe: v)
                    vistasTrozos[k] = t
                }
                let u = LienzoTactil.sitioTrozo(sitioTrozos, ancho: tz.ancho, r)
                if t.frame != u { t.frame = u }
                t.imagen = imagenTrozo
            }
        }
        for (k, t) in vistasTrozos where !trozosQueridos.contains(k) { soltarTrozo(k, t) }
    }

    /// Todas fuera (otro documento, o la pestaña vaciada con la lectura oculta): las imágenes se sueltan en el acto. Desde la
    /// 0.59, también los recuadros
    func quitarTodas() {
        for (p, v) in vistas { soltar(p, v) }
        for (k, t) in vistasTrozos { soltarTrozo(k, t) }
        for (k, r) in recuadrosHallazgo { soltarRecuadro(k, r, seleccion: false) }
        for (k, r) in recuadrosSeleccion { soltarRecuadro(k, r, seleccion: true) }
        ultimaVisible = .zero
    }

    /// 0.59: lo seleccionado o lo hallado cambió: solo sus recuadros, en las páginas de la zona de la última vez, sin tocar las
    /// vistas de página (al arrastrar el dedo, cada poco)
    func recuadrosCambiados() {
        guard ultimaVisible.width > 0, ultimaVisible.height > 0, !disposicion.marcos.isEmpty else { return }
        ponerRecuadros(en: disposicion.paginas(en: LienzoTactil.zona(visible: ultimaVisible)))
    }

    /// 0.59: un recuadro de color por cada uno de lo hallado (`hallazgosDe`) y de lo seleccionado (`seleccionDe`) de esas
    /// páginas, en su capa; fuera los demás. En el lienzo, como en el Mac (LienzoCapas.sitioHallazgo): la esquina de su
    /// página más el recuadro, sin encajar
    private func ponerRecuadros(en paginas: [Int]) {
        var hallados = Set<ClaveRecuadroTactil>()
        var seleccionados = Set<ClaveRecuadroTactil>()
        for p in paginas {
            let m = disposicion.marco(p)
            for (i, h) in hallazgosDe(p).enumerated() {
                let k = ClaveRecuadroTactil(pagina: p, indice: i)
                hallados.insert(k)
                let r: RecuadroTactil
                if let ya = recuadrosHallazgo[k] {
                    r = ya
                } else {
                    r = tomarRecuadro(en: capaHallazgos)
                    recuadrosHallazgo[k] = r
                }
                let u = h.0.offsetBy(dx: m.minX, dy: m.minY)
                if r.frame != u { r.frame = u }
                let color = h.1 ? LienzoTactil.colorHallazgoActual : LienzoTactil.colorHallazgo
                if r.backgroundColor != color { r.backgroundColor = color }
            }
            for (i, c) in seleccionDe(p).enumerated() {
                let k = ClaveRecuadroTactil(pagina: p, indice: i)
                seleccionados.insert(k)
                let r: RecuadroTactil
                if let ya = recuadrosSeleccion[k] {
                    r = ya
                } else {
                    r = tomarRecuadro(en: capaSeleccion)
                    r.backgroundColor = LienzoTactil.colorSeleccion
                    recuadrosSeleccion[k] = r
                }
                let u = c.offsetBy(dx: m.minX, dy: m.minY)
                if r.frame != u { r.frame = u }
            }
        }
        for (k, r) in recuadrosHallazgo where !hallados.contains(k) { soltarRecuadro(k, r, seleccion: false) }
        for (k, r) in recuadrosSeleccion where !seleccionados.contains(k) { soltarRecuadro(k, r, seleccion: true) }
    }

    private func tomarRecuadro(en capa: UIView) -> RecuadroTactil {
        let r = reservaRecuadros.popLast() ?? RecuadroTactil(frame: .zero)
        capa.addSubview(r)
        return r
    }

    private func soltarRecuadro(_ k: ClaveRecuadroTactil, _ r: RecuadroTactil, seleccion: Bool) {
        r.removeFromSuperview()
        if seleccion { recuadrosSeleccion[k] = nil } else { recuadrosHallazgo[k] = nil }
        if reservaRecuadros.count < LienzoTactil.reservaRecuadrosMaxima { reservaRecuadros.append(r) }
    }

    private func tomar() -> PaginaTactil {
        let v = reserva.popLast() ?? PaginaTactil(frame: .zero)
        v.esTrozo = false
        insertSubview(v, belowSubview: capaHallazgos)      // 0.59: siempre debajo de los recuadros
        return v
    }

    /// Una vista para un trozo, justo encima de la de su página
    private func tomarTrozo(encimaDe pagina: PaginaTactil) -> PaginaTactil {
        let t = reserva.popLast() ?? PaginaTactil(frame: .zero)
        t.esTrozo = true
        insertSubview(t, aboveSubview: pagina)
        return t
    }

    private func soltar(_ p: Int, _ v: PaginaTactil) {
        v.vaciar()
        v.removeFromSuperview()
        vistas[p] = nil
        if reserva.count < LienzoTactil.reservaMaxima { reserva.append(v) }
    }

    private func soltarTrozo(_ k: ClaveTrozoTactil, _ t: PaginaTactil) {
        t.vaciar()
        t.removeFromSuperview()
        vistasTrozos[k] = nil
        if reserva.count < LienzoTactil.reservaMaxima { reserva.append(t) }
    }
}

/// La vista de desplazamiento: centra el lienzo cuando es más estrecho (o más bajo) que ella, en píxeles enteros, como el
/// ejemplo PhotoScroller de Apple y como ClipCentrado en el Mac
final class DesplazamientoTactil: UIScrollView {
    weak var centrada: UIView?
    /// Píxeles de la pantalla por punto (la pone la vista de lectura)
    var escalaPantalla: CGFloat = 2

    override func layoutSubviews() {
        super.layoutSubviews()
        centrar()
    }

    func centrar() {
        guard let v = centrada else { return }
        let tam = v.frame.size
        let x: CGFloat = tam.width < bounds.width ? Encaje.alPixel((bounds.width - tam.width) / 2, escalaPantalla) : 0
        let y: CGFloat = tam.height < bounds.height ? Encaje.alPixel((bounds.height - tam.height) / 2, escalaPantalla) : 0
        let c = CGPoint(x: x + tam.width / 2, y: y + tam.height / 2)
        if v.center != c { v.center = c }
    }
}

/// La vista entera: la de desplazamiento con el lienzo dentro y, abajo a la derecha, la página que se lee. Cuenta a MesaTactil
/// cuándo se mueve y cuándo empieza y acaba un zoom (mientras dura, las imágenes se piden de poco en poco y se estiran).
/// Desde la 0.59, también los gestos de seleccionar y de los enlaces, las asas, el menú de edición, el botón «Volver a la
/// página N» (abajo a la izquierda) y la vista previa de un enlace (la cabecera de este fichero).
final class VistaLecturaTactil: UIView, UIScrollViewDelegate, UIGestureRecognizerDelegate, UIEditMenuInteractionDelegate {
    let desplazamiento = DesplazamientoTactil()
    let lienzo = LienzoTactil(frame: .zero)
    private let rotulo = UILabel()
    var alMoverse: () -> Void = {}
    var alEmpezarZoom: () -> Void = {}
    var alAcabarZoom: () -> Void = {}
    /// Cambió el tamaño de la vista (girar el iPad, otra ventana): lo que se veía ya está otra vez arriba
    var alCambiarTamano: () -> Void = {}

    // 0.59: los gestos, con su sitio en puntos del lienzo (y, los que arrastran, también en los de esta vista: AlBorde)
    /// Un dedo empieza a tocar (aún no se sabe qué gesto será): para pedir ya las letras y los enlaces de esa página
    var alEmpezarToque: (CGPoint) -> Void = { _ in }
    var alTocar: (CGPoint) -> Void = { _ in }
    /// MesaTactil decide: la palabra o, fuera del texto, el zoom de la 0.58 (`zoomPorDobleToque`)
    var alDobleToque: (CGPoint) -> Void = { _ in }
    var alTripleToque: (CGPoint) -> Void = { _ in }
    var alMantener: (UIGestureRecognizer.State, CGPoint, CGPoint) -> Void = { _, _, _ in }
    /// Un asa arrastrada (true: la del principio): el punto del texto que lleva (en el lienzo) y el dedo (en esta vista)
    var alArrastrarAsa: (Bool, UIGestureRecognizer.State, CGPoint, CGPoint) -> Void = { _, _, _, _ in }
    /// Las rayas de las dos asas, en puntos del lienzo (nil: esa no se ve)
    var asasDe: () -> (inicio: CGRect?, fin: CGRect?) = { (inicio: nil, fin: nil) }
    /// El menú de edición: si hay algo que copiar, y «Copiar»
    var haySeleccion: () -> Bool = { false }
    var alCopiar: () -> Void = {}
    /// El botón «Volver a la página N» y un toque en la vista previa de un enlace
    var alVolver: () -> Void = {}
    var alPulsarPrevia: () -> Void = {}

    static let zoomMinimo: CGFloat = 0.1
    static let zoomMaximo: CGFloat = 8
    static let pasoZoom: CGFloat = 1.25
    /// Un zoom en marcha: un pellizco o uno animado (doble toque, teclado)
    private var zoomEnCurso = false
    // 0.59: el toque de un dedo (su delegado avisa al empezar a tocar), las asas (la que se arrastra no se esconde, y lo que
    // va del dedo al punto del texto que lleva), el botón Volver, la vista previa y el menú de edición (lo que señala y si se
    // ha pedido: el sistema lo cierra también solo)
    private var toque: UITapGestureRecognizer?
    private let asaInicio = AsaTactil(inicio: true)
    private let asaFin = AsaTactil(inicio: false)
    private var asaArrastrada: Bool?
    private var desfaseAsa = CGPoint.zero
    private let botonVolver = UIButton(type: .system)
    private let previa = PreviaTactil(frame: .zero)
    private var menuEdicion: UIEditMenuInteraction?
    private var objetivoMenu = CGRect.zero
    private var menuPuesto = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 0.82, alpha: 1)
        desplazamiento.delegate = self
        desplazamiento.minimumZoomScale = VistaLecturaTactil.zoomMinimo
        desplazamiento.maximumZoomScale = VistaLecturaTactil.zoomMaximo
        desplazamiento.bouncesZoom = true
        desplazamiento.contentInsetAdjustmentBehavior = .never
        desplazamiento.backgroundColor = UIColor.clear
        desplazamiento.showsVerticalScrollIndicator = true
        desplazamiento.showsHorizontalScrollIndicator = true
        desplazamiento.centrada = lienzo
        desplazamiento.addSubview(lienzo)
        addSubview(desplazamiento)
        // 0.59: los gestos de seleccionar y de los enlaces, en la vista de desplazamiento. El toque espera a saber que no es
        // un doble toque, y el doble, a saber que no es un triple, como en iPadOS: así cada uno hace solo lo suyo
        let uno = UITapGestureRecognizer(target: self, action: #selector(unToque(_:)))
        let doble = UITapGestureRecognizer(target: self, action: #selector(dobleToque(_:)))
        doble.numberOfTapsRequired = 2
        let triple = UITapGestureRecognizer(target: self, action: #selector(tripleToque(_:)))
        triple.numberOfTapsRequired = 3
        doble.require(toFail: triple)
        uno.require(toFail: doble)
        uno.delegate = self
        let mantener = UILongPressGestureRecognizer(target: self, action: #selector(mantenido(_:)))
        desplazamiento.addGestureRecognizer(uno)
        desplazamiento.addGestureRecognizer(doble)
        desplazamiento.addGestureRecognizer(triple)
        desplazamiento.addGestureRecognizer(mantener)
        toque = uno
        rotulo.font = UIFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        rotulo.textColor = UIColor.white
        rotulo.backgroundColor = UIColor(white: 0, alpha: 0.55)
        rotulo.textAlignment = .center
        rotulo.layer.cornerRadius = 8
        rotulo.clipsToBounds = true
        rotulo.isUserInteractionEnabled = false
        rotulo.isHidden = true
        addSubview(rotulo)
        // 0.59: encima de la vista de desplazamiento (así el zoom no los agranda): las asas, el botón Volver y la vista previa
        asaInicio.alArrastrar = { [weak self] estado, punto in self?.arrastrarAsa(true, estado, punto) }
        asaFin.alArrastrar = { [weak self] estado, punto in self?.arrastrarAsa(false, estado, punto) }
        addSubview(asaInicio)
        addSubview(asaFin)
        botonVolver.isHidden = true
        botonVolver.addTarget(self, action: #selector(pulsarVolver), for: .touchUpInside)
        addSubview(botonVolver)
        previa.alPulsar = { [weak self] in self?.alPulsarPrevia() }
        addSubview(previa)
        let menu = UIEditMenuInteraction(delegate: self)
        addInteraction(menu)
        menuEdicion = menu
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// Píxeles de la pantalla por punto (2 en los iPad de ahora)
    var escalaPantalla: CGFloat {
        if let s = window?.windowScene?.screen.scale, s > 0 { return s }
        let t = traitCollection.displayScale
        return t > 0 ? t : 2
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        desplazamiento.escalaPantalla = escalaPantalla
        if desplazamiento.frame != bounds {
            // lo que se veía arriba, para dejarlo otra vez arriba; si iba ajustado al ancho, sigue ajustado
            let antes = desplazamiento.bounds.size
            let conDocumento = lienzo.disposicion.paginas > 0 && antes.width > 0 && antes.height > 0
            var posicion: (pagina: Int, fraccion: CGFloat)? = nil
            var alAncho = false
            if conDocumento {
                posicion = lienzo.disposicion.posicion(arriba: zonaVisible.minY + DisposicionPaginas.hueco / 2)
                let ajuste = zoomAlAncho
                alAncho = abs(zoom - ajuste) <= ajuste * 0.01
            }
            desplazamiento.frame = bounds
            if let p = posicion {
                if alAncho { ponerZoom(zoomAlAncho) }
                irA(y: lienzo.disposicion.altura(de: p) - DisposicionPaginas.hueco / 2)
            }
            alCambiarTamano()
        }
        colocarAbajo()
        colocarAsas()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        colocarAbajo()
    }

    /// Lo que se ve, en puntos del lienzo
    var zonaVisible: CGRect { desplazamiento.convert(desplazamiento.bounds, to: lienzo) }

    /// El zoom (1: un punto de la página, un punto de la pantalla)
    var zoom: CGFloat { desplazamiento.zoomScale }

    /// Píxeles de la pantalla por punto de la página, con el zoom de ahora
    var pixelesPorPunto: CGFloat { desplazamiento.zoomScale * escalaPantalla }

    /// El zoom con el que el lienzo (sus márgenes incluidos) cabe a lo ancho
    var zoomAlAncho: CGFloat {
        let ancho = desplazamiento.bounds.width
        let lienzoAncho = lienzo.disposicion.tamano.width
        guard ancho > 0, lienzoAncho > 0 else { return 1 }
        return min(VistaLecturaTactil.zoomMaximo, max(VistaLecturaTactil.zoomMinimo, ancho / lienzoAncho))
    }

    /// Alto de lo que se ve, en puntos de la pantalla
    var altoPantalla: CGFloat { desplazamiento.bounds.height }

    /// Pone otro documento (o ninguno): el lienzo, del tamaño de su disposición, a zoom 1 y arriba del todo. Desde la 0.59,
    /// sin el menú de edición ni la vista previa del de antes
    func poner(_ d: DisposicionPaginas) {
        zoomEnCurso = false
        ocultarMenu()
        quitarPrevia()
        desplazamiento.setZoomScale(1, animated: false)
        lienzo.disposicion = d
        lienzo.frame = CGRect(origin: .zero, size: d.tamano)
        desplazamiento.contentSize = d.tamano
        desplazamiento.contentOffset = .zero
        zoomEnCurso = false
        desplazamiento.setNeedsLayout()
        desplazamiento.layoutIfNeeded()
        colocarAsas()
    }

    /// Cambia el zoom de golpe (al poner una pestaña o al girar); después, irA
    func ponerZoom(_ z: CGFloat) {
        let nuevo = min(VistaLecturaTactil.zoomMaximo, max(VistaLecturaTactil.zoomMinimo, z))
        desplazamiento.setZoomScale(nuevo, animated: false)
        zoomEnCurso = false         // de golpe no es un zoom del usuario: no hay nada que acabar
        desplazamiento.layoutIfNeeded()
    }

    /// Lleva la altura `y` del lienzo a lo alto de lo que se ve y, si se da, `centroX` (en puntos del lienzo) al medio a lo
    /// ancho, sin salirse y en píxeles enteros
    func irA(y: CGFloat, centroX: CGFloat? = nil) {
        desplazamiento.layoutIfNeeded()
        let z = desplazamiento.zoomScale
        let f = lienzo.frame
        let b = desplazamiento.bounds.size
        let maxX = max(0, desplazamiento.contentSize.width - b.width)
        let maxY = max(0, desplazamiento.contentSize.height - b.height)
        var ox = desplazamiento.contentOffset.x
        if let c = centroX { ox = f.minX + c * z - b.width / 2 }
        let oy = f.minY + y * z
        let s = escalaPantalla
        let x = Encaje.alPixel(min(max(0, ox), maxX), s, dentroDe: 0, maxX)
        let yy = Encaje.alPixel(min(max(0, oy), maxY), s, dentroDe: 0, maxY)
        desplazamiento.setContentOffset(CGPoint(x: x, y: yy), animated: false)
    }

    /// 0.59: desplaza lo que se ve `dx` y `dy` puntos del lienzo (al arrastrar junto al borde), sin salirse y en píxeles
    /// enteros, como VistaLectura.desplazarPor en el Mac
    func desplazarPor(dx: CGFloat, dy: CGFloat) {
        let z = desplazamiento.zoomScale
        let o = desplazamiento.contentOffset
        let b = desplazamiento.bounds.size
        let maxX = max(0, desplazamiento.contentSize.width - b.width)
        let maxY = max(0, desplazamiento.contentSize.height - b.height)
        let s = escalaPantalla
        let x = Encaje.alPixel(min(max(0, o.x + dx * z), maxX), s, dentroDe: 0, maxX)
        let y = Encaje.alPixel(min(max(0, o.y + dy * z), maxY), s, dentroDe: 0, maxY)
        let n = CGPoint(x: x, y: y)
        if n != o { desplazamiento.setContentOffset(n, animated: false) }
    }

    /// Lo desplazado, en píxeles enteros (con la vista quieta)
    func encajar() {
        let s = escalaPantalla
        let o = desplazamiento.contentOffset
        let b = desplazamiento.bounds.size
        let maxX = max(0, desplazamiento.contentSize.width - b.width)
        let maxY = max(0, desplazamiento.contentSize.height - b.height)
        let n = CGPoint(x: Encaje.alPixel(o.x, s, dentroDe: 0, maxX), y: Encaje.alPixel(o.y, s, dentroDe: 0, maxY))
        if n != o { desplazamiento.setContentOffset(n, animated: false) }
    }

    /// Las vistas de página, al día con lo que se ve y con la escala de ahora (desde la 0.59, también las asas)
    func actualizarLienzo() {
        lienzo.actualizar(visible: zonaVisible, escala: pixelesPorPunto)
        colocarAsas()
    }

    /// Fuera todas las vistas de página (la pestaña se vació sin estar a la vista)
    func vaciarLienzo() {
        lienzo.quitarTodas()
    }

    /// El número de la página que se lee, abajo a la derecha (nada sin documento)
    func ponerPagina(_ p: Int, de n: Int) {
        rotulo.text = n > 0 ? "\(p) de \(n)" : nil
        rotulo.isHidden = n <= 0
        colocarAbajo()
    }

    /// Abajo: a la derecha, la página que se lee; a la izquierda, desde la 0.59, el botón «Volver a la página N»
    private func colocarAbajo() {
        let abajo = safeAreaInsets.bottom
        if !rotulo.isHidden {
            let t = rotulo.sizeThatFits(CGSize(width: 300, height: 40))
            let w = ceil(t.width) + 20
            let h = ceil(t.height) + 10
            rotulo.frame = CGRect(x: bounds.width - w - 16, y: bounds.height - abajo - h - 16, width: w, height: h)
        }
        if !botonVolver.isHidden {
            let maximo = max(120, bounds.width - 160)
            let t = botonVolver.sizeThatFits(CGSize(width: maximo, height: 44))
            let w = min(maximo, ceil(t.width))
            let h = max(36, ceil(t.height))
            botonVolver.frame = CGRect(x: 16 + safeAreaInsets.left, y: bounds.height - abajo - h - 16, width: w, height: h)
        }
    }

    // MARK: - 0.59: el botón «Volver a la página N»

    /// El botón, con la página a la que se vuelve; nil: fuera (no hay adónde volver)
    func ponerVolver(pagina: Int?) {
        guard let p = pagina else {
            botonVolver.isHidden = true
            return
        }
        var c = UIButton.Configuration.filled()
        c.title = "Volver a la página \(p)"
        c.image = UIImage(systemName: "arrow.uturn.backward")
        c.imagePadding = 6
        c.cornerStyle = .capsule
        botonVolver.configuration = c
        botonVolver.accessibilityHint = "Vuelve adonde estabas antes de seguir el enlace"
        botonVolver.isHidden = false
        colocarAbajo()
    }

    @objc private func pulsarVolver() {
        alVolver()
    }

    // MARK: - 0.59: las asas de lo seleccionado

    /// Las asas, en las rayas que da MesaTactil (`asasDe`), en las medidas de esta vista; si su extremo no está en lo que se
    /// ve, fuera. La que se arrastra no se esconde aunque su extremo salga de la zona: se queda donde estaba hasta soltarla
    func colocarAsas() {
        let l = asasDe()
        colocar(asaInicio, l.inicio)
        colocar(asaFin, l.fin)
    }

    private func colocar(_ asa: AsaTactil, _ linea: CGRect?) {
        let arrastrada = asaArrastrada == asa.inicio
        guard let l = linea, !isHidden else {
            if !arrastrada { asa.isHidden = true }
            return
        }
        let r = lienzo.convert(l, to: self)
        let cerca = bounds.insetBy(dx: -AsaTactil.ancho, dy: -AsaTactil.extra)
        guard r.maxY >= cerca.minY, r.minY <= cerca.maxY, r.minX >= cerca.minX, r.minX <= cerca.maxX else {
            if !arrastrada { asa.isHidden = true }
            return
        }
        asa.colocar(linea: r)
        asa.isHidden = false
    }

    /// Un asa arrastrada: al empezar, lo que va del dedo al punto del texto que lleva el asa (TextoTactil.puntoDeAsa), para
    /// que lo seleccionado no salte al dedo; luego, ese punto, en el lienzo, a MesaTactil
    private func arrastrarAsa(_ inicio: Bool, _ estado: UIGestureRecognizer.State, _ punto: CGPoint) {
        let asa = inicio ? asaInicio : asaFin
        if estado == .began {
            asaArrastrada = inicio
            ocultarMenu()
            let c = TextoTactil.puntoDeAsa(asa.linea, inicio: inicio)
            desfaseAsa = CGPoint(x: c.x - punto.x, y: c.y - punto.y)
        }
        let enTexto = CGPoint(x: punto.x + desfaseAsa.x, y: punto.y + desfaseAsa.y)
        alArrastrarAsa(inicio, estado, convert(enTexto, to: lienzo), punto)
        if estado == .ended || estado == .cancelled || estado == .failed {
            asaArrastrada = nil
            colocarAsas()
        }
    }

    // MARK: - 0.59: el menú de edición

    /// El menú de edición del sistema, con «Copiar», señalando `objetivo` (lo seleccionado que se ve, en las medidas de esta
    /// vista)
    func mostrarMenu(objetivo: CGRect) {
        guard let m = menuEdicion, !isHidden else { return }
        let dentro = objetivo.intersection(bounds)
        objetivoMenu = (dentro.isNull || dentro.isEmpty) ? objetivo : dentro
        let punto = CGPoint(x: objetivoMenu.midX, y: objetivoMenu.minY)
        m.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: punto))
        menuPuesto = true
    }

    /// Fuera el menú de edición, si se había pedido
    func ocultarMenu() {
        guard menuPuesto else { return }
        menuPuesto = false
        menuEdicion?.dismissMenu()
    }

    /// Si se ha pedido el menú de edición (el sistema puede haberlo cerrado ya)
    var hayMenu: Bool { menuPuesto }

    func editMenuInteraction(_ interaction: UIEditMenuInteraction, menuFor configuration: UIEditMenuConfiguration,
                             suggestedActions: [UIMenuElement]) -> UIMenu? {
        guard haySeleccion() else { return nil }
        let copiar = UIAction(title: "Copiar", image: UIImage(systemName: "doc.on.doc")) { [weak self] _ in
            self?.menuPuesto = false
            self?.alCopiar()
        }
        return UIMenu(title: "", children: [copiar])
    }

    func editMenuInteraction(_ interaction: UIEditMenuInteraction, targetRectFor configuration: UIEditMenuConfiguration) -> CGRect {
        if objetivoMenu.isNull || objetivoMenu.isEmpty {
            return CGRect(origin: configuration.sourcePoint, size: .zero)
        }
        return objetivoMenu
    }

    // MARK: - 0.59: la vista previa de un enlace

    /// La vista previa (la imagen del motor, de `tamano` puntos de la pantalla) junto a su enlace, `junto` (en puntos del
    /// lienzo): debajo o, si no cabe, encima, dentro de lo que se ve y empezando en un píxel entero (I12)
    func ponerPrevia(_ img: CGImage, tamano: CGSize, junto: CGRect) {
        let j = lienzo.convert(junto, to: self)
        let b = bounds
        var o = CGPoint(x: j.minX, y: j.maxY + 6)
        if o.y + tamano.height > b.maxY - 8 { o.y = j.minY - 6 - tamano.height }
        o.y = min(max(8, o.y), max(8, b.maxY - tamano.height - 8))
        o.x = min(max(8, o.x), max(8, b.maxX - tamano.width - 8))
        let s = escalaPantalla
        let marco = CGRect(x: Encaje.alPixel(o.x, s), y: Encaje.alPixel(o.y, s), width: tamano.width, height: tamano.height)
        previa.poner(img, marco: marco)
        bringSubviewToFront(previa)
    }

    func quitarPrevia() {
        if !previa.isHidden || previa.tieneImagen { previa.quitar() }
    }

    /// Si se ve la vista previa de un enlace
    var hayPrevia: Bool { !previa.isHidden }

    // MARK: - Zoom con el teclado y con el doble toque

    /// ⌘+ y ⌘−: el zoom por `factor`, sin moverse del centro de lo que se ve
    func zoomCentrado(por factor: CGFloat) {
        guard lienzo.disposicion.paginas > 0 else { return }
        let z = zonaVisible
        zoomHacia(desplazamiento.zoomScale * factor, en: CGPoint(x: z.midX, y: z.midY))
    }

    /// ⌘0: ajustar al ancho, sin moverse de la altura que se ve
    func ajustarAlAncho() {
        guard lienzo.disposicion.paginas > 0 else { return }
        zoomHacia(zoomAlAncho, en: CGPoint(x: lienzo.bounds.midX, y: zonaVisible.midY))
    }

    /// El zoom del doble toque de la 0.58 (en el simulador, el doble clic): acerca donde se toca o, si ya está acercado,
    /// vuelve al ancho. Desde la 0.59 lo pide MesaTactil, cuando el doble toque no cae sobre el texto (sobre el texto, el
    /// doble toque elige la palabra)
    func zoomPorDobleToque(en p: CGPoint) {
        guard lienzo.disposicion.paginas > 0 else { return }
        let ajuste = zoomAlAncho
        if desplazamiento.zoomScale < ajuste * 1.5 {
            zoomHacia(ajuste * 2.5, en: p)
        } else {
            zoomHacia(ajuste, en: CGPoint(x: lienzo.bounds.midX, y: p.y))
        }
    }

    private func zoomHacia(_ z: CGFloat, en c: CGPoint) {
        let nuevo = min(VistaLecturaTactil.zoomMaximo, max(VistaLecturaTactil.zoomMinimo, z))
        let b = desplazamiento.bounds.size
        guard b.width > 0, b.height > 0 else { return }
        let w = b.width / nuevo
        let h = b.height / nuevo
        if !zoomEnCurso {
            zoomEnCurso = true
            alEmpezarZoom()
        }
        desplazamiento.zoom(to: CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h), animated: true)
    }

    private func acabarZoom() {
        guard zoomEnCurso else {
            encajar()
            return
        }
        zoomEnCurso = false
        desplazamiento.layoutIfNeeded()
        encajar()
        actualizarLienzo()
        alAcabarZoom()
    }

    // MARK: - 0.59: los gestos

    @objc private func unToque(_ g: UITapGestureRecognizer) {
        guard g.state == .ended else { return }
        alTocar(g.location(in: lienzo))
    }

    @objc private func dobleToque(_ g: UITapGestureRecognizer) {
        guard g.state == .ended, lienzo.disposicion.paginas > 0 else { return }
        alDobleToque(g.location(in: lienzo))
    }

    @objc private func tripleToque(_ g: UITapGestureRecognizer) {
        guard g.state == .ended, lienzo.disposicion.paginas > 0 else { return }
        alTripleToque(g.location(in: lienzo))
    }

    /// Mantener pulsado (en el simulador, el clic sostenido): cuando empieza, cada vez que se mueve el dedo y al soltarlo
    @objc private func mantenido(_ g: UILongPressGestureRecognizer) {
        alMantener(g.state, g.location(in: lienzo), g.location(in: self))
    }

    /// El delegado del toque de un dedo: se entera de cada dedo que empieza a tocar, antes de saber qué gesto será (todos
    /// siguen su camino)
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if gestureRecognizer === toque && lienzo.disposicion.paginas > 0 { alEmpezarToque(touch.location(in: lienzo)) }
        return true
    }

    // MARK: - UIScrollViewDelegate

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        return lienzo
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        actualizarLienzo()
        alMoverse()
    }

    func scrollViewWillBeginZooming(_ scrollView: UIScrollView, with view: UIView?) {
        if !zoomEnCurso {
            zoomEnCurso = true
            alEmpezarZoom()
        }
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        desplazamiento.centrar()
        actualizarLienzo()
        alMoverse()
    }

    func scrollViewDidEndZooming(_ scrollView: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
        acabarZoom()
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        encajar()
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { encajar() }
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        acabarZoom()
    }
}
