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
// - R6 (desde la 0.59): las letras de las 10 últimas páginas usadas, en total (LetrasRecientes, del núcleo), con sus trozos;
//   R7: el texto plegado de cada página ya recorrida al buscar, en su pestaña (`plegados`), que se va al vaciarla o cerrarla.
//   R8, las líneas «lectura» de RegistroTactil.
// La pestaña a la vista es la actual con la lectura en pantalla (no la lista de documentos). MesaTactil, su cupo y sus
// pestañas, solo en el hilo principal; cada documento, solo en la cola del motor (I9, I11): lo que llega del motor vuelve con
// DispatchQueue.main.async y lleva la `generacion` de su pestaña (lo de un documento ya cerrado no se usa).
// Desde la 0.59, seleccionar, copiar, los enlaces y buscar, como MesaLectura en el Mac (0.29, 0.40–0.47) y con sus reglas,
// las del núcleo (Seleccion, Clics, Copiar, Repetidos, Notas, Busqueda, Enlaces y AlBorde) o copiadas de MesaLectura
// (TextoTactil.swift), con los gestos de iPadOS: mantener pulsado (la palabra y, arrastrando, por palabras), el doble toque
// (la palabra; fuera del texto, el zoom), el triple (el párrafo), las asas y un toque (un enlace o quitar lo seleccionado).
// El registro dice solo cuentas y tiempos: nunca lo copiado ni lo buscado. Lo de MesaLectura que no está aquí (miniaturas,
// libros en disco, recarga): en las versiones siguientes.
// Desde la 0.60, las marcas, como MesaLectura en el Mac (0.48–0.50), con las reglas del núcleo (Marcas.swift) y las de
// MarcasTactil.swift: las del PDF se leen por tandas al abrirlo (MotorPDFium.leerMarcas); con algo seleccionado, el menú de
// edición resalta, subraya o tacha (con el color del pincel, el último elegido); un toque en una marca la elige (su
// contorno) y saca su menú: su color, su comentario y Borrar. Lo cambiado va al diario de la pestaña (DiarioMarcas), que
// el motor pinta (ponerDiario: las páginas cambiadas se vuelven a pedir y, mientras llegan, se ve lo de antes), y se
// guarda en el mismo PDF solo, como en Acrobat: al dejar la pestaña (otra pestaña, la lista o cerrarla) y al pasar la app
// al fondo; también con ⌘S. Guardar es de GuardadoTactil (MuPDF en C, en una copia que sustituye al fichero al acabar);
// después, el documento se abre otra vez del fichero guardado y sus marcas se vuelven a leer. En el simulador, los PDF de
// sus Documentos son copias que pone la tarea: se guarda en ellos (los de iCloud, en la 0.61). El registro, solo cuentas.
// Desde la 0.60.1, lo que faltaba de la Mesa del Mac (0.51–0.52), con las reglas de mesa.js (HerramientasTactil y
// MarcasTactil): la paleta (Seleccionar, Comentario, Resaltador con sus modos y colores, y Texto; la herramienta primero:
// con el Resaltador o el Comentario, un dedo marca lo que recorre y dos desplazan; las de un solo uso vuelven a Seleccionar),
// las notas (un toque con el Comentario), los cuadros de texto (un toque con el Texto, escribiendo encima de la página),
// moverlos y ensanchar un cuadro por su asa, y deshacer y rehacer: cada pestaña lleva su historial (UndoManager), con cada
// cambio de una marca y cómo estaba antes y después, como d.historial de mesa.js; sigue tras guardar (una marca que vuelve a
// estar como en el fichero sale del diario) y lo usan ⌘Z y ⇧⌘Z, el menú Edición, los gestos de tres dedos y la paleta.
// Desde la 0.61, el Lápiz (LapizTactil.swift): con él, el Apple Pencil escribe a mano en la página y los dedos desplazan y
// eligen; cada trazo va a una marca «trazo» del diario (los seguidos, a la misma) y es un paso del historial; la Mesa los pinta
// encima de la página y guardar.c los guarda como anotaciones Ink. Apretar el Pencil Pro y su doble toque hacen lo que diga
// Ajustes › Apple Pencil (la paleta junto a la punta o cambiar entre el Lápiz y la herramienta de antes) y, al acercar la
// punta, su sombra.
// Desde la 0.61.1, los PDF de una carpeta de iCloud Drive (ICloudTactil.swift): se abren de una copia en la caché de la app y,
// al guardar, esa copia va a iCloud como «(copia iPad)», junto al original, que no se toca (de prueba, como el Mac hasta la
// 0.60.2); la pestaña pasa a ser la copia. Si no llega a iCloud, la pestaña sigue con « •» y se intenta otra vez.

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
    /// 0.59, R7: el texto plegado (Busqueda.plegado) de cada página ya recorrida al buscar
    var plegados: [Int: [Unicode.Scalar]] = [:]
    /// 0.59: los saltos de sus enlaces, para volver y adelante (HistorialSaltos, del núcleo)
    var historial = HistorialSaltos()
    // 0.60: las marcas (como Pestana en MesaLectura, 0.48–0.50): las del fichero y sus ids, lo cambiado sin guardar (el
    // diario: sigue aunque se vacíe la pestaña, R3), la lista con el diario puesto y las de cada página, la geometría de las
    // páginas con alguna, si ya se han leído, la lectura en marcha (para no usar una de antes), la versión del dibujo de cada
    // página (lo pedido antes de cambiarla no vale) y guardar: si se está guardando, si hay que guardar otra vez al acabar
    // (cambió algo mientras) y quién espera a que acabe; si ya se dijo que no se puede guardar (sin MuPDF)
    var marcasDelFichero: [MarcaPDF] = []
    var deFichero = Set<String>()
    var diario = DiarioMarcas()
    var marcas: [MarcaPDF] = []
    var marcasPorPagina: [Int: [Int]] = [:]
    var geometriasMarcas: [Int: GeometriaPagina] = [:]
    var marcasListas = false
    var lecturaMarcas = 0
    var versionMarcas: [Int: Int] = [:]
    var guardando = false
    var guardarOtraVez = false
    var alGuardar: [(ResultadoGuardarTactil) -> Void] = []
    var avisadaSinGuardar = false
    /// 0.60: se guardó mientras se reabría (R3): lo reabierto puede ser el fichero de antes, así que se reabre otra vez
    var reabrirTrasGuardar = false
    /// 0.60.1: su historial de deshacer y rehacer (el de la 0.52 en el Mac: d.historial de mesa.js), con cada cambio de una
    /// marca y cómo estaba antes y después; sigue tras guardar y se va al cerrarla. Hasta 500 pasos
    let deshacer = UndoManager()
    /// 0.61: lo escrito a mano: cada versión de unos trazos (por la clave que lleva en su texto cada marca «trazo»; no cambian
    /// nunca, para que el historial pueda volver a cualquiera), lo guardado en esta sesión (id → versión y color: la Mesa lo
    /// sigue pintando encima, porque la imagen de la página que ya se veía es de antes de guardar) y la marca a la que van los
    /// trazos seguidos (su página, su versión y cuándo se levantó la punta, en ms de Medidas.ahora)
    var versionesTrazo: [String: TrazoTactil] = [:]
    var trazosGuardados: [String: (version: String, hex: String)] = [:]
    var trazoSeguido: (id: String, pagina: Int, version: String, hasta: Double)?
    /// 0.61.1: de dónde viene, si es de la carpeta de iCloud (lee una copia en la caché, `url`, y lo guardado va a iCloud), y
    /// si lo último guardado aún no ha llegado allí (se intenta otra vez al guardar o al dejarla)
    var origen: OrigenICloud?
    var pendienteICloud = false

    init(n: Int, url: URL, documento: DocumentoPDFium, paginas: Int, disposicion: DisposicionPaginas) {
        self.n = n
        self.url = url
        self.documento = documento
        self.paginas = paginas
        self.disposicion = disposicion
        deshacer.levelsOfUndo = MarcasTactil.limitePasos
    }

    var titulo: String { origen?.titulo ?? url.deletingPathExtension().lastPathComponent }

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
    /// 0.59: un enlace a una web: preguntar antes de abrirla en Safari (la dirección y cómo enseñarla); `hecho`, si se abrió
    var alPreguntarWeb: (URL, String, @escaping (Bool) -> Void) -> Void = { _, _, _ in }
    /// 0.60: pedir el comentario de una marca (el título de la ventanita y el texto de ahora); `hecho`, con el nuevo (nil:
    /// cancelado)
    var alPedirComentario: (String, String, @escaping (String?) -> Void) -> Void = { _, _, _ in }
    /// 0.60.1: se acabó de escribir en un cuadro de texto: el teclado, otra vez para PantallaPrincipal (⌘S, ⌘Z…)
    var alSoltarTeclado: () -> Void = {}
    /// 0.61.1: algo ha llegado a iCloud (una copia nueva sale en la carpeta: la lista, si se ve, otra vez)
    var alLlevadoICloud: () -> Void = {}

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

    // 0.59: seleccionar (como en el Mac, 0.40–0.46): lo seleccionado (de la pestaña `seleccionDoc`) y sus recuadros en la
    // página vista de las páginas de la zona, el gesto en curso, las letras de las últimas páginas usadas (R6) y las pedidas o
    // que fallaron; y, para quitar las cabeceras y los pies de lo seleccionado entre páginas (Repetidos.swift), los bordes de
    // cada página leída y los pedidos
    private var seleccion: SeleccionTexto?
    private var seleccionDoc = 0
    private var cajasSeleccion: [Int: CajasSeleccionTactil] = [:]
    private var gesto: GestoSeleccion?
    private let letrasRecientes = LetrasRecientes(capacidad: TextoTactil.paginasConLetras)
    private var letrasPedidas = Set<LetrasRecientes.Clave>()
    private var letrasFallidas: [LetrasRecientes.Clave: Int] = [:]
    private var bordesPaginas: [LetrasRecientes.Clave: BordesPagina] = [:]
    private var bordesPedidos = Set<LetrasRecientes.Clave>()
    // 0.59: desplazar al llegar al borde arrastrando el dedo (como en el Mac, 0.42): el dedo en lo que se ve (puntos de la
    // pantalla desde su esquina de arriba a la izquierda), lo que va haciendo y su reloj (60 vueltas por segundo)
    private var dedoEnVista: CGPoint?
    private var enBorde: EnBordeTactil?
    private var relojBorde: Timer?
    // 0.59: buscar (como en el Mac, 0.29): cada hallazgo con su página y sus recuadros en la página vista, los de cada
    // página, el actual y la búsqueda que está recorriendo el documento
    private var encontrados: [EncontradoTactil] = []
    private var porPagina: [Int: [Int]] = [:]
    private var encontradoActual = -1
    private var busqueda: BusquedaTactil?
    // 0.59: los enlaces (como en el Mac, 0.47): los de las páginas tocadas, con su geometría, los pedidos y los que fallaron;
    // un toque que llegó antes que los enlaces de su página (se sigue al llegar, si es en menos de `esperaToque`); y la vista
    // previa: de qué enlace es y si salió al mantener pulsado (hasta soltar, el dedo no selecciona)
    private var enlacesPaginas: [LetrasRecientes.Clave: (generacion: Int, geometria: GeometriaPagina, enlaces: [EnlacePDF])] = [:]
    private var enlacesPedidos = Set<LetrasRecientes.Clave>()
    private var enlacesFallidos: [LetrasRecientes.Clave: Int] = [:]
    private var toquePendiente: (doc: Int, generacion: Int, pagina: Int, punto: CGPoint, t0: Double)?
    private var previaDe: EnlaceTactil?
    private var previaMantenida = false
    /// 0.59: lo más que se espera a los enlaces de una página para seguir un toque (ms; en el Mac, 1000 con el ratón encima
    /// desde antes: aquí se piden al empezar a tocar)
    static let esperaToque: Double = 1500
    // 0.60: las marcas: la elegida (de qué pestaña y su id) y el color del pincel (el último elegido, que se recuerda)
    private var elegida: (doc: Int, id: String)?
    private var colorPincel = MarcasTactil.colorRecordado(UserDefaults.standard.string(forKey: MarcasTactil.claveColor)) {
        didSet { UserDefaults.standard.set(colorPincel, forKey: MarcasTactil.claveColor) }
    }
    /// 0.60: las páginas de cada tanda al leer las marcas (como MesaLectura.paginasPorTandaMarcas)
    static let paginasPorTandaMarcas = 16
    // 0.60.1: la paleta, como la de mesa.js: la herramienta (al abrir la app, Seleccionar), el modo del Resaltador y el
    // tamaño de la letra de los cuadros nuevos (recordados; el color, colorPincel); el cuadro de texto en el que se escribe; la
    // nota o el cuadro que se arrastra; lo destacado tras deshacer o rehacer; y lo escrito en un cuadro, aparte del historial
    // de las marcas (⌘Z, mientras se escribe, deshace lo escrito, como en el Mac)
    private(set) var herramienta = "seleccionar"
    private var modoPincel = HerramientasTactil.modoRecordado(UserDefaults.standard.string(forKey: HerramientasTactil.claveModo)) {
        didSet { UserDefaults.standard.set(modoPincel, forKey: HerramientasTactil.claveModo) }
    }
    private var tamanoTexto = HerramientasTactil.tamanoRecordado(UserDefaults.standard.double(forKey: HerramientasTactil.claveTamano)) {
        didSet { UserDefaults.standard.set(Double(tamanoTexto), forKey: HerramientasTactil.claveTamano) }
    }
    /// 0.61: el color y el grosor del Lápiz (recordados), la herramienta de antes de elegirlo (el doble toque del Pencil y
    /// apretarlo vuelven a ella) y las páginas cuya geometría se ha pedido para escribir en ellas
    private var colorLapiz = LapizTactil.colorRecordado(UserDefaults.standard.string(forKey: LapizTactil.claveColor)) {
        didSet { UserDefaults.standard.set(colorLapiz, forKey: LapizTactil.claveColor) }
    }
    private var grosorLapiz = LapizTactil.grosorRecordado(UserDefaults.standard.string(forKey: LapizTactil.claveGrosor)) {
        didSet { UserDefaults.standard.set(grosorLapiz, forKey: LapizTactil.claveGrosor) }
    }
    private var antesDelLapiz = "seleccionar"
    private var geometriasPedidas = Set<String>()
    private var escritura: EscrituraTactil?
    private var arrastre: ArrastreTactil?
    private var vezMovida = 0
    private var destacada: (doc: Int, id: String)?
    private var vezDestacada = 0
    let deshacerEscritura = UndoManager()
    private var observadorTeclado: NSObjectProtocol?
    /// 0.60.1: lo que dura el contorno de lo deshecho o rehecho (MesaLectura.destacadaDura)
    static let destacadaDura: TimeInterval = 1.5

    /// 0.60.1: el cuadro de texto en el que se escribe (editorTexto de mesa.js): de qué pestaña, su página y su geometría, su
    /// esquina de arriba a la izquierda (espacio del PDF), el ancho fijo (uno ensanchado; nil: el de su texto), la letra, el
    /// cuadro que se cambia (nil: uno nuevo) y su editor
    fileprivate final class EscrituraTactil {
        let doc: Int
        let pagina: Int
        let geometria: GeometriaPagina
        let arriba: CGPoint
        let ancho: CGFloat?
        var tam: CGFloat
        let id: String?
        let editor: EditorTextoTactil

        init(doc: Int, pagina: Int, geometria: GeometriaPagina, arriba: CGPoint, ancho: CGFloat?, tam: CGFloat, id: String?,
             editor: EditorTextoTactil) {
            self.doc = doc
            self.pagina = pagina
            self.geometria = geometria
            self.arriba = arriba
            self.ancho = ancho
            self.tam = tam
            self.id = id
            self.editor = editor
        }
    }

    /// 0.60.1: una nota o un cuadro de texto que se arrastra, o un cuadro que se ensancha por su asa (como el arrastre de
    /// MesaMac): de qué pestaña, la marca como estaba, su página y su geometría, si se ensancha, dónde empezó el dedo (en el
    /// lienzo), la marca donde va ahora y su imagen (la de PintorMarcas, encima de la página mientras dura)
    fileprivate struct ArrastreTactil {
        let doc: Int
        let original: MarcaPDF
        let pagina: Int
        let geometria: GeometriaPagina
        let ensanchar: Bool
        let inicio: CGPoint
        var actual: MarcaPDF
        var imagen: CGImage?
    }

    /// 0.60.1: cómo acabó dejar una marca como dice un paso del historial
    fileprivate enum ResultadoPaso {
        case hecho
        /// una marca de otro programa que ya no está en el fichero (se quitó al guardar): la Mesa no sabe volver a hacerla
        case otra
    }

    /// 0.59: lo seleccionado de una página, en la página vista, con lo que hace falta para saber si sigue valiendo (como
    /// MesaLectura.CajasSeleccion)
    struct CajasSeleccionTactil: Equatable {
        let tramo: ClosedRange<Int>
        let franja: FranjaColumnas?
        let quitar: IndexSet        // las cabeceras y los pies que no se pintan
        let cuantas: Int
        let cajas: [CGRect]
        let fuera: Int
    }

    /// 0.59: un gesto que selecciona (como Arrastre en el Mac): mantener pulsado, el doble o el triple toque, o un asa. De qué
    /// pestaña, desde cuándo y cómo se hizo (para el registro); la unidad (palabras, párrafos o letras); dónde empezó (la
    /// página y el punto en la página vista, y el dedo en la vista) y, cuando están las letras de esa página, la letra del
    /// ancla y su unidad (con un asa, el otro extremo de lo seleccionado, que no se mueve); el foco, donde está el dedo; y si
    /// ya se soltó. En el doble toque, dónde hacer zoom si no cae sobre el texto (el doble toque de la 0.58); al mantener
    /// pulsado en un signo o un blanco, desde esa letra (en el Mac, el doble clic ahí no hace nada)
    fileprivate struct GestoSeleccion {
        let doc: Int
        let generacion: Int
        let t0: Double
        let como: String
        let unidad: UnidadSeleccion
        let paginaAncla: Int
        let puntoAncla: CGPoint
        let inicioEnVista: CGPoint
        var ancla: LetraDePagina? = nil
        var rangoAncla: ClosedRange<Int>? = nil
        var comoAncla = ""
        var sinTexto = false
        var sinUnidad = false
        var lejos = false
        var foco: (pagina: Int, punto: CGPoint)? = nil
        var focoListo = false
        var comoFoco = ""
        var suelto = false
        var zoomSiNada: CGPoint? = nil
        var letraSiNoHayPalabra = false

        init(doc: Int, generacion: Int, como: String, unidad: UnidadSeleccion, paginaAncla: Int, puntoAncla: CGPoint,
             inicioEnVista: CGPoint) {
            self.doc = doc
            self.generacion = generacion
            self.t0 = Medidas.ahora()
            self.como = como
            self.unidad = unidad
            self.paginaAncla = paginaAncla
            self.puntoAncla = puntoAncla
            self.inicioEnVista = inicioEnVista
        }
    }

    /// 0.59: el desplazamiento al llegar al borde en marcha (como EnBorde en el Mac): hacia dónde va en cada eje (+1 abajo o
    /// a la derecha, −1 arriba o a la izquierda, 0 nada) y desde cuándo, la última vuelta del reloj, lo que quedó por mover
    /// por el encaje al píxel (en puntos del lienzo) y, para el registro, cuándo empezó, lo desplazado (puntos de la
    /// pantalla), la velocidad más alta, hacia dónde fue y la página de arriba al empezar. Los instantes, en milisegundos de
    /// `Medidas.ahora()`
    fileprivate struct EnBordeTactil {
        var sentidoX = 0
        var sentidoY = 0
        var desdeX = 0.0
        var desdeY = 0.0
        var ultimo: Double
        var resto = CGPoint.zero
        let t0: Double
        var puntos: CGFloat = 0
        var vMax: CGFloat = 0
        var hacia = Set<String>()
        let paginaDesde: Int

        init(ahora: Double, paginaDesde: Int) {
            ultimo = ahora
            t0 = ahora
            self.paginaDesde = paginaDesde
        }
    }

    /// 0.59: un sitio donde está lo buscado: su página y sus recuadros en la página vista (como Encontrado en el Mac)
    fileprivate struct EncontradoTactil {
        let pagina: Int
        let cajas: [CGRect]
    }

    /// 0.59: la búsqueda que está recorriendo el documento (como BusquedaEnCurso en el Mac); `listo`, al acabar: cuántos hay
    /// y cuál se ve. Sin el texto buscado: solo su consulta plegada (Busqueda.consulta), que no va al registro
    fileprivate final class BusquedaTactil {
        let doc: Int
        let generacionPestana: Int
        let consulta: [Unicode.Scalar]
        let listo: (Int, Int) -> Void
        let inicio: Double
        var siguiente = 1
        var encontrados: [EncontradoTactil] = []
        var desdeTexto = 0          // páginas resueltas con el texto guardado (R7), sin cargarlas en PDFium
        var desdePDFium = 0         // páginas cargadas en PDFium
        var sinLetras = 0           // páginas sin ninguna letra (escaneadas sin texto reconocido)
        var fallos = 0

        init(doc: Int, generacionPestana: Int, consulta: [Unicode.Scalar], listo: @escaping (Int, Int) -> Void, inicio: Double) {
            self.doc = doc
            self.generacionPestana = generacionPestana
            self.consulta = consulta
            self.listo = listo
            self.inicio = inicio
        }
    }

    /// 0.59: un enlace de una página de una pestaña (como EnlaceEn en el Mac)
    fileprivate struct EnlaceTactil: Equatable {
        let doc: Int
        let generacion: Int
        let pagina: Int
        let enlace: EnlacePDF
    }

    init(vista: VistaLecturaTactil) {
        self.vista = vista
        vista.alMoverse = { [weak self] in self?.movido() }
        vista.alEmpezarZoom = { [weak self] in self?.empezarZoom() }
        vista.alAcabarZoom = { [weak self] in self?.zoomAcabado() }
        vista.alCambiarTamano = { [weak self] in self?.tamanoCambiado() }
        vista.lienzo.imagenDe = { [weak self] p in self?.imagenPara(p) }
        vista.lienzo.trozosDe = { [weak self] p in self?.trozosPara(p) }
        // 0.59: lo seleccionado, lo hallado y los gestos (VistaLecturaTactil solo dice dónde: aquí se decide qué se hace)
        vista.lienzo.seleccionDe = { [weak self] p in self?.recuadrosSeleccion(p) ?? [] }
        vista.lienzo.hallazgosDe = { [weak self] p in self?.marcasBusqueda(p) ?? [] }
        vista.alEmpezarToque = { [weak self] c in self?.empiezaToque(c) }
        vista.alTocar = { [weak self] c in self?.tocar(c) }
        vista.alDobleToque = { [weak self] c in self?.dobleToque(c) }
        vista.alTripleToque = { [weak self] c in self?.tripleToque(c) }
        vista.alMantener = { [weak self] estado, c, enVista in self?.mantener(estado, c, enVista) }
        vista.alArrastrarAsa = { [weak self] inicio, estado, c, enVista in self?.arrastrarAsa(inicio, estado, c, enVista) }
        vista.asasDe = { [weak self] in
            guard let self = self else { return (inicio: nil, fin: nil) }
            return self.lineasAsas()
        }
        vista.opcionesMenu = { [weak self] in self?.opcionesMenu() ?? [] }      // 0.60
        vista.alElegirOpcion = { [weak self] a in self?.elegirOpcion(a) }
        vista.lienzo.adornosDe = { [weak self] p in self?.adornosMarcas(p) ?? [] }
        vista.alVolver = { [weak self] in self?.volver(como: "el botón") }
        vista.alPulsarPrevia = { [weak self] in self?.pulsarPrevia() }
        // 0.60.1: la paleta, el pincel, arrastrar la nota o el cuadro elegidos y deshacer y rehacer
        vista.paleta.alPulsar = { [weak self] h in self?.pulsarHerramienta(h) }
        vista.paleta.alResaltador = { [weak self] m, c in self?.elegirResaltador(m, c) }
        vista.paleta.alDeshacer = { [weak self] in self?.deshacer() }
        vista.paleta.alRehacer = { [weak self] in self?.rehacer() }
        vista.alPincel = { [weak self] estado, inicio, c, enVista in self?.pincelar(estado, inicio, c, enVista) }
        vista.puedeMover = { [weak self] c in self?.queMover(c) != nil }
        vista.alMover = { [weak self] estado, inicio, c, enVista in self?.moverElegida(estado, inicio, c, enVista) }
        // 0.61: el lápiz: cada trazo, el menú del Lápiz de la paleta, lo escrito que pinta la Mesa en cada página, apretar el
        // Pencil Pro, su doble toque y la sombra de la punta
        vista.alTrazo = { [weak self] puntos in self?.trazoNuevo(puntos, hora: Medidas.ahora()) }
        vista.paleta.alLapiz = { [weak self] c, g in self?.elegirLapiz(c, g) }
        vista.lienzo.trazosDe = { [weak self] p in self?.trazosPagina(p) }
        vista.alApretarLapiz = { [weak self] accion, donde in self?.accionDelPencil(accion, donde, como: "apretar") }
        vista.alDobleToqueLapiz = { [weak self] accion, donde in self?.accionDelPencil(accion, donde, como: "doble toque") }
        vista.sombraDe = { [weak self] in self?.sombraLapiz() }
        deshacerEscritura.levelsOfUndo = 200
        escucharAvisos()
        escucharHistorial()
        ponerPaleta()
    }

    // MARK: - Pestañas

    /// Las pestañas, en su orden, con su título (desde la 0.60, con « •» si tiene marcas sin guardar)
    var lista: [(n: Int, titulo: String)] {
        var res: [(n: Int, titulo: String)] = []
        for n in orden {
            if let t = pestanas[n] { res.append((n: n, titulo: t.titulo + (t.diario.vacio && !t.pendienteICloud ? "" : " •"))) }
        }
        return res
    }

    /// Las rutas de los PDF abiertos (para marcarlos en la lista)
    var rutasAbiertas: Set<String> {
        var res = Set<String>()
        for t in pestanas.values {
            res.insert(MesaTactil.ruta(t.url))
            if let o = t.origen {               // 0.61.1: las de iCloud, por su fichero de allí y su copia
                res.insert(MesaTactil.ruta(o.original))
                res.insert(MesaTactil.ruta(o.destino))
            }
        }
        return res
    }

    /// 0.61.1: abre un PDF de la carpeta de iCloud: lo trae a la caché de la app (si aún no está en el iPad, iCloud lo
    /// descarga: puede tardar) y abre esa copia en una pestaña, que recuerda de dónde viene. Si ya tiene pestaña (él o su
    /// copia), esa
    func abrirICloud(_ d: DocumentoICloud, listo: @escaping (Int?) -> Void) {
        let r = MesaTactil.ruta(d.url)
        for t in pestanas.values {
            guard let o = t.origen else { continue }
            if MesaTactil.ruta(o.original) == r || MesaTactil.ruta(o.destino) == r {
                listo(t.n)
                return
            }
        }
        guard let carpeta = ICloudTactil.carpeta() else {
            alAvisar("No se puede entrar en la carpeta de iCloud", "Elígela otra vez en la lista de documentos.")
            listo(nil)
            return
        }
        guard !abriendo.contains(r) else { return }
        abriendo.insert(r)
        let local = ICloudTactil.cache(para: d.url)
        let t0 = Medidas.ahora()
        ICloudTactil.cola.async { [weak self] in
            let error = ICloudTactil.traer(d.url, carpeta: carpeta, a: local)
            let destino = ICloudTactil.dentro(carpeta) { ICloudTactil.destino(de: d.url) }
            let ms = Medidas.ahora() - t0
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.abriendo.remove(r)
                if let e = error {
                    RegistroTactil.anotar("icloud traer: no se pudo en \(Medidas.ms(ms))")
                    self.alAvisar("No se ha podido traer «\(d.nombre)» de iCloud", e)
                    listo(nil)
                    return
                }
                RegistroTactil.anotar("icloud traer: " + (d.descargado ? "ya estaba en el iPad" : "descargado") + " en \(Medidas.ms(ms))")
                let origen = OrigenICloud(carpeta: carpeta, original: d.url, destino: destino, enCopia: ICloudTactil.esCopia(d.url))
                self.abrir(local) { [weak self] n in
                    if let n = n, let t = self?.pestanas[n] {
                        t.origen = origen
                        self?.alCambiar()
                    }
                    listo(n)
                }
            }
        }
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
        empezarMarcas(t)        // 0.60
        return n
    }

    /// Pone la lectura en pantalla con la pestaña `n`, donde se dejó y con su zoom
    func mostrar(_ n: Int) {
        guard let t = pestanas[n] else { return }
        if actual == n && lecturaVisible {
            alCambiar()
            return
        }
        // 0.60.1: lo escrito en un cuadro, al diario (antes de guardar la pestaña que se deja); lo que se arrastraba, en su sitio
        terminarTexto()
        acabarArrastre(cancelado: true)
        // 0.59: como en el Mac, lo seleccionado y lo hallado no pasan a otra pestaña, ni la vista previa ni un toque pendiente
        if seleccionDoc != n { borrarSeleccion() }
        dejarBusqueda()
        quitarPrevia()
        toquePendiente = nil
        if let a = actual, a != n {
            guardarSiHace(a, motivo: "al dejar la pestaña")       // 0.60: como Acrobat, al salir del documento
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
        ponerBotonVolver(t)     // 0.59: el de esta pestaña, si tiene adónde volver
        var linea = "lectura mostrar doc=\(n) página \(t.pagina) zoom \(RegistroTactil.dos(vista.zoom))"
        if t.documento == nil { linea += " (vaciada: se ve la foto y se reabre)" }
        RegistroTactil.anotar(linea)
        actualizarALaVista()
        vista.actualizarLienzo()
        pedirDibujos()
        ponerPaleta()           // 0.60.1: con el historial de esta pestaña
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
        terminarTexto()                         // 0.60.1
        acabarArrastre(cancelado: true)
        // 0.59: lo seleccionado, lo hallado, la vista previa y un toque pendiente, fuera (como en el Mac sin pestaña)
        borrarSeleccion()
        dejarBusqueda()
        quitarPrevia()
        toquePendiente = nil
        if let a = actual { guardarSiHace(a, motivo: "al volver a la lista") }       // 0.60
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
        refrescarHistorial()                    // 0.60.1
        alCambiar()
    }

    /// Cierra una pestaña: fuera sus imágenes del cupo y su documento de PDFium. Desde la 0.60, lo que tenga sin guardar se
    /// pierde: antes, guardarAntesDeCerrar
    func cerrar(_ n: Int) {
        guard let t = pestanas.removeValue(forKey: n) else { return }
        orden.removeAll { $0 == n }
        t.lecturaMarcas += 1                                                  // 0.60: la lectura de sus marcas, fuera
        if elegida?.doc == n { elegida = nil }
        // 0.60.1: su historial, lo que se escribía o se arrastraba en ella y lo destacado
        t.deshacer.removeAllActions()
        if escritura?.doc == n {
            vista.quitarEditor()
            deshacerEscritura.removeAllActions()
            escritura = nil
        }
        if arrastre?.doc == n {
            arrastre = nil
            vista.lienzo.ponerMovida(nil, en: .zero)
        }
        if destacada?.doc == n { destacada = nil }
        if !t.diario.vacio {
            RegistroTactil.anotar("lectura cerrar doc=\(n): sin guardar sus marcas (\(MarcasTactil.resumen(t.diario)))")
        }
        let esperan = t.alGuardar
        t.alGuardar = []
        for l in esperan { l(.fallo("La pestaña se ha cerrado antes de acabar de guardar.")) }
        // 0.59: lo suyo de seleccionar, buscar y los enlaces (como MesaLectura.cerrar)
        if actual == n || busqueda?.doc == n { dejarBusqueda() }
        if seleccionDoc == n || gesto?.doc == n { borrarSeleccion() }
        letrasRecientes.soltar(doc: n)                                       // R6
        soltarBordes(doc: n)
        enlacesPaginas = enlacesPaginas.filter { $0.key.doc != n }
        enlacesFallidos = enlacesFallidos.filter { $0.key.doc != n }
        letrasFallidas = letrasFallidas.filter { $0.key.doc != n }
        if toquePendiente?.doc == n { toquePendiente = nil }
        if previaDe?.doc == n { quitarPrevia() }
        if actual == n { vista.ponerVolver(pagina: nil) }
        t.plegados = [:]                                                     // R7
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
        refrescarHistorial()                    // 0.60.1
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
        let version = pestanas[k.doc]?.versionMarcas[k.pagina] ?? 0       // 0.60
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
                self?.llego(k, generacion, version, imagen, fallo)
            }
        }
    }

    private func llego(_ k: ClaveImagen, _ generacion: Int, _ version: Int, _ imagen: CGImage?, _ fallo: String?) {
        if enCamino[k] == generacion { enCamino.removeValue(forKey: k) }
        defer { despachar() }       // lo siguiente de la cola
        // R3: de una pestaña cerrada, vaciada o reabierta después de pedirla, no vale
        guard let t = pestanas[k.doc], t.generacion == generacion, t.documento != nil else { return }
        // 0.60: pedida antes de que cambiaran las marcas de su página, tampoco: se pide otra vez
        guard version == (t.versionMarcas[k.pagina] ?? 0) else {
            if actual == k.doc && lecturaVisible { pedirDibujos() }
            return
        }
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
        if escritura != nil { colocarEditor() }         // 0.60.1: el cuadro que se escribe va con la página
        // 0.59: lo seleccionado de las páginas que entran en la zona (como en el Mac) y, con lo que se ve movido, fuera la
        // vista previa de un enlace y el menú de edición (un toque en lo seleccionado lo saca otra vez)
        if seleccion != nil { refrescarSeleccion() }
        if previaDe != nil || vista.hayPrevia { quitarPrevia() }
        vista.ocultarMenu()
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
        if herramienta == "lapiz" { pedirGeometriasVisibles() }     // 0.61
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
        if escritura != nil { colocarEditor() }         // 0.60.1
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
        // 0.59: como en el Mac, R7 y R6 fuera (lo seleccionado se queda: sus recuadros siguen valiendo), y sus bordes y enlaces
        t.plegados = [:]
        letrasRecientes.soltar(doc: n)
        soltarBordes(doc: n)
        enlacesPaginas = enlacesPaginas.filter { $0.key.doc != n }
        if gesto?.doc == n {
            gesto = nil
            pararBorde()
        }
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
        // 0.60: lo que sigue sin guardar, al documento nuevo, antes de que dibuje nada (la cola del motor va en orden); si se
        // guardó mientras se reabría, lo abierto puede ser el fichero de antes: otra vez
        if !t.diario.vacio {
            let diario = t.diario
            MotorPDFium.compartido.en { d.ponerDiario(diario, paginas: nil) }
        }
        if t.reabrirTrasGuardar {
            t.reabrirTrasGuardar = false
            reabrirGuardado(t)
            return
        }
        if cambio {
            t.fotos = [:]
            if seleccionDoc == n { borrarSeleccion() }     // 0.59: sus letras eran las del fichero de antes
        }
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
            if seleccion != nil, seleccionDoc == n { refrescarSeleccion() }     // 0.59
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
            letrasRecientes.soltarTodo(salvo: aLaVista)     // 0.59, R6
            soltarBordes(salvo: aLaVista)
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

    // MARK: - Seleccionar (0.59; como MesaLectura en el Mac, 0.40–0.46, con los gestos de iPadOS)

    /// Si hay algo seleccionado en la pestaña a la vista (el menú de edición y ⌘C)
    var haySeleccion: Bool {
        guard let n = actual else { return false }
        return seleccion != nil && lecturaVisible && seleccionDoc == n
    }

    /// La página (desde 1) que contiene un punto del lienzo; nil fuera de las páginas
    private func paginaEn(_ t: PestanaTactil, _ c: CGPoint) -> Int? {
        guard let p = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos), t.disposicion.marco(p).contains(c) else {
            return nil
        }
        return p
    }

    /// Un dedo empieza a tocar una página: se piden ya sus enlaces y sus letras, para que el gesto que sea (un toque en un
    /// enlace, el doble toque, mantener pulsado) los tenga al reconocerse (el toque espera a saber que no es un doble toque)
    private func empiezaToque(_ c: CGPoint) {
        guard lecturaVisible, let t = pestanaActual(), t.documento != nil, let p = paginaEn(t, c) else { return }
        pedirEnlaces(t, p)
        if letrasFallidas[LetrasRecientes.Clave(doc: t.n, pagina: p)] != t.generacion { pedirLetras(t, p) }
    }

    /// Un toque. Con la vista previa de un enlace, solo la quita. Con algo seleccionado, en ello saca o quita el menú de
    /// edición y fuera de ello lo quita (como en iPadOS, ese toque no hace más). Si no, sigue el enlace que haya: los de otra
    /// página, a su sitio; las webs, preguntando antes (`seguir`); desde la 0.60, sin enlace, elige la marca de debajo o
    /// suelta la elegida (`tocarMarca`). Si los enlaces de la página aún no han llegado, al llegar
    private func tocar(_ c: CGPoint) {
        toquePendiente = nil
        if escritura != nil {
            terminarTexto()         // 0.60.1: tocar fuera del cuadro que se escribe lo acaba (el clic fuera, en el Mac)
            return
        }
        if previaDe != nil || vista.hayPrevia {
            quitarPrevia()
            return
        }
        guard lecturaVisible, let t = pestanaActual(), t.documento != nil else { return }
        if seleccion != nil {
            if seleccionDoc == t.n, let p = paginaEn(t, c), let cs = cajasSeleccion[p] {
                let m = t.disposicion.marco(p)
                if TextoTactil.enSeleccion(CGPoint(x: c.x - m.minX, y: c.y - m.minY), cajas: cs.cajas) {
                    if vista.hayMenu {
                        vista.ocultarMenu()
                    } else {
                        mostrarMenu()
                    }
                    return
                }
            }
            borrarSeleccion()
            return
        }
        guard let p = paginaEn(t, c) else {
            soltarElegida()
            return
        }
        let m = t.disposicion.marco(p)
        let enPagina = CGPoint(x: c.x - m.minX, y: c.y - m.minY)
        if enlacesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: p)]?.generacion == t.generacion {
            if let x = enlaceEn(t, p, enPagina), x.enlace.seSigue {
                soltarElegida()
                seguir(x, t)
            } else {
                tocarSinEnlace(t, c)    // 0.60: sin enlace, la marca de debajo (como en el Mac); 0.60.1: o la herramienta
            }
            return
        }
        toquePendiente = (doc: t.n, generacion: t.generacion, pagina: p, punto: enPagina, t0: Medidas.ahora())
        pedirEnlaces(t, p)
    }

    /// El doble toque: sobre el texto, la palabra (Clics.palabra, como el doble clic del Mac); fuera del texto (el margen, el
    /// gris de entre las páginas, una página sin texto), el zoom de la 0.58. Si las letras de la página aún no han llegado, se
    /// decide al llegar (`actualizarSeleccion`)
    private func dobleToque(_ c: CGPoint) {
        toquePendiente = nil
        quitarPrevia()
        terminarTexto()
        // 0.60.1: en una marca, abrirla (abrirMarca de mesa.js: el doble clic): en un cuadro de texto, escribir; en una nota o
        // en una de renglones, su comentario
        if lecturaVisible, let t = pestanaActual(), t.documento != nil, let m = marcaEn(t, c) {
            borrarSeleccion()
            elegida = (doc: t.n, id: m.id)
            vista.lienzo.recuadrosCambiados()
            abrirMarca(t, m)
            return
        }
        guard lecturaVisible, let t = pestanaActual(), t.documento != nil, let p = paginaEn(t, c) else {
            borrarSeleccion()
            vista.zoomPorDobleToque(en: c)
            return
        }
        empezarGesto(t, p, c, como: "doble toque", unidad: .palabra, zoomSiNada: true)
    }

    /// El triple toque: el párrafo (Clics.parrafo, con las reglas de copiar; en una tabla, la celda), como el triple clic
    private func tripleToque(_ c: CGPoint) {
        toquePendiente = nil
        quitarPrevia()
        terminarTexto()             // 0.60.1
        guard lecturaVisible, let t = pestanaActual(), t.documento != nil, let p = paginaEn(t, c) else {
            borrarSeleccion()
            return
        }
        empezarGesto(t, p, c, como: "triple toque", unidad: .parrafo, zoomSiNada: false)
    }

    /// Un doble o un triple toque: lo seleccionado de antes, fuera, y un gesto ya soltado en el punto, que se resuelve en
    /// cuanto están las letras de la página
    private func empezarGesto(_ t: PestanaTactil, _ p: Int, _ c: CGPoint, como: String, unidad: UnidadSeleccion, zoomSiNada: Bool) {
        borrarSeleccion()
        let m = t.disposicion.marco(p)
        let enPagina = CGPoint(x: c.x - m.minX, y: c.y - m.minY)
        var g = GestoSeleccion(doc: t.n, generacion: t.generacion, como: como, unidad: unidad, paginaAncla: p,
                               puntoAncla: enPagina, inicioEnVista: .zero)
        g.foco = (pagina: p, punto: enPagina)
        g.suelto = true
        if zoomSiNada { g.zoomSiNada = c }
        gesto = g
        pedirLetras(t, p)
        actualizarSeleccion()
    }

    /// Mantener pulsado (en el simulador, el clic sostenido): al empezar, la palabra (o, en un enlace de otra página, la
    /// vista previa de su destino); moviendo el dedo, por palabras, desplazando al llegar al borde; al soltarlo, el menú de
    /// edición
    private func mantener(_ estado: UIGestureRecognizer.State, _ c: CGPoint, _ enVista: CGPoint) {
        switch estado {
        case .began:
            if HerramientasTactil.conPincel(herramienta) {
                // 0.60.1: con el pincel, mantener pulsado y arrastrar es como arrastrar sin esperar: por letras
                previaMantenida = false
                empezarPincel(c, c, enVista)
            } else {
                empezarMantener(c, enVista)
            }
        case .changed:
            if previaMantenida { return }
            arrastrar(c, enVista)
        case .ended, .cancelled, .failed:
            if previaMantenida {
                previaMantenida = false
                return
            }
            soltarDedo()
        default:
            break
        }
    }

    private func empezarMantener(_ c: CGPoint, _ enVista: CGPoint) {
        toquePendiente = nil
        previaMantenida = false
        quitarPrevia()
        terminarTexto()             // 0.60.1
        borrarSeleccion()
        guard lecturaVisible, let t = pestanaActual(), t.documento != nil, let p = paginaEn(t, c) else { return }
        let m = t.disposicion.marco(p)
        let enPagina = CGPoint(x: c.x - m.minX, y: c.y - m.minY)
        // en un enlace de otra página del documento, su vista previa (si sus enlaces ya llegaron: se piden al empezar a tocar)
        if let x = enlaceEn(t, p, enPagina), Enlaces.interno(x.enlace) {
            previaMantenida = true
            pedirPrevia(x)
            return
        }
        var g = GestoSeleccion(doc: t.n, generacion: t.generacion, como: "mantener pulsado", unidad: .palabra, paginaAncla: p,
                               puntoAncla: enPagina, inicioEnVista: enVista)
        g.foco = (pagina: p, punto: enPagina)
        g.letraSiNoHayPalabra = true
        gesto = g
        dedoEnVista = enVista
        pedirLetras(t, p)
        actualizarSeleccion()
    }

    /// Un asa: al empezar, un gesto por letras con el otro extremo de lo seleccionado de ancla (no se mueve); el dedo lleva
    /// el extremo del asa, desplazando al llegar al borde; al soltarla, el menú de edición
    private func arrastrarAsa(_ inicio: Bool, _ estado: UIGestureRecognizer.State, _ c: CGPoint, _ enVista: CGPoint) {
        switch estado {
        case .began:
            vista.ocultarMenu()
            pararBorde()
            guard let s = seleccion, lecturaVisible, let t = pestanaActual(), seleccionDoc == t.n, t.documento != nil else { return }
            let fija = inicio ? s.hasta : s.desde
            var g = GestoSeleccion(doc: t.n, generacion: t.generacion, como: inicio ? "asa del principio" : "asa del final",
                                   unidad: .letra, paginaAncla: fija.pagina, puntoAncla: .zero, inicioEnVista: enVista)
            g.ancla = fija
            g.rangoAncla = fija.indice...fija.indice
            g.comoAncla = "el otro extremo"
            gesto = g
            arrastrar(c, enVista)
        case .changed:
            arrastrar(c, enVista)
        case .ended, .cancelled, .failed:
            soltarDedo()
        default:
            break
        }
    }

    /// El dedo se mueve con un gesto en marcha: el foco y, si está junto a un borde, desplazar (mirarBorde)
    private func arrastrar(_ c: CGPoint, _ enVista: CGPoint) {
        guard let g = gesto, !g.suelto else { return }
        dedoEnVista = enVista
        moverFoco(c)
        mirarBorde()
    }

    /// El foco: el punto de la página más cercana, dentro de lo que se ve, y lo seleccionado va del ancla a él. Lo llaman el
    /// dedo y el reloj del borde, con el mismo sitio de la pantalla en lo que se ve después de desplazar
    private func moverFoco(_ c0: CGPoint) {
        guard var g = gesto, !g.suelto, let t = pestanaActual(), t.n == g.doc, t.generacion == g.generacion else { return }
        let c = Seleccion.dentro(c0, de: vista.zonaVisible)
        if let q = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos) {
            let m = t.disposicion.marco(q)
            g.foco = (pagina: q, punto: CGPoint(x: c.x - m.minX, y: c.y - m.minY))
            pedirLetras(t, q)
        }
        gesto = g
        actualizarSeleccion()
    }

    /// El dedo se levanta: el gesto se acaba en cuanto estén las letras que falten (normalmente, ya)
    private func soltarDedo() {
        pararBorde()
        dedoEnVista = nil
        guard var g = gesto, !g.suelto else { return }
        g.suelto = true
        gesto = g
        actualizarSeleccion()
    }

    /// Con las letras que haya, como MesaLectura.actualizarSeleccion: la del ancla (una vez; con su palabra o su párrafo) y la
    /// del foco; lo seleccionado, al lienzo, por unidades (Clics.extremos) y con la franja de la regla de columnas si las dos
    /// van en la misma página. Si la página del foco aún no tiene sus letras, se queda lo de antes hasta que lleguen. Con el
    /// dedo ya levantado y todo resuelto: el registro, el menú de edición y las asas; o, en un doble toque fuera del texto,
    /// el zoom
    private func actualizarSeleccion() {
        guard var g = gesto else { return }
        guard let t = pestanas[g.doc], t.generacion == g.generacion, t.documento != nil, actual == g.doc, lecturaVisible else {
            gesto = nil
            pararBorde()
            return
        }
        if g.ancla == nil, !g.sinTexto, !g.sinUnidad, let tp = letrasRecientes.letras(doc: g.doc, pagina: g.paginaAncla) {
            if let r = Seleccion.letra(en: tp.geometria.aPDF(g.puntoAncla), letras: tp.letras) {
                if g.unidad != .letra {
                    let lejos = r.como.hasPrefix("la más cercana")
                    if !lejos, let tr = letrasRecientes.trozos(doc: g.doc, pagina: g.paginaAncla),
                       let u = Clics.unidad(g.unidad, letras: tp.letras, trozos: tr, r.indice) {
                        g.rangoAncla = u
                        g.ancla = LetraDePagina(pagina: g.paginaAncla, indice: r.indice)
                        g.comoAncla = r.como
                    } else if !lejos && g.letraSiNoHayPalabra {
                        g.rangoAncla = r.indice...r.indice
                        g.ancla = LetraDePagina(pagina: g.paginaAncla, indice: r.indice)
                        g.comoAncla = r.como + ", sin palabra"
                    } else {
                        g.sinUnidad = true
                        g.lejos = lejos
                    }
                } else {
                    g.ancla = LetraDePagina(pagina: g.paginaAncla, indice: r.indice)
                    if g.comoAncla.isEmpty { g.comoAncla = r.como }
                    if g.rangoAncla == nil { g.rangoAncla = r.indice...r.indice }
                }
            } else {
                g.sinTexto = true       // un escaneado sin texto reconocido: no hay nada que seleccionar (hasta el OCR)
            }
        }
        g.focoListo = false
        var nueva: SeleccionTexto? = seleccionDoc == g.doc ? seleccion : nil
        if let ancla = g.ancla, let f = g.foco, let tp = letrasRecientes.letras(doc: g.doc, pagina: f.pagina) {
            g.focoListo = true
            if let r = Seleccion.letra(en: tp.geometria.aPDF(f.punto), letras: tp.letras) {
                var anclaSel = ancla
                var focoSel = LetraDePagina(pagina: f.pagina, indice: r.indice)
                // por palabras o por párrafos, de la unidad del ancla a la del foco (fuera de una, su letra)
                if g.unidad != .letra, let ra = g.rangoAncla {
                    var rf = r.indice...r.indice
                    if !r.como.hasPrefix("la más cercana"), let tr = letrasRecientes.trozos(doc: g.doc, pagina: f.pagina),
                       let u = Clics.unidad(g.unidad, letras: tp.letras, trozos: tr, r.indice) {
                        rf = u
                    }
                    let e = Clics.extremos(ancla: (pagina: ancla.pagina, rango: ra), foco: (pagina: f.pagina, rango: rf))
                    anclaSel = e.ancla
                    focoSel = e.foco
                }
                var s = SeleccionTexto(ancla: anclaSel, foco: focoSel)
                if s.desde.pagina == s.hasta.pagina, let tr = letrasRecientes.trozos(doc: g.doc, pagina: s.desde.pagina) {
                    s.franja = Seleccion.franja(de: s, trozos: tr)
                }
                nueva = s
                g.comoFoco = r.como
            }
        }
        if let s = nueva { ponerSeleccion(s, doc: g.doc) }
        let resuelto = g.sinTexto || g.sinUnidad || (g.ancla != nil && (g.foco == nil || g.focoListo))
        guard g.suelto && resuelto else {
            gesto = g
            return
        }
        gesto = nil
        pararBorde()
        if let z = g.zoomSiNada, g.sinTexto || g.lejos {
            vista.zoomPorDobleToque(en: z)      // el doble toque fuera del texto: el zoom de la 0.58
            return
        }
        anotarSeleccion(g)
        if seleccion != nil, seleccionDoc == g.doc { aplicarHerramienta() }     // 0.60.1: la herramienta, o el menú
        vista.colocarAsas()
    }

    /// Lo seleccionado cambia: sus recuadros y el lienzo
    private func ponerSeleccion(_ s: SeleccionTexto, doc: Int) {
        guard s != seleccion || doc != seleccionDoc else { return }
        if doc != seleccionDoc { cajasSeleccion = [:] }
        seleccion = s
        seleccionDoc = doc
        refrescarSeleccion()
    }

    /// Fuera lo seleccionado (y el gesto en curso, con su desplazamiento al borde, y el menú de edición; desde la 0.60, también
    /// la marca elegida)
    private func borrarSeleccion() {
        pararBorde()
        gesto = nil
        vista.ocultarMenu()
        soltarElegida()
        guard seleccion != nil || !cajasSeleccion.isEmpty else {
            vista.colocarAsas()
            return
        }
        seleccion = nil
        refrescarSeleccion()
    }

    /// Esc (y lo que lo necesite desde fuera): fuera lo seleccionado y la vista previa
    func quitarSeleccion() {
        quitarPrevia()
        borrarSeleccion()
    }

    /// Los recuadros de lo seleccionado en las páginas de la zona que lo tocan, como MesaLectura.refrescarSeleccion: los que ya
    /// estaban, si su tramo, su franja y lo que se quita no cambiaron; si no, con las letras y los trozos de la página (si no
    /// están, se piden y se calculan al llegar). Si lo seleccionado pasa de una página a otra, sin las cabeceras ni los pies
    /// (Repetidos.swift): mientras no estén los bordes de la página y de sus vecinas, sin quitar nada (llegan enseguida: con
    /// lo seleccionado en una sola página ya se piden, por si sigue a la de al lado). Después, el lienzo y las asas.
    private func refrescarSeleccion() {
        let antes = cajasSeleccion
        var nuevas: [Int: CajasSeleccionTactil] = [:]
        if let s = seleccion, let t = pestanas[seleccionDoc], actual == seleccionDoc, lecturaVisible {
            guard t.documento != nil else { return }
            let zona = LienzoTactil.zona(visible: vista.zonaVisible)
            let entre = s.desde.pagina != s.hasta.pagina
            for p in t.disposicion.paginas(en: zona) where s.paginas.contains(p) {
                var quitar = IndexSet()
                if entre {
                    if let rangos = rangosRepetidos(t, p) {
                        quitar = Repetidos.quitar(rangos, pagina: p, desde: s.desde, hasta: s.hasta)
                    } else {
                        pedirBordes(t, Array((p - Repetidos.vecinas)...(p + Repetidos.vecinas)))
                    }
                } else {
                    pedirBordes(t, Array((p - Repetidos.vecinas - 1)...(p + Repetidos.vecinas + 1)))
                }
                if let ya = antes[p], s.tramo(pagina: p, cuantas: ya.cuantas) == ya.tramo, ya.franja == s.franja,
                   ya.quitar == quitar {
                    nuevas[p] = ya
                    continue
                }
                guard let tp = letrasRecientes.letras(doc: t.n, pagina: p), let tr = letrasRecientes.trozos(doc: t.n, pagina: p) else {
                    pedirLetras(t, p)
                    continue
                }
                guard let tramo = s.tramo(pagina: p, cuantas: tp.letras.count) else { continue }
                let sel = Seleccion.pagina(letras: tp.letras, trozos: tr, tramo: tramo, franja: s.franja, quitar: quitar)
                nuevas[p] = CajasSeleccionTactil(tramo: tramo, franja: s.franja, quitar: quitar, cuantas: tp.letras.count,
                                                 cajas: sel.cajas.map { tp.geometria.aVista($0) }, fuera: sel.fuera.count)
            }
        }
        cajasSeleccion = nuevas
        var cambio = false
        for (p, v) in nuevas where antes[p]?.cajas != v.cajas { cambio = true }
        for p in antes.keys where nuevas[p] == nil { cambio = true }
        if cambio { vista.lienzo.recuadrosCambiados() }
        vista.colocarAsas()
    }

    /// Lo seleccionado en una página, para el lienzo
    private func recuadrosSeleccion(_ p: Int) -> [CGRect] {
        guard seleccion != nil, actual == seleccionDoc, lecturaVisible else { return [] }
        return cajasSeleccion[p]?.cajas ?? []
    }

    /// Las rayas de las asas, en puntos del lienzo: la del principio en el primer recuadro de la página donde empieza lo
    /// seleccionado y la del final en el último de la página donde acaba (TextoTactil.lineaAsa), si esas páginas están en
    /// la zona; nil la que no
    private func lineasAsas() -> (inicio: CGRect?, fin: CGRect?) {
        guard let s = seleccion, lecturaVisible, let t = pestanaActual(), seleccionDoc == t.n else { return (inicio: nil, fin: nil) }
        var inicio: CGRect? = nil
        var fin: CGRect? = nil
        if let c = cajasSeleccion[s.desde.pagina]?.cajas.first {
            inicio = TextoTactil.lineaAsa(caja: c, marco: t.disposicion.marco(s.desde.pagina), inicio: true)
        }
        if let c = cajasSeleccion[s.hasta.pagina]?.cajas.last {
            fin = TextoTactil.lineaAsa(caja: c, marco: t.disposicion.marco(s.hasta.pagina), inicio: false)
        }
        return (inicio: inicio, fin: fin)
    }

    /// El menú de edición («Copiar»), señalando lo seleccionado que se ve
    private func mostrarMenu() {
        guard let s = seleccion, lecturaVisible, let t = pestanaActual(), seleccionDoc == t.n else { return }
        var union = CGRect.null
        for p in s.paginas {
            guard let cs = cajasSeleccion[p] else { continue }
            let m = t.disposicion.marco(p)
            for r in cs.cajas { union = union.union(r.offsetBy(dx: m.minX, dy: m.minY)) }
        }
        let visible = union.intersection(vista.zonaVisible)
        guard !visible.isNull, visible.width > 0 || visible.height > 0 else { return }
        vista.mostrarMenu(objetivo: vista.lienzo.convert(visible, to: vista))
    }

    /// Lo que se quita de una página al pasar de una a otra (Repetidos.deLaPagina), si están sus bordes y los de sus vecinas;
    /// nil si falta alguno
    private func rangosRepetidos(_ t: PestanaTactil, _ p: Int) -> [ClosedRange<Int>]? {
        guard let propia = bordesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: p)] else { return nil }
        for q in (p - Repetidos.vecinas)...(p + Repetidos.vecinas) where q != p && q >= 1 && q <= t.paginas {
            if bordesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: q)] == nil { return nil }
        }
        return Repetidos.deLaPagina(p, paginas: t.paginas, franjas: { q in
            self.bordesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: q)]?.franjas ?? []
        }, artefactos: propia.artefactos)
    }

    /// Pide al motor los bordes (Repetidos.franjas y los artefactos) de las páginas que no estén ni se hayan pedido ya, de una
    /// vez; al llegar, a `bordesPaginas` (una página que no se puede leer, sin nada) y a lo seleccionado. Después, R2, como
    /// tras cada trabajo del motor
    private func pedirBordes(_ t: PestanaTactil, _ paginas: [Int]) {
        guard let d = t.documento else { return }
        let faltan = paginas.filter { $0 >= 1 && $0 <= t.paginas }.map { LetrasRecientes.Clave(doc: t.n, pagina: $0) }
            .filter { self.bordesPaginas[$0] == nil && !self.bordesPedidos.contains($0) }
        guard !faltan.isEmpty else { return }
        for k in faltan { bordesPedidos.insert(k) }
        let doc = t.n
        let generacion = t.generacion
        let umbral = MesaTactil.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            var hechos: [(clave: LetrasRecientes.Clave, bordes: BordesPagina)] = []
            for k in faltan {
                switch d.textoYArtefactos(pagina: k.pagina) {
                case .success(let r):
                    hechos.append((clave: k, bordes: BordesPagina(franjas: Repetidos.franjas(r.texto), artefactos: r.artefactos)))
                case .failure:
                    hechos.append((clave: k, bordes: BordesPagina(franjas: [], artefactos: IndexSet())))
                }
            }
            _ = d.reciclarSiToca(umbral: umbral)       // R2
            DispatchQueue.main.async {
                guard let self = self else { return }
                for k in faltan { self.bordesPedidos.remove(k) }
                guard let t = self.pestanas[doc], t.generacion == generacion, t.documento != nil else { return }
                if self.bordesPaginas.count + hechos.count > TextoTactil.paginasConBordes {
                    self.soltarBordes(salvo: doc)
                    if self.bordesPaginas.count + hechos.count > TextoTactil.paginasConBordes { self.bordesPaginas = [:] }
                }
                for h in hechos { self.bordesPaginas[h.clave] = h.bordes }
                if self.seleccion != nil, self.seleccionDoc == doc { self.refrescarSeleccion() }
            }
        }
    }

    /// Fuera los bordes de un documento
    private func soltarBordes(doc: Int) {
        bordesPaginas = bordesPaginas.filter { $0.key.doc != doc }
    }

    /// Fuera los bordes de todos los documentos menos uno (o de todos)
    private func soltarBordes(salvo: Int?) {
        bordesPaginas = bordesPaginas.filter { $0.key.doc == salvo }
    }

    /// Pide al motor las letras de una página si no están ni se han pedido ya; al llegar, a R6, al gesto en curso y a lo
    /// seleccionado. Si no se pueden leer, el gesto se deja (un doble toque, entonces, hace el zoom). Después, R2
    private func pedirLetras(_ t: PestanaTactil, _ p: Int) {
        let k = LetrasRecientes.Clave(doc: t.n, pagina: p)
        guard let d = t.documento, !letrasPedidas.contains(k), letrasRecientes.letras(doc: t.n, pagina: p) == nil else { return }
        letrasPedidas.insert(k)
        let generacion = t.generacion
        let umbral = MesaTactil.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            let leido = d.texto(pagina: p)
            _ = d.reciclarSiToca(umbral: umbral)       // R2
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.letrasPedidas.remove(k)
                guard let t = self.pestanas[k.doc], t.generacion == generacion, t.documento != nil else { return }
                switch leido {
                case .success(let tp):
                    self.letrasRecientes.poner(tp, doc: k.doc)
                case .failure(let fallo):
                    RegistroTactil.anotar("lectura letras doc=\(k.doc) página \(p): \(fallo)")
                    self.letrasFallidas[k] = generacion
                    if let g = self.gesto, g.doc == k.doc {
                        self.gesto = nil
                        self.pararBorde()
                        if let z = g.zoomSiNada { self.vista.zoomPorDobleToque(en: z) }
                    }
                    return
                }
                if self.gesto?.doc == k.doc { self.actualizarSeleccion() }
                if self.seleccion != nil, self.seleccionDoc == k.doc { self.refrescarSeleccion() }
            }
        }
    }

    /// Al registro, al acabar un gesto: cómo, de dónde a dónde, cuántos recuadros y cómo se encontró cada punto (nunca el texto)
    private func anotarSeleccion(_ g: GestoSeleccion) {
        let ms = Medidas.ms(Medidas.ahora() - g.t0)
        guard let s = seleccion, seleccionDoc == g.doc else {
            let que = g.unidad == .parrafo ? "párrafo" : "palabra"
            let motivo = g.sinTexto ? "la página \(g.paginaAncla) no tiene texto" : (g.sinUnidad ? "ahí no hay \(que)" : "sin letras")
            RegistroTactil.anotar("lectura seleccionar doc=\(g.doc): nada (\(motivo)); \(g.como); \(ms) desde que se tocó")
            return
        }
        let recuadros = cajasSeleccion.values.reduce(0) { $0 + $1.cajas.count }
        var linea = "lectura seleccionar doc=\(g.doc): de la letra \(s.desde.indice) de la página \(s.desde.pagina)"
        linea += " a la \(s.hasta.indice) de la página \(s.hasta.pagina); \(recuadros) recuadros en \(cajasSeleccion.count) páginas"
        if let f = s.franja {      // la regla de columnas, con lo que deja fuera
            let fuera = cajasSeleccion.values.reduce(0) { $0 + $1.fuera }
            linea += "; columnas de \(Int(f.inicio.rounded())) a \(Int(f.fin.rounded())): \(fuera) trozos fuera"
        }
        var quitados = 0       // las cabeceras y los pies que no se pintan
        for c in cajasSeleccion.values { quitados += c.quitar.intersection(IndexSet(integersIn: c.tramo)).rangeView.count }
        if quitados > 0 { linea += "; cabeceras y pies fuera \(quitados)" }
        let unidad = g.unidad == .palabra ? "palabras" : (g.unidad == .parrafo ? "párrafos" : "letras")
        linea += "; \(g.como), por \(unidad); salida: \(g.comoAncla); llegada: \(g.comoFoco); \(ms) desde que se tocó"
        RegistroTactil.anotar(linea)
    }

    // MARK: - Desplazar al llegar al borde arrastrando el dedo (0.59; como en el Mac, 0.42, con AlBorde del núcleo)

    /// Con un gesto en marcha y el dedo en la franja de un borde (o fuera), yendo hacia él (AlBorde.sentido), el reloj que
    /// desplaza; si no, se para
    private func mirarBorde() {
        guard let g = gesto, !g.suelto, let pos = dedoEnVista, let t = pestanaActual(), t.n == g.doc else {
            pararBorde()
            return
        }
        let zona = vista.zonaVisible
        let z = vista.zoom
        let lienzo = vista.lienzo.bounds.size       // sin el zoom, como `zona`
        let ancla = g.inicioEnVista
        let sx = AlBorde.sentido(pos: pos.x, largo: zona.width * z, ancla: ancla.x, enMarcha: enBorde?.sentidoX ?? 0,
                                 puede: zona.width < lienzo.width - 0.5)
        let sy = AlBorde.sentido(pos: pos.y, largo: zona.height * z, ancla: ancla.y, enMarcha: enBorde?.sentidoY ?? 0,
                                 puede: zona.height < lienzo.height - 0.5)
        guard sx.sentido != 0 || sy.sentido != 0 else {
            pararBorde()
            return
        }
        let ahora = Medidas.ahora()
        var e = enBorde ?? EnBordeTactil(ahora: ahora, paginaDesde: t.disposicion.actual(en: zona))
        if e.sentidoX != sx.sentido {
            e.sentidoX = sx.sentido
            e.desdeX = ahora
            e.resto.x = 0
        }
        if e.sentidoY != sy.sentido {
            e.sentidoY = sy.sentido
            e.desdeY = ahora
            e.resto.y = 0
        }
        enBorde = e
        if relojBorde == nil {
            let reloj = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.vueltaBorde() }
            RunLoop.main.add(reloj, forMode: .common)
            relojBorde = reloj
        }
    }

    /// Una vuelta del reloj del borde: desplaza lo que toca por el tiempo pasado (AlBorde.paso, con lo que quedó de la vuelta
    /// anterior por el encaje al píxel) y lleva el foco al mismo sitio de la pantalla en lo que se ve ahora
    private func vueltaBorde() {
        guard var e = enBorde, let g = gesto, !g.suelto, let t = pestanaActual(), t.n == g.doc, t.generacion == g.generacion,
              t.documento != nil, let pos = dedoEnVista else {
            pararBorde()
            return
        }
        let ahora = Medidas.ahora()
        let ultimo = e.ultimo
        e.ultimo = ahora
        let zona = vista.zonaVisible
        let z = vista.zoom
        guard z > 0 else { return }
        var mover = e.resto
        var v: CGFloat = 0
        if e.sentidoX != 0, let h = AlBorde.hondura(pos: pos.x, largo: zona.width * z, alFinal: e.sentidoX > 0) {
            let p = AlBorde.paso(desdeMs: e.desdeX, ultimoMs: ultimo, ahoraMs: ahora, hondura: h)
            mover.x += CGFloat(e.sentidoX) * p.puntos / z
            v = max(v, p.velocidad)
            e.hacia.insert(e.sentidoX > 0 ? "a la derecha" : "a la izquierda")
        }
        if e.sentidoY != 0, let h = AlBorde.hondura(pos: pos.y, largo: zona.height * z, alFinal: e.sentidoY > 0) {
            let p = AlBorde.paso(desdeMs: e.desdeY, ultimoMs: ultimo, ahoraMs: ahora, hondura: h)
            mover.y += CGFloat(e.sentidoY) * p.puntos / z
            v = max(v, p.velocidad)
            e.hacia.insert(e.sentidoY > 0 ? "hacia abajo" : "hacia arriba")
        }
        vista.desplazarPor(dx: mover.x, dy: mover.y)
        let nueva = vista.zonaVisible
        let movido = CGPoint(x: nueva.minX - zona.minX, y: nueva.minY - zona.minY)
        // lo que no se movió por el encaje al píxel, a la vuelta siguiente; si falta más de un píxel, se topó con el principio
        // o el final y no se guarda
        let pixel = 1 / max(0.0001, vista.pixelesPorPunto)
        let restoX: CGFloat = abs(mover.x - movido.x) < pixel ? mover.x - movido.x : 0
        let restoY: CGFloat = abs(mover.y - movido.y) < pixel ? mover.y - movido.y : 0
        e.resto = CGPoint(x: restoX, y: restoY)
        e.puntos += (abs(movido.x) + abs(movido.y)) * z
        e.vMax = max(e.vMax, v)
        enBorde = e
        if movido != .zero { moverFoco(vista.convert(pos, to: vista.lienzo)) }
    }

    /// Para el reloj del borde y, si desplazó algo, al registro
    private func pararBorde() {
        relojBorde?.invalidate()
        relojBorde = nil
        guard let e = enBorde else { return }
        enBorde = nil
        guard e.puntos > 0, let t = pestanaActual() else { return }
        let hasta = t.disposicion.actual(en: vista.zonaVisible)
        var linea = "lectura al borde doc=\(t.n): " + e.hacia.sorted().joined(separator: " y ")
        linea += "; " + String(format: "%.1f s", (Medidas.ahora() - e.t0) / 1000)
        linea += ", \(Int(e.puntos.rounded())) puntos de la pantalla, lo más deprisa \(Int(e.vMax.rounded())) por segundo"
        linea += "; páginas \(e.paginaDesde)→\(hasta)"
        RegistroTactil.anotar(linea)
    }

    // MARK: - Copiar (0.59; como MesaLectura.copiar en el Mac, 0.44–0.45.2)

    /// Lo seleccionado en la pestaña a la vista, al portapapeles (UIPasteboard), con la regla de Copiar.swift: los renglones
    /// de un párrafo juntos, las palabras partidas sin guion, sin cabeceras, pies ni números de página entre páginas y con las
    /// notas al pie al final (TextoTactil.textoDeSeleccion, la de MesaLectura, en la cola del motor: las letras de en medio de
    /// una selección larga pueden no estar en R6). Al registro, solo cuentas, nunca el texto. Después, R2
    func copiar() {
        guard let s = seleccion, let n = actual, seleccionDoc == n, lecturaVisible, let t = pestanas[n], let d = t.documento else {
            return
        }
        vista.ocultarMenu()
        let t0 = Medidas.ahora()
        let umbral = MesaTactil.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            let hecho = TextoTactil.textoDeSeleccion(s, d)
            _ = d.reciclarSiToca(umbral: umbral)       // R2
            DispatchQueue.main.async {
                let ms = Medidas.ms(Medidas.ahora() - t0)
                guard let texto = hecho.texto, let cuentas = hecho.cuentas else {
                    let fallo = hecho.fallo ?? "¿?"
                    RegistroTactil.anotar("lectura copiar doc=\(n): no se ha podido (\(fallo)); \(ms)")
                    self?.alAvisar("No se ha podido copiar", "PDFium no ha podido leer lo seleccionado (\(fallo)).")
                    return
                }
                let caracteres = texto.count
                if caracteres > 0 { UIPasteboard.general.string = texto }
                RegistroTactil.anotar("lectura copiar doc=\(n): " + Copiar.linea(cuentas, caracteres: caracteres) + "; \(ms)")
            }
        }
    }

    // MARK: - Buscar (0.59; como MesaLectura en el Mac, 0.29, con R7)

    /// Si hay algo hallado en la pestaña a la vista
    var hayHallazgos: Bool { !encontrados.isEmpty }

    /// Busca `texto` en todo el documento a la vista con la búsqueda del núcleo (Busqueda.swift: sin mayúsculas ni tildes, con
    /// las palabras partidas unidas), por tandas en la cola del motor; al acabar, lo hallado se resalta, se va al primero desde
    /// la página que se lee y `listo` dice cuántos hay y cuál se ve (−1: ninguno). Una búsqueda nueva, cambiar de pestaña o
    /// cerrar la barra dejan la de antes (su `listo` ya no se llama). Con el texto vacío, borra lo hallado.
    func buscar(_ texto: String, listo: @escaping (Int, Int) -> Void) {
        dejarBusqueda()
        let q = Busqueda.consulta(texto)
        guard !q.isEmpty, lecturaVisible, let t = pestanaActual(), t.documento != nil else {
            listo(0, -1)
            return
        }
        let b = BusquedaTactil(doc: t.n, generacionPestana: t.generacion, consulta: q, listo: listo, inicio: Medidas.ahora())
        busqueda = b
        seguirBuscando(b)
    }

    /// Deja la búsqueda que está recorriendo el documento y borra lo hallado
    func dejarBusqueda() {
        busqueda = nil
        if !encontrados.isEmpty || encontradoActual >= 0 {
            encontrados = []
            porPagina = [:]
            encontradoActual = -1
            vista.lienzo.recuadrosCambiados()
        }
    }

    /// El hallazgo siguiente o el anterior (`paso`: 1 o −1; tras el último, el primero), a la vista: cuántos hay y cuál se ve;
    /// nil si no hay ninguno
    func siguienteHallado(_ paso: Int) -> (n: Int, i: Int)? {
        guard !encontrados.isEmpty else { return nil }
        encontradoActual = TextoTactil.pasoHallado(encontradoActual, paso, de: encontrados.count)
        irAEncontrado()
        vista.lienzo.recuadrosCambiados()
        return (n: encontrados.count, i: encontradoActual)
    }

    /// La tanda siguiente de páginas, en la cola del motor: de las que tienen su texto guardado (R7) solo se cargan las que
    /// tienen lo buscado (para sus recuadros); de las demás se guarda el texto. Tras la tanda, R2 como tras cada imagen
    private func seguirBuscando(_ b: BusquedaTactil) {
        guard busqueda === b else { return }
        guard let t = pestanas[b.doc], t.generacion == b.generacionPestana, let d = t.documento else {
            // la pestaña se cerró, se vació o se reabrió mientras se buscaba: se deja
            busqueda = nil
            b.listo(0, -1)
            return
        }
        let desde = b.siguiente
        let hasta = min(t.paginas, desde + TextoTactil.paginasPorTanda - 1)
        guard desde <= hasta, b.encontrados.count < TextoTactil.maximoHallados else {
            acabarBusqueda(b, t)
            return
        }
        var conocidos: [Int: [Unicode.Scalar]] = [:]
        for k in desde...hasta {
            if let pl = t.plegados[k] { conocidos[k] = pl }
        }
        let q = b.consulta
        let umbral = MesaTactil.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            var nuevos: [Int: [Unicode.Scalar]] = [:]
            var hallados: [EncontradoTactil] = []
            var desdeTexto = 0
            var desdePDFium = 0
            var sinLetras = 0
            var fallos = 0
            for k in desde...hasta {
                if let pl = conocidos[k] {
                    desdeTexto += 1
                    if TextoTactil.sinLetras(pl) { sinLetras += 1 }
                    if Busqueda.cuenta(q, en: pl) == 0 { continue }
                }
                switch d.texto(pagina: k) {
                case .failure:
                    fallos += 1
                case .success(let tp):
                    desdePDFium += 1
                    let pl = Busqueda.plegado(tp.letras)
                    if conocidos[k] == nil {
                        nuevos[k] = pl.escalares
                        if TextoTactil.sinLetras(pl.escalares) { sinLetras += 1 }
                    }
                    for h in Busqueda.buscar(q, en: tp, plegado: pl) {
                        hallados.append(EncontradoTactil(pagina: k, cajas: h.cajas.map { tp.geometria.aVista($0) }))
                    }
                }
            }
            _ = d.reciclarSiToca(umbral: umbral)       // R2
            DispatchQueue.main.async {
                guard let self = self else { return }
                // R7: el texto se guarda aunque la búsqueda ya no siga, si el documento es el mismo y sigue abierto
                if let t = self.pestanas[b.doc], t.generacion == b.generacionPestana, t.documento != nil {
                    for (k, pl) in nuevos { t.plegados[k] = pl }
                }
                guard self.busqueda === b else { return }
                let caben = max(0, TextoTactil.maximoHallados - b.encontrados.count)
                b.encontrados.append(contentsOf: hallados.prefix(caben))
                b.desdeTexto += desdeTexto
                b.desdePDFium += desdePDFium
                b.sinLetras += sinLetras
                b.fallos += fallos
                b.siguiente = hasta + 1
                self.seguirBuscando(b)
            }
        }
    }

    /// Recorrido el documento: lo hallado a la vista, el primero desde la página que se lee, el registro (sin lo buscado:
    /// solo cuántas letras tiene) y `listo`
    private func acabarBusqueda(_ b: BusquedaTactil, _ t: PestanaTactil) {
        busqueda = nil
        encontrados = b.encontrados
        porPagina = [:]
        for (i, e) in encontrados.enumerated() { porPagina[e.pagina, default: []].append(i) }
        encontradoActual = TextoTactil.primerHallado(encontrados.map { $0.pagina }, desde: t.pagina)
        irAEncontrado()
        vista.lienzo.recuadrosCambiados()
        var linea = "lectura buscar doc=\(b.doc): \(b.consulta.count) letras → \(encontrados.count) hallazgos en"
        linea += " \(porPagina.count) páginas, en \(Medidas.ms(Medidas.ahora() - b.inicio)) (cargadas en PDFium \(b.desdePDFium),"
        linea += " con el texto guardado \(b.desdeTexto); páginas sin letras \(b.sinLetras)"
        if b.fallos > 0 { linea += "; \(b.fallos) no se pudieron leer" }
        if encontrados.count >= TextoTactil.maximoHallados { linea += "; parada en \(TextoTactil.maximoHallados)" }
        RegistroTactil.anotar(linea + ")")
        b.listo(encontrados.count, encontradoActual)
    }

    /// Lleva a la vista el hallazgo actual: si su primer recuadro ya se ve entero, no se mueve; si no, lo deja a un tercio de
    /// lo alto de lo que se ve (y, si se sale a lo ancho, en medio a lo ancho)
    private func irAEncontrado() {
        guard let t = pestanaActual(), encontradoActual >= 0, encontradoActual < encontrados.count else { return }
        let e = encontrados[encontradoActual]
        let m = t.disposicion.marco(e.pagina)
        guard m.width > 0 else { return }
        var r = CGRect(x: m.minX, y: m.minY, width: 1, height: 1)
        if let c = e.cajas.first { r = CGRect(x: m.minX + c.minX, y: m.minY + c.minY, width: c.width, height: c.height) }
        let z = vista.zonaVisible
        if z.contains(r) { return }
        let centroX: CGFloat? = (r.minX < z.minX || r.maxX > z.maxX) ? r.midX : nil
        vista.irA(y: r.midY - z.height / 3, centroX: centroX)
    }

    /// Lo hallado en una página, para el lienzo: cada recuadro y si es del hallazgo actual
    private func marcasBusqueda(_ p: Int) -> [(CGRect, Bool)] {
        guard lecturaVisible, let lista = porPagina[p] else { return [] }
        var res: [(CGRect, Bool)] = []
        for i in lista where i < encontrados.count {
            for c in encontrados[i].cajas { res.append((c, i == encontradoActual)) }
        }
        return res
    }

    // MARK: - Enlaces (0.59; como MesaLectura en el Mac, 0.47)

    /// Los enlaces de una página y su geometría, del motor, si aún no están (para un toque y para mantener pulsado); al
    /// llegar, el toque que los esperaba
    private func pedirEnlaces(_ t: PestanaTactil, _ p: Int) {
        let k = LetrasRecientes.Clave(doc: t.n, pagina: p)
        guard let d = t.documento, !enlacesPedidos.contains(k), enlacesPaginas[k]?.generacion != t.generacion,
              enlacesFallidos[k] != t.generacion else { return }
        enlacesPedidos.insert(k)
        let generacion = t.generacion
        MotorPDFium.compartido.en { [weak self] in
            let leidos = d.enlaces(pagina: p)
            let geometria = d.geometria(pagina: p)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.enlacesPedidos.remove(k)
                guard let t = self.pestanas[k.doc], t.generacion == generacion, t.documento != nil else { return }
                switch (leidos, geometria) {
                case (.success(let enlaces), .success(let g)):
                    if self.enlacesPaginas.count >= TextoTactil.paginasConEnlaces { self.enlacesPaginas = [:] }
                    self.enlacesPaginas[k] = (generacion: generacion, geometria: g, enlaces: enlaces)
                    if let c = self.toquePendiente, c.doc == k.doc, c.pagina == p, c.generacion == generacion {
                        self.toquePendiente = nil
                        let aTiempo = Medidas.ahora() - c.t0 < MesaTactil.esperaToque
                        if aTiempo, self.gesto == nil, self.actual == c.doc, self.lecturaVisible {
                            if let x = self.enlaceEn(t, p, c.punto), x.enlace.seSigue {
                                self.soltarElegida()
                                self.seguir(x, t)
                            } else {
                                let marco = t.disposicion.marco(p)
                                self.tocarSinEnlace(t, CGPoint(x: c.punto.x + marco.minX, y: c.punto.y + marco.minY))     // 0.60
                            }
                        }
                    }
                case (.failure(let fallo), _), (_, .failure(let fallo)):
                    self.enlacesFallidos[k] = generacion
                    if let c = self.toquePendiente, c.doc == k.doc, c.pagina == p { self.toquePendiente = nil }
                    RegistroTactil.anotar("lectura enlaces doc=\(k.doc) página \(p): \(fallo)")
                }
            }
        }
    }

    /// El enlace de la página `p` bajo un punto de la página vista (en puntos, desde su esquina de arriba a la izquierda); nil
    /// si no hay o si sus enlaces aún no han llegado
    private func enlaceEn(_ t: PestanaTactil, _ p: Int, _ enPagina: CGPoint) -> EnlaceTactil? {
        guard let ep = enlacesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: p)], ep.generacion == t.generacion,
              let e = Enlaces.enPunto(ep.geometria.aPDF(enPagina), enlaces: ep.enlaces) else { return nil }
        return EnlaceTactil(doc: t.n, generacion: t.generacion, pagina: p, enlace: e)
    }

    /// Sigue un enlace: a otra página del documento, guardando de dónde se sale (para volver); a una web, preguntando antes
    /// de abrirla en Safari (nada se abre solo); a un fichero, lo dice (en el iPad no se puede); lo demás, nada
    private func seguir(_ x: EnlaceTactil, _ t: PestanaTactil) {
        switch x.enlace.accion {
        case .pagina(let destino):
            t.historial.saltar(desde: sitioActual(t))
            quitarPrevia()
            irADestino(destino, t)
            ponerBotonVolver(t)
            let altura = destino.y.map { String(format: " (y %.0f)", Double($0)) } ?? ""
            RegistroTactil.anotar("lectura enlace doc=\(t.n): de la página \(x.pagina) a la \(destino.pagina)\(altura); un toque; "
                                  + "\(t.historial.atras.count) para volver")
        case .uri(let u):
            quitarPrevia()
            let n = t.n
            let esquema = u.split(separator: ":", maxSplits: 1).first.map { $0.lowercased() } ?? ""
            guard esquema == "http" || esquema == "https", let url = Enlaces.url(u) else {
                let que = esquema == "file" ? "a un fichero" : "a una dirección que no se entiende"
                RegistroTactil.anotar("lectura enlace doc=\(n): \(que); no se abre en el iPad")
                if esquema == "file" {
                    alAvisar("Este enlace lleva a un fichero",
                             "Lleva a un fichero del ordenador donde se hizo el PDF: en el iPad no se puede abrir.")
                }
                return
            }
            RegistroTactil.anotar("lectura enlace doc=\(n): a una web (\(esquema)); se pregunta antes de abrirla")
            let hecho: (Bool) -> Void = { abierta in
                RegistroTactil.anotar("lectura enlace doc=\(n): la web, " + (abierta ? "abierta en Safari" : "sin abrir"))
            }
            alPreguntarWeb(url, Enlaces.recortar(u, maximo: 160), hecho)
        case .otra:
            break
        }
    }

    /// Al destino de un enlace interno: con la geometría de su página (si no está, se pide al motor antes de ir), su sitio,
    /// arriba y con `margenSalto` puntos de la pantalla por encima, y con el zoom que haya; sin sitio, al principio de la página
    private func irADestino(_ destino: DestinoPDF, _ t: PestanaTactil) {
        let p = min(max(1, destino.pagina), max(1, t.paginas))
        let k = LetrasRecientes.Clave(doc: t.n, pagina: p)
        var conocida: GeometriaPagina? = nil
        if let ep = enlacesPaginas[k], ep.generacion == t.generacion { conocida = ep.geometria }
        if conocida == nil { conocida = letrasRecientes.letras(doc: t.n, pagina: p)?.geometria }
        if let g = conocida {
            colocarEnDestino(destino, g, t)
            return
        }
        guard destino.x != nil || destino.y != nil, let d = t.documento else {
            colocarEnDestino(destino, nil, t)
            return
        }
        let generacion = t.generacion
        MotorPDFium.compartido.en { [weak self] in
            let g = d.geometria(pagina: p)
            DispatchQueue.main.async {
                guard let self = self, let t = self.pestanas[k.doc], t.generacion == generacion else { return }
                switch g {
                case .success(let geo): self.colocarEnDestino(destino, geo, t)
                case .failure: self.colocarEnDestino(destino, nil, t)
                }
            }
        }
    }

    private func colocarEnDestino(_ destino: DestinoPDF, _ g: GeometriaPagina?, _ t: PestanaTactil) {
        guard actual == t.n, lecturaVisible else { return }
        let m = t.disposicion.marco(min(max(1, destino.pagina), max(1, t.paginas)))
        let z = max(VistaLecturaTactil.zoomMinimo, vista.zoom)
        let sinSitio = g == nil || (destino.x == nil && destino.y == nil)
        let arriba = sinSitio ? m.minY - DisposicionPaginas.hueco / 2
                              : Enlaces.altura(de: destino, geometria: g, marco: m) - TextoTactil.margenSalto / z
        // a lo ancho, solo si el sitio queda fuera de lo que se ve (con zoom)
        var centro: CGFloat? = nil
        let zona = vista.zonaVisible
        if let xl = Enlaces.izquierda(de: destino, geometria: g, marco: m), xl < zona.minX || xl > zona.maxX - 40 / z {
            centro = xl - TextoTactil.margenSalto / z + zona.width / 2
        }
        vista.irA(y: arriba, centroX: centro)
    }

    /// Dónde se está ahora en la pestaña (para volver a ello)
    private func sitioActual(_ t: PestanaTactil) -> SitioLectura {
        let zona = vista.zonaVisible
        let pos = t.disposicion.posicion(arriba: zona.minY + DisposicionPaginas.hueco / 2)
        let vistaP = t.disposicion.actual(en: zona)
        return SitioLectura(pagina: pos.pagina, fraccion: pos.fraccion, centroX: zona.width > 0 ? zona.midX : nil,
                            paginaVista: vistaP > 0 ? vistaP : pos.pagina)
    }

    /// Volver adonde se estaba antes de seguir un enlace (el botón «Volver a la página N» y ⌘[); `como`, para el registro
    func volver(como: String) {
        guard lecturaVisible, let t = pestanaActual() else { return }
        irEnHistorial(t, adelante: false, como: como)
    }

    /// Ir adelante, a donde se estaba antes de volver (⌘])
    func adelante(como: String) {
        guard lecturaVisible, let t = pestanaActual() else { return }
        irEnHistorial(t, adelante: true, como: como)
    }

    /// Volver o ir adelante en los saltos de la pestaña; false si no hay adónde
    @discardableResult
    private func irEnHistorial(_ t: PestanaTactil, adelante: Bool, como: String) -> Bool {
        let ahora = sitioActual(t)
        guard let s = adelante ? t.historial.avanzar(desde: ahora) : t.historial.volver(desde: ahora) else { return false }
        quitarPrevia()
        vista.irA(y: t.disposicion.altura(de: (pagina: s.pagina, fraccion: s.fraccion)) - DisposicionPaginas.hueco / 2,
                  centroX: s.centroX)
        ponerBotonVolver(t)
        RegistroTactil.anotar("lectura \(adelante ? "adelante" : "volver") doc=\(t.n): a la página \(s.paginaVista) (\(como)); "
                              + "quedan \(t.historial.atras.count) para volver y \(t.historial.adelante.count) para ir adelante")
        return true
    }

    /// El botón «Volver a la página N» de la pestaña a la vista: mientras tenga adónde volver
    private func ponerBotonVolver(_ t: PestanaTactil?) {
        if let t = t, actual == t.n, let s = t.historial.atras.last {
            vista.ponerVolver(pagina: s.paginaVista)
        } else {
            vista.ponerVolver(pagina: nil)
        }
    }

    /// La vista previa de un enlace interno: la franja de su destino (Enlaces.franjaPrevia), dibujada por el motor al zoom de
    /// lo que se ve (como mucho `anchoPrevia` puntos de ancho y lo que quepa en la vista), junto al enlace
    private func pedirPrevia(_ x: EnlaceTactil) {
        guard let t = pestanas[x.doc], t.generacion == x.generacion, actual == t.n, let d = t.documento,
              case .pagina(let destino) = x.enlace.accion else { return }
        previaDe = x
        let p = min(max(1, destino.pagina), max(1, t.paginas))
        let ancho = max(1, t.disposicion.marco(p).width)
        let maximo = min(TextoTactil.anchoPrevia, max(120, vista.bounds.width - 32))
        let zoomPrevia = min(vista.zoom, maximo / ancho)
        let pantalla = max(1, vista.escalaPantalla)
        let escala = Double(zoomPrevia * pantalla)
        MotorPDFium.compartido.en { [weak self] in
            let leida = d.geometria(pagina: p)
            let img: Result<CGImage, FalloMotor>
            switch leida {
            case .success(let g):
                img = d.recorte(pagina: p, escala: escala, zona: Enlaces.franjaPrevia(de: destino, geometria: g))
            case .failure(let fallo):
                img = .failure(fallo)
            }
            DispatchQueue.main.async {
                guard let self = self, self.previaDe == x else { return }
                switch img {
                case .success(let imagen):
                    // del tamaño de la imagen, píxel a píxel (I12: el recorte redondea sus píxeles)
                    let tamano = CGSize(width: CGFloat(imagen.width) / pantalla, height: CGFloat(imagen.height) / pantalla)
                    self.ponerPrevia(imagen, tamano, x)
                case .failure(let fallo):
                    self.previaDe = nil
                    RegistroTactil.anotar("lectura vista previa doc=\(x.doc) página \(p): \(fallo)")
                }
            }
        }
    }

    private func ponerPrevia(_ img: CGImage, _ tamano: CGSize, _ x: EnlaceTactil) {
        guard let t = pestanas[x.doc], actual == t.n, lecturaVisible,
              let ep = enlacesPaginas[LetrasRecientes.Clave(doc: x.doc, pagina: x.pagina)] else {
            previaDe = nil
            return
        }
        let m = t.disposicion.marco(x.pagina)
        let r = ep.geometria.aVista(x.enlace.caja).offsetBy(dx: m.minX, dy: m.minY)
        vista.ponerPrevia(img, tamano: tamano, junto: r)
        if case .pagina(let destino) = x.enlace.accion {
            RegistroTactil.anotar("lectura vista previa doc=\(x.doc): de la página \(x.pagina) a la \(destino.pagina), "
                                  + "\(Int(tamano.width))×\(Int(tamano.height)) puntos")
        }
    }

    private func quitarPrevia() {
        previaDe = nil
        vista.quitarPrevia()
    }

    /// Un toque en la vista previa: al destino de su enlace (con su vuelta)
    private func pulsarPrevia() {
        guard let x = previaDe, let t = pestanas[x.doc], t.generacion == x.generacion, actual == t.n, lecturaVisible else {
            quitarPrevia()
            return
        }
        seguir(x, t)
    }

    // MARK: - Marcas (0.60; como MesaLectura en el Mac, 0.48–0.49, y con las reglas de MarcasTactil.swift)

    /// Empieza a leer las marcas del fichero de una pestaña, por tandas (lo que llegue de una lectura de antes ya no vale)
    private func empezarMarcas(_ t: PestanaTactil) {
        t.lecturaMarcas += 1
        seguirMarcas(n: t.n, url: t.url, lectura: t.lecturaMarcas, desde: 1, sueltas: [], geometrias: [:], t0: Medidas.ahora(),
                     msMotor: 0)
    }

    /// La tanda siguiente (`paginasPorTandaMarcas` páginas), con el motor libre de lo que se ve: si hay imágenes en camino o
    /// se pellizca, espera un poco, como en el Mac. Cada tanda abre y cierra el PDF en la cola del motor (leerMarcas), sin
    /// tocar el documento de la pestaña (R2 y R5 no cambian)
    private func seguirMarcas(n: Int, url: URL, lectura: Int, desde: Int, sueltas: [MarcaPDF], geometrias: [Int: GeometriaPagina],
                              t0: Double, msMotor: Double) {
        if desde > 1 && (!enCamino.isEmpty || pellizcando) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                guard let self = self, let t = self.pestanas[n], t.lecturaMarcas == lectura else { return }
                self.seguirMarcas(n: n, url: url, lectura: lectura, desde: desde, sueltas: sueltas, geometrias: geometrias,
                                  t0: t0, msMotor: msMotor)
            }
            return
        }
        let hasta = desde + MesaTactil.paginasPorTandaMarcas - 1
        MotorPDFium.compartido.en { [weak self] in
            let a = Medidas.ahora()
            let r = MotorPDFium.compartido.leerMarcas(url: url, desde: desde, hasta: hasta)
            let ms = Medidas.ahora() - a
            DispatchQueue.main.async { [weak self] in
                guard let self = self, let t = self.pestanas[n], t.lecturaMarcas == lectura else { return }
                switch r {
                case .failure(let f):
                    RegistroTactil.anotar("lectura marcas doc=\(n): no se han podido leer (\(f)); \(Medidas.ms(Medidas.ahora() - t0))")
                case .success(let tanda):
                    let todas = sueltas + tanda.marcas
                    let gs = geometrias.merging(tanda.geometrias) { viejo, _ in viejo }
                    if hasta < tanda.paginas && todas.count < Marcas.maximo * 4 {
                        self.seguirMarcas(n: n, url: url, lectura: lectura, desde: hasta + 1, sueltas: todas, geometrias: gs,
                                          t0: t0, msMotor: msMotor + ms)
                        return
                    }
                    self.marcasLeidas(t, Marcas.juntar(todas), gs, paginas: tanda.paginas, ms: Medidas.ahora() - t0,
                                      msMotor: msMotor + ms)
                }
            }
        }
    }

    /// Las marcas del fichero de la pestaña, leídas: con el diario puesto encima (lo que ya se haya cambiado), las de cada
    /// página y su geometría; si la elegida ya no está, fuera. Al registro, solo cuántas de cada tipo (nunca su texto)
    private func marcasLeidas(_ t: PestanaTactil, _ lista: [MarcaPDF], _ geometrias: [Int: GeometriaPagina], paginas: Int,
                              ms: Double, msMotor: Double) {
        t.marcasDelFichero = lista
        t.deFichero = Set(lista.map { $0.id })
        t.marcas = Marcas.aplicar(t.diario, a: lista)
        t.marcasPorPagina = Marcas.porPagina(t.marcas)
        t.geometriasMarcas.merge(geometrias) { viejo, _ in viejo }
        t.marcasListas = true
        if let e = elegida, e.doc == t.n, !t.marcas.contains(where: { $0.id == e.id }) { soltarElegida() }
        var cuentas: [String: Int] = [:]
        for m in lista { cuentas[m.tipo, default: 0] += 1 }
        let tipos = cuentas.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
        var linea = "lectura marcas doc=\(t.n): \(lista.count)" + (tipos.isEmpty ? "" : " (\(tipos))")
        linea += " en \(t.marcasPorPagina.count) de \(paginas) páginas; \(Medidas.ms(ms)) (motor \(Medidas.ms(msMotor)))"
        RegistroTactil.anotar(linea)
        if actual == t.n && lecturaVisible { vista.lienzo.recuadrosCambiados() }
    }

    /// La geometría de una página si ya se sabe sin preguntar al motor: la de sus marcas, sus letras (R6) o sus enlaces
    private func geometriaConocida(_ t: PestanaTactil, _ p: Int) -> GeometriaPagina? {
        if let g = t.geometriasMarcas[p] { return g }
        if let tp = letrasRecientes.letras(doc: t.n, pagina: p) { return tp.geometria }
        if let ep = enlacesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: p)], ep.generacion == t.generacion { return ep.geometria }
        return nil
    }

    /// La geometría de la página de una marca nueva que aún no se sabe, del motor; con ella, sus adornos
    private func pedirGeometria(_ t: PestanaTactil, _ p: Int) {
        guard let d = t.documento else { return }
        let n = t.n
        let generacion = t.generacion
        MotorPDFium.compartido.en { [weak self] in
            let r = d.geometria(pagina: p)
            DispatchQueue.main.async { [weak self] in
                guard let self = self, let t = self.pestanas[n], t.generacion == generacion, case .success(let g) = r else { return }
                t.geometriasMarcas[p] = g
                if self.actual == n && self.lecturaVisible { self.vista.lienzo.recuadrosCambiados() }
            }
        }
    }

    /// Lo que se ve de una marca en un renglón (espacio del PDF): de una nota, su icono (como MesaLectura.cajaVista)
    private static func cajaVista(_ m: MarcaPDF, _ l: LineaMarca) -> CGRect {
        return m.tipo == "nota" ? IconoNota.cuadrado(l.caja) : l.caja.standardized
    }

    /// La marca bajo un punto del lienzo: la de más arriba, con la holgura del dedo (las escondidas no cuentan); nil si no hay
    private func marcaEn(_ t: PestanaTactil, _ c: CGPoint) -> MarcaPDF? {
        guard let p = paginaEn(t, c), let indices = t.marcasPorPagina[p], let g = t.geometriasMarcas[p] else { return nil }
        let m = t.disposicion.marco(p)
        return Marcas.enPunto(t.marcas, indices: indices, pagina: p, g.aPDF(CGPoint(x: c.x - m.minX, y: c.y - m.minY)),
                              holgura: MarcasTactil.holgura)
    }

    /// Un toque que no sigue un enlace: la marca de debajo pasa a ser la elegida, con su contorno y su menú (otro toque en
    /// ella saca o quita su menú, como con lo seleccionado); sin marca debajo, fuera la elegida
    /// Desde la 0.60.1, como pulsada de mesa.js: con el Comentario, un toque en una nota o en una de renglones abre su
    /// comentario; con el Texto, uno en un cuadro de texto escribe en él; y al elegir una nota o un cuadro, lo que se puede
    /// hacer con ellos, en el aviso de abajo
    private func tocarMarca(_ t: PestanaTactil, _ c: CGPoint) {
        guard let m = marcaEn(t, c) else {
            soltarElegida()
            return
        }
        if herramienta == "comentario", m.tipo == "nota" || Marcas.deLineas.contains(m.tipo), !MarcasTactil.esMensaje(m) {
            elegida = (doc: t.n, id: m.id)
            vista.lienzo.recuadrosCambiados()
            comentarElegida()
            return
        }
        if herramienta == "texto", m.tipo == "texto" {
            escribirEn(t, m)
            return
        }
        if let e = elegida, e.doc == t.n, e.id == m.id {
            if vista.hayMenu {
                vista.ocultarMenu()
            } else {
                mostrarMenuMarca()
            }
            return
        }
        elegida = (doc: t.n, id: m.id)
        vista.lienzo.recuadrosCambiados()
        mostrarMenuMarca()
        if m.tipo == "texto" {
            vista.decir("Cuadro de texto: arrástralo para moverlo, tira del asa de la derecha para ensancharlo y tócalo dos veces "
                        + "para escribir.", segundos: 4)
        } else if m.tipo == "nota" {
            vista.decir(MarcasTactil.conComentario(m) ? "Nota: \(MesaTactil.corta(m.comentario, 160))"
                                                      : "Nota vacía: tócala dos veces para escribirla; arrástrala para moverla.",
                        segundos: 4)
        }
        RegistroTactil.anotar("lectura marca elegida doc=\(t.n) tipo=\(m.tipo)"
                              + (t.diario[m.id] == nil ? " (como en el fichero)" : " (sin guardar)"))
    }

    /// Un texto en un renglón y como mucho de `n` letras (corta de mesa.js), para un aviso
    static func corta(_ s: String, _ n: Int) -> String {
        let una = s.components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        return una.count <= n ? una : String(una.prefix(n - 1)) + "…"
    }

    /// 0.60.1: un toque que no sigue un enlace: en una marca, tocarMarca; fuera de ellas, lo de la herramienta (clicNota y
    /// clicTexto de mesa.js): con el Comentario, una nota nueva; con el Texto, un cuadro de texto nuevo; con las demás, fuera
    /// la elegida
    private func tocarSinEnlace(_ t: PestanaTactil, _ c: CGPoint) {
        guard herramienta == "comentario" || herramienta == "texto", marcaEn(t, c) == nil, let p = paginaEn(t, c),
              let g = geometriaConocida(t, p) else {
            tocarMarca(t, c)
            return
        }
        let m = t.disposicion.marco(p)
        let enPDF = g.aPDF(CGPoint(x: c.x - m.minX, y: c.y - m.minY))
        soltarElegida()
        if t.geometriasMarcas[p] == nil { t.geometriasMarcas[p] = g }
        if herramienta == "comentario" {
            nuevaNota(t, p, enPDF, g)
        } else {
            abrirEditor(t, pagina: p, arriba: enPDF, ancho: nil, tam: tamanoTexto, marca: nil, geometria: g)
        }
    }

    /// 0.60.1: abrir una marca (abrirMarca de mesa.js): un cuadro de texto, escribir en él; una nota o una de renglones, su
    /// comentario; las demás, su menú
    private func abrirMarca(_ t: PestanaTactil, _ m: MarcaPDF) {
        if m.tipo == "texto" {
            escribirEn(t, m)
        } else if m.tipo == "nota" || (Marcas.deLineas.contains(m.tipo) && !MarcasTactil.esMensaje(m)) {
            comentarElegida()
        } else {
            mostrarMenuMarca()
        }
    }

    /// Fuera la marca elegida: su contorno y su menú
    private func soltarElegida() {
        guard elegida != nil else { return }
        elegida = nil
        vista.ocultarMenu()
        vista.lienzo.recuadrosCambiados()
    }

    /// La pestaña a la vista y su marca elegida, si la hay
    private func marcaElegida() -> (t: PestanaTactil, m: MarcaPDF)? {
        guard let e = elegida, lecturaVisible, let t = pestanaActual(), t.n == e.doc,
              let m = t.marcas.first(where: { $0.id == e.id }) else { return nil }
        return (t: t, m: m)
    }

    /// El menú de edición de la marca elegida, señalando lo que se ve de ella
    private func mostrarMenuMarca() {
        guard let x = marcaElegida() else { return }
        var union = CGRect.null
        for l in x.m.lineas where l.pagina >= 1 && l.pagina <= x.t.paginas {
            guard let g = x.t.geometriasMarcas[l.pagina] else { continue }
            let marco = x.t.disposicion.marco(l.pagina)
            union = union.union(g.aVista(MesaTactil.cajaVista(x.m, l)).offsetBy(dx: marco.minX, dy: marco.minY))
        }
        let visible = union.intersection(vista.zonaVisible)
        guard !visible.isNull, visible.width > 0 || visible.height > 0 else { return }
        vista.mostrarMenu(objetivo: vista.lienzo.convert(visible, to: vista))
    }

    /// Lo que lleva el menú de edición: con algo seleccionado, copiarlo y marcarlo; con una marca elegida, lo suyo
    /// (MarcasTactil.menu)
    private func opcionesMenu() -> [OpcionMenuTactil] {
        if haySeleccion { return MarcasTactil.menuSeleccion() }
        if let x = marcaElegida() { return MarcasTactil.menu(de: x.m) }
        return []
    }

    private func elegirOpcion(_ a: AccionMenuTactil) {
        switch a {
        case .copiar: copiar()
        case .marcar(let tipo): marcarSeleccion(tipo)
        case .color(let c): colorDeElegida(c)
        case .comentar: comentarElegida()
        case .editar:
            if let x = marcaElegida() { escribirEn(x.t, x.m) }
        case .borrar: borrarElegida()
        }
    }

    /// Resalta, subraya o tacha lo seleccionado, con el color del pincel (tachar, siempre rojo): sus renglones, del motor
    /// (TextoTactil.textoDeSeleccion: los de copiar, en el espacio del PDF), a una marca nueva del diario; lo seleccionado,
    /// fuera (como crear en mesa.js). Al registro, solo cuántos renglones. Desde la 0.60.1, un paso del historial
    /// («Resaltar»…) o, con `listo`, lo que siga (un comentario nuevo: su paso, al aceptarlo, como crear con apuntar false)
    private func marcarSeleccion(_ tipo: String, listo: ((PestanaTactil, MarcaPDF) -> Void)? = nil) {
        guard let s = seleccion, let n = actual, seleccionDoc == n, lecturaVisible, let t = pestanas[n], let d = t.documento else {
            return
        }
        vista.ocultarMenu()
        let generacion = t.generacion
        let color = colorPincel
        let t0 = Medidas.ahora()
        let umbral = MesaTactil.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            let hecho = TextoTactil.textoDeSeleccion(s, d)
            _ = d.reciclarSiToca(umbral: umbral)       // R2
            DispatchQueue.main.async { [weak self] in
                guard let self = self, let t = self.pestanas[n], t.generacion == generacion else { return }
                let ms = Medidas.ms(Medidas.ahora() - t0)
                guard let m = MarcasTactil.nueva(tipo: tipo, color: color, lineas: hecho.lineas, paginas: t.paginas,
                                                 id: MarcasTactil.nuevoId()) else {
                    RegistroTactil.anotar("lectura marcar doc=\(n) tipo=\(tipo): sin renglones (\(hecho.fallo ?? "¿?")); \(ms)")
                    self.alAvisar("No se ha podido marcar", "PDFium no ha dado los renglones de lo seleccionado.")
                    return
                }
                if self.seleccion == s && self.seleccionDoc == n { self.borrarSeleccion() }
                self.cambiar(t, m.id, .dibujo(m), anterior: nil, nueva: m)
                RegistroTactil.anotar("lectura marcar doc=\(n) tipo=\(tipo): \(m.lineas.count) renglones en \(m.paginas.count) "
                                      + "páginas; \(ms)")
                if let l = listo {
                    l(t, m)
                } else {
                    self.apuntarPaso(t, MarcasTactil.nombreMarcar(tipo), m.id, antes: nil, despues: self.marcaVisible(t, m.id))
                }
            }
        }
    }

    /// 0.60.1: con el Comentario, lo seleccionado: un resaltado del color del pincel y su ventanita (comentarSeleccion de
    /// mesa.js). Aceptarla es un solo paso del historial («Nuevo comentario», con su resaltado); cancelarla, o dejarla vacía,
    /// lo quita sin paso (borrar callado de mesa.js). Después, la herramienta vuelve a Seleccionar
    private func comentarSeleccion() {
        marcarSeleccion("resaltado") { [weak self] t, m in
            guard let self = self else { return }
            let n = t.n
            let id = m.id
            self.elegida = (doc: n, id: id)
            self.vista.lienzo.recuadrosCambiados()
            self.alPedirComentario("Nuevo comentario", "") { [weak self] texto in
                guard let self = self else { return }
                defer { self.trasUsar("comentario") }
                guard let t = self.pestanas[n], let ahora = self.marcaVisible(t, id) else { return }
                let vacio = (texto ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                guard let escrito = texto, !vacio, let r = MarcasTactil.conComentario(ahora, escrito, enDiario: t.diario[id]) else {
                    self.cambiar(t, id, nil, anterior: ahora, nueva: nil)
                    if self.elegida?.id == id { self.soltarElegida() }
                    return
                }
                self.cambiar(t, id, r.cambio, anterior: ahora, nueva: r.nueva)
                self.apuntarPaso(t, "Nuevo comentario", id, antes: nil, despues: self.marcaVisible(t, id))
            }
        }
    }

    /// Otro color para la elegida (y para el pincel: el próximo resaltado o subrayado lo lleva). Desde la 0.60.1, un paso
    private func colorDeElegida(_ c: String) {
        guard let x = marcaElegida() else { return }
        colorPincel = c
        ponerPaleta()
        guard let nueva = MarcasTactil.conColor(x.m, c) else { return }
        cambiar(x.t, x.m.id, .dibujo(nueva), anterior: x.m, nueva: nueva)
        apuntarPaso(x.t, "Cambiar el color", x.m.id, antes: x.m, despues: marcaVisible(x.t, x.m.id))
    }

    /// El comentario de la elegida (de una nota, su texto), en la ventanita de PantallaPrincipal, con el título de mesa.js.
    /// Desde la 0.60.1, un paso (Comentar, Cambiar el comentario, Quitar el comentario, Cambiar la nota) y, al cerrarla, la
    /// herramienta Comentario vuelve a Seleccionar (cerrarDialogo de mesa.js)
    private func comentarElegida() {
        guard let x = marcaElegida() else { return }
        let n = x.t.n
        let id = x.m.id
        let tiene = MarcasTactil.conComentario(x.m)
        let titulo = x.m.tipo == "nota" ? (tiene ? "Nota" : "Nueva nota") : (tiene ? "Comentario" : "Nuevo comentario")
        alPedirComentario(titulo, x.m.comentario) { [weak self] nuevo in
            guard let self = self else { return }
            defer { self.trasUsar("comentario") }
            guard let texto = nuevo, let t = self.pestanas[n], let m = t.marcas.first(where: { $0.id == id }) else { return }
            let limpio = texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : texto
            guard let r = MarcasTactil.conComentario(m, limpio, enDiario: t.diario[id]) else { return }
            self.cambiar(t, id, r.cambio, anterior: m, nueva: r.nueva)
            self.apuntarPaso(t, MarcasTactil.nombreComentario(m, antes: m.comentario, ahora: limpio, nueva: false), id, antes: m,
                             despues: self.marcaVisible(t, id))
        }
    }

    /// Borra la elegida: una nueva sale del diario; una del fichero queda borrada en él (se quitará al guardar). Desde la
    /// 0.60.1, un paso («Borrar»)
    private func borrarElegida() {
        guard let x = marcaElegida() else { return }
        let id = x.m.id
        elegida = nil
        vista.ocultarMenu()
        cambiar(x.t, id, x.t.deFichero.contains(id) ? .borrada : nil, anterior: x.m, nueva: nil)
        apuntarPaso(x.t, "Borrar", id, antes: x.m, despues: nil)
        vista.decir("Marca borrada")
    }

    // MARK: - La paleta (0.60.1; como botonPaleta, trasUsar, ponerHerramienta y alSeleccionar de mesa.js)

    /// Lo que dice la paleta (la herramienta, el modo y el color) y, con el pincel, desplazar con dos dedos
    private func ponerPaleta() {
        vista.paleta.poner(herramienta: herramienta, modo: modoPincel, color: colorPincel)
        vista.paleta.ponerLapiz(color: colorLapiz, grosor: grosorLapiz)        // 0.61
        vista.conPincel = HerramientasTactil.conPincel(herramienta)
        vista.ponerTinta(MarcasTactil.color(LapizTactil.hex(color: colorLapiz)), grosor: LapizTactil.grosor(grosorLapiz))
        vista.conLapiz = herramienta == "lapiz"
        refrescarHistorial()
    }

    /// Un botón de herramienta pulsado: la elegida otra vez vuelve a Seleccionar (el Resaltador elegido abre su menú, que es
    /// de la paleta)
    private func pulsarHerramienta(_ b: String) {
        terminarTexto()
        ponerHerramienta(HerramientasTactil.pulsada(b, actual: herramienta), decir: true)
    }

    /// Un modo o un color del menú del Resaltador: el Resaltador, con ellos
    private func elegirResaltador(_ m: String, _ c: String) {
        if HerramientasTactil.modos.contains(m) { modoPincel = m }
        if ColorMarca.pincel.contains(c) { colorPincel = c }
        terminarTexto()
        ponerHerramienta("resaltador", decir: true)
    }

    /// La herramienta de ahora (ponerHerramienta de mesa.js): la paleta, lo que se dice y, con algo ya seleccionado y el
    /// Resaltador o el Comentario, la herramienta se le aplica (como en Acrobat)
    private func ponerHerramienta(_ h: String, decir: Bool) {
        let antes = herramienta
        herramienta = h
        if h == "lapiz" && antes != "lapiz" {
            antesDelLapiz = antes               // 0.61: el doble toque del Pencil y apretarlo vuelven a ella
            pedirGeometriasVisibles()
        }
        if h != "lapiz" { for t in pestanas.values { t.trazoSeguido = nil } }
        ponerPaleta()
        if decir {
            let color = (MarcasTactil.nombresColor[colorPincel] ?? colorPincel).lowercased()
            let ayuda = HerramientasTactil.ayuda(h, modo: modoPincel, color: color, simulador: VistaLecturaTactil.simulador)
            if !ayuda.isEmpty { vista.decir(ayuda, segundos: 4) }
        }
        if antes != h || h == "resaltador" || h == "lapiz" {
            let detalle = h == "resaltador" ? " (\(modoPincel), \(colorPincel))" : (h == "lapiz" ? " (\(colorLapiz), \(grosorLapiz))" : "")
            RegistroTactil.anotar("lectura herramienta: \(h)" + detalle)
        }
        if haySeleccion, gesto == nil, h == "resaltador" || h == "comentario" {
            vista.ocultarMenu()
            aplicarHerramienta()
        }
    }

    /// Tras usar una herramienta de un solo uso, Seleccionar (trasUsar de mesa.js); el Resaltador se queda
    private func trasUsar(_ h: String) {
        let nueva = HerramientasTactil.trasUsar(h, actual: herramienta)
        if nueva != herramienta { ponerHerramienta(nueva, decir: false) }
    }

    /// Esc (PantallaPrincipal): fuera lo seleccionado, la vista previa y la marca elegida y, si no había nada de eso, la
    /// herramienta vuelve a Seleccionar («Esc la suelta», AYUDAS de mesa.js)
    func soltarConEsc() {
        let habia = seleccion != nil || elegida != nil || previaDe != nil || vista.hayPrevia
        quitarSeleccion()
        if !habia && herramienta != "seleccionar" { ponerHerramienta("seleccionar", decir: false) }
    }

    /// Lo seleccionado, recién acabado de seleccionar: lo que hace la herramienta (alSeleccionar de mesa.js): el Resaltador lo
    /// resalta, lo subraya o lo tacha; el Comentario lo resalta con su comentario; las demás, el menú de edición
    private func aplicarHerramienta() {
        switch herramienta {
        case "resaltador": marcarSeleccion(HerramientasTactil.tipo(modo: modoPincel))
        case "comentario": comentarSeleccion()
        default: mostrarMenu()
        }
    }

    /// El dedo con el pincel (el Resaltador o el Comentario): selecciona por letras desde donde empezó, como arrastrar el ratón
    /// en el Mac, desplazando al llegar al borde; al soltarlo, la herramienta se aplica a lo seleccionado (aplicarHerramienta,
    /// desde actualizarSeleccion)
    private func pincelar(_ estado: UIGestureRecognizer.State, _ inicio: CGPoint, _ c: CGPoint, _ enVista: CGPoint) {
        switch estado {
        case .began:
            empezarPincel(inicio, c, enVista)
        case .changed:
            arrastrar(c, enVista)
        case .ended, .cancelled, .failed:
            soltarDedo()
        default:
            break
        }
    }

    private func empezarPincel(_ inicio: CGPoint, _ c: CGPoint, _ enVista: CGPoint) {
        toquePendiente = nil
        quitarPrevia()
        terminarTexto()
        borrarSeleccion()
        guard lecturaVisible, let t = pestanaActual(), t.documento != nil,
              let p = Seleccion.paginaCercana(inicio, marcos: t.disposicion.marcos) else { return }
        let m = t.disposicion.marco(p)
        let enPagina = CGPoint(x: inicio.x - m.minX, y: inicio.y - m.minY)
        var g = GestoSeleccion(doc: t.n, generacion: t.generacion, como: "pincel", unidad: .letra, paginaAncla: p,
                               puntoAncla: enPagina, inicioEnVista: enVista)
        g.foco = (pagina: p, punto: enPagina)
        gesto = g
        dedoEnVista = enVista
        pedirLetras(t, p)
        actualizarSeleccion()
        arrastrar(c, enVista)
    }

    // MARK: - El lápiz (0.61): escribir a mano con el Apple Pencil

    /// Un color o un grosor del menú del Lápiz: el Lápiz, con ellos (los trazos que siguen van a otra marca)
    private func elegirLapiz(_ c: String, _ g: String) {
        if LapizTactil.colores.contains(where: { $0.id == c }) { colorLapiz = c }
        if LapizTactil.grosores.contains(where: { $0.id == g }) { grosorLapiz = g }
        terminarTexto()
        for t in pestanas.values { t.trazoSeguido = nil }
        ponerHerramienta("lapiz", decir: herramienta != "lapiz")
    }

    /// Un trazo acabado (sus puntos en el lienzo; `hora`, cuando se levantó la punta, en ms de Medidas.ahora): en la página
    /// donde empezó, en el espacio del PDF. Va a la marca de los trazos seguidos si sigue valiendo (la misma página, menos de
    /// 2 s desde el de antes, el mismo color y grosor, sin pasar de 10 000 puntos y la marca como la dejó el de antes: no se ha
    /// deshecho ni cambiado) o a una marca nueva. Cada trazo, un paso del historial («Escribir a mano»). Si aún no se sabe la
    /// geometría de la página, se pide y el trazo espera (los que lleguen mientras, detrás: la cola del motor va en orden)
    private func trazoNuevo(_ puntos: [CGPoint], hora: Double) {
        guard lecturaVisible, let t = pestanaActual(), let primero = puntos.first,
              let p = Seleccion.paginaCercana(primero, marcos: t.disposicion.marcos) else {
            RegistroTactil.anotar("lectura lápiz: un trazo fuera de las páginas, sin guardar")
            return
        }
        guard let g = geometriaConocida(t, p) else {
            guard let d = t.documento else {
                vista.decir("Espera un momento: la página aún se está abriendo")
                return
            }
            let n = t.n
            let generacion = t.generacion
            MotorPDFium.compartido.en { [weak self] in
                let r = d.geometria(pagina: p)
                DispatchQueue.main.async { [weak self] in
                    guard let self = self, let t = self.pestanas[n], t.generacion == generacion, case .success(let g) = r else {
                        RegistroTactil.anotar("lectura lápiz doc=\(n): sin la geometría de la página \(p); el trazo no se ha hecho")
                        return
                    }
                    t.geometriasMarcas[p] = g
                    if self.actual == n { self.trazoNuevo(puntos, hora: hora) }
                }
            }
            return
        }
        if t.geometriasMarcas[p] == nil { t.geometriasMarcas[p] = g }
        terminarTexto()
        if seleccion != nil { borrarSeleccion() }
        soltarElegida()
        quitarPrevia()
        let m = t.disposicion.marco(p)
        let enPDF = puntos.map { g.aPDF(CGPoint(x: $0.x - m.minX, y: $0.y - m.minY)) }
        let hex = LapizTactil.hex(color: colorLapiz)
        let grosor = LapizTactil.grosor(grosorLapiz)
        var antes: MarcaPDF? = nil
        var trazo = TrazoTactil(trazos: [enPDF], grosor: grosor, opacidad: 1)
        var id = MarcasTactil.nuevoId()
        if let s = t.trazoSeguido, s.pagina == p, hora - s.hasta <= LapizTactil.juntosSi * 1000,
           let ya = marcaVisible(t, s.id), ya.tipo == "trazo", ya.texto == s.version, ya.color == hex,
           let viejo = t.versionesTrazo[s.version], viejo.grosor == grosor, let junto = LapizTactil.conOtro(viejo, enPDF) {
            antes = ya
            trazo = junto
            id = s.id
        }
        let version = LapizTactil.nuevaVersion()
        t.versionesTrazo[version] = trazo
        let nueva = LapizTactil.marca(id: id, pagina: p, trazo: trazo, hex: hex, version: version,
                                      comentario: antes?.comentario ?? "")
        cambiar(t, id, .dibujo(nueva), anterior: antes, nueva: nueva)
        t.trazoSeguido = (id: id, pagina: p, version: version, hasta: hora)
        apuntarPaso(t, "Escribir a mano", id, antes: antes, despues: marcaVisible(t, id))
        RegistroTactil.anotar("lectura lápiz doc=\(t.n): un trazo de \(enPDF.count) puntos " + (antes == nil ? "en una marca nueva" :
                              "más en la de antes") + " (\(trazo.trazos.count) trazos, \(LapizTactil.cuantos(trazo)) puntos)")
    }

    /// Con el Lápiz, la geometría de las páginas que se ven, para que un trazo no tenga que esperarla
    private func pedirGeometriasVisibles() {
        guard lecturaVisible, let t = pestanaActual(), t.documento != nil else { return }
        for p in t.disposicion.paginas(en: vista.zonaVisible) where geometriaConocida(t, p) == nil {
            let k = "\(t.n)-\(t.generacion)-\(p)"
            guard !geometriasPedidas.contains(k) else { continue }
            geometriasPedidas.insert(k)
            pedirGeometria(t, p)
        }
    }

    /// Lo escrito a mano que pinta la Mesa en una página de la pestaña a la vista (las marcas «trazo» sin guardar y lo
    /// guardado en esta sesión: VistaLecturaTactil, CapaTrazosTactil): lo que lo distingue (sus versiones, en orden) y cómo
    /// hacerlo. nil si no hay nada
    private func trazosPagina(_ p: Int) -> (clave: String, hacer: () -> [TrazoPintado])? {
        guard lecturaVisible, let t = pestanaActual(), let indices = t.marcasPorPagina[p],
              let g = t.geometriasMarcas[p] ?? geometriaConocida(t, p) else { return nil }
        var lista: [(trazo: TrazoTactil, hex: String)] = []
        var clave = ""
        for k in indices where k < t.marcas.count {
            let m = t.marcas[k]
            guard !m.oculta else { continue }
            var version: String? = nil
            var hex = m.color
            if m.tipo == "trazo" {
                version = m.texto
            } else if m.clase == "Ink", let x = t.trazosGuardados[m.id] {
                version = x.version
                hex = x.hex
            }
            guard let v = version, let trazo = t.versionesTrazo[v] else { continue }
            lista.append((trazo: trazo, hex: hex))
            clave += v + ";"
        }
        guard !lista.isEmpty else { return nil }
        clave += "\(g.giro)"
        return (clave: clave, hacer: { lista.map { LapizTactil.pintado($0.trazo, hex: $0.hex, geometria: g) } })
    }

    /// El Pencil Pro apretado o el doble toque del Pencil (`como`), según lo que prefiera el usuario en Ajustes › Apple Pencil:
    /// cambiar de herramienta (entre el Lápiz y la de antes; la goma, que la Mesa aún no tiene, también así), la paleta junto a
    /// la punta (las paletas de herramientas, colores o tinta) o nada (lo ignora, o un atajo, que hace el sistema)
    private func accionDelPencil(_ a: UIPencilPreferredAction, _ donde: CGPoint?, como: String) {
        guard lecturaVisible, pestanaActual() != nil else { return }
        if #available(iOS 17.5, *), a == .runSystemShortcut { return }
        switch a {
        case .ignore:
            return
        case .switchPrevious, .switchEraser:
            alternarLapiz()
            RegistroTactil.anotar("lectura Pencil (\(como)): cambiar de herramienta, a \(herramienta)")
        default:
            vista.paletaJunto(donde)
            RegistroTactil.anotar("lectura Pencil (\(como)): la paleta " + (donde == nil ? "donde estaba" : "junto a la punta"))
        }
    }

    /// Del Lápiz a la herramienta de antes, o de la que haya al Lápiz, diciéndolo
    private func alternarLapiz() {
        terminarTexto()
        let nueva = herramienta == "lapiz" ? (antesDelLapiz == "lapiz" ? "seleccionar" : antesDelLapiz) : "lapiz"
        ponerHerramienta(nueva, decir: false)
        vista.decir(HerramientasTactil.titulos[nueva] ?? nueva, segundos: 1.5)
    }

    /// La sombra de la punta al acercar el Pencil: con el Lápiz, su color y su grosor
    private func sombraLapiz() -> (color: UIColor, grosor: CGFloat)? {
        guard herramienta == "lapiz", lecturaVisible else { return nil }
        return (color: MarcasTactil.color(LapizTactil.hex(color: colorLapiz)), grosor: LapizTactil.grosor(grosorLapiz))
    }

    // MARK: - Notas y cuadros de texto (0.60.1; como nuevaNota, escribirEn, escribirEncima y terminarTexto de mesa.js)

    /// Un toque con el Comentario fuera de las marcas: una nota nueva, de 20 × 20 y del color del pincel, donde se tocó, y su
    /// ventanita. Aceptarla es un paso del historial («Nueva nota»); cancelarla, o dejarla vacía, la quita sin paso. Después,
    /// la herramienta vuelve a Seleccionar
    private func nuevaNota(_ t: PestanaTactil, _ p: Int, _ enPDF: CGPoint, _ g: GeometriaPagina) {
        let n = t.n
        let nota = MarcasTactil.nuevaNota(en: enPDF, pagina: p, color: colorPincel, limites: g.caja, id: MarcasTactil.nuevoId())
        let id = nota.id
        cambiar(t, id, .dibujo(nota), anterior: nil, nueva: nota)
        elegida = (doc: n, id: id)
        vista.lienzo.recuadrosCambiados()
        RegistroTactil.anotar("lectura nota nueva doc=\(n)")
        alPedirComentario("Nueva nota", "") { [weak self] texto in
            guard let self = self else { return }
            defer { self.trasUsar("comentario") }
            guard let t = self.pestanas[n], let ahora = self.marcaVisible(t, id) else { return }
            let vacio = (texto ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            guard let escrito = texto, !vacio else {
                self.cambiar(t, id, nil, anterior: ahora, nueva: nil)
                if self.elegida?.id == id { self.soltarElegida() }
                return
            }
            var x = ahora
            x.comentario = escrito
            self.cambiar(t, id, .dibujo(x), anterior: ahora, nueva: x)
            self.apuntarPaso(t, "Nueva nota", id, antes: nil, despues: self.marcaVisible(t, id))
        }
    }

    /// Escribir en un cuadro que ya estaba, en su sitio (escribirEncima de mesa.js): mientras, no se pinta en la página (lo
    /// escrito lo enseña el editor)
    private func escribirEn(_ t: PestanaTactil, _ m: MarcaPDF) {
        guard m.tipo == "texto", let l = m.lineas.first, let g = t.geometriasMarcas[l.pagina] ?? geometriaConocida(t, l.pagina) else {
            return
        }
        let caja = l.caja.standardized
        abrirEditor(t, pagina: l.pagina, arriba: CGPoint(x: caja.minX, y: caja.maxY), ancho: MarcasTactil.anchoFijo(m, limites: g.caja),
                    tam: CajaTexto.tamano(m.tamano), marca: m, geometria: g)
    }

    /// El editor del cuadro (EditorTextoTactil) encima de la página: con su texto, su letra y su color, en su sitio
    private func abrirEditor(_ t: PestanaTactil, pagina p: Int, arriba: CGPoint, ancho: CGFloat?, tam: CGFloat, marca m: MarcaPDF?,
                             geometria g: GeometriaPagina) {
        terminarTexto()
        borrarSeleccion()
        let e = EditorTextoTactil(frame: .zero)
        let x = EscrituraTactil(doc: t.n, pagina: p, geometria: g, arriba: arriba, ancho: ancho, tam: tam, id: m?.id, editor: e)
        escritura = x
        deshacerEscritura.removeAllActions()
        e.poner(texto: m?.texto ?? "", color: MarcasTactil.color(ColorMarca.hexDe(tipo: "texto", color: m?.color ?? "")), tam: tam)
        e.alCambiar = { [weak self] _ in
            self?.colocarEditor()
            self?.refrescarHistorialLuego()     // lo escrito se deshace con la paleta y con ⌘Z
        }
        e.alTamano = { [weak self] mas in self?.cambiarTamanoTexto(mas) }
        e.alBorrar = { [weak self] in self?.borrarTexto() }
        e.alAcabar = { [weak self] in self?.terminarTexto() }
        if let id = m?.id {
            elegida = (doc: t.n, id: id)
            ocultarMarca(t, id, true)
        }
        vista.ponerEditor(e)
        colocarEditor()
        e.empezar()
        refrescarHistorial()
        RegistroTactil.anotar("lectura escribir doc=\(t.n): " + (m == nil ? "cuadro nuevo" : "en un cuadro"))
    }

    /// El cuadro que se escribe, en su sitio y del tamaño que tendrá (CajaTexto.caja, como medirTexto de mesa.js: vacío, lo
    /// que ocupa «Introduce el texto aquí»)
    private func colocarEditor() {
        guard let x = escritura, let t = pestanas[x.doc], actual == x.doc, lecturaVisible else { return }
        let texto = x.editor.texto.isEmpty ? "Introduce el texto aquí" : x.editor.texto
        let caja = CajaTexto.caja(texto, arriba: x.arriba, ancho: x.ancho, tam: x.tam, limites: x.geometria.caja)
        let marco = t.disposicion.marco(x.pagina)
        let enLienzo = x.geometria.aVista(caja).offsetBy(dx: marco.minX, dy: marco.minY)
        x.editor.colocar(caja: vista.lienzo.convert(enLienzo, to: vista), zoom: vista.zoom, tam: x.tam, dentro: vista.bounds)
    }

    /// A− y A+: la letra anterior o la siguiente (TAMANOS de mesa.js), que se recuerda para los cuadros nuevos
    private func cambiarTamanoTexto(_ mas: Bool) {
        guard let x = escritura else { return }
        x.tam = HerramientasTactil.otroTamano(x.tam, mas: mas)
        tamanoTexto = x.tam
        x.editor.ponerTamano(x.tam)
        colocarEditor()
    }

    /// La papelera: el cuadro, fuera (vacío, como si se borrara lo escrito)
    private func borrarTexto() {
        guard let x = escritura else { return }
        x.editor.campo.text = ""
        terminarTexto()
    }

    /// Lo escrito, al diario (terminarTexto de mesa.js): un cuadro nuevo, el de antes cambiado o, si se ha quedado vacío,
    /// borrado; cada cosa, un paso del historial. Sin cambios, el cuadro vuelve a verse como estaba. Después, la herramienta
    /// Texto vuelve a Seleccionar
    private func terminarTexto() {
        guard let x = escritura else { return }
        let texto = MarcasTactil.textoEscrito(x.editor.texto)
        // el editor, fuera antes de soltar `escritura`: al dejar de escribir, UITextView aún habla con el historial de lo
        // escrito (deshacerActual), no con el de las marcas
        vista.quitarEditor()
        deshacerEscritura.removeAllActions()
        escritura = nil
        alSoltarTeclado()
        defer {
            trasUsar("texto")
            refrescarHistorial()
            alCambiar()
        }
        guard let t = pestanas[x.doc] else { return }
        if let id = x.id { ocultarMarca(t, id, false) }
        let antes = x.id.flatMap { marcaVisible(t, $0) }
        if texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard let id = x.id, let a = antes else { return }
            cambiar(t, id, t.deFichero.contains(id) ? .borrada : nil, anterior: a, nueva: nil)
            apuntarPaso(t, "Borrar", id, antes: a, despues: nil)
            if elegida?.id == id { soltarElegida() }
            vista.decir("Marca borrada")
            return
        }
        if let a = antes, a.texto == texto, CajaTexto.tamano(a.tamano) == x.tam { return }
        let id = x.id ?? MarcasTactil.nuevoId()
        if t.geometriasMarcas[x.pagina] == nil { t.geometriasMarcas[x.pagina] = x.geometria }
        let nueva = MarcasTactil.cuadro(texto, arriba: x.arriba, ancho: x.ancho, tam: x.tam, pagina: x.pagina,
                                        limites: x.geometria.caja, id: id, anterior: antes)
        cambiar(t, id, .dibujo(nueva), anterior: antes, nueva: nueva)
        apuntarPaso(t, antes == nil ? "Nuevo cuadro de texto" : "Escribir", id, antes: antes, despues: marcaVisible(t, id))
        elegida = (doc: t.n, id: id)
        vista.lienzo.recuadrosCambiados()
    }

    /// Deja de pintar una marca en la página, o vuelve a pintarla (DiarioMarcas.ocultas, como mesaOcultarMarca en el Mac): un
    /// cuadro mientras se escribe encima, y una nota o un cuadro mientras se arrastran (los enseña su imagen, encima)
    private func ocultarMarca(_ t: PestanaTactil, _ id: String, _ si: Bool) {
        guard t.diario.ocultas.contains(id) != si else { return }
        t.diario.ocultar(id, si)
        let paginas = Set(marcaVisible(t, id)?.paginas ?? [])
        repintarMarcas(t, paginas, dibujo: paginas)
    }

    /// Cuando el teclado de la pantalla tapa el cuadro que se escribe, la página sube lo que haga falta
    private func tecladoEn(_ r: CGRect) {
        guard let x = escritura, actual == x.doc, lecturaVisible, let pantalla = vista.window?.windowScene?.screen else { return }
        let k = vista.convert(r, from: pantalla.coordinateSpace)
        let sobra = x.editor.frame.maxY + 16 - k.minY
        guard k.minY < vista.bounds.maxY, sobra > 0 else { return }
        vista.desplazarPor(dx: 0, dy: sobra / max(vista.zoom, 0.05))
        colocarEditor()
    }

    // MARK: - Arrastrar una nota o un cuadro de texto, y ensanchar un cuadro (0.60.1; como MesaMac.arrastrar en el Mac)

    /// El asa del ancho de un cuadro de texto que ocupa `r`, en su borde derecho: de 12 × 18 puntos de la pantalla con el zoom
    /// de ahora (CajaTexto.asa en el Mac: 10 × 14, para el ratón)
    static func asa(de r: CGRect, zoom z: CGFloat) -> CGRect {
        let w = 12 / z
        let h = 18 / z
        return CGRect(x: r.maxX + 3 / z - w / 2, y: r.midY - h / 2, width: w, height: h)
    }

    /// Si un punto está sobre el asa, con lo que toca un dedo (44 puntos de la pantalla, lo que pide Apple)
    static func sobreAsa(_ r: CGRect, _ c: CGPoint, zoom z: CGFloat) -> Bool {
        return asa(de: r, zoom: z).insetBy(dx: -16 / z, dy: -13 / z).contains(c)
    }

    /// Qué lleva un dedo que empieza en `c` (lienzo): la nota o el cuadro de texto elegidos (con 12 puntos de la pantalla de
    /// holgura), o el asa del ancho del cuadro. Las de otros programas también, como en el Mac. nil: nada (el dedo desplaza,
    /// marca o selecciona, como siempre)
    private func queMover(_ c: CGPoint) -> (t: PestanaTactil, m: MarcaPDF, pagina: Int, geometria: GeometriaPagina, ensanchar: Bool)? {
        guard escritura == nil, arrastre == nil, let x = marcaElegida(), x.m.tipo == "nota" || x.m.tipo == "texto", !x.m.oculta,
              let l = x.m.lineas.first, let g = x.t.geometriasMarcas[l.pagina] else { return nil }
        let marco = x.t.disposicion.marco(l.pagina)
        let r = g.aVista(MesaTactil.cajaVista(x.m, l)).offsetBy(dx: marco.minX, dy: marco.minY)
        let z = max(vista.zoom, 0.05)
        if x.m.tipo == "texto", MesaTactil.sobreAsa(r, c, zoom: z) {
            return (t: x.t, m: x.m, pagina: l.pagina, geometria: g, ensanchar: true)
        }
        let h = 12 / z
        guard r.insetBy(dx: -h, dy: -h).contains(c) else { return nil }
        return (t: x.t, m: x.m, pagina: l.pagina, geometria: g, ensanchar: false)
    }

    private func moverElegida(_ estado: UIGestureRecognizer.State, _ inicio: CGPoint, _ c: CGPoint, _ enVista: CGPoint) {
        switch estado {
        case .began:
            guard let q = queMover(inicio) else { return }
            vista.ocultarMenu()
            arrastre = ArrastreTactil(doc: q.t.n, original: q.m, pagina: q.pagina, geometria: q.geometria, ensanchar: q.ensanchar,
                                      inicio: inicio, actual: q.m, imagen: nil)
            ocultarMarca(q.t, q.m.id, true)
            refrescarHistorial()
            seguirArrastre(c)
        case .changed:
            seguirArrastre(c)
        case .ended:
            acabarArrastre(cancelado: false)
        case .cancelled, .failed:
            acabarArrastre(cancelado: true)
        default:
            break
        }
    }

    /// El dedo se mueve: la marca en su sitio nuevo (o con su ancho nuevo), como MesaMac.arrastrar: lo movido, del lienzo al
    /// espacio del PDF (con el giro de la página), dentro de la página (CajaTexto.movida y ensanchada); encima, su imagen
    private func seguirArrastre(_ c: CGPoint) {
        guard var a = arrastre, let t = pestanas[a.doc], actual == a.doc, let l = a.original.lineas.first else { return }
        let marco = t.disposicion.marco(a.pagina)
        let p0 = a.geometria.aPDF(CGPoint(x: a.inicio.x - marco.minX, y: a.inicio.y - marco.minY))
        let p1 = a.geometria.aPDF(CGPoint(x: c.x - marco.minX, y: c.y - marco.minY))
        let limites = a.geometria.caja
        let caja: CGRect
        if a.ensanchar {
            caja = CajaTexto.ensanchada(a.original.texto, original: l.caja, dx: p1.x - p0.x, tam: CajaTexto.tamano(a.original.tamano),
                                        limites: limites)
        } else {
            caja = CajaTexto.movida(l.caja, dx: p1.x - p0.x, dy: p1.y - p0.y, limites: limites)
        }
        var x = a.original
        x.lineas = [LineaMarca(pagina: a.pagina, caja: caja)]
        if a.imagen == nil || (a.ensanchar && x != a.actual) {
            a.imagen = MesaTactil.imagen(de: x, geometria: a.geometria, escala: vista.pixelesPorPunto)
        }
        a.actual = x
        arrastre = a
        if let primera = x.lineas.first {
            let r = a.geometria.aVista(MesaTactil.cajaVista(x, primera)).offsetBy(dx: marco.minX, dy: marco.minY)
            vezMovida += 1
            vista.lienzo.ponerMovida(a.imagen, en: r)
        }
        vista.lienzo.recuadrosCambiados()       // el contorno y el asa van con ella (adornosMarcas)
    }

    /// El dedo se levanta (o el gesto se pierde): la marca en su sitio nuevo, un paso del historial («Mover la nota», «Mover
    /// el cuadro» o «Ensanchar el cuadro»), y sigue elegida, como en Acrobat (0.57.5 en el Mac). Su imagen se queda un
    /// momento, hasta que llega la página con ella
    private func acabarArrastre(cancelado: Bool) {
        guard let a = arrastre else { return }
        arrastre = nil
        let vez = vezMovida
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self = self, self.arrastre == nil, self.vezMovida == vez else { return }
            self.vista.lienzo.ponerMovida(nil, en: .zero)
        }
        refrescarHistorial()
        guard let t = pestanas[a.doc] else {
            vista.lienzo.ponerMovida(nil, en: .zero)
            return
        }
        ocultarMarca(t, a.original.id, false)
        guard !cancelado, a.actual.lineas != a.original.lineas, let antes = marcaVisible(t, a.original.id) else {
            vista.lienzo.ponerMovida(nil, en: .zero)
            vista.lienzo.recuadrosCambiados()
            return
        }
        var nueva = antes
        nueva.lineas = a.actual.lineas
        cambiar(t, a.original.id, .dibujo(nueva), anterior: antes, nueva: nueva)
        let nombre = a.original.tipo == "nota" ? "Mover la nota" : (a.ensanchar ? "Ensanchar el cuadro" : "Mover el cuadro")
        apuntarPaso(t, nombre, a.original.id, antes: antes, despues: marcaVisible(t, a.original.id))
        RegistroTactil.anotar("lectura marca movida doc=\(t.n) tipo=\(a.original.tipo)" + (a.ensanchar ? " (ensanchada)" : ""))
    }

    /// La imagen de una nota o un cuadro de texto como la pinta el motor (PintorMarcas.dibujar, del núcleo), a `escala`
    /// píxeles por punto del lienzo, para enseñarla mientras se arrastra; nil si no se puede
    static func imagen(de m: MarcaPDF, geometria g: GeometriaPagina, escala: CGFloat) -> CGImage? {
        guard let l = m.lineas.first, let pintada = Marcas.pintada(m, pagina: l.pagina) else { return nil }
        let r = g.aVista(cajaVista(m, l))
        let s = max(1, min(escala, 8))
        let w = Int((r.width * s).rounded(.up))
        let h = Int((r.height * s).rounded(.up))
        guard w > 0, h > 0, w <= 4096, h <= 4096, let espacio = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: espacio,
                                  bitmapInfo: PintorMarcas.formato) else { return nil }
        // de arriba abajo, como el mapa del motor
        ctx.translateBy(x: 0, y: CGFloat(h))
        ctx.scaleBy(x: 1, y: -1)
        let tamano = CGSize(width: g.tamanoVisto.width * s, height: g.tamanoVisto.height * s)
        guard let t = PintorMarcas.transformacion(geometria: g, origen: CGPoint(x: -r.minX * s, y: -r.minY * s), tamano: tamano),
              PintorMarcas.dibujar(pintada, en: ctx, transformacion: t, espacio: espacio) else { return nil }
        return ctx.makeImage()
    }

    // MARK: - Deshacer y rehacer (0.60.1; como la 0.52 en el Mac: VISOR.md §7b, «Deshacer y rehacer (0.52)»)

    /// El historial que usa el sistema (PantallaPrincipal.undoManager: ⌘Z y ⇧⌘Z, el menú Edición de iPadOS y los gestos de
    /// tres dedos) y la paleta: escribiendo en un cuadro, el de lo escrito; guardando o arrastrando, ninguno (como el Mac:
    /// «Espera a que acaben de guardarse las marcas»); si no, el de la pestaña a la vista
    var deshacerActual: UndoManager? {
        if escritura != nil { return deshacerEscritura }
        guard lecturaVisible, let t = pestanaActual(), !t.guardando, arrastre == nil else { return nil }
        return t.deshacer
    }

    /// Los botones de la paleta deshacen y rehacen como ⌘Z y ⇧⌘Z
    func deshacer() {
        guard let u = deshacerActual else { return }
        guard u.canUndo else {
            if u !== deshacerEscritura { vista.decir("No hay nada que deshacer") }
            return
        }
        u.undo()
    }

    func rehacer() {
        guard let u = deshacerActual else { return }
        guard u.canRedo else {
            if u !== deshacerEscritura { vista.decir("No hay nada que rehacer") }
            return
        }
        u.redo()
    }

    /// La marca `id` como se ve ahora en la pestaña (la del fichero con el diario puesto); nil si no está o está borrada
    private func marcaVisible(_ t: PestanaTactil, _ id: String) -> MarcaPDF? {
        return t.marcas.first { $0.id == id }
    }

    /// Un paso más en el historial de la pestaña, si cambia algo (apuntarPaso de mesa.js): lo que se podía rehacer se va
    private func apuntarPaso(_ t: PestanaTactil, _ nombre: String, _ id: String, antes: MarcaPDF?, despues: MarcaPDF?) {
        guard antes != despues else { return }
        let n = t.n
        t.deshacer.registerUndo(withTarget: self) { m in m.ponerPaso(n, nombre, id, estado: antes, inverso: despues) }
        t.deshacer.setActionName(nombre)
        refrescarHistorialLuego()
    }

    /// Deshacer (o rehacer) un paso: la marca, como dice el paso (ponerEstado). Si se puede, el paso contrario (UndoManager
    /// lo pone para rehacer si se está deshaciendo, y al revés) y lo cambiado, a la vista; si no, el paso se va y se dice
    private func ponerPaso(_ n: Int, _ nombre: String, _ id: String, estado: MarcaPDF?, inverso: MarcaPDF?) {
        guard let t = pestanas[n] else { return }
        let rehaciendo = t.deshacer.isRedoing
        let verbo = rehaciendo ? "rehacer" : "deshacer"
        borrarSeleccion()
        switch ponerEstado(t, id, estado) {
        case .hecho:
            t.deshacer.registerUndo(withTarget: self) { m in m.ponerPaso(n, nombre, id, estado: inverso, inverso: estado) }
            t.deshacer.setActionName(nombre)
            destacar(t, id, estado ?? inverso)
            vista.decir("\(rehaciendo ? "Rehecho" : "Deshecho"): \(nombre)")
        case .otra:
            vista.decir("No se puede \(verbo) «\(nombre)»: esa marca, de otro programa, ya se quitó del PDF al guardar.", segundos: 5)
        }
        RegistroTactil.anotar("lectura \(verbo) doc=\(n): \(nombre); sin guardar: \(MarcasTactil.resumen(t.diario))")
        refrescarHistorialLuego()
    }

    /// Deja la marca `id` como dice `f` (nil: fuera), como ponerEstado de mesa.js con mesaRestaurarMarca: justo como en el
    /// fichero, fuera del diario (se ve como allí); una del fichero que solo cambia su comentario (una nota en su sitio, una
    /// de otro programa), solo su comentario; una de otro programa que ya no está en el fichero, no se puede (.otra); las
    /// demás, dibujadas por la Mesa
    private func ponerEstado(_ t: PestanaTactil, _ id: String, _ f: MarcaPDF?) -> ResultadoPaso {
        let ahora = marcaVisible(t, id)
        let fichero = t.marcasDelFichero.first { $0.id == id }
        if elegida?.id == id {
            elegida = nil
            vista.ocultarMenu()
        }
        guard let f = f else {
            if ahora != nil || t.diario[id] != nil {
                cambiar(t, id, t.deFichero.contains(id) ? .borrada : nil, anterior: ahora, nueva: nil)
            }
            return .hecho
        }
        // 0.61: lo escrito a mano y guardado en esta sesión, otra vez como se guardó (el fichero lo tiene como «otra»: Ink)
        if f.tipo == "trazo", let x = fichero, x.clase == "Ink", let gu = t.trazosGuardados[id], gu.version == f.texto,
           f.comentario == x.comentario {
            RegistroTactil.anotar("lectura marca otra vez como en el fichero doc=\(t.n) tipo=trazo")
            cambiar(t, id, nil, anterior: ahora, nueva: x)
            return .hecho
        }
        if let x = fichero, MarcasTactil.comoEnFichero(f, x) {
            RegistroTactil.anotar("lectura marca otra vez como en el fichero doc=\(t.n) tipo=\(x.tipo)")
            cambiar(t, id, nil, anterior: ahora, nueva: x)
            return .hecho
        }
        if let x = fichero, MarcasTactil.soloComentario(f, x) {
            cambiar(t, id, .comentario(f.comentario), anterior: ahora, nueva: f)
            return .hecho
        }
        if f.tipo == "otra" { return .otra }
        cambiar(t, id, .dibujo(f), anterior: ahora, nueva: f)
        return .hecho
    }

    /// Lo deshecho o rehecho, a la vista (destacarPaso de mesa.js y MesaLectura.destacar): si no se ve, la lectura va a ello;
    /// la marca, si sigue, lleva su contorno 1,5 s
    private func destacar(_ t: PestanaTactil, _ id: String, _ donde: MarcaPDF?) {
        guard actual == t.n, lecturaVisible else { return }
        if let m = marcaVisible(t, id) ?? donde, let l = m.lineas.first,
           let g = t.geometriasMarcas[l.pagina] ?? geometriaConocida(t, l.pagina) {
            let marco = t.disposicion.marco(l.pagina)
            let caja = g.aVista(MesaTactil.cajaVista(m, l)).offsetBy(dx: marco.minX, dy: marco.minY)
            if !vista.zonaVisible.contains(caja) { vista.irA(y: caja.minY - 60, centroX: caja.midX) }
        }
        guard marcaVisible(t, id) != nil else { return }
        vezDestacada += 1
        let vez = vezDestacada
        destacada = (doc: t.n, id: id)
        vista.lienzo.recuadrosCambiados()
        DispatchQueue.main.asyncAfter(deadline: .now() + MesaTactil.destacadaDura) { [weak self] in
            guard let self = self, self.vezDestacada == vez, self.destacada != nil else { return }
            self.destacada = nil
            self.vista.lienzo.recuadrosCambiados()
        }
    }

    /// Los botones de deshacer y rehacer de la paleta, con lo que haya en el historial que manda ahora (deshacerActual)
    private func refrescarHistorial() {
        guard let u = deshacerActual else {
            vista.paleta.ponerHistorial(deshacer: nil, rehacer: nil)
            return
        }
        vista.paleta.ponerHistorial(deshacer: u.canUndo ? u.undoActionName : nil, rehacer: u.canRedo ? u.redoActionName : nil)
    }

    /// La paleta, al día también en la vuelta siguiente del hilo principal: UndoManager cierra cada paso al acabar la vuelta en
    /// la que se apuntó (groupsByEvent), y hasta entonces puede no contarlo
    private func refrescarHistorialLuego() {
        refrescarHistorial()
        DispatchQueue.main.async { [weak self] in self?.refrescarHistorial() }
    }

    /// El teclado de la pantalla, por si tapa el cuadro que se escribe
    private func escucharHistorial() {
        observadorTeclado = NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification,
                                                                   object: nil, queue: .main) { [weak self] aviso in
            guard let r = (aviso.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
            self?.tecladoEn(r)
        }
    }

    /// Un cambio en el diario de una pestaña (nil: la marca sale de él, una nueva que se borra), como MesaLectura.cambiar: la
    /// lista y las de cada página otra vez, la geometría de las páginas nuevas, el diario al motor con las páginas que hay que
    /// volver a preparar (las de antes y las de ahora; con solo otro comentario, ninguna) y, si cambia el dibujo, esas páginas
    /// otra vez (repintarMarcas); sus adornos y la barra (« •» con algo sin guardar). Al registro, solo cuentas
    private func cambiar(_ t: PestanaTactil, _ id: String, _ cambio: CambioMarca?, anterior: MarcaPDF?, nueva: MarcaPDF?) {
        if let x = cambio { t.diario.poner(id, x) } else { t.diario.quitar(id) }
        t.marcas = Marcas.aplicar(t.diario, a: t.marcasDelFichero)
        t.marcasPorPagina = Marcas.porPagina(t.marcas)
        for p in nueva?.paginas ?? [] where t.geometriasMarcas[p] == nil {
            if let g = geometriaConocida(t, p) { t.geometriasMarcas[p] = g } else { pedirGeometria(t, p) }
        }
        var paginas = Set(anterior?.paginas ?? []).union(nueva?.paginas ?? [])
        // solo otro comentario: su dibujo no cambia (0.60.1: salvo si no se veía, borrada, y vuelve al deshacer el borrado)
        if case .comentario? = cambio, anterior != nil { paginas = [] }
        var dibujo = MarcasTactil.mismoDibujo(anterior, nueva) ? Set<Int>() : paginas
        // 0.61: lo escrito a mano sin guardar lo pinta la Mesa encima de la página (CapaTrazosTactil): su imagen no cambia,
        // salvo si es una marca del fichero (PDFium la pinta o, cambiada o borrada, la esconde)
        if !t.deFichero.contains(id), nueva?.tipo == "trazo" || anterior?.tipo == "trazo" { dibujo = [] }
        RegistroTactil.anotar("lectura marca cambiada doc=\(t.n) tipo=\(nueva?.tipo ?? anterior?.tipo ?? "?"): "
                              + (nueva == nil ? "borrada" : "puesta") + "; sin guardar: \(MarcasTactil.resumen(t.diario))")
        repintarMarcas(t, paginas, dibujo: dibujo)
        if actual == t.n && lecturaVisible { vista.lienzo.recuadrosCambiados() }
        alCambiar()
    }

    /// El diario, al documento de la pestaña (en la cola del motor, antes de lo que se pida después; `paginas`, las que el
    /// motor vuelve a preparar al dibujarlas) y, de las páginas cuyo dibujo cambia (`dibujo`), lo del cupo fuera: su versión
    /// sube (lo pedido antes no vale) y, mientras llega lo nuevo, la imagen que se veía de cada una se queda de foto (como en
    /// R3); después, otra vez lo que se ve
    private func repintarMarcas(_ t: PestanaTactil, _ paginas: Set<Int>, dibujo: Set<Int>) {
        if let d = t.documento {
            let diario = t.diario
            MotorPDFium.compartido.en { d.ponerDiario(diario, paginas: paginas) }
        }
        guard !dibujo.isEmpty else { return }
        let seVe = actual == t.n && lecturaVisible
        let visibles = seVe ? Set(t.disposicion.paginas(en: vista.zonaVisible)) : Set<Int>()
        for p in dibujo {
            t.versionMarcas[p, default: 0] += 1
            if visibles.contains(p), t.fotos[p] == nil, let k = claveMostrada(t, p), let img = cupo.valor(k) { t.fotos[p] = img }
            for k in cupo.claves(doc: t.n, pagina: p) { _ = cupo.quitar(k) }
        }
        if seVe {
            vista.actualizarLienzo()
            pedirDibujos()
        }
    }

    /// Los adornos de las marcas de una página, en la página vista (como MesaLectura.adornosMarcas): la señal de las que
    /// tienen comentario (un punto de su color al final de su último renglón; las notas, no: son su icono) y el contorno de
    /// la elegida (lo suyo de esa página, unido, con 2 puntos de margen)
    private func adornosMarcas(_ p: Int) -> [AdornoMarca] {
        guard lecturaVisible, let t = pestanaActual(), let g = t.geometriasMarcas[p] else { return [] }
        var r: [AdornoMarca] = []
        for k in t.marcasPorPagina[p] ?? [] where k < t.marcas.count {
            let m = t.marcas[k]
            guard !m.oculta, m.tipo != "nota", m.tipo != "texto", let ultima = m.lineas.last, ultima.pagina == p,
                  MarcasTactil.conComentario(m) else { continue }
            let b = ultima.caja.standardized
            let hex = ColorMarca.paraDibujar(clase: m.clase, color: m.color, comentario: m.comentario)?.hex
                ?? ColorMarca.hexDe(tipo: m.tipo, color: ColorMarca.nombre(m.color, tipo: m.tipo))
            r.append(AdornoMarca(caja: g.aVista(CGRect(x: b.maxX + 1, y: b.maxY - 5, width: 8, height: 8)), clase: .senal(hex)))
        }
        if let e = elegida, e.doc == t.n, var m = t.marcas.first(where: { $0.id == e.id }), !m.oculta {
            // 0.60.1: mientras se arrastra, donde va; mientras se escribe en ella, sin contorno (el editor lleva su filo)
            if let a = arrastre, a.doc == t.n, a.original.id == m.id { m = a.actual }
            let cajas = m.lineas.filter { $0.pagina == p }.map { MesaTactil.cajaVista(m, $0) }
            if let primera = cajas.first, escritura?.id != m.id {
                let u = cajas.dropFirst().reduce(primera) { $0.union($1) }
                r.append(AdornoMarca(caja: g.aVista(u).insetBy(dx: -2, dy: -2), clase: .contorno))
                // 0.60.1: el asa del ancho de un cuadro de texto (RecuadroMesa, conAsa)
                if m.tipo == "texto" {
                    r.append(AdornoMarca(caja: MesaTactil.asa(de: g.aVista(u), zoom: max(vista.zoom, 0.05)), clase: .asa))
                }
            }
        }
        // 0.60.1: lo deshecho o rehecho, con su contorno un momento (destacar)
        if let d = destacada, d.doc == t.n, d.id != elegida?.id, let m = t.marcas.first(where: { $0.id == d.id }), !m.oculta {
            let cajas = m.lineas.filter { $0.pagina == p }.map { MesaTactil.cajaVista(m, $0) }
            if let primera = cajas.first {
                let u = cajas.dropFirst().reduce(primera) { $0.union($1) }
                r.append(AdornoMarca(caja: g.aVista(u).insetBy(dx: -2, dy: -2), clase: .contorno))
            }
        }
        return r
    }

    // MARK: - Guardar las marcas (0.60): en el mismo PDF, solo, como Acrobat

    /// Si alguna pestaña tiene marcas sin guardar
    var hayCambios: Bool { pestanas.values.contains { !$0.diario.vacio || $0.guardando || $0.pendienteICloud } }

    /// Si sigue abierta la pestaña `n`
    func existe(_ n: Int) -> Bool { pestanas[n] != nil }

    /// El título de la pestaña `n` (sin la señal de lo que tiene sin guardar)
    func titulo(_ n: Int) -> String? { pestanas[n]?.titulo }

    /// ⌘S: las de la pestaña a la vista, ya, con un aviso de cómo fue
    func guardarActual() {
        guard lecturaVisible, let t = pestanaActual() else { return }
        terminarTexto()         // 0.60.1: lo escrito en un cuadro, también
        guard !t.diario.vacio || t.guardando || t.pendienteICloud else {
            vista.decir("No hay marcas sin guardar")
            return
        }
        vista.decir("Guardando las marcas…", segundos: 20)
        let titulo = t.titulo
        guardar(t, motivo: "con ⌘S") { [weak self] r in
            guard let self = self else { return }
            switch r {
            case .hecho, .nada:
                self.vista.decir("Marcas guardadas en el PDF")
            case .fallo(let texto):
                self.vista.decir("No se han podido guardar las marcas")
                self.alAvisar("No se han podido guardar las marcas de «\(titulo)»", texto + " Siguen sin guardar en su pestaña.")
            }
        }
    }

    /// Las de una pestaña que se deja de ver (por otra o por la lista), si tiene algo sin guardar. Si no se puede, se dice
    /// (sin MuPDF, una sola vez por pestaña: no se podrá nunca)
    private func guardarSiHace(_ n: Int, motivo: String) {
        guard let t = pestanas[n], !t.diario.vacio || t.pendienteICloud else { return }
        let titulo = t.titulo
        guardar(t, motivo: motivo) { [weak self] r in
            guard let self = self, case .fallo(let texto) = r, let t = self.pestanas[n] else { return }
            if !GuardadoTactil.disponible {
                guard !t.avisadaSinGuardar else { return }
                t.avisadaSinGuardar = true
            }
            self.alAvisar("No se han podido guardar las marcas de «\(titulo)»", texto + " Siguen sin guardar en su pestaña.")
        }
    }

    /// Al pasar la app al fondo: las de todas las pestañas; `listo`, cuando acaban todas (bien o mal: lo que no se pudo
    /// guardar sigue en su pestaña, con su « •», y en el registro)
    func guardarTodas(motivo: String, listo: @escaping () -> Void) {
        terminarTexto()         // 0.60.1
        acabarArrastre(cancelado: true)
        let lista = orden.compactMap { pestanas[$0] }.filter { !$0.diario.vacio || $0.guardando || $0.pendienteICloud }
        guard !lista.isEmpty else {
            listo()
            return
        }
        var faltan = lista.count
        for t in lista {
            guardar(t, motivo: motivo) { _ in
                faltan -= 1
                if faltan == 0 { listo() }
            }
        }
    }

    /// Antes de cerrar una pestaña: lo que tenga sin guardar, al PDF (como Acrobat al cerrar un documento); `listo`, cómo fue
    func guardarAntesDeCerrar(_ n: Int, listo: @escaping (ResultadoGuardarTactil) -> Void) {
        if escritura?.doc == n { terminarTexto() }       // 0.60.1
        if arrastre?.doc == n { acabarArrastre(cancelado: true) }
        guard let t = pestanas[n], !t.diario.vacio || t.guardando || t.pendienteICloud else {
            listo(.nada)
            return
        }
        guardar(t, motivo: "al cerrar la pestaña", listo: listo)
    }

    /// Guarda en el PDF de la pestaña lo que tiene sin guardar (el encargo de MarcasTactil, con GuardadoTactil en su cola) y,
    /// si sale bien, sigue en `trasGuardar`. Si ya se está guardando, se guarda otra vez al acabar, y `listo` espera a esa vez
    private func guardar(_ t: PestanaTactil, motivo: String, listo: ((ResultadoGuardarTactil) -> Void)? = nil) {
        if let l = listo { t.alGuardar.append(l) }
        if t.guardando {
            t.guardarOtraVez = true
            return
        }
        guard !t.diario.vacio else {
            if t.pendienteICloud && t.origen != nil {      // 0.61.1: lo guardado que no llegó a iCloud, otra vez
                llevarAICloud(t) { [weak self] r in self?.acabarGuardar(t, r) }
                return
            }
            acabarGuardar(t, .nada)
            return
        }
        let antes = t.diario
        let encargo = MarcasTactil.encargo(antes, fichero: t.marcasDelFichero, deFichero: t.deFichero, trazos: t.versionesTrazo)
        guard !encargo.poner.isEmpty || !encargo.quitar.isEmpty else {
            // nada de lo del diario cambia el fichero (lo de una marca que ya no está en él): queda como guardado
            t.diario = t.diario.trasGuardar(antes)
            alCambiar()
            acabarGuardar(t, .nada)
            return
        }
        t.guardando = true
        refrescarHistorial()        // 0.60.1: mientras se guarda, no se deshace (como en el Mac)
        let n = t.n
        let url = t.url
        let t0 = Medidas.ahora()
        let poner = encargo.poner
        let quitar = encargo.quitar
        GuardadoTactil.cola.async { [weak self] in
            let r = GuardadoTactil.guardar(url, poner: poner, quitar: quitar)
            let ms = Medidas.ahora() - t0
            DispatchQueue.main.async { [weak self] in
                self?.guardado(n, antes, r, motivo: motivo, ms: ms)
            }
        }
    }

    /// Lo que contestó GuardadoTactil. Bien: trasGuardar y, si cambió algo mientras (y se pidió), otra vez. Mal: todo sigue
    /// sin guardar. Al registro, solo cuentas y el código del fallo
    private func guardado(_ n: Int, _ antes: DiarioMarcas, _ r: RespuestaGuardar, motivo: String, ms: Double) {
        guard let t = pestanas[n] else { return }       // cerrada mientras: ya se dijo a quien esperaba
        t.guardando = false
        refrescarHistorial()        // 0.60.1
        guard r.ok else {
            RegistroTactil.anotar("lectura guardar doc=\(n) \(motivo): no se ha podido (\(r.codigo)); \(Medidas.ms(ms))")
            t.guardarOtraVez = false
            acabarGuardar(t, .fallo(r.paraElUsuario))
            return
        }
        RegistroTactil.anotar("lectura guardar doc=\(n) \(motivo): puestas \(r.puestas), quitadas \(r.quitadas); "
                              + (r.incremental ? "al final del fichero" : "entero (estaba dañado)") + " en \(Medidas.ms(ms))")
        trasGuardar(t, antes)
        let otraVez = t.guardarOtraVez && !t.diario.vacio
        t.guardarOtraVez = false
        if otraVez {
            guardar(t, motivo: motivo)
            return
        }
        if t.origen != nil {        // 0.61.1: lo guardado en la copia de la caché, a iCloud
            let hecho = ResultadoGuardarTactil.hecho(puestas: r.puestas, quitadas: r.quitadas)
            llevarAICloud(t) { [weak self] x in self?.acabarGuardar(t, x.bien ? hecho : x) }
            return
        }
        acabarGuardar(t, .hecho(puestas: r.puestas, quitadas: r.quitadas))
    }

    /// 0.61.1: lo guardado en la copia de la caché, a iCloud: a la copia de la pestaña o, la primera vez desde un original, a
    /// una «(copia iPad)» nueva junto a él; la pestaña pasa a ser esa copia (su título). Si no llega, la pestaña sigue con « •»
    /// (`pendienteICloud`) y `listo` lo dice (al cerrarla, se pregunta, como con un fallo al guardar)
    private func llevarAICloud(_ t: PestanaTactil, listo: @escaping (ResultadoGuardarTactil) -> Void) {
        guard let o = t.origen else {
            listo(.nada)
            return
        }
        t.pendienteICloud = true
        let n = t.n
        let local = t.url
        let t0 = Medidas.ahora()
        ICloudTactil.cola.async { [weak self] in
            let r = ICloudTactil.llevar(local, origen: o)
            let ms = Medidas.ahora() - t0
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                guard let t = self.pestanas[n] else {
                    listo(r.error == nil ? .nada : .fallo(r.error ?? ""))
                    return
                }
                if let destino = r.destino {
                    let primera = !(t.origen?.enCopia ?? true)
                    t.origen?.destino = destino
                    t.origen?.enCopia = true
                    t.pendienteICloud = false
                    RegistroTactil.anotar("icloud llevar doc=\(n): " + (primera ? "en una copia nueva" : "en su copia")
                                          + " en \(Medidas.ms(ms))")
                    if primera && self.actual == n && self.lecturaVisible {
                        self.vista.decir("El original no se toca: las marcas están en «\(t.titulo)», en iCloud", segundos: 4)
                    }
                    self.alCambiar()
                    if primera { self.alLlevadoICloud() }
                    listo(.hecho(puestas: 0, quitadas: 0))
                } else {
                    t.pendienteICloud = true        // aunque otra subida de antes acabara bien después de empezar esta
                    RegistroTactil.anotar("icloud llevar doc=\(n): no se pudo en \(Medidas.ms(ms))")
                    self.alCambiar()
                    listo(.fallo("Están guardadas en el iPad, pero no han llegado a iCloud (\(r.error ?? "sin respuesta")). "
                                 + "Se intentará otra vez al guardar o al dejar la pestaña."))
                }
            }
        }
    }

    /// A quien esperaba a que se guardara la pestaña
    private func acabarGuardar(_ t: PestanaTactil, _ r: ResultadoGuardarTactil) {
        let esperan = t.alGuardar
        t.alGuardar = []
        for l in esperan { l(r) }
    }

    /// Tras guardar bien lo que había en `antes` (como MesaLectura.pasarA en el Mac): el fichero ya lo tiene (sus ids y sus
    /// marcas, hasta que se lean otra vez de él), en el diario queda lo cambiado mientras (DiarioMarcas.trasGuardar), su
    /// huella es la de ahora (al reabrir no cuenta como cambiado fuera: lo que se ve y lo seleccionado se quedan), su
    /// documento se abre otra vez del fichero guardado (las imágenes del cupo son iguales y se quedan) y sus marcas se
    /// vuelven a leer
    private func trasGuardar(_ t: PestanaTactil, _ antes: DiarioMarcas) {
        var ids = t.deFichero
        for id in antes.orden {
            switch antes[id] {
            case .dibujo(let m)?:
                ids.insert(id)
                if m.tipo == "trazo" { t.trazosGuardados[id] = (version: m.texto, hex: m.color) }     // 0.61
            case .borrada?:
                ids.remove(id)
                t.trazosGuardados[id] = nil
            default: break
            }
        }
        t.marcasDelFichero = Marcas.aplicar(antes, a: t.marcasDelFichero)
        t.deFichero = ids
        t.diario = t.diario.trasGuardar(antes)
        t.marcas = Marcas.aplicar(t.diario, a: t.marcasDelFichero)
        t.marcasPorPagina = Marcas.porPagina(t.marcas)
        t.huella = HuellaFichero.de(t.url)
        if t.documento != nil {
            reabrirGuardado(t)
        } else if t.reabriendo {
            t.reabrirTrasGuardar = true
        }
        empezarMarcas(t)
        if actual == t.n && lecturaVisible { vista.lienzo.recuadrosCambiados() }
        alCambiar()
    }

    /// El documento de la pestaña, otra vez del fichero (el de antes, cerrado en la cola del motor); lo de antes ya no vale
    private func reabrirGuardado(_ t: PestanaTactil) {
        guard let viejo = t.documento else { return }
        t.documento = nil
        t.generacion += 1
        if abiertasPedidas?.doc == t.n { abiertasPedidas = nil }
        enCamino = enCamino.filter { $0.key.doc != t.n }
        MotorPDFium.compartido.en { viejo.cerrar() }
        reabrir(t)
    }
}
