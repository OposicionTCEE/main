// La app del iPad (0.61, F6; main/VISOR.md §13) · Escribir a mano con el Apple Pencil.
//
// Con la herramienta Lápiz de la paleta, se escribe con el Pencil encima de la página (PencilKit: un PKCanvasView dentro del
// lienzo, sobre las páginas que se ven, que el zoom de la lectura escala con ellas); los dedos siguen desplazando y ampliando.
// Cada trazo, al levantar la punta, pasa a ser parte de una marca «trazo» de la Mesa (una anotación Ink del PDF, que guarda
// guardar.c: VISOR.md §10b): sus puntos, en el espacio del PDF, con su grosor y su opacidad. Los trazos que se hacen seguidos
// (menos de 2 s entre uno y otro) en la misma página, con el mismo color y grosor, van en la misma marca, como en Acrobat;
// cada trazo es un paso del historial («Escribir a mano»). Una marca «trazo» no lleva sus puntos (MarcaPDF no los tiene):
// lleva en su texto la versión de sus trazos, una clave de la pestaña que no cambia nunca (cada trazo más, otra versión), y
// así el diario, el historial y las comparaciones de siempre valen tal cual. La Mesa pinta lo escrito encima de la página
// (CapaTrazosTactil, de grosor fijo y con las puntas redondas, como lo pinta MuPDF al guardarlo), también lo guardado en esta
// sesión: la imagen de la página que ya se veía es de antes de guardar; al abrir otra vez el PDF, lo pinta PDFium.
// En el simulador no hay Pencil: allí escribe el ratón (y la página se desplaza con dos dedos del trackpad).
// Desde la 0.61 también el Pencil Pro: apretarlo saca la paleta junto a la punta (UIPencilInteraction, didReceiveSqueeze, con
// su hoverPose) y el doble toque pasa del Lápiz a la herramienta de antes y vuelta, según lo que diga Ajustes › Apple Pencil;
// al acercar la punta sin tocar, la sombra de la punta: un círculo del color y el grosor del lápiz (UIHoverGestureRecognizer,
// solo con el Pencil, y si en Ajustes está la previsualización de la herramienta).

import UIKit
import PencilKit

/// Lo escrito a mano de una marca «trazo»: cada trazo, sus puntos en el espacio del PDF; el grosor, en puntos del PDF; la
/// opacidad, de 0 a 1. Lo guarda la pestaña aparte de la marca (MarcaPDF no lleva puntos), por su versión (la del texto de la
/// marca: PestanaTactil.versionesTrazo)
struct TrazoTactil: Equatable {
    var trazos: [[CGPoint]]
    var grosor: CGFloat
    var opacidad: CGFloat
}

/// Un trazo para pintarlo (CapaTrazosTactil): su camino en la página vista, su color, su grosor y su opacidad
struct TrazoPintado {
    let camino: CGPath
    let color: UIColor
    let grosor: CGFloat
    let opacidad: CGFloat
}

enum LapizTactil {
    /// Los colores del lápiz: la tinta de la Mesa y las rayas de los subrayados (oscuros, para escribir)
    static let colores: [(id: String, titulo: String, hex: String)] = [
        ("negro", "Negro", ColorMarca.tinta), ("azul", "Azul", "#1971C2"), ("rojo", "Rojo", "#E03131"), ("verde", "Verde", "#2B8A3E"),
    ]
    /// Los grosores, en puntos del PDF
    static let grosores: [(id: String, titulo: String, puntos: CGFloat)] = [("fino", "Fino", 1.5), ("medio", "Medio", 2.5),
                                                                             ("grueso", "Grueso", 4)]
    static let claveColor = "TCEE.colorLapiz"
    static let claveGrosor = "TCEE.grosorLapiz"
    /// Lo que puede pasar entre dos trazos para que vayan en la misma marca
    static let juntosSi: TimeInterval = 2
    /// Lo más que lleva una marca (como revisar_trazos de guardar.c: 10 000 puntos en todos sus trazos)
    static let maximoPuntos = 10_000
    /// Cada cuánto se toma un punto de un trazo de PencilKit, en puntos de la pantalla (en los de la página, esto entre el
    /// zoom: con mucho zoom, la letra pequeña sigue redonda)
    static let pasoPantalla: CGFloat = 1.5
    private static var versiones = 0

    static func hex(color id: String) -> String { colores.first { $0.id == id }?.hex ?? ColorMarca.tinta }
    static func grosor(_ id: String) -> CGFloat { grosores.first { $0.id == id }?.puntos ?? 2.5 }
    static func colorRecordado(_ s: String?) -> String { colores.contains { $0.id == s } ? (s ?? "negro") : "negro" }
    static func grosorRecordado(_ s: String?) -> String { grosores.contains { $0.id == s } ? (s ?? "medio") : "medio" }

    /// Una versión nueva de unos trazos (la clave que lleva en su texto la marca «trazo»). Solo en el hilo principal
    static func nuevaVersion() -> String {
        versiones += 1
        return "trazo-\(versiones)"
    }

    /// Los puntos de un trazo de PencilKit en el lienzo del lápiz (con su transformación), uno cada `paso` puntos (los del
    /// lienzo: los de la página); como mucho `maximoPuntos`, saltando los que sobren
    static func puntos(de trazo: PKStroke, paso: CGFloat) -> [CGPoint] {
        var r: [CGPoint] = []
        for p in trazo.path.interpolatedPoints(by: .distance(max(0.05, paso))) {
            r.append(p.location.applying(trazo.transform))
        }
        if r.isEmpty, let p = trazo.path.first { r.append(p.location.applying(trazo.transform)) }
        return reducidos(r, a: maximoPuntos)
    }

    /// Como mucho `n` de unos puntos: uno de cada tantos, con el primero y el último
    static func reducidos(_ p: [CGPoint], a n: Int) -> [CGPoint] {
        guard p.count > n, n >= 2 else { return p }
        var r: [CGPoint] = []
        r.reserveCapacity(n)
        let k = Double(p.count - 1) / Double(n - 1)
        for i in 0..<n { r.append(p[min(p.count - 1, Int((Double(i) * k).rounded()))]) }
        return r
    }

    /// Lo escrito con un trazo más, si cabe (como mucho `maximoPuntos` en total); nil si no
    static func conOtro(_ t: TrazoTactil, _ puntos: [CGPoint]) -> TrazoTactil? {
        guard !puntos.isEmpty, cuantos(t) + puntos.count <= maximoPuntos else { return nil }
        var x = t
        x.trazos.append(puntos)
        return x
    }

    /// El recuadro que encierra unos trazos (con medio grosor de margen), en el espacio del PDF
    static func caja(_ t: TrazoTactil) -> CGRect {
        var r = CGRect.null
        for trazo in t.trazos {
            for p in trazo { r = r.union(CGRect(x: p.x, y: p.y, width: 0, height: 0)) }
        }
        guard !r.isNull else { return .zero }
        return r.insetBy(dx: -t.grosor / 2 - 0.5, dy: -t.grosor / 2 - 0.5)
    }

    /// Cuántos puntos lleva
    static func cuantos(_ t: TrazoTactil) -> Int { t.trazos.reduce(0) { $0 + $1.count } }

    /// Una marca «trazo» (clase Ink) de la página `p` con lo escrito: su recuadro, el que encierra sus trazos; su texto, la
    /// versión de sus trazos (`version`); su comentario, el de antes (`comentario`)
    static func marca(id: String, pagina p: Int, trazo t: TrazoTactil, hex: String, version: String,
                      comentario: String = "") -> MarcaPDF {
        return MarcaPDF(id: id, clase: "Ink", tipo: "trazo", lineas: [LineaMarca(pagina: p, caja: caja(t))], color: hex,
                        comentario: comentario, texto: version, autor: "", tamano: nil)
    }

    /// Los trazos de una marca para pintarlos en su página (con su geometría): su camino, del color de la marca
    static func pintado(_ t: TrazoTactil, hex: String, geometria g: GeometriaPagina) -> TrazoPintado {
        return TrazoPintado(camino: camino(t, geometria: g), color: MarcasTactil.color(hex), grosor: t.grosor,
                            opacidad: t.opacidad)
    }

    /// El camino de lo escrito en la página vista (con su geometría)
    static func camino(_ t: TrazoTactil, geometria g: GeometriaPagina) -> CGPath {
        let c = CGMutablePath()
        for trazo in t.trazos {
            guard let primero = trazo.first else { continue }
            c.move(to: g.aVista(primero))
            if trazo.count == 1 {
                c.addLine(to: g.aVista(primero))        // un punto: un punto redondo
            } else {
                for p in trazo.dropFirst() { c.addLine(to: g.aVista(p)) }
            }
        }
        return c
    }

    /// Lo que va al encargo de guardar de una marca «trazo» (guardar.c: «trazos», «grosor» y «opacidad»)
    static func paraGuardar(_ t: TrazoTactil) -> [String: Any] {
        return ["trazos": t.trazos.map { trazo in trazo.map { [Double($0.x), Double($0.y)] } }, "grosor": Double(t.grosor),
                "opacidad": Double(t.opacidad)]
    }
}

/// Donde se escribe con el Pencil: un PKCanvasView transparente dentro del lienzo, sobre las páginas que se ven, del que cada
/// trazo terminado se lleva MesaTactil (alTrazo) y se borra. Solo el Pencil escribe (en el simulador, también el ratón). Con
/// tinta de grosor fijo (monoline, desde iPadOS 17): como se verá guardado. PencilKit no apunta nada en el historial de la
/// pestaña: cada trazo es un paso de MesaTactil («Escribir a mano»); por eso esta vista no tiene historial (`undoManager`)
final class CapaLapiz: UIView, PKCanvasViewDelegate {
    let lienzoLapiz = PKCanvasView(frame: .zero)
    /// Un trazo terminado, en las medidas de esta vista
    var alTrazo: (PKStroke) -> Void = { _ in }
    private var vaciando = false
    private var usando = false
    /// Desde que empieza un trazo hasta que llega al dibujo (PencilKit puede avisar del final antes de meterlo): mientras, la
    /// capa no se mueve; si no llega (un trazo cancelado), se suelta sola al rato
    private var esperando = false
    private var vezEspera = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = nil
        isOpaque = false
        lienzoLapiz.backgroundColor = UIColor.clear
        lienzoLapiz.isOpaque = false
        lienzoLapiz.isScrollEnabled = false
        lienzoLapiz.contentInsetAdjustmentBehavior = .never     // sin márgenes seguros: sus puntos, los de esta vista
        lienzoLapiz.contentInset = .zero
        lienzoLapiz.scrollsToTop = false                        // tocar la barra de estado sube la lectura, no esto
        lienzoLapiz.overrideUserInterfaceStyle = .light      // los colores tal cual (PencilKit los cambia en el modo oscuro)
        #if targetEnvironment(simulator)
        lienzoLapiz.drawingPolicy = .anyInput
        #else
        lienzoLapiz.drawingPolicy = .pencilOnly
        #endif
        lienzoLapiz.delegate = self
        addSubview(lienzoLapiz)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if lienzoLapiz.frame != bounds { lienzoLapiz.frame = bounds }
    }

    /// Sin historial: lo que PencilKit apuntaría en el de la pestaña (la responde PantallaPrincipal) desharía su dibujo, no la
    /// marca
    override var undoManager: UndoManager? { nil }

    /// La herramienta: tinta de grosor fijo del color y el grosor del lápiz (en puntos de la página: el zoom la escala)
    func ponerTinta(_ color: UIColor, grosor: CGFloat) {
        lienzoLapiz.tool = PKInkingTool(.monoline, color: color, width: grosor)
    }

    /// Si se está escribiendo un trazo o aún no se lo ha llevado MesaTactil (entonces no se mueve: sus puntos son de aquí)
    var escribiendo: Bool { usando || esperando || !lienzoLapiz.drawing.strokes.isEmpty }

    func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
        usando = true
        esperando = true
        vezEspera += 1
    }

    func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView) {
        usando = false
        let vez = vezEspera
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self = self, self.vezEspera == vez, !self.usando else { return }
            self.esperando = false
        }
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        guard !vaciando else { return }
        let trazos = canvasView.drawing.strokes
        guard !trazos.isEmpty else { return }
        vaciando = true
        canvasView.drawing = PKDrawing()
        vaciando = false
        for t in trazos { alTrazo(t) }
        if !usando { esperando = false }
    }
}

/// Lo escrito sin guardar de una página, encima de ella: una capa de forma por trazo (CAShapeLayer: se pinta nítido con
/// cualquier zoom), de grosor fijo y con las puntas redondas, como lo pintará MuPDF al guardarlo
final class CapaTrazosTactil: UIView {
    private var clave = ""
    private var escalaPuesta: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = nil
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// Los trazos de la página (`hacer`), si han cambiado (`clave`: lo que los distingue), pintados a `escala` píxeles por
    /// punto de la página (la pantalla por el zoom: nítidos también ampliados); con la misma clave y otra escala, solo la
    /// escala
    func poner(clave nueva: String, escala: CGFloat, hacer: () -> [TrazoPintado]) {
        let e = max(1, min(32, escala))
        if nueva == clave {
            if abs(e - escalaPuesta) > 0.01 {
                escalaPuesta = e
                for c in layer.sublayers ?? [] { c.contentsScale = e }
            }
            return
        }
        clave = nueva
        escalaPuesta = e
        layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        for t in hacer() {
            let c = CAShapeLayer()
            c.path = t.camino
            c.strokeColor = t.color.cgColor
            c.fillColor = nil
            c.lineWidth = t.grosor
            c.lineCap = .round
            c.lineJoin = .round
            c.opacity = Float(t.opacidad)
            c.contentsScale = e
            layer.addSublayer(c)
        }
    }

    func vaciar() {
        clave = ""
        escalaPuesta = 0
        layer.sublayers?.forEach { $0.removeFromSuperlayer() }
    }
}
