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
//
// Desde la 0.60, las marcas (VISOR.md §13): en el lienzo, encima de todo, una tercera capa con los adornos de las marcas (el
// contorno de la elegida y la señal de las que tienen comentario, AdornoMarca del núcleo, como en el Mac); el menú de edición
// lo arma MesaTactil (OpcionMenuTactil: Copiar, Resaltar, Subrayar y Tachar con algo seleccionado; con una marca elegida, su
// color, su comentario y Borrar), y abajo, en el medio, un aviso que se va solo («Marcas guardadas en el PDF»).
//
// Desde la 0.60.1, la paleta de la Mesa (PaletaTactil, encima de todo, donde se dejó), el pincel (con el Resaltador o el
// Comentario, un dedo marca lo que recorre y la página se desplaza con dos), arrastrar la nota o el cuadro de texto elegidos (y
// el asa del ancho del cuadro: un adorno más del lienzo), con su imagen encima mientras dura (`ponerMovida`), y el cuadro de
// texto que se escribe (EditorTextoTactil), encima de la página. Arrastrar lo elegido decide antes que nada: si el dedo no
// empieza en ello, se aparta y desplazar, el pincel o mantener pulsado siguen como siempre.

import UIKit
import PencilKit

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
    /// 0.60: los adornos de las marcas de una página (el contorno de la elegida y la señal de un comentario), en la página
    /// vista; los da MesaTactil
    var adornosDe: (Int) -> [AdornoMarca] = { _ in [] }
    /// 0.60: el zoom de ahora (el contorno de la elegida mide lo mismo en la pantalla con cualquier zoom)
    var zoom: CGFloat = 1
    /// 0.61: lo escrito a mano sin guardar de una página: lo que lo distingue (si no cambia, no se vuelve a hacer) y cómo
    /// hacer sus trazos, en la página vista; lo da MesaTactil. Lo guardado lo pinta PDFium en la página
    var trazosDe: (Int) -> (clave: String, hacer: () -> [TrazoPintado])? = { _ in nil }
    /// 0.61: píxeles de la pantalla por punto de la página, con el zoom de ahora (para los trazos)
    var escalaTrazos: CGFloat = 2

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
    /// 0.60: la de los adornos de las marcas, encima de todo (como en el Mac), con sus vistas
    private let capaAdornos = UIView()
    private var recuadrosAdorno: [ClaveRecuadroTactil: RecuadroTactil] = [:]
    /// 0.60.1: la nota o el cuadro de texto que se arrastra (o el cuadro que se ensancha), encima de todo (VistaMarcaMovida en
    /// el Mac): su imagen, la que pintaría el motor, mientras la de la página no la lleva
    private let movida = UIView()
    private var imagenMovida: CGImage?
    /// 0.61: lo escrito a mano sin guardar, encima de las páginas y debajo de lo hallado (una vista por página, con su capa
    /// de trazos), y donde se escribe con el Pencil (CapaLapiz), encima de todo, mientras el Lápiz está puesto
    private let capaTrazos = UIView()
    private var paginasTrazos: [Int: CapaTrazosTactil] = [:]
    private(set) var lapiz: CapaLapiz?
    private var reservaRecuadros: [RecuadroTactil] = []
    static let reservaRecuadrosMaxima = 160
    /// 0.59: lo que se veía la última vez (para poner al día solo los recuadros)
    private var ultimaVisible = CGRect.zero
    /// 0.59: los colores, los del Mac: el de las selecciones, transparente (VistaSeleccion: 0,3), y el del rotulador y el
    /// naranja del hallazgo actual (VistaHallazgo, LienzoLectura.colorHallazgo y colorHallazgoActual: 0,4)
    static let colorSeleccion = UIColor.systemBlue.withAlphaComponent(0.3)
    static let colorHallazgo = UIColor(red: 1, green: 0.87, blue: 0.3, alpha: 0.4)
    static let colorHallazgoActual = UIColor(red: 1, green: 0.62, blue: 0.2, alpha: 0.4)
    /// 0.60: el contorno de la marca elegida, un filo del color de las selecciones de 1,5 puntos de la pantalla, sin relleno
    /// (VistaContorno en el Mac); la señal de un comentario, un punto del color de su marca con un filo blanco
    static let colorContorno = UIColor.systemBlue
    static let gruesoContorno: CGFloat = 1.5

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = nil
        // sin tamaño y sin recortar: sus recuadros se ven igual, en los puntos del lienzo
        for c in [capaTrazos, capaHallazgos, capaSeleccion, capaAdornos] {
            c.frame = .zero
            c.clipsToBounds = false
            c.isUserInteractionEnabled = false
            addSubview(c)
        }
        movida.isUserInteractionEnabled = false
        movida.isHidden = true
        movida.layer.contentsGravity = .resize
        movida.layer.shadowColor = UIColor.black.cgColor
        movida.layer.shadowOpacity = 0.18
        movida.layer.shadowRadius = 4
        movida.layer.shadowOffset = CGSize(width: 0, height: 2)
        addSubview(movida)
    }

    /// 0.60.1: la imagen de la nota o el cuadro que se arrastra, en `marco` (puntos del lienzo); nil, fuera
    func ponerMovida(_ imagen: CGImage?, en marco: CGRect) {
        guard let img = imagen else {
            movida.isHidden = true
            movida.layer.contents = nil
            imagenMovida = nil
            return
        }
        if imagenMovida !== img {
            imagenMovida = img
            movida.layer.contents = img
        }
        if movida.frame != marco { movida.frame = marco }
        movida.isHidden = false
        bringSubviewToFront(movida)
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
        for (k, r) in recuadrosAdorno { soltarAdorno(k, r) }
        ponerMovida(nil, en: .zero)        // 0.60.1
        for (_, v) in paginasTrazos {      // 0.61
            v.vaciar()
            v.removeFromSuperview()
        }
        paginasTrazos = [:]
        ultimaVisible = .zero
    }

    /// 0.59: lo seleccionado o lo hallado cambió (desde la 0.60, también los adornos de las marcas): solo sus recuadros, en las
    /// páginas de la zona de la última vez, sin tocar las vistas de página (al arrastrar el dedo, cada poco)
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
        ponerAdornos(en: paginas)
        ponerTrazos(en: paginas)        // 0.61
    }

    /// 0.61: lo escrito a mano sin guardar de esas páginas (`trazosDe`), cada página en su vista, del tamaño de la página;
    /// fuera las demás
    private func ponerTrazos(en paginas: [Int]) {
        var quedan = Set<Int>()
        for p in paginas {
            guard let t = trazosDe(p), !t.clave.isEmpty else { continue }
            quedan.insert(p)
            let v: CapaTrazosTactil
            if let ya = paginasTrazos[p] {
                v = ya
            } else {
                v = CapaTrazosTactil(frame: .zero)
                capaTrazos.addSubview(v)
                paginasTrazos[p] = v
            }
            let m = disposicion.marco(p)
            if v.frame != m { v.frame = m }
            v.poner(clave: t.clave, escala: escalaTrazos, hacer: t.hacer)
        }
        for (p, v) in paginasTrazos where !quedan.contains(p) {
            v.vaciar()
            v.removeFromSuperview()
            paginasTrazos[p] = nil
        }
    }

    /// 0.61: donde se escribe con el Pencil, en `marco` (puntos del lienzo), encima de todo; nil, fuera. Mientras está, el
    /// lienzo recibe los toques (sus páginas, no: los dedos siguen siendo de la vista de desplazamiento y sus gestos)
    func ponerLapiz(_ c: CapaLapiz?, en marco: CGRect) {
        guard let c = c else {
            lapiz?.removeFromSuperview()
            lapiz = nil
            isUserInteractionEnabled = false
            return
        }
        if lapiz !== c {
            lapiz?.removeFromSuperview()
            lapiz = c
            addSubview(c)
        }
        if c.frame != marco && !c.escribiendo { c.frame = marco }
        bringSubviewToFront(c)
        isUserInteractionEnabled = true
    }

    /// 0.60: los adornos de las marcas de esas páginas (`adornosDe`), en su capa: el contorno de la elegida, con su filo a
    /// 1,5 puntos de la pantalla con el zoom de ahora, y la señal de un comentario, redonda; fuera los demás
    private func ponerAdornos(en paginas: [Int]) {
        var quedan = Set<ClaveRecuadroTactil>()
        let z = max(zoom, 0.01)
        for p in paginas {
            let m = disposicion.marco(p)
            for (i, a) in adornosDe(p).enumerated() {
                let k = ClaveRecuadroTactil(pagina: p, indice: i)
                quedan.insert(k)
                let r: RecuadroTactil
                if let ya = recuadrosAdorno[k] {
                    r = ya
                } else {
                    r = tomarRecuadro(en: capaAdornos)
                    recuadrosAdorno[k] = r
                }
                let u = a.caja.offsetBy(dx: m.minX, dy: m.minY)
                if r.frame != u { r.frame = u }
                switch a.clase {
                case .senal(let hex):
                    r.backgroundColor = MarcasTactil.color(hex)
                    r.layer.borderColor = UIColor.white.cgColor
                    r.layer.borderWidth = 1 / z
                    r.layer.cornerRadius = min(u.width, u.height) / 2
                case .asa:
                    // 0.60.1: el asa del ancho del cuadro de texto elegido (RecuadroMesa, conAsa): blanca, con el filo del
                    // contorno
                    r.backgroundColor = UIColor.white
                    r.layer.borderColor = LienzoTactil.colorContorno.cgColor
                    r.layer.borderWidth = LienzoTactil.gruesoContorno / z
                    r.layer.cornerRadius = 3 / z
                default:
                    r.backgroundColor = nil
                    r.layer.borderColor = LienzoTactil.colorContorno.cgColor
                    r.layer.borderWidth = LienzoTactil.gruesoContorno / z
                    r.layer.cornerRadius = 2 / z
                }
            }
        }
        for (k, r) in recuadrosAdorno where !quedan.contains(k) { soltarAdorno(k, r) }
    }

    private func soltarAdorno(_ k: ClaveRecuadroTactil, _ r: RecuadroTactil) {
        r.removeFromSuperview()
        recuadrosAdorno[k] = nil
        r.backgroundColor = nil
        r.layer.borderWidth = 0
        r.layer.cornerRadius = 0
        if reservaRecuadros.count < LienzoTactil.reservaRecuadrosMaxima { reservaRecuadros.append(r) }
    }

    private func tomarRecuadro(en capa: UIView) -> RecuadroTactil {
        let r = reservaRecuadros.popLast() ?? RecuadroTactil(frame: .zero)
        capa.addSubview(r)
        return r
    }

    private func soltarRecuadro(_ k: ClaveRecuadroTactil, _ r: RecuadroTactil, seleccion: Bool) {
        r.removeFromSuperview()
        r.backgroundColor = nil
        if seleccion { recuadrosSeleccion[k] = nil } else { recuadrosHallazgo[k] = nil }
        if reservaRecuadros.count < LienzoTactil.reservaRecuadrosMaxima { reservaRecuadros.append(r) }
    }

    private func tomar() -> PaginaTactil {
        let v = reserva.popLast() ?? PaginaTactil(frame: .zero)
        v.esTrozo = false
        insertSubview(v, belowSubview: capaTrazos)         // 0.59: siempre debajo de los recuadros (0.61: y de los trazos)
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
final class VistaLecturaTactil: UIView, UIScrollViewDelegate, UIGestureRecognizerDelegate, UIEditMenuInteractionDelegate,
                                UIPencilInteractionDelegate {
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
    /// El menú de edición: lo que lleva (desde la 0.60 lo decide MesaTactil: con algo seleccionado, Copiar y marcarlo; con
    /// una marca elegida, su color, su comentario y Borrar) y la opción elegida
    var opcionesMenu: () -> [OpcionMenuTactil] = { [] }
    var alElegirOpcion: (AccionMenuTactil) -> Void = { _ in }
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
    /// 0.60: el de ahora (cada vez que se saca, otro), para que lo que cuenta el sistema de uno ya cerrado no cuente
    private var idMenu = ""
    /// 0.60: el aviso de abajo en el medio y su reloj
    private let aviso = UILabel()
    private var pedidoAviso: DispatchWorkItem?
    /// 0.60.1: la paleta (PaletaTactil), encima de la página, donde se dejó: en partes del sitio que hay para ella (0 a 1, a
    /// lo ancho y a lo alto; a la derecha y en el medio si no se ha movido), para que siga en su lado al girar el iPad
    let paleta = PaletaTactil(frame: .zero)
    private var sitioPaleta = CGPoint(x: 1, y: 0.5)
    static let claveSitioPaleta = "TCEE.sitioPaleta"
    /// 0.60.1: el cuadro de texto que se escribe (lo pone y lo coloca MesaTactil)
    private(set) var editor: EditorTextoTactil?
    /// 0.60.1: con el Resaltador o el Comentario, un dedo marca lo que recorre y la página se desplaza con dos
    var conPincel = false { didSet { if conPincel != oldValue { ponerPincel() } } }
    /// 0.60.1: el dedo que marca: cómo va, dónde empezó y dónde está (en el lienzo) y dónde está en esta vista (AlBorde)
    var alPincel: (UIGestureRecognizer.State, CGPoint, CGPoint, CGPoint) -> Void = { _, _, _, _ in }
    /// 0.60.1: si un dedo que empieza a arrastrar en un punto del lienzo lleva la nota o el cuadro de texto elegidos (o el asa
    /// del ancho del cuadro); y ese arrastre, como el del pincel. Mover va antes que desplazar, marcar y seleccionar
    var puedeMover: (CGPoint) -> Bool = { _ in false }
    var alMover: (UIGestureRecognizer.State, CGPoint, CGPoint, CGPoint) -> Void = { _, _, _, _ in }
    private var pincel: UIPanGestureRecognizer?
    private var moverMarca: UIPanGestureRecognizer?
    private var mantenerPulsado: UILongPressGestureRecognizer?
    private var dobleToqueDedo: UITapGestureRecognizer?
    private var tripleToqueDedo: UITapGestureRecognizer?
    /// 0.61: con el Lápiz, el Pencil escribe en la página (CapaLapiz, dentro del lienzo, sobre lo que se ve) y los dedos
    /// desplazan, amplían, eligen y seleccionan como siempre: los gestos de la lectura no ven el Pencil. En el simulador, que
    /// no tiene Pencil, escribe el ratón: los gestos de la lectura se apagan y se desplaza con dos dedos del trackpad
    var conLapiz = false { didSet { if conLapiz != oldValue { ponerLapiz() } } }
    let capaLapiz = CapaLapiz(frame: .zero)
    /// 0.61: un trazo acabado: sus puntos en el lienzo (uno cada LapizTactil.pasoPantalla puntos de la pantalla)
    var alTrazo: ([CGPoint]) -> Void = { _ in }
    /// 0.61: el Pencil Pro apretado y el doble toque del Pencil, con lo que prefiere el usuario en Ajustes › Apple Pencil y
    /// dónde estaba la punta, en esta vista (nil si no se sabe)
    var alApretarLapiz: (UIPencilPreferredAction, CGPoint?) -> Void = { _, _ in }
    var alDobleToqueLapiz: (UIPencilPreferredAction, CGPoint?) -> Void = { _, _ in }
    /// 0.61: la sombra de la punta al acercar el Pencil sin tocar: el color y el grosor del lápiz (en la página); nil, sin
    /// sombra (lo da MesaTactil: solo con el Lápiz)
    var sombraDe: () -> (color: UIColor, grosor: CGFloat)? = { nil }
    private let sombra = CAShapeLayer()
    private var lapicero: UIInteraction?
    /// La sombra propia de la punta, apagada: PencilKit pinta la suya en su lienzo (iPadOS 16.1 y siguientes) [Probable]; si en
    /// el iPad no sale ninguna, se enciende aquí
    static let sombraPropia = false
    /// Con menos zoom que este no se escribe a mano (las páginas, diminutas; y el lienzo de PencilKit, enorme): se dice una vez
    static let zoomMinimoLapiz: CGFloat = 0.3
    private var dichoPocoZoom = false
    /// En el simulador no hay Pencil: el lápiz escribe con el ratón
    static let simulador: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }()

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
        dobleToqueDedo = doble
        tripleToqueDedo = triple
        let mantener = UILongPressGestureRecognizer(target: self, action: #selector(mantenido(_:)))
        desplazamiento.addGestureRecognizer(uno)
        desplazamiento.addGestureRecognizer(doble)
        desplazamiento.addGestureRecognizer(triple)
        desplazamiento.addGestureRecognizer(mantener)
        toque = uno
        // 0.60.1: el pincel (un dedo, con el Resaltador o el Comentario: `conPincel`) y arrastrar la nota o el cuadro de texto
        // elegidos. Mover decide primero (gestureRecognizerShouldBegin): si el dedo no empieza en lo elegido, se aparta y
        // desplazar o el pincel siguen como siempre; mantener pulsado tampoco empieza sobre lo elegido (eso se arrastra)
        let p = UIPanGestureRecognizer(target: self, action: #selector(pincelado(_:)))
        p.maximumNumberOfTouches = 1
        p.isEnabled = false
        p.delegate = self
        let mv = UIPanGestureRecognizer(target: self, action: #selector(arrastradaMarca(_:)))
        mv.maximumNumberOfTouches = 1
        mv.delegate = self
        desplazamiento.addGestureRecognizer(mv)
        desplazamiento.addGestureRecognizer(p)
        desplazamiento.panGestureRecognizer.require(toFail: mv)
        p.require(toFail: mv)
        mantener.delegate = self
        pincel = p
        moverMarca = mv
        mantenerPulsado = mantener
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
        // 0.60.1: la paleta, donde se dejó la otra vez
        if let a = UserDefaults.standard.array(forKey: VistaLecturaTactil.claveSitioPaleta) as? [Double], a.count == 2,
           a.allSatisfy({ $0.isFinite }) {
            sitioPaleta = CGPoint(x: min(1, max(0, a[0])), y: min(1, max(0, a[1])))
        }
        paleta.isHidden = true
        paleta.alSoltar = { [weak self] o in self?.paletaSoltada(o) }
        addSubview(paleta)
        // 0.60: el aviso, como el rótulo de la página
        aviso.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        aviso.textColor = UIColor.white
        aviso.backgroundColor = UIColor(white: 0, alpha: 0.7)
        aviso.textAlignment = .center
        aviso.numberOfLines = 2
        aviso.layer.cornerRadius = 10
        aviso.clipsToBounds = true
        aviso.isUserInteractionEnabled = false
        aviso.alpha = 0
        addSubview(aviso)
        let menu = UIEditMenuInteraction(delegate: self)
        addInteraction(menu)
        menuEdicion = menu
        // 0.61: el lápiz (cada trazo acabado, a MesaTactil), el Pencil (apretar y el doble toque) y la sombra de la punta
        capaLapiz.alTrazo = { [weak self] t in self?.trazoAcabado(t) }
        if #available(iOS 17.5, *) {
            let i = UIPencilInteraction(delegate: self)
            addInteraction(i)
            lapicero = i
        }
        let encima = UIHoverGestureRecognizer(target: self, action: #selector(lapizEncima(_:)))
        addGestureRecognizer(encima)
        sombra.fillColor = nil
        sombra.lineWidth = 1
        sombra.isHidden = true
        sombra.zPosition = 10
        layer.addSublayer(sombra)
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
        colocarPaleta()
    }

    // MARK: - 0.60.1: la paleta, el pincel, arrastrar lo elegido y el cuadro de texto que se escribe

    /// La paleta en su sitio (salvo mientras se arrastra)
    private func colocarPaleta() {
        guard !paleta.arrastrando else { return }
        let tam = PaletaTactil.tamano
        if paleta.bounds.size != tam { paleta.bounds = CGRect(origin: .zero, size: tam) }
        let caja = PaletaTactil.sitio(en: self)
        let libreX = max(0, caja.width - tam.width)
        let libreY = max(0, caja.height - tam.height)
        let s = escalaPantalla
        let o = CGPoint(x: Encaje.alPixel(caja.minX + sitioPaleta.x * libreX, s), y: Encaje.alPixel(caja.minY + sitioPaleta.y * libreY, s))
        paleta.center = CGPoint(x: o.x + tam.width / 2, y: o.y + tam.height / 2)
    }

    /// La paleta, dejada en `o` (su esquina de arriba a la izquierda): su sitio, en partes, y a recordarlo
    private func paletaSoltada(_ o: CGPoint) {
        let tam = PaletaTactil.tamano
        let caja = PaletaTactil.sitio(en: self)
        let libreX = caja.width - tam.width
        let libreY = caja.height - tam.height
        let x = libreX > 0 ? min(1, max(0, (o.x - caja.minX) / libreX)) : 1
        let y = libreY > 0 ? min(1, max(0, (o.y - caja.minY) / libreY)) : 0.5
        sitioPaleta = CGPoint(x: x, y: y)
        UserDefaults.standard.set([Double(x), Double(y)], forKey: VistaLecturaTactil.claveSitioPaleta)
        colocarPaleta()
    }

    /// Con el pincel, desplazar pide dos dedos y el pincel se enciende; sin él, como siempre (0.61: con el lápiz en el
    /// simulador, también dos dedos, y el pincel apagado)
    private func ponerPincel() {
        let lapizConDedo = conLapiz && VistaLecturaTactil.simulador
        desplazamiento.panGestureRecognizer.minimumNumberOfTouches = conPincel || lapizConDedo ? 2 : 1
        pincel?.isEnabled = conPincel && !lapizConDedo
    }

    // MARK: - 0.61: el lápiz, el Pencil (apretar y el doble toque) y la sombra de la punta

    /// Con el lápiz o sin él (`conLapiz`): en el iPad, los gestos de la lectura dejan de ver el Pencil (o vuelven a verlo);
    /// en el simulador, se apagan (o se encienden); y donde se escribe, encima de lo que se ve (o fuera)
    private func ponerLapiz() {
        if VistaLecturaTactil.simulador {
            let gestos: [UIGestureRecognizer?] = [toque, dobleToqueDedo, tripleToqueDedo, mantenerPulsado, moverMarca]
            for g in gestos { g?.isEnabled = !conLapiz }
            ponerPincel()
        } else {
            let todos: [UITouch.TouchType] = [.direct, .indirect, .pencil, .indirectPointer]
            let tipos = (conLapiz ? todos.filter { $0 != .pencil } : todos).map { NSNumber(value: $0.rawValue) }
            let gestos: [UIGestureRecognizer?] = [toque, dobleToqueDedo, tripleToqueDedo, mantenerPulsado, moverMarca, pincel,
                                                  desplazamiento.panGestureRecognizer, desplazamiento.pinchGestureRecognizer]
            for g in gestos { g?.allowedTouchTypes = tipos }
        }
        if !conLapiz { quitarSombra() }
        colocarLapiz()
    }

    /// Donde se escribe: lo que se ve y un cuarto más por cada lado, dentro del lienzo. No se mueve mientras se escribe, ni
    /// mientras lo que se ve siga dentro y no sea mucho mayor (cambiar de tamaño el lienzo de PencilKit cuesta)
    private func colocarLapiz() {
        let pocoZoom = zoom < VistaLecturaTactil.zoomMinimoLapiz
        let conPaginas = lienzo.disposicion.paginas > 0
        guard conLapiz, conPaginas, !pocoZoom else {
            if lienzo.lapiz != nil && !capaLapiz.escribiendo { lienzo.ponerLapiz(nil, en: .zero) }
            let decirlo = conLapiz && conPaginas && pocoZoom
            if decirlo && !dichoPocoZoom && !zoomEnCurso {
                dichoPocoZoom = true
                decir("Con tan poco zoom no se escribe a mano: amplía la página", segundos: 3)
            }
            return
        }
        dichoPocoZoom = false
        let total = CGRect(origin: .zero, size: lienzo.disposicion.tamano)
        let v = zonaVisible.intersection(total)
        guard !v.isNull, v.width > 1, v.height > 1 else { return }
        if lienzo.lapiz === capaLapiz, capaLapiz.frame.contains(v), capaLapiz.frame.width <= v.width * 2.5,
           capaLapiz.frame.height <= v.height * 2.5 {
            return
        }
        guard !capaLapiz.escribiendo else { return }
        let marco = v.insetBy(dx: -v.width / 4, dy: -v.height / 4).intersection(total).integral
        guard !marco.isNull, marco.width > 1, marco.height > 1 else { return }
        lienzo.ponerLapiz(capaLapiz, en: marco)
    }

    /// La tinta del lápiz (su color y su grosor, en puntos de la página)
    func ponerTinta(_ color: UIColor, grosor: CGFloat) {
        capaLapiz.ponerTinta(color, grosor: grosor)
    }

    /// La paleta junto a la punta del Pencil (al apretarlo; en esta vista), y a recordar ese sitio
    func paletaJunto(_ p: CGPoint?) {
        paleta.llevar(junto: p) { [weak self] o in self?.paletaSoltada(o) }
    }

    /// Un trazo de PencilKit acabado: sus puntos, del lienzo de PencilKit al lienzo de la lectura (`convert`: con su
    /// desplazamiento, si lo tuviera; la capa no se ha movido desde que empezó el trazo: `CapaLapiz.escribiendo`)
    private func trazoAcabado(_ t: PKStroke) {
        let paso = LapizTactil.pasoPantalla / max(0.05, zoom)
        let deLapiz = capaLapiz.lienzoLapiz
        let puntos = LapizTactil.puntos(de: t, paso: paso).map { lienzo.convert($0, from: deLapiz) }
        guard !puntos.isEmpty else { return }
        alTrazo(puntos)
    }

    @available(iOS 17.5, *)
    func pencilInteraction(_ interaction: UIPencilInteraction, didReceiveSqueeze squeeze: UIPencilInteraction.Squeeze) {
        guard squeeze.phase == .ended else { return }
        alApretarLapiz(UIPencilInteraction.preferredSqueezeAction, squeeze.hoverPose?.location)
    }

    @available(iOS 17.5, *)
    func pencilInteraction(_ interaction: UIPencilInteraction, didReceiveTap tap: UIPencilInteraction.Tap) {
        alDobleToqueLapiz(UIPencilInteraction.preferredTapAction, tap.hoverPose?.location)
    }

    /// El Pencil encima de la pantalla sin tocarla (con el ratón o el trackpad, zOffset es 0: nada): con el lápiz, y si en
    /// Ajustes › Apple Pencil está la previsualización de la herramienta, un círculo del color y el grosor del lápiz donde
    /// caería la punta
    @objc private func lapizEncima(_ g: UIHoverGestureRecognizer) {
        var quiere = false
        if #available(iOS 17.5, *) { quiere = UIPencilInteraction.prefersHoverToolPreview }
        guard VistaLecturaTactil.sombraPropia, quiere, conLapiz, g.state == .began || g.state == .changed, g.zOffset > 0,
              let s = sombraDe() else {
            quitarSombra()
            return
        }
        let d = max(3, s.grosor * zoom)
        let c = g.location(in: self)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        sombra.path = UIBezierPath(ovalIn: CGRect(x: c.x - d / 2, y: c.y - d / 2, width: d, height: d)).cgPath
        sombra.fillColor = s.color.withAlphaComponent(0.5).cgColor
        sombra.strokeColor = UIColor.white.withAlphaComponent(0.8).cgColor
        sombra.isHidden = false
        CATransaction.commit()
    }

    private func quitarSombra() {
        guard !sombra.isHidden else { return }
        sombra.isHidden = true
    }

    /// El cuadro de texto que se escribe, encima de la página (debajo de la paleta y de los avisos)
    func ponerEditor(_ e: EditorTextoTactil) {
        quitarEditor()
        editor = e
        insertSubview(e, belowSubview: paleta)
    }

    /// Fuera el cuadro de texto que se escribía (y el teclado)
    func quitarEditor() {
        guard let e = editor else { return }
        editor = nil
        if e.campo.isFirstResponder { e.campo.resignFirstResponder() }
        e.removeFromSuperview()
    }

    @objc private func pincelado(_ g: UIPanGestureRecognizer) {
        let c = g.location(in: lienzo)
        let d = g.translation(in: lienzo)
        alPincel(g.state, CGPoint(x: c.x - d.x, y: c.y - d.y), c, g.location(in: self))
    }

    @objc private func arrastradaMarca(_ g: UIPanGestureRecognizer) {
        let c = g.location(in: lienzo)
        let d = g.translation(in: lienzo)
        alMover(g.state, CGPoint(x: c.x - d.x, y: c.y - d.y), c, g.location(in: self))
    }

    /// Qué gesto empieza: mover, solo si el dedo empezó en lo elegido (y no se está escribiendo); mantener pulsado, no ahí; el
    /// pincel, solo con su herramienta. Los demás, como siempre
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer === moverMarca, let g = gestureRecognizer as? UIPanGestureRecognizer {
            guard lienzo.disposicion.paginas > 0, editor == nil else { return false }
            let c = g.location(in: lienzo)
            let d = g.translation(in: lienzo)
            return puedeMover(CGPoint(x: c.x - d.x, y: c.y - d.y))
        }
        if gestureRecognizer === mantenerPulsado {
            return !puedeMover(gestureRecognizer.location(in: lienzo))
        }
        if gestureRecognizer === pincel {
            return conPincel && lienzo.disposicion.paginas > 0
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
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
        quitarEditor()                      // 0.60.1
        paleta.isHidden = d.paginas == 0    // 0.60.1: la paleta, solo con un documento
        lienzo.ponerMovida(nil, en: .zero)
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
        lienzo.zoom = zoom
        lienzo.escalaTrazos = pixelesPorPunto       // 0.61
        lienzo.actualizar(visible: zonaVisible, escala: pixelesPorPunto)
        colocarLapiz()                              // 0.61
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

    /// Abajo: a la derecha, la página que se lee; a la izquierda, desde la 0.59, el botón «Volver a la página N»; en el medio,
    /// desde la 0.60, el aviso
    private func colocarAbajo() {
        let abajo = safeAreaInsets.bottom
        if aviso.text != nil {
            let maximo = max(160, min(520, bounds.width - 220))
            let t = aviso.sizeThatFits(CGSize(width: maximo - 28, height: 80))
            let w = min(maximo, ceil(t.width) + 28)
            let h = ceil(t.height) + 14
            aviso.frame = CGRect(x: Encaje.alPixel((bounds.width - w) / 2, escalaPantalla), y: bounds.height - abajo - h - 16,
                                 width: w, height: h)
        }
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

    // MARK: - 0.60: el aviso

    /// Un aviso corto abajo en el medio, que se va solo a los `segundos` (otro aviso lo cambia)
    func decir(_ texto: String, segundos: TimeInterval = 2.5) {
        pedidoAviso?.cancel()
        aviso.text = texto
        bringSubviewToFront(aviso)
        colocarAbajo()
        UIView.animate(withDuration: 0.15) { self.aviso.alpha = 1 }
        let trabajo = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            UIView.animate(withDuration: 0.3, animations: { self.aviso.alpha = 0 }, completion: { hecho in
                if hecho && self.aviso.alpha == 0 { self.aviso.text = nil }
            })
        }
        pedidoAviso = trabajo
        DispatchQueue.main.asyncAfter(deadline: .now() + segundos, execute: trabajo)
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

    /// El menú de edición del sistema, con lo que diga `opcionesMenu`, señalando `objetivo` (lo seleccionado o la marca
    /// elegida que se ve, en las medidas de esta vista)
    func mostrarMenu(objetivo: CGRect) {
        guard let m = menuEdicion, !isHidden else { return }
        let dentro = objetivo.intersection(bounds)
        objetivoMenu = (dentro.isNull || dentro.isEmpty) ? objetivo : dentro
        let punto = CGPoint(x: objetivoMenu.midX, y: objetivoMenu.minY)
        idMenu = UUID().uuidString
        m.presentEditMenu(with: UIEditMenuConfiguration(identifier: idMenu as NSString, sourcePoint: punto))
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
        let opciones = opcionesMenu()
        guard !opciones.isEmpty else { return nil }
        return UIMenu(title: "", children: opciones.map { elemento($0) })
    }

    /// 0.60: una opción del menú como la pinta UIKit: con hijos, un submenú; si no, una acción (marcada, destructiva)
    private func elemento(_ o: OpcionMenuTactil) -> UIMenuElement {
        var imagen: UIImage? = nil
        if let nombre = o.icono {
            imagen = UIImage(systemName: nombre)
            if let hex = o.colorIcono { imagen = imagen?.withTintColor(MarcasTactil.color(hex), renderingMode: .alwaysOriginal) }
        }
        if !o.hijos.isEmpty {
            return UIMenu(title: o.titulo, image: imagen, children: o.hijos.map { elemento($0) })
        }
        let accion = o.accion
        return UIAction(title: o.titulo, image: imagen, attributes: o.destructiva ? [.destructive] : [],
                        state: o.marcada ? .on : .off) { [weak self] _ in
            self?.menuPuesto = false
            if let a = accion { self?.alElegirOpcion(a) }
        }
    }

    /// 0.60: el sistema lo cierra solo (un toque fuera, una opción elegida): ya no está puesto, así que el próximo toque en lo
    /// seleccionado o en la marca elegida lo saca otra vez en vez de intentar quitarlo
    func editMenuInteraction(_ interaction: UIEditMenuInteraction, willDismissMenuFor configuration: UIEditMenuConfiguration,
                             animator: UIEditMenuInteractionAnimating) {
        if (configuration.identifier as? String) == idMenu { menuPuesto = false }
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
