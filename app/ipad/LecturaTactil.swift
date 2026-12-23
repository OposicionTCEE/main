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

    private var vistas: [Int: PaginaTactil] = [:]
    private var vistasTrozos: [ClaveTrozoTactil: PaginaTactil] = [:]
    private var reserva: [PaginaTactil] = []
    /// Cuántas vistas vacías se guardan para volver a usarlas
    static let reservaMaxima = 24

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = nil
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
        let paginas = disposicion.paginas(en: LienzoTactil.zona(visible: visible))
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

    /// Todas fuera (otro documento, o la pestaña vaciada con la lectura oculta): las imágenes se sueltan en el acto
    func quitarTodas() {
        for (p, v) in vistas { soltar(p, v) }
        for (k, t) in vistasTrozos { soltarTrozo(k, t) }
    }

    private func tomar() -> PaginaTactil {
        let v = reserva.popLast() ?? PaginaTactil(frame: .zero)
        v.esTrozo = false
        addSubview(v)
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
final class VistaLecturaTactil: UIView, UIScrollViewDelegate {
    let desplazamiento = DesplazamientoTactil()
    let lienzo = LienzoTactil(frame: .zero)
    private let rotulo = UILabel()
    var alMoverse: () -> Void = {}
    var alEmpezarZoom: () -> Void = {}
    var alAcabarZoom: () -> Void = {}
    /// Cambió el tamaño de la vista (girar el iPad, otra ventana): lo que se veía ya está otra vez arriba
    var alCambiarTamano: () -> Void = {}

    static let zoomMinimo: CGFloat = 0.1
    static let zoomMaximo: CGFloat = 8
    static let pasoZoom: CGFloat = 1.25
    /// Un zoom en marcha: un pellizco o uno animado (doble toque, teclado)
    private var zoomEnCurso = false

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
        let doble = UITapGestureRecognizer(target: self, action: #selector(dobleToque(_:)))
        doble.numberOfTapsRequired = 2
        desplazamiento.addGestureRecognizer(doble)
        rotulo.font = UIFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        rotulo.textColor = UIColor.white
        rotulo.backgroundColor = UIColor(white: 0, alpha: 0.55)
        rotulo.textAlignment = .center
        rotulo.layer.cornerRadius = 8
        rotulo.clipsToBounds = true
        rotulo.isUserInteractionEnabled = false
        rotulo.isHidden = true
        addSubview(rotulo)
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
        colocarRotulo()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        colocarRotulo()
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

    /// Pone otro documento (o ninguno): el lienzo, del tamaño de su disposición, a zoom 1 y arriba del todo
    func poner(_ d: DisposicionPaginas) {
        zoomEnCurso = false
        desplazamiento.setZoomScale(1, animated: false)
        lienzo.disposicion = d
        lienzo.frame = CGRect(origin: .zero, size: d.tamano)
        desplazamiento.contentSize = d.tamano
        desplazamiento.contentOffset = .zero
        zoomEnCurso = false
        desplazamiento.setNeedsLayout()
        desplazamiento.layoutIfNeeded()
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

    /// Las vistas de página, al día con lo que se ve y con la escala de ahora
    func actualizarLienzo() {
        lienzo.actualizar(visible: zonaVisible, escala: pixelesPorPunto)
    }

    /// Fuera todas las vistas de página (la pestaña se vació sin estar a la vista)
    func vaciarLienzo() {
        lienzo.quitarTodas()
    }

    /// El número de la página que se lee, abajo a la derecha (nada sin documento)
    func ponerPagina(_ p: Int, de n: Int) {
        rotulo.text = n > 0 ? "\(p) de \(n)" : nil
        rotulo.isHidden = n <= 0
        colocarRotulo()
    }

    private func colocarRotulo() {
        guard !rotulo.isHidden else { return }
        let t = rotulo.sizeThatFits(CGSize(width: 300, height: 40))
        let w = ceil(t.width) + 20
        let h = ceil(t.height) + 10
        let abajo = safeAreaInsets.bottom
        rotulo.frame = CGRect(x: bounds.width - w - 16, y: bounds.height - abajo - h - 16, width: w, height: h)
    }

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

    /// El doble toque (en el simulador, el doble clic): acerca donde se toca o, si ya está acercado, vuelve al ancho
    @objc private func dobleToque(_ g: UITapGestureRecognizer) {
        guard lienzo.disposicion.paginas > 0 else { return }
        let p = g.location(in: lienzo)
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
