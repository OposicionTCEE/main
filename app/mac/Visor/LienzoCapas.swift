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
// lo mismo (needsDisplay al llegar una imagen o acabar un pellizco); VistaLectura la avisa al desplazar (`actualizar`). Lo
// que aún no hace (0.38): los trozos del zoom alto (se ve la página entera estirada) y lo hallado al buscar. De prueba: se
// elige en Ajustes › Mesa › Lienzo; el de ahora queda de reserva hasta F5. No depende de TCEE.swift (I2).

import AppKit

/// Una página del lienzo por capas: su capa enseña la imagen (estirada o encogida por la tarjeta gráfica al tamaño de la
/// vista) sobre papel blanco, con un borde gris fino
final class VistaPagina: NSView {
    /// La imagen que enseña; nil: la página en blanco
    var imagen: CGImage? {
        didSet { if imagen !== oldValue { needsDisplay = true } }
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
    override var isOpaque: Bool { true }

    /// Lo que se pulsa o se suelta encima es del lienzo, como en el de ahora
    override func hitTest(_ punto: NSPoint) -> NSView? { nil }

    override func updateLayer() {
        guard let capa = layer else { return }
        capa.backgroundColor = NSColor.white.cgColor
        capa.borderColor = VistaPagina.colorBorde
        capa.borderWidth = 0.75
        capa.contentsGravity = .resize
        capa.minificationFilter = .linear
        capa.magnificationFilter = .linear
        capa.contents = imagen
    }

    /// Fuera del lienzo: sin imagen, también en la capa (que la suelte ya, sin esperar a otro repintado)
    func vaciar() {
        imagen = nil
        layer?.contents = nil
    }
}

final class LienzoCapas: LienzoLectura {
    private var vistas: [Int: VistaPagina] = [:]
    private var reserva: [VistaPagina] = []
    private var enBlanco = Set<Int>()
    private var pendiente = false
    /// Cuántas vistas de página vacías se guardan para volver a usarlas
    static let reservaMaxima = 24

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
            } else if sitio.intersects(visible), !enBlanco.contains(p) {
                // cada vez que una página se ve en blanco (no en cada puesta al día mientras sigue así)
                enBlanco.insert(p)
                alPintarEnBlanco()
            }
        }
    }

    private func tomar() -> VistaPagina {
        let v = reserva.popLast() ?? VistaPagina(frame: .zero)
        addSubview(v)
        return v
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
        enBlanco.removeAll()
    }

    /// Para la prueba fija y el registro: cuántas vistas de página hay ahora y cuántas con imagen
    var cuentaVistas: (vistas: Int, conImagen: Int) {
        return (vistas.count, vistas.values.filter { $0.imagen != nil }.count)
    }
}
