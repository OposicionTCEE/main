// La Mesa con el visor propio (0.19, F2, primera parte): lo que el puente le pide a la Mesa cuando en Ajustes › Mesa se elige
// el visor de prueba con PDFium (mesaReiniciar {motor: "pdfium"}). Cumple las órdenes y los avisos de lectura del contrato del
// puente (VISOR.md §6: abrir, mostrar, cerrar, marco, ir, desplazar, zoom, buscar —desde la 0.29— y el aviso «pagina»); las
// demás contestan que en el visor de prueba aún no están (marcar, F4). Desde la 0.44, copiar (F3).
//
// Seleccionar (0.40, F3): arrastrar con el ratón selecciona texto con la regla de Seleccion.swift, de una página a otra si
// se ven las dos, y lo seleccionado se pinta partido en los huecos grandes. Un clic sin arrastrar lo quita. La letra de cada
// punto se calcula en el hilo principal con las letras de su página, que se piden al motor la primera vez y se guardan las
// de las 10 últimas páginas usadas (R6, `letrasRecientes`), con sus trozos desde la 0.41. Los recuadros se calculan solo
// para las páginas de la zona (lo que se ve y media pantalla más arriba y abajo) y se guardan con su tramo y su franja: al
// desplazarse, solo los de las páginas nuevas. Desde la 0.41, la regla de columnas: dentro de una página, con partes lado a
// lado, solo las columnas por las que pasa el arrastre (`SeleccionTexto.franja`). Desde la 0.44, mesaCopiar (⌘C) copia lo
// seleccionado con la regla de Copiar.swift (`copiar`). Desde la 0.42, al llegar al borde arrastrando, lo que se ve se
// desplaza, cada vez más deprisa (AlBorde.swift: la cuenta; aquí, el reloj `relojBorde`, que mueve lo que se ve y con ello
// el foco); desde la 0.43.1, con los milisegundos de `Medidas.ahora()` bien contados (`AlBorde.paso`): en la 0.42 empezaba
// ya a lo más deprisa.
//
// Memoria (VISOR.md §9, «Memoria»): R1 (el cupo; desde la 0.27, también con trozos), R2 (reciclar a las 100 páginas leídas, en el motor),
// R3 (desde la 0.22: vaciar las pestañas que llevan `esperaVaciar` sin estar a la vista; 5 s de prueba, 120 s en F5), R4
// (desde la 0.23: los avisos de memoria de macOS; el menú Pruebas los finge), R5 (abiertas solo las páginas visibles) y R8
// (las líneas «memoria» del registro).
//
// R3 (0.22): la pestaña a la vista es la activa con la Mesa en pantalla (`aLaVista`). La que deja de verse hace su foto
// (FotoPestana, Vaciado.swift) y empieza a contar (VaciadoPestanas); a su hora, se vacía: su documento se cierra en PDFium
// (`documento` = nil) y sus imágenes salen del cupo. Al volver, la foto se ve al instante, el documento se reabre (si el
// fichero cambió, el nuevo; si ya no tiene esa página, la última) y la foto se va cuando llega cada página. Lo que llega del
// motor lleva la `generacion` de la pestaña: lo de un documento ya cerrado no se usa.
//
// Nitidez (0.19.1, I12): la vista va en píxeles enteros de la ventana y, junto a cada línea «memoria», una línea «nitidez» dice
// cómo cayeron las páginas en los píxeles (de prueba, como las de memoria: se quita en F5).
//
// Pellizco (0.19.3): mientras dura, las páginas que se ven se piden al zoom del momento cada `pausaPellizco` como mucho, sin
// esperar a que se levanten los dedos (`pedirDuranteElPellizco`).
//
// Trozos (0.27): con más zoom del que cabe en la página entera (ladoMaximo), lo que se ve se pide además a la escala de la
// pantalla en trozos (`Trozos`), que el lienzo pinta encima de la página entera estirada (no durante un pellizco). Y las
// pequeñas se piden también `pantallasLejos` pantallas más allá, hacia donde se va (`direccion`): al bajar deprisa siempre
// hay alguna pendiente, y las buenas esperan solas.
//
// Miniaturas (0.28): con el panel lateral abierto en Miniaturas, la página web manda su sitio en `marco` (lado) y ahí va
// `miniaturas` (VistaMiniaturas, Miniaturas.swift), junto a la vista de lectura. Desde la 0.28.1, la de la página que se lee
// queda en medio del panel, salvo cuando se llega a ella pulsándola (`irDesdeMiniatura`): entonces el panel no se mueve. Cada miniatura es la versión pequeña de su
// página (la de la 0.26), del mismo cupo y por la misma cola, tras los trozos y antes de las buenas de alrededor; las que se
// ven en el panel, protegidas (R1). Desde la 0.28, R1 ya no tira la versión pequeña cuando llega la buena (es también la
// miniatura): sale del cupo cuando le toca, la que menos se ha usado; y una pequeña que llega no quita nada.
//
// Búsqueda (0.29): como la de MesaMac (en todo el documento, sin mayúsculas ni tildes, lo hallado resaltado y el primero
// desde la página a la vista), con Busqueda.swift, que además une las palabras partidas a final de renglón. Recorre el
// documento en la cola del motor de `paginasPorTanda` en `paginasPorTanda` páginas, para que las imágenes no esperen detrás,
// y contesta a la página al acabar. R7: guarda el texto plegado de cada página recorrida (`Pestana.plegados`); con él, la
// búsqueda siguiente no carga las páginas en las que no está lo buscado. Se suelta al vaciar (R3) o cerrar la pestaña. R6
// (las letras de las 10 últimas páginas) no hace falta: los recuadros de lo hallado se guardan al buscar.
//
// Página pequeña primero (0.26): mientras no hay ninguna imagen de una página, se pide antes una versión pequeña
// (`ladoPequeno` píxeles en su lado mayor: ~0,5 MB, como las miniaturas), que se enseña estirada hasta que llega la buena:
// al bajar deprisa, la página se ve borrosa un momento en vez de en blanco. Al motor se le pide de dos en dos
// (`enVueloMaximo`), en el orden de `ordenDibujos` (`ColaDibujos`): lo urgente no espera detrás de lo ya pedido. Desde la
// 0.30, de esas dos, como mucho una que no sea pequeña (`buenasEnVueloMaximo`, `siguienteParaPedir`): una pequeña nueva
// espera como mucho a la buena que se está dibujando, no a dos; y las pequeñas se piden seis pantallas por delante (antes, tres).
//
// Libros en disco y preparación (0.32; VISOR.md §9, «Libros en disco»): al ponerse en pantalla, cada libro tiene su huella y
// su carpeta en disco (LibrosEnDisco.swift; solo los tres últimos). En los ratos libres del motor (nada que dibujar ni en
// camino, sin desplazar ni hacer zoom, sin búsqueda), la pestaña a la vista se prepara página a página, desde la que se lee
// hacia delante y luego hacia atrás: su texto plegado (R7), para que la primera búsqueda no lo lea, y su versión pequeña, al
// disco. Las pequeñas que ya están en disco se leen de allí, fuera de la cola del motor (`enDisco`), y las que dibuja el
// motor también se guardan. Las letras más negras de la 0.32, con su carpeta de pequeñas aparte, se quitaron en la 0.33
// (VISOR.md §2): la carpeta vieja la borra LibrosEnDisco.preparar.
//
// Fluidez (0.25, de prueba: se quita en F5): cada racha de desplazamiento o de zoom deja una línea «medida desplazar doc=N
// (visor propio)» con la misma regla que la del visor de Apple (0.15; `SesionDesplazamiento`), los atascos del hilo principal
// mientras dura (`VigiaAtascos`, igual que en el de Apple), lo que tardó en pintarse el lienzo, el zoom al acabar y si hubo
// pellizco, para comparar los dos visores en la puerta 2. Desde la 0.33 (también de prueba), las vueltas largas del hilo
// principal durante la racha (`VigiaVueltas`: en qué parte de la vuelta se va el tiempo, lo nuestro de cada parte y qué
// páginas se pintaron estiradas), cada una con su línea «lectura vuelta larga», y, en la línea de la racha y en la de la
// memoria, las imágenes del motor vivas fuera del cupo (el lienzo preparado de la 0.33 salía vacío y se quitó en la 0.34).
//
// La 0.35 ajustaba el cupo a lo que la vista retiene fuera de él; vació el cupo y dejó páginas en blanco sin bajar la
// memoria, y la 0.36 lo quitó (VISOR.md §9, «Resultado de la 0.35»): lo retenido se sigue midiendo (lo más que hubo en
// cada racha). Desde la 0.36, para la prueba fija (PruebaFija.swift): `alCerrarRacha`, `alAcabarPreparacion` y `retirar`.
// Desde la 0.36.2, de las imágenes que hay de una página se pinta la que mejor cabe (`mejorQueCabe`), no la más grande: nunca
// una que haya que encoger más de 4 veces (VISOR.md §9, «Resultado de la 0.36.1 a ×2»). Desde la 0.37, `ponerLienzo`: el
// lienzo por capas (LienzoCapas.swift) o el de ahora.
//
// No depende de TCEE.swift (I2): el registro y los avisos a la página entran como funciones (`anotar`, `avisar`), y la vista
// web, como una NSView cualquiera.

import AppKit

/// Un conjunto con cerrojo: el hilo principal dice qué imágenes siguen haciendo falta y la cola del motor lo mira antes de
/// pintar una (así no pinta las que ya no se van a ver)
final class ConjuntoSeguro<T: Hashable> {
    private var elementos = Set<T>()
    private let cerrojo = NSLock()

    func poner(_ nuevos: Set<T>) {
        cerrojo.lock()
        elementos = nuevos
        cerrojo.unlock()
    }

    func contiene(_ x: T) -> Bool {
        cerrojo.lock()
        defer { cerrojo.unlock() }
        return elementos.contains(x)
    }
}

final class MesaLectura: NSObject {
    let vista = VistaLectura(frame: .zero)
    /// 0.28: las miniaturas del panel lateral, donde la página web deja el hueco (marco › lado)
    let miniaturas = VistaMiniaturas(frame: .zero)
    /// Para apuntar en el registro de la Mesa (RegistroMesa.anotar) y avisar a la página (MesaMac.avisar): los pone el puente
    var anotar: (String) -> Void = { _ in }
    var avisar: ([String: Any]) -> Void = { _ in }

    static let limiteCupo = 268_435_456     // R1: 256 MiB
    static let umbralReciclado = 100        // R2
    static let pausaPellizco: TimeInterval = 0.15   // 0.19.3: durante un pellizco, pedir imágenes como mucho cada 0,15 s
    /// R3: segundos seguidos sin estar a la vista para vaciar una pestaña. De prueba, 5 s (0.22, pedido por el usuario el
    /// 10/12/2026); en F5, VaciadoPestanas.esperaProduccion (120 s)
    static let esperaVaciar: TimeInterval = VaciadoPestanas.esperaPrueba
    let cupo = CupoImagenes<CGImage>(limite: MesaLectura.limiteCupo)
    /// 0.29: páginas que se recorren en cada trabajo de la búsqueda en la cola del motor, y hasta cuántos hallazgos
    static let paginasPorTanda = 4
    static let maximoHallados = 10_000

    /// 0.29: un sitio donde está lo buscado: su página y sus recuadros en la página vista (puntos desde la esquina de arriba a
    /// la izquierda: GeometriaPagina.aVista)
    fileprivate struct Encontrado {
        let pagina: Int
        let cajas: [CGRect]
    }

    /// 0.29: la búsqueda que está recorriendo el documento; contesta a la página con `listo` al acabar (o al dejarla)
    fileprivate final class BusquedaEnCurso {
        let doc: Int
        let generacionPestana: Int
        let consulta: [Unicode.Scalar]
        let texto: String
        let listo: ([String: Any]) -> Void
        let inicio: Double
        var siguiente = 1
        var encontrados: [Encontrado] = []
        var desdeTexto = 0          // páginas resueltas con el texto guardado (R7), sin cargarlas en PDFium
        var desdePDFium = 0         // páginas cargadas en PDFium
        var sinLetras = 0           // páginas sin ninguna letra (escaneadas sin texto reconocido)
        var fallos = 0

        init(doc: Int, generacionPestana: Int, consulta: [Unicode.Scalar], texto: String,
             listo: @escaping ([String: Any]) -> Void, inicio: Double) {
            self.doc = doc
            self.generacionPestana = generacionPestana
            self.consulta = consulta
            self.texto = texto
            self.listo = listo
            self.inicio = inicio
        }
    }

    /// 0.32: la preparación de una pestaña en los ratos libres del motor: el orden de sus páginas, por dónde va y lo que lleva
    /// hecho, para la línea «lectura preparada»
    fileprivate final class Preparacion {
        let generacion: Int
        let orden: [Int]
        let inicio: Double              // ms (Medidas.ahora)
        let textoDelDisco: Int
        let pequenasAlEmpezar: Int
        var siguiente = 0
        var enMarcha = false
        var esperando = false
        var acabada = false
        var msMotor: Double = 0
        var textos = 0                  // páginas cuyo texto se ha leído ahora de PDFium
        var pequenas = 0                // pequeñas dibujadas ahora para el disco
        var fallos = 0
        var pausas = 0                  // veces que ha tenido que esperar (dibujos, desplazamiento, zoom, búsqueda)

        init(generacion: Int, orden: [Int], inicio: Double, textoDelDisco: Int, pequenasAlEmpezar: Int) {
            self.generacion = generacion
            self.orden = orden
            self.inicio = inicio
            self.textoDelDisco = textoDelDisco
            self.pequenasAlEmpezar = pequenasAlEmpezar
        }
    }

    /// Un documento abierto en una pestaña
    private final class Pestana {
        let n: Int
        var url: URL                        // 0.50: al guardar en una copia, pasa a ser ella (pasarA)
        var documento: DocumentoPDFium?     // solo se usa en la cola del motor (I9); nil: vaciada (R3) o reabriéndose
        var paginas: Int
        var disposicion: DisposicionPaginas
        var posicion: (pagina: Int, fraccion: CGFloat) = (1, 0)
        var centroX: CGFloat?               // 0.23.1: el centro a lo ancho de lo que se veía, en puntos del lienzo
        var zoom: CGFloat = 0               // 0: ajustar al ancho al mostrarla
        var pagina = 1
        // R3 (0.22)
        var huella: HuellaFichero?          // el fichero al abrirlo o reabrirlo
        var generacion = 0                  // sube al vaciar y al reabrir: lo que llega del documento de antes no vale
        var fotos: [Int: CGImage] = [:]     // página → copia pequeña de lo que se veía al dejar de estar a la vista
        var reabriendo = false
        var volviendoDesde: Double?         // ms (Medidas.ahora) desde que volvió vaciada, hasta que se ve nítida
        // 0.29, R7: el texto plegado (Busqueda.plegado) de cada página ya recorrida al buscar (desde la 0.32, también el
        // preparado en los ratos libres o leído del disco)
        var plegados: [Int: [Unicode.Scalar]] = [:]
        var bytesPlegados: Int { plegados.values.reduce(0) { $0 + $1.count * 4 } }
        // 0.32: el libro en disco (nil hasta saber la huella del fichero), si se está calculando, las páginas de texto que
        // llegaron del disco y la preparación en los ratos libres
        var libro: LibroEnDisco?
        var calculandoHuella = false
        var vezLibro = 0                    // 0.54: sube al recargar: la huella que se calculaba del fichero de antes no vale
        var textoDelDisco = 0
        var preparacion: Preparacion?
        // 0.47: los saltos de sus enlaces, para volver y adelante
        var historial = HistorialSaltos()
        // 0.48 (F4): las marcas que ya traía el PDF (LectorMarcas, por tandas al abrirla), las de cada página, la geometría de
        // esas páginas, si ya se leyeron y la lectura en curso (sube al empezar otra o al cerrar: lo que llegue de antes no vale)
        var marcas: [MarcaPDF] = []
        var marcasPorPagina: [Int: [Int]] = [:]
        var geometriasMarcas: [Int: GeometriaPagina] = [:]
        var marcasListas = false
        var lecturaMarcas = 0
        // 0.49: las marcas sin guardar (`marcas` es la lista del PDF con el diario puesto, Marcas.aplicar), la del PDF y sus
        // ids; por página, cuántas veces ha cambiado su dibujo (lo que se pidió antes no vale) y las que ya no se pintan como
        // en el fichero (sus pequeñas no se leen ni se guardan en disco); las imágenes del cupo de antes del último cambio de
        // su página (se siguen enseñando hasta que llega la nueva)
        var diario = DiarioMarcas()
        var marcasDelFichero: [MarcaPDF] = []
        var deFichero = Set<String>()
        var versionMarcas: [Int: Int] = [:]
        var paginasConCambios = Set<Int>()
        var anticuadas = Set<ClaveImagen>()
        var guardando = false               // 0.50: mientras mesa_guardar.py escribe sus marcas
        // 0.54 (Recarga.swift): el vigía de su fichero (cuándo recargarlo si lo cambia otro programa), si se está mirando su
        // firma o recargando, y la recarga en curso hasta leer las marcas del fichero de ahora (marcasLeidas): las del de
        // antes y cuántas páginas tenía
        var vigia = VigiaFichero(conocida: nil)
        var mirandoFichero = false
        var recargando = false
        var recarga: (antes: [MarcaPDF], paginas: Int)?

        init(n: Int, url: URL, documento: DocumentoPDFium, paginas: Int, disposicion: DisposicionPaginas) {
            self.n = n
            self.url = url
            self.documento = documento
            self.paginas = paginas
            self.disposicion = disposicion
        }

        var bytesFotos: Int {
            var total = 0
            for f in fotos.values { total += FotoPestana.bytes(f) }
            return total
        }
    }

    private var pestanas: [Int: Pestana] = [:]
    private var actual: Int?
    private var contador = 0
    private var enCamino: [ClaveImagen: Int] = [:]  // lo pedido al motor y aún no llegado, con la generación de su pestaña
    private var enDisco: [ClaveImagen: Int] = [:]   // 0.32: pequeñas que se están leyendo del disco, con la generación
    /// 0.32: dónde están los libros en disco
    var raizDisco = LibrosEnDisco.raizPorDefecto
    private var cola = ColaDibujos()                // 0.26: lo que falta pedir, en orden (se pide de `enVueloMaximo` en vez)
    // 0.27: hacia dónde se va (1, bajando; −1, subiendo; 0, aún no se sabe) y el borde de arriba de lo que se veía
    private var direccion = 0
    private var miniaturasSeVen = false             // 0.28: para apuntar en el registro cuando cambia
    // 0.29: la búsqueda, de la pestaña a la vista (como en MesaMac, se borra al cambiar de pestaña): cada hallazgo con su
    // página y sus recuadros en la página vista, los de cada página, el actual y la que está recorriendo el documento
    private var encontrados: [Encontrado] = []
    private var porPagina: [Int: [Int]] = [:]
    private var encontradoActual = -1
    private var busqueda: BusquedaEnCurso?
    private var irDesdeMiniatura = false            // 0.28.1: mientras se va a la página de una miniatura pulsada
    private var ultimaArriba: CGFloat?
    // R3 (0.22): la pestaña a la vista (la activa, con la Mesa en pantalla y un documento), las cuentas y la próxima hora
    private var aLaVista: Int?
    private let vaciado = VaciadoPestanas(espera: MesaLectura.esperaVaciar)
    private var pedidoVaciar: DispatchWorkItem?
    private var horaVaciar: TimeInterval?           // para cuándo está programado pedidoVaciar (segundos del reloj de R3)
    /// 0.54 (Recarga.swift): el reloj que mira cada segundo el fichero de la pestaña a la vista (solo mientras hay una)
    private var relojFichero: Timer?
    // 0.22.2: el lienzo se cambió por uno nuevo al vaciar la pestaña actual sin estar a la vista; al volver a ella, hay que
    // ponerle su disposición, el zoom y la posición (`mostrar` y `reiniciar` ponen la suya)
    private var lienzoRenovado = false
    // R4 (0.23): los avisos de memoria de macOS
    private var fuenteAvisos: DispatchSourceMemoryPressure?
    private let deseadas = ConjuntoSeguro<ClaveImagen>()
    private var abiertasPedidas: (doc: Int, paginas: Set<Int>)?
    private var pellizcando = false
    private var pedidoPellizco: DispatchWorkItem?   // 0.19.3: la próxima petición durante el pellizco, si hay una programada
    private var pedidasEnPellizco = 0               // para la línea «nitidez» (de prueba)
    // Memoria (0.20, de prueba): imágenes que han llegado del motor desde la última línea y líneas periódicas que quedan con
    // todo quieto
    private var dibujadas = 0
    private var quietas = 0
    private var ajustarPendiente = false    // se mostró antes de saber el tamaño del hueco: ajustar al ancho en marco
    private var debajo = false
    private var cambios = false
    private var reloj: Timer?
    private weak var contenedor: NSView?
    private weak var web: NSView?
    // Nitidez (0.19.1, de prueba): lo pintado desde la última línea «nitidez» y lo que se apartaba de un píxel entero
    private var pintadasExactas = 0
    private var pintadasEstiradas = 0
    private var peorAntes: CGFloat = 0
    private var peorPagina: CGFloat = 0
    private var peorLienzo: CGFloat = 0
    private var desvioHueco: CGFloat = 0
    private var ultimaMedida: MedidaNitidez?
    // Fluidez (0.25, de prueba): la racha de desplazamiento o de zoom en marcha, de qué pestaña es, cuándo se cierra, lo que
    // tardó cada pintado del lienzo mientras dura y si hubo pellizco
    private var racha: SesionDesplazamiento?
    private var rachaDoc = 0
    private var finRacha: DispatchWorkItem?
    private var pintadoEnRacha: [Double] = []
    private var pellizcoEnRacha = false
    private var zoomRacha: CGFloat = 1              // el del último cambio de la racha
    private let vigia = VigiaAtascos()
    // 0.26 (de prueba): en la racha, las páginas pintadas en blanco y las imágenes pequeñas y buenas que llegaron
    private var enBlancoEnRacha = 0
    private var pequenasEnRacha = 0
    private var buenasEnRacha = 0
    private var trozosEnRacha = 0               // 0.27
    private var delDiscoEnRacha = 0             // 0.32: de las pequeñas, las que llegaron del disco
    // 0.33 (de prueba): las vueltas largas del hilo principal y las claves del cupo cuya imagen llegó del disco (no son del
    // motor: para contar las imágenes del motor vivas fuera del cupo)
    private let vueltas = VigiaVueltas()
    private var delDiscoEnCupo = Set<ClaveImagen>()
    // 0.35 (de prueba, para el registro): en la racha, lo más que hubo retenido fuera del cupo
    private var maxFueraEnRacha = 0
    /// 0.48 (F4): la paleta y el menú de la Mesa, que pone la app (ControlesDeLaMesa, TCEE.swift; por I2, con el protocolo
    /// ControlesMesa); sin ellos (las pruebas), el visor no los enseña. Van en `capaControles`, encima de la vista
    var controles: ControlesMesa? {
        didSet { ponerControles() }
    }
    let capaControles = CapaControles(frame: .zero)
    /// 0.48: si se leen las marcas del PDF al abrirlo (la prueba fija no: mide el desplazamiento)
    var leerMarcasAlAbrir = true
    /// 0.48: páginas de cada tanda de la lectura de las marcas (MotorPDFium.leerMarcas): cada una abre y cierra el PDF
    /// (VISOR.md §7b); pocas, para que lo que se dibuja no espere mucho detrás de una
    static let paginasPorTandaMarcas = 16
    /// 0.48: la herramienta de la paleta (la decide la página: mesaHerramienta), la marca elegida (su contorno; su menú lo
    /// pide la página) con su sitio en la lista, y el ancla del menú (de qué pestaña es, su página y su recuadro del PDF)
    private var herramientaActiva = "seleccionar"
    /// 0.50.1: el modo y el color del Resaltador (mesaHerramienta), para la insignia del cursor sobre el texto (CursorHerramienta)
    private var herramientaModo = "resaltar"
    private var herramientaColor = "amarillo"
    private var elegida: (doc: Int, id: String)?
    private var anclaMenu: (doc: Int, linea: LineaMarca)?
    /// 0.51 (F4): arrastrar una nota o un cuadro de texto, como en una pizarra (MesaMac.arrastre): cuál (como estaba al
    /// pulsarla), de qué pestaña y página, dónde se pulsó (en el lienzo y en el espacio del PDF), su recuadro al empezar y el
    /// de ahora, si es por el asa del ancho (un cuadro) y si fue un doble clic; `empezado`, al pasar de `umbralArrastre`
    /// puntos de la pantalla (antes es un clic)
    fileprivate struct ArrastreMarca {
        let doc: Int
        let generacion: Int
        let marca: MarcaPDF
        let pagina: Int
        let inicio: CGPoint
        let inicioPDF: CGPoint
        let original: CGRect
        let ancho: Bool
        let doble: Bool
        var caja: CGRect
        var empezado = false
    }
    private var arrastreMarca: ArrastreMarca?
    /// 0.51: la nota o el cuadro de texto que tiene el ratón encima (su contorno fino, RecuadroMesa.sobre)
    private var sobreMarca: (doc: Int, id: String)?
    /// 0.51: un clic con la herramienta Texto: al soltarlo, la página escribe un cuadro nuevo donde se pulsó (MesaMac,
    /// gesto .escribir); arrastrar no selecciona
    private var clicEscribir: (doc: Int, generacion: Int, pagina: Int, punto: CGPoint)?
    /// 0.51: la nota o el cuadro que se arrastra, encima de la página (en la capa de los controles), y, ya soltado, la página
    /// que tiene que llegar dibujada otra vez para quitarlo (si no, a los 1,5 s)
    private let vistaMovida = VistaMarcaMovida(frame: .zero)
    private var movidaHasta: (doc: Int, pagina: Int)?
    /// 0.52: la marca deshecha o rehecha, con su contorno un momento (mesaDestacar), y cuántas van (la de antes ya no se quita)
    private var destacada: (doc: Int, id: String)?
    private var destacadaVez = 0
    /// 0.53 (Recorte.swift): el recuadro que se arrastra con la herramienta Recortar (en puntos del lienzo) y si está la
    /// tarjeta. Desde la 0.54, como ⇧⌘4: al soltar, el recuadro se va (lo recortado ya no queda marcado) y la tarjeta se queda
    /// 5 s, más mientras tenga el puntero encima (PlazoTarjeta, con su reloj); ya no se mira el portapapeles
    fileprivate struct ArrastreRecorte {
        let doc: Int
        let generacion: Int
        let inicio: CGPoint
        var actual: CGPoint
    }
    private var arrastreRecorte: ArrastreRecorte?
    private var conRecorte = false
    private var plazoTarjeta: PlazoTarjeta?
    private var relojTarjeta: Timer?
    private let vistaArrastreRecorte = VistaZonaRecorte(frame: .zero)

    /// 0.36 (de prueba): lo de cada racha al cerrarse y el fin de la preparación de una pestaña, para la prueba fija
    var alCerrarRacha: ((ResumenRacha) -> Void)?
    var alAcabarPreparacion: ((Int) -> Void)?
    // 0.40 (F3): lo seleccionado (de la pestaña `seleccionDoc`) y sus recuadros en la página vista de las páginas de la zona,
    // con el tramo de letras, la franja (0.41) y cuántas letras tiene la página (para saber sin sus letras si siguen
    // valiendo) y cuántos trozos deja fuera la regla de columnas (para el registro); la pulsación en curso; las letras de las
    // últimas páginas usadas (R6) y las que ya se han pedido al motor
    private var seleccion: SeleccionTexto?
    private var seleccionDoc = 0
    // 0.42: desplazar al llegar al borde arrastrando: el ratón en lo que se ve (puntos de la pantalla desde su esquina de arriba
    // a la izquierda), lo que va haciendo y su reloj (60 vueltas por segundo)
    private var ratonEnVista: CGPoint?
    private var enBorde: EnBorde?
    private var relojBorde: Timer?
    private var cajasSeleccion: [Int: CajasSeleccion] = [:]
    private var arrastre: Arrastre?
    /// 0.46: el ancla de lo seleccionado con su unidad (para alargarlo con ⇧+clic por palabras o por párrafos) y el último
    /// clic sin arrastrar (para ⇧+clic sin nada seleccionado)
    private var anclaHecha: (doc: Int, generacion: Int, pagina: Int, rango: ClosedRange<Int>, unidad: UnidadSeleccion)?
    private var ultimoClic: (doc: Int, generacion: Int, pagina: Int, punto: CGPoint)?
    private let letrasRecientes = LetrasRecientes(capacidad: MesaLectura.paginasConLetras)
    private var letrasPedidas = Set<LetrasRecientes.Clave>()
    /// R6: las páginas cuyas letras se guardan, en total
    static let paginasConLetras = 10
    // 0.45: para quitar las cabeceras, los pies y los números de página de lo seleccionado entre páginas (Repetidos.swift):
    // de cada página leída, sus renglones de las franjas y sus artefactos (unos pocos renglones por página), y las pedidas
    private var bordesPaginas: [LetrasRecientes.Clave: BordesPagina] = [:]
    private var bordesPedidos = Set<LetrasRecientes.Clave>()
    /// 0.45: las páginas cuyos bordes se guardan, en total (al pasar, se olvidan los de los otros documentos)
    static let paginasConBordes = 200
    // 0.47 (VISOR.md §7, «Enlaces (0.47)»): los enlaces de las páginas por las que ha pasado el ratón, con su geometría (para
    // saber cuál hay debajo sin sus letras), y los pedidos; lo que se enseña de ellos (abajo a la izquierda, el rótulo y el
    // botón Volver; junto al enlace, la vista previa); el ratón sin pulsar (su monitor, el cursor puesto y si el movimiento
    // se retiene, como en MesaMac) y el enlace que tiene encima
    fileprivate struct EnlaceEn: Equatable {
        let doc: Int
        let generacion: Int
        let pagina: Int
        let enlace: EnlacePDF
    }
    private var enlacesPaginas: [LetrasRecientes.Clave: (generacion: Int, geometria: GeometriaPagina, enlaces: [EnlacePDF])] = [:]
    private var enlacesPedidos = Set<LetrasRecientes.Clave>()
    /// 0.47: las páginas cuyos enlaces se guardan, en total (al pasar, se olvidan todos)
    static let paginasConEnlaces = 200
    private let rotuloEnlace = RotuloEnlace(frame: .zero)
    private let botonVolver = BotonVolver(frame: .zero)
    private let vistaPrevia = VistaPrevia(frame: .zero)
    private var monitorRaton: Any?
    private var ratonRetenido = false
    private var cursorPuesto: NSCursor?
    private var ratonEnVentana: NSPoint?
    private var comandoPulsado = false
    private var enlaceEncima: EnlaceEn?
    private var previaPedida: DispatchWorkItem?
    private var previaDe: EnlaceEn?
    /// 0.47 (revisión): un clic soltado antes de que llegaran los enlaces de su página (se sigue al llegar, en menos de un
    /// segundo), y las páginas cuyos enlaces o letras fallaron, con la generación (el ratón no las vuelve a pedir)
    private var clicPendiente: (doc: Int, generacion: Int, pagina: Int, punto: CGPoint, comando: Bool, t0: Double)?
    private var enlacesFallidos: [LetrasRecientes.Clave: Int] = [:]
    private var letrasFallidas: [LetrasRecientes.Clave: Int] = [:]
    /// 0.47: lo que tarda en salir la vista previa con el ratón quieto sobre un enlace interno, su ancho máximo en puntos de la
    /// pantalla y lo que queda por encima del destino al saltar a él (también en puntos de la pantalla)
    static let esperaPrevia: TimeInterval = 0.45
    static let anchoPrevia: CGFloat = 560
    static let margenSalto: CGFloat = 24
    /// 0.40: lo seleccionado de una página, en la página vista, con lo que hace falta para saber si sigue valiendo
    struct CajasSeleccion: Equatable {
        let tramo: ClosedRange<Int>
        let franja: FranjaColumnas?
        let quitar: IndexSet        // 0.45: las cabeceras y los pies que no se pintan
        let cuantas: Int
        let cajas: [CGRect]
        let fuera: Int
    }
    /// 0.40: lo que hay que mover el ratón con el botón pulsado, en puntos de la pantalla, para que sea un arrastre
    static let umbralArrastre: CGFloat = 3

    /// 0.42: el desplazamiento al llegar al borde en marcha: hacia dónde va en cada eje (+1 abajo o a la derecha, −1 arriba
    /// o a la izquierda, 0 nada) y desde cuándo, la última vuelta del reloj, lo que quedó por mover por el encaje al píxel
    /// (en puntos del lienzo) y, para el registro, cuándo empezó, lo desplazado (puntos de la pantalla), la velocidad más
    /// alta, hacia dónde fue y la página de arriba al empezar. Los instantes, en milisegundos de `Medidas.ahora()` (0.43.1)
    fileprivate struct EnBorde {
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

    /// 0.40: una pulsación del botón izquierdo sobre una página: dónde se pulsó (en el lienzo), la página y el punto del ancla
    /// (en la página vista) y, cuando están las letras de su página, su letra; si ya es un arrastre, el último sitio del ratón
    /// (página y punto en la página vista); si ya se soltó el botón (`suelto`: se acaba al llegar las letras que falten)
    fileprivate struct Arrastre {
        let doc: Int
        let generacion: Int
        let inicio: CGPoint
        let paginaAncla: Int
        let puntoAncla: CGPoint
        let t0: Double
        var ancla: LetraDePagina? = nil
        var comoAncla = ""
        var sinTexto = false
        var empezado = false
        var foco: (pagina: Int, punto: CGPoint)? = nil
        var focoListo = false
        var comoFoco = ""
        var suelto = false
        /// 0.46: por letras (arrastrar), palabras (doble clic) o párrafos (triple clic), y la unidad del ancla en su página
        var unidad: UnidadSeleccion = .letra
        var rangoAncla: ClosedRange<Int>? = nil
        /// 0.46: con doble o triple clic en un signo, un blanco o lejos de las letras: nada que seleccionar
        var sinUnidad = false
        /// 0.47: un solo clic, sin ⇧: si se suelta sin arrastrar sobre un enlace que se sigue, se sigue (con ⌘, también las
        /// webs y los ficheros)
        var paraEnlace = false
        var comando = false

        init(doc: Int, generacion: Int, inicio: CGPoint, paginaAncla: Int, puntoAncla: CGPoint, t0: Double) {
            self.doc = doc
            self.generacion = generacion
            self.inicio = inicio
            self.paginaAncla = paginaAncla
            self.puntoAncla = puntoAncla
            self.t0 = t0
        }
    }

    override init() {
        super.init()
        vista.isHidden = true
        vista.lienzo.imagenDe = { [weak self] p in self?.imagenPara(p) }
        vista.lienzo.alMedir = { [weak self] m in self?.medido(m) }
        vista.lienzo.alPintar = { [weak self] ms in self?.pintado(ms) }
        vista.lienzo.alPintarEnBlanco = { [weak self] in self?.pintadoEnBlanco() }
        vista.lienzo.trozosDe = { [weak self] p in self?.trozosPara(p) }
        vista.lienzo.hallazgosDe = { [weak self] p in self?.marcasBusqueda(p) ?? [] }
        vista.lienzo.seleccionDe = { [weak self] p in self?.recuadrosSeleccion(p) ?? [] }     // 0.40
        vista.lienzo.alRaton = { [weak self] gesto, punto, evento in self?.raton(gesto, punto, evento) }
        vista.lienzo.adornosDe = { [weak self] p in self?.adornosMarcas(p) ?? [] }      // 0.48
        vista.lienzo.alSecundario = { [weak self] punto, _ in _ = self?.secundario(punto) }
        vista.alMoverse = { [weak self] in
            guard let self = self else { return }
            self.medirNuestro { self.movido() }
        }
        vista.alEmpezarZoom = { [weak self] in self?.pellizcando = true }
        vista.alAcabarZoom = { [weak self] in
            guard let self = self else { return }
            self.medirNuestro { self.zoomAcabado() }
        }
        vista.alSoltar = { [weak self] urls in
            self?.anotar("lectura soltar \(urls.count) ficheros")
            self?.avisar(["tipo": "soltar", "rutas": urls.map { $0.path }])
        }
        // 0.28: las miniaturas
        miniaturas.isHidden = true
        miniaturas.lienzo.imagenDe = { [weak self] p in self?.imagenMiniatura(p) }
        miniaturas.lienzo.alElegir = { [weak self] p in self?.elegirMiniatura(p) }
        miniaturas.alMoverse = { [weak self] in
            // durante un pellizco, solo lo suyo (pedirDuranteElPellizco)
            guard let self = self, !self.pellizcando else { return }
            self.medirNuestro { self.pedirDibujos() }
        }
        miniaturas.alSoltar = vista.alSoltar
    }

    /// 0.36 (de prueba): lo de una racha al cerrarse, para la prueba fija (PruebaFija.swift)
    struct ResumenRacha {
        let atascos: Int
        let parado: Double
        let peorAtasco: Double
        let vueltasLargas: Int
        let paradoVueltas: Double
        let peorVuelta: Double
        let enBlanco: Int
        let pequenas: Int
        let buenas: Int
        let trozos: Int
        let retenidoMax: Int
        let pellizco: Bool
        /// 0.38: las vueltas de más de un fotograma y sus partes (en ms)
        var lentas = 0
        var lentasAtender: Double = 0
        var lentasNuestro: Double = 0
        var lentasDibujo: Double = 0
        var lentasCA: Double = 0
        var lentasOtras: Double = 0
    }

    /// 0.36 (de prueba): deja de escuchar y de medir, sin documentos y fuera de su contenedor. La prueba fija crea un
    /// MesaLectura suyo y lo retira al acabar; el de la Mesa no se retira nunca.
    func retirar() {
        alCerrarRacha = nil
        alAcabarPreparacion = nil
        cerrarRacha()
        _ = reiniciar()
        reloj?.invalidate()
        reloj = nil
        fuenteAvisos?.cancel()
        fuenteAvisos = nil
        pedidoPellizco?.cancel()
        pedidoPellizco = nil
        vueltas.desinstalar()
        vigia.parar()
        if let m = monitorRaton { NSEvent.removeMonitor(m) }     // 0.47
        monitorRaton = nil
        vista.removeFromSuperview()
        miniaturas.removeFromSuperview()
    }

    /// 0.39: qué lienzo pide la página (`lienzo` de mesaReiniciar): por capas, el de siempre, salvo que pida el de antes
    /// ("ahora", de reserva hasta F5). Sin estado, para probarlo.
    static func lienzoPorCapas(_ pedido: String?) -> Bool {
        return pedido != "ahora"
    }

    /// 0.37: el lienzo por capas (LienzoCapas) o el de ahora (desde la 0.39, el de antes, de reserva). Lo pide el puente al
    /// cargar la página (mesaReiniciar {lienzo}) y la prueba fija para cada pasada. La vista cambia su lienzo por uno nuevo
    /// del tipo pedido y, si había un documento a la vista, se vuelve a poner (como al cambiar de pestaña).
    func ponerLienzo(porCapas: Bool) {
        vista.porCapas = porCapas
        guard (vista.lienzo is LienzoCapas) != porCapas else { return }
        vista.renovarLienzo()
        anotar("lectura lienzo: " + (porCapas ? "por capas" : "el de antes (de reserva)"))
        if let n = actual { _ = mostrar(n) }
    }

    /// 0.36 (de prueba): lo que la prueba fija mide de este visor: las imágenes del motor vivas fuera de su cupo (en bytes;
    /// cuenta también las de otro MesaLectura, que la prueba descuenta con lo que había al empezar) y lo que ocupa el cupo
    func memoriaParaPrueba() -> (fuera: Int, cupo: Int) {
        return (fueraDelCupo().bytes, cupo.usado)
    }

    // MARK: - Lo que pide el puente

    /// Encima de la página web, en el mismo contenedor; oculta hasta que la Mesa diga dónde va
    func colocar(en contenedor: NSView, web: NSView) {
        self.contenedor = contenedor
        self.web = web
        vista.autoresizingMask = []
        contenedor.addSubview(vista, positioned: .above, relativeTo: web)
        miniaturas.autoresizingMask = []
        contenedor.addSubview(miniaturas, positioned: .above, relativeTo: web)
        escucharAvisos()        // R4
        // 0.48: la capa de la paleta y el menú, encima de la vista de desplazamiento
        capaControles.frame = vista.bounds
        capaControles.autoresizingMask = [.width, .height]
        vista.addSubview(capaControles)
        // 0.47: lo de los enlaces, encima de la vista de desplazamiento (abajo a la izquierda, salvo la vista previa), y el
        // ratón sin pulsar
        for v in [vistaPrevia, rotuloEnlace, botonVolver] as [NSView] {
            v.autoresizingMask = [.maxXMargin, .maxYMargin]
            vista.addSubview(v)
        }
        botonVolver.alPulsar = { [weak self] in
            guard let self = self, let t = self.pestanaActual() else { return }
            self.irEnHistorial(t, adelante: false, como: "el botón")
        }
        contenedor.window?.acceptsMouseMovedEvents = true
        instalarMonitorRaton()
        // 0.33 (de prueba): las vueltas largas del hilo principal, con línea propia mientras dura una racha
        vueltas.alAcabarLarga = { [weak self] v in self?.vueltaLarga(v) }
        vueltas.instalar()
        // R8: cada 30 s, si algo cambió y la Mesa se ve
        reloj = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self = self, !self.vista.isHidden else { return }
            if self.cambios {
                self.cambios = false
                self.quietas = 2        // 0.20: dos líneas más con todo quieto, para ver cuándo se suelta la memoria
                self.registrar("periodica")
            } else if self.quietas > 0 {
                self.quietas -= 1
                self.registrar("periodica, quieto")
            }
        }
    }

    /// La página se ha vuelto a cargar (⌘R) o se cambia de motor: fuera los documentos y la vista, oculta
    func reiniciar() -> [String: Any] {
        dejarBusqueda()         // 0.29
        borrarSeleccion()       // 0.40
        letrasRecientes.soltarTodo(salvo: nil)
        letrasPedidas = []
        bordesPaginas = [:]     // 0.45
        bordesPedidos = []
        enlacesPaginas = [:]    // 0.47
        enlacesPedidos = []
        enlacesFallidos = [:]
        letrasFallidas = [:]
        clicPendiente = nil
        quitarPrevia()
        ponerEnlaceEncima(nil)
        botonVolver.isHidden = true
        elegida = nil           // 0.48
        destacada = nil         // 0.52
        arrastreRecorte = nil   // 0.53
        quitarArrastreRecorte()
        olvidarRecorte()
        ocultarMenu()
        herramientaActiva = "seleccionar"
        controles?.ponerHerramienta("seleccionar", modo: "resaltar", color: "amarillo")
        let todas = Array(pestanas.values)
        pestanas = [:]
        actual = nil
        aLaVista = nil
        abiertasPedidas = nil
        enCamino = [:]
        enDisco = [:]
        deseadas.poner([])
        cola.poner([])
        vaciado.olvidarTodo()
        pedidoVaciar?.cancel()
        pedidoVaciar = nil
        horaVaciar = nil
        relojFichero?.invalidate()      // 0.54
        relojFichero = nil
        for t in todas {
            cupo.soltar(doc: t.n)
            t.fotos = [:]
            if let d = t.documento { MotorPDFium.compartido.en { d.cerrar() } }
        }
        cupo.proteger([])
        vista.poner(DisposicionPaginas(tamanos: []))
        lienzoRenovado = false
        vista.hayDocumento = false
        vista.isHidden = true
        colocarControles()      // 0.48
        miniaturas.poner([])
        miniaturas.isHidden = true
        miniaturasSeVen = false
        if !todas.isEmpty { registrar("reiniciar") }
        return ["ok": true]
    }

    /// El hueco de la página donde va el documento y, desde la 0.28, el del panel lateral cuando enseña las miniaturas (lado),
    /// como MesaMac.marco
    func marco(_ c: [String: Any]) -> [String: Any] {
        func num(_ k: String) -> CGFloat { CGFloat((c[k] as? NSNumber)?.doubleValue ?? 0) }
        let activa = (c["activa"] as? Bool) ?? false
        let hueco = NSRect(x: num("x"), y: num("y"), width: num("ancho"), height: num("alto"))
        // R3: si la pestaña a la vista deja de verse, su foto, antes de tocar el sitio de la vista (con la Mesa fuera de la
        // pantalla, el hueco mide 0 y ya no se sabría qué páginas se veían)
        if let a = aLaVista, !(activa && ((c["visible"] as? Bool) ?? false) && actual == a) {
            dejarDeVer(a)
            aLaVista = nil
            programarVaciado()
        }
        if let contenedor = contenedor {
            let r = NSRect(x: hueco.minX, y: contenedor.bounds.height - hueco.maxY, width: hueco.width, height: hueco.height)
            // 0.19.1 (nitidez): en píxeles enteros de la ventana (la página web puede dar medios puntos)
            let s = contenedor.window?.backingScaleFactor ?? 1
            let w = contenedor.convert(r, to: nil)
            desvioHueco = max(Encaje.desvio(w.minX * s), Encaje.desvio(w.minY * s), Encaje.desvio(w.maxX * s),
                              Encaje.desvio(w.maxY * s))
            vista.frame = contenedor.backingAlignedRect(r, options: .alignAllEdgesNearest)
        }
        if ajustarPendiente, hueco.width > 0, let t = pestanaActual() {
            ajustarPendiente = false
            vista.layoutSubtreeIfNeeded()
            vista.desplazamiento.magnification = vista.zoomAlAncho
            vista.irA(y: t.disposicion.altura(de: t.posicion) - DisposicionPaginas.hueco / 2)
        }
        let abajo = (c["debajo"] as? Bool) ?? false
        if abajo != debajo, let contenedor = contenedor, let web = web {
            debajo = abajo
            contenedor.addSubview(vista, positioned: abajo ? .below : .above, relativeTo: web)
            contenedor.addSubview(miniaturas, positioned: abajo ? .below : .above, relativeTo: web)
        }
        // como MesaMac: la vista se ve con la Mesa a la vista (para recibir lo que se suelta), y el documento, si lo hay
        let conDocumento = ((c["visible"] as? Bool) ?? false) && actual != nil
        if vista.isHidden == activa || vista.hayDocumento != conDocumento {
            anotar("lectura marco activa=\(activa) visible=\(conDocumento) debajo=\(abajo) doc=\(actual ?? 0)")
        }
        vista.isHidden = !activa
        vista.hayDocumento = conDocumento
        colocarMiniaturas(c["lado"] as? [String: Any], conDocumento: activa && conDocumento)
        colocarControles()      // 0.48
        actualizarALaVista()
        if activa && conDocumento { pedirDibujos() }
        return ["ok": true]
    }

    /// 0.28: las miniaturas, en el sitio del panel lateral que manda la página ({x, y, ancho, alto}, de arriba a la izquierda,
    /// sin la raya de su derecha), si lo manda y hay documento a la vista; si no, ocultas
    private func colocarMiniaturas(_ l: [String: Any]?, conDocumento: Bool) {
        var lado: NSRect? = nil
        if let l = l {
            func num(_ k: String) -> CGFloat { CGFloat((l[k] as? NSNumber)?.doubleValue ?? 0) }
            if num("ancho") > 1, num("alto") > 1 {
                lado = NSRect(x: num("x"), y: num("y"), width: num("ancho"), height: num("alto"))
            }
        }
        if let l = lado, let contenedor = contenedor {
            let r = NSRect(x: l.minX, y: contenedor.bounds.height - l.maxY, width: l.width, height: l.height)
            miniaturas.frame = contenedor.backingAlignedRect(r, options: .alignAllEdgesNearest)
            miniaturas.ajustarAncho()
        }
        let seVen = conDocumento && lado != nil
        miniaturas.isHidden = !seVen
        guard seVen != miniaturasSeVen else { return }
        miniaturasSeVen = seVen
        if seVen {
            anotar("lectura miniaturas: se ven (\(Int(miniaturas.frame.width)) pt de ancho; doc=\(actual ?? 0))")
            if let t = pestanaActual() { miniaturas.marcar(t.pagina, seguir: true) }
        } else {
            anotar("lectura miniaturas: ocultas")
        }
    }

    /// Abre un PDF con PDFium ({ruta} o {datos}, como MesaMac.abrir) y lo pone a la vista. Contesta lo mismo que MesaMac:
    /// {doc, ruta, titulo, conTexto, paginas, indice, marcas}; marcas, ninguna: desde la 0.48 llegan después, con el aviso
    /// «marcas» (VISOR.md §6), en cuanto LectorMarcas ha leído el documento entero
    func abrir(_ c: [String: Any], raiz: URL, listo: @escaping ([String: Any]) -> Void) {
        guard let fichero = MesaLectura.fichero(c, raiz: raiz) else {
            listo(["ok": false, "codigo": "ruta", "error": "La Mesa abre PDF, y esto no lo es o no está donde debe."])
            return
        }
        let t0 = Medidas.ahora()
        MotorPDFium.compartido.abrir(fichero) { resultado in
            // en la cola del motor
            var abierto: DocumentoPDFium? = nil
            var error = ""
            var tamanos: [CGSize] = []
            var indice: [[String: Any]] = []
            var conTexto = true
            switch resultado {
            case .failure(let fallo):
                error = "No he podido abrir «\(fichero.lastPathComponent)» con PDFium: \(fallo)."
            case .success(let d):
                abierto = d
                switch d.tamanos() {
                case .success(let ts): tamanos = ts
                case .failure(let fallo): error = "No he podido leer las páginas de «\(fichero.lastPathComponent)»: \(fallo)."
                }
                if case .success(let es) = d.indice() { indice = es.map { MesaLectura.entrada($0) } }
                if case .success(let t) = d.tieneTexto() { conTexto = t }
            }
            let huella = HuellaFichero.de(fichero)      // R3: para saber, al reabrirlo, si el fichero cambió
            let firma = FirmaFichero.de(fichero)        // 0.54: y si lo cambia otro programa mientras está abierto
            let t1 = Medidas.ahora()
            DispatchQueue.main.async {
                guard let d = abierto, error.isEmpty else {
                    if let d = abierto { MotorPDFium.compartido.en { d.cerrar() } }
                    listo(["ok": false, "codigo": "pdf", "error": error])
                    return
                }
                self.contador += 1
                let n = self.contador
                let t = Pestana(n: n, url: fichero, documento: d, paginas: d.paginas,
                                disposicion: DisposicionPaginas(tamanos: tamanos))
                t.huella = huella
                t.vigia = VigiaFichero(conocida: firma)
                self.pestanas[n] = t
                var linea = "lectura abrir doc=\(n) páginas=\(t.paginas) texto=\(conTexto ? "sí" : "no")"
                linea += " índice=\(indice.count) en \(Medidas.ms(t1 - t0)) «\(fichero.lastPathComponent)»"
                self.anotar(linea)
                _ = self.mostrar(n)
                listo(["ok": true, "doc": n, "ruta": fichero.path, "titulo": fichero.deletingPathExtension().lastPathComponent,
                       "conTexto": conTexto, "paginas": t.paginas, "indice": indice, "marcas": [] as [[String: Any]]])
                self.registrar("abrir")
                // 0.48 (F4): las marcas que ya trae, por tandas en la cola del motor, sin hacer esperar a la página: llegan
                // con el aviso «marcas»
                if self.leerMarcasAlAbrir { self.empezarMarcas(t) }
            }
        }
    }

    /// Pone a la vista un documento abierto (al cambiar de pestaña), donde se dejó y con su zoom. 0: ninguno (pestaña vacía)
    func mostrar(_ n: Int) -> [String: Any] {
        if n != 0 && pestanas[n] == nil {
            return ["ok": false, "codigo": "doc", "error": "Ese documento ya no está abierto."]
        }
        guardarPosicion()
        dejarBusqueda()         // 0.29: como MesaMac, lo hallado no pasa a otra pestaña (la página también lo borra)
        if seleccionDoc != n { borrarSeleccion() }      // 0.40: lo seleccionado tampoco
        if let a = actual, a != n {
            // R3: la que deja de verse hace su foto antes de que la vista cambie de documento
            if aLaVista == a {
                dejarDeVer(a)
                aLaVista = nil
            }
            // R5: el que deja de verse no se queda con páginas abiertas
            if let anterior = pestanas[a], let d = anterior.documento {
                MotorPDFium.compartido.en { d.mantenerAbiertas([]) }
            }
        }
        abiertasPedidas = nil
        if anclaMenu != nil && anclaMenu?.doc != n { ocultarMenu() }       // 0.48
        if elegida != nil && elegida?.doc != n { elegida = nil }
        if actual != n { olvidarRecorte() }     // 0.54: la tarjeta del recorte es de la pestaña que se deja (como ⇧⌘4)
        if n == 0 {
            actual = nil
            cupo.proteger([])
            deseadas.poner([])
            cola.poner([])
            vista.poner(DisposicionPaginas(tamanos: []))
            miniaturas.poner([])
            lienzoRenovado = false
            vista.hayDocumento = false
            actualizarALaVista()
            quitarPrevia()                  // 0.47
            ponerEnlaceEncima(nil)
            ponerBotonVolver(nil)
            clicPendiente = nil
            colocarControles()              // 0.48
            return ["ok": true, "pagina": 0, "paginas": 0]
        }
        guard let t = pestanas[n] else {
            return ["ok": false, "codigo": "doc", "error": "Ese documento ya no está abierto."]
        }
        actual = n
        direccion = 0           // 0.27: en la pestaña nueva aún no se sabe hacia dónde se va
        ultimaArriba = nil
        vista.poner(t.disposicion)
        lienzoRenovado = false
        vista.hayDocumento = !vista.isHidden
        vista.layoutSubtreeIfNeeded()
        ajustarPendiente = t.zoom <= 0 && vista.desplazamiento.contentSize.width <= 0
        vista.desplazamiento.magnification = t.zoom > 0 ? t.zoom : vista.zoomAlAncho
        vista.irA(y: t.disposicion.altura(de: t.posicion) - DisposicionPaginas.hueco / 2, centroX: t.centroX)
        vista.lienzo.needsDisplay = true
        // 0.28: sus miniaturas, con la página donde se dejó marcada y a la vista (ya con la posición y el zoom puestos: mover
        // el panel pide dibujos)
        miniaturas.poner(t.disposicion.marcos.map { $0.size })
        miniaturas.marcar(t.pagina, seguir: true)
        var linea = "lectura mostrar doc=\(n) página \(t.pagina) zoom \(String(format: "%.2f", Double(vista.zoom)))"
        if t.documento == nil { linea += " (vaciada: se ve la foto y se reabre)" }
        anotar(linea)
        actualizarALaVista()
        pedirDibujos()
        // 0.32: su libro en disco (la primera vez, con su huella) y la marca de que se ha puesto en pantalla
        if t.libro == nil { adjuntarLibro(t) } else { usarLibro(t) }
        quitarPrevia()                      // 0.47: lo de los enlaces, el de esta pestaña
        ponerEnlaceEncima(nil)
        ponerBotonVolver(t)
        clicPendiente = nil
        colocarControles()                  // 0.48
        return ["ok": true, "pagina": t.pagina, "paginas": t.paginas]
    }

    /// Cierra un documento: fuera sus imágenes del cupo y su documento de PDFium
    func cerrar(_ n: Int) -> [String: Any] {
        guard let t = pestanas.removeValue(forKey: n) else { return ["ok": true] }
        if actual == n || busqueda?.doc == n { dejarBusqueda() }     // 0.29
        if seleccionDoc == n || arrastre?.doc == n { borrarSeleccion() }     // 0.40
        letrasRecientes.soltar(doc: n)                                       // R6
        soltarBordes(doc: n)                                                 // 0.45
        enlacesPaginas = enlacesPaginas.filter { $0.key.doc != n }           // 0.47
        enlacesFallidos = enlacesFallidos.filter { $0.key.doc != n }
        letrasFallidas = letrasFallidas.filter { $0.key.doc != n }
        if clicPendiente?.doc == n { clicPendiente = nil }
        if previaDe?.doc == n { quitarPrevia() }
        if enlaceEncima?.doc == n { ponerEnlaceEncima(nil) }
        if actual == n { botonVolver.isHidden = true }
        t.lecturaMarcas += 1                                                 // 0.48: lo que llegue de sus marcas, fuera
        t.marcas = []
        t.marcasPorPagina = [:]
        if elegida?.doc == n { elegida = nil }
        if anclaMenu?.doc == n { ocultarMenu() }
        if arrastreRecorte?.doc == n { arrastreRecorte = nil; quitarArrastreRecorte() }        // 0.53
        t.plegados = [:]
        // R3: ya no cuenta ni está a la vista; si se estaba reabriendo, lo que llegue se cierra (reabierto)
        vaciado.vuelve(n)
        if aLaVista == n { aLaVista = nil }
        programarVaciado()
        enCamino = enCamino.filter { $0.key.doc != n }
        enDisco = enDisco.filter { $0.key.doc != n }      // 0.32
        t.preparacion = nil
        t.fotos = [:]
        let fuera = cupo.soltar(doc: n)
        if let d = t.documento { MotorPDFium.compartido.en { d.cerrar() } }
        if actual == n {
            actual = nil
            abiertasPedidas = nil
            cupo.proteger([])
            deseadas.poner([])
            cola.poner([])
            vista.poner(DisposicionPaginas(tamanos: []))
            miniaturas.poner([])
            vista.hayDocumento = false
        }
        anotar("lectura cerrar doc=\(n): \(fuera) imágenes fuera del cupo")
        registrar("cerrar")
        // como MesaMac (medida de la 0.15): la memoria que queda un segundo después
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            self?.registrar("cerrar, un segundo después")
        }
        return ["ok": true]
    }

    /// {pagina} y, si se quiere llegar a un sitio de la página, {x, y, ancho, alto}: en el visor de prueba se va a la página
    /// (los sitios de una página son de las marcas y la búsqueda, que aún no están)
    func ir(_ c: [String: Any]) -> [String: Any] {
        guard let t = pestanaActual() else { return MesaLectura.sinDocumento() }
        let p = min(max(1, (c["pagina"] as? NSNumber)?.intValue ?? 1), max(1, t.paginas))
        // 0.48 (F4): con un recuadro (una marca elegida en la lista), como MesaMac.ir: el recuadro a la vista, con 20 puntos a
        // los lados y 60 arriba y abajo, y contesta el zoom y dónde ha quedado en el hueco
        if let z = Marcas.zona(c), z.pagina == p, z.caja.width > 0 || z.caja.height > 0, let g = geometria(t, p) {
            let m = t.disposicion.marco(p)
            let r = g.aVista(z.caja.insetBy(dx: -20, dy: -60)).offsetBy(dx: m.minX, dy: m.minY)
            let zona = vista.zonaVisible
            let centro: CGFloat? = r.width <= zona.width && (r.minX < zona.minX || r.maxX > zona.maxX) ? r.midX : nil
            vista.irA(y: r.height <= zona.height ? r.minY : g.aVista(z.caja).minY + m.minY - 60, centroX: centro)
            var res: [String: Any] = ["ok": true, "escala": Double(vista.zoom)]
            if let h = enCapa(t, LineaMarca(pagina: p, caja: z.caja)) { res["pantalla"] = MesaLectura.recuadro(h) }
            return res
        }
        vista.irA(y: t.disposicion.marco(p).minY - DisposicionPaginas.hueco / 2)
        return ["ok": true]
    }

    /// 0.47: Volver y Adelante en los saltos de los enlaces de la pestaña a la vista ({como: "atras" o "adelante"}): las órdenes
    /// mesa.volver y mesa.adelante de la página (con el atajo que diga Ajustes) y el botón «Volver a la página N»
    func volver(_ c: [String: Any]) -> [String: Any] {
        guard let t = pestanaActual() else { return MesaLectura.sinDocumento() }
        let adelante = (c["como"] as? String) == "adelante"
        let hecho = irEnHistorial(t, adelante: adelante, como: "la orden")
        return ["ok": true, "hecho": hecho, "atras": t.historial.atras.count, "adelante": t.historial.adelante.count]
    }

    /// Moverse con el teclado de la página: líneas, pantallas, páginas, inicio y fin (como MesaMac.desplazar)
    func desplazar(_ c: [String: Any]) -> [String: Any] {
        guard let t = pestanaActual() else { return MesaLectura.sinDocumento() }
        let alto = vista.altoPantalla
        switch c["como"] as? String ?? "" {
        case "abajo": vista.bajar(60)
        case "arriba": vista.bajar(-60)
        case "bajarPantalla": vista.bajar(alto - 40)
        case "subirPantalla": vista.bajar(-(alto - 40))
        case "inicio": vista.irA(y: 0)
        case "fin": vista.irA(y: t.disposicion.tamano.height)
        case "paginaSiguiente":
            let p = min(t.paginas, t.disposicion.actual(en: vista.zonaVisible) + 1)
            vista.irA(y: t.disposicion.marco(max(1, p)).minY - DisposicionPaginas.hueco / 2)
        case "paginaAnterior":
            let p = max(1, t.disposicion.actual(en: vista.zonaVisible) - 1)
            vista.irA(y: t.disposicion.marco(p).minY - DisposicionPaginas.hueco / 2)
        default: break
        }
        return ["ok": true]
    }

    /// ⌘+, ⌘− y ajustar al ancho
    func zoom(_ c: [String: Any]) -> [String: Any] {
        guard pestanaActual() != nil else { return MesaLectura.sinDocumento() }
        switch c["como"] as? String ?? "" {
        case "mas": vista.ponerZoom(vista.zoom * VistaLectura.pasoZoom)
        case "menos": vista.ponerZoom(vista.zoom / VistaLectura.pasoZoom)
        default: vista.ponerZoom(vista.zoomAlAncho)
        }
        zoomAcabado()
        return ["ok": true]
    }

    /// 0.29: busca en todo el documento a la vista ({texto}), resalta lo hallado y va al primero desde la página a la vista,
    /// como MesaMac.buscar; contesta {n, i} al acabar de recorrerlo (en la cola del motor, por tandas). Una búsqueda nueva o
    /// cambiar de pestaña deja la anterior, que contesta que no halló nada (la página ya no la espera). Con el texto vacío,
    /// borra lo hallado.
    func buscar(_ c: [String: Any], listo: @escaping ([String: Any]) -> Void) {
        dejarBusqueda()
        let texto = (c["texto"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let q = Busqueda.consulta(texto)
        guard !q.isEmpty else {
            listo(sinHallazgos())
            return
        }
        guard let t = pestanaActual() else {
            listo(MesaLectura.sinDocumento())
            return
        }
        let b = BusquedaEnCurso(doc: t.n, generacionPestana: t.generacion, consulta: q, texto: texto, listo: listo,
                                inicio: Medidas.ahora())
        busqueda = b
        seguirBuscando(b)
    }

    /// 0.29: el hallazgo siguiente o el anterior ({paso}: 1 o −1; tras el último, el primero), como MesaMac.siguienteHallado
    func siguienteHallado(_ c: [String: Any]) -> [String: Any] {
        guard !encontrados.isEmpty else { return sinHallazgos() }
        let paso = (c["paso"] as? NSNumber)?.intValue ?? 1
        encontradoActual = MesaLectura.pasoHallado(encontradoActual, paso, de: encontrados.count)
        irAEncontrado()
        vista.lienzo.needsDisplay = true
        return ["ok": true, "n": encontrados.count, "i": encontradoActual]
    }

    /// Ningún hallazgo (como MesaMac sin búsqueda)
    func sinHallazgos() -> [String: Any] {
        return ["ok": true, "n": 0, "i": -1]
    }

    /// Lo que el visor de prueba aún no hace: la página lo dice con este texto
    func noDisponible(_ que: String) -> [String: Any] {
        return ["ok": false, "codigo": "motor",
                "error": "\(que) aún no está en el visor de prueba (PDFium). Para usarlo, vuelve al visor de Apple en Ajustes › Mesa."]
    }

    /// 0.44: mesaCopiar (⌘C): lo seleccionado en la pestaña a la vista, al portapapeles, con la regla de Copiar.swift. Las
    /// letras de cada página se leen en la cola del motor (las de en medio de una selección larga pueden no estar en R6, que
    /// solo es del hilo principal) y allí mismo se hace el texto; el portapapeles, el registro (solo cuentas, nunca el texto)
    /// y la respuesta, en el hilo principal. Sin nada seleccionado, o si no queda texto, {n: 0} (la página dice que no hay
    /// nada seleccionado). Después, R2, como tras cada trabajo del motor. Desde la 0.45, entre páginas, sin cabeceras ni pies
    /// (Repetidos.swift); desde la 0.45.2, con las notas al pie al final (Notas.swift).
    func copiar(listo: @escaping ([String: Any]) -> Void) {
        guard let s = seleccion, let n = actual, seleccionDoc == n, let t = pestanas[n], let d = t.documento else {
            listo(["ok": true, "n": 0])
            return
        }
        let t0 = Medidas.ahora()
        let umbral = MesaLectura.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            let hechoTexto = MesaLectura.textoDeSeleccion(s, d)        // 0.48: lo mismo que el aviso «seleccion»
            let fallo = hechoTexto.fallo
            var hecho: (texto: String, cuentas: CuentasCopia)? = nil
            if let texto = hechoTexto.texto, let cuentas = hechoTexto.cuentas { hecho = (texto: texto, cuentas: cuentas) }
            var antes: Double? = nil
            if d.paginasLeidas >= umbral { antes = Medidas.memoriaMB() }
            let reciclado = d.reciclarSiToca(umbral: umbral)
            var despues: Double? = nil
            if reciclado?.hecho == true { despues = Medidas.memoriaMB() }
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let r = reciclado { self.anotarReciclado(n, r, antes, despues) }
                let ms = Medidas.ms(Medidas.ahora() - t0)
                guard let h = hecho else {
                    self.anotar("lectura copiar doc=\(n): no se ha podido (\(fallo ?? "¿?")); \(ms)")
                    listo(["ok": false, "codigo": "motor", "error": "No se ha podido copiar lo seleccionado (\(fallo ?? "¿?"))."])
                    return
                }
                let caracteres = h.texto.count
                if caracteres > 0 {
                    let tablero = NSPasteboard.general
                    tablero.clearContents()
                    tablero.setString(h.texto, forType: .string)
                }
                self.anotar("lectura copiar doc=\(n): " + Copiar.linea(h.cuentas, caracteres: caracteres) + "; \(ms)")
                listo(["ok": true, "n": caracteres])
            }
        }
    }

    /// 0.44 (copiar) y 0.48 (el aviso «seleccion»): el texto de lo seleccionado con la regla de Copiar.swift (desde la 0.45, sin
    /// cabeceras ni pies entre páginas; desde la 0.45.2, con las notas al pie al final) y, desde la 0.48, sus renglones en el
    /// espacio del PDF (los recuadros de lo seleccionado de cada página, sin lo que se quita). En la cola del motor.
    static func textoDeSeleccion(_ s: SeleccionTexto, _ d: DocumentoPDFium)
        -> (texto: String?, cuentas: CuentasCopia?, lineas: [LineaMarca], fallo: String?) {
        var paginas: [(letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet, notas: IndexSet)] = []
        var lineas: [LineaMarca] = []       // 0.48
        var fallo: String? = nil
        // 0.45: si pasa de una página a otra, sin las cabeceras, los pies ni los números de página (Repetidos.swift). 0.45.2:
        // las notas al pie al final (Notas.swift), que se buscan sin lo repetido, también con lo seleccionado en una sola
        // página. Así que siempre, los bordes de las páginas seleccionadas y de las dos de antes y de después, con una sola
        // lectura de cada una (una vecina que no se puede leer, sin nada)
        let entre = s.desde.pagina != s.hasta.pagina
        var textos: [Int: TextoPagina] = [:]
        var bordes: [Int: BordesPagina] = [:]
        let leer = max(1, s.desde.pagina - Repetidos.vecinas)...max(1, min(d.paginas, s.hasta.pagina + Repetidos.vecinas))
        for p in leer {
            let seleccionada = s.paginas.contains(p)
            switch d.textoYArtefactos(pagina: p) {
            case .success(let r):
                bordes[p] = BordesPagina(franjas: Repetidos.franjas(r.texto), artefactos: r.artefactos)
                if seleccionada { textos[p] = r.texto }
            case .failure(let f):
                if seleccionada { fallo = "página \(p): \(f)" }
            }
            if fallo != nil { break }
        }
        var quitados = 0
        var mover = true
        if fallo == nil {
            for p in s.paginas {
                guard let tp = textos[p], let tramo = s.tramo(pagina: p, cuantas: tp.letras.count) else { continue }
                let tr = Seleccion.trozos(tp.letras)
                var quitar = IndexSet()
                var repetido = IndexSet()
                if let b = bordes[p] {
                    let rangos = Repetidos.deLaPagina(p, paginas: d.paginas, franjas: { bordes[$0]?.franjas ?? [] },
                                                      artefactos: b.artefactos)
                    for x in rangos { repetido.insert(integersIn: x) }
                    if entre {
                        quitar = Repetidos.quitar(rangos, pagina: p, desde: s.desde, hasta: s.hasta)
                        quitados += quitar.intersection(IndexSet(integersIn: tramo)).rangeView.count
                    }
                }
                let notas = Notas.dePagina(letras: tp.letras, trozos: tr, fuera: repetido)
                if p == s.desde.pagina && notas.contains(s.desde.indice) { mover = false }   // empieza en una nota
                let sel = Seleccion.pagina(letras: tp.letras, trozos: tr, tramo: tramo, franja: s.franja, quitar: quitar)
                lineas += sel.cajas.map { LineaMarca(pagina: p, caja: $0) }     // 0.48: en el espacio del PDF (I3)
                paginas.append((letras: tp.letras, trozos: tr,
                                dentro: Seleccion.seleccionadas(tramo: tramo, fuera: sel.fuera, trozos: tr).subtracting(quitar),
                                notas: notas))
            }
        }
        textos = [:]
        let hecho: (texto: String, cuentas: CuentasCopia)?
        if fallo == nil {
            var h = Notas.copiar(paginas: paginas, mover: mover)
            h.cuentas.quitados = quitados
            hecho = h
        } else {
            hecho = nil
        }
        return (hecho?.texto, hecho?.cuentas, lineas, fallo)
    }

    /// 0.40: mesaSeleccion (la página quita lo seleccionado; por ejemplo, con Esc); desde la 0.48, también el menú y la
    /// marca elegida, como MesaMac.quitarSeleccion
    func quitarSeleccion() -> [String: Any] {
        ocultarMenu()
        if elegida != nil {
            elegida = nil
            vista.lienzo.adornosCambiados(nil)
        }
        borrarSeleccion()
        return ["ok": true]
    }

    // MARK: - Seleccionar (0.40, F3)

    /// Lo que llega del lienzo con el botón izquierdo (desde la 0.46, con cuántos clics y si va con ⇧)
    private func raton(_ gesto: GestoRaton, _ punto: CGPoint, _ evento: NSEvent) {
        switch gesto {
        case .pulsar: pulsar(punto, clics: evento.clickCount, mayus: evento.modifierFlags.contains(.shift),
                             comando: evento.modifierFlags.contains(.command), control: evento.modifierFlags.contains(.control))
        case .arrastrar: arrastrar(punto)
        case .soltar: soltarRaton()
        }
    }

    /// Pulsar: fuera lo seleccionado (un clic sin arrastrar lo quita, como en Vista Previa) y, si es sobre una página, empieza
    /// una pulsación con su ancla; se piden las letras de esa página si no están. Desde la 0.46: con doble clic, la palabra,
    /// y con triple, el párrafo (Clics.swift), ya al pulsar y, al arrastrar, por palabras o por párrafos; con ⇧, lo
    /// seleccionado se alarga o se acorta desde su ancla hasta aquí (o, sin nada seleccionado, desde el último clic).
    private func pulsar(_ c: CGPoint, clics: Int, mayus: Bool, comando: Bool, control: Bool) {
        quitarPrevia()      // 0.47
        clicPendiente = nil
        if mayus, let t = pestanaActual(), t.documento != nil, alargar(t, hasta: c) { return }
        // 0.48 (F4): ⌃+clic es el clic secundario del Mac, como el botón derecho: el menú de lo seleccionado o de la marca de
        // debajo (si no hay nada de eso, lo de siempre, sin seguir enlaces); el doble clic en una marca, su comentario (el
        // usuario, 20/12/2026: «Me parece bien»), no la palabra
        if control && secundario(c) { return }
        clicEscribir = nil
        arrastreMarca = nil
        // 0.51: una nota o un cuadro de texto, como en una pizarra (MesaMac): se arrastran (por el asa del ancho, un cuadro se
        // ensancha); un clic sin arrastrar los elige (su contorno y su menú) y el doble clic escribe en el cuadro o abre la
        // nota, al soltar. Con la herramienta Texto, pulsar un cuadro es escribir en él (0.12, el usuario)
        if !mayus && !control, let t = pestanaActual(), t.documento != nil, let x = movibleEn(t, c) {
            borrarSeleccion()
            arrastre = nil
            if herramientaActiva == "texto" && x.marca.tipo == "texto" {
                ponerSobre(nil)
                contarMarca(x.marca, t, en: c, doble: true)
                return
            }
            empezarArrastreMarca(t, x.marca, en: c, ancho: x.asa, doble: clics >= 2)
            return
        }
        // 0.53: con la herramienta Recortar, se arrastra un recuadro (MesaMac, gesto .recuadro): al soltar, su zona, como imagen
        // al portapapeles; un clic sin arrastrar es un clic en lo que haya debajo (una marca), sin seguir enlaces ni seleccionar
        if herramientaActiva == "recortar" && !mayus && !control, let t = pestanaActual(), t.documento != nil {
            borrarSeleccion()
            arrastre = nil
            arrastreRecorte = ArrastreRecorte(doc: t.n, generacion: t.generacion, inicio: c, actual: c)
            return
        }
        // 0.51: con la herramienta Texto, un clic escribe en la página (un cuadro nuevo donde se pulsó, al soltar); no se
        // selecciona ni se siguen enlaces (MesaMac, gesto .escribir)
        if herramientaActiva == "texto" && !mayus && !control, let t = pestanaActual(), t.documento != nil {
            borrarSeleccion()
            arrastre = nil
            if let p = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos), t.disposicion.marco(p).contains(c) {
                let m = t.disposicion.marco(p)
                clicEscribir = (doc: t.n, generacion: t.generacion, pagina: p, punto: CGPoint(x: c.x - m.minX, y: c.y - m.minY))
            } else {
                soltarElegida()
                avisar(["tipo": "seleccion", "doc": t.n, "vacia": true])
            }
            return
        }
        if clics == 2 && !mayus, let t = pestanaActual(), t.documento != nil, let m = marcaEn(t, c) {
            borrarSeleccion()
            arrastre = nil
            contarMarca(m, t, en: c, doble: true)
            return
        }
        borrarSeleccion()
        guard let t = pestanaActual(), t.documento != nil else { return }
        guard let p = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos), t.disposicion.marco(p).contains(c) else {
            // 0.48: fuera de las páginas, como un clic en nada (MesaMac.clic): fuera el menú y la marca elegida
            soltarElegida()
            avisar(["tipo": "seleccion", "doc": t.n, "vacia": true])
            return
        }
        let m = t.disposicion.marco(p)
        var a = Arrastre(doc: t.n, generacion: t.generacion, inicio: c, paginaAncla: p,
                         puntoAncla: CGPoint(x: c.x - m.minX, y: c.y - m.minY), t0: Medidas.ahora())
        if clics >= 2 {
            soltarElegida()         // 0.48
            a.unidad = clics == 2 ? .palabra : .parrafo
            a.empezado = true
            a.foco = (pagina: p, punto: a.puntoAncla)
        } else if !mayus && !control && herramientaActiva != "comentario" {
            // 0.47: si se suelta sin arrastrar, el enlace que haya (soltarRaton); sus enlaces, si aún no están. Con ⌃ es el
            // clic secundario del Mac: no sigue nada. 0.51: con la herramienta Comentario, tampoco (un clic deja una nota,
            // como en MesaMac)
            a.paraEnlace = true
            a.comando = comando
            pedirEnlaces(t, p)
        }
        arrastre = a
        pedirLetras(t, p)
        if a.empezado { actualizarSeleccion() }
    }

    /// 0.46: ⇧+clic: una pulsación ya empezada con el ancla de lo seleccionado (y su unidad) o, sin nada seleccionado, con
    /// el último clic sin arrastrar, y el foco aquí; false si no hay de dónde alargar (entonces es un clic normal)
    private func alargar(_ t: Pestana, hasta c: CGPoint) -> Bool {
        guard let q = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos) else { return false }
        let mq = t.disposicion.marco(q)
        let foco = (pagina: q, punto: CGPoint(x: c.x - mq.minX, y: c.y - mq.minY))
        var a: Arrastre
        if let s = seleccion, seleccionDoc == t.n {
            if let h = anclaHecha, h.doc == t.n, h.generacion == t.generacion {
                a = Arrastre(doc: t.n, generacion: t.generacion, inicio: c, paginaAncla: h.pagina, puntoAncla: .zero,
                             t0: Medidas.ahora())
                a.ancla = LetraDePagina(pagina: h.pagina, indice: h.rango.lowerBound)
                a.rangoAncla = h.rango
                a.unidad = h.unidad
            } else {
                a = Arrastre(doc: t.n, generacion: t.generacion, inicio: c, paginaAncla: s.ancla.pagina, puntoAncla: .zero,
                             t0: Medidas.ahora())
                a.ancla = s.ancla
                a.rangoAncla = s.ancla.indice...s.ancla.indice
            }
        } else if let u = ultimoClic, u.doc == t.n, u.generacion == t.generacion {
            a = Arrastre(doc: t.n, generacion: t.generacion, inicio: c, paginaAncla: u.pagina, puntoAncla: u.punto,
                         t0: Medidas.ahora())
        } else {
            return false
        }
        pararBorde()
        a.comoAncla = "⇧+clic"
        a.empezado = true
        a.foco = foco
        arrastre = a
        pedirLetras(t, a.paginaAncla)
        pedirLetras(t, q)
        actualizarSeleccion()
        return true
    }

    /// Arrastrar: el ratón, también en lo que se ve (0.42, para desplazar al llegar al borde: `mirarBorde`), y el foco
    private func arrastrar(_ c0: CGPoint) {
        if arrastreMarca != nil {           // 0.51: una nota o un cuadro de texto
            moverMarca(c0)
            return
        }
        if var a = arrastreRecorte {        // 0.53: el recuadro de Recortar, dentro de lo que se ve
            a.actual = Seleccion.dentro(c0, de: vista.zonaVisible)
            arrastreRecorte = a
            ponerArrastreRecorte(a)
            return
        }
        guard let a = arrastre, !a.suelto, let t = pestanaActual(), t.n == a.doc, t.generacion == a.generacion else { return }
        let zona = vista.zonaVisible
        let z = vista.zoom
        ratonEnVista = CGPoint(x: (c0.x - zona.minX) * z, y: (c0.y - zona.minY) * z)
        moverFoco(c0)
        mirarBorde()
    }

    /// El foco: cuando el ratón se ha movido `umbralArrastre` puntos de la pantalla, el punto de la página más cercana, dentro
    /// de lo que se ve, y lo seleccionado va de la letra del ancla a la del foco. Lo llaman el ratón y, desde la 0.42, el reloj
    /// del borde, con el mismo sitio de la pantalla en lo que se ve después de desplazar.
    private func moverFoco(_ c0: CGPoint) {
        guard var a = arrastre, !a.suelto, let t = pestanaActual(), t.n == a.doc, t.generacion == a.generacion else { return }
        let c = Seleccion.dentro(c0, de: vista.zonaVisible)
        if !a.empezado {
            let d = hypot(Double(c.x - a.inicio.x), Double(c.y - a.inicio.y)) * Double(vista.zoom)
            guard d >= Double(MesaLectura.umbralArrastre) else { return }
            a.empezado = true
            soltarElegida()         // 0.48: se empieza a seleccionar: fuera el menú y la marca elegida
        }
        if let q = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos) {
            let m = t.disposicion.marco(q)
            a.foco = (pagina: q, punto: CGPoint(x: c.x - m.minX, y: c.y - m.minY))
            pedirLetras(t, q)
        }
        arrastre = a
        actualizarSeleccion()
    }

    /// Soltar: si no hubo arrastre, era un clic (lo seleccionado ya se quitó al pulsar); si lo hubo, se acaba en cuanto
    /// estén las letras que falten (normalmente, ya). El desplazamiento al borde se para.
    private func soltarRaton() {
        pararBorde()
        if arrastreMarca != nil {           // 0.51: una nota o un cuadro de texto
            soltarMarca()
            return
        }
        if let a = arrastreRecorte {        // 0.53: el recuadro de Recortar
            arrastreRecorte = nil
            quitarArrastreRecorte()
            soltarRecorte(a)
            return
        }
        if let w = clicEscribir {           // 0.51: la herramienta Texto
            clicEscribir = nil
            if let t = pestanas[w.doc], t.generacion == w.generacion, actual == t.n, t.documento != nil {
                soltarElegida()
                contarClic("clicTexto", t, pagina: w.pagina, enPagina: w.punto)
            }
            return
        }
        guard var a = arrastre else { return }
        guard a.empezado else {
            arrastre = nil
            ultimoClic = (doc: a.doc, generacion: a.generacion, pagina: a.paginaAncla, punto: a.puntoAncla)   // 0.46, ⇧+clic
            // 0.47: un clic sin arrastrar sobre un enlace que se sigue; si los enlaces de su página aún no han llegado, al llegar.
            // 0.48: si no hay enlace que seguir, la marca de debajo o, sin ella, que ya no hay nada seleccionado (clicSinEnlace)
            guard let t = pestanas[a.doc], t.generacion == a.generacion, actual == t.n else { return }
            if a.paraEnlace {
                if enlacesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: a.paginaAncla)]?.generacion == t.generacion {
                    if let x = enlaceEn(t, a.paginaAncla, a.puntoAncla), Enlaces.seSigue(x.enlace, comando: a.comando) {
                        seguir(x, t, comando: a.comando)
                        return
                    }
                } else {
                    clicPendiente = (doc: t.n, generacion: t.generacion, pagina: a.paginaAncla, punto: a.puntoAncla,
                                     comando: a.comando, t0: Medidas.ahora())
                    pedirEnlaces(t, a.paginaAncla)
                    return
                }
            }
            clicSinEnlace(t, pagina: a.paginaAncla, enPagina: a.puntoAncla)
            return
        }
        a.suelto = true
        arrastre = a
        actualizarSeleccion()
    }

    /// Con las letras que haya: la del ancla (una vez) y la del foco; lo seleccionado, al lienzo, con su franja si las dos van
    /// en la misma página (0.41, la regla de columnas). Si la página del foco aún no tiene sus letras, se queda lo de antes
    /// hasta que lleguen. Con el botón ya suelto y todo resuelto, al registro.
    private func actualizarSeleccion() {
        guard var a = arrastre else { return }
        guard let t = pestanas[a.doc], t.generacion == a.generacion, t.documento != nil, actual == a.doc else {
            arrastre = nil
            return
        }
        guard a.empezado else { return }
        if a.ancla == nil, !a.sinTexto, !a.sinUnidad, let tp = letrasRecientes.letras(doc: a.doc, pagina: a.paginaAncla) {
            if let r = Seleccion.letra(en: tp.geometria.aPDF(a.puntoAncla), letras: tp.letras) {
                // 0.46: la unidad del ancla (la palabra o el párrafo); en un signo, un blanco o lejos de las letras, nada
                if a.unidad != .letra {
                    if !r.como.hasPrefix("la más cercana"), let tr = letrasRecientes.trozos(doc: a.doc, pagina: a.paginaAncla),
                       let u = Clics.unidad(a.unidad, letras: tp.letras, trozos: tr, r.indice) {
                        a.rangoAncla = u
                        a.ancla = LetraDePagina(pagina: a.paginaAncla, indice: r.indice)
                        a.comoAncla = r.como
                    } else {
                        a.sinUnidad = true
                    }
                } else {
                    a.ancla = LetraDePagina(pagina: a.paginaAncla, indice: r.indice)
                    if a.comoAncla.isEmpty { a.comoAncla = r.como }
                    if a.rangoAncla == nil { a.rangoAncla = r.indice...r.indice }
                }
            } else {
                a.sinTexto = true       // un escaneado sin texto reconocido: no hay nada que seleccionar (hasta el OCR)
            }
        }
        a.focoListo = false
        var nueva = seleccion
        if let ancla = a.ancla, let f = a.foco, let tp = letrasRecientes.letras(doc: a.doc, pagina: f.pagina) {
            a.focoListo = true
            if let r = Seleccion.letra(en: tp.geometria.aPDF(f.punto), letras: tp.letras) {
                var anclaSel = ancla
                var focoSel = LetraDePagina(pagina: f.pagina, indice: r.indice)
                // 0.46: por palabras o por párrafos, de la unidad del ancla a la del foco (fuera de una, su letra)
                if a.unidad != .letra, let ra = a.rangoAncla {
                    var rf = r.indice...r.indice
                    if !r.como.hasPrefix("la más cercana"), let tr = letrasRecientes.trozos(doc: a.doc, pagina: f.pagina),
                       let u = Clics.unidad(a.unidad, letras: tp.letras, trozos: tr, r.indice) {
                        rf = u
                    }
                    let e = Clics.extremos(ancla: (pagina: ancla.pagina, rango: ra), foco: (pagina: f.pagina, rango: rf))
                    anclaSel = e.ancla
                    focoSel = e.foco
                }
                var s = SeleccionTexto(ancla: anclaSel, foco: focoSel)
                if s.desde.pagina == s.hasta.pagina, let tr = letrasRecientes.trozos(doc: a.doc, pagina: s.desde.pagina) {
                    s.franja = Seleccion.franja(de: s, trozos: tr)
                }
                nueva = s
                a.comoFoco = r.como
            }
        }
        if let s = nueva { ponerSeleccion(s, doc: a.doc) }
        if a.suelto && (a.sinTexto || a.sinUnidad || (a.ancla != nil && (a.foco == nil || a.focoListo))) {
            arrastre = nil
            if seleccion != nil, seleccionDoc == a.doc, let an = a.ancla {      // 0.46: para alargarlo con ⇧+clic
                anclaHecha = (doc: a.doc, generacion: a.generacion, pagina: an.pagina, rango: a.rangoAncla ?? an.indice...an.indice,
                              unidad: a.unidad)
            }
            anotarSeleccion(a)
            // 0.48 (F4): lo seleccionado, a la página (su menú); si al final no hay nada, que no hay nada
            if seleccion != nil, seleccionDoc == a.doc, let t = pestanas[a.doc] {
                contarSeleccion(t)
            } else {
                avisar(["tipo": "seleccion", "doc": a.doc, "vacia": true])
            }
        } else {
            arrastre = a
        }
    }

    // MARK: - Desplazar al llegar al borde (0.42)

    /// Con el arrastre empezado y el ratón en la franja de un borde (o fuera), yendo hacia él (AlBorde.sentido), el reloj que
    /// desplaza; si no, se para
    private func mirarBorde() {
        guard let a = arrastre, a.empezado, !a.suelto, let pos = ratonEnVista, let t = pestanaActual(), t.n == a.doc else {
            pararBorde()
            return
        }
        let zona = vista.zonaVisible
        let z = vista.zoom
        let lienzo = vista.lienzo.frame.size
        let ancla = CGPoint(x: (a.inicio.x - zona.minX) * z, y: (a.inicio.y - zona.minY) * z)
        let sx = AlBorde.sentido(pos: pos.x, largo: zona.width * z, ancla: ancla.x, enMarcha: enBorde?.sentidoX ?? 0,
                                 puede: zona.width < lienzo.width - 0.5)
        let sy = AlBorde.sentido(pos: pos.y, largo: zona.height * z, ancla: ancla.y, enMarcha: enBorde?.sentidoY ?? 0,
                                 puede: zona.height < lienzo.height - 0.5)
        guard sx.sentido != 0 || sy.sentido != 0 else {
            pararBorde()
            return
        }
        let ahora = Medidas.ahora()
        var e = enBorde ?? EnBorde(ahora: ahora, paginaDesde: t.disposicion.actual(en: zona))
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

    /// Una vuelta del reloj del borde: desplaza lo que toca por el tiempo pasado (AlBorde.velocidad, con lo que quedó de la
    /// vuelta anterior por el encaje al píxel) y lleva el foco al mismo sitio de la pantalla en lo que se ve ahora
    private func vueltaBorde() {
        guard var e = enBorde, let a = arrastre, a.empezado, !a.suelto, let t = pestanaActual(), t.n == a.doc,
              t.generacion == a.generacion, t.documento != nil, let pos = ratonEnVista else {
            pararBorde()
            return
        }
        let ahora = Medidas.ahora()        // ms (0.43.1: en la 0.42 se contaban como segundos)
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
        e.resto = CGPoint(x: abs(mover.x - movido.x) < pixel ? mover.x - movido.x : 0,
                          y: abs(mover.y - movido.y) < pixel ? mover.y - movido.y : 0)
        e.puntos += (abs(movido.x) + abs(movido.y)) * z
        e.vMax = max(e.vMax, v)
        enBorde = e
        if movido != .zero { moverFoco(CGPoint(x: nueva.minX + pos.x / z, y: nueva.minY + pos.y / z)) }
    }

    /// Para el reloj del borde y, si desplazó algo, lo apunta: hacia dónde, cuánto rato, cuánto y lo más deprisa que fue
    private func pararBorde() {
        relojBorde?.invalidate()
        relojBorde = nil
        guard let e = enBorde else { return }
        enBorde = nil
        guard e.puntos > 0, let t = pestanaActual() else { return }
        let hasta = t.disposicion.actual(en: vista.zonaVisible)
        var linea = "lectura al borde doc=\(t.n): " + e.hacia.sorted().joined(separator: " y ")
        linea += "; " + String(format: "%.1f s", (Medidas.ahora() - e.t0) / 1000)       // 0.43.1: eran ms
        linea += ", \(Int(e.puntos.rounded())) puntos de la pantalla, lo más deprisa \(Int(e.vMax.rounded())) por segundo"
        linea += "; páginas \(e.paginaDesde)→\(hasta)"
        anotar(linea)
    }

    /// Lo seleccionado cambia: sus recuadros y el lienzo
    private func ponerSeleccion(_ s: SeleccionTexto, doc: Int) {
        guard s != seleccion || doc != seleccionDoc else { return }
        if doc != seleccionDoc { cajasSeleccion = [:] }
        seleccion = s
        seleccionDoc = doc
        refrescarSeleccion()
    }

    /// Fuera lo seleccionado (y la pulsación en curso, con su desplazamiento al borde)
    private func borrarSeleccion() {
        pararBorde()
        arrastre = nil
        anclaHecha = nil        // 0.46
        guard seleccion != nil || !cajasSeleccion.isEmpty else { return }
        seleccion = nil
        refrescarSeleccion()
    }

    /// Los recuadros de lo seleccionado en las páginas de la zona que lo tocan: los que ya estaban, si su tramo, su franja y
    /// lo que se quita no cambiaron; si no, con las letras y los trozos de la página (si no están, se piden y se calculan al
    /// llegar). Las páginas que cambian, al lienzo. Con la pestaña vaciada o reabriéndose (R3), se queda lo que había hasta
    /// que vuelva (`reabierto` lo pone al día). Desde la 0.45, si lo seleccionado pasa de una página a otra, sin las
    /// cabeceras ni los pies (Repetidos.swift): mientras no estén los bordes de la página y de sus vecinas, sin quitar nada
    /// (llegan enseguida: con lo seleccionado en una sola página ya se piden, por si sigue a la de al lado).
    private func refrescarSeleccion() {
        let antes = cajasSeleccion
        var nuevas: [Int: CajasSeleccion] = [:]
        if let s = seleccion, let t = pestanas[seleccionDoc], actual == seleccionDoc {
            guard t.documento != nil else { return }
            let zona = LienzoCapas.zona(visible: vista.zonaVisible)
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
                nuevas[p] = CajasSeleccion(tramo: tramo, franja: s.franja, quitar: quitar, cuantas: tp.letras.count,
                                           cajas: sel.cajas.map { tp.geometria.aVista($0) }, fuera: sel.fuera.count)
            }
        }
        cajasSeleccion = nuevas
        var cambiadas = Set<Int>()
        for (p, v) in nuevas where antes[p]?.cajas != v.cajas { cambiadas.insert(p) }
        for p in antes.keys where nuevas[p] == nil { cambiadas.insert(p) }
        if !cambiadas.isEmpty { vista.lienzo.seleccionCambiada(cambiadas) }
    }

    /// Lo seleccionado en una página, para el lienzo
    private func recuadrosSeleccion(_ p: Int) -> [CGRect] {
        guard seleccion != nil, actual == seleccionDoc else { return [] }
        return cajasSeleccion[p]?.cajas ?? []
    }

    /// 0.45: lo que se quita de una página al pasar de una a otra (Repetidos.deLaPagina), si están sus bordes y los de sus
    /// vecinas; nil si falta alguno
    private func rangosRepetidos(_ t: Pestana, _ p: Int) -> [ClosedRange<Int>]? {
        guard let propia = bordesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: p)] else { return nil }
        for q in (p - Repetidos.vecinas)...(p + Repetidos.vecinas) where q != p && q >= 1 && q <= t.paginas {
            if bordesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: q)] == nil { return nil }
        }
        return Repetidos.deLaPagina(p, paginas: t.paginas, franjas: { q in
            self.bordesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: q)]?.franjas ?? []
        }, artefactos: propia.artefactos)
    }

    /// 0.45: pide al motor los bordes (Repetidos.franjas y los artefactos) de las páginas que no estén ni se hayan pedido ya,
    /// de una vez; al llegar, a `bordesPaginas` (una página que no se puede leer, sin nada) y a lo seleccionado. Después, R2,
    /// como tras cada trabajo del motor.
    private func pedirBordes(_ t: Pestana, _ paginas: [Int]) {
        guard let d = t.documento else { return }
        let faltan = paginas.filter { $0 >= 1 && $0 <= t.paginas }.map { LetrasRecientes.Clave(doc: t.n, pagina: $0) }
            .filter { bordesPaginas[$0] == nil && !bordesPedidos.contains($0) }
        guard !faltan.isEmpty else { return }
        for k in faltan { bordesPedidos.insert(k) }
        let doc = t.n
        let generacion = t.generacion
        let umbral = MesaLectura.umbralReciclado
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
            var antes: Double? = nil
            if d.paginasLeidas >= umbral { antes = Medidas.memoriaMB() }
            let reciclado = d.reciclarSiToca(umbral: umbral)
            var despues: Double? = nil
            if reciclado?.hecho == true { despues = Medidas.memoriaMB() }
            DispatchQueue.main.async {
                guard let self = self else { return }
                for k in faltan { self.bordesPedidos.remove(k) }
                if let r = reciclado { self.anotarReciclado(doc, r, antes, despues) }
                guard let t = self.pestanas[doc], t.generacion == generacion, t.documento != nil else { return }
                if self.bordesPaginas.count + hechos.count > MesaLectura.paginasConBordes {
                    self.soltarBordes(salvo: doc)
                    if self.bordesPaginas.count + hechos.count > MesaLectura.paginasConBordes { self.bordesPaginas = [:] }
                }
                for h in hechos { self.bordesPaginas[h.clave] = h.bordes }
                if self.seleccion != nil, self.seleccionDoc == doc { self.refrescarSeleccion() }
            }
        }
    }

    /// 0.45: fuera los bordes de un documento
    private func soltarBordes(doc: Int) {
        bordesPaginas = bordesPaginas.filter { $0.key.doc != doc }
    }

    /// 0.45: fuera los bordes de todos los documentos menos uno (o de todos)
    private func soltarBordes(salvo: Int?) {
        bordesPaginas = bordesPaginas.filter { $0.key.doc == salvo }
    }

    /// Pide al motor las letras de una página si no están ni se han pedido ya; al llegar, a R6 y a lo seleccionado. Después,
    /// R2, como tras cada trabajo del motor.
    private func pedirLetras(_ t: Pestana, _ p: Int) {
        let k = LetrasRecientes.Clave(doc: t.n, pagina: p)
        guard let d = t.documento, !letrasPedidas.contains(k), letrasRecientes.letras(doc: t.n, pagina: p) == nil else { return }
        letrasPedidas.insert(k)
        let generacion = t.generacion
        let umbral = MesaLectura.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            let leido = d.texto(pagina: p)
            var antes: Double? = nil
            if d.paginasLeidas >= umbral { antes = Medidas.memoriaMB() }
            let reciclado = d.reciclarSiToca(umbral: umbral)
            var despues: Double? = nil
            if reciclado?.hecho == true { despues = Medidas.memoriaMB() }
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.letrasPedidas.remove(k)
                if let r = reciclado { self.anotarReciclado(k.doc, r, antes, despues) }
                guard let t = self.pestanas[k.doc], t.generacion == generacion, t.documento != nil else { return }
                switch leido {
                case .success(let tp):
                    self.letrasRecientes.poner(tp, doc: k.doc)
                    self.cambios = true
                case .failure(let fallo):
                    self.anotar("lectura letras doc=\(k.doc) página \(p): \(fallo)")
                    self.letrasFallidas[k] = generacion         // 0.47: el ratón sin pulsar no las vuelve a pedir
                    if self.arrastre?.doc == k.doc { self.arrastre = nil }
                    return
                }
                if self.arrastre?.doc == k.doc { self.actualizarSeleccion() }
                if self.seleccion != nil, self.seleccionDoc == k.doc { self.refrescarSeleccion() }
                if self.arrastre == nil, self.ratonEnVentana != nil, self.actual == k.doc { _ = self.sobreDocumento(nil) }  // 0.47
            }
        }
    }

    /// Al registro, al acabar un arrastre: de dónde a dónde, cuántos recuadros y cómo se encontró cada punto (sin el texto)
    private func anotarSeleccion(_ a: Arrastre) {
        let ms = Medidas.ms(Medidas.ahora() - a.t0)
        guard let s = seleccion, seleccionDoc == a.doc else {
            let motivo = a.sinTexto ? "la página \(a.paginaAncla) no tiene texto"
                : (a.sinUnidad ? "ahí no hay \(a.unidad == .palabra ? "palabra" : "párrafo")" : "sin letras")
            anotar("lectura seleccionar doc=\(a.doc): nada (\(motivo)); \(ms) desde que se pulsó")
            return
        }
        let recuadros = cajasSeleccion.values.reduce(0) { $0 + $1.cajas.count }
        var linea = "lectura seleccionar doc=\(a.doc): de la letra \(s.desde.indice) de la página \(s.desde.pagina)"
        linea += " a la \(s.hasta.indice) de la página \(s.hasta.pagina); \(recuadros) recuadros en \(cajasSeleccion.count) páginas"
        if let f = s.franja {      // 0.41: la regla de columnas, con lo que deja fuera
            let fuera = cajasSeleccion.values.reduce(0) { $0 + $1.fuera }
            linea += "; columnas de \(Int(f.inicio.rounded())) a \(Int(f.fin.rounded())): \(fuera) trozos fuera"
        }
        let quitados = cajasSeleccion.values.reduce(0) {      // 0.45: las cabeceras y los pies que no se pintan
            $0 + $1.quitar.intersection(IndexSet(integersIn: $1.tramo)).rangeView.count
        }
        if quitados > 0 { linea += "; cabeceras y pies fuera \(quitados)" }
        if a.unidad != .letra { linea += "; por \(a.unidad == .palabra ? "palabras" : "párrafos")" }      // 0.46
        linea += "; salida: \(a.comoAncla); llegada: \(a.comoFoco); \(ms) desde que se pulsó"
        anotar(linea)
    }

    // MARK: - Buscar (0.29, R7)

    /// Deja la búsqueda que está recorriendo el documento (contesta que no halló nada: la página ya no la espera) y borra lo
    /// hallado
    private func dejarBusqueda() {
        if let b = busqueda {
            busqueda = nil
            b.listo(sinHallazgos())
        }
        if !encontrados.isEmpty || encontradoActual >= 0 {
            encontrados = []
            porPagina = [:]
            encontradoActual = -1
            vista.lienzo.needsDisplay = true
        }
    }

    /// La tanda siguiente de páginas, en la cola del motor: de las que tienen su texto guardado (R7) solo se cargan las que
    /// tienen lo buscado (para sus recuadros); de las demás se guarda el texto. Tras la tanda, R2 como tras cada imagen.
    private func seguirBuscando(_ b: BusquedaEnCurso) {
        guard busqueda === b else { return }
        guard let t = pestanas[b.doc], t.generacion == b.generacionPestana, let d = t.documento else {
            // la pestaña se cerró, se vació o se reabrió mientras se buscaba: se deja
            busqueda = nil
            b.listo(sinHallazgos())
            return
        }
        let desde = b.siguiente
        let hasta = min(t.paginas, desde + MesaLectura.paginasPorTanda - 1)
        guard desde <= hasta, b.encontrados.count < MesaLectura.maximoHallados else {
            acabarBusqueda(b, t)
            return
        }
        var conocidos: [Int: [Unicode.Scalar]] = [:]
        for k in desde...hasta {
            if let pl = t.plegados[k] { conocidos[k] = pl }
        }
        let q = b.consulta
        let umbral = MesaLectura.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            var nuevos: [Int: [Unicode.Scalar]] = [:]
            var hallados: [Encontrado] = []
            var desdeTexto = 0
            var desdePDFium = 0
            var sinLetras = 0
            var fallos = 0
            for k in desde...hasta {
                if let pl = conocidos[k] {
                    desdeTexto += 1
                    if MesaLectura.sinLetras(pl) { sinLetras += 1 }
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
                        if MesaLectura.sinLetras(pl.escalares) { sinLetras += 1 }
                    }
                    for h in Busqueda.buscar(q, en: tp, plegado: pl) {
                        hallados.append(Encontrado(pagina: k, cajas: h.cajas.map { tp.geometria.aVista($0) }))
                    }
                }
            }
            var antes: Double? = nil
            if d.paginasLeidas >= umbral { antes = Medidas.memoriaMB() }
            let reciclado = d.reciclarSiToca(umbral: umbral)
            var despues: Double? = nil
            if reciclado?.hecho == true { despues = Medidas.memoriaMB() }
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let r = reciclado { self.anotarReciclado(b.doc, r, antes, despues) }
                // R7: el texto se guarda aunque la búsqueda ya no siga, si el documento es el mismo y sigue abierto
                if let t = self.pestanas[b.doc], t.generacion == b.generacionPestana, t.documento != nil {
                    for (k, pl) in nuevos { t.plegados[k] = pl }
                }
                guard self.busqueda === b else { return }
                let caben = max(0, MesaLectura.maximoHallados - b.encontrados.count)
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

    /// Recorrido el documento: lo hallado a la vista, el primero desde la página a la vista, el registro y la respuesta
    private func acabarBusqueda(_ b: BusquedaEnCurso, _ t: Pestana) {
        busqueda = nil
        encontrados = b.encontrados
        porPagina = [:]
        for (i, e) in encontrados.enumerated() { porPagina[e.pagina, default: []].append(i) }
        encontradoActual = MesaLectura.primerHallado(encontrados.map { $0.pagina }, desde: t.pagina)
        irAEncontrado()
        vista.lienzo.needsDisplay = true
        cambios = true
        var linea = "lectura buscar doc=\(b.doc): «\(String(b.texto.prefix(40)))» → \(encontrados.count) hallazgos en"
        linea += " \(porPagina.count) páginas, en \(Medidas.ms(Medidas.ahora() - b.inicio)) (cargadas en PDFium \(b.desdePDFium),"
        linea += " con el texto guardado \(b.desdeTexto); páginas sin letras \(b.sinLetras)"
        if b.fallos > 0 { linea += "; \(b.fallos) no se pudieron leer" }
        if encontrados.count >= MesaLectura.maximoHallados { linea += "; parada en \(MesaLectura.maximoHallados)" }
        anotar(linea + ")")
        b.listo(["ok": true, "n": encontrados.count, "i": encontradoActual])
        seguirPreparando()      // 0.32: el motor vuelve a estar libre
    }

    /// Lleva a la vista el hallazgo actual: si su primer recuadro ya se ve entero, no se mueve; si no, lo deja a un tercio
    /// de lo alto de lo que se ve (y, si se sale a lo ancho, en medio a lo ancho)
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
        guard let lista = porPagina[p] else { return [] }
        var res: [(CGRect, Bool)] = []
        for i in lista where i < encontrados.count {
            for c in encontrados[i].cajas { res.append((c, i == encontradoActual)) }
        }
        return res
    }

    /// 0.29: si el texto plegado de una página no tiene ninguna letra (solo blancos, o nada): un escaneado sin texto
    /// reconocido, donde no se puede hallar nada
    static func sinLetras(_ escalares: [Unicode.Scalar]) -> Bool {
        return !escalares.contains { $0 != " " }
    }

    /// 0.29: el primer hallazgo desde la página `desde` (o el primero de todos, si todos están antes); −1 si no hay ninguno.
    /// `paginas`: la de cada hallazgo, en orden. Sin estado, para probarlo.
    static func primerHallado(_ paginas: [Int], desde: Int) -> Int {
        guard !paginas.isEmpty else { return -1 }
        return paginas.firstIndex { $0 >= desde } ?? 0
    }

    /// 0.29: el hallazgo `paso` más allá de `i`, con la vuelta (tras el último, el primero; antes del primero, el último);
    /// −1 si no hay ninguno
    static func pasoHallado(_ i: Int, _ paso: Int, de n: Int) -> Int {
        guard n > 0 else { return -1 }
        return ((i + paso) % n + n) % n
    }

    // MARK: - Pintar (R1, R2, R5)

    private func pestanaActual() -> Pestana? {
        guard let n = actual else { return nil }
        return pestanas[n]
    }

    /// Escala de la imagen de una página con el zoom de ahora, en milésimas: la de la pantalla, sin pasar de ladoMaximo
    /// píxeles por lado (como medidasMapa; por encima se estira, hasta que lleguen los trozos)
    private func escalaPara(_ t: Pestana, _ p: Int) -> Int {
        let s = Double(vista.pixelesPorPunto)
        let tam = t.disposicion.marco(p).size
        let mayor = Double(max(tam.width, tam.height)) * s
        let tope = Double(MotorPDFium.ladoMaximo)
        let ef = mayor > tope ? s * tope / mayor : s
        return max(1, Int((ef * 1000).rounded()))
    }

    /// 0.26: lado mayor, en píxeles, de la versión pequeña de una página: la que se ve, estirada, mientras llega la buena (las
    /// miniaturas del panel tendrán la misma medida)
    static let ladoPequeno: Double = 400
    /// 0.26: cuántas imágenes se piden al motor a la vez; las demás esperan en la cola, en orden
    static let enVueloMaximo = 2
    /// 0.30: de ellas, cuántas pueden no ser versiones pequeñas (buenas o trozos): el otro hueco queda para las pequeñas
    /// (y las miniaturas), que así esperan como mucho a una buena, no a dos
    static let buenasEnVueloMaximo = 1
    /// 0.27: cuántas pantallas más allá de lo de alrededor se piden las pequeñas, hacia donde se va (si aún no se sabe, una
    /// a cada lado). Desde la 0.30, 6 (antes, 3)
    static let pantallasLejos = 6

    /// La escala de la pantalla de ahora, en milésimas, sin el tope de ladoMaximo (la de los trozos, 0.27)
    private func escalaPantalla() -> Int {
        return max(1, Int((Double(vista.pixelesPorPunto) * 1000).rounded()))
    }

    /// 0.27: los trozos de una página que tocan `zona` (en puntos del lienzo, con un margen de un cuarto de trozo), a
    /// `escala` milésimas; ninguno si la página entera ya cabe casi a esa escala (la buena llega a menos de un 5 %)
    private func trozosVisibles(_ t: Pestana, _ p: Int, zona: CGRect, escala: Int) -> [ClaveImagen] {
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

    /// 0.27: los trozos que hay de una página a la escala de la pantalla de ahora, con su sitio en la página entera, para el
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
        return lista.isEmpty ? nil : (rejilla.anchoPagina, rejilla.altoPagina, lista)
    }

    /// Escala, en milésimas, de la versión pequeña de una página cuyo lado mayor mide `lado` puntos
    static func escalaPequena(lado: CGFloat) -> Int {
        return max(1, Int((ladoPequeno / Double(max(lado, 1)) * 1000).rounded()))
    }

    /// La escala, en milésimas, de la versión pequeña de una página de la pestaña
    private func escalaPequenaDe(_ t: Pestana, _ p: Int) -> Int {
        let tam = t.disposicion.marco(p).size
        return MesaLectura.escalaPequena(lado: max(tam.width, tam.height))
    }

    /// La versión pequeña de una página, o nil si la buena es casi igual de pequeña (menos del doble): no vale la pena
    private func clavePequena(_ t: Pestana, _ p: Int, buena: ClaveImagen) -> ClaveImagen? {
        let e = escalaPequenaDe(t, p)
        guard e * 2 <= buena.escala else { return nil }
        return ClaveImagen(doc: t.n, pagina: p, escala: e)
    }

    /// 0.28: la clave de la miniatura de una página: su versión pequeña, siempre (también cuando a la vista de lectura no le
    /// vale la pena)
    private func claveMiniatura(_ t: Pestana, _ p: Int) -> ClaveImagen {
        return ClaveImagen(doc: t.n, pagina: p, escala: escalaPequenaDe(t, p))
    }

    /// R1 (desde la 0.28): lo que sobra de una página cuando llega la imagen `k`: lo mismo (la página entera o el mismo trozo)
    /// a otras escalas, salvo la versión pequeña de la página (escala `pequena`), que es también su miniatura; si lo que llega
    /// es la versión pequeña, nada. `claves`: las de esa página que hay en el cupo. Sin estado, para probarlo.
    static func sobranAlLlegar(_ k: ClaveImagen, _ claves: [ClaveImagen], pequena: Int) -> [ClaveImagen] {
        if k.trozo == 0 && k.escala == pequena { return [] }
        return claves.filter { $0 != k && $0.trozo == k.trozo && !($0.trozo == 0 && $0.escala == pequena) }
    }

    /// El orden de lo que se pide al motor (0.26): primero la versión pequeña de las páginas que no tienen ninguna imagen (las
    /// visibles, las de alrededor y, desde la 0.27, las de `lejos`), luego la buena de las visibles, sus `trozos` (0.27), las
    /// `miniaturas` del panel (0.28; las que ya van entre las pequeñas, no se repiten) y, al final, la buena de las de
    /// alrededor. De las de lejos, solo la pequeña. `buena` y `pequena`: la clave de cada página (pequena, nil si no vale la
    /// pena); `falta`: si una clave no está en el cupo; `sinNada`: si la página no tiene ninguna imagen ni foto. Sin estado,
    /// para probarlo.
    static func ordenDibujos(visibles: [Int], alrededor: [Int], lejos: [Int] = [], trozos: [ClaveImagen] = [],
                             miniaturas: [ClaveImagen] = [],
                             buena: (Int) -> ClaveImagen, pequena: (Int, ClaveImagen) -> ClaveImagen?,
                             falta: (ClaveImagen) -> Bool, sinNada: (Int) -> Bool) -> [ClaveImagen] {
        var pequenas: [ClaveImagen] = []
        var buenasVisibles: [ClaveImagen] = []
        var buenasAlrededor: [ClaveImagen] = []
        for (p, esVisible) in visibles.map({ ($0, true) }) + alrededor.map({ ($0, false) }) {
            let k = buena(p)
            guard falta(k) else { continue }
            if esVisible { buenasVisibles.append(k) } else { buenasAlrededor.append(k) }
            if sinNada(p), let kp = pequena(p, k), falta(kp) { pequenas.append(kp) }
        }
        for p in lejos where sinNada(p) {
            let k = buena(p)
            if falta(k), let kp = pequena(p, k), falta(kp) { pequenas.append(kp) }
        }
        var vistas = Set(pequenas)
        var deMiniaturas: [ClaveImagen] = []
        for k in miniaturas where falta(k) && !vistas.contains(k) {
            vistas.insert(k)
            deMiniaturas.append(k)
        }
        return pequenas + buenasVisibles + trozos.filter(falta) + deMiniaturas + buenasAlrededor
    }

    /// La mejor imagen que hay para una página de la pestaña a la vista: la de la escala buena o, mientras llega, la mayor de
    /// otra escala (se estira). Se marca como mostrada.
    private func claveMostrada(_ t: Pestana, _ p: Int) -> ClaveImagen? {
        let necesaria = escalaPara(t, p)
        let buena = ClaveImagen(doc: t.n, pagina: p, escala: necesaria)
        if cupo.valor(buena) != nil { return buena }
        // 0.36.2: de las demás, la que mejor cabe (hasta la 0.36.1, la más grande)
        let otras = cupo.claves(doc: t.n, pagina: p).filter { $0.trozo == 0 }
        guard let e = MesaLectura.mejorQueCabe(otras.map { $0.escala }, necesaria: necesaria, pequena: escalaPequenaDe(t, p)) else {
            return nil
        }
        return otras.first { $0.escala == e }
    }

    /// 0.36.2: cuántas veces, como mucho, se encoge la imagen de una página (de ancho): más, y sale más a cuenta dejarla en
    /// blanco un momento (o con la foto de R3) hasta que llega la suya
    static let encogerMaximo = 4

    /// 0.36.2: de las imágenes que hay de una página (sus escalas, en milésimas), la que mejor cabe en la `necesaria`: la más
    /// pequeña que llega sin tener que encogerla más de `encogerMaximo` veces (la versión pequeña, escala `pequena`, vale
    /// siempre: cuesta poco) y, si no hay, la más grande de las que no llegan (se estira); nil si solo hay imágenes
    /// demasiado grandes. Hasta la 0.36.1 se tomaba siempre la más grande, y
    /// al alejar desde el zoom máximo se encogían imágenes de 4096 px a miniatura: 268 Mpx de una vez, un parón de 1,7 s en
    /// la pantalla Retina (VISOR.md §9, «Resultado de la 0.36.1 a ×2»). El lienzo por capas lo necesita igual: subir a la
    /// tarjeta gráfica una imagen de 47 MB para una página de 80 puntos. Sin estado, para probarlo.
    static func mejorQueCabe(_ escalas: [Int], necesaria: Int, pequena: Int = 0) -> Int? {
        let tope = max(necesaria * encogerMaximo, pequena)
        if let e = escalas.filter({ $0 >= necesaria && $0 <= tope }).min() { return e }
        return escalas.filter { $0 < necesaria }.max()
    }

    private func imagenPara(_ p: Int) -> CGImage? {
        guard let t = pestanaActual() else { return nil }
        if let k = claveMostrada(t, p) {
            cupo.usar(k)
            return cupo.valor(k)
        }
        return t.fotos[p]       // R3: mientras llega la página, la foto de cuando dejó de verse (se estira)
    }

    /// 0.28: la imagen de la miniatura de una página de la pestaña a la vista (su versión pequeña), si ya está en el cupo; se
    /// marca como mostrada. Sin ella, la miniatura se ve en blanco hasta que llega.
    private func imagenMiniatura(_ p: Int) -> CGImage? {
        guard let t = pestanaActual(), p >= 1, p <= t.paginas else { return nil }
        let k = claveMiniatura(t, p)
        guard let img = cupo.valor(k) else { return nil }
        cupo.usar(k)
        return img
    }

    /// 0.28: un clic en una miniatura lleva a su página, como `ir` (la marca la pone `movido` al llegar). Desde la 0.28.1, sin
    /// mover el panel: la miniatura pulsada ya está donde se mira (se centra al cambiar de página leyendo). Desde la 0.28.2,
    /// si se veía a medias, el panel se mueve lo justo para enseñarla entera.
    private func elegirMiniatura(_ p: Int) {
        guard let t = pestanaActual(), p >= 1, p <= t.paginas else { return }
        anotar("lectura miniaturas: ir a la página \(p) (doc=\(t.n))")
        irDesdeMiniatura = true
        vista.irA(y: t.disposicion.marco(p).minY - DisposicionPaginas.hueco / 2)
        irDesdeMiniatura = false
        miniaturas.mostrarEntera(p)
    }

    /// Lo que se ve y una pantalla arriba y otra abajo: protege lo visible (R1), dice al motor qué páginas deja abiertas (R5)
    /// y pide las imágenes que faltan, primero las visibles. Durante un pellizco (0.19.3), solo lo que se ve. Con la pestaña
    /// vaciada o reabriéndose (R3), nada: lo pide `reabierto`.
    private func pedirDibujos(conAdelanto: Bool = true) {
        guard let t = pestanaActual(), !vista.isHidden, vista.hayDocumento else { return }
        guard let documento = t.documento else {
            // R3: vaciada o reabriéndose: nada que pedir ni que proteger hasta que se reabra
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
        if conAdelanto {
            for p in t.disposicion.paginas(en: alrededor) where !visibles.contains(p) { adelanto.append(p) }
        }
        // 0.27: las pequeñas, también unas pantallas más allá, hacia donde se va (si no se sabe, una a cada lado)
        var lejos: [Int] = []
        if conAdelanto {
            let n = CGFloat(MesaLectura.pantallasLejos)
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
        }
        var protegidas = Set<ClaveImagen>()
        var queridas = Set<ClaveImagen>()
        // 0.27: con más zoom del que cabe en la página entera, los trozos de lo que se ve (no durante un pellizco)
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
        // 0.28: las miniaturas que se ven en el panel (protegidas, R1) y las de media altura del panel arriba y abajo
        var deMiniaturas: [ClaveImagen] = []
        if let zonaM = miniaturas.zonaVisible {
            let dm = miniaturas.lienzo.disposicion
            let vistas = dm.paginas(en: zonaM).filter { $0 <= t.paginas }
            var cerca: [Int] = []
            for p in dm.paginas(en: zonaM.insetBy(dx: 0, dy: -zonaM.height / 2)) where p <= t.paginas && !vistas.contains(p) {
                cerca.append(p)
            }
            for p in vistas { protegidas.insert(claveMiniatura(t, p)) }
            for p in vistas + cerca {
                let k = claveMiniatura(t, p)
                queridas.insert(k)
                deMiniaturas.append(k)
            }
        }
        // 0.26: primero las versiones pequeñas de las páginas sin nada; luego las buenas, las visibles antes
        let orden = MesaLectura.ordenDibujos(
            visibles: visibles, alrededor: adelanto, lejos: lejos, trozos: trozos, miniaturas: deMiniaturas,
            buena: { p in ClaveImagen(doc: t.n, pagina: p, escala: self.escalaPara(t, p)) },
            pequena: { p, k in self.clavePequena(t, p, buena: k) },
            falta: { k in self.cupo.valor(k) == nil || t.anticuadas.contains(k) },     // 0.49
            sinNada: { p in self.claveMostrada(t, p) == nil && t.fotos[p] == nil })     // 0.36.2: sin nada que se pueda pintar
        for k in orden { queridas.insert(k) }
        cupo.proteger(protegidas)
        deseadas.poner(queridas)
        let abiertas = Set(visibles)
        if abiertasPedidas == nil || abiertasPedidas?.doc != t.n || abiertasPedidas?.paginas != abiertas {
            abiertasPedidas = (doc: t.n, paginas: abiertas)
            MotorPDFium.compartido.en { documento.mantenerAbiertas(abiertas) }
        }
        cola.poner(orden)
        despachar()
    }

    /// Pide al motor lo siguiente de la cola, hasta tener `enVueloMaximo` imágenes en camino (0.26) y, desde la 0.30, como
    /// mucho `buenasEnVueloMaximo` que no sean pequeñas (`siguienteParaPedir`). Solo las de la pestaña actual con su
    /// documento abierto: las demás sobran.
    private func despachar() {
        guard let t = pestanaActual(), let documento = t.documento else { return }
        let sobra: (ClaveImagen) -> Bool = { k in
            k.doc != t.n || (self.cupo.valor(k) != nil && !t.anticuadas.contains(k)) || self.enCamino[k] != nil
                || self.enDisco[k] != nil
        }
        // 0.32: las pequeñas que ya están en disco no esperan al motor: se leen de allí, aparte y sin hueco que esperar (0.49:
        // salvo las de páginas con marcas sin guardar, que en disco están como en el fichero)
        if let libro = t.libro, !libro.pequenas.isEmpty {
            while let k = cola.siguiente(sobra: sobra, vale: { k in
                k.trozo == 0 && libro.pequenas.contains(k.pagina) && !t.paginasConCambios.contains(k.pagina)
                    && self.esVersionPequena(k)
            }) {
                leerDelDisco(k, libro, t.generacion, version: t.versionMarcas[k.pagina] ?? 0)
            }
        }
        while let k = MesaLectura.siguienteParaPedir(&cola, enCamino: Array(enCamino.keys), sobra: sobra,
                                                     esPequena: { k in self.esVersionPequena(k) }) {
            encolar(k, documento, t.generacion, version: t.versionMarcas[k.pagina] ?? 0)
        }
        seguirPreparando()      // 0.32: si no queda nada que dibujar, un paso de la preparación
    }

    /// 0.30: lo siguiente que se pide al motor de `cola`, con `enCamino` ya pedidas: nada si ya van `enVueloMaximo`; si ya va
    /// `buenasEnVueloMaximo` que no son pequeñas, solo una pequeña (las buenas y los trozos que se saltan siguen en la cola,
    /// en su orden). Así una pequeña nueva, al bajar deprisa, espera como mucho a la buena que se está dibujando. Sin estado,
    /// para probarlo.
    static func siguienteParaPedir(_ cola: inout ColaDibujos, enCamino: [ClaveImagen], sobra: (ClaveImagen) -> Bool,
                                   esPequena: (ClaveImagen) -> Bool) -> ClaveImagen? {
        guard enCamino.count < enVueloMaximo else { return nil }
        let buenas = enCamino.filter { !esPequena($0) }.count
        if buenas >= buenasEnVueloMaximo {
            return cola.siguiente(sobra: sobra, vale: esPequena)
        }
        return cola.siguiente(sobra: sobra)
    }

    /// 0.30: si una clave es la versión pequeña de su página (también su miniatura), de cualquier pestaña abierta
    private func esVersionPequena(_ k: ClaveImagen) -> Bool {
        guard k.trozo == 0, let t = pestanas[k.doc], k.pagina >= 1, k.pagina <= t.paginas else { return false }
        return k.escala == escalaPequenaDe(t, k.pagina)
    }

    /// Pide al motor la imagen de una página; después mira si toca reciclar (R2). `generacion`: la de la pestaña al pedirla
    /// (R3: si se vacía o se reabre antes de que llegue, no se usa); `version`, desde la 0.49, la de las marcas de su página
    /// (si cambian antes de que llegue, tampoco)
    private func encolar(_ k: ClaveImagen, _ d: DocumentoPDFium, _ generacion: Int, version: Int) {
        enCamino[k] = generacion
        let queridas = deseadas
        let umbral = MesaLectura.umbralReciclado
        // 0.43.2: con el lienzo por capas, las buenas y los trozos, en IOSurface (la capa la enseña sin copiarla); las
        // versiones pequeñas no (cuestan poco de enseñar y van también al disco y a las miniaturas)
        let enSuperficie = vista.lienzo is LienzoCapas && !esVersionPequena(k)
        MotorPDFium.compartido.en { [weak self] in
            var imagen: CGImage? = nil
            var fallo: String? = nil
            if queridas.contiene(k) {
                let escala = Double(k.escala) / 1000
                let hecha = k.trozo > 0 ? d.imagen(pagina: k.pagina, escala: escala, trozo: k.trozo, enSuperficie: enSuperficie)
                                        : d.imagen(pagina: k.pagina, escala: escala, enSuperficie: enSuperficie)
                switch hecha {
                case .success(let img): imagen = img
                case .failure(let f): fallo = f.description
                }
            }
            var antes: Double? = nil
            if d.paginasLeidas >= umbral { antes = Medidas.memoriaMB() }
            let reciclado = d.reciclarSiToca(umbral: umbral)
            var despues: Double? = nil
            if reciclado?.hecho == true { despues = Medidas.memoriaMB() }
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.medirNuestro { self.llego(k, generacion, imagen, fallo, version: version) }
                if let r = reciclado { self.anotarReciclado(k.doc, r, antes, despues) }
            }
        }
    }

    private func llego(_ k: ClaveImagen, _ generacion: Int, _ imagen: CGImage?, _ fallo: String?, delDisco: Bool = false,
                       version: Int) {
        if !delDisco, enCamino[k] == generacion { enCamino.removeValue(forKey: k) }
        defer { despachar() }       // 0.26: lo siguiente de la cola
        // R3: de una pestaña cerrada, vaciada o reabierta después de pedirla, no vale
        guard let t = pestanas[k.doc], t.generacion == generacion, t.documento != nil else { return }
        // 0.49: dibujada antes del último cambio de las marcas de su página: tampoco (la de antes se sigue viendo y se pide
        // otra vez)
        guard version == (t.versionMarcas[k.pagina] ?? 0) else {
            if actual == k.doc { pedirDibujos() }
            return
        }
        if let f = fallo {
            anotar("lectura dibujo doc=\(k.doc) página \(k.pagina): \(f)")
            return
        }
        guard let img = imagen else { return }      // ya no hacía falta
        // 0.28: la versión pequeña (también la miniatura) se queda aunque la página ya tenga otra imagen
        let pequena = escalaPequenaDe(t, k.pagina)
        let esPequena = k.trozo == 0 && k.escala == pequena
        dibujadas += 1
        if racha != nil {
            if esPequena { pequenasEnRacha += 1 } else if k.trozo > 0 { trozosEnRacha += 1 } else { buenasEnRacha += 1 }
            if delDisco { delDiscoEnRacha += 1 }
        }
        // 0.32: la pequeña que ha dibujado el motor, también al disco (0.49: no la de una página con marcas sin guardar)
        if esPequena, !delDisco, let libro = t.libro, !libro.pequenas.contains(k.pagina), !t.paginasConCambios.contains(k.pagina) {
            guardarPequena(img, libro, k.pagina)
        }
        cupo.poner(k, img, coste: img.bytesPerRow * img.height)
        t.anticuadas.remove(k)                      // 0.49: ya es la de ahora
        // 0.51: la página de una nota o un cuadro soltados, ya con ellos en su sitio: fuera la copia de encima
        if !esPequena, let h = movidaHasta, h.doc == k.doc, h.pagina == k.pagina { quitarVistaMovida() }
        if delDisco { delDiscoEnCupo.insert(k) } else { delDiscoEnCupo.remove(k) }     // 0.33 (de prueba)
        if !esPequena { vueltas.anotarLlegada() }
        // R1: llegada la imagen de esta escala, las de otras escalas de la misma página sobran, salvo la pequeña (0.28)
        for vieja in MesaLectura.sobranAlLlegar(k, cupo.claves(doc: k.doc, pagina: k.pagina), pequena: pequena) {
            cupo.quitar(vieja)
        }
        anotarRetenido()                            // 0.35–0.36: lo retenido fuera del cupo, para la racha
        t.fotos.removeValue(forKey: k.pagina)       // R3: con la página dibujada, su foto ya no hace falta
        cambios = true
        if actual == k.doc {
            // con su borde y el píxel que puede pasar el sitio encajado (Encaje.sitio)
            vista.lienzo.setNeedsDisplay(t.disposicion.marco(k.pagina).insetBy(dx: -3, dy: -3))
            if esPequena { miniaturas.repintar(k.pagina) }
        }
        comprobarVuelta(t)
    }

    private func movido() {
        guard let t = pestanaActual() else { return }
        if seleccion != nil { refrescarSeleccion() }    // 0.40: los recuadros de las páginas que entran en la zona
        if previaDe != nil { quitarPrevia() }           // 0.47: lo que se ve se ha movido bajo el ratón
        if enlaceEncima != nil { ponerEnlaceEncima(nil) }
        if anclaMenu != nil { colocarMenu() }           // 0.48: el menú sigue a lo suyo al desplazar y al hacer zoom
        // 0.27: hacia dónde se va, para pedir las pequeñas por delante
        let arriba = vista.zonaVisible.minY
        if let antes = ultimaArriba, abs(arriba - antes) > 0.5 { direccion = arriba > antes ? 1 : -1 }
        ultimaArriba = arriba
        let p = t.disposicion.actual(en: vista.zonaVisible)
        anotarRacha(doc: t.n, pagina: p > 0 ? p : t.pagina)
        if p > 0, p != t.pagina {
            t.pagina = p
            avisar(["tipo": "pagina", "doc": t.n, "pagina": p, "paginas": t.paginas])
            miniaturas.marcar(p, seguir: !irDesdeMiniatura)     // 0.28: el panel sigue a la página (0.28.1: en medio)
        }
        if pellizcando {
            pedirDuranteElPellizco()
        } else {
            pedirDibujos()
        }
    }

    /// Durante un pellizco (0.19.3): las páginas que se ven, al zoom de ese momento, como mucho una vez cada `pausaPellizco`.
    /// Cada cambio de zoom deja programada una petición si no la hay, así que también se pide una vez más cuando los dedos se
    /// quedan quietos sin soltar el trackpad. Hasta la 0.19.2 no se pedía nada hasta levantarlos, y mientras tanto se veía
    /// la imagen anterior estirada.
    private func pedirDuranteElPellizco() {
        guard pedidoPellizco == nil else { return }
        let trabajo = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.pedidoPellizco = nil
            guard self.pellizcando else { return }
            self.pedidasEnPellizco += 1
            self.medirNuestro { self.pedirDibujos(conAdelanto: false) }
        }
        pedidoPellizco = trabajo
        DispatchQueue.main.asyncAfter(deadline: .now() + MesaLectura.pausaPellizco, execute: trabajo)
    }

    /// Fluidez (0.25, de prueba): una racha de desplazamiento o de zoom, como la del visor de Apple
    /// (`MesaMac.anotarDesplazamiento`); a los 600 ms sin cambios, su línea en el registro. Si cambia la pestaña, la racha de la
    /// anterior se cierra antes.
    private func anotarRacha(doc n: Int, pagina: Int) {
        if racha != nil, rachaDoc != n { cerrarRacha() }
        let ms = Medidas.ahora()
        if racha == nil {
            racha = SesionDesplazamiento(ms: ms, pagina: pagina)
            rachaDoc = n
            pintadoEnRacha = []
            pellizcoEnRacha = false
            enBlancoEnRacha = 0
            pequenasEnRacha = 0
            buenasEnRacha = 0
            trozosEnRacha = 0
            delDiscoEnRacha = 0
            vigia.empezar(ahora: ms)
            vueltas.empezar()       // 0.33
            maxFueraEnRacha = 0     // 0.35
        } else {
            racha?.anotar(ms: ms, pagina: pagina)
        }
        if pellizcando { pellizcoEnRacha = true }
        zoomRacha = vista.zoom
        finRacha?.cancel()
        let fin = DispatchWorkItem { [weak self] in self?.cerrarRacha() }
        finRacha = fin
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(Int(SesionDesplazamiento.fin)), execute: fin)
    }

    private func cerrarRacha() {
        finRacha?.cancel()
        finRacha = nil
        vigia.parar()
        vueltas.activa = false     // 0.33
        guard let s = racha else { return }
        racha = nil
        anotar(MesaLectura.lineaRacha(doc: rachaDoc, s, atascos: vigia.resumen, pintado: pintadoEnRacha, enBlanco: enBlancoEnRacha,
                                      pequenas: pequenasEnRacha, buenas: buenasEnRacha, trozos: trozosEnRacha, zoom: zoomRacha,
                                      pellizco: pellizcoEnRacha, delDisco: delDiscoEnRacha,
                                      extra: [vueltas.resumen, vueltas.resumenLentas, lineaFueraDelCupo(), lineaRetenido()]))
        // 0.36: para la prueba fija
        alCerrarRacha?(ResumenRacha(atascos: vigia.atascos, parado: vigia.parado, peorAtasco: vigia.peor,
                                    vueltasLargas: vueltas.largas, paradoVueltas: vueltas.parado,
                                    peorVuelta: vueltas.peor?.total ?? 0, enBlanco: enBlancoEnRacha,
                                    pequenas: pequenasEnRacha, buenas: buenasEnRacha, trozos: trozosEnRacha,
                                    retenidoMax: maxFueraEnRacha, pellizco: pellizcoEnRacha,
                                    lentas: vueltas.lentas, lentasAtender: vueltas.partesLentas.atender,
                                    lentasNuestro: vueltas.partesLentas.nuestro, lentasDibujo: vueltas.partesLentas.dibujo,
                                    lentasCA: vueltas.partesLentas.coreAnimation,
                                    lentasOtras: vueltas.partesLentas.antesCA + vueltas.partesLentas.despues))
        pintadoEnRacha = []
        seguirPreparando()      // 0.32: quieto otra vez
    }

    /// Cada pintado del lienzo (0.25, de prueba): si hay racha, cuenta para su línea
    private func pintado(_ ms: Double) {
        if racha != nil { pintadoEnRacha.append(ms) }
        vueltas.anotarDibujo(ms)        // 0.33
    }

    /// Cada página pintada sin imagen (0.26, de prueba): si hay racha, cuenta para su línea
    private func pintadoEnBlanco() {
        if racha != nil { enBlancoEnRacha += 1 }
    }

    /// La línea de una racha del visor propio (0.25): la del visor de Apple (`SesionDesplazamiento.resumen` y los atascos,
    /// `VigiaAtascos.resumen`), lo que tardó en pintarse el lienzo, el zoom al acabar y si hubo pellizco; desde la 0.26,
    /// también las páginas pintadas en blanco y las imágenes pequeñas y buenas que llegaron; desde la 0.27, también los
    /// trozos; desde la 0.32, de las pequeñas, cuántas llegaron del disco (si alguna); desde la 0.33, al final, `extra` (las
    /// vueltas largas y las imágenes vivas fuera del cupo; el lienzo preparado de la 0.33 se quitó en la 0.34: salía vacío)
    static func lineaRacha(doc n: Int, _ s: SesionDesplazamiento, atascos: String, pintado: [Double], enBlanco: Int,
                           pequenas: Int, buenas: Int, trozos: Int, zoom: CGFloat, pellizco: Bool, delDisco: Int = 0,
                           extra: [String] = []) -> String {
        var linea = "medida desplazar doc=\(n) (visor propio): \(s.resumen); \(atascos)"
        linea += "; pintar el lienzo \(Medidas.resumen(pintado)); páginas pintadas en blanco \(enBlanco)"
        linea += "; imágenes llegadas: pequeñas \(pequenas)" + (delDisco > 0 ? " (del disco \(delDisco))" : "")
        linea += ", buenas \(buenas), trozos \(trozos)"
        linea += String(format: "; zoom %.2f", Double(zoom))
        if pellizco { linea += "; con pellizco" }
        for e in extra where !e.isEmpty { linea += "; " + e }
        return linea
    }

    /// 0.33 (de prueba): lo nuestro en el hilo principal (llegadas, movimiento, pellizco), para la vuelta en que ocurre
    private func medirNuestro(_ trabajo: () -> Void) {
        let t0 = Medidas.ahora()
        trabajo()
        vueltas.anotarNuestro(Medidas.ahora() - t0)
    }

    /// 0.33 (de prueba): una vuelta larga del hilo principal durante la racha, con su línea (como mucho
    /// VigiaVueltas.maximoLineas por racha)
    private func vueltaLarga(_ v: VigiaVueltas.Vuelta) {
        guard vueltas.tocaLinea() else { return }
        anotar(VigiaVueltas.linea(doc: rachaDoc, v, pellizco: pellizcando || pellizcoEnRacha, zoom: vista.zoom))
    }

    /// 0.33 (de prueba): las imágenes del motor vivas que no están en el cupo (las retiene otro, sobre todo la vista, o van
    /// de camino): las vivas menos las del motor que hay en el cupo (las del disco no son del motor)
    private func lineaFueraDelCupo() -> String {
        delDiscoEnCupo = delDiscoEnCupo.filter { cupo.valor($0) != nil }
        let f = fueraDelCupo()
        return "imágenes del motor vivas fuera del cupo \(f.cuantas) (" + String(format: "%.0f", Double(f.bytes) / 1_048_576) + " MB)"
    }

    /// 0.33–0.35: las imágenes del motor vivas que no están en el cupo, en número y bytes: las vivas menos las del motor que
    /// hay en el cupo (las del disco no son del motor: `delDiscoEnCupo`; una clave vieja ahí no estorba, porque solo cuentan
    /// las que están en el cupo). Son las que retiene la vista y las que van de camino.
    private func fueraDelCupo() -> (cuantas: Int, bytes: Int) {
        let vivas = ImagenesVivas.ahora()
        let enCupo = cupo.suma { !self.delDiscoEnCupo.contains($0) }
        return (max(0, vivas.cuantas - enCupo.cuantas), max(0, vivas.bytes - enCupo.bytes))
    }

    /// 0.35–0.36 (de prueba): lo más que hubo retenido fuera del cupo en la racha (se mira al llegar cada imagen)
    private func anotarRetenido() {
        guard racha != nil else { return }
        maxFueraEnRacha = max(maxFueraEnRacha, fueraDelCupo().bytes)
    }

    /// 0.35 (de prueba): para la línea de la racha, lo más que hubo retenido fuera del cupo
    private func lineaRetenido() -> String {
        return "retenido fuera del cupo, como mucho " + String(format: "%.0f", Double(maxFueraEnRacha) / 1_048_576) + " MB"
    }

    private func zoomAcabado() {
        pellizcando = false
        pedidoPellizco?.cancel()
        pedidoPellizco = nil
        vista.irA(y: vista.zonaVisible.minY)     // 0.19.1: lo desplazado, otra vez en píxeles enteros con el zoom nuevo
        vista.lienzo.needsDisplay = true
        pedirDibujos()
    }

    private func guardarPosicion() {
        guard let t = pestanaActual() else { return }
        let zona = vista.zonaVisible
        t.posicion = t.disposicion.posicion(arriba: zona.minY + DisposicionPaginas.hueco / 2)
        if zona.width > 0 { t.centroX = zona.midX }     // 0.23.1: también a lo ancho (con la vista sin tamaño, no)
        t.zoom = vista.zoom
    }

    // MARK: - Enlaces (0.47; VISOR.md §7, «Enlaces (0.47)»)

    /// Los enlaces de una página y su geometría, del motor, si aún no están (para el ratón: el cursor, el rótulo, la vista previa
    /// y el clic)
    private func pedirEnlaces(_ t: Pestana, _ p: Int) {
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
                    if self.enlacesPaginas.count >= MesaLectura.paginasConEnlaces { self.enlacesPaginas = [:] }
                    self.enlacesPaginas[k] = (generacion: generacion, geometria: g, enlaces: enlaces)
                    if let c = self.clicPendiente, c.doc == k.doc, c.pagina == p, c.generacion == generacion {
                        self.clicPendiente = nil
                        if Medidas.ahora() - c.t0 < 1000, self.arrastre == nil, self.actual == c.doc {
                            if let x = self.enlaceEn(t, p, c.punto), Enlaces.seSigue(x.enlace, comando: c.comando) {
                                self.seguir(x, t, comando: c.comando)
                            } else {
                                self.clicSinEnlace(t, pagina: p, enPagina: c.punto)     // 0.48
                            }
                        }
                    }
                    if self.arrastre == nil, self.ratonEnVentana != nil, self.actual == k.doc { _ = self.sobreDocumento(nil) }
                case (.failure(let fallo), _), (_, .failure(let fallo)):
                    self.enlacesFallidos[k] = generacion
                    if let c = self.clicPendiente, c.doc == k.doc, c.pagina == p {
                        self.clicPendiente = nil
                        if let t = self.pestanas[k.doc], self.arrastre == nil, self.actual == c.doc {
                            self.clicSinEnlace(t, pagina: p, enPagina: c.punto)     // 0.48
                        }
                    }
                    self.anotar("lectura enlaces doc=\(k.doc) página \(p): \(fallo)")
                }
            }
        }
    }

    /// El enlace de la página `p` bajo un punto de la página vista (en puntos, desde su esquina de arriba a la izquierda); nil
    /// si no hay o si sus enlaces aún no han llegado
    private func enlaceEn(_ t: Pestana, _ p: Int, _ enPagina: CGPoint) -> EnlaceEn? {
        guard let ep = enlacesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: p)], ep.generacion == t.generacion,
              let e = Enlaces.enPunto(ep.geometria.aPDF(enPagina), enlaces: ep.enlaces) else { return nil }
        return EnlaceEn(doc: t.n, generacion: t.generacion, pagina: p, enlace: e)
    }

    /// El monitor del ratón sin pulsar (y de ⌘): el cursor, el rótulo y la vista previa (sobreDocumento)
    private func instalarMonitorRaton() {
        guard monitorRaton == nil else { return }
        monitorRaton = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .cursorUpdate, .flagsChanged]) { [weak self] e in
            guard let self = self else { return e }
            return self.movimientoRaton(e)
        }
    }

    private func movimientoRaton(_ e: NSEvent) -> NSEvent? {
        if e.type == .flagsChanged {
            let antes = comandoPulsado
            comandoPulsado = e.modifierFlags.contains(.command)
            if antes != comandoPulsado, arrastre == nil, arrastreMarca == nil, ratonEnVentana != nil { _ = sobreDocumento(nil) }
            return e
        }
        guard let w = vista.window, e.window === w else { return e }
        comandoPulsado = e.modifierFlags.contains(.command)
        ratonEnVentana = e.locationInWindow
        return sobreDocumento(e)
    }

    /// Qué hay bajo el ratón sin pulsar. Fuera de la vista, nada (el movimiento sigue su camino); sobre el rótulo, el botón o la
    /// vista previa y fuera de las páginas, la flecha y sigue su camino; sobre una página, el cursor (la mano solo con ⌘ sobre un
    /// enlace que se sigue, como pidió el usuario el 18/12/2026; la barra sobre el texto; si no, la flecha), el rótulo del
    /// enlace y, en los internos, la vista previa al rato. `e` nil: se vuelve a mirar sin moverse el ratón (⌘, o han llegado
    /// los enlaces o las letras de la página)
    fileprivate func sobreDocumento(_ e: NSEvent?) -> NSEvent? {
        // 0.48: sobre la paleta o el menú, la flecha (en el asa de la paleta, la mano abierta) y su botón de debajo
        // iluminado, calculado aquí con cada movimiento, como MesaMac (botonEn): los movimientos sobre el documento no siguen su
        // camino y un botón podría no enterarse de que el ratón se ha ido
        if let k = controles {
            var sobre = false
            if let pv = ratonEnVentana, !vista.isHidden, !debajo {
                let enCapa = capaControles.convert(pv, from: nil)
                sobre = (!k.paleta.isHidden && k.paleta.frame.contains(enCapa)) || (!k.menu.isHidden && k.menu.frame.contains(enCapa))
                    || (!k.tarjeta.isHidden && k.tarjeta.frame.contains(enCapa))     // 0.53: y la tarjeta del recorte
                k.ratonEncima(sobre ? enCapa : nil, en: capaControles)
                if sobre { return dejarRaton(e, k.sobreAsa(enCapa, en: capaControles) ? .openHand : .arrow) }
            } else {
                k.ratonEncima(nil, en: capaControles)
            }
        }
        guard let pv = ratonEnVentana, !vista.isHidden, !debajo, vista.hayDocumento, arrastre == nil, arrastreMarca == nil,
              let t = pestanaActual(), t.documento != nil else {
            return dejarRaton(e, nil)
        }
        let enVista = vista.convert(pv, from: nil)
        guard vista.bounds.contains(enVista) else { return dejarRaton(e, nil) }
        // el botón Volver es suyo (el rótulo y la vista previa los atraviesa el ratón); sobre las barras de desplazamiento,
        // que se ensanchan al acercarse, la flecha y lo de siempre (como MesaMac.sobreBarras)
        if !botonVolver.isHidden && botonVolver.frame.contains(enVista) { return dejarRaton(e, nil) }
        for barra in [vista.desplazamiento.verticalScroller, vista.desplazamiento.horizontalScroller] {
            if let b = barra, !b.isHidden, vista.convert(b.bounds, from: b).contains(enVista) { return dejarRaton(e, .arrow) }
        }
        let c = vista.lienzo.convert(pv, from: nil)
        guard let p = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos), t.disposicion.marco(p).contains(c) else {
            return dejarRaton(e, .arrow)
        }
        let m = t.disposicion.marco(p)
        let enPagina = CGPoint(x: c.x - m.minX, y: c.y - m.minY)
        let k = LetrasRecientes.Clave(doc: t.n, pagina: p)
        if enlacesPaginas[k]?.generacion != t.generacion { pedirEnlaces(t, p) }
        let x = enlaceEn(t, p, enPagina)
        ponerEnlaceEncima(x)
        if !rotuloEnlace.isHidden && rotuloEnlace.frame.insetBy(dx: -8, dy: -8).contains(enVista) { colocarAbajo() }
        let cursor: NSCursor
        // 0.51: sobre una nota o un cuadro de texto, su contorno fino y la mano abierta (en el asa del ancho de un cuadro, la
        // doble flecha; con la herramienta Texto, sobre un cuadro, la I: se escribe en él); con la herramienta Texto, la I en
        // toda la página (MesaMac.cursorEn)
        let movible = movibleEn(t, c)
        ponerSobre(movible.map { (doc: t.n, id: $0.marca.id) })
        if let mv = movible {
            cursor = herramientaActiva == "texto" && mv.marca.tipo == "texto" ? .iBeam : (mv.asa ? .resizeLeftRight : .openHand)
        } else if herramientaActiva == "texto" {
            cursor = .iBeam
        } else if herramientaActiva == "recortar" {
            cursor = .crosshair         // 0.53: con Recortar, la cruz en toda la página (MesaMac.cursorEn)
        } else if let x = x, comandoPulsado, Enlaces.seSigue(x.enlace, comando: true) {
            cursor = .pointingHand
        } else if let tp = letrasRecientes.letras(doc: t.n, pagina: p) {
            // 0.50.1: la I, con la insignia de la herramienta de la paleta si la lleva (Resaltador, Comentario, Agente). 0.51:
            // con el Comentario, fuera del texto, el bocadillo (un clic deja ahí una nota, como en MesaMac)
            if Seleccion.letraEn(tp.geometria.aPDF(enPagina), letras: tp.letras, tolerancia: 4) != nil {
                cursor = CursorHerramienta.cursor(herramienta: herramientaActiva, modo: herramientaModo, color: herramientaColor)
            } else {
                cursor = herramientaActiva == "comentario" ? CursorHerramienta.nota : .arrow
            }
        } else {
            if letrasFallidas[k] != t.generacion { pedirLetras(t, p) }
            cursor = herramientaActiva == "comentario" && letrasFallidas[k] == t.generacion ? CursorHerramienta.nota : .arrow
        }
        return retenerRaton(e, cursor)
    }

    /// El movimiento sigue su camino (con el cursor `c`, si se da): como MesaMac.dejarPasar
    private func dejarRaton(_ e: NSEvent?, _ c: NSCursor?) -> NSEvent? {
        ponerEnlaceEncima(nil)
        if arrastreMarca == nil { ponerSobre(nil) }     // 0.51
        if e != nil { c?.set() }
        ratonRetenido = false
        cursorPuesto = nil
        return e
    }

    /// El movimiento no sigue su camino, salvo el primero, que se le da a la página web para que se entere de que el ratón ya no
    /// está sobre sus botones; su flecha llega un momento después, así que el cursor bueno se vuelve a poner (MesaMac.retener)
    private func retenerRaton(_ e: NSEvent?, _ c: NSCursor) -> NSEvent? {
        c.set()
        cursorPuesto = c
        guard let e = e else { return nil }
        if ratonRetenido || e.type != .mouseMoved {
            ratonRetenido = true
            return nil
        }
        ratonRetenido = true
        web?.mouseMoved(with: e)
        for espera in [0.06, 0.25] {
            DispatchQueue.main.asyncAfter(deadline: .now() + espera) { [weak self] in
                guard let self = self, self.ratonRetenido, let c = self.cursorPuesto else { return }
                c.set()
            }
        }
        return nil
    }

    /// El enlace que tiene el ratón encima: su rótulo abajo a la izquierda y, si es interno, su vista previa al rato
    private func ponerEnlaceEncima(_ x: EnlaceEn?) {
        guard x != enlaceEncima else { return }
        enlaceEncima = x
        previaPedida?.cancel()
        previaPedida = nil
        if previaDe != nil && previaDe != x { quitarPrevia() }
        guard let x = x, let rotulo = Enlaces.rotulo(x.enlace) else {
            rotuloEnlace.isHidden = true
            return
        }
        rotuloEnlace.poner(rotulo, anchoMaximo: vista.bounds.width - 40 - (botonVolver.isHidden ? 0 : botonVolver.frame.width + 8))
        rotuloEnlace.isHidden = false
        colocarAbajo()
        guard Enlaces.interno(x.enlace), previaDe != x else { return }
        let trabajo = DispatchWorkItem { [weak self] in self?.pedirPrevia(x) }
        previaPedida = trabajo
        DispatchQueue.main.asyncAfter(deadline: .now() + MesaLectura.esperaPrevia, execute: trabajo)
    }

    /// Abajo a la izquierda: el botón Volver y, a su derecha (o en su sitio, si no está), el rótulo; si así el rótulo quedaría
    /// bajo el ratón, abajo a la derecha (como la burbuja de Chrome)
    private func colocarAbajo() {
        let margen: CGFloat = 12
        botonVolver.setFrameOrigin(NSPoint(x: margen, y: margen))
        var o = NSPoint(x: margen, y: margen)
        if !botonVolver.isHidden {
            o = NSPoint(x: botonVolver.frame.maxX + 8, y: max(margen, botonVolver.frame.midY - rotuloEnlace.frame.height / 2))
        }
        if let pv = ratonEnVentana {
            let raton = vista.convert(pv, from: nil)
            if NSRect(origin: o, size: rotuloEnlace.frame.size).insetBy(dx: -8, dy: -8).contains(raton) {
                o.x = max(margen, vista.bounds.maxX - margen - rotuloEnlace.frame.width)
            }
        }
        rotuloEnlace.setFrameOrigin(o)
    }

    /// Sigue un enlace: a otra página del documento, guardando de dónde se sale (para volver); a una web o un fichero, con el
    /// Mac (como MesaMac: el navegador, o el programa de ese fichero)
    private func seguir(_ x: EnlaceEn, _ t: Pestana, comando: Bool) {
        let como = comando ? "⌘+clic" : "clic"
        switch x.enlace.accion {
        case .pagina(let destino):
            t.historial.saltar(desde: sitioActual(t))
            quitarPrevia()
            irADestino(destino, t)
            ponerBotonVolver(t)
            let altura = destino.y.map { String(format: " (y %.0f)", Double($0)) } ?? ""
            anotar("lectura enlace doc=\(t.n): de la página \(x.pagina) a la \(destino.pagina)\(altura); \(como); "
                   + "\(t.historial.atras.count) para volver")
        case .uri(let u):
            guard let url = Enlaces.url(u) else {
                anotar("lectura enlace doc=\(t.n): dirección que no se entiende (\(Enlaces.sitio(u)))")
                return
            }
            NSWorkspace.shared.open(url)
            anotar("lectura enlace doc=\(t.n): \(Enlaces.sitio(u)), con el Mac; \(como)")
        case .otra:
            break
        }
    }

    /// Al destino de un enlace interno: con la geometría de su página (si no está, se pide al motor antes de ir), su sitio,
    /// arriba y con `margenSalto` puntos de la pantalla por encima, y con el zoom que haya; sin sitio, al principio de la página
    private func irADestino(_ destino: DestinoPDF, _ t: Pestana) {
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

    private func colocarEnDestino(_ destino: DestinoPDF, _ g: GeometriaPagina?, _ t: Pestana) {
        guard actual == t.n else { return }
        let m = t.disposicion.marco(min(max(1, destino.pagina), max(1, t.paginas)))
        let z = max(VistaLectura.zoomMinimo, vista.zoom)
        let sinSitio = g == nil || (destino.x == nil && destino.y == nil)
        let arriba = sinSitio ? m.minY - DisposicionPaginas.hueco / 2
                              : Enlaces.altura(de: destino, geometria: g, marco: m) - MesaLectura.margenSalto / z
        // a lo ancho, solo si el sitio queda fuera de lo que se ve (con zoom)
        var centro: CGFloat? = nil
        let zona = vista.zonaVisible
        if let xl = Enlaces.izquierda(de: destino, geometria: g, marco: m), xl < zona.minX || xl > zona.maxX - 40 / z {
            centro = xl - MesaLectura.margenSalto / z + zona.width / 2
        }
        vista.irA(y: arriba, centroX: centro)
    }

    /// Dónde se está ahora en la pestaña (para volver a ello)
    private func sitioActual(_ t: Pestana) -> SitioLectura {
        let zona = vista.zonaVisible
        let pos = t.disposicion.posicion(arriba: zona.minY + DisposicionPaginas.hueco / 2)
        let vistaP = t.disposicion.actual(en: zona)
        return SitioLectura(pagina: pos.pagina, fraccion: pos.fraccion, centroX: zona.width > 0 ? zona.midX : nil,
                            paginaVista: vistaP > 0 ? vistaP : pos.pagina)
    }

    /// Volver o ir adelante en los saltos de la pestaña; false si no hay adónde
    @discardableResult
    private func irEnHistorial(_ t: Pestana, adelante: Bool, como: String) -> Bool {
        let ahora = sitioActual(t)
        guard let s = adelante ? t.historial.avanzar(desde: ahora) : t.historial.volver(desde: ahora) else { return false }
        quitarPrevia()
        ponerEnlaceEncima(nil)
        vista.irA(y: t.disposicion.altura(de: (pagina: s.pagina, fraccion: s.fraccion)) - DisposicionPaginas.hueco / 2,
                  centroX: s.centroX)
        ponerBotonVolver(t)
        anotar("lectura \(adelante ? "adelante" : "volver") doc=\(t.n): a la página \(s.paginaVista) (\(como)); quedan "
               + "\(t.historial.atras.count) para volver y \(t.historial.adelante.count) para ir adelante")
        return true
    }

    /// El botón «Volver a la página N» de la pestaña a la vista: mientras tenga adónde volver
    private func ponerBotonVolver(_ t: Pestana?) {
        if let t = t, actual == t.n, let s = t.historial.atras.last {
            botonVolver.poner(pagina: s.paginaVista)
            botonVolver.isHidden = false
        } else {
            botonVolver.isHidden = true
        }
        colocarAbajo()
    }

    /// La vista previa de un enlace interno: la franja de su destino, dibujada por el motor al zoom de lo que se ve (como mucho
    /// `anchoPrevia` puntos de ancho), debajo del enlace o, si no cabe, encima
    private func pedirPrevia(_ x: EnlaceEn) {
        previaPedida = nil
        guard x == enlaceEncima, previaDe != x, let t = pestanas[x.doc], t.generacion == x.generacion, actual == t.n,
              let d = t.documento, case .pagina(let destino) = x.enlace.accion else { return }
        previaDe = x
        let p = min(max(1, destino.pagina), max(1, t.paginas))
        let ancho = max(1, t.disposicion.marco(p).width)
        let zoomPrevia = min(vista.zoom, MesaLectura.anchoPrevia / ancho)
        let pantalla = max(1, vista.window?.backingScaleFactor ?? 2)
        let escala = Double(zoomPrevia * pantalla)
        MotorPDFium.compartido.en { [weak self] in
            let leida = d.geometria(pagina: p)
            let franja: CGRect
            let img: Result<CGImage, FalloMotor>
            switch leida {
            case .success(let g):
                franja = Enlaces.franjaPrevia(de: destino, geometria: g)
                img = d.recorte(pagina: p, escala: escala, zona: franja)
            case .failure(let fallo):
                franja = .zero
                img = .failure(fallo)
            }
            DispatchQueue.main.async {
                guard let self = self, self.previaDe == x else { return }
                switch img {
                case .success(let imagen):
                    guard self.enlaceEncima == x else {
                        self.previaDe = nil
                        return
                    }
                    // del tamaño de la imagen, píxel a píxel (I12: el recorte redondea sus píxeles)
                    self.ponerPrevia(imagen, NSSize(width: CGFloat(imagen.width) / pantalla, height: CGFloat(imagen.height) / pantalla), x)
                case .failure(let fallo):
                    self.previaDe = nil
                    self.anotar("lectura vista previa doc=\(x.doc) página \(p): \(fallo)")
                }
            }
        }
    }

    private func ponerPrevia(_ img: CGImage, _ tamano: NSSize, _ x: EnlaceEn) {
        guard let t = pestanas[x.doc], let ep = enlacesPaginas[LetrasRecientes.Clave(doc: x.doc, pagina: x.pagina)] else { return }
        let m = t.disposicion.marco(x.pagina)
        let r = ep.geometria.aVista(x.enlace.caja).offsetBy(dx: m.minX, dy: m.minY)
        let junto = vista.convert(r, from: vista.lienzo)
        let b = vista.bounds
        var o = NSPoint(x: junto.minX, y: junto.minY - 6 - tamano.height)
        if o.y < 8 { o.y = junto.maxY + 6 }
        o.y = min(max(8, o.y), max(8, b.maxY - tamano.height - 8))
        o.x = min(max(8, o.x), max(8, b.maxX - tamano.width - 8))
        let marco = vista.backingAlignedRect(NSRect(origin: o, size: tamano), options: .alignAllEdgesNearest)
        vistaPrevia.frame = marco
        vistaPrevia.poner(img, tamano: marco.size)
        vistaPrevia.isHidden = false
        if case .pagina(let destino) = x.enlace.accion {
            anotar("lectura vista previa doc=\(x.doc): de la página \(x.pagina) a la \(destino.pagina), "
                   + "\(Int(tamano.width))×\(Int(tamano.height)) puntos")
        }
    }

    private func quitarPrevia() {
        previaPedida?.cancel()
        previaPedida = nil
        previaDe = nil
        if !vistaPrevia.isHidden || vistaPrevia.tieneImagen { vistaPrevia.quitar() }
    }

    // MARK: - Marcas (0.48, F4; VISOR.md §7b)

    /// Empieza a leer las marcas de una pestaña: LectorMarcas por tandas (MotorPDFium.leerMarcas), cada una en la cola del
    /// motor y la siguiente al volver al hilo principal, para que lo que se dibuja no espere detrás
    private func empezarMarcas(_ t: Pestana) {
        t.lecturaMarcas += 1
        seguirMarcas(n: t.n, url: t.url, lectura: t.lecturaMarcas, desde: 1, sueltas: [], geometrias: [:], t0: Medidas.ahora(),
                     msMotor: 0)
    }

    private func seguirMarcas(n: Int, url: URL, lectura: Int, desde: Int, sueltas: [MarcaPDF], geometrias: [Int: GeometriaPagina],
                              t0: Double, msMotor: Double) {
        // la tanda siguiente, con el motor libre de lo que se ve: si hay imágenes en camino, desplazando o pellizcando,
        // espera un poco (como la preparación en los ratos libres, 0.32)
        if desde > 1 && (!enCamino.isEmpty || racha != nil || pellizcando) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                guard let self = self, let t = self.pestanas[n], t.lecturaMarcas == lectura else { return }
                self.seguirMarcas(n: n, url: url, lectura: lectura, desde: desde, sueltas: sueltas, geometrias: geometrias,
                                  t0: t0, msMotor: msMotor)
            }
            return
        }
        let hasta = desde + MesaLectura.paginasPorTandaMarcas - 1
        MotorPDFium.compartido.en { [weak self] in
            let a = Medidas.ahora()
            let r = MotorPDFium.compartido.leerMarcas(url: url, desde: desde, hasta: hasta)
            let ms = Medidas.ahora() - a
            DispatchQueue.main.async {
                guard let self = self, let t = self.pestanas[n], t.lecturaMarcas == lectura else { return }
                switch r {
                case .failure(let f):
                    self.anotar("lectura marcas doc=\(n): no se han podido leer (\(f)); \(Medidas.ms(Medidas.ahora() - t0))")
                    self.acabarRecargaSinMarcas(t)      // 0.54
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

    /// Las marcas de la pestaña, leídas: a la página (el aviso «marcas», con lo mismo que MesaMac.marcasLeidas) y al registro,
    /// solo cuántas de cada tipo (nunca su texto)
    private func marcasLeidas(_ t: Pestana, _ lista: [MarcaPDF], _ geometrias: [Int: GeometriaPagina], paginas: Int, ms: Double,
                              msMotor: Double) {
        let recarga = fusionarRecarga(t, lista)         // 0.54: tras recargar, antes de poner el diario encima
        t.marcasDelFichero = lista
        t.deFichero = Set(lista.map { $0.id })
        t.marcas = Marcas.aplicar(t.diario, a: lista)       // 0.49: con lo que ya se haya cambiado
        t.marcasPorPagina = Marcas.porPagina(t.marcas)
        t.geometriasMarcas.merge(geometrias) { viejo, _ in viejo }
        t.marcasListas = true
        var cuentas: [String: Int] = [:]
        for m in lista { cuentas[m.tipo, default: 0] += 1 }
        let tipos = cuentas.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
        var linea = "lectura marcas doc=\(t.n): \(lista.count)" + (tipos.isEmpty ? "" : " (\(tipos))")
        linea += " en \(t.marcasPorPagina.count) de \(paginas) páginas; \(Medidas.ms(ms)) (motor \(Medidas.ms(msMotor)))"
        anotar(linea)
        guard let r = recarga else {
            avisar(["tipo": "marcas", "doc": t.n, "marcas": lista.map { Marcas.diccionario($0) }])
            if actual == t.n { vista.lienzo.adornosCambiados(nil) }
            return
        }
        // 0.54: recargada: la página cambia sus marcas por las de ahora, salvo las que siguen sin guardar (recarga), y lo dice
        anotar("lectura recargada doc=\(t.n): marcas del fichero \(r.antes.marcas) → \(lista.count); sin guardar "
               + "\(t.diario.cambios.count) (choques \(r.fusion.choques), perdidas \(r.fusion.perdidas))")
        avisar(["tipo": "marcas", "doc": t.n, "marcas": lista.map { Marcas.diccionario($0) }, "recarga": true,
                "soloComentario": r.fusion.soloComentario])
        avisarRecargado(t, paginasAntes: r.antes.paginas, choques: r.fusion.choques, perdidas: r.fusion.perdidas)
        if actual == t.n {
            vista.lienzo.adornosCambiados(nil)
            colocarMenu()
        }
    }

    /// La geometría de una página, si se sabe sin preguntar al motor: la de sus marcas, sus letras o sus enlaces
    private func geometria(_ t: Pestana, _ p: Int) -> GeometriaPagina? {
        if let g = t.geometriasMarcas[p] { return g }
        if let tp = letrasRecientes.letras(doc: t.n, pagina: p) { return tp.geometria }
        if let ep = enlacesPaginas[LetrasRecientes.Clave(doc: t.n, pagina: p)], ep.generacion == t.generacion { return ep.geometria }
        return nil
    }

    /// Un recuadro del PDF de una página, en la capa de los controles (puntos desde la esquina de arriba a la izquierda del
    /// hueco: lo que la página web llama «pantalla»)
    private func enCapa(_ t: Pestana, _ l: LineaMarca) -> CGRect? {
        guard l.pagina >= 1, l.pagina <= t.paginas, let g = geometria(t, l.pagina) else { return nil }
        let m = t.disposicion.marco(l.pagina)
        let r = g.aVista(l.caja).offsetBy(dx: m.minX, dy: m.minY)
        return capaControles.convert(r, from: vista.lienzo)
    }

    /// {x, y, ancho, alto} para la página web
    static func recuadro(_ r: CGRect) -> [String: Any] {
        func d(_ v: CGFloat) -> Double {
            let x = Double(v)
            return x.isFinite ? (x * 100).rounded() / 100 : 0
        }
        return ["x": d(r.minX), "y": d(r.minY), "ancho": d(r.width), "alto": d(r.height)]
    }

    /// La marca bajo un punto del lienzo (la de más arriba; las escondidas no cuentan); nil si no hay o aún no se han leído
    private func marcaEn(_ t: Pestana, _ c: CGPoint) -> MarcaPDF? {
        guard t.marcasListas, let p = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos), t.disposicion.marco(p).contains(c),
              let indices = t.marcasPorPagina[p], let g = t.geometriasMarcas[p] else { return nil }
        let m = t.disposicion.marco(p)
        return Marcas.enPunto(t.marcas, indices: indices, pagina: p, g.aPDF(CGPoint(x: c.x - m.minX, y: c.y - m.minY)))
    }

    /// Un clic sin arrastrar que no sigue un enlace (punto en la página vista): la marca de debajo o, si no hay ninguna, que ya
    /// no hay nada seleccionado (MesaMac.clic)
    private func clicSinEnlace(_ t: Pestana, pagina p: Int, enPagina: CGPoint) {
        let m = t.disposicion.marco(p)
        let c = CGPoint(x: enPagina.x + m.minX, y: enPagina.y + m.minY)
        if let x = marcaEn(t, c) {
            contarMarca(x, t, en: c, doble: false)
            return
        }
        soltarElegida()
        // 0.51: con la herramienta Comentario, un clic fuera del texto deja una nota ahí (MesaMac.contarClicNota)
        if herramientaActiva == "comentario" && !hayLetra(t, p, enPagina) {
            contarClic("clicNota", t, pagina: p, enPagina: enPagina)
            return
        }
        avisar(["tipo": "seleccion", "doc": t.n, "vacia": true])
    }

    /// 0.51: si hay una letra bajo un punto de una página vista, con 4 puntos de margen (como el cursor); sin sus letras (aún
    /// no han llegado, o un escaneado sin texto), no
    private func hayLetra(_ t: Pestana, _ p: Int, _ enPagina: CGPoint) -> Bool {
        guard let tp = letrasRecientes.letras(doc: t.n, pagina: p) else { return false }
        return Seleccion.letraEn(tp.geometria.aPDF(enPagina), letras: tp.letras, tolerancia: 4) != nil
    }

    /// 0.51: un clic para escribir en la página (clicTexto, con la herramienta Texto) o para dejar una nota (clicNota, con la
    /// herramienta Comentario fuera del texto), como MesaMac.contarClicTexto y contarClicNota: dónde, en el espacio del PDF,
    /// el sitio en la capa (la «pantalla» de la página web) y, para escribir, el zoom
    private func contarClic(_ tipo: String, _ t: Pestana, pagina p: Int, enPagina: CGPoint) {
        conGeometria(t, p) { [weak self] t, g in
            guard let self = self, self.actual == t.n else { return }
            let q = g.aPDF(enPagina)
            guard q.x.isFinite, q.y.isFinite else { return }
            let m = t.disposicion.marco(p)
            let punto = self.capaControles.convert(CGPoint(x: enPagina.x + m.minX, y: enPagina.y + m.minY), from: self.vista.lienzo)
            var datos: [String: Any] = ["tipo": tipo, "doc": t.n, "pagina": p, "x": MesaLectura.redondo(q.x),
                                        "y": MesaLectura.redondo(q.y),
                                        "pantalla": ["x": Double(punto.x), "y": Double(punto.y), "ancho": 0.0, "alto": 0.0]]
            if tipo == "clicTexto" { datos["escala"] = Double(self.vista.zoom) }
            self.anotar("lectura \(tipo) doc=\(t.n) pág=\(p)")
            self.avisar(datos)
        }
    }

    /// Con dos decimales (como Marcas.caja)
    static func redondo(_ v: CGFloat) -> Double {
        let x = Double(v)
        return x.isFinite ? (x * 100).rounded() / 100 : 0
    }

    /// 0.51: lo que hay que hacer con la geometría de una página: ya, si se sabe; si no, en cuanto la dé el motor
    private func conGeometria(_ t: Pestana, _ p: Int, _ hacer: @escaping (Pestana, GeometriaPagina) -> Void) {
        if let g = geometria(t, p) {
            hacer(t, g)
            return
        }
        guard let d = t.documento else { return }
        let n = t.n
        let generacion = t.generacion
        MotorPDFium.compartido.en { [weak self] in
            let r = d.geometria(pagina: p)
            DispatchQueue.main.async {
                guard let self = self, let t = self.pestanas[n], t.generacion == generacion, case .success(let g) = r else { return }
                t.geometriasMarcas[p] = g
                hacer(t, g)
            }
        }
    }

    // MARK: - Notas y cuadros de texto como en una pizarra (0.51; VISOR.md §7b, «Notas y cuadros de texto (0.51)»)

    /// La nota o el cuadro de texto bajo un punto del lienzo (no los escondidos ni los que se están escribiendo) y si el punto
    /// está en el asa del ancho de un cuadro; antes que nada, el asa del cuadro elegido, que sobresale un poco de él
    private func movibleEn(_ t: Pestana, _ c: CGPoint) -> (marca: MarcaPDF, asa: Bool)? {
        if let e = elegida, e.doc == t.n, let m = t.marcas.first(where: { $0.id == e.id }), m.tipo == "texto", !m.oculta,
           !t.diario.ocultas.contains(m.id), sobreAsa(t, m, c) {
            return (m, true)
        }
        guard let m = marcaEn(t, c), m.tipo == "nota" || m.tipo == "texto", !t.diario.ocultas.contains(m.id) else { return nil }
        return (m, m.tipo == "texto" && sobreAsa(t, m, c))
    }

    /// Si un punto del lienzo está sobre el asa del ancho de un cuadro de texto (CajaTexto.sobreAsa, en puntos de la
    /// pantalla, como MesaMac.sobreAsa). Solo en las páginas sin girar: en las giradas, el ancho del cuadro no va a lo ancho
    /// de la pantalla
    private func sobreAsa(_ t: Pestana, _ m: MarcaPDF, _ c: CGPoint) -> Bool {
        guard m.tipo == "texto", let l = m.lineas.first, let g = geometria(t, l.pagina), g.giro == 0, let r = enCapa(t, l) else {
            return false
        }
        return CajaTexto.sobreAsa(r, capaControles.convert(c, from: vista.lienzo))
    }

    /// La nota o el cuadro que tiene el ratón encima (su contorno fino), o ninguno
    private func ponerSobre(_ s: (doc: Int, id: String)?) {
        if sobreMarca?.doc == s?.doc && sobreMarca?.id == s?.id { return }
        sobreMarca = s
        vista.lienzo.adornosCambiados(nil)
    }

    /// Pulsada una nota o un cuadro: elegida (su contorno) y lista para arrastrar. Un cuadro de otro programa se mueve ya
    /// como uno de la Mesa (sin fondo y con su ancho: al soltarlo, la página lo rehace así; MesaMac), con su texto medido
    private func empezarArrastreMarca(_ t: Pestana, _ m: MarcaPDF, en c: CGPoint, ancho: Bool, doble: Bool) {
        guard let l = m.lineas.first, let g = geometria(t, l.pagina) else { return }
        let marco = t.disposicion.marco(l.pagina)
        let q = g.aPDF(CGPoint(x: c.x - marco.minX, y: c.y - marco.minY))
        var caja = l.caja.standardized
        if m.tipo == "texto" {
            caja = CajaTexto.caja(m.texto, arriba: CGPoint(x: caja.minX, y: caja.maxY), ancho: caja.width >= 20 ? caja.width : nil,
                                  tam: CajaTexto.tamano(m.tamano), limites: g.caja)
        }
        ocultarMenu()
        ponerSobre(nil)
        arrastreMarca = ArrastreMarca(doc: t.n, generacion: t.generacion, marca: m, pagina: l.pagina, inicio: c, inicioPDF: q,
                                      original: caja, ancho: ancho, doble: doble, caja: caja)
        elegida = (doc: t.n, id: m.id)
        vista.lienzo.adornosCambiados(nil)
    }

    /// Arrastrando (MesaMac.arrastrar): pasados 3 puntos de la pantalla, la marca deja de pintarse en la página y la enseña
    /// vistaMovida, que va con el ratón (dentro de la página) o, por el asa, cambia el ancho del cuadro (el texto se recoloca
    /// al momento)
    private func moverMarca(_ c0: CGPoint) {
        guard var a = arrastreMarca, let t = pestanas[a.doc], t.generacion == a.generacion, actual == t.n,
              let g = geometria(t, a.pagina) else { return }
        if !a.empezado {
            let d = hypot(Double(c0.x - a.inicio.x), Double(c0.y - a.inicio.y)) * Double(vista.zoom)
            guard d >= Double(MesaLectura.umbralArrastre) else { return }
            a.empezado = true
            movidaHasta = nil
            t.diario.ocultar(a.marca.id, true)
            repintarMarcas(t, [a.pagina])
            vista.lienzo.adornosCambiados(nil)
        }
        let marco = t.disposicion.marco(a.pagina)
        let q = g.aPDF(CGPoint(x: c0.x - marco.minX, y: c0.y - marco.minY))
        if q.x.isFinite && q.y.isFinite {
            let dx = q.x - a.inicioPDF.x, dy = q.y - a.inicioPDF.y
            a.caja = a.ancho
                ? CajaTexto.ensanchada(a.marca.texto, original: a.original, dx: dx, tam: CajaTexto.tamano(a.marca.tamano), limites: g.caja)
                : CajaTexto.movida(a.original, dx: dx, dy: dy, limites: g.caja)
        }
        arrastreMarca = a
        (a.ancho ? NSCursor.resizeLeftRight : NSCursor.closedHand).set()
        ponerVistaMovida(t, a, geometria: g)
    }

    /// Al soltar (MesaMac.soltarArrastre): si se ha movido o ensanchado, queda en su sitio nuevo en el diario (se pinta otra vez
    /// en la página; vistaMovida sigue encima hasta que llega) y se le cuenta a la página (marcaMovida), que lo apunta para
    /// guardarlo; si no, era un clic: la marca pulsada (su menú, o con doble clic, abrirla)
    private func soltarMarca() {
        guard let a = arrastreMarca else { return }
        arrastreMarca = nil
        // reabierta o fuera de la vista mientras se arrastraba (otra pestaña con el teclado): se queda donde estaba, otra vez
        // pintada (el diario, y con él lo que no se pinta, sigue con la pestaña: I14)
        guard let t = pestanas[a.doc], t.generacion == a.generacion, actual == t.n else {
            if a.empezado, let t = pestanas[a.doc], t.diario.ocultas.contains(a.marca.id) {
                t.diario.ocultar(a.marca.id, false)
                repintarMarcas(t, [a.pagina])
            }
            quitarVistaMovida()
            return
        }
        guard a.empezado else {
            contarMarca(a.marca, t, en: a.inicio, doble: a.doble)
            return
        }
        var m = t.marcas.first { $0.id == a.marca.id } ?? a.marca
        m.lineas = [LineaMarca(pagina: a.pagina, caja: a.caja)]
        if m.tipo == "texto" {
            m.tamano = Double(CajaTexto.tamano(m.tamano))
            if !ColorMarca.esHex(m.color) { m.color = ColorMarca.tinta }
        }
        let anterior = t.marcas.first { $0.id == m.id }
        t.diario.ocultar(m.id, false)
        movidaHasta = (doc: t.n, pagina: a.pagina)
        cambiar(t, m.id, .dibujo(m), anterior: anterior, nueva: m)
        let n = t.n
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self = self, let h = self.movidaHasta, h.doc == n, h.pagina == a.pagina else { return }
            self.quitarVistaMovida()
        }
        NSCursor.openHand.set()
        anotar("lectura marca \(a.ancho ? "ensanchada" : "movida") doc=\(t.n) tipo=\(m.tipo)")
        avisar(["tipo": "marcaMovida", "doc": t.n, "marca": m.id, "caja": Marcas.caja(a.caja, pagina: a.pagina), "ancho": a.ancho])
    }

    /// La marca que se arrastra, encima de la página: su dibujo (el del motor) con su recuadro de ahora y el contorno de la
    /// elegida
    private func ponerVistaMovida(_ t: Pestana, _ a: ArrastreMarca, geometria g: GeometriaPagina) {
        var m = a.marca
        m.lineas = [LineaMarca(pagina: a.pagina, caja: a.caja)]
        guard let pintada = Marcas.pintada(m, pagina: a.pagina), let tr = transformacionCapa(t, a.pagina, g) else { return }
        if vistaMovida.superview !== capaControles {
            capaControles.addSubview(vistaMovida, positioned: .below, relativeTo: nil)
        }
        if vistaMovida.frame != capaControles.bounds { vistaMovida.frame = capaControles.bounds }
        vistaMovida.transformacion = tr
        vistaMovida.marca = pintada
        vistaMovida.isHidden = false
    }

    /// Fuera la marca de encima (si no se está arrastrando otra)
    private func quitarVistaMovida() {
        movidaHasta = nil
        guard arrastreMarca?.empezado != true else { return }
        vistaMovida.marca = nil
        vistaMovida.isHidden = true
    }

    /// Del espacio del PDF de una página a la capa de los controles (puntos de la pantalla, de arriba abajo), con su zoom y
    /// su giro
    private func transformacionCapa(_ t: Pestana, _ p: Int, _ g: GeometriaPagina) -> CGAffineTransform? {
        let marco = t.disposicion.marco(p)
        func c(_ q: CGPoint) -> CGPoint {
            let v = g.aVista(q)
            return capaControles.convert(CGPoint(x: v.x + marco.minX, y: v.y + marco.minY), from: vista.lienzo)
        }
        let o = c(.zero), x = c(CGPoint(x: 1, y: 0)), y = c(CGPoint(x: 0, y: 1))
        let tr = CGAffineTransform(a: x.x - o.x, b: x.y - o.y, c: y.x - o.x, d: y.y - o.y, tx: o.x, ty: o.y)
        guard [tr.a, tr.b, tr.c, tr.d, tr.tx, tr.ty].allSatisfy({ $0.isFinite }), tr.a * tr.d - tr.b * tr.c != 0 else { return nil }
        return tr
    }

    /// Fuera el menú y la marca elegida (su contorno)
    private func soltarElegida() {
        ocultarMenu()
        guard elegida != nil else { return }
        elegida = nil
        vista.lienzo.adornosCambiados(nil)
    }

    /// Una marca pulsada (MesaMac.contarMarca): la elegida (su contorno) y, a la página, cuál es, dónde se pulsó y dónde está
    /// (su menú, su comentario o, con doble clic, abrirla: lo decide la página)
    private func contarMarca(_ m: MarcaPDF, _ t: Pestana, en c: CGPoint, doble: Bool) {
        elegida = (doc: t.n, id: m.id)
        vista.lienzo.adornosCambiados(nil)
        let punto = capaControles.convert(c, from: vista.lienzo)
        var datos: [String: Any] = ["tipo": "marcaPulsada", "doc": t.n, "marca": m.id, "escala": Double(vista.zoom),
                                    "pantalla": ["x": Double(punto.x), "y": Double(punto.y), "ancho": 0.0, "alto": 0.0]]
        if doble { datos["doble"] = true }
        if let a = Marcas.ancla(m) {
            datos["caja"] = Marcas.caja(a.caja, pagina: a.pagina)
            if let r = enCapa(t, a) { datos["pantallaMarca"] = MesaLectura.recuadro(r) }
        }
        // 0.50: el punto pulsado, en el espacio del PDF: la página pone el menú encima del renglón pulsado, centrado en él
        // (el usuario, 21/12/2026), y no encima de toda la marca
        if let p = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos), let g = t.geometriasMarcas[p] {
            let marco = t.disposicion.marco(p)
            let q = g.aPDF(CGPoint(x: c.x - marco.minX, y: c.y - marco.minY))
            if q.x.isFinite && q.y.isFinite {
                let pulsado: [String: Any] = ["pagina": p, "x": (Double(q.x) * 100).rounded() / 100,
                                              "y": (Double(q.y) * 100).rounded() / 100]
                datos["punto"] = pulsado
            }
        }
        anotar("lectura marca pulsada doc=\(t.n) tipo=\(m.tipo)" + (doble ? " (doble clic)" : ""))
        avisar(datos)
    }

    /// El clic secundario (el botón derecho o ⌃+clic): sobre lo seleccionado, su menú otra vez (sin quitarlo); sobre una marca,
    /// la marca, como un clic (como en Vista Previa y PDF Expert; el usuario, 20/12/2026: «Sí»). false si no hay nada de eso
    private func secundario(_ c: CGPoint) -> Bool {
        quitarPrevia()
        guard let t = pestanaActual(), t.documento != nil, arrastre == nil || arrastre?.empezado == false else { return false }
        if seleccion != nil, seleccionDoc == t.n, let p = Seleccion.paginaCercana(c, marcos: t.disposicion.marcos) {
            let m = t.disposicion.marco(p)
            let enPagina = CGPoint(x: c.x - m.minX, y: c.y - m.minY)
            if (cajasSeleccion[p]?.cajas ?? []).contains(where: { $0.insetBy(dx: -2, dy: -2).contains(enPagina) }) {
                arrastre = nil
                contarSeleccion(t)
                return true
            }
        }
        if let x = marcaEn(t, c) {
            borrarSeleccion()
            contarMarca(x, t, en: c, doble: false)
            return true
        }
        return false
    }

    /// Lo seleccionado, a la página (el aviso «seleccion», como MesaMac.contarSeleccion): el texto con la regla de copiar
    /// (Copiar.swift, lo mismo que ⌘C), sus renglones de todas sus páginas en el espacio del PDF (para hacer una marca: I3),
    /// el ancla del menú (los de su primera página) y dónde está en el hueco. Se calcula en la cola del motor, como copiar
    private func contarSeleccion(_ t: Pestana) {
        guard let s = seleccion, seleccionDoc == t.n, let d = t.documento else { return }
        let n = t.n
        let generacion = t.generacion
        let umbral = MesaLectura.umbralReciclado
        MotorPDFium.compartido.en { [weak self] in
            let r = MesaLectura.textoDeSeleccion(s, d)
            let reciclado = d.reciclarSiToca(umbral: umbral)
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let x = reciclado { self.anotarReciclado(n, x, nil, nil) }
                guard let t = self.pestanas[n], t.generacion == generacion, self.actual == n, self.seleccion == s,
                      self.seleccionDoc == n, let primera = r.lineas.first else { return }
                let delAncla = r.lineas.filter { $0.pagina == primera.pagina }.map { $0.caja }
                let ancla = LineaMarca(pagina: primera.pagina, caja: delAncla.dropFirst().reduce(delAncla[0]) { $0.union($1) })
                var datos: [String: Any] = ["tipo": "seleccion", "doc": n, "texto": String((r.texto ?? "").prefix(20000)),
                                            "lineas": r.lineas.prefix(2000).map { Marcas.caja($0.caja, pagina: $0.pagina) },
                                            "zona": false, "ancla": Marcas.caja(ancla.caja, pagina: ancla.pagina)]
                datos["pantalla"] = self.enCapa(t, ancla).map { MesaLectura.recuadro($0) } ?? [:]
                self.avisar(datos)
            }
        }
    }

    /// Los adornos de las marcas de una página para el lienzo: la señal de las que tienen comentario (salvo notas y cuadros
    /// de texto, al final de su último renglón, como MesaMac.ponerSenal) y el contorno de la elegida
    private func adornosMarcas(_ p: Int) -> [AdornoMarca] {
        guard let t = pestanaActual(), t.marcasListas, let g = t.geometriasMarcas[p] else { return [] }
        var r: [AdornoMarca] = []
        for k in t.marcasPorPagina[p] ?? [] where k < t.marcas.count {
            let m = t.marcas[k]
            guard !m.oculta, m.tipo != "nota", m.tipo != "texto", let ultima = m.lineas.last, ultima.pagina == p,
                  !t.diario.ocultas.contains(m.id),
                  !m.comentario.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
            let b = ultima.caja.standardized
            let hex = ColorMarca.paraDibujar(clase: m.clase, color: m.color, comentario: m.comentario)?.hex
                ?? ColorMarca.hexDe(tipo: m.tipo, color: ColorMarca.nombre(m.color, tipo: m.tipo))
            r.append(AdornoMarca(caja: g.aVista(CGRect(x: b.maxX + 1, y: b.maxY - 5, width: 8, height: 8)), clase: .senal(hex)))
        }
        // 0.51: el contorno fino de la nota o el cuadro que tiene el ratón encima, si no es la elegida (que ya lleva el suyo)
        if let s = sobreMarca, s.doc == t.n, !(elegida?.doc == t.n && elegida?.id == s.id),
           let m = t.marcas.first(where: { $0.id == s.id }), !m.oculta, !t.diario.ocultas.contains(m.id),
           let l = m.lineas.first, l.pagina == p {
            r.append(AdornoMarca(caja: g.aVista(MesaLectura.cajaVista(m, l)).insetBy(dx: -2, dy: -2), clase: .sobre))
        }
        // la marca que se arrastra lleva el suyo encima, en vistaMovida (0.51)
        if let e = elegida, e.doc == t.n, let m = t.marcas.first(where: { $0.id == e.id }), !m.oculta, !t.diario.ocultas.contains(m.id) {
            let cajas = m.lineas.filter { $0.pagina == p }.map { MesaLectura.cajaVista(m, $0) }
            if let primera = cajas.first {
                let u = cajas.dropFirst().reduce(primera) { $0.union($1) }
                r.append(AdornoMarca(caja: g.aVista(u).insetBy(dx: -2, dy: -2), clase: .contorno))
                // 0.51: el asa del ancho de un cuadro de texto elegido (en una página sin girar), a 6 × 14 puntos de la pantalla
                if m.tipo == "texto", g.giro == 0 {
                    let z = max(vista.zoom, 0.01)
                    let v = g.aVista(u)
                    r.append(AdornoMarca(caja: CGRect(x: v.maxX, y: v.midY - 7 / z, width: 6 / z, height: 14 / z), clase: .asa))
                }
            }
        }
        // 0.52: lo deshecho o rehecho, con el contorno de la elegida un momento (si no es ella, que ya lo lleva)
        if let d = destacada, d.doc == t.n, !(elegida?.doc == t.n && elegida?.id == d.id),
           let m = t.marcas.first(where: { $0.id == d.id }), !m.oculta, !t.diario.ocultas.contains(m.id) {
            let cajas = m.lineas.filter { $0.pagina == p }.map { MesaLectura.cajaVista(m, $0) }
            if let primera = cajas.first {
                let u = cajas.dropFirst().reduce(primera) { $0.union($1) }
                r.append(AdornoMarca(caja: g.aVista(u).insetBy(dx: -2, dy: -2), clase: .contorno))
            }
        }
        return r
    }

    /// 0.51: lo que se ve de una marca en un renglón (espacio del PDF): el de una nota, su icono (IconoNota.cuadrado)
    static func cajaVista(_ m: MarcaPDF, _ l: LineaMarca) -> CGRect {
        m.tipo == "nota" ? IconoNota.cuadrado(l.caja) : l.caja.standardized
    }

    // Hacer, cambiar y borrar marcas (0.49; VISOR.md §7b, «Hecho en la 0.49»)

    /// mesaMarcar {doc, marca: {id, tipo, color, lineas, comentario, texto, tamano}} (MesaMac.marcar): pone o rehace una marca
    /// sin guardar en el diario de la pestaña y la pinta. Resaltado, mensaje, subrayado y tachado, nuevos o del PDF; de una
    /// marca de otro programa (otra), solo su comentario. Contesta los renglones que ocupa (los de un resaltado, sus franjas:
    /// los que pinta la Mesa). Desde la 0.51, también notas y cuadros de texto (marcarNotaOCuadro).
    func marcar(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let t = pestanas[n],
              let m = c["marca"] as? [String: Any], let id = m["id"] as? String, !id.isEmpty else {
            return ["ok": false, "codigo": "marca", "error": "Falta la marca o su documento."]
        }
        let tipo = m["tipo"] as? String ?? "resaltado"
        let comentario = m["comentario"] as? String ?? ""
        let anterior = t.marcas.first { $0.id == id }
        if tipo == "otra" {
            // 0.52: también una del fichero borrada en el diario (deshacer su borrado, con otro comentario que el del fichero):
            // vuelve a verse con él
            guard var x = anterior ?? t.marcasDelFichero.first(where: { $0.id == id }) else {
                return ["ok": false, "codigo": "marca", "error": "Esa marca no está en el documento."]
            }
            x.comentario = comentario
            cambiar(t, id, .comentario(comentario), anterior: anterior, nueva: x)
            if anterior == nil { repintarMarcas(t, Set(x.paginas)) }
            return ["ok": true, "lineas": x.lineas.map { Marcas.caja($0.caja, pagina: $0.pagina) }]
        }
        if tipo == "nota" || tipo == "texto" {
            return marcarNotaOCuadro(t, id, tipo: tipo, m, comentario: comentario, anterior: anterior)
        }
        guard let clase = Marcas.claseDe(tipo: tipo) else { return ["ok": false, "codigo": "tipo", "error": "No sé hacer esa marca."] }
        let pedidas = (m["lineas"] as? [[String: Any]] ?? []).prefix(2000).compactMap { Marcas.zona($0) }
            .filter { $0.pagina <= t.paginas && $0.caja.width > 0.5 && $0.caja.height > 0.5 }
        guard !pedidas.isEmpty else { return ["ok": false, "codigo": "lineas", "error": "La marca no dice dónde va."] }
        let lineas = clase == "Highlight" ? Marcas.franjasPorPagina(pedidas) : pedidas
        let nueva = MarcaPDF(id: id, clase: clase, tipo: Marcas.tipos[clase] ?? "resaltado", lineas: lineas,
                             color: m["color"] as? String ?? "#F2C94C", comentario: comentario,
                             texto: anterior?.texto ?? "", autor: anterior?.autor ?? "", tamano: nil)
        cambiar(t, id, .dibujo(nueva), anterior: anterior, nueva: nueva)
        return ["ok": true, "lineas": lineas.map { Marcas.caja($0.caja, pagina: $0.pagina) }]
    }

    /// 0.51: mesaMarcar de una nota o un cuadro de texto (MesaMac.marcar). De una nota que ya estaba, su comentario (si se ha
    /// movido, sigue en su sitio nuevo); una nueva, de 20 × 20, con su esquina de arriba a la izquierda donde diga su primer
    /// renglón (IconoNota.recuadroNuevo). Un cuadro, nuevo o cambiado (también uno de otro programa, que queda como los de la
    /// Mesa: sin fondo ni borde), con su texto medido desde la esquina de arriba a la izquierda de su primer renglón, con su
    /// ancho si es de 20 puntos o más (CajaTexto.caja). Contesta el recuadro que ocupa.
    /// 0.52 (deshacer y rehacer): una nota que ya estaba va al sitio que mande la página si es otro (sitioPedido: deshacer un
    /// arrastre), y una del fichero borrada en el diario vale también de base (vuelve a verse)
    private func marcarNotaOCuadro(_ t: Pestana, _ id: String, tipo: String, _ m: [String: Any], comentario: String,
                                   anterior: MarcaPDF?) -> [String: Any] {
        let delFichero: MarcaPDF? = anterior == nil ? t.marcasDelFichero.first(where: { $0.id == id }) : nil
        if tipo == "nota", var x = anterior ?? delFichero {
            x.comentario = comentario
            let sitio = MesaLectura.sitioPedido(x, m["lineas"], paginas: t.paginas)
            if let l = sitio { x.lineas = [l] }
            let vuelve = anterior == nil
            if sitio != nil {
                cambiar(t, id, .dibujo(x), anterior: anterior, nueva: x)
            } else if case .dibujo? = t.diario[id] {
                cambiar(t, id, .dibujo(x), anterior: anterior, nueva: x, repintar: vuelve)
            } else {
                cambiar(t, id, .comentario(comentario), anterior: anterior, nueva: x)
                if vuelve { repintarMarcas(t, Set(x.paginas)) }
            }
            return ["ok": true, "lineas": x.lineas.map { Marcas.caja($0.caja, pagina: $0.pagina) }]
        }
        guard let primera = (m["lineas"] as? [[String: Any]] ?? []).lazy.compactMap({ Marcas.zona($0) }).first,
              primera.pagina <= t.paginas else {
            return ["ok": false, "codigo": "lineas", "error": "La marca no dice dónde va."]
        }
        let limites = geometria(t, primera.pagina)?.caja
        let z = primera.caja.standardized
        let color = m["color"] as? String ?? ""
        let nueva: MarcaPDF
        if tipo == "nota" {
            let r = IconoNota.recuadroNuevo(arriba: CGPoint(x: z.minX, y: z.maxY), limites: limites)
            nueva = MarcaPDF(id: id, clase: "Text", tipo: "nota", lineas: [LineaMarca(pagina: primera.pagina, caja: r)],
                             color: ColorMarca.esHex(color) ? color.uppercased() : ColorMarca.de(ColorMarca.colores, "amarillo")!,
                             comentario: comentario, texto: "", autor: "", tamano: nil)
        } else {
            let texto = m["texto"] as? String ?? ""
            let tam = CajaTexto.tamano((m["tamano"] as? NSNumber)?.doubleValue)
            let r = CajaTexto.caja(texto, arriba: CGPoint(x: z.minX, y: z.maxY), ancho: z.width >= 20 ? z.width : nil, tam: tam,
                                   limites: limites)
            nueva = MarcaPDF(id: id, clase: "FreeText", tipo: "texto", lineas: [LineaMarca(pagina: primera.pagina, caja: r)],
                             color: ColorMarca.esHex(color) ? color.uppercased() : ColorMarca.tinta, comentario: "",
                             texto: texto, autor: (anterior ?? delFichero)?.autor ?? "", tamano: Double(tam))
        }
        cambiar(t, id, .dibujo(nueva), anterior: anterior, nueva: nueva)
        return ["ok": true, "lineas": nueva.lineas.map { Marcas.caja($0.caja, pagina: $0.pagina) }]
    }

    /// mesaOcultarMarca {doc, marca, ocultar} (MesaMac.ocultarMarca), desde la 0.51: un cuadro de texto deja de pintarse
    /// mientras se escribe encima (lo escrito lo enseña la página) o vuelve a pintarse
    func ocultarMarca(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let t = pestanas[n], let id = c["marca"] as? String, !id.isEmpty else {
            return ["ok": false, "codigo": "marca", "error": "Falta la marca o su documento."]
        }
        let ocultar = (c["ocultar"] as? Bool) ?? true
        guard t.diario.ocultas.contains(id) != ocultar else { return ["ok": true] }
        t.diario.ocultar(id, ocultar)
        anotar("lectura marca \(ocultar ? "escondida mientras se escribe encima" : "otra vez a la vista") doc=\(n)")
        let paginas = Set(t.marcas.first { $0.id == id }?.paginas ?? [])
        if !paginas.isEmpty { repintarMarcas(t, paginas) }
        if actual == n { vista.lienzo.adornosCambiados(nil) }
        return ["ok": true]
    }

    /// mesaQuitarMarca {doc, marca} (MesaMac.quitarMarca): borra una marca. Una nueva sale del diario; una que ya traía el PDF
    /// (de cualquier tipo) queda borrada en él y deja de verse (del PDF se quitará al guardar)
    func quitarMarca(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let t = pestanas[n], let id = c["marca"] as? String else {
            return ["ok": false, "codigo": "marca", "error": "Falta la marca o su documento."]
        }
        let anterior = t.marcas.first { $0.id == id }
        cambiar(t, id, t.deFichero.contains(id) ? .borrada : nil, anterior: anterior, nueva: nil)
        if let e = elegida, e.doc == n, e.id == id { elegida = nil }
        ocultarMenu()
        return ["ok": true]
    }

    // Deshacer y rehacer (0.52; VISOR.md §7b, «Deshacer y rehacer (0.52)»): el historial es de la página (mesa.js, d.historial);
    // aquí, volver a como está una marca en el fichero, enseñar lo cambiado y, en mesaMarcar, mover una nota adonde estaba

    /// mesaRestaurarMarca {doc, marca}: deshacer o rehacer han dejado una marca justo como está en el fichero: sale del diario
    /// (estuviera cambiada, con otro comentario o borrada) y se pinta otra vez como allí. Contesta sus renglones
    func restaurarMarca(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let t = pestanas[n], let id = c["marca"] as? String, !id.isEmpty else {
            return ["ok": false, "codigo": "marca", "error": "Falta la marca o su documento."]
        }
        guard let x = t.marcasDelFichero.first(where: { $0.id == id }) else {
            return ["ok": false, "codigo": "marca", "error": "Esa marca no está en el fichero."]
        }
        let anterior = t.marcas.first { $0.id == id }
        anotar("lectura marca otra vez como en el fichero doc=\(n) tipo=\(x.tipo)")
        cambiar(t, id, nil, anterior: anterior, nueva: x)
        return ["ok": true, "lineas": x.lineas.map { Marcas.caja($0.caja, pagina: $0.pagina) }]
    }

    /// Lo que dura el contorno de lo deshecho o rehecho (mesaDestacar)
    static let destacadaDura: TimeInterval = 1.5

    /// mesaDestacar {doc, marca, pagina, x, y, ancho, alto}: tras deshacer o rehacer, lo cambiado a la vista. Si su recuadro
    /// (el de la marca o, si ya no está, el de donde estaba) no se ve entero, el documento va a él, como `ir` con un recuadro;
    /// la marca, si está, lleva su contorno 1,5 s. Contesta si se ha movido el documento
    func destacar(_ c: [String: Any]) -> [String: Any] {
        guard let t = pestanaActual(), (c["doc"] as? NSNumber)?.intValue == t.n else { return ["ok": true, "ido": false] }
        var ido = false
        if let z = Marcas.zona(c), z.pagina <= t.paginas {
            let marco = t.disposicion.marco(z.pagina)
            if let g = geometria(t, z.pagina) {
                let caja = g.aVista(z.caja.standardized).offsetBy(dx: marco.minX, dy: marco.minY)
                let margen = g.aVista(z.caja.standardized.insetBy(dx: -20, dy: -60)).offsetBy(dx: marco.minX, dy: marco.minY)
                if let destino = MesaLectura.irHasta(caja: caja, conMargen: margen, zona: vista.zonaVisible) {
                    vista.irA(y: destino.y, centroX: destino.centroX)
                    ido = true
                }
            } else if !vista.zonaVisible.intersects(marco) {
                vista.irA(y: marco.minY - DisposicionPaginas.hueco / 2)
                ido = true
            }
        }
        if let id = c["marca"] as? String, !id.isEmpty, t.marcas.contains(where: { $0.id == id }) {
            destacadaVez += 1
            let vez = destacadaVez
            destacada = (doc: t.n, id: id)
            vista.lienzo.adornosCambiados(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + MesaLectura.destacadaDura) { [weak self] in
                guard let self = self, self.destacadaVez == vez, self.destacada != nil else { return }
                self.destacada = nil
                self.vista.lienzo.adornosCambiados(nil)
            }
        }
        return ["ok": true, "ido": ido]
    }

    /// Adónde ir para que se vea `caja` (en el lienzo) si no se ve entera en `zona`: como `ir` con un recuadro, `conMargen` (el
    /// recuadro con 20 puntos a los lados y 60 arriba y abajo) arriba de lo que se ve si cabe (si no, la caja a 60 puntos de
    /// arriba) y, si se sale a lo ancho y cabe, centrado. nil: ya se ve entera
    static func irHasta(caja: CGRect, conMargen r: CGRect, zona: CGRect) -> (y: CGFloat, centroX: CGFloat?)? {
        if zona.contains(caja) { return nil }
        let centro: CGFloat? = r.width <= zona.width && (r.minX < zona.minX || r.maxX > zona.maxX) ? r.midX : nil
        return (r.height <= zona.height ? r.minY : caja.minY - 60, centro)
    }

    /// El sitio que pide la página para una nota (su primer renglón) si es otro que el suyo: deshacer o rehacer un arrastre la
    /// devuelven adonde estaba. nil si no manda ninguno válido (de más de 0,5 puntos de lado, en una página del documento) o
    /// es el mismo (a menos de 0,01 puntos)
    static func sitioPedido(_ x: MarcaPDF, _ pedidas: Any?, paginas: Int) -> LineaMarca? {
        guard let z = (pedidas as? [[String: Any]] ?? []).lazy.compactMap({ Marcas.zona($0) }).first, z.pagina <= paginas else {
            return nil
        }
        let caja = z.caja.standardized
        guard caja.width > 0.5, caja.height > 0.5 else { return nil }
        if let l = x.lineas.first, l.pagina == z.pagina {
            let a = l.caja.standardized
            if abs(a.minX - caja.minX) < 0.01, abs(a.minY - caja.minY) < 0.01, abs(a.width - caja.width) < 0.01,
               abs(a.height - caja.height) < 0.01 {
                return nil
            }
        }
        return LineaMarca(pagina: z.pagina, caja: caja)
    }

    /// Un cambio de una marca (nil: fuera del diario): la lista de la pestaña con el diario puesto, la geometría de sus
    /// páginas nuevas, los adornos y, si cambia el dibujo, las páginas que ocupaba y las que ocupa, otra vez (`repintarMarcas`)
    private func cambiar(_ t: Pestana, _ id: String, _ cambio: CambioMarca?, anterior: MarcaPDF?, nueva: MarcaPDF?,
                         repintar: Bool = true) {
        if let x = cambio { t.diario.poner(id, x) } else { t.diario.quitar(id) }
        t.marcas = Marcas.aplicar(t.diario, a: t.marcasDelFichero)
        t.marcasPorPagina = Marcas.porPagina(t.marcas)
        for p in nueva?.paginas ?? [] where t.geometriasMarcas[p] == nil {
            if let g = geometria(t, p) { t.geometriasMarcas[p] = g } else { pedirGeometria(t, p) }
        }
        var paginas = Set(anterior?.paginas ?? []).union(nueva?.paginas ?? [])
        if case .comentario? = cambio { paginas = [] }      // su dibujo no cambia: solo la señal
        if !repintar { paginas = [] }                       // 0.51: el comentario de una nota movida (su icono no cambia)
        var cuentas: [String: Int] = [:]
        for m in t.diario.cambios.values {
            switch m {
            case .dibujo: cuentas["dibujo", default: 0] += 1
            case .comentario: cuentas["comentario", default: 0] += 1
            case .borrada: cuentas["borrada", default: 0] += 1
            }
        }
        let resumen = cuentas.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
        anotar("lectura marca cambiada doc=\(t.n) tipo=\(nueva?.tipo ?? anterior?.tipo ?? "?"): "
               + (nueva == nil ? "borrada" : "puesta") + "; sin guardar: \(resumen.isEmpty ? "nada" : resumen)")
        if !paginas.isEmpty { repintarMarcas(t, paginas) }
        if actual == t.n {
            vista.lienzo.adornosCambiados(nil)
            colocarMenu()
        }
    }

    /// Las páginas cuyo dibujo ha cambiado: su versión sube (lo que se pidió antes no vale), lo que hay de ellas en el cupo se
    /// sigue viendo hasta que llegue lo nuevo (anticuadas), el diario va al documento (en la cola del motor, antes de lo que
    /// se pida después) y se pide otra vez lo que se ve: la página, sus trozos, su versión pequeña y su miniatura
    private func repintarMarcas(_ t: Pestana, _ paginas: Set<Int>) {
        t.paginasConCambios.formUnion(paginas)
        for p in paginas {
            t.versionMarcas[p, default: 0] += 1
            for k in cupo.claves(doc: t.n, pagina: p) { t.anticuadas.insert(k) }
        }
        if let d = t.documento {
            let diario = t.diario
            MotorPDFium.compartido.en { d.ponerDiario(diario, paginas: paginas) }
        }
        if actual == t.n { pedirDibujos() }
    }

    /// La geometría de una página que aún no se sabe (la de una marca nueva), del motor; con ella, los adornos
    private func pedirGeometria(_ t: Pestana, _ p: Int) {
        guard let d = t.documento else { return }
        let n = t.n
        let generacion = t.generacion
        MotorPDFium.compartido.en { [weak self] in
            let r = d.geometria(pagina: p)
            DispatchQueue.main.async {
                guard let self = self, let t = self.pestanas[n], t.generacion == generacion, case .success(let g) = r else { return }
                t.geometriasMarcas[p] = g
                if self.actual == n {
                    self.vista.lienzo.adornosCambiados(nil)
                    self.colocarMenu()
                }
            }
        }
    }

    // MARK: - Guardar las marcas (0.50, de prueba: en una copia)

    /// 0.50: adónde van las marcas de un fichero al guardar, de prueba: a una copia junto a él, «Nombre (copia Mesa).pdf», o
    /// «(copia Mesa 2)», 3… si ese nombre ya está, sin pisar nunca nada; si el fichero ya es una de esas copias, a él mismo.
    /// El original no se toca (el usuario, 20/12/2026: «únicamente una solución temporal de prueba, luego se guardará sobre
    /// el original»)
    static func destinoGuardado(_ url: URL, existe: (URL) -> Bool) -> (destino: URL, copiar: Bool) {
        let nombre = url.deletingPathExtension().lastPathComponent
        if esCopiaMesa(nombre) { return (url, false) }
        let ext = url.pathExtension.isEmpty ? "pdf" : url.pathExtension
        let carpeta = url.deletingLastPathComponent()
        for k in 1...999 {
            let u = carpeta.appendingPathComponent(nombre + (k == 1 ? " (copia Mesa)" : " (copia Mesa \(k))")).appendingPathExtension(ext)
            if !existe(u) { return (u, true) }
        }
        let otro = " (copia Mesa \(UUID().uuidString.prefix(8)))"
        return (carpeta.appendingPathComponent(nombre + otro).appendingPathExtension(ext), true)
    }

    /// Si un nombre (sin la extensión) es el de una copia de la Mesa: acaba en «(copia Mesa)» o «(copia Mesa N)»
    static func esCopiaMesa(_ nombre: String) -> Bool {
        nombre.range(of: #" \(copia Mesa( [0-9]+)?\)$"#, options: .regularExpression) != nil
    }

    /// mesaGuardar {doc, poner, quitar} con el visor propio (0.50): las marcas, en la copia de `destinoGuardado` (la primera
    /// vez, copiando antes el original), con mesa_guardar.py, que lanza TCEE.swift (`ejecutar`, I2); después, la pestaña es
    /// ese fichero (pasarA). Contesta lo del script y, si salió bien, {ruta, titulo, copia}. Si el script falla, la copia
    /// recién hecha va a la Papelera
    func guardar(_ c: [String: Any],
                 ejecutar: @escaping (_ pdf: URL, _ poner: [Any], _ quitar: [Any], _ hecho: @escaping ([String: Any]) -> Void) -> Void,
                 listo: @escaping ([String: Any]) -> Void) {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let t = pestanas[n] else {
            listo(["ok": false, "codigo": "doc", "error": "Ese documento ya no está abierto."])
            return
        }
        guard !t.guardando else {
            listo(["ok": false, "codigo": "guardando", "error": "Ya se están guardando sus marcas: espera un momento."])
            return
        }
        let fm = FileManager.default
        let (destino, copiar) = MesaLectura.destinoGuardado(t.url) { fm.fileExists(atPath: $0.path) }
        // 0.54: si otro programa ya lo había cambiado y aún no se ha recargado, lo guardado lleva también su cambio (la copia
        // y mesa_guardar.py parten del fichero de ahora): lo que se lea después es una recarga
        let fuera = t.vigia.conocida != nil && FirmaFichero.de(t.url) != t.vigia.conocida
        if copiar {
            do {
                try fm.copyItem(at: t.url, to: destino)
            } catch {
                anotar("lectura guardar doc=\(n): no se ha podido hacer la copia")
                listo(["ok": false, "codigo": "copia",
                       "error": "No he podido hacer la copia «\(destino.lastPathComponent)» junto al original: \(error.localizedDescription)"])
                return
            }
        }
        t.guardando = true
        let antes = t.diario
        let t0 = Medidas.ahora()
        ejecutar(destino, c["poner"] as? [Any] ?? [], c["quitar"] as? [Any] ?? []) { [weak self] r in
            guard let self = self else { return }
            let t = self.pestanas[n]
            t?.guardando = false
            guard (r["ok"] as? Bool) == true else {
                if copiar { try? fm.trashItem(at: destino, resultingItemURL: nil) }     // sin las marcas no sirve
                self.anotar("lectura guardar doc=\(n): no se ha podido (\(r["codigo"] as? String ?? "?"))")
                listo(r)
                return
            }
            var respuesta = r
            respuesta["ruta"] = destino.path
            respuesta["titulo"] = destino.deletingPathExtension().lastPathComponent
            respuesta["copia"] = copiar
            let puestas = (r["puestas"] as? NSNumber)?.intValue ?? 0
            let quitadas = (r["quitadas"] as? NSNumber)?.intValue ?? 0
            let entero = (r["incremental"] as? Bool) == false
            self.anotar("lectura guardar doc=\(n): \(copiar ? "en una copia nueva" : "en la misma copia"); puestas \(puestas), "
                        + "quitadas \(quitadas); \(entero ? "entero (estaba dañado)" : "al final del fichero") en "
                        + Medidas.ms(Medidas.ahora() - t0))
            if let t = t { self.pasarA(t, destino, antes: antes, cambiadoFuera: fuera) }
            listo(respuesta)
        }
    }

    /// 0.50: tras guardar en `destino` (la copia nueva o la misma), la pestaña es ese fichero: lo guardado ya está en él (el
    /// diario se queda con lo cambiado mientras se guardaba), su documento se abre otra vez de él sin que cambie lo que se
    /// ve (las imágenes de antes son iguales y se quedan) y sus marcas se vuelven a leer de él (el aviso «marcas»). Vaciada
    /// (R3), se abrirá el fichero guardado al volver a verla. Desde la 0.54, su firma es la conocida (no se recarga por lo que
    /// escribe la Mesa) y, con `cambiadoFuera` (otro programa lo cambió antes de guardar), lo leído es una recarga
    private func pasarA(_ t: Pestana, _ destino: URL, antes: DiarioMarcas, cambiadoFuera: Bool = false) {
        t.url = destino
        t.huella = HuellaFichero.de(destino)
        t.vigia.conocer(FirmaFichero.de(destino))
        t.libro = nil           // otro fichero, otro libro en disco (0.32)
        t.preparacion = nil
        var ids = t.deFichero
        for id in antes.orden {
            switch antes[id] {
            case .dibujo?: ids.insert(id)
            case .borrada?: ids.remove(id)
            default: break
            }
        }
        t.marcasDelFichero = Marcas.aplicar(antes, a: t.marcasDelFichero)      // hasta que se lean del fichero
        t.deFichero = ids
        t.diario = t.diario.trasGuardar(antes)
        t.marcas = Marcas.aplicar(t.diario, a: t.marcasDelFichero)
        t.marcasPorPagina = Marcas.porPagina(t.marcas)
        var cambiadas = Set<Int>()
        for id in t.diario.orden {
            if let m = t.marcasDelFichero.first(where: { $0.id == id }) { cambiadas.formUnion(m.paginas) }
            if case .dibujo(let m)? = t.diario[id] { cambiadas.formUnion(m.paginas) }
        }
        t.paginasConCambios = cambiadas
        if cambiadoFuera && t.recarga == nil { t.recarga = (antes: t.marcasDelFichero, paginas: t.paginas) }     // 0.54
        if let viejo = t.documento {
            t.documento = nil
            t.generacion += 1       // lo que llegue del documento de antes no vale (reabierto la sube otra vez)
            if abiertasPedidas?.doc == t.n { abiertasPedidas = nil }
            MotorPDFium.compartido.en { viejo.cerrar() }
            reabrir(t)
        }
        if leerMarcasAlAbrir { empezarMarcas(t) } else if t.recarga != nil { acabarRecargaSinMarcas(t) }
        if actual == t.n {
            vista.lienzo.adornosCambiados(nil)
            colocarMenu()
        }
    }

    // MARK: - Recargar (0.54; Recarga.swift; VISOR.md §7b, «Recargar (0.54)»)

    /// Cada segundo, con una pestaña a la vista, se mira su fichero (`mirarFichero`); sin ninguna, el reloj para
    private func vigilarFicheros() {
        if aLaVista != nil {
            guard relojFichero == nil else { return }
            let reloj = Timer(timeInterval: Recarga.cadaCuanto, repeats: true) { [weak self] _ in self?.mirarFichero() }
            reloj.tolerance = 0.25
            RunLoop.main.add(reloj, forMode: .common)
            relojFichero = reloj
        } else if let reloj = relojFichero {
            reloj.invalidate()
            relojFichero = nil
        }
    }

    /// La firma del fichero de la pestaña a la vista, fuera del hilo principal (un disco lento no lo para), y lo que diga su
    /// vigía: si toca, recargarla. No mientras se abre, se guarda o se recarga, ni a medio gesto (seleccionar, arrastrar una
    /// marca, recortar): se mira en el siguiente segundo
    private func mirarFichero() {
        guard let n = aLaVista, let t = pestanas[n], t.documento != nil, !t.reabriendo, !t.guardando, !t.recargando,
              !t.mirandoFichero else { return }
        t.mirandoFichero = true
        let url = t.url
        let generacion = t.generacion
        DispatchQueue.global(qos: .utility).async {
            let firma = FirmaFichero.de(url)
            DispatchQueue.main.async { [weak self] in
                guard let self = self, let t = self.pestanas[n] else { return }
                t.mirandoFichero = false
                guard t.generacion == generacion, t.url == url, t.documento != nil, !t.reabriendo, !t.guardando, !t.recargando,
                      self.aLaVista == n else { return }
                guard case .recargar(let f) = t.vigia.mirar(firma, ahora: self.segundos(), pared: Date()) else { return }
                if self.arrastre != nil || self.arrastreMarca != nil || self.arrastreRecorte != nil { return }
                self.recargar(t, firma: f)
            }
        }
    }

    /// Recarga una pestaña cuyo fichero ha cambiado fuera: si parece completo (`%%EOF` al final), lo abre en la cola del motor
    /// sin cerrar el de antes, que se sigue viendo, y sigue en `recargado`. Si mientras se abría cambió otra vez, ese no vale:
    /// el vigía verá la firma nueva
    private func recargar(_ t: Pestana, firma: FirmaFichero) {
        t.recargando = true
        let n = t.n
        let url = t.url
        let generacion = t.generacion
        let t0 = Medidas.ahora()
        DispatchQueue.global(qos: .userInitiated).async {
            let completo = Recarga.ultimos(url, bytes: firma.bytes).map { Recarga.pareceCompleto($0) } ?? false
            guard completo else {
                DispatchQueue.main.async { [weak self] in
                    self?.recargaFallida(n, generacion, "aún no parece completo: sin «%%EOF» al final", contar: true)
                }
                return
            }
            MotorPDFium.compartido.abrir(url) { resultado in
                // en la cola del motor
                var nuevo: DocumentoPDFium? = nil
                var tamanos: [CGSize] = []
                var error = ""
                switch resultado {
                case .failure(let fallo):
                    error = "PDFium no lo abre (\(fallo))"
                case .success(let d):
                    switch d.tamanos() {
                    case .success(let ts):
                        nuevo = d
                        tamanos = ts
                    case .failure(let fallo):
                        error = "PDFium no lee sus páginas (\(fallo))"
                        d.cerrar()
                    }
                }
                let despues = FirmaFichero.de(url)
                var otraVez = false
                if nuevo != nil && despues != firma {
                    nuevo?.cerrar()
                    nuevo = nil
                    otraVez = true
                }
                let huella = HuellaFichero.de(url)
                let ms = Medidas.ahora() - t0
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else {
                        if let d = nuevo { MotorPDFium.compartido.en { d.cerrar() } }
                        return
                    }
                    if otraVez {
                        self.recargaFallida(n, generacion, "ha vuelto a cambiar mientras se abría", contar: false)
                    } else if let d = nuevo {
                        self.recargado(n, generacion, url, firma, d, tamanos, huella, ms)
                    } else {
                        self.recargaFallida(n, generacion, error, contar: true)
                    }
                }
            }
        }
    }

    /// No se ha podido recargar: el vigía lo vuelve a probar (si `contar`, es un intento fallido: tras VigiaFichero.intentos, se
    /// deja hasta que cambie otra vez). Al registro, el primero y el último, solo el motivo (nunca el nombre ni el texto)
    private func recargaFallida(_ n: Int, _ generacion: Int, _ motivo: String, contar: Bool) {
        guard let t = pestanas[n] else { return }
        t.recargando = false
        guard t.generacion == generacion, contar else { return }
        if t.vigia.fallo(ahora: segundos()) {
            anotar("lectura recarga doc=\(n): el fichero ha cambiado fuera de la Mesa, pero tras \(VigiaFichero.intentos) intentos "
                   + "no se puede abrir (\(motivo)); se queda como estaba hasta que vuelva a cambiar")
        } else if t.vigia.fallos == 1 {
            anotar("lectura recarga doc=\(n): el fichero ha cambiado fuera de la Mesa, pero aún no se puede abrir (\(motivo)); "
                   + "se vuelve a probar")
        }
    }

    /// Ya abierto el fichero de ahora: pasa a ser el documento de la pestaña, en el mismo sitio. Lo de antes ya no vale (lo
    /// que llegue del documento viejo, sus letras, bordes, enlaces, texto guardado, libro en disco, lo seleccionado y lo
    /// hallado); sus imágenes se siguen viendo hasta que llegan las de ahora (como al cambiar una marca, 0.49), salvo si
    /// cambiaron las páginas, que no caben; el diario (I14) va al documento nuevo antes de que dibuje nada y sus marcas se leen
    /// otra vez (marcasLeidas acaba la recarga). Si entretanto se cerró, se vació, se guardó o cambió de fichero, este sobra
    private func recargado(_ n: Int, _ generacion: Int, _ url: URL, _ firma: FirmaFichero, _ d: DocumentoPDFium,
                           _ tamanos: [CGSize], _ huella: HuellaFichero?, _ ms: Double) {
        guard let t = pestanas[n], t.generacion == generacion, t.url == url, !t.guardando, let viejo = t.documento else {
            pestanas[n]?.recargando = false
            MotorPDFium.compartido.en { d.cerrar() }
            return
        }
        t.recargando = false
        let paginasAntes = t.paginas
        let nueva = DisposicionPaginas(tamanos: tamanos)
        let otraDisposicion = nueva.marcos != t.disposicion.marcos
        if actual == n { guardarPosicion() }
        t.documento = d
        t.generacion += 1
        t.huella = huella
        t.vigia.conocer(firma)
        // lo del documento de antes
        if abiertasPedidas?.doc == n { abiertasPedidas = nil }
        enCamino = enCamino.filter { $0.key.doc != n }      // lo pedido al viejo llega con su generación y no vale
        enDisco = enDisco.filter { $0.key.doc != n }
        t.plegados = [:]
        t.textoDelDisco = 0
        t.libro = nil
        t.preparacion = nil
        t.calculandoHuella = false
        t.vezLibro += 1
        t.geometriasMarcas = [:]
        letrasRecientes.soltar(doc: n)
        letrasFallidas = letrasFallidas.filter { $0.key.doc != n }
        soltarBordes(doc: n)
        enlacesPaginas = enlacesPaginas.filter { $0.key.doc != n }
        enlacesFallidos = enlacesFallidos.filter { $0.key.doc != n }
        if clicPendiente?.doc == n { clicPendiente = nil }
        if previaDe?.doc == n { quitarPrevia() }
        if enlaceEncima?.doc == n { ponerEnlaceEncima(nil) }
        if seleccionDoc == n && (seleccion != nil || !cajasSeleccion.isEmpty) {
            borrarSeleccion()
            avisar(["tipo": "seleccion", "doc": n, "vacia": true])
        }
        if actual == n || busqueda?.doc == n { dejarBusqueda() }
        if !t.diario.vacio {
            let diario = t.diario
            MotorPDFium.compartido.en { d.ponerDiario(diario, paginas: nil) }
        }
        if otraDisposicion {
            cupo.soltar(doc: n)         // las imágenes de antes no caben en las páginas de ahora
            t.anticuadas = []
            t.fotos = [:]
            t.disposicion = nueva
            t.paginas = d.paginas
            t.posicion = MesaLectura.posicionReabierta(t.posicion, paginas: d.paginas)
            t.pagina = t.posicion.pagina
            if actual == n {
                vista.poner(nueva)
                vista.irA(y: nueva.altura(de: t.posicion) - DisposicionPaginas.hueco / 2, centroX: t.centroX)
                miniaturas.poner(nueva.marcos.map { $0.size })
                miniaturas.marcar(t.pagina, seguir: true)
            }
            avisar(["tipo": "pagina", "doc": n, "pagina": t.pagina, "paginas": t.paginas])
        } else {
            for p in 1...max(1, t.paginas) {
                for k in cupo.claves(doc: n, pagina: p) { t.anticuadas.insert(k) }
            }
            t.fotos = [:]
        }
        MotorPDFium.compartido.en { viejo.cerrar() }
        cambios = true
        if actual == n {
            vista.lienzo.needsDisplay = true
            miniaturas.lienzo.needsDisplay = true
            vista.lienzo.adornosCambiados(nil)
        }
        anotar("lectura recargada doc=\(n): el fichero ha cambiado fuera de la Mesa; \(t.paginas) páginas"
               + (otraDisposicion ? " (antes \(paginasAntes))" : "") + "; abierto en \(Medidas.ms(ms))")
        registrar("recargar")
        t.recarga = (antes: t.marcasDelFichero, paginas: paginasAntes)
        if leerMarcasAlAbrir { empezarMarcas(t) } else { acabarRecargaSinMarcas(t) }
        if aLaVista == n {
            pedirDibujos()
            adjuntarLibro(t)
        } else {
            vaciado.dejaDeVerse(n, ahora: segundos())
            programarVaciado()
        }
    }

    /// Las marcas del fichero de ahora, leídas tras recargar (o reabrir, o guardar, si otro programa lo había cambiado):
    /// el diario frente a las del fichero de antes y las de ahora (Recarga.fusionar: marca a marca, gana la Mesa); lo que la
    /// fusión cambia del diario, al documento y a la pantalla. Devuelve las cuentas para el aviso «recargado»
    private func fusionarRecarga(_ t: Pestana, _ ahora: [MarcaPDF]) -> (antes: (marcas: Int, paginas: Int), fusion: Recarga.Fusion)? {
        guard let r = t.recarga else { return nil }
        t.recarga = nil
        let f = Recarga.fusionar(t.diario, antes: r.antes, ahora: ahora)
        if f.diario != t.diario {
            let paginas = Recarga.paginasCambiadas(de: t.diario, a: f.diario, marcas: ahora + r.antes)
            t.diario = f.diario
            if !paginas.isEmpty {
                repintarMarcas(t, paginas)
            } else if let d = t.documento {
                let diario = t.diario
                MotorPDFium.compartido.en { d.ponerDiario(diario, paginas: nil) }
            }
        }
        return (antes: (marcas: r.antes.count, paginas: r.paginas), fusion: f)
    }

    /// Acaba la recarga sin leer las marcas (las pruebas que no las leen, o si no se han podido leer): el aviso, igual
    private func acabarRecargaSinMarcas(_ t: Pestana) {
        guard let r = t.recarga else { return }
        t.recarga = nil
        avisarRecargado(t, paginasAntes: r.paginas, choques: 0, perdidas: 0)
    }

    /// A la página, el aviso «recargado» {doc, paginas, antes, sinGuardar, choques, perdidas}: la línea de estado lo dice,
    /// sin botones
    private func avisarRecargado(_ t: Pestana, paginasAntes: Int, choques: Int, perdidas: Int) {
        avisar(["tipo": "recargado", "doc": t.n, "paginas": t.paginas, "antes": paginasAntes,
                "sinGuardar": t.diario.cambios.count, "choques": choques, "perdidas": perdidas])
    }

    // MARK: - Recortar (0.53; Recorte.swift; VISOR.md §7b, «Recortar (0.53)»)

    /// mesaRecortar {doc, pagina, x, y, ancho, alto} (MesaMac.recortar): esa zona de la página (espacio del PDF), como imagen
    /// al portapapeles (copiarRecorte). Contesta al acabar
    func recortar(_ c: [String: Any], listo: @escaping ([String: Any]) -> Void) {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let t = pestanas[n], let z = Marcas.zona(c), z.pagina <= t.paginas else {
            listo(["ok": false, "codigo": "zona", "error": "No sé qué zona recortar."])
            return
        }
        copiarRecorte(t, pagina: z.pagina, zona: z.caja, enVista: false) { ok in
            listo(ok ? ["ok": true] : ["ok": false, "codigo": "imagen", "error": "No he podido recortar esa zona."])
        }
    }

    /// Al soltar el recuadro de Recortar: si es un recuadro, su zona en la página en la que cae su centro (MesaMac.zonaDe), y
    /// a la página el aviso «recortado» {doc, ok}; si no, es un clic en lo que haya debajo (MesaMac: `clic(en:)`)
    private func soltarRecorte(_ a: ArrastreRecorte) {
        guard let t = pestanas[a.doc], t.generacion == a.generacion, actual == t.n, t.documento != nil else { return }
        let r = Recorte.recuadro(a.inicio, a.actual)
        guard Recorte.esRecuadro(r, zoom: vista.zoom) else {
            if let p = Seleccion.paginaCercana(a.inicio, marcos: t.disposicion.marcos), t.disposicion.marco(p).contains(a.inicio) {
                let m = t.disposicion.marco(p)
                clicSinEnlace(t, pagina: p, enPagina: CGPoint(x: a.inicio.x - m.minX, y: a.inicio.y - m.minY))
            } else {
                soltarElegida()
                avisar(["tipo": "seleccion", "doc": t.n, "vacia": true])
            }
            return
        }
        guard let p = Seleccion.paginaCercana(CGPoint(x: r.midX, y: r.midY), marcos: t.disposicion.marcos) else {
            avisar(["tipo": "recortado", "doc": t.n, "ok": false])
            return
        }
        let m = t.disposicion.marco(p)
        let n = t.n
        copiarRecorte(t, pagina: p, zona: r.offsetBy(dx: -m.minX, dy: -m.minY), enVista: true) { [weak self] ok in
            self?.avisar(["tipo": "recortado", "doc": n, "ok": ok])
        }
    }

    /// Una zona de la página `p` como imagen al portapapeles (MesaMac.copiarRecorte): `zona`, en el espacio del PDF o, con
    /// `enVista`, en puntos de la página vista (lo arrastrado). En la cola del motor, la geometría de la página (si no se sabe
    /// ya), la zona dentro de la página (Recorte.zona) y su dibujo, sin marcas, a Recorte.escala y de Recorte.maximoPixeles
    /// como mucho; aparte, el PNG, el TIFF y la miniatura (Recorte.preparar); y, en el hilo principal, el portapapeles y la
    /// tarjeta (ponerRecorte). listo(true) si la imagen está en el portapapeles
    private func copiarRecorte(_ t: Pestana, pagina p: Int, zona: CGRect, enVista: Bool, listo: @escaping (Bool) -> Void) {
        guard let d = t.documento else {
            listo(false)
            return
        }
        let n = t.n
        let sabida = geometria(t, p)
        let t0 = Medidas.ahora()
        MotorPDFium.compartido.en { [weak self] in
            var geo = sabida
            if geo == nil, case .success(let g) = d.geometria(pagina: p) { geo = g }
            var dibujo: CGImage?
            if let g = geo, let z = Recorte.zona(enVista ? g.aPDF(zona) : zona, caja: g.caja),
               case .success(let img) = d.recorte(pagina: p, escala: Recorte.escala, zona: g.aVista(z), marcas: false,
                                                  maximo: Recorte.maximoPixeles) {
                dibujo = img
            }
            let hechoDibujo = dibujo
            DispatchQueue.global(qos: .userInitiated).async {
                let hecho = hechoDibujo.flatMap { Recorte.preparar($0) }
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    guard let h = hecho else {
                        self.anotar("lectura recorte doc=\(n) pág=\(p): no se ha podido")
                        listo(false)
                        return
                    }
                    self.ponerRecorte(n, pagina: p, h, ms: Medidas.ahora() - t0)
                    listo(true)
                }
            }
        }
    }

    /// La imagen, al portapapeles (PNG y TIFF, como MesaMac), y la tarjeta con su miniatura, abajo a la derecha: la de un
    /// recorte anterior se cambia por esta y el plazo vuelve a empezar (0.54, PlazoTarjeta: 5 s, más mientras tenga el puntero
    /// encima). En `mesa.log`, su tamaño (nunca la imagen)
    private func ponerRecorte(_ n: Int, pagina p: Int, _ h: Recorte.Hecho, ms: Double) {
        let tablero = NSPasteboard.general
        tablero.clearContents()
        tablero.setData(h.png, forType: .png)
        if let tiff = h.tiff { tablero.setData(tiff, forType: .tiff) }
        let estaba = conRecorte
        conRecorte = true
        if let k = controles {
            if let m = h.miniatura { k.ponerTarjeta(NSImage(cgImage: m, size: NSSize(width: h.ancho, height: h.alto))) }
            colocarTarjeta()
            if conDocumentoVisible && (!estaba || !k.tarjetaVisible) { k.aparecerTarjeta() }    // sale deslizándose
        }
        if conRecorte { empezarPlazoTarjeta() }     // sin documento a la vista, colocarTarjeta ya la ha quitado
        anotar("lectura recorte doc=\(n) pág=\(p) \(h.ancho)×\(h.alto) px; png \(h.png.count / 1024) KB; "
               + String(format: "%.0f ms", ms))
    }

    /// 0.54: el plazo de la tarjeta empieza (si el puntero ya está encima, cuenta como dentro)
    private func empezarPlazoTarjeta() {
        var plazo = PlazoTarjeta(ahora: segundos())
        if ratonSobreTarjeta() { plazo.entra() }
        plazoTarjeta = plazo
        programarTarjeta()
    }

    /// 0.54: el puntero entra en la tarjeta o sale de ella (su área de seguimiento, por ControlesMesa.alRatonTarjeta)
    private func ratonTarjeta(_ dentro: Bool) {
        guard var plazo = plazoTarjeta else { return }
        if dentro { plazo.entra() } else { plazo.sale(ahora: segundos()) }
        plazoTarjeta = plazo
        programarTarjeta()
    }

    /// 0.54: cuándo volver a mirar la tarjeta: al acabar su plazo; con el puntero encima, cada segundo, por si se fue sin que
    /// llegara el aviso de salir (la ventana dejó de ser la de delante, otro espacio…)
    private func programarTarjeta() {
        relojTarjeta?.invalidate()
        relojTarjeta = nil
        guard let plazo = plazoTarjeta else { return }
        let falta = plazo.falta(ahora: segundos()) ?? PlazoTarjeta.trasSalir
        let reloj = Timer(timeInterval: falta + 0.02, repeats: false) { [weak self] _ in self?.mirarTarjeta() }
        reloj.tolerance = 0.05
        RunLoop.main.add(reloj, forMode: .common)
        relojTarjeta = reloj
    }

    /// 0.54: si la tarjeta tiene el puntero encima (mirándolo, no solo por los avisos de entrar y salir) y, si se acabó su
    /// plazo, fuera
    private func mirarTarjeta() {
        guard var plazo = plazoTarjeta else { return }
        let ahora = segundos()
        let sobre = ratonSobreTarjeta()
        if sobre && !plazo.encima { plazo.entra() } else if !sobre && plazo.encima { plazo.sale(ahora: ahora) }
        plazoTarjeta = plazo
        if plazo.seVa(ahora: ahora) {
            olvidarRecorte()
            return
        }
        programarTarjeta()
    }

    /// 0.54: si el puntero está ahora sobre la tarjeta, que está a la vista
    private func ratonSobreTarjeta() -> Bool {
        guard let k = controles, !k.tarjeta.isHidden, let w = capaControles.window else { return false }
        let enCapa = capaControles.convert(w.mouseLocationOutsideOfEventStream, from: nil)
        return k.tarjeta.frame.contains(enCapa)
    }

    /// Fuera la tarjeta (su plazo acabó, su ×, otra pestaña, la Mesa oculta o la página recargada); la imagen sigue en el
    /// portapapeles
    private func olvidarRecorte() {
        relojTarjeta?.invalidate()
        relojTarjeta = nil
        plazoTarjeta = nil
        guard conRecorte else { return }
        conRecorte = false
        controles?.ocultarTarjeta()
    }

    /// La tarjeta, abajo a la derecha (Recorte.sitioTarjeta, sin pisar la paleta); solo con un documento a la vista: sin él
    /// (la Mesa oculta, otra sección, ningún documento), fuera (0.54; antes volvía al volver al documento)
    private func colocarTarjeta() {
        guard let k = controles else { return }
        let o = Recorte.sitioTarjeta(k.tarjeta.frame.size, en: capaControles.bounds, paleta: k.paleta.isHidden ? nil : k.paleta.frame)
        k.tarjeta.setFrameOrigin(o)
        if !conDocumentoVisible {
            k.tarjeta.isHidden = true
            olvidarRecorte()
        }
    }

    /// Con un documento a la vista (la paleta y la tarjeta solo se ven así)
    private var conDocumentoVisible: Bool { !vista.isHidden && vista.hayDocumento && actual != nil }

    /// El recuadro que se arrastra, en la capa de los controles, cuando ya es un recuadro (Recorte.esRecuadro)
    private func ponerArrastreRecorte(_ a: ArrastreRecorte) {
        let r = Recorte.recuadro(a.inicio, a.actual)
        guard Recorte.esRecuadro(r, zoom: vista.zoom) else {
            vistaArrastreRecorte.isHidden = true
            return
        }
        ponerEnCapa(vistaArrastreRecorte)
        vistaArrastreRecorte.frame = capaControles.convert(r, from: vista.lienzo)
        vistaArrastreRecorte.isHidden = false
    }

    private func quitarArrastreRecorte() {
        vistaArrastreRecorte.isHidden = true
    }

    /// Una vista del recorte, en la capa de los controles, debajo de la paleta, el menú y la tarjeta
    private func ponerEnCapa(_ v: NSView) {
        guard v.superview !== capaControles else { return }
        capaControles.addSubview(v, positioned: .below, relativeTo: nil)
    }

    // La paleta y el menú (ControlesMesa)

    /// Pone la paleta y el menú en la capa (al dárselos la app)
    private func ponerControles() {
        for v in capaControles.subviews { v.removeFromSuperview() }
        guard let k = controles else { return }
        k.menu.isHidden = true
        capaControles.addSubview(k.paleta)
        capaControles.addSubview(k.menu)
        k.tarjeta.isHidden = true
        capaControles.addSubview(k.tarjeta)                                  // 0.53
        k.limitesPaleta = { [weak self] in self?.capaControles.bounds ?? .zero }
        k.alMoverPaleta = { [weak self] in self?.paletaMovida() }
        k.alCerrarTarjeta = { [weak self] in self?.olvidarRecorte() }
        k.alRatonTarjeta = { [weak self] dentro in self?.ratonTarjeta(dentro) }       // 0.54
        colocarControles()
    }

    /// La paleta, con documento a la vista; el menú, junto a su ancla
    private func colocarControles() {
        guard let k = controles else { return }
        let conDocumento = !vista.isHidden && vista.hayDocumento && actual != nil
        k.paleta.isHidden = !conDocumento
        if conDocumento { colocarPaleta() }
        if !conDocumento { k.menu.isHidden = true } else { colocarMenu() }
        colocarTarjeta()                    // 0.53
    }

    /// Donde la dejó el usuario (a tantos puntos del borde derecho y de arriba), la misma que con el visor de Apple
    /// (VistaMesa.colocarPaleta), o, la primera vez, arriba a la derecha; siempre dentro
    private func colocarPaleta() {
        guard let k = controles else { return }
        let ajustes = UserDefaults.standard
        let derecha = CGFloat((ajustes.object(forKey: "TCEE.mesa.paleta.derecha") as? NSNumber)?.doubleValue ?? 24)
        let arriba = CGFloat((ajustes.object(forKey: "TCEE.mesa.paleta.arriba") as? NSNumber)?.doubleValue ?? 14)
        let caja = capaControles.bounds
        let tam = k.paleta.frame.size
        var o = NSPoint(x: caja.maxX - tam.width - derecha, y: arriba)
        o.x = min(max(caja.minX + 4, o.x), max(caja.minX + 4, caja.maxX - tam.width - 4))
        o.y = min(max(4, o.y), max(4, caja.height - tam.height - 4))
        k.paleta.setFrameOrigin(o)
    }

    private func paletaMovida() {
        guard let k = controles else { return }
        colocarTarjeta()                    // 0.53: si la paleta va donde estaba la tarjeta, la tarjeta se aparta
        UserDefaults.standard.set(Double(capaControles.bounds.maxX - k.paleta.frame.maxX), forKey: "TCEE.mesa.paleta.derecha")
        UserDefaults.standard.set(Double(k.paleta.frame.minY), forKey: "TCEE.mesa.paleta.arriba")
    }

    /// mesaMenu {mostrar, botones, ancla, modo, color}: el menú, con esos botones, junto al ancla (MesaMac.ponerMenu)
    func ponerMenu(_ c: [String: Any]) -> [String: Any] {
        guard let k = controles, let n = actual else { return ["ok": true] }
        guard (c["mostrar"] as? Bool) ?? false, let botones = c["botones"] as? [[String: Any]], !botones.isEmpty,
              let a = c["ancla"] as? [String: Any], let z = Marcas.zona(a) else {
            ocultarMenu()
            return ["ok": true]
        }
        let estaba = k.menuVisible
        k.ponerMenu(botones, modo: c["modo"] as? String ?? "resaltar", color: c["color"] as? String ?? "amarillo")
        anclaMenu = (doc: n, linea: z)
        colocarMenu()
        if !k.menu.isHidden { k.aparecerMenu(animado: !estaba) }
        return ["ok": true]
    }

    private func ocultarMenu() {
        guard anclaMenu != nil || controles?.menuVisible == true else { return }
        anclaMenu = nil
        controles?.ocultarMenu()
    }

    /// El menú, encima de su ancla (o debajo, si no cabe), dentro de lo que se ve; si el ancla no se ve, se esconde hasta que
    /// vuelva (MesaMac.colocarMenu)
    private func colocarMenu() {
        guard let k = controles, let a = anclaMenu else { return }
        guard let t = pestanaActual(), t.n == a.doc, !vista.isHidden, vista.hayDocumento, let r = enCapa(t, a.linea) else {
            k.menu.isHidden = true
            return
        }
        let visible = capaControles.bounds
        guard r.intersects(visible.insetBy(dx: 0, dy: 8)) else {
            k.menu.isHidden = true
            return
        }
        let tam = k.menu.frame.size
        var o = NSPoint(x: r.midX - tam.width / 2, y: r.minY - tam.height - 8)
        if o.y < visible.minY + 4 { o.y = r.maxY + 8 }
        if o.y + tam.height > visible.maxY - 4 { o.y = max(visible.minY + 4, min(r.minY + 4, visible.maxY - tam.height - 4)) }
        o.x = min(max(visible.minX + 4, o.x), max(visible.minX + 4, visible.maxX - tam.width - 4))
        k.menu.setFrameOrigin(o)
        k.menu.isHidden = false
    }

    /// mesaHerramienta {herramienta, modo, color}: la de la paleta, como la ha decidido la página (MesaMac.ponerHerramienta)
    func ponerHerramienta(_ c: [String: Any]) -> [String: Any] {
        let h = c["herramienta"] as? String ?? ""
        herramientaActiva = ["seleccionar", "comentario", "resaltador", "texto", "recortar", "agente"].contains(h) ? h : "seleccionar"
        controles?.ponerHerramienta(herramientaActiva, modo: c["modo"] as? String ?? "resaltar", color: c["color"] as? String ?? "amarillo")
        // 0.50.1: el cursor sobre el texto lleva la insignia de la herramienta, con su modo y su color; se pone ya, sin esperar
        // a que se mueva el ratón (con 1, 2, 3 o 4 el ratón sigue quieto), y solo si está dentro de la ventana
        herramientaModo = c["modo"] as? String ?? "resaltar"
        herramientaColor = c["color"] as? String ?? "amarillo"
        if arrastre == nil, arrastreMarca == nil, let w = vista.window, let cv = w.contentView,
           cv.frame.contains(w.mouseLocationOutsideOfEventStream) {
            ratonEnVentana = w.mouseLocationOutsideOfEventStream
            _ = sobreDocumento(nil)
        }
        return ["ok": true]
    }

    // MARK: - Libros en disco y preparación en los ratos libres (0.32)

    /// El orden en que se prepara un libro: desde la página `desde` hasta el final y luego hacia atrás hasta la primera. Sin
    /// estado, para probarlo.
    static func ordenPreparar(paginas n: Int, desde p: Int) -> [Int] {
        guard n > 0 else { return [] }
        let d = min(max(1, p), n)
        return Array(d...n) + Array((1..<d).reversed())
    }

    /// La huella del fichero (en LibrosEnDisco.colaEscribir) y su libro en disco: lo que ya hay y su marca de uso, con el
    /// recorte a los últimos `LibrosEnDisco.maximo`. Sigue en `libroListo`.
    private func adjuntarLibro(_ t: Pestana) {
        guard t.libro == nil, !t.calculandoHuella else { return }
        t.calculandoHuella = true
        let vez = t.vezLibro
        let n = t.n
        let url = t.url
        let raiz = raizDisco
        let variante = LibrosEnDisco.variante(lado: MesaLectura.ladoPequeno)
        let t0 = Medidas.ahora()
        LibrosEnDisco.colaEscribir.async { [weak self] in
            let huella = LibrosEnDisco.huella(de: url)
            let t1 = Medidas.ahora()
            var libro: LibroEnDisco? = nil
            var fuera: [String] = []
            var cuenta: (libros: Int, bytes: Int64) = (0, 0)
            if let h = huella {
                let l = LibrosEnDisco.preparar(huella: h, variante: variante, raiz: raiz)
                libro = l
                fuera = LibrosEnDisco.recortar(raiz: raiz).filter { $0 != h }
                cuenta = LibrosEnDisco.cuenta(raiz: raiz)
            }
            DispatchQueue.main.async { self?.libroListo(n, vez, libro, fuera, cuenta, msHuella: t1 - t0) }
        }
    }

    private func libroListo(_ n: Int, _ vez: Int, _ libro: LibroEnDisco?, _ fuera: [String], _ cuenta: (libros: Int, bytes: Int64),
                            msHuella: Double) {
        olvidarLibros(fuera)
        guard let t = pestanas[n], t.vezLibro == vez else { return }     // 0.54: de antes de recargar: no vale
        t.calculandoHuella = false
        guard let libro = libro else {
            anotar("lectura disco doc=\(n): no se ha podido leer «\(t.url.lastPathComponent)» para su huella; sin disco")
            return
        }
        t.libro = libro
        var linea = "lectura disco doc=\(n): huella \(libro.huella.prefix(12)) en \(Medidas.ms(msHuella))"
        linea += "; ya en disco: texto \(libro.tieneTexto ? "sí" : "no"), pequeñas \(libro.pequenas.count) de \(t.paginas)"
        linea += "; libros en disco \(cuenta.libros), " + String(format: "%.1f", Double(cuenta.bytes) / 1_048_576) + " MB"
        if !fuera.isEmpty { linea += "; borrados \(fuera.count) que no se habían puesto en pantalla hace poco" }
        // 0.33: la carpeta de las pequeñas con las letras más negras (0.32), si la había
        if !libro.otrasBorradas.isEmpty {
            linea += "; borrada la carpeta vieja " + libro.otrasBorradas.joined(separator: ", ") + " ("
                + String(format: "%.1f", Double(libro.bytesOtrasBorradas) / 1_048_576) + " MB)"
        }
        anotar(linea)
        cargarTextoYPreparar(t)
    }

    /// Libros borrados del disco por el recorte: las pestañas que los tenían, sin libro (al volver a ponerse en pantalla, se
    /// les busca otra vez)
    private func olvidarLibros(_ fuera: [String]) {
        guard !fuera.isEmpty else { return }
        for t in pestanas.values {
            guard let l = t.libro, fuera.contains(l.huella) else { continue }
            l.olvidarTodo()
            t.libro = nil
            t.preparacion = nil
        }
    }

    /// El libro de una pestaña se ha puesto en pantalla: su marca de uso y el recorte, en LibrosEnDisco.colaEscribir
    private func usarLibro(_ t: Pestana) {
        guard let libro = t.libro else { return }
        let raiz = raizDisco
        LibrosEnDisco.colaEscribir.async { [weak self] in
            LibrosEnDisco.marcarUso(libro.carpeta)
            let fuera = LibrosEnDisco.recortar(raiz: raiz).filter { $0 != libro.huella }
            guard !fuera.isEmpty else { return }
            DispatchQueue.main.async { self?.olvidarLibros(fuera) }
        }
        cargarTextoYPreparar(t)
    }

    /// Si hay texto en disco y a la pestaña le falta, se lee (en LibrosEnDisco.colaLeer); después, la preparación
    private func cargarTextoYPreparar(_ t: Pestana) {
        guard let libro = t.libro, t.documento != nil else { return }
        if let p = t.preparacion, p.generacion == t.generacion { return }     // ya está (o acabó)
        guard libro.tieneTexto, t.plegados.count < t.paginas else {
            iniciarPreparacion(t)
            return
        }
        let n = t.n
        let generacion = t.generacion
        let url = libro.urlTexto
        let paginas = t.paginas
        LibrosEnDisco.colaLeer.async { [weak self] in
            let leido = LibrosEnDisco.leerTexto(url, paginas: paginas)
            DispatchQueue.main.async {
                guard let self = self, let t = self.pestanas[n], t.generacion == generacion, t.documento != nil else { return }
                if let l = leido {
                    for (k, pl) in l where t.plegados[k] == nil { t.plegados[k] = pl }
                    t.textoDelDisco = l.count
                } else {
                    t.libro?.tieneTexto = false
                }
                self.iniciarPreparacion(t)
            }
        }
    }

    private func iniciarPreparacion(_ t: Pestana) {
        guard let libro = t.libro, t.documento != nil else { return }
        if let p = t.preparacion, p.generacion == t.generacion { return }
        t.preparacion = Preparacion(generacion: t.generacion, orden: MesaLectura.ordenPreparar(paginas: t.paginas, desde: t.pagina),
                                    inicio: Medidas.ahora(), textoDelDisco: t.textoDelDisco,
                                    pequenasAlEmpezar: libro.pequenas.count)
        seguirPreparando()
    }

    /// El paso siguiente de la preparación de la pestaña a la vista, si el motor está libre: nada que dibujar ni en camino
    /// (tampoco del disco), sin desplazar ni hacer zoom y sin búsqueda. Una página cada vez: su texto, si falta, y su versión
    /// pequeña, si no está en disco (la guarda LibrosEnDisco.colaEscribir); al acabar el paso, vuelve a mirar. Si no está
    /// libre, espera: la llaman otra vez `despachar` (al acabar de dibujar), `cerrarRacha` y `acabarBusqueda`.
    private func seguirPreparando() {
        guard let n = aLaVista, let t = pestanas[n], let d = t.documento, let libro = t.libro,
              let prep = t.preparacion, prep.generacion == t.generacion, !prep.acabada, !prep.enMarcha else { return }
        guard racha == nil, !pellizcando, busqueda == nil, enCamino.isEmpty, enDisco.isEmpty else {
            if !prep.esperando {
                prep.esperando = true
                prep.pausas += 1
            }
            return
        }
        prep.esperando = false
        while prep.siguiente < prep.orden.count {
            let q = prep.orden[prep.siguiente]
            if t.plegados[q] == nil || (!libro.pequenas.contains(q) && !t.paginasConCambios.contains(q)) { break }
            prep.siguiente += 1
        }
        guard prep.siguiente < prep.orden.count else {
            acabarPreparacion(t, prep)
            return
        }
        let p = prep.orden[prep.siguiente]
        let faltaTexto = t.plegados[p] == nil
        let faltaPequena = !libro.pequenas.contains(p) && !t.paginasConCambios.contains(p)     // 0.49
        let escala = Double(escalaPequenaDe(t, p)) / 1000
        let url = libro.urlPequena(p)
        let generacion = t.generacion
        let umbral = MesaLectura.umbralReciclado
        prep.enMarcha = true
        MotorPDFium.compartido.en { [weak self] in
            let t0 = Medidas.ahora()
            var escalares: [Unicode.Scalar]? = nil
            if faltaTexto, case .success(let tp) = d.texto(pagina: p) { escalares = Busqueda.plegado(tp.letras).escalares }
            var img: CGImage? = nil
            if faltaPequena, case .success(let i) = d.imagen(pagina: p, escala: escala) { img = i }
            let ms = Medidas.ahora() - t0
            var antes: Double? = nil
            if d.paginasLeidas >= umbral { antes = Medidas.memoriaMB() }
            let reciclado = d.reciclarSiToca(umbral: umbral)
            var despues: Double? = nil
            if reciclado?.hecho == true { despues = Medidas.memoriaMB() }
            if let i = img {
                LibrosEnDisco.colaEscribir.async {
                    let bien = LibrosEnDisco.guardarPequena(i, en: url)
                    DispatchQueue.main.async { if bien { libro.pequenas.insert(p) } }
                }
            }
            let hecha = img != nil
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let r = reciclado { self.anotarReciclado(n, r, antes, despues) }
                self.pasoPreparado(n, generacion, p, escalares, faltaTexto: faltaTexto, conPequena: hecha, ms: ms)
            }
        }
    }

    private func pasoPreparado(_ n: Int, _ generacion: Int, _ p: Int, _ escalares: [Unicode.Scalar]?, faltaTexto: Bool,
                               conPequena: Bool, ms: Double) {
        guard let t = pestanas[n], t.generacion == generacion, let prep = t.preparacion, prep.generacion == generacion else {
            return
        }
        prep.enMarcha = false
        prep.msMotor += ms
        if let e = escalares {
            if t.plegados[p] == nil { t.plegados[p] = e }
            prep.textos += 1
        } else if faltaTexto {
            prep.fallos += 1        // la búsqueda lo intentará otra vez
        }
        if conPequena { prep.pequenas += 1 }
        prep.siguiente += 1
        seguirPreparando()
    }

    /// Una pequeña que ha dibujado el motor para la vista, también al disco (en LibrosEnDisco.colaEscribir)
    private func guardarPequena(_ img: CGImage, _ libro: LibroEnDisco, _ p: Int) {
        let url = libro.urlPequena(p)
        LibrosEnDisco.colaEscribir.async {
            let bien = LibrosEnDisco.guardarPequena(img, en: url)
            DispatchQueue.main.async { if bien { libro.pequenas.insert(p) } }
        }
    }

    /// Preparado todo: el texto al disco, si no estaba y está completo, y la línea «lectura preparada» con lo que ocupa
    private func acabarPreparacion(_ t: Pestana, _ prep: Preparacion) {
        prep.acabada = true
        alAcabarPreparacion?(t.n)       // 0.36: para la prueba fija
        guard let libro = t.libro else { return }
        let n = t.n
        let paginas = t.paginas
        var completo = true
        for p in 1...max(1, paginas) where t.plegados[p] == nil { completo = false; break }
        let guardarTexto = completo && !libro.tieneTexto
        let plegados = guardarTexto ? t.plegados : [:]
        let raiz = raizDisco
        var linea = "lectura preparada doc=\(n): \(paginas) páginas en "
        linea += String(format: "%.1f s", (Medidas.ahora() - prep.inicio) / 1000)
        linea += " (motor " + String(format: "%.1f s", prep.msMotor / 1000) + ")"
        linea += "; texto: del disco \(prep.textoDelDisco), leído ahora \(prep.textos)"
        if prep.fallos > 0 { linea += ", sin poder leer \(prep.fallos)" }
        linea += "; pequeñas: ya en disco \(prep.pequenasAlEmpezar), dibujadas ahora \(prep.pequenas)"
        linea += "; pausas \(prep.pausas)"
        let cabeza = linea
        LibrosEnDisco.colaEscribir.async { [weak self] in
            var bien = false
            if guardarTexto { bien = LibrosEnDisco.guardarTexto(plegados, paginas: paginas, en: libro.urlTexto) }
            let suyo = LibrosEnDisco.tamano(libro.carpeta)
            let cuenta = LibrosEnDisco.cuenta(raiz: raiz)
            DispatchQueue.main.async {
                if bien { libro.tieneTexto = true }
                var l = cabeza
                if guardarTexto { l += bien ? "; texto guardado" : "; el texto no se pudo guardar" }
                l += "; en disco " + String(format: "%.1f", Double(suyo) / 1_048_576) + " MB"
                l += " (libros en disco \(cuenta.libros), " + String(format: "%.1f", Double(cuenta.bytes) / 1_048_576) + " MB)"
                self?.anotar(l)
            }
        }
    }

    /// Una pequeña que está en disco: se lee en LibrosEnDisco.colaLeer, fuera de la cola del motor, y llega como las demás
    private func leerDelDisco(_ k: ClaveImagen, _ libro: LibroEnDisco, _ generacion: Int, version: Int) {
        enDisco[k] = generacion
        let url = libro.urlPequena(k.pagina)
        LibrosEnDisco.colaLeer.async { [weak self] in
            let img = LibrosEnDisco.leerPequena(url)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.medirNuestro { self.llegoDelDisco(k, generacion, img, libro, version: version) }
            }
        }
    }

    private func llegoDelDisco(_ k: ClaveImagen, _ generacion: Int, _ img: CGImage?, _ libro: LibroEnDisco, version: Int) {
        if enDisco[k] == generacion { enDisco.removeValue(forKey: k) }
        guard let img = img else {
            // no estaba o no se pudo leer: fuera de la lista, y la dibujará el motor
            libro.pequenas.remove(k.pagina)
            pedirDibujos()
            return
        }
        llego(k, generacion, img, nil, delDisco: true, version: version)
    }

    // MARK: - R3: vaciar las pestañas que no están a la vista (0.22)

    /// Segundos de un reloj que solo avanza, para las cuentas de R3
    private func segundos() -> TimeInterval {
        return ProcessInfo.processInfo.systemUptime
    }

    /// Mira cuál es ahora la pestaña a la vista (la activa, con la Mesa en pantalla y un documento) y, si cambió, hace lo que
    /// toca: la que deja de verse, su foto y su cuenta; la que vuelve, fuera la cuenta y, si estaba vaciada, reabrirla.
    /// `mostrar` y `marco` tratan antes la que deja de verse, cuando la vista aún enseña sus páginas.
    private func actualizarALaVista() {
        let nueva: Int? = (!vista.isHidden && vista.hayDocumento) ? actual : nil
        if nueva != aLaVista {
            if let vieja = aLaVista { dejarDeVer(vieja) }
            aLaVista = nueva
            if let n = nueva { volverA(n) }
        }
        // las demás con documento cuentan, aunque nunca se hayan visto (abiertas con la Mesa fuera de la pantalla); a las que
        // ya contaban no les cambia la hora
        let ahora = segundos()
        for (n, t) in pestanas where n != aLaVista && t.documento != nil { vaciado.dejaDeVerse(n, ahora: ahora) }
        programarVaciado()
        vigilarFicheros()       // 0.54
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
        if lienzoRenovado && actual == n {
            // 0.22.2: el lienzo nuevo, con lo de esta pestaña, como en `mostrar`; la foto se pinta ya en su sitio
            lienzoRenovado = false
            vista.poner(t.disposicion)
            vista.layoutSubtreeIfNeeded()
            vista.desplazamiento.magnification = t.zoom > 0 ? t.zoom : vista.zoomAlAncho
            vista.irA(y: t.disposicion.altura(de: t.posicion) - DisposicionPaginas.hueco / 2, centroX: t.centroX)
            vista.lienzo.needsDisplay = true
        }
        if t.documento == nil {
            t.volviendoDesde = Medidas.ahora()
            reabrir(t)
        } else {
            t.fotos = [:]
            mirarFichero()      // 0.54: si su fichero cambió fuera mientras no se veía, se recarga ya
        }
    }

    /// La foto de la pestaña que se ve: de cada página visible, su imagen reducida para que entre todas ocupen como mucho
    /// FotoPestana.maximo. Si una página aún no tenía imagen, se queda la foto que tuviera de antes.
    private func hacerFoto(_ t: Pestana) {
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

    /// Deja programada la próxima vez que le toca a alguna pestaña (o nada, si no cuenta ninguna). Si ya estaba programada
    /// para esa hora, no la toca (`marco` llega muchas veces seguidas)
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
        t.plegados = [:]        // 0.29, R7
        letrasRecientes.soltar(doc: n)      // 0.40, R6 (lo seleccionado se queda: sus recuadros siguen valiendo)
        soltarBordes(doc: n)                // 0.45
        if arrastre?.doc == n { arrastre = nil }
        t.textoDelDisco = 0
        t.preparacion = nil     // 0.32: al reabrirla, otra (lo hecho ya está en disco)
        enDisco = enDisco.filter { $0.key.doc != n }
        if abiertasPedidas?.doc == n { abiertasPedidas = nil }
        if actual == n {
            deseadas.poner([])
            cola.poner([])
            cupo.proteger([])
        }
        enCamino = enCamino.filter { $0.key.doc != n }
        let fuera = cupo.soltar(doc: n)
        t.anticuadas = []       // 0.49: el cupo ya no tiene nada suyo (el diario se queda)
        MotorPDFium.compartido.en { d.cerrar() }
        cambios = true
        // 0.22.2: si es la actual (la Mesa está oculta), el lienzo, nuevo: el viejo se lleva las imágenes que AppKit aún
        // tenía de lo que dibujó (VISOR.md §9, «Las imágenes vivas»)
        var notaLienzo = ""
        if actual == n {
            vista.renovarLienzo()
            miniaturas.renovarLienzo()      // 0.28: también retiene lo que pintó
            lienzoRenovado = true
            notaLienzo = "; lienzo nuevo"
        }
        let kb = (t.bytesFotos + 1023) / 1024
        registrar("vaciar pestaña doc=\(n) (\(fuera) imágenes fuera del cupo; foto de \(t.fotos.count) páginas, \(kb) KB\(notaLienzo))")
    }

    /// Vuelve a abrir el documento de una pestaña vaciada (en la cola del motor) y sigue en `reabierto`
    private func reabrir(_ t: Pestana) {
        guard !t.reabriendo else { return }
        t.reabriendo = true
        let n = t.n
        let url = t.url
        let t0 = Medidas.ahora()
        MotorPDFium.compartido.abrir(url) { resultado in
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
            let firma = FirmaFichero.de(url)            // 0.54
            let t1 = Medidas.ahora()
            DispatchQueue.main.async { [weak self] in
                guard let self = self else {
                    if let d = nuevo { MotorPDFium.compartido.en { d.cerrar() } }
                    return
                }
                self.reabierto(n, url, nuevo, tamanos, huella, firma, error, t1 - t0)
            }
        }
    }

    /// Ya reabierto (o no se pudo): si el fichero cambió, la disposición nueva, la posición dentro de ella y fuera la foto,
    /// que era de lo de antes; desde la 0.54, también sus marcas otra vez, como al recargar (el fichero lo cambió otro
    /// programa: las de la Mesa lo guardan antes, en `pasarA`, con su firma); después, pedir lo que se ve
    private func reabierto(_ n: Int, _ url: URL, _ nuevo: DocumentoPDFium?, _ tamanos: [CGSize], _ huella: HuellaFichero?,
                           _ firma: FirmaFichero?, _ error: String, _ ms: Double) {
        guard let t = pestanas[n], t.documento == nil else {
            // se cerró mientras se reabría (o ya tenía documento): este sobra
            if let d = nuevo { MotorPDFium.compartido.en { d.cerrar() } }
            return
        }
        t.reabriendo = false
        guard url == t.url else {
            // 0.50: mientras se reabría, sus marcas se guardaron en una copia, que es ahora su fichero: se abre esa
            if let d = nuevo { MotorPDFium.compartido.en { d.cerrar() } }
            reabrir(t)
            return
        }
        guard let d = nuevo else {
            t.volviendoDesde = nil
            anotar("lectura volver doc=\(n): no se ha podido reabrir «\(t.url.lastPathComponent)» (\(error)); se queda la foto")
            return
        }
        let nueva = DisposicionPaginas(tamanos: tamanos)
        let otraDisposicion = nueva.marcos != t.disposicion.marcos
        let cambio = otraDisposicion || huella == nil || huella != t.huella
            || (t.vigia.conocida != nil && firma != t.vigia.conocida)          // 0.54: también sustituido por otro
        let paginasAntes = t.paginas
        if actual == n { guardarPosicion() }
        t.documento = d
        t.generacion += 1
        t.huella = huella
        t.vigia.conocer(firma)      // 0.54
        if !t.diario.vacio {    // 0.49: las marcas sin guardar, antes de que dibuje nada
            let diario = t.diario
            MotorPDFium.compartido.en { d.ponerDiario(diario, paginas: nil) }
        }
        if cambio {
            t.fotos = [:]
            if actual == n {
                vista.lienzo.needsDisplay = true    // la foto era del fichero de antes: fuera de la pantalla
                miniaturas.lienzo.needsDisplay = true
            }
            if seleccionDoc == n { borrarSeleccion() }     // 0.40: sus letras eran las del fichero de antes
        }
        if otraDisposicion {
            t.disposicion = nueva
            t.paginas = d.paginas
            t.posicion = MesaLectura.posicionReabierta(t.posicion, paginas: d.paginas)
            t.pagina = t.posicion.pagina
            if actual == n {
                vista.poner(nueva)
                vista.irA(y: nueva.altura(de: t.posicion) - DisposicionPaginas.hueco / 2, centroX: t.centroX)
                miniaturas.poner(nueva.marcos.map { $0.size })     // 0.28
                miniaturas.marcar(t.pagina, seguir: true)
            }
            avisar(["tipo": "pagina", "doc": n, "pagina": t.pagina, "paginas": t.paginas])
        }
        var linea = "lectura volver doc=\(n): reabierta en \(Medidas.ms(ms))"
        if cambio { linea += otraDisposicion ? "; el fichero cambió, ahora con \(t.paginas) páginas" : "; el fichero cambió" }
        anotar(linea)
        // 0.32: si el fichero cambió, es otro libro en disco (otra huella); si no, su texto del disco y la preparación
        if cambio {
            t.libro = nil
            t.preparacion = nil
            t.calculandoHuella = false      // 0.54: la huella que se calculaba era del fichero de antes
            t.vezLibro += 1
            // 0.54: lo ha cambiado otro programa con la pestaña vaciada: sus marcas, otra vez, y las de la Mesa encima (como
            // al recargar: marcasLeidas)
            if t.recarga == nil { t.recarga = (antes: t.marcasDelFichero, paginas: paginasAntes) }
            if leerMarcasAlAbrir { empezarMarcas(t) } else { acabarRecargaSinMarcas(t) }
        }
        if aLaVista == n {
            pedirDibujos()
            if seleccion != nil, seleccionDoc == n { refrescarSeleccion() }     // 0.40
            if t.libro == nil { adjuntarLibro(t) } else { cargarTextoYPreparar(t) }
        } else {
            // dejó de estar a la vista mientras se reabría: vuelve a contar (si ya contaba, sigue)
            vaciado.dejaDeVerse(n, ahora: segundos())
            programarVaciado()
        }
    }

    /// Si la pestaña volvió vaciada y ya se ven nítidas todas sus páginas visibles: fuera la foto y al registro el tiempo
    private func comprobarVuelta(_ t: Pestana) {
        guard let desde = t.volviendoDesde, aLaVista == t.n else { return }
        for p in t.disposicion.paginas(en: vista.zonaVisible) {
            if cupo.valor(ClaveImagen(doc: t.n, pagina: p, escala: escalaPara(t, p))) == nil { return }
        }
        t.volviendoDesde = nil
        t.fotos = [:]
        registrar("volver pestaña doc=\(t.n) (\(Medidas.ms(Medidas.ahora() - desde)) hasta la página nítida)")
    }

    // MARK: - R4: los avisos de memoria de macOS (0.23)

    /// Escucha los avisos de memoria de macOS (el normal y el grave), en el hilo principal
    private func escucharAvisos() {
        guard fuenteAvisos == nil else { return }
        let fuente = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        fuente.setEventHandler { [weak self] in
            guard let self = self, let evento = self.fuenteAvisos?.data else { return }
            if evento.contains(.critical) {
                self.avisoMemoria(grave: true, fingido: false)
            } else if evento.contains(.warning) {
                self.avisoMemoria(grave: false, fingido: false)
            }
        }
        fuenteAvisos = fuente
        fuente.resume()
    }

    /// R4 (VISOR.md §9): lo que se hace con un aviso de memoria de macOS. El normal: fuera del cupo todo lo que no está
    /// protegido (lo que se ve se queda), reciclar los documentos abiertos que tengan algo leído (R2, con sus mismas
    /// comprobaciones, sin esperar a las 100 páginas) y devolver al sistema lo que malloc guarda ya soltado. El grave, además:
    /// vaciar ya, sin esperar (R3), las pestañas que no están a la vista y, desde la 0.40, soltar las letras (R6) salvo las de
    /// la pestaña a la vista (los textos de R7 se van con las pestañas vaciadas). `fingido`: desde el menú Pruebas (0.23, de
    /// prueba; en F5, fuera con él).
    func avisoMemoria(grave: Bool, fingido: Bool) {
        let antes = Medidas.memoriaMB()
        let fuera = cupo.soltarNoProtegidas()
        var vaciadas = 0
        if grave {
            letrasRecientes.soltarTodo(salvo: aLaVista)     // 0.40, R6
            soltarBordes(salvo: aLaVista)                   // 0.45
            for n in pestanas.keys.sorted() where n != aLaVista {
                guard let t = pestanas[n], t.documento != nil else { continue }
                vaciado.vuelve(n)
                vaciar(n)
                vaciadas += 1
            }
            programarVaciado()
        }
        cambios = true
        var docs: [DocumentoPDFium] = []
        for t in pestanas.values {
            if let d = t.documento { docs.append(d) }
        }
        MotorPDFium.compartido.en { [weak self] in
            var reciclados = 0
            for d in docs {
                if let r = d.reciclarSiToca(umbral: 1), r.hecho { reciclados += 1 }
            }
            let devueltos = Alivio.devolver()
            DispatchQueue.main.async {
                guard let self = self else { return }
                var evento = grave ? "aviso grave de macOS" : "aviso de macOS"
                if fingido { evento += ", fingido" }
                evento += " (\(fuera) imágenes fuera del cupo"
                if grave { evento += "; \(vaciadas) pestañas vaciadas" }
                evento += "; \(reciclados) documentos reciclados; devueltos al sistema "
                evento += String(format: "%.0f", Double(devueltos) / 1_048_576) + " MB"
                if let a = antes { evento += "; huella antes " + String(format: "%.0f", a) + " MB" }
                evento += ")"
                self.registrar(evento)
            }
        }
    }

    /// R3: dónde queda una posición al reabrir un documento que ahora tiene `paginas` páginas: la misma o, si ya no tiene esa
    /// página, el principio de la última
    static func posicionReabierta(_ p: (pagina: Int, fraccion: CGFloat), paginas: Int) -> (pagina: Int, fraccion: CGFloat) {
        if p.pagina > paginas { return (max(1, paginas), 0) }
        return (max(1, p.pagina), p.fraccion)
    }

    // MARK: - Nitidez (0.19.1, I12; de prueba: se quita en F5 con las líneas «memoria» y «medida»)

    private func medido(_ m: MedidaNitidez) {
        vueltas.anotarPagina(ancho: m.ancho, alto: m.alto, exacta: m.exacta, encogida: m.encogida, usados: m.usados)
        if m.exacta {
            pintadasExactas += 1
            peorAntes = max(peorAntes, m.desvioAntes)
            peorPagina = max(peorPagina, m.desvioPagina)
        } else {
            pintadasEstiradas += 1
        }
        peorLienzo = max(peorLienzo, m.desvioLienzo)
        ultimaMedida = m
    }

    /// Línea «nitidez» del registro, si se pintó algo desde la anterior. La escala al pintar debe ser la de las imágenes (el
    /// zoom por la de la pantalla; si no, la pantalla estira lo pintado). «Sin encajar» dice cuánto se apartarían de un píxel
    /// entero la página, lo desplazado y el hueco de la página web, como en la 0.19; «encajadas», cuánto se apartan ahora
    /// (0,00: caen justas).
    private func escribirNitidez() {
        guard let m = ultimaMedida, pintadasExactas + pintadasEstiradas > 0 else { return }
        let clip = vista.desplazamiento.contentView as? ClipCentrado
        let desplazado = clip?.desvioAntes ?? 0
        var linea = "nitidez: pantalla ×" + String(format: "%.0f", Double(m.pantalla))
        linea += "; al pintar, " + String(format: "%.3f", Double(m.escala)) + " píxeles por punto"
        linea += " (zoom × pantalla: " + String(format: "%.3f", Double(m.esperada))
        linea += "; lo que enseña ctm: " + String(format: "%.3f", Double(m.escalaCTM)) + ")"
        linea += "; páginas pintadas píxel a píxel \(pintadasExactas) veces, estiradas \(pintadasEstiradas)"
        linea += "; peticiones durante el pellizco \(pedidasEnPellizco)"
        linea += "; sin encajar, lo más que se apartarían de un píxel entero: página " + String(format: "%.2f", Double(peorAntes))
        linea += ", desplazamiento " + String(format: "%.2f", Double(desplazado))
        linea += ", hueco " + String(format: "%.2f", Double(desvioHueco)) + " px"
        linea += "; encajadas: página " + String(format: "%.2f", Double(peorPagina))
        linea += ", lienzo " + String(format: "%.2f", Double(peorLienzo)) + " px"
        anotar(linea)
        pintadasExactas = 0
        pintadasEstiradas = 0
        pedidasEnPellizco = 0
        peorAntes = 0
        peorPagina = 0
        peorLienzo = 0
        clip?.desvioAntes = 0
    }

    // MARK: - Registro (R8)

    /// Línea «memoria» del registro: la huella de la app, el cupo y, de cada documento abierto en PDFium, sus páginas leídas
    /// (se cuentan en la cola del motor) y las abiertas. Antes, la línea «nitidez» (0.19.1), si toca.
    private func registrar(_ evento: String) {
        escribirNitidez()
        let lista = pestanas.values.sorted { $0.n < $1.n }
        var docs: [DocumentoPDFium] = []
        var numeros: [Int] = []
        for t in lista {
            if let d = t.documento {
                docs.append(d)
                numeros.append(t.n)
            }
        }
        let vaciadas = lista.count - docs.count     // R3: sin documento en PDFium (vaciadas o reabriéndose)
        MotorPDFium.compartido.en { [weak self] in
            var leidas: [Int] = []
            var abiertas = 0
            for d in docs {
                leidas.append(d.paginasLeidas)
                abiertas += d.paginasAbiertas
            }
            DispatchQueue.main.async { self?.escribir(evento, numeros, leidas, abiertas, vaciadas) }
        }
    }

    private func escribir(_ evento: String, _ numeros: [Int], _ leidas: [Int], _ abiertas: Int, _ vaciadas: Int) {
        let huella = Medidas.memoriaMB().map { String(format: "%.0f MB", $0) } ?? "¿?"
        let usado = String(format: "%.0f", Double(cupo.usado) / 1_048_576)
        var cuentas: [String] = []
        for (i, n) in numeros.enumerated() where i < leidas.count { cuentas.append("\(n):\(leidas[i])") }
        var linea = "memoria \(evento): huella \(huella); cupo \(usado)/256 MB"
        linea += " (\(cupo.cuenta) imágenes, \(cupo.cuentaProtegidas) protegidas)"
        if cupo.pasado > 0 { linea += "; lo protegido no cupo \(cupo.pasado) veces" }
        let leidasTexto = cuentas.isEmpty ? "-" : cuentas.joined(separator: ", ")
        linea += "; pdfium \(numeros.count) docs (leídas \(leidasTexto)); páginas abiertas \(abiertas)"
        linea += "; vaciadas \(vaciadas)"
        let kbTexto = pestanas.values.reduce(0) { $0 + $1.bytesPlegados } / 1024
        if kbTexto > 0 { linea += "; texto \(kbTexto) KB" }     // 0.29, R7
        if letrasRecientes.paginas > 0 {                          // 0.40, R6
            linea += "; letras \(letrasRecientes.paginas) págs. (\((letrasRecientes.bytes + 1023) / 1024) KB)"
        }
        anotar(linea)
        escribirDesglose()
    }

    /// Línea «memoria desglose» (0.20, de prueba: se quita en F5), justo después de cada línea «memoria»: en qué se va la
    /// huella (VISOR.md §9, «Memoria: lo que sobra»). Desde la 0.24, «en uso» = malloc en uso (PDFium y la app) + las
    /// imágenes de página vivas, que van fuera de malloc (el cupo y las que retenga otro). Si lo que sobra está en «malloc
    /// retenida», es memoria ya soltada que el Mac no ha recogido; en «fuera de malloc» (sin las páginas) o en «resto», son
    /// copias o cachés del sistema (CoreGraphics, Core Animation) o lo soltado que el asignador aún aparta.
    private func escribirDesglose() {
        // 0.22.1: las imágenes de página que aún tienen su memoria, y cuántas de ellas están en el cupo; las demás las retiene
        // otro (la vista, macOS) o están de camino entre el motor y el cupo
        let vivas = ImagenesVivas.ahora()
        guard let d = Medidas.desglose(paginas: vivas.bytes) else { return }
        func mb(_ x: Double) -> String { String(format: "%.0f", x) }
        var linea = "memoria desglose: huella " + mb(d.huella) + " MB = anónima " + mb(d.anonima)
        linea += " (en uso " + mb(d.enUso) + " = malloc " + mb(d.mallocEnUso) + " + páginas " + mb(d.paginas)
        linea += "; malloc retenida " + mb(d.mallocRetenida)
        linea += "; fuera de malloc " + mb(d.anonimaFueraDeMalloc) + ") + resto " + mb(d.resto) + " (gráficos y cachés)"
        linea += "; cupo " + mb(Double(cupo.usado) / 1_048_576)
        linea += "; imágenes vivas \(vivas.cuantas) (" + mb(Double(vivas.bytes) / 1_048_576) + " MB), en el cupo \(cupo.cuenta)"
        let sup = Superficies.ahora()       // 0.43.2: de ellas, en IOSurface
        linea += "; en IOSurface \(sup.cuantas) (" + mb(Double(sup.bytes) / 1_048_576) + " MB)"
        linea += "; imágenes llegadas desde la línea anterior \(dibujadas), en camino \(enCamino.count)"
        linea += "; " + lineaFueraDelCupo()      // 0.33
        linea += "; alivio " + (Alivio.disponible ? "encontrado" : "no encontrado")
        anotar(linea)
        dibujadas = 0
    }

    private func anotarReciclado(_ n: Int, _ r: Reciclado, _ antes: Double?, _ despues: Double?) {
        if r.hecho {
            let a = antes.map { String(format: "%.0f", $0) } ?? "¿?"
            let b = despues.map { String(format: "%.0f", $0) } ?? "¿?"
            let devueltos = String(format: "%.0f", Double(r.devueltos) / 1_048_576)
            anotar("memoria reciclar doc=\(n): leídas \(r.leidas); huella \(a) → \(b) MB; devueltos al sistema \(devueltos) MB")
        } else {
            anotar("memoria reciclado omitido doc=\(n): \(r.motivo) (leídas \(r.leidas))")
        }
        cambios = true
    }

    // MARK: - Ayudas

    /// El fichero de {datos} (dentro de la carpeta TCEE) o {ruta} (absoluta), como MesaMac.abrir; solo PDF
    static func fichero(_ c: [String: Any], raiz: URL) -> URL? {
        var url: URL? = nil
        if let rel = c["datos"] as? String, !rel.isEmpty {
            let base = raiz.standardizedFileURL.resolvingSymlinksInPath()
            let u = base.appendingPathComponent(rel).standardizedFileURL.resolvingSymlinksInPath()
            if u.path.hasPrefix(base.path + "/") { url = u }
        } else if let ruta = c["ruta"] as? String, ruta.hasPrefix("/") {
            url = URL(fileURLWithPath: ruta).standardizedFileURL
        }
        guard let f = url, f.pathExtension.lowercased() == "pdf" else { return nil }
        return f
    }

    /// Una entrada del índice como la da MesaMac.indice: {titulo, nivel, pagina}
    static func entrada(_ e: EntradaIndice) -> [String: Any] {
        var d: [String: Any] = ["titulo": e.titulo, "nivel": e.nivel]
        if let destino = e.destino { d["pagina"] = destino.pagina }
        return d
    }

    static func sinDocumento() -> [String: Any] {
        return ["ok": false, "codigo": "sin-documento", "error": "No hay ningún documento a la vista."]
    }
}
