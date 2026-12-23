// La app del iPad (0.58, F6; main/VISOR.md §13) · Las pestañas de documentos y lo que se pide al motor.
//
// Lo de MesaLectura en el Mac (MesaLectura.swift) que hace falta para leer: abrir, poner y cerrar pestañas, pedir las
// imágenes de lo que se ve y guardarlas en el cupo, con las mismas reglas (PedidosTactil, copia de las del Mac) y las de
// memoria de VISOR.md §9 que se aplican aquí:
// - R1: el cupo de 256 MiB (CupoImagenes, del núcleo), con lo que se ve protegido; mientras llega la buena, la versión pequeña
//   (400 px) y, con más zoom del que cabe en la página entera (ladoMaximo), trozos de 1024 px de lo que se ve (Trozos).
// - R2: reciclar el documento a las 100 páginas leídas (DocumentoPDFium.reciclarSiToca, tras cada imagen).
// - R3: la pestaña que lleva 60 s sin estar a la vista se vacía (VaciadoPestanas y FotoPestana, del núcleo): se cierra su
//   documento y se sueltan sus imágenes; al volver se ve su foto al instante y se reabre.
// - R4: los avisos de memoria de iPadOS (los mismos que en el Mac, y además el de UIKit, que cuenta como grave).
// - R5: abiertas en PDFium solo las páginas que se ven (mantenerAbiertas).
// - R6 y R7 (letras y texto para buscar) llegan con seleccionar y buscar (0.59); R8, las líneas «lectura» de RegistroTactil.
// La pestaña a la vista es la actual con la lectura en pantalla (no la lista de documentos). MesaTactil, su cupo y sus
// pestañas, solo en el hilo principal; cada documento, solo en la cola del motor (I9, I11): lo que llega del motor vuelve con
// DispatchQueue.main.async y lleva la `generacion` de su pestaña (lo de un documento ya cerrado no se usa). Lo de MesaLectura
// que no está aquí (miniaturas, búsqueda, selección, enlaces, marcas, libros en disco, recarga): en las versiones siguientes.

import UIKit

/// Un documento abierto en una pestaña del iPad (como Pestana de MesaLectura, con lo que usa la lectura)
final class PestanaTactil {
    let n: Int
    let url: URL
    /// solo se usa en la cola del motor (I9); nil: vaciada (R3) o reabriéndose
    var documento: DocumentoPDFium?
    var paginas: Int
    var disposicion: DisposicionPaginas
    var posicion: (pagina: Int, fraccion: CGFloat) = (1, 0)
    /// el centro a lo ancho de lo que se veía, en puntos del lienzo
    var centroX: CGFloat?
    /// 0: ajustar al ancho al ponerla
    var zoom: CGFloat = 0
    var pagina = 1
    // R3
    var huella: HuellaFichero?
    var generacion = 0
    var fotos: [Int: CGImage] = [:]
    var reabriendo = false
    var volviendoDesde: Double?
    /// ms (Medidas.ahora) desde que se abrió, hasta que se ven nítidas las páginas de la primera vez (para el registro)
    var abiertaDesde: Double?

    init(n: Int, url: URL, documento: DocumentoPDFium, paginas: Int, disposicion: DisposicionPaginas) {
        self.n = n
        self.url = url
        self.documento = documento
        self.paginas = paginas
        self.disposicion = disposicion
    }

    var titulo: String { url.deletingPathExtension().lastPathComponent }

    var bytesFotos: Int {
        var total = 0
        for f in fotos.values { total += FotoPestana.bytes(f) }
        return total
    }
}

final class MesaTactil {
    let vista: VistaLecturaTactil
    /// Cambió algo de las pestañas (una abierta o cerrada, otra a la vista): la barra se pone al día
    var alCambiar: () -> Void = {}
    /// Algo que contar al usuario (un PDF que no se pudo abrir): título y texto
    var alAvisar: (String, String) -> Void = { _, _ in }

    static let limiteCupo = 268_435_456     // R1: 256 MiB
    static let umbralReciclado = 100        // R2
    /// R3: 60 s, como en el Mac (VaciadoPestanas.esperaProduccion)
    static let esperaVaciar: TimeInterval = VaciadoPestanas.esperaProduccion
    let cupo = CupoImagenes<CGImage>(limite: MesaTactil.limiteCupo)

    private var pestanas: [Int: PestanaTactil] = [:]
    /// Las pestañas en el orden de la barra
    private(set) var orden: [Int] = []
    private(set) var actual: Int?
    /// Si la lectura está en pantalla (no la lista de documentos)
    private(set) var lecturaVisible = false
    private var aLaVista: Int?
    private var contador = 0
    private var enCamino: [ClaveImagen: Int] = [:]  // lo pedido al motor y aún no llegado, con la generación de su pestaña
    private var cola = ColaDibujos()
    // hacia dónde se va (1, bajando; −1, subiendo; 0, aún no se sabe) y el borde de arriba de lo que se veía
    private var direccion = 0
    private var ultimaArriba: CGFloat?
    private let vaciado = VaciadoPestanas(espera: MesaTactil.esperaVaciar)
    private var pedidoVaciar: DispatchWorkItem?
    private var horaVaciar: TimeInterval?
    private var fuenteAvisos: DispatchSourceMemoryPressure?
    private var observadorAviso: NSObjectProtocol?
    private let deseadas = ConjuntoConCerrojo<ClaveImagen>()
    private var abiertasPedidas: (doc: Int, paginas: Set<Int>)?
    private var pellizcando = false
    private var pedidoPellizco: DispatchWorkItem?
    /// Mientras se pone una pestaña (zoom y posición de golpe): los avisos de la vista no cuentan
    private var colocando = false
    /// Se puso una pestaña con la vista aún sin tamaño: ajustar al ancho cuando lo tenga
    private var ajustarPendiente = false
    /// Las rutas que se están abriendo (para no abrir dos veces la misma)
    private var abriendo = Set<String>()

    init(vista: VistaLecturaTactil) {
        self.vista = vista
        vista.alMoverse = { [weak self] in self?.movido() }
        vista.alEmpezarZoom = { [weak self] in self?.empezarZoom() }
        vista.alAcabarZoom = { [weak self] in self?.zoomAcabado() }
        vista.alCambiarTamano = { [weak self] in self?.tamanoCambiado() }
        vista.lienzo.imagenDe = { [weak self] p in self?.imagenPara(p) }
        vista.lienzo.trozosDe = { [weak self] p in self?.trozosPara(p) }
        escucharAvisos()
    }

    // MARK: - Pestañas

    /// Las pestañas, en su orden, con su título
    var lista: [(n: Int, titulo: String)] {
        var res: [(n: Int, titulo: String)] = []
        for n in orden {
            if let t = pestanas[n] { res.append((n: n, titulo: t.titulo)) }
        }
        return res
    }

    /// Las rutas de los PDF abiertos (para marcarlos en la lista)
    var rutasAbiertas: Set<String> {
        var res = Set<String>()
        for t in pestanas.values { res.insert(MesaTactil.ruta(t.url)) }
        return res
    }

    static func ruta(_ u: URL) -> String {
        return u.standardizedFileURL.resolvingSymlinksInPath().path
    }

    /// La pestaña que queda al lado de `n` en la barra (la de la derecha o, si no hay, la de la izquierda)
    func vecina(de n: Int) -> Int? {
        guard let i = orden.firstIndex(of: n) else { return nil }
        if i + 1 < orden.count { return orden[i + 1] }
        if i > 0 { return orden[i - 1] }
        return nil
    }

    /// Abre un PDF con PDFium en una pestaña nueva (si ya está abierto, contesta la suya). `listo`, en el hilo principal: el
    /// número de la pestaña o nil (no se pudo; ya se ha avisado al usuario)
    func abrir(_ url: URL, listo: @escaping (Int?) -> Void) {
        let r = MesaTactil.ruta(url)
        for t in pestanas.values where MesaTactil.ruta(t.url) == r {
            listo(t.n)
            return
        }
        guard !abriendo.contains(r) else { return }
        abriendo.insert(r)
        let t0 = Medidas.ahora()
        MotorPDFium.compartido.abrir(url) { [weak self] resultado in   // 0.58.1: como en la Mesa del Mac (0.57.4), sin aviso de Swift 6.4
            // en la cola del motor
            var abierto: DocumentoPDFium? = nil
            var tamanos: [CGSize] = []
            var fallo: FalloMotor? = nil
            switch resultado {
            case .failure(let f):
                fallo = f
            case .success(let d):
                switch d.tamanos() {
                case .success(let ts):
                    abierto = d
                    tamanos = ts
                case .failure(let f):
                    fallo = f
                    d.cerrar()
                }
            }
            let huella = HuellaFichero.de(url)
            let t1 = Medidas.ahora()
            DispatchQueue.main.async { [weak self] in
                guard let self = self else {
                    if let d = abierto { MotorPDFium.compartido.en { d.cerrar() } }
                    return
                }
                self.abriendo.remove(r)
                listo(self.abierto(url, abierto, tamanos, huella, fallo, ms: t1 - t0))
            }
        }
    }

    private func abierto(_ url: URL, _ d: DocumentoPDFium?, _ tamanos: [CGSize], _ huella: HuellaFichero?, _ fallo: FalloMotor?,
                         ms: Double) -> Int? {
        guard let d = d, fallo == nil else {
            let f = fallo ?? FalloMotor.abrir(codigo: 1)
            RegistroTactil.anotar("lectura abrir: no se pudo (\(f))")
            if f == .sinPDFium {
                alAvisar("Esta app no puede abrir PDF",
                         "Se fabricó sin PDFium, el motor que dibuja los PDF. Vuelve a lanzar la tarea «Probar la app en el "
                         + "simulador de iPad» y, si sigue igual, díselo a Claude (el registro está en main/app/.ipad.log).")
            } else {
                alAvisar("No se ha podido abrir «\(url.lastPathComponent)»", "PDFium dice: \(f).")
            }
            return nil
        }
        contador += 1
        let n = contador
        let t = PestanaTactil(n: n, url: url, documento: d, paginas: d.paginas, disposicion: DisposicionPaginas(tamanos: tamanos))
        t.huella = huella
        t.abiertaDesde = Medidas.ahora() - ms
        pestanas[n] = t
        orden.append(n)
        RegistroTactil.anotar("lectura abrir doc=\(n) páginas=\(t.paginas) en \(Medidas.ms(ms)); \(pestanas.count) pestañas")
        return n
    }

    /// Pone la lectura en pantalla con la pestaña `n`, donde se dejó y con su zoom
    func mostrar(_ n: Int) {
        guard let t = pestanas[n] else { return }
        if actual == n && lecturaVisible {
            alCambiar()
            return
        }
        if let a = actual, a != n {
            guardarPosicion()
            // R3: la que deja de verse hace su foto antes de que la vista cambie de documento
            if aLaVista == a {
                dejarDeVer(a)
                aLaVista = nil
            }
            // R5: la que deja de verse no se queda con páginas abiertas
            if let anterior = pestanas[a], let d = anterior.documento {
                MotorPDFium.compartido.en { d.mantenerAbiertas([]) }
            }
        }
        abiertasPedidas = nil
        actual = n
        lecturaVisible = true
        vista.isHidden = false
        colocar(t)
        var linea = "lectura mostrar doc=\(n) página \(t.pagina) zoom \(RegistroTactil.dos(vista.zoom))"
        if t.documento == nil { linea += " (vaciada: se ve la foto y se reabre)" }
        RegistroTactil.anotar(linea)
        actualizarALaVista()
        vista.actualizarLienzo()
        pedirDibujos()
        alCambiar()
    }

    /// La vista, con lo de la pestaña: su documento, su zoom y su sitio
    private func colocar(_ t: PestanaTactil) {
        colocando = true
        direccion = 0
        ultimaArriba = nil
        vista.poner(t.disposicion)
        if vista.altoPantalla > 0 && vista.desplazamiento.bounds.width > 0 {
            ajustarPendiente = false
            vista.ponerZoom(t.zoom > 0 ? t.zoom : vista.zoomAlAncho)
            vista.irA(y: t.disposicion.altura(de: t.posicion) - DisposicionPaginas.hueco / 2, centroX: t.centroX)
        } else {
            ajustarPendiente = true
        }
        vista.ponerPagina(t.pagina, de: t.paginas)
        colocando = false
        pellizcando = false
        pedidoPellizco?.cancel()
        pedidoPellizco = nil
    }

    /// La lista de documentos tapa la lectura: la pestaña a la vista deja de estarlo (R3: su foto y su cuenta)
    func ocultarLectura() {
        guard lecturaVisible else { return }
        guardarPosicion()
        if let a = aLaVista {
            dejarDeVer(a)
            aLaVista = nil
        }
        lecturaVisible = false
        cupo.proteger([])
        deseadas.poner([])
        cola.poner([])
        vista.isHidden = true
        actualizarALaVista()
        alCambiar()
    }

    /// Cierra una pestaña: fuera sus imágenes del cupo y su documento de PDFium
    func cerrar(_ n: Int) {
        guard let t = pestanas.removeValue(forKey: n) else { return }
        orden.removeAll { $0 == n }
        // R3: ya no cuenta ni está a la vista; si se estaba reabriendo, lo que llegue se cierra (reabierto)
        vaciado.vuelve(n)
        if aLaVista == n { aLaVista = nil }
        programarVaciado()
        enCamino = enCamino.filter { $0.key.doc != n }
        t.fotos = [:]
        let fuera = cupo.soltar(doc: n)
        if let d = t.documento { MotorPDFium.compartido.en { d.cerrar() } }
        t.documento = nil
        if actual == n {
            actual = nil
            abiertasPedidas = nil
            cupo.proteger([])
            deseadas.poner([])
            cola.poner([])
            colocando = true
            vista.poner(DisposicionPaginas(tamanos: []))
            vista.ponerPagina(0, de: 0)
            colocando = false
        }
        RegistroTactil.anotar("lectura cerrar doc=\(n): \(fuera) imágenes fuera del cupo; quedan \(pestanas.count) pestañas")
        alCambiar()
    }

    /// ⌘+, ⌘− y ⌘0
    func zoom(_ como: String) {
        guard lecturaVisible, actual != nil else { return }
        switch como {
        case "mas": vista.zoomCentrado(por: VistaLecturaTactil.pasoZoom)
        case "menos": vista.zoomCentrado(por: 1 / VistaLecturaTactil.pasoZoom)
        default: vista.ajustarAlAncho()
        }
    }

    private func pestanaActual() -> PestanaTactil? {
        guard let n = actual else { return nil }
        return pestanas[n]
    }

    // MARK: - Lo que se ve y lo que se pide al motor

    /// Escala de la imagen de una página con el zoom de ahora, en milésimas: la de la pantalla, sin pasar de ladoMaximo
    /// píxeles por lado (por encima se estira, hasta que lleguen los trozos), como escalaPara en el Mac
    private func escalaPara(_ t: PestanaTactil, _ p: Int) -> Int {
        let s = Double(vista.pixelesPorPunto)
        let tam = t.disposicion.marco(p).size
        let mayor = Double(max(tam.width, tam.height)) * s
        let tope = Double(MotorPDFium.ladoMaximo)
        let ef = mayor > tope ? s * tope / mayor : s
        return max(1, Int((ef * 1000).rounded()))
    }

    /// La escala de la pantalla de ahora, en milésimas, sin el tope de ladoMaximo (la de los trozos)
    private func escalaPantalla() -> Int {
        return max(1, Int((Double(vista.pixelesPorPunto) * 1000).rounded()))
    }

    /// Los trozos de una página que tocan `zona` (en puntos del lienzo, con un margen de un cuarto de trozo), a `escala`
    /// milésimas; ninguno si la página entera ya cabe casi a esa escala (la buena llega a menos de un 5 %)
    private func trozosVisibles(_ t: PestanaTactil, _ p: Int, zona: CGRect, escala: Int) -> [ClaveImagen] {
        let buena = escalaPara(t, p)
        guard escala > buena + buena / 20 else { return [] }
        let m = t.disposicion.marco(p)
        let visible = m.intersection(zona)
        guard !visible.isNull, visible.width > 0, visible.height > 0 else { return [] }
        let s = CGFloat(escala) / 1000
        let margen = CGFloat(Trozos.lado) / 4
        let enPixeles = CGRect(x: (visible.minX - m.minX) * s - margen, y: (visible.minY - m.minY) * s - margen,
                               width: visible.width * s + 2 * margen, height: visible.height * s + 2 * margen)
        let rejilla = Trozos(tamano: m.size, escala: Double(escala) / 1000)
        return rejilla.trozos(en: enPixeles).map { ClaveImagen(doc: t.n, pagina: p, escala: escala, trozo: $0) }
    }

    /// Los trozos que hay de una página a la escala de la pantalla de ahora, con su sitio en la página entera, para el
    /// lienzo; nil si no hay ninguno
    private func trozosPara(_ p: Int) -> (ancho: Int, alto: Int, trozos: [(CGImage, CGRect)])? {
        guard let t = pestanaActual() else { return nil }
        let escala = escalaPantalla()
        let claves = cupo.claves(doc: t.n, pagina: p).filter { $0.trozo > 0 && $0.escala == escala }
        guard !claves.isEmpty else { return nil }
        let rejilla = Trozos(tamano: t.disposicion.marco(p).size, escala: Double(escala) / 1000)
        var lista: [(CGImage, CGRect)] = []
        for k in claves {
            guard let img = cupo.valor(k), let r = rejilla.rect(k.trozo) else { continue }
            cupo.usar(k)
            lista.append((img, CGRect(x: r.x, y: r.y, width: r.ancho, height: r.alto)))
        }
        return lista.isEmpty ? nil : (ancho: rejilla.anchoPagina, alto: rejilla.altoPagina, trozos: lista)
    }

    /// La escala, en milésimas, de la versión pequeña de una página de la pestaña
    private func escalaPequenaDe(_ t: PestanaTactil, _ p: Int) -> Int {
        let tam = t.disposicion.marco(p).size
        return PedidosTactil.escalaPequena(lado: max(tam.width, tam.height))
    }

    /// La versión pequeña de una página, o nil si la buena es casi igual de pequeña (menos del doble)
    private func clavePequena(_ t: PestanaTactil, _ p: Int, buena: ClaveImagen) -> ClaveImagen? {
        let e = escalaPequenaDe(t, p)
        guard e * 2 <= buena.escala else { return nil }
        return ClaveImagen(doc: t.n, pagina: p, escala: e)
    }

    /// Si una clave es la versión pequeña de su página, de cualquier pestaña abierta
    private func esVersionPequena(_ k: ClaveImagen) -> Bool {
        guard k.trozo == 0, let t = pestanas[k.doc], k.pagina >= 1, k.pagina <= t.paginas else { return false }
        return k.escala == escalaPequenaDe(t, k.pagina)
    }

    /// La mejor imagen que hay para una página de la pestaña a la vista: la de la escala buena o, mientras llega, la que mejor
    /// cabe de otra escala (se estira)
    private func claveMostrada(_ t: PestanaTactil, _ p: Int) -> ClaveImagen? {
        let necesaria = escalaPara(t, p)
        let buena = ClaveImagen(doc: t.n, pagina: p, escala: necesaria)
        if cupo.valor(buena) != nil { return buena }
        let otras = cupo.claves(doc: t.n, pagina: p).filter { $0.trozo == 0 }
        let escalas = otras.map { $0.escala }
        guard let e = PedidosTactil.mejorQueCabe(escalas, necesaria: necesaria, pequena: escalaPequenaDe(t, p)) else {
            return nil
        }
        return otras.first { $0.escala == e }
    }

    private func imagenPara(_ p: Int) -> CGImage? {
        guard let t = pestanaActual() else { return nil }
        if let k = claveMostrada(t, p) {
            cupo.usar(k)
            return cupo.valor(k)
        }
        return t.fotos[p]       // R3: mientras llega la página, la foto de cuando dejó de verse (se estira)
    }

    /// Lo que se ve y una pantalla arriba y otra abajo: protege lo visible (R1), dice al motor qué páginas deja abiertas (R5)
    /// y pide las imágenes que faltan, primero las visibles. Durante un pellizco, solo lo que se ve. Con la pestaña vaciada o
    /// reabriéndose (R3), nada: lo pide `reabierto`.
    private func pedirDibujos(conAdelanto: Bool = true) {
        guard lecturaVisible, let t = pestanaActual() else { return }
        guard let documento = t.documento else {
            cupo.proteger([])
            deseadas.poner([])
            cola.poner([])
            return
        }
        let zona = vista.zonaVisible
        guard zona.width > 0, zona.height > 0 else { return }
        let visibles = t.disposicion.paginas(en: zona)
        let alrededor = zona.insetBy(dx: 0, dy: -zona.height)
        var adelanto: [Int] = []
        var lejos: [Int] = []
        if conAdelanto {
            for p in t.disposicion.paginas(en: alrededor) where !visibles.contains(p) { adelanto.append(p) }
            lejos = paginasLejos(t, zona: zona, alrededor: alrededor, visibles: visibles, adelanto: adelanto)
        }
        var protegidas = Set<ClaveImagen>()
        var queridas = Set<ClaveImagen>()
        // con más zoom del que cabe en la página entera, los trozos de lo que se ve (no durante un pellizco)
        var trozos: [ClaveImagen] = []
        if !pellizcando {
            let escala = escalaPantalla()
            for p in visibles { trozos += trozosVisibles(t, p, zona: zona, escala: escala) }
            for k in trozos {
                queridas.insert(k)
                protegidas.insert(k)
            }
        }
        for p in visibles + adelanto {
            let k = ClaveImagen(doc: t.n, pagina: p, escala: escalaPara(t, p))
            queridas.insert(k)
            if visibles.contains(p) {
                protegidas.insert(k)
                if let mostrada = claveMostrada(t, p) { protegidas.insert(mostrada) }
            }
        }
        // primero las versiones pequeñas de las páginas sin nada; luego las buenas, las visibles antes
        let pedidos = PedidosTactil.ordenDibujos(
            visibles: visibles, alrededor: adelanto, lejos: lejos, trozos: trozos,
            buena: { p in ClaveImagen(doc: t.n, pagina: p, escala: self.escalaPara(t, p)) },
            pequena: { p, k in self.clavePequena(t, p, buena: k) },
            falta: { k in self.cupo.valor(k) == nil },
            sinNada: { p in self.claveMostrada(t, p) == nil && t.fotos[p] == nil })
        for k in pedidos { queridas.insert(k) }
        cupo.proteger(protegidas)
        deseadas.poner(queridas)
        let abiertas = Set(visibles)
        if abiertasPedidas == nil || abiertasPedidas?.doc != t.n || abiertasPedidas?.paginas != abiertas {
            abiertasPedidas = (doc: t.n, paginas: abiertas)
            MotorPDFium.compartido.en { documento.mantenerAbiertas(abiertas) }
        }
        cola.poner(pedidos)
        despachar()
    }

    /// Las pequeñas, también unas pantallas más allá, hacia donde se va (si no se sabe, una a cada lado), como en el Mac
    private func paginasLejos(_ t: PestanaTactil, zona: CGRect, alrededor: CGRect, visibles: [Int], adelanto: [Int]) -> [Int] {
        var lejos: [Int] = []
        let n = CGFloat(PedidosTactil.pantallasLejos)
        if direccion >= 0 {
            let alto = zona.height * (direccion > 0 ? n : 1)
            let abajo = CGRect(x: zona.minX, y: alrededor.maxY, width: zona.width, height: alto)
            for p in t.disposicion.paginas(en: abajo) where !visibles.contains(p) && !adelanto.contains(p) { lejos.append(p) }
        }
        if direccion <= 0 {
            let alto = zona.height * (direccion < 0 ? n : 1)
            let arriba = CGRect(x: zona.minX, y: alrededor.minY - alto, width: zona.width, height: alto)
            let paginasArriba = t.disposicion.paginas(en: arriba).reversed()     // de la más cercana a la más lejana
            for p in paginasArriba where !visibles.contains(p) && !adelanto.contains(p) && !lejos.contains(p) {
                lejos.append(p)
            }
        }
        return lejos
    }

    /// Pide al motor lo siguiente de la cola, hasta tener `enVueloMaximo` imágenes en camino y como mucho `buenasEnVueloMaximo`
    /// que no sean pequeñas. Solo las de la pestaña actual con su documento abierto: las demás sobran.
    private func despachar() {
        guard let t = pestanaActual(), let documento = t.documento else { return }
        let sobra: (ClaveImagen) -> Bool = { k in
            k.doc != t.n || self.cupo.valor(k) != nil || self.enCamino[k] != nil
        }
        while let k = PedidosTactil.siguienteParaPedir(&cola, enCamino: Array(enCamino.keys), sobra: sobra,
                                                       esPequena: { k in self.esVersionPequena(k) }) {
            encolar(k, documento, t.generacion)
        }
    }

    /// Pide al motor la imagen de una página o de un trozo; después mira si toca reciclar (R2). `generacion`: la de la pestaña
    /// al pedirla (R3: si se vacía o se reabre antes de que llegue, no se usa)
    private func encolar(_ k: ClaveImagen, _ d: DocumentoPDFium, _ generacion: Int) {
        enCamino[k] = generacion
        let queridas = deseadas
        let umbral = MesaTactil.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            var imagen: CGImage? = nil
            var fallo: String? = nil
            if queridas.contiene(k) {
                let escala = Double(k.escala) / 1000
                let hecha = k.trozo > 0 ? d.imagen(pagina: k.pagina, escala: escala, trozo: k.trozo)
                                        : d.imagen(pagina: k.pagina, escala: escala)
                switch hecha {
                case .success(let img): imagen = img
                case .failure(let f): fallo = f.description
                }
            }
            _ = d.reciclarSiToca(umbral: umbral)       // R2
            DispatchQueue.main.async {
                self?.llego(k, generacion, imagen, fallo)
            }
        }
    }

    private func llego(_ k: ClaveImagen, _ generacion: Int, _ imagen: CGImage?, _ fallo: String?) {
        if enCamino[k] == generacion { enCamino.removeValue(forKey: k) }
        defer { despachar() }       // lo siguiente de la cola
        // R3: de una pestaña cerrada, vaciada o reabierta después de pedirla, no vale
        guard let t = pestanas[k.doc], t.generacion == generacion, t.documento != nil else { return }
        if let f = fallo {
            RegistroTactil.anotar("lectura dibujo doc=\(k.doc) página \(k.pagina): \(f)")
            return
        }
        guard let img = imagen else { return }      // ya no hacía falta
        let pequena = escalaPequenaDe(t, k.pagina)
        cupo.poner(k, img, coste: img.bytesPerRow * img.height)
        // R1: llegada la imagen de esta escala, las de otras escalas de la misma página sobran, salvo la pequeña
        for vieja in PedidosTactil.sobranAlLlegar(k, cupo.claves(doc: k.doc, pagina: k.pagina), pequena: pequena) {
            cupo.quitar(vieja)
        }
        t.fotos.removeValue(forKey: k.pagina)       // R3: con la página dibujada, su foto ya no hace falta
        if actual == k.doc && lecturaVisible { vista.actualizarLienzo() }
        comprobarVuelta(t)
        comprobarNitida(t)
    }

    private func movido() {
        guard !colocando, lecturaVisible, let t = pestanaActual() else { return }
        // hacia dónde se va, para pedir las pequeñas por delante
        let zona = vista.zonaVisible
        let arriba = zona.minY
        if let antes = ultimaArriba, abs(arriba - antes) > 0.5 { direccion = arriba > antes ? 1 : -1 }
        ultimaArriba = arriba
        let p = t.disposicion.actual(en: zona)
        if p > 0, p != t.pagina {
            t.pagina = p
            vista.ponerPagina(p, de: t.paginas)
        }
        if pellizcando {
            pedirDuranteElPellizco()
        } else {
            pedirDibujos()
        }
    }

    private func empezarZoom() {
        guard !colocando else { return }
        pellizcando = true
    }

    /// Durante un pellizco: las páginas que se ven, al zoom de ese momento, como mucho una vez cada `pausaPellizco` (0.19.3)
    private func pedirDuranteElPellizco() {
        guard pedidoPellizco == nil else { return }
        let trabajo = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.pedidoPellizco = nil
            guard self.pellizcando else { return }
            self.pedirDibujos(conAdelanto: false)
        }
        pedidoPellizco = trabajo
        DispatchQueue.main.asyncAfter(deadline: .now() + PedidosTactil.pausaPellizco, execute: trabajo)
    }

    private func zoomAcabado() {
        pellizcando = false
        pedidoPellizco?.cancel()
        pedidoPellizco = nil
        guard !colocando, lecturaVisible, let t = pestanaActual() else { return }
        RegistroTactil.anotar("lectura zoom doc=\(t.n): \(RegistroTactil.dos(vista.zoom)) (×\(RegistroTactil.dos(vista.pixelesPorPunto)) "
                              + "píxeles por punto); cupo \(cupo.usado / 1_048_576) MB, \(cupo.cuenta) imágenes")
        pedirDibujos()
    }

    /// La vista cambió de tamaño (girar el iPad): si la pestaña se puso sin tamaño, ahora su zoom y su sitio; después, lo que
    /// se ve
    private func tamanoCambiado() {
        guard lecturaVisible, let t = pestanaActual() else { return }
        if ajustarPendiente && vista.desplazamiento.bounds.width > 0 {
            ajustarPendiente = false
            colocando = true
            vista.ponerZoom(t.zoom > 0 ? t.zoom : vista.zoomAlAncho)
            vista.irA(y: t.disposicion.altura(de: t.posicion) - DisposicionPaginas.hueco / 2, centroX: t.centroX)
            colocando = false
        }
        vista.actualizarLienzo()
        pedirDibujos()
    }

    private func guardarPosicion() {
        guard let t = pestanaActual(), !ajustarPendiente else { return }
        let zona = vista.zonaVisible
        guard zona.width > 0, zona.height > 0 else { return }
        t.posicion = t.disposicion.posicion(arriba: zona.minY + DisposicionPaginas.hueco / 2)
        t.centroX = zona.midX
        t.zoom = vista.zoom
    }

    /// La primera vez que se ven nítidas las páginas de una pestaña recién abierta: al registro, con lo que tardó
    private func comprobarNitida(_ t: PestanaTactil) {
        guard let desde = t.abiertaDesde, aLaVista == t.n else { return }
        let visibles = t.disposicion.paginas(en: vista.zonaVisible)
        guard !visibles.isEmpty else { return }
        for p in visibles where cupo.valor(ClaveImagen(doc: t.n, pagina: p, escala: escalaPara(t, p))) == nil { return }
        t.abiertaDesde = nil
        let ms = Medidas.ahora() - desde
        RegistroTactil.anotar("lectura nítida doc=\(t.n): \(visibles.count) páginas a la vista en \(Medidas.ms(ms)) desde que se "
                              + "abrió (×\(RegistroTactil.dos(vista.pixelesPorPunto)) píxeles por punto)")
    }

    // MARK: - R3: vaciar las pestañas que no están a la vista (como en el Mac, 0.22)

    private func segundos() -> TimeInterval {
        return ProcessInfo.processInfo.systemUptime
    }

    /// Mira cuál es ahora la pestaña a la vista y, si cambió, hace lo que toca: la que deja de verse, su foto y su cuenta; la
    /// que vuelve, fuera la cuenta y, si estaba vaciada, reabrirla
    private func actualizarALaVista() {
        let nueva: Int? = lecturaVisible ? actual : nil
        if nueva != aLaVista {
            if let vieja = aLaVista { dejarDeVer(vieja) }
            aLaVista = nueva
            if let n = nueva { volverA(n) }
        }
        // las demás con documento cuentan; a las que ya contaban no les cambia la hora
        let ahora = segundos()
        for (n, t) in pestanas where n != aLaVista && t.documento != nil { vaciado.dejaDeVerse(n, ahora: ahora) }
        programarVaciado()
    }

    /// La pestaña `n` deja de estar a la vista: su foto (de lo que enseña la vista, si es la suya), sus páginas abiertas
    /// cerradas (R5) y su cuenta empieza
    private func dejarDeVer(_ n: Int) {
        guard let t = pestanas[n] else { return }
        if actual == n {
            guardarPosicion()
            hacerFoto(t)
        }
        t.volviendoDesde = nil
        if let d = t.documento {
            MotorPDFium.compartido.en { d.mantenerAbiertas([]) }
            if abiertasPedidas?.doc == n { abiertasPedidas = nil }
        }
        vaciado.dejaDeVerse(n, ahora: segundos())
    }

    /// La pestaña `n` vuelve a estar a la vista: deja de contar; si se vació, se reabre y la foto se ve mientras tanto; si
    /// no, la foto se tira (sus imágenes siguen en el cupo)
    private func volverA(_ n: Int) {
        guard let t = pestanas[n] else { return }
        vaciado.vuelve(n)
        if t.documento == nil {
            t.volviendoDesde = Medidas.ahora()
            reabrir(t)
        } else {
            t.fotos = [:]
        }
    }

    /// La foto de la pestaña que se ve: de cada página visible, su imagen reducida para que entre todas ocupen como mucho
    /// FotoPestana.maximo. Si una página aún no tenía imagen, se queda la foto que tuviera de antes.
    private func hacerFoto(_ t: PestanaTactil) {
        let visibles = t.disposicion.paginas(en: vista.zonaVisible)
        guard !visibles.isEmpty else { return }
        let porPagina = FotoPestana.maximo / visibles.count
        var nuevas: [Int: CGImage] = [:]
        for p in visibles {
            if let k = claveMostrada(t, p), let img = cupo.valor(k), let foto = FotoPestana.reducir(img, bytes: porPagina) {
                nuevas[p] = foto
            } else if let vieja = t.fotos[p] {
                nuevas[p] = vieja
            }
        }
        t.fotos = nuevas
    }

    /// Deja programada la próxima vez que le toca a alguna pestaña (o nada, si no cuenta ninguna)
    private func programarVaciado() {
        let ahora = segundos()
        guard let falta = vaciado.siguiente(ahora: ahora) else {
            pedidoVaciar?.cancel()
            pedidoVaciar = nil
            horaVaciar = nil
            return
        }
        let hora = ahora + falta
        if pedidoVaciar != nil, let h = horaVaciar, abs(h - hora) < 0.001 { return }
        pedidoVaciar?.cancel()
        horaVaciar = hora
        let trabajo = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.pedidoVaciar = nil
            self.horaVaciar = nil
            for n in self.vaciado.tocaVaciar(ahora: self.segundos()) { self.vaciar(n) }
            self.programarVaciado()
        }
        pedidoVaciar = trabajo
        // un poco después de la hora justa, para que al llegar ya le toque (si aún no, se vuelve a programar)
        DispatchQueue.main.asyncAfter(deadline: .now() + falta + 0.05, execute: trabajo)
    }

    /// Vacía una pestaña que lleva `esperaVaciar` sin estar a la vista: cierra su documento en PDFium (antes, sus páginas
    /// abiertas) y suelta sus imágenes; se queda con la foto, la página, el punto y el zoom
    private func vaciar(_ n: Int) {
        guard let t = pestanas[n], aLaVista != n, let d = t.documento else { return }
        t.documento = nil
        t.generacion += 1
        if abiertasPedidas?.doc == n { abiertasPedidas = nil }
        if actual == n {
            deseadas.poner([])
            cola.poner([])
            cupo.proteger([])
            vista.vaciarLienzo()        // la lectura está oculta: sus vistas sueltan las imágenes ya
        }
        enCamino = enCamino.filter { $0.key.doc != n }
        let fuera = cupo.soltar(doc: n)
        MotorPDFium.compartido.en { d.cerrar() }
        let kb = (t.bytesFotos + 1023) / 1024
        RegistroTactil.anotar("lectura vaciar doc=\(n) (\(Int(MesaTactil.esperaVaciar)) s sin verse): \(fuera) imágenes fuera "
                              + "del cupo; foto de \(t.fotos.count) páginas, \(kb) KB")
    }

    /// Vuelve a abrir el documento de una pestaña vaciada (en la cola del motor) y sigue en `reabierto`
    private func reabrir(_ t: PestanaTactil) {
        guard !t.reabriendo else { return }
        t.reabriendo = true
        let n = t.n
        let url = t.url
        let t0 = Medidas.ahora()
        MotorPDFium.compartido.abrir(url) { [weak self] resultado in   // 0.58.1: como en la Mesa del Mac (0.57.4), sin aviso de Swift 6.4
            // en la cola del motor
            var nuevo: DocumentoPDFium? = nil
            var tamanos: [CGSize] = []
            var error = ""
            switch resultado {
            case .failure(let fallo):
                error = fallo.description
            case .success(let d):
                switch d.tamanos() {
                case .success(let ts):
                    nuevo = d
                    tamanos = ts
                case .failure(let fallo):
                    error = fallo.description
                    d.cerrar()
                }
            }
            let huella = HuellaFichero.de(url)
            let t1 = Medidas.ahora()
            DispatchQueue.main.async { [weak self] in
                guard let self = self else {
                    if let d = nuevo { MotorPDFium.compartido.en { d.cerrar() } }
                    return
                }
                self.reabierto(n, nuevo, tamanos, huella, error, ms: t1 - t0)
            }
        }
    }

    /// Ya reabierto (o no se pudo): si el fichero cambió, la disposición nueva, la posición dentro de ella y fuera la foto,
    /// que era de lo de antes; después, pedir lo que se ve
    private func reabierto(_ n: Int, _ nuevo: DocumentoPDFium?, _ tamanos: [CGSize], _ huella: HuellaFichero?, _ error: String,
                           ms: Double) {
        guard let t = pestanas[n], t.documento == nil else {
            // se cerró mientras se reabría (o ya tenía documento): este sobra
            if let d = nuevo { MotorPDFium.compartido.en { d.cerrar() } }
            return
        }
        t.reabriendo = false
        guard let d = nuevo else {
            t.volviendoDesde = nil
            RegistroTactil.anotar("lectura volver doc=\(n): no se ha podido reabrir (\(error)); se queda la foto")
            return
        }
        let nueva = DisposicionPaginas(tamanos: tamanos)
        let otraDisposicion = nueva.marcos != t.disposicion.marcos
        let cambio = otraDisposicion || huella == nil || huella != t.huella
        if actual == n && lecturaVisible { guardarPosicion() }
        t.documento = d
        t.generacion += 1
        t.huella = huella
        if cambio { t.fotos = [:] }
        if otraDisposicion {
            t.disposicion = nueva
            t.paginas = d.paginas
            t.posicion = PedidosTactil.posicionReabierta(t.posicion, paginas: d.paginas)
            t.pagina = t.posicion.pagina
            if actual == n && lecturaVisible { colocar(t) }
            alCambiar()
        }
        var linea = "lectura volver doc=\(n): reabierta en \(Medidas.ms(ms))"
        if cambio { linea += otraDisposicion ? "; el fichero cambió, ahora con \(t.paginas) páginas" : "; el fichero cambió" }
        RegistroTactil.anotar(linea)
        if aLaVista == n {
            vista.actualizarLienzo()
            pedirDibujos()
        } else {
            // dejó de estar a la vista mientras se reabría: vuelve a contar (si ya contaba, sigue)
            vaciado.dejaDeVerse(n, ahora: segundos())
            programarVaciado()
        }
    }

    /// Si la pestaña volvió vaciada y ya se ven nítidas todas sus páginas visibles: fuera la foto
    private func comprobarVuelta(_ t: PestanaTactil) {
        guard let desde = t.volviendoDesde, aLaVista == t.n else { return }
        for p in t.disposicion.paginas(en: vista.zonaVisible) {
            if cupo.valor(ClaveImagen(doc: t.n, pagina: p, escala: escalaPara(t, p))) == nil { return }
        }
        t.volviendoDesde = nil
        t.fotos = [:]
        RegistroTactil.anotar("lectura volver doc=\(t.n): nítida en \(Medidas.ms(Medidas.ahora() - desde))")
    }

    // MARK: - R4: los avisos de memoria (como en el Mac, 0.23)

    /// Escucha los avisos de memoria del sistema (el normal y el grave) y, además, el de UIKit (que cuenta como grave), en el
    /// hilo principal
    private func escucharAvisos() {
        guard fuenteAvisos == nil else { return }
        let fuente = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        fuente.setEventHandler { [weak self] in
            guard let self = self, let evento = self.fuenteAvisos?.data else { return }
            if evento.contains(.critical) {
                self.avisoMemoria(grave: true)
            } else if evento.contains(.warning) {
                self.avisoMemoria(grave: false)
            }
        }
        fuenteAvisos = fuente
        fuente.resume()
        observadorAviso = NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification,
                                                                 object: nil, queue: .main) { [weak self] _ in
            self?.avisoMemoria(grave: true)
        }
    }

    /// R4 (VISOR.md §9): el normal, fuera del cupo todo lo que no está protegido (lo que se ve se queda), reciclar los
    /// documentos abiertos que tengan algo leído (R2, sin esperar a las 100 páginas) y devolver al sistema lo que malloc
    /// guarda ya soltado. El grave, además, vaciar ya (R3) las pestañas que no están a la vista.
    func avisoMemoria(grave: Bool) {
        let fuera = cupo.soltarNoProtegidas()
        var vaciadas = 0
        if grave {
            for n in pestanas.keys.sorted() where n != aLaVista {
                guard let t = pestanas[n], t.documento != nil else { continue }
                vaciado.vuelve(n)
                vaciar(n)
                vaciadas += 1
            }
            programarVaciado()
        }
        var docs: [DocumentoPDFium] = []
        for t in pestanas.values {
            if let d = t.documento { docs.append(d) }
        }
        let cabeza = grave ? "lectura aviso de memoria grave de iPadOS" : "lectura aviso de memoria de iPadOS"
        let vaciadasTexto = grave ? "; \(vaciadas) pestañas vaciadas" : ""
        MotorPDFium.compartido.en {
            var reciclados = 0
            for d in docs {
                if let r = d.reciclarSiToca(umbral: 1), r.hecho { reciclados += 1 }
            }
            _ = Alivio.devolver()
            RegistroTactil.anotar(cabeza + ": \(fuera) imágenes fuera del cupo" + vaciadasTexto + "; \(reciclados) documentos reciclados")
        }
    }
}
