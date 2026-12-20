// Prueba fija del visor propio (0.36; main/VISOR.md §9, «Prueba fija»): siempre lo mismo, para comparar versiones (y, desde
// la 0.37, los dos lienzos) con números que se puedan comparar. La lanza la app al abrirse tras cada instalación (el
// instalador deja ~/.tcee/visor/prueba-fija-pendiente) y también Pruebas › Prueba fija del visor. En un panel suyo, flotante
// y que no se queda con el teclado (el usuario sigue trabajando en otras apps), abre el libro de De Grauwe del corpus
// (~/.tcee/corpus/libro-degrauwe.pdf) con un MesaLectura propio y, con el libro ya preparado y a zoom 1,4: baja de la
// página 1 a la 154 en 17 s (unas 9 por segundo: lo que el usuario bajó deprisa en la prueba de la 0.35), sube igual y hace
// tres veces el pellizco de 1,4 a 8, de 8 a 0,1 y de 0,1 a 1,4; después se queda quieto y lo cierra. Mide por fases la
// memoria (huella, en uso y lo retenido fuera del cupo, sobre lo que había al empezar), los segundos de procesador de toda
// la app (getrusage) y, a grandes rasgos, los del Mac entero (con lo que hagan las demás apps y el sistema, que compone lo
// que se ve) y, de cada racha, los atascos, las vueltas largas, las páginas en blanco y las imágenes que llegaron. Deja una
// línea por fase y una de resumen en mesa.log («prueba fija …») y el resultado en ~/.tcee/visor/pruebas/<fecha>-<versión>.json.
// No vale (y lo dice) si el panel deja de verse más de 1 s (tapado, en otro escritorio) o si el libro no acabó de prepararse
// antes de empezar: la preparación se haría a ratos durante la prueba y los números no serían comparables.
//
// Desde la 0.36.1, en la pantalla más nítida (la primera, de la 0.36, cayó en una de 1 píxel por punto, más ligera que la
// de leer, y dijo ×2 por medir antes de que el panel cambiara de pantalla): el panel se crea ya en ella, la escala se mide
// al empezar los pasos y, antes de medir, unos segundos de calentamiento (bajar un poco, volver y un pellizco corto) para
// que lo que solo cuesta la primera vez no caiga en las fases. La app la lanza a los 15 s de abrirse.
//
// Desde la 0.36.2: con dos pantallas, la de 12:14 cayó otra vez en la ×1 sin que el registro dijera por qué; ahora apunta las
// pantallas que hay, la elegida y dónde quedó el panel (y lo recoloca si no quedó en ella), el panel se encoge si no cabe en
// la pantalla (y lo dice el resultado: `ancho`, `alto`), y si el panel cambia de escala a media prueba, no vale.
//
// Desde la 0.37, una pasada por lienzo: la app lanza la del de ahora y, al acabar, la del lienzo por capas (LienzoCapas),
// cada una con su panel, su MesaLectura y su resultado (`lienzo` en el JSON y en el nombre del fichero).
//
// Los pellizcos son de mentira: cambian el aumento como lo haría el gesto y avisan al visor de que empieza y acaba, pero
// AppKit no sabe que hay un gesto (con el dedo puede ahorrarse algún repintado). Sirven para comparar, no como cifra
// absoluta del gesto. Lo que no depende de AppKit (el plan, las cuentas de cada instante, lo medido y su línea) va aparte,
// para probarlo (PruebasLectura.swift, probarPruebaFija). De prueba: se quita en F5. No depende de TCEE.swift (I2).

import AppKit

/// El plan de la prueba: los pasos, en orden, y las cuentas de cada instante. Sin estado, para probarlo.
enum PlanPrueba {
    static let zoom: CGFloat = 1.4
    static let zoomMaximo: CGFloat = 8
    static let zoomMinimo: CGFloat = 0.1
    static let segundosBajar: Double = 17
    /// Hasta dónde baja, en fracción de lo que se puede bajar: en el libro de De Grauwe (257 páginas), la 154
    static let bajarHasta: CGFloat = 0.6
    static let pausa: Double = 2.5
    static let ciclos = 3
    static let ancho: CGFloat = 1000
    static let alto: CGFloat = 720
    /// Lo más que se espera a que el libro esté preparado (texto y pequeñas) antes de empezar
    static let esperaPreparacion: Double = 40
    /// Las fases, en el orden de las líneas del registro
    static let fases = ["bajar", "subir", "acercar", "alejar", "volver", "quieto"]
    /// 0.36.1: los pasos de calentar llevan esta fase, que no se mide
    static let calentar = ""

    enum Accion: Equatable {
        case esperar
        /// De una fracción a otra de lo que se puede bajar (0: arriba del todo; 1: abajo del todo), a velocidad fija
        case desplazar(desde: CGFloat, hasta: CGFloat)
        /// De un zoom a otro, igual de deprisa en cada duplicación
        case pellizco(desde: CGFloat, hasta: CGFloat)
    }

    struct Paso: Equatable {
        let fase: String
        let segundos: Double
        let accion: Accion
    }

    static func pasos() -> [Paso] {
        var p: [Paso] = [
            // 0.36.1: calentar, sin medir
            Paso(fase: calentar, segundos: 1.5, accion: .desplazar(desde: 0, hasta: 0.04)),
            Paso(fase: calentar, segundos: 1.5, accion: .desplazar(desde: 0.04, hasta: 0)),
            Paso(fase: calentar, segundos: 1, accion: .pellizco(desde: zoom, hasta: 3)),
            Paso(fase: calentar, segundos: 1, accion: .pellizco(desde: 3, hasta: zoom)),
            Paso(fase: calentar, segundos: 2, accion: .esperar),
            Paso(fase: "bajar", segundos: segundosBajar, accion: .desplazar(desde: 0, hasta: bajarHasta)),
            Paso(fase: "bajar", segundos: pausa, accion: .esperar),
            Paso(fase: "subir", segundos: segundosBajar, accion: .desplazar(desde: bajarHasta, hasta: 0)),
            Paso(fase: "subir", segundos: pausa, accion: .esperar),
        ]
        for _ in 0..<ciclos {
            p += [
                Paso(fase: "acercar", segundos: 1.5, accion: .pellizco(desde: zoom, hasta: zoomMaximo)),
                Paso(fase: "acercar", segundos: 2, accion: .esperar),
                Paso(fase: "alejar", segundos: 2.5, accion: .pellizco(desde: zoomMaximo, hasta: zoomMinimo)),
                Paso(fase: "alejar", segundos: 2, accion: .esperar),
                Paso(fase: "volver", segundos: 1.5, accion: .pellizco(desde: zoomMinimo, hasta: zoom)),
                Paso(fase: "volver", segundos: 2, accion: .esperar),
            ]
        }
        p.append(Paso(fase: "quieto", segundos: 6, accion: .esperar))
        return p
    }

    /// La fracción en el instante `t` (s) de un desplazamiento de `desde` a `hasta` que dura `segundos`
    static func fraccion(t: Double, desde: CGFloat, hasta: CGFloat, segundos: Double) -> CGFloat {
        guard segundos > 0 else { return hasta }
        let f = CGFloat(min(1, max(0, t / segundos)))
        return desde + (hasta - desde) * f
    }

    /// El zoom en el instante `t` (s) de un pellizco de `desde` a `hasta` que dura `segundos`
    static func zoomEn(t: Double, desde: CGFloat, hasta: CGFloat, segundos: Double) -> CGFloat {
        guard segundos > 0, desde > 0, hasta > 0 else { return hasta }
        let f = min(1, max(0, t / segundos))
        return desde * CGFloat(pow(Double(hasta / desde), f))
    }
}

/// Lo medido en una fase de la prueba. La memoria, en MB sobre lo que había al empezar; lo retenido, en MB.
struct MedidaFase: Codable, Equatable {
    var nombre: String
    var segundos: Double = 0
    var procesador: Double = 0      // segundos de procesador de toda la app
    var procesadorMac: Double = 0   // los del Mac entero, a grandes rasgos (con las demás apps)
    var huellaMax: Double = 0
    var enUsoMax: Double = 0
    var retenidoMax: Double = 0
    var rachas = 0
    var atascos = 0
    var parado: Double = 0
    var peorAtasco: Double = 0
    var vueltasLargas = 0
    var peorVuelta: Double = 0
    var enBlanco = 0
    var pequenas = 0
    var buenas = 0
    var trozos = 0
    /// 0.38: las vueltas de más de un fotograma y dónde se fue su tiempo (ms): atender (de ello, lo nuestro), pintar el
    /// lienzo, Core Animation y lo demás (antes y después de Core Animation)
    var lentas = 0
    var lentasAtender: Double = 0
    var lentasNuestro: Double = 0
    var lentasDibujo: Double = 0
    var lentasCA: Double = 0
    var lentasOtras: Double = 0

    init(nombre: String) {
        self.nombre = nombre
    }

    /// Lo de una racha que se cerró en esta fase
    mutating func sumar(_ r: MesaLectura.ResumenRacha) {
        rachas += 1
        atascos += r.atascos
        parado += r.parado
        peorAtasco = max(peorAtasco, r.peorAtasco)
        vueltasLargas += r.vueltasLargas
        peorVuelta = max(peorVuelta, r.peorVuelta)
        enBlanco += r.enBlanco
        pequenas += r.pequenas
        buenas += r.buenas
        trozos += r.trozos
        lentas += r.lentas                  // 0.38
        lentasAtender += r.lentasAtender
        lentasNuestro += r.lentasNuestro
        lentasDibujo += r.lentasDibujo
        lentasCA += r.lentasCA
        lentasOtras += r.lentasOtras
    }

    /// Una muestra de la memoria (cada 0,2 s)
    mutating func memoria(huella: Double, enUso: Double, retenido: Double) {
        huellaMax = max(huellaMax, huella)
        enUsoMax = max(enUsoMax, enUso)
        retenidoMax = max(retenidoMax, retenido)
    }
}

/// El resultado de una prueba: lo que se guarda en JSON y lo que se apunta en el registro
struct ResultadoPrueba: Codable, Equatable {
    var version: String
    var lienzo: String
    var fecha: String
    var valida = true
    var motivo = ""
    var zoom = Double(PlanPrueba.zoom)
    var pantalla: Double = 0        // píxeles por punto de la pantalla del panel (0.36.1: medidos al empezar los pasos)
    var nombrePantalla = ""         // 0.36.1
    var ancho = Double(PlanPrueba.ancho)    // 0.36.2: el contenido del panel, en puntos (menos si no cabía)
    var alto = Double(PlanPrueba.alto)
    var cambioPantalla = false      // 0.36.2: el panel cambió de escala a media prueba
    var preparado = false           // si el libro acabó de prepararse antes de empezar
    var esperaInicial: Double = 0   // segundos desde que se abrió el libro hasta empezar
    var baseHuella: Double = 0
    var baseEnUso: Double = 0
    var fases: [MedidaFase] = []
    var quietoHuella: Double = 0
    var quietoEnUso: Double = 0
    var cerradoHuella: Double = 0
    var cerradoEnUso: Double = 0
    var segundosTapado: Double = 0
    // 0.42: cómo estaba el Mac al empezar y al acabar (PruebaFija.estadoMac): el modo de bajo consumo y el calor
    var bajoConsumoAlEmpezar = false
    var bajoConsumoAlAcabar = false
    var calorAlEmpezar = ""
    var calorAlAcabar = ""

    init(version: String, lienzo: String, fecha: String) {
        self.version = version
        self.lienzo = lienzo
        self.fecha = fecha
    }

    var procesador: Double { fases.reduce(0) { $0 + $1.procesador } }
    var procesadorMac: Double { fases.reduce(0) { $0 + $1.procesadorMac } }
    var enUsoMax: Double { fases.map { $0.enUsoMax }.max() ?? 0 }
    var huellaMax: Double { fases.map { $0.huellaMax }.max() ?? 0 }
    var retenidoMax: Double { fases.map { $0.retenidoMax }.max() ?? 0 }
    var atascos: Int { fases.reduce(0) { $0 + $1.atascos } }
    var lentas: Int { fases.reduce(0) { $0 + $1.lentas } }     // 0.38
    var enBlanco: Int { fases.reduce(0) { $0 + $1.enBlanco } }
    var alejar: MedidaFase { fases.first { $0.nombre == "alejar" } ?? MedidaFase(nombre: "alejar") }

    static func mb(_ x: Double) -> String {
        return String(format: "%.0f", x)
    }

    /// Una línea por fase y la del resumen, para mesa.log
    func lineas() -> [String] {
        var l: [String] = []
        for f in fases {
            var s = "prueba fija · \(f.nombre): " + String(format: "%.1f s", f.segundos)
            s += "; procesador " + String(format: "%.1f s", f.procesador) + " (Mac " + String(format: "%.1f s", f.procesadorMac) + ")"
            s += "; memoria máx: huella +" + ResultadoPrueba.mb(f.huellaMax) + " MB, en uso +" + ResultadoPrueba.mb(f.enUsoMax)
            s += ", retenido " + ResultadoPrueba.mb(f.retenidoMax)
            s += "; rachas \(f.rachas): atascos \(f.atascos) (parado " + Medidas.ms(f.parado) + ", peor " + Medidas.ms(f.peorAtasco)
            s += "), vueltas largas \(f.vueltasLargas) (peor " + Medidas.ms(f.peorVuelta) + "), en blanco \(f.enBlanco)"
            s += "; llegaron pequeñas \(f.pequenas), buenas \(f.buenas), trozos \(f.trozos)"
            s += "; vueltas de más de un fotograma \(f.lentas) (atender " + Medidas.ms(f.lentasAtender)
            s += ", nuestro " + Medidas.ms(f.lentasNuestro) + ", pintar el lienzo " + Medidas.ms(f.lentasDibujo)
            s += ", Core Animation " + Medidas.ms(f.lentasCA)
            s += ", lo demás " + Medidas.ms(f.lentasOtras) + ")"
            l.append(s)
        }
        var r = "prueba fija \(version) (lienzo \(lienzo)): " + (valida ? "válida" : "no válida (\(motivo))")
        r += "; procesador " + String(format: "%.1f s", procesador) + " (Mac " + String(format: "%.1f s", procesadorMac) + ")"
        r += "; en uso máx +" + ResultadoPrueba.mb(enUsoMax) + " MB (al empezar " + ResultadoPrueba.mb(baseEnUso) + ")"
        r += ", huella máx +" + ResultadoPrueba.mb(huellaMax) + " (al empezar " + ResultadoPrueba.mb(baseHuella) + ")"
        r += ", retenido máx " + ResultadoPrueba.mb(retenidoMax)
        r += "; alejar: vueltas largas \(alejar.vueltasLargas), peor " + Medidas.ms(alejar.peorVuelta)
        r += "; atascos \(atascos), vueltas de más de un fotograma \(lentas), en blanco \(enBlanco)"
        r += "; al acabar, quieto: huella " + ResultadoPrueba.mb(quietoHuella) + " MB, en uso " + ResultadoPrueba.mb(quietoEnUso)
        r += "; cerrado: huella " + ResultadoPrueba.mb(cerradoHuella) + " MB, en uso " + ResultadoPrueba.mb(cerradoEnUso)
        r += "; pantalla ×" + String(format: "%.0f", pantalla) + (nombrePantalla.isEmpty ? "" : " (\(nombrePantalla))")
        r += ", ventana " + String(format: "%.0f×%.0f", ancho, alto)
        r += ", libro preparado " + (preparado ? "sí" : "no")
        r += " (espera " + String(format: "%.1f s", esperaInicial) + ")"
        r += "; Mac: bajo consumo " + (bajoConsumoAlEmpezar ? "sí" : "no") + " → " + (bajoConsumoAlAcabar ? "sí" : "no")
        r += ", calor " + calorAlEmpezar + " → " + calorAlAcabar      // 0.42
        l.append(r)
        return l
    }
}

/// La prueba en marcha: su panel, su MesaLectura, el reloj que mueve la vista (60 por segundo) y el que mide (5 por segundo)
final class PruebaFija: NSObject {
    static var casa: URL { FileManager.default.homeDirectoryForCurrentUser }
    static var marca: URL { casa.appendingPathComponent(".tcee/visor/prueba-fija-pendiente") }
    static var libro: URL { casa.appendingPathComponent(".tcee/corpus/libro-degrauwe.pdf") }
    static var carpetaResultados: URL { casa.appendingPathComponent(".tcee/visor/pruebas", isDirectory: true) }
    /// 0.37: los lienzos que se prueban (`lienzo` del resultado); desde la 0.42, solo el por capas (TCEE.swift)
    static let lienzoDeAhora = "de ahora"
    static let lienzoPorCapas = "por capas"

    /// 0.42: cómo está el Mac, lo que más cambia lo que tarda el servidor de ventanas (VISOR.md §9, «Resultado de la
    /// 0.41»): el modo de bajo consumo y el calor que dice macOS (normal, algo, mucho, crítico)
    static func estadoMac() -> (bajoConsumo: Bool, calor: String) {
        let p = ProcessInfo.processInfo
        let calor: String
        switch p.thermalState {
        case .nominal: calor = "normal"
        case .fair: calor = "algo"
        case .serious: calor = "mucho"
        case .critical: calor = "crítico"
        @unknown default: calor = "¿?"
        }
        return (bajoConsumo: p.isLowPowerModeEnabled, calor: calor)
    }

    /// Si el instalador la dejó pendiente. La marca se quita al mirarla: una prueba por instalación.
    static func tomarPendiente() -> Bool {
        let fm = FileManager.default
        guard fm.fileExists(atPath: marca.path) else { return false }
        try? fm.removeItem(at: marca)
        return true
    }

    /// Segundos de procesador que lleva gastados la app (todos sus hilos)
    static func procesador() -> Double {
        var uso = rusage()
        guard getrusage(RUSAGE_SELF, &uso) == 0 else { return 0 }
        func s(_ t: timeval) -> Double { Double(t.tv_sec) + Double(t.tv_usec) / 1_000_000 }
        return s(uso.ru_utime) + s(uso.ru_stime)
    }

    /// Los contadores del procesador de todo el Mac (todos los núcleos), en tics del sistema
    struct TicsMac: Equatable {
        var usuario: UInt32 = 0
        var sistema: UInt32 = 0
        var nice: UInt32 = 0
    }

    private static let anfitrion = mach_host_self()

    static func ticsMac() -> TicsMac? {
        var info = host_cpu_load_info_data_t()
        var cuenta = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let r = withUnsafeMutablePointer(to: &info) { puntero -> kern_return_t in
            puntero.withMemoryRebound(to: integer_t.self, capacity: Int(cuenta)) { enteros in
                host_statistics(PruebaFija.anfitrion, HOST_CPU_LOAD_INFO, enteros, &cuenta)
            }
        }
        guard r == KERN_SUCCESS else { return nil }
        // cpu_ticks: usuario, sistema, en reposo y «nice»
        return TicsMac(usuario: info.cpu_ticks.0, sistema: info.cpu_ticks.1, nice: info.cpu_ticks.3)
    }

    /// Segundos de procesador del Mac entre dos lecturas (los contadores son de 32 bits y pueden dar la vuelta)
    static func segundosMac(desde a: TicsMac, hasta b: TicsMac, ticsPorSegundo: Int = sysconf(_SC_CLK_TCK)) -> Double {
        let tics = Double(b.usuario &- a.usuario) + Double(b.sistema &- a.sistema) + Double(b.nice &- a.nice)
        return tics / Double(max(1, ticsPorSegundo))
    }

    /// 0.36.1: cuál de las pantallas, por sus píxeles por punto: la más nítida y, si hay varias, la de la app (`deLaApp`, su
    /// índice). Sin AppKit, para probarlo.
    static func elegirPantalla(escalas: [CGFloat], deLaApp: Int?) -> Int? {
        guard let mejor = escalas.max() else { return nil }
        if let a = deLaApp, a >= 0, a < escalas.count, escalas[a] == mejor { return a }
        return escalas.firstIndex(of: mejor)
    }

    /// 0.36.2: dónde va el contenido del panel, en las coordenadas de todas las pantallas: arriba a la derecha de `zona` (lo
    /// que se ve de la pantalla) y a `margen` de sus bordes, con la barra de título (`titulo`) dentro; si no cabe, más pequeño
    /// y con la misma forma. Sin AppKit, para probarlo.
    static func encajar(tamano: CGSize, titulo: CGFloat, en zona: CGRect, margen: CGFloat = 16) -> CGRect {
        let anchoLibre = max(1, zona.width - 2 * margen)
        let altoLibre = max(1, zona.height - 2 * margen - titulo)
        let f = min(1, anchoLibre / tamano.width, altoLibre / tamano.height)
        let w = (tamano.width * f).rounded(.down)
        let h = (tamano.height * f).rounded(.down)
        return CGRect(x: zona.maxX - margen - w, y: zona.maxY - margen - titulo - h, width: w, height: h)
    }

    /// 0.36.2: las pantallas que hay, para el registro: nombre, escala, tamaño en puntos y dónde está cada una
    static func describir(_ pantallas: [NSScreen]) -> String {
        return pantallas.map { s in
            let f = s.frame
            return "«\(s.localizedName)» ×" + String(format: "%.0f", s.backingScaleFactor)
                + String(format: " %.0f×%.0f en (%.0f, %.0f)", f.width, f.height, f.minX, f.minY)
        }.joined(separator: ", ")
    }

    /// 0.36.1: la pantalla de la prueba: la más nítida (donde se lee) y, entre ellas, la de la ventana de la app
    static func pantallaDePrueba() -> NSScreen? {
        let pantallas = NSScreen.screens
        let ventana = NSApp.windows.first { $0.isVisible && !($0 is NSPanel) }
        let deLaApp = ventana?.screen.flatMap { s in pantallas.firstIndex { $0 == s } }
        guard let i = elegirPantalla(escalas: pantallas.map { $0.backingScaleFactor }, deLaApp: deLaApp) else { return nil }
        return pantallas[i]
    }

    /// La memoria en uso de la app (malloc y las imágenes de página), en MB
    static func enUso() -> Double {
        return Medidas.desglose(paginas: ImagenesVivas.ahora().bytes)?.enUso ?? 0
    }

    private let anotar: (String) -> Void
    private var resultado: ResultadoPrueba
    private let lectura = MesaLectura()
    private var panel: NSPanel?
    private var listo: (() -> Void)?
    private var doc = 0
    private var pasos: [PlanPrueba.Paso] = []
    private var indice = -1
    private var inicioPaso: Double = 0          // ms (Medidas.ahora)
    private var reloj: Timer?
    private var muestras: Timer?
    private var medidas: [String: MedidaFase] = [:]
    private var faseActual = ""
    private var inicioFase: Double = 0
    private var procesadorInicioFase: Double = 0
    private var ticsInicioFase: TicsMac?
    private var abierto: Double = 0             // ms (Medidas.ahora): cuando se abrió el libro
    private static let cadaMuestra: Double = 0.2   // s
    private var fueraBase = 0
    private var tamanoPanel = CGSize(width: PlanPrueba.ancho, height: PlanPrueba.alto)    // 0.36.2: el que cupo
    private var actividad: NSObjectProtocol?
    private var esperaPreparacion: DispatchWorkItem?
    private var empezada = false                // los pasos, una sola vez
    private var acabada = false

    init(version: String, lienzo: String = PruebaFija.lienzoDeAhora, anotar: @escaping (String) -> Void) {
        self.anotar = anotar
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH-mm-ss"
        resultado = ResultadoPrueba(version: version, lienzo: lienzo, fecha: f.string(from: Date()))
        super.init()
    }

    /// Empieza; `listo`, al acabar (bien o mal)
    func empezar(listo: @escaping () -> Void) {
        self.listo = listo
        guard MotorPDFium.disponible else {
            terminar(motivo: "esta app no trae PDFium")
            return
        }
        guard FileManager.default.fileExists(atPath: PruebaFija.libro.path) else {
            terminar(motivo: "no está el libro del corpus (\(PruebaFija.libro.path))")
            return
        }
        actividad = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical],
                                                          reason: "Prueba fija del visor")
        // lo que había al empezar, antes de abrir nada (0.42: también cómo estaba el Mac)
        let mac = PruebaFija.estadoMac()
        resultado.bajoConsumoAlEmpezar = mac.bajoConsumo
        resultado.calorAlEmpezar = mac.calor
        resultado.baseHuella = Medidas.memoriaMB() ?? 0
        resultado.baseEnUso = PruebaFija.enUso()
        fueraBase = lectura.memoriaParaPrueba().fuera
        lectura.anotar = { [weak self] texto in self?.anotar("prueba fija · " + texto) }
        lectura.avisar = { _ in }
        lectura.alCerrarRacha = { [weak self] r in self?.sumarRacha(r) }
        lectura.alAcabarPreparacion = { [weak self] n in self?.preparado(n) }
        lectura.ponerLienzo(porCapas: resultado.lienzo == PruebaFija.lienzoPorCapas)      // 0.37
        lectura.leerMarcasAlAbrir = false       // 0.48: la prueba mide el desplazamiento; las marcas, aparte (VISOR.md §7b)
        crearPanel()
        lectura.abrir(["ruta": PruebaFija.libro.path], raiz: URL(fileURLWithPath: "/")) { [weak self] r in
            guard let self = self else { return }
            guard (r["ok"] as? Bool) == true, let n = r["doc"] as? Int else {
                self.terminar(motivo: "no se pudo abrir el libro: \((r["error"] as? String) ?? "¿?")")
                return
            }
            self.doc = n
            self.abierto = Medidas.ahora()
            _ = self.lectura.marco(["activa": true, "visible": true, "x": 0, "y": 0,
                                    "ancho": Double(self.tamanoPanel.width), "alto": Double(self.tamanoPanel.height)])
            self.lectura.vista.ponerZoom(PlanPrueba.zoom)
            self.lectura.vista.irA(y: 0)
            let espera = DispatchWorkItem { [weak self] in self?.arrancar() }
            self.esperaPreparacion = espera
            DispatchQueue.main.asyncAfter(deadline: .now() + PlanPrueba.esperaPreparacion, execute: espera)
        }
    }

    /// El panel: flotante, en todos los escritorios, sin quedarse con el teclado; arriba a la derecha de la pantalla más
    /// nítida, creado ya ahí (0.36.1: sin cambiar de pantalla después, que obliga a pedir otra vez todas las imágenes)
    private func crearPanel() {
        let estilo: NSWindow.StyleMask = [.titled, .nonactivatingPanel, .utilityWindow]
        let base = NSRect(x: 0, y: 0, width: PlanPrueba.ancho, height: PlanPrueba.alto)
        let titulo = NSWindow.frameRect(forContentRect: base, styleMask: estilo).height - base.height
        let elegida = PruebaFija.pantallaDePrueba() ?? NSScreen.main
        let zona = elegida?.visibleFrame ?? base
        // 0.36.2: si no cabe en la pantalla, más pequeño (con la misma forma)
        let sitio = PruebaFija.encajar(tamano: base.size, titulo: titulo, en: zona)
        tamanoPanel = sitio.size
        resultado.ancho = Double(sitio.width)
        resultado.alto = Double(sitio.height)
        let marco = NSRect(origin: .zero, size: sitio.size)
        let p = NSPanel(contentRect: sitio, styleMask: estilo, backing: .buffered, defer: false)
        p.title = "Prueba fija del visor (lienzo \(resultado.lienzo)): acaba sola; no la muevas ni la tapes"
        p.level = .floating
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.becomesKeyOnlyIfNeeded = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let contenedor = NSView(frame: marco)
        let fondo = NSView(frame: marco)        // hace de página web: el visor va encima
        fondo.autoresizingMask = [.width, .height]
        contenedor.addSubview(fondo)
        p.contentView = contenedor
        lectura.vista.desplazamiento.backgroundColor = NSColor(white: 0.93, alpha: 1)
        lectura.colocar(en: contenedor, web: fondo)
        // 0.36.2: en su sitio, en las coordenadas de todas las pantallas, sin dudas sobre desde dónde se cuenta
        let ventanaEntera = NSWindow.frameRect(forContentRect: sitio, styleMask: estilo)
        p.setFrame(ventanaEntera, display: false)
        p.orderFrontRegardless()
        panel = p
        // 0.36.2: las pantallas, la elegida y dónde quedó; si no quedó en la elegida, otra vez a su sitio
        var linea = "prueba fija: pantallas " + PruebaFija.describir(NSScreen.screens)
        linea += "; elegida «\(elegida?.localizedName ?? "ninguna")»; panel " + String(format: "%.0f×%.0f", sitio.width, sitio.height)
        linea += String(format: " en (%.0f, %.0f)", ventanaEntera.minX, ventanaEntera.minY)
        linea += "; quedó en «\(p.screen?.localizedName ?? "ninguna")» (×" + String(format: "%.0f", p.backingScaleFactor) + ")"
        anotar(linea)
        if let e = elegida, p.screen != e {
            p.setFrame(ventanaEntera, display: true)
            anotar("prueba fija: el panel no quedó en la pantalla elegida; recolocado: ahora en «\(p.screen?.localizedName ?? "ninguna")»"
                   + String(format: " (marco %.0f, %.0f, %.0f×%.0f)", p.frame.minX, p.frame.minY, p.frame.width, p.frame.height))
        }
    }

    /// El libro está preparado (texto y pequeñas en disco): a los 2 s, a empezar
    private func preparado(_ n: Int) {
        guard n == doc, !empezada, !acabada else { return }
        resultado.preparado = true
        esperaPreparacion?.cancel()
        let espera = DispatchWorkItem { [weak self] in self?.arrancar() }
        esperaPreparacion = espera
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: espera)
    }

    private func arrancar() {
        esperaPreparacion?.cancel()
        esperaPreparacion = nil
        guard !acabada, !empezada else { return }
        empezada = true
        resultado.esperaInicial = (Medidas.ahora() - abierto) / 1000
        // 0.36.1: la escala, ya con el panel en su pantalla
        resultado.pantalla = Double(panel?.backingScaleFactor ?? 0)
        resultado.nombrePantalla = panel?.screen?.localizedName ?? ""
        var linea = "prueba fija: empiezan los pasos (zoom \(PlanPrueba.zoom), ventana \(Int(tamanoPanel.width))×\(Int(tamanoPanel.height))"
        linea += ", pantalla ×" + String(format: "%.0f", resultado.pantalla) + " «\(resultado.nombrePantalla)»"
        linea += " de \(NSScreen.screens.count); calentar antes de medir)"
        anotar(linea)
        pasos = PlanPrueba.pasos()
        indice = -1
        siguientePaso()
        let r = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.tic() }
        r.tolerance = 0
        RunLoop.main.add(r, forMode: .common)
        reloj = r
        let m = Timer(timeInterval: PruebaFija.cadaMuestra, repeats: true) { [weak self] _ in self?.medir() }
        RunLoop.main.add(m, forMode: .common)
        muestras = m
    }

    private func siguientePaso() {
        if indice >= 0, indice < pasos.count, case .pellizco = pasos[indice].accion { lectura.vista.alAcabarZoom() }
        indice += 1
        guard indice < pasos.count else {
            acabarPasos()
            return
        }
        let paso = pasos[indice]
        if paso.fase != faseActual { cambiarFase(a: paso.fase) }
        inicioPaso = Medidas.ahora()
        if case .pellizco = paso.accion { lectura.vista.alEmpezarZoom() }
    }

    private func tic() {
        guard !acabada, indice >= 0, indice < pasos.count else { return }
        let paso = pasos[indice]
        let t = (Medidas.ahora() - inicioPaso) / 1000
        switch paso.accion {
        case .esperar:
            break
        case .desplazar(let desde, let hasta):
            let f = PlanPrueba.fraccion(t: t, desde: desde, hasta: hasta, segundos: paso.segundos)
            let maximo = max(0, lectura.vista.lienzo.frame.height - lectura.vista.zonaVisible.height)
            lectura.vista.irA(y: f * maximo)
        case .pellizco(let desde, let hasta):
            lectura.vista.ponerZoom(PlanPrueba.zoomEn(t: t, desde: desde, hasta: hasta, segundos: paso.segundos))
        }
        if t >= paso.segundos { siguientePaso() }
    }

    /// Cierra la fase en curso (tiempo y procesador) y empieza otra ("" para acabar)
    private func cambiarFase(a nueva: String) {
        let ahora = Medidas.ahora()
        let cpu = PruebaFija.procesador()
        let tics = PruebaFija.ticsMac()
        if !faseActual.isEmpty {
            var m = medidas[faseActual] ?? MedidaFase(nombre: faseActual)
            m.segundos += (ahora - inicioFase) / 1000
            m.procesador += cpu - procesadorInicioFase
            if let a = ticsInicioFase, let b = tics { m.procesadorMac += PruebaFija.segundosMac(desde: a, hasta: b) }
            medidas[faseActual] = m
        }
        faseActual = nueva
        inicioFase = ahora
        procesadorInicioFase = cpu
        ticsInicioFase = tics
    }

    private func sumarRacha(_ r: MesaLectura.ResumenRacha) {
        guard !faseActual.isEmpty else { return }
        var m = medidas[faseActual] ?? MedidaFase(nombre: faseActual)
        m.sumar(r)
        medidas[faseActual] = m
    }

    private func medir() {
        if let p = panel, !p.occlusionState.contains(.visible) { resultado.segundosTapado += PruebaFija.cadaMuestra }
        // 0.36.2: si el panel cambia de escala a media prueba (otra pantalla), los números no se pueden comparar
        if let p = panel, resultado.pantalla > 0, Double(p.backingScaleFactor) != resultado.pantalla, !resultado.cambioPantalla {
            resultado.cambioPantalla = true
            anotar("prueba fija: el panel pasó a ×" + String(format: "%.0f", p.backingScaleFactor) + " («\(p.screen?.localizedName ?? "ninguna")»)")
        }
        guard !faseActual.isEmpty else { return }
        let huella = (Medidas.memoriaMB() ?? 0) - resultado.baseHuella
        let enUso = PruebaFija.enUso() - resultado.baseEnUso
        let fuera = Double(max(0, lectura.memoriaParaPrueba().fuera - fueraBase)) / 1_048_576
        var m = medidas[faseActual] ?? MedidaFase(nombre: faseActual)
        m.memoria(huella: huella, enUso: enUso, retenido: fuera)
        medidas[faseActual] = m
    }

    private func acabarPasos() {
        cambiarFase(a: "")
        reloj?.invalidate()
        reloj = nil
        resultado.quietoHuella = Medidas.memoriaMB() ?? 0
        resultado.quietoEnUso = PruebaFija.enUso()
        if let capas = lectura.vista.lienzo as? LienzoCapas {      // 0.37: que el lienzo por capas tenía sus vistas
            let c = capas.cuentaVistas
            anotar("prueba fija: al acabar, vistas de página \(c.vistas), con imagen \(c.conImagen), de trozo \(c.trozos)")
        }
        _ = lectura.cerrar(doc)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self = self else { return }
            self.resultado.cerradoHuella = Medidas.memoriaMB() ?? 0
            self.resultado.cerradoEnUso = PruebaFija.enUso()
            self.terminar(motivo: "")
        }
    }

    private func terminar(motivo: String) {
        guard !acabada else { return }
        acabada = true
        reloj?.invalidate()
        reloj = nil
        muestras?.invalidate()
        muestras = nil
        esperaPreparacion?.cancel()
        esperaPreparacion = nil
        if !motivo.isEmpty {
            resultado.valida = false
            resultado.motivo = motivo
        } else if resultado.cambioPantalla {
            resultado.valida = false
            resultado.motivo = "el panel cambió de pantalla a media prueba"
        } else if !resultado.preparado {
            resultado.valida = false
            resultado.motivo = "el libro no acabó de prepararse en " + String(format: "%.0f s", PlanPrueba.esperaPreparacion)
        } else if resultado.segundosTapado > 1 {
            resultado.valida = false
            resultado.motivo = "el panel no se vio " + String(format: "%.1f s", resultado.segundosTapado)
        }
        resultado.fases = PlanPrueba.fases.compactMap { medidas[$0] }
        let mac = PruebaFija.estadoMac()        // 0.42
        resultado.bajoConsumoAlAcabar = mac.bajoConsumo
        resultado.calorAlAcabar = mac.calor
        for l in resultado.lineas() { anotar(l) }
        if let url = guardar() { anotar("prueba fija: resultado en \(url.path)") }
        lectura.retirar()
        panel?.orderOut(nil)
        panel = nil
        if let a = actividad { ProcessInfo.processInfo.endActivity(a) }
        actividad = nil
        let fin = listo
        listo = nil
        fin?()
    }

    private func guardar() -> URL? {
        let fm = FileManager.default
        try? fm.createDirectory(at: PruebaFija.carpetaResultados, withIntermediateDirectories: true)
        let lienzo = resultado.lienzo == PruebaFija.lienzoPorCapas ? "capas" : "ahora"      // 0.37
        let url = PruebaFija.carpetaResultados.appendingPathComponent(resultado.fecha + "-" + resultado.version + "-" + lienzo + ".json")
        let codificador = JSONEncoder()
        codificador.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let datos = try? codificador.encode(resultado), (try? datos.write(to: url, options: .atomic)) != nil else {
            return nil
        }
        return url
    }
}
