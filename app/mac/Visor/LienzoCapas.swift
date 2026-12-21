// Visor propio · Lienzo por capas (0.37; main/VISOR.md §1, «Lienzo por capas antes de F3», y §9, «Lienzo por capas»).
//
// El lienzo de ahora (LienzoLectura, en Lectura.swift) pinta todas las páginas en un solo lienzo con el procesador: AppKit
// guarda lo pintado sin que podamos soltarlo (hasta 270 MB retenidos bajando deprisa en la pantalla Retina) y, mientras se
// pellizca, vuelve a pintar el lienzo entero a cada paso (parones de 0,1–0,2 s; VISOR.md §9, «Resultado de la 0.36.2»).
// Aquí cada página que se ve (y media pantalla más arriba y abajo) es una vista suya, VistaPagina, con la imagen de la
// página como contenido de su capa: el zoom lo hace la tarjeta gráfica (la capa se escala, no se repinta) y, cuando la
// página sale, su vista se vacía y la imagen se suelta en el acto.
//
// Las vistas de página son vistas de AppKit (no capas sueltas): AppKit las coloca en las coordenadas del lienzo (volteado:
// la página 1 arriba) y su capa enseña la imagen derecha, sin depender de cómo voltea Core Animation las capas que se añaden
// a mano. Cada página cae en píxeles enteros de la pantalla (I12) con Encaje.sitio, como en el lienzo de ahora.
//
// Es una subclase de LienzoLectura: MesaLectura le pone lo mismo (imagenDe, alMedir, alPintar, alPintarEnBlanco) y le pide
// lo mismo (needsDisplay al llegar una imagen o acabar un pellizco); VistaLectura la avisa al desplazar (`actualizar`).
// Desde la 0.38, también los trozos del zoom alto (vistas como las de página, sin papel ni borde, encima de su página y
// píxel a píxel, como en el lienzo de ahora) y lo hallado al buscar (VistaHallazgo: un recuadro de color transparente por
// hallazgo, encima de todo). El lienzo de ahora multiplica el color con la página (la letra sigue negra); aquí no: con un
// filtro de Core Image en una capa, AppKit dejaría de dibujar la ventana en el servidor de ventanas y la dibujaría dentro
// de la app (documentación de NSView.layerUsesCoreImageFilters), justo lo que este lienzo quiere evitar. De prueba: se
// elige en Ajustes › Mesa › Lienzo; el de ahora queda de reserva hasta F5. No depende de TCEE.swift (I2).
// Desde la 0.40 (F3), lo seleccionado: una VistaSeleccion por recuadro (el color de acento del Mac, transparente, como lo
// hallado), encima de todo; mientras se arrastra, MesaLectura avisa con `seleccionCambiada` y solo se ponen al día esas.
// Desde la 0.43.2, si el motor dibujó la imagen en una IOSurface, la capa enseña la superficie tal cual
// (`VistaPagina.contenido`): Core Animation ya no copia cada página nítida en el hilo principal al enseñarla.

import AppKit

/// Una página del lienzo por capas: su capa enseña la imagen (estirada o encogida por la tarjeta gráfica al tamaño de la
/// vista) sobre papel blanco, con un borde gris fino. Desde la 0.38, también un trozo del zoom alto (`esTrozo`: sin papel ni
/// borde, encima de su página)
final class VistaPagina: NSView {
    /// La imagen que enseña; nil: la página en blanco
    var imagen: CGImage? {
        didSet { if imagen !== oldValue { needsDisplay = true } }
    }
    /// 0.38: un trozo, no una página
    var esTrozo = false {
        didSet { if esTrozo != oldValue { needsDisplay = true } }
    }
    static let colorBorde = NSColor(calibratedWhite: 0, alpha: 0.14).cgColor

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override var wantsUpdateLayer: Bool { true }
    override var isOpaque: Bool { !esTrozo }

    /// Lo que se pulsa o se suelta encima es del lienzo, como en el de ahora
    override func hitTest(_ punto: NSPoint) -> NSView? { nil }

    override func updateLayer() {
        guard let capa = layer else { return }
        capa.backgroundColor = esTrozo ? nil : NSColor.white.cgColor
        capa.borderColor = VistaPagina.colorBorde
        capa.borderWidth = esTrozo ? 0 : 0.75
        capa.contentsGravity = .resize
        capa.minificationFilter = .linear
        capa.magnificationFilter = .linear
        capa.contents = VistaPagina.contenido(para: imagen)        // 0.43.2
    }

    /// 0.43.2: lo que se da a la capa: la IOSurface en la que el motor dibujó la imagen (`Superficies`), que el servidor de
    /// ventanas lee tal cual, o, si no la hay (las versiones pequeñas, las fotos de R3, las del disco), la imagen. Con la
    /// imagen, Core Animation la copiaba en el hilo principal al enseñarla (VISOR.md §9). Sin estado, para probarlo.
    static func contenido(para imagen: CGImage?) -> Any? {
        guard let i = imagen else { return nil }
        if let s = Superficies.de(i) { return s }
        return i
    }

    /// Fuera del lienzo: sin imagen, también en la capa (que la suelte ya, sin esperar a otro repintado)
    func vaciar() {
        imagen = nil
        layer?.contents = nil
    }
}

/// 0.38: un hallazgo de la búsqueda, encima de su página y de sus trozos: solo un color de fondo transparente en su capa
/// (el del rotulador; el del hallazgo actual, naranja). Sin imagen: no gasta memoria y lo dibuja el servidor de ventanas.
final class VistaHallazgo: NSView {
    /// Lo que deja ver de lo de debajo: la letra se lee, algo tintada (el lienzo de ahora multiplica: VistaHallazgo no)
    static let opacidad: CGFloat = 0.4
    var actual = false {
        didSet { if actual != oldValue { needsDisplay = true } }
    }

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

    override func updateLayer() {
        let color = actual ? LienzoLectura.colorHallazgoActual : LienzoLectura.colorHallazgo
        layer?.backgroundColor = color.copy(alpha: VistaHallazgo.opacidad) ?? color
    }
}

/// 0.40: un recuadro de lo seleccionado, encima de todo: el color de acento del Mac (el de las selecciones), transparente.
/// Como VistaHallazgo, sin imagen ni filtros: lo dibuja el servidor de ventanas. Con el azul, el papel queda como el de una
/// selección de Vista Previa y la letra, casi negra (un azul oscuro).
final class VistaSeleccion: NSView {
    static let opacidad: CGFloat = 0.3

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

    override func updateLayer() {
        layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(VistaSeleccion.opacidad).cgColor
    }
}

/// 0.40: qué recuadro de lo seleccionado enseña una vista de selección: su página y su número en ella
struct ClaveSeleccion: Hashable {
    let pagina: Int
    let indice: Int
}

/// 0.38: qué hallazgo enseña una vista de hallazgo: su página y su número en ella
struct ClaveHallazgo: Hashable {
    let pagina: Int
    let indice: Int
}

/// 0.38: qué trozo de qué página enseña una vista de trozo (a la escala de la página en píxeles: `ancho`)
struct ClaveVistaTrozo: Hashable {
    let pagina: Int
    let ancho: Int
    let x: Int
    let y: Int
}

final class LienzoCapas: LienzoLectura {
    private var vistas: [Int: VistaPagina] = [:]
    private var vistasTrozos: [ClaveVistaTrozo: VistaPagina] = [:]     // 0.38
    private var vistasHallazgos: [ClaveHallazgo: VistaHallazgo] = [:]  // 0.38
    private var vistasSeleccion: [ClaveSeleccion: VistaSeleccion] = [:]    // 0.40
    private var vistasContorno: [ClaveSeleccion: VistaContorno] = [:]      // 0.48: el de la marca elegida (una por página)
    private var vistasSenal: [ClaveSeleccion: VistaSenal] = [:]            // 0.48: las señales de comentario
    private var vistasAsa: [ClaveSeleccion: VistaAsa] = [:]                // 0.51: el asa del ancho del cuadro elegido
    private var reserva: [VistaPagina] = []
    private var reservaHallazgos: [VistaHallazgo] = []
    private var reservaSeleccion: [VistaSeleccion] = []
    private var enBlanco = Set<Int>()
    private var pendiente = false
    /// Cuántas vistas de página vacías se guardan para volver a usarlas
    static let reservaMaxima = 24
    /// 0.38: y cuántas de hallazgo
    static let reservaHallazgosMaxima = 64
    /// 0.40: y cuántas de selección (una página entera seleccionada son unos 50 renglones)
    static let reservaSeleccionMaxima = 160

    /// 0.38: dónde va un trozo en el lienzo: `sitioPagina`, el sitio de la página entera a la escala de los trozos (`ancho`
    /// píxeles de ancho); `r`, el trozo en píxeles de esa página entera, desde su esquina de arriba a la izquierda (el lienzo
    /// está volteado). Como en el lienzo de ahora. Sin estado, para probarlo.
    static func sitioTrozo(_ sitioPagina: CGRect, ancho: Int, _ r: CGRect) -> CGRect {
        let porPixel = sitioPagina.width / CGFloat(max(1, ancho))
        return CGRect(x: sitioPagina.minX + r.minX * porPixel, y: sitioPagina.minY + r.minY * porPixel,
                      width: r.width * porPixel, height: r.height * porPixel)
    }

    /// 0.38: dónde va un hallazgo en el lienzo: `r`, en puntos desde la esquina de arriba a la izquierda de la página de
    /// marco `marco` (sin encajar, como en el lienzo de ahora). Sin estado, para probarlo.
    static func sitioHallazgo(_ marco: CGRect, _ r: CGRect) -> CGRect {
        return CGRect(x: marco.minX + r.minX, y: marco.minY + r.minY, width: r.width, height: r.height)
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override var wantsUpdateLayer: Bool { true }

    /// Las páginas no se pintan: son vistas (VistaPagina)
    override func draw(_ zona: NSRect) {}

    /// Lo pide MesaLectura con needsDisplay (al llegar una imagen, al acabar un pellizco, al cambiar de documento). Las vistas
    /// de página no se añaden ni se quitan mientras AppKit pinta: en la vuelta siguiente del bucle, una sola vez aunque se
    /// pida muchas
    override func updateLayer() {
        guard !pendiente else { return }
        pendiente = true
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.pendiente = false
            self.actualizar()
        }
    }

    /// Otro documento (o ninguno): fuera las vistas de antes
    override var disposicion: DisposicionPaginas {
        didSet { quitarTodas() }
    }

    /// Las páginas con vista: las que tocan lo que se ve y media pantalla más arriba y abajo. Sin estado, para probarlo.
    static func zona(visible: CGRect) -> CGRect {
        return visible.insetBy(dx: 0, dy: -visible.height / 2)
    }

    /// Pone al día las vistas de página: quita las que ya no tocan la zona, añade las que faltan, coloca cada una en su
    /// sitio con la escala de ahora y le da la mejor imagen que haya (imagenDe). Lo llama VistaLectura al desplazar o hacer
    /// zoom y, en la vuelta siguiente, cuando AppKit pide repintar (updateLayer). Barato: solo cambia lo que cambió.
    func actualizar() {
        let inicio = Medidas.ahora()
        defer { alPintar(Medidas.ahora() - inicio) }
        let visible = visibleRect
        guard visible.width > 0, visible.height > 0, !disposicion.marcos.isEmpty else {
            quitarTodas()
            return
        }
        let paginas = disposicion.paginas(en: LienzoCapas.zona(visible: visible))
        let quedan = Set(paginas)
        for (p, v) in vistas where !quedan.contains(p) { soltar(p, v) }
        defer {
            ponerSeleccion(en: paginas)             // 0.40: lo seleccionado, encima de todo
            ponerAdornos(en: paginas)               // 0.48: y, encima, los adornos de las marcas
        }
        var trozosQueridos = Set<ClaveVistaTrozo>()        // 0.38
        var hallazgosQueridos = Set<ClaveHallazgo>()
        let pantalla = window?.backingScaleFactor ?? 2
        let escala = (enclosingScrollView?.magnification ?? 1) * pantalla
        for p in paginas {
            let v: VistaPagina
            if let ya = vistas[p] {
                v = ya
            } else {
                v = tomar()
                vistas[p] = v
            }
            let img = imagenDe(p)
            let tam = img.map { CGSize(width: $0.width, height: $0.height) }
            let trozos = trozosDe(p)                        // 0.38
            // I12: la página empieza en un píxel entero y, con la imagen de esta escala, mide lo que la imagen
            let (sitio, exacta) = Encaje.sitio(disposicion.marco(p), escala: escala, imagen: tam)
            if v.frame != sitio { v.frame = sitio }
            let nueva = img !== v.imagen
            v.imagen = img
            if let i = img {
                enBlanco.remove(p)
                if nueva {
                    let encogida = !exacta && (CGFloat(i.width) > sitio.width * escala * 1.01)
                    alMedir(MedidaNitidez(pantalla: pantalla, escala: escala, escalaCTM: 1, esperada: escala, exacta: exacta,
                                          desvioAntes: 0, desvioPagina: 0, desvioLienzo: 0, ancho: i.width, alto: i.height,
                                          encogida: encogida, usados: 0))
                }
            } else if sitio.intersects(visible), !enBlanco.contains(p), trozos == nil {
                // cada vez que una página se ve en blanco (no en cada puesta al día mientras sigue así)
                enBlanco.insert(p)
                alPintarEnBlanco()
            }
            // 0.38: los trozos, encima de su página, solo si caen píxel a píxel con la escala de ahora (durante un pellizco
            // no: se ve la página entera estirada), como en el lienzo de ahora
            if let tz = trozos {
                let (sitioTrozos, exactos) = Encaje.sitio(disposicion.marco(p), escala: escala,
                                                          imagen: CGSize(width: tz.ancho, height: tz.alto))
                if exactos {
                    for (imagenTrozo, r) in tz.trozos {
                        let k = ClaveVistaTrozo(pagina: p, ancho: tz.ancho, x: Int(r.minX), y: Int(r.minY))
                        trozosQueridos.insert(k)
                        let t: VistaPagina
                        if let ya = vistasTrozos[k] {
                            t = ya
                        } else {
                            t = tomarTrozo(encimaDe: v)
                            vistasTrozos[k] = t
                        }
                        let u = LienzoCapas.sitioTrozo(sitioTrozos, ancho: tz.ancho, r)
                        if t.frame != u { t.frame = u }
                        t.imagen = imagenTrozo
                    }
                }
            }
            // 0.38: lo hallado, encima de todo (las vistas nuevas de trozo van justo encima de su página: debajo de estas)
            let hallados = hallazgosDe(p)
            if !hallados.isEmpty {
                let m = disposicion.marco(p)
                for (i, (r, esActual)) in hallados.enumerated() {
                    let k = ClaveHallazgo(pagina: p, indice: i)
                    hallazgosQueridos.insert(k)
                    let h: VistaHallazgo
                    if let ya = vistasHallazgos[k] {
                        h = ya
                    } else {
                        h = reservaHallazgos.popLast() ?? VistaHallazgo(frame: .zero)
                        addSubview(h)
                        vistasHallazgos[k] = h
                    }
                    let u = LienzoCapas.sitioHallazgo(m, r)
                    if h.frame != u { h.frame = u }
                    h.actual = esActual
                }
            }
        }
        for (k, t) in vistasTrozos where !trozosQueridos.contains(k) { soltarTrozo(k, t) }
        for (k, h) in vistasHallazgos where !hallazgosQueridos.contains(k) { soltarHallazgo(k, h) }
    }

    /// 0.40: lo seleccionado cambió (al arrastrar): solo las vistas de selección de las páginas de la zona, sin tocar las de
    /// página
    override func seleccionCambiada(_ paginas: Set<Int>) {
        let visible = visibleRect
        guard visible.width > 0, visible.height > 0, !disposicion.marcos.isEmpty else { return }
        ponerSeleccion(en: disposicion.paginas(en: LienzoCapas.zona(visible: visible)))
    }

    /// 0.40: una vista por recuadro seleccionado de las páginas de la zona (`seleccionDe`), encima de todo; fuera las demás
    private func ponerSeleccion(en paginas: [Int]) {
        var queridas = Set<ClaveSeleccion>()
        for p in paginas {
            let recuadros = seleccionDe(p)
            if recuadros.isEmpty { continue }
            let m = disposicion.marco(p)
            for (i, r) in recuadros.enumerated() {
                let k = ClaveSeleccion(pagina: p, indice: i)
                queridas.insert(k)
                let v: VistaSeleccion
                if let ya = vistasSeleccion[k] {
                    v = ya
                } else {
                    v = reservaSeleccion.popLast() ?? VistaSeleccion(frame: .zero)
                    addSubview(v)
                    vistasSeleccion[k] = v
                }
                let u = LienzoCapas.sitioHallazgo(m, r)
                if v.frame != u { v.frame = u }
            }
        }
        for (k, v) in vistasSeleccion where !queridas.contains(k) { soltarSeleccion(k, v) }
    }

    /// 0.48: los adornos de las marcas cambiaron (nil: en todas las páginas): solo sus vistas, sin tocar las de página
    override func adornosCambiados(_ paginas: Set<Int>?) {
        let visible = visibleRect
        guard visible.width > 0, visible.height > 0, !disposicion.marcos.isEmpty else { return }
        ponerAdornos(en: disposicion.paginas(en: LienzoCapas.zona(visible: visible)))
    }

    /// 0.48: una vista por adorno de las marcas de las páginas de la zona (`adornosDe`), encima de todo: el contorno de la
    /// marca elegida (VistaContorno) y las señales de comentario (VistaSenal); desde la 0.51, también el contorno fino de la
    /// nota o el cuadro de texto que tiene el ratón encima (VistaContorno, fino) y el asa del ancho del cuadro elegido
    /// (VistaAsa); fuera las demás. Son pocas: sin reserva
    private func ponerAdornos(en paginas: [Int]) {
        var contornos = Set<ClaveSeleccion>()
        var senales = Set<ClaveSeleccion>()
        var asas = Set<ClaveSeleccion>()
        for p in paginas {
            let adornos = adornosDe(p)
            if adornos.isEmpty { continue }
            let m = disposicion.marco(p)
            for (i, a) in adornos.enumerated() {
                let k = ClaveSeleccion(pagina: p, indice: i)
                let u = LienzoCapas.sitioHallazgo(m, a.caja)
                switch a.clase {
                case .contorno, .sobre:
                    contornos.insert(k)
                    let v: VistaContorno
                    if let ya = vistasContorno[k] {
                        v = ya
                    } else {
                        v = VistaContorno(frame: .zero)
                        addSubview(v)
                        vistasContorno[k] = v
                    }
                    if v.frame != u { v.frame = u }
                    v.fino = a.clase == .sobre
                case .asa:
                    asas.insert(k)
                    let v: VistaAsa
                    if let ya = vistasAsa[k] {
                        v = ya
                    } else {
                        v = VistaAsa(frame: .zero)
                        addSubview(v)
                        vistasAsa[k] = v
                    }
                    if v.frame != u { v.frame = u }
                case .senal(let hex):
                    senales.insert(k)
                    let v: VistaSenal
                    if let ya = vistasSenal[k] {
                        v = ya
                    } else {
                        v = VistaSenal(frame: .zero)
                        addSubview(v)
                        vistasSenal[k] = v
                    }
                    if v.frame != u { v.frame = u }
                    v.hex = hex
                }
            }
        }
        for (k, v) in vistasContorno where !contornos.contains(k) {
            v.removeFromSuperview()
            vistasContorno[k] = nil
        }
        for (k, v) in vistasSenal where !senales.contains(k) {
            v.removeFromSuperview()
            vistasSenal[k] = nil
        }
        for (k, v) in vistasAsa where !asas.contains(k) {
            v.removeFromSuperview()
            vistasAsa[k] = nil
        }
        // el asa, encima del contorno de su cuadro
        for v in vistasAsa.values where subviews.last !== v { addSubview(v, positioned: .above, relativeTo: nil) }
    }

    private func soltarSeleccion(_ k: ClaveSeleccion, _ v: VistaSeleccion) {
        v.removeFromSuperview()
        vistasSeleccion[k] = nil
        if reservaSeleccion.count < LienzoCapas.reservaSeleccionMaxima { reservaSeleccion.append(v) }
    }

    private func tomar() -> VistaPagina {
        let v = reserva.popLast() ?? VistaPagina(frame: .zero)
        v.esTrozo = false
        addSubview(v)
        return v
    }

    /// 0.38: una vista para un trozo, justo encima de la de su página (debajo de lo hallado)
    private func tomarTrozo(encimaDe pagina: VistaPagina) -> VistaPagina {
        let t = reserva.popLast() ?? VistaPagina(frame: .zero)
        t.esTrozo = true
        addSubview(t, positioned: .above, relativeTo: pagina)
        return t
    }

    private func soltarTrozo(_ k: ClaveVistaTrozo, _ t: VistaPagina) {
        t.vaciar()
        t.removeFromSuperview()
        vistasTrozos[k] = nil
        if reserva.count < LienzoCapas.reservaMaxima { reserva.append(t) }
    }

    private func soltarHallazgo(_ k: ClaveHallazgo, _ h: VistaHallazgo) {
        h.removeFromSuperview()
        vistasHallazgos[k] = nil
        if reservaHallazgos.count < LienzoCapas.reservaHallazgosMaxima { reservaHallazgos.append(h) }
    }

    private func soltar(_ p: Int, _ v: VistaPagina) {
        v.vaciar()
        v.removeFromSuperview()
        vistas[p] = nil
        enBlanco.remove(p)
        if reserva.count < LienzoCapas.reservaMaxima { reserva.append(v) }
    }

    private func quitarTodas() {
        for (p, v) in vistas { soltar(p, v) }
        for (k, t) in vistasTrozos { soltarTrozo(k, t) }       // 0.38
        for (k, h) in vistasHallazgos { soltarHallazgo(k, h) }
        for (k, v) in vistasSeleccion { soltarSeleccion(k, v) }      // 0.40
        for v in vistasContorno.values { v.removeFromSuperview() }  // 0.48
        for v in vistasSenal.values { v.removeFromSuperview() }
        for v in vistasAsa.values { v.removeFromSuperview() }       // 0.51
        vistasContorno = [:]
        vistasSenal = [:]
        vistasAsa = [:]
        enBlanco.removeAll()
    }

    /// Para la prueba fija y el registro: cuántas vistas de página hay ahora y cuántas con imagen; desde la 0.38, también las
    /// de trozo y las de lo hallado
    var cuentaVistas: (vistas: Int, conImagen: Int, trozos: Int, hallazgos: Int) {
        return (vistas.count, vistas.values.filter { $0.imagen != nil }.count, vistasTrozos.count, vistasHallazgos.count)
    }
}
