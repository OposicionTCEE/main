// Visor propio de la Mesa · Medidas (main/VISOR.md §9). Desde la 0.15.
//
// Lo que usan las medidas de fluidez y memoria del registro de la Mesa: primero para el visor de Apple (el listón, 0.15) y
// después, con las mismas definiciones, para el propio. Reloj, memoria del proceso, percentiles, rachas de desplazamiento,
// la medida de una selección y un acumulador de tiempos de dibujo que se alimenta desde varios hilos.
// Invariante I2: no depende de TCEE.swift ni de PDFKit; devuelve textos y quien los apunta en el registro es la app.

import Foundation

enum Medidas {
    /// Milisegundos desde que arrancó el Mac: el mismo reloj que NSEvent.timestamp y ProcessInfo.systemUptime, que no salta.
    static func ahora() -> Double {
        return ProcessInfo.processInfo.systemUptime * 1000
    }

    /// Memoria del proceso en MB: phys_footprint, la que enseña el Monitor de Actividad. nil si el sistema no la da.
    static func memoriaMB() -> Double? {
        guard let info = infoVM() else { return nil }
        return Double(info.phys_footprint) / 1_048_576
    }

    private static func infoVM() -> task_vm_info_data_t? {
        var info = task_vm_info_data_t()
        var cuenta = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let r = withUnsafeMutablePointer(to: &info) { puntero -> kern_return_t in
            puntero.withMemoryRebound(to: integer_t.self, capacity: Int(cuenta)) { enteros in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), enteros, &cuenta)
            }
        }
        guard r == KERN_SUCCESS else { return nil }
        return info
    }

    /// Cómo se reparte la huella, en MB (0.20, para la línea «memoria desglose» del registro; de prueba, se quita en F5).
    /// La huella es sobre todo memoria anónima (`internal` más `compressed`: la que la app pide sin fichero detrás), y de
    /// ella, la de malloc (en uso, o soltada y aún no devuelta al sistema) y, desde la 0.24, la de las imágenes de página,
    /// que se pide al sistema sin pasar por malloc; lo demás de la huella, sobre todo memoria de gráficos que el sistema
    /// apunta a la app (lo que pinta Core Animation) y memoria «purgable» de cachés.
    struct Desglose {
        var huella: Double
        var anonima: Double
        var mallocEnUso: Double
        var mallocReservada: Double
        /// Las imágenes de página aún vivas (0.24: fuera de malloc). Lo dice quien llama: Medidas no las cuenta.
        var paginas: Double = 0
        /// Lo que la app usa de verdad: malloc en uso y las imágenes de página (la meta de la puerta 2, VISOR.md §9)
        var enUso: Double { mallocEnUso + paginas }
        /// Lo que malloc tiene soltado y aún no ha devuelto al sistema
        var mallocRetenida: Double { max(0, mallocReservada - mallocEnUso) }
        /// Memoria anónima que no lleva malloc ni son imágenes de página (reservas directas de CoreGraphics, Core
        /// Animation u otras bibliotecas)
        var anonimaFueraDeMalloc: Double { max(0, anonima - mallocReservada - paginas) }
        /// Lo demás de la huella: gráficos (IOSurface) y cachés purgables, sobre todo
        var resto: Double { max(0, huella - anonima) }
    }

    /// `paginas`: los bytes de las imágenes de página vivas (`ImagenesVivas`), que desde la 0.24 están fuera de malloc.
    static func desglose(paginas: Int = 0) -> Desglose? {
        guard let info = infoVM() else { return nil }
        var estadistica = malloc_statistics_t()
        malloc_zone_statistics(nil, &estadistica)      // nil: todas las zonas de malloc
        let mb = 1_048_576.0
        return Desglose(huella: Double(info.phys_footprint) / mb,
                        anonima: Double(info.internal + info.compressed) / mb,
                        mallocEnUso: Double(estadistica.size_in_use) / mb,
                        mallocReservada: Double(estadistica.size_allocated) / mb,
                        paginas: Double(paginas) / mb)
    }

    /// Percentil p (de 0 a 100) de unos valores ya ordenados, con interpolación lineal entre los dos vecinos (como numpy).
    static func percentil(_ ordenados: [Double], _ p: Double) -> Double? {
        guard let primero = ordenados.first else { return nil }
        if ordenados.count == 1 { return primero }
        let posicion = (p / 100) * Double(ordenados.count - 1)
        let i = Int(posicion.rounded(.down))
        if i >= ordenados.count - 1 { return ordenados[ordenados.count - 1] }
        let fraccion = posicion - Double(i)
        return ordenados[i] + (ordenados[i + 1] - ordenados[i]) * fraccion
    }

    /// Un tiempo con un decimal: «3.1 ms» (con punto: el registro se lee con programas).
    static func ms(_ x: Double) -> String {
        return String(format: "%.1f ms", x)
    }

    /// «n=12, p50 3.1 ms, p95 9.8 ms, peor 14.0 ms», o «n=0» si no hay valores.
    static func resumen(_ valores: [Double]) -> String {
        guard !valores.isEmpty else { return "n=0" }
        let o = valores.sorted()
        let p50 = percentil(o, 50) ?? 0
        let p95 = percentil(o, 95) ?? 0
        return "n=\(o.count), p50 \(ms(p50)), p95 \(ms(p95)), peor \(ms(o[o.count - 1]))"
    }

    /// 0.31: la línea del registro que dice si la app arrancó con el ajuste de malloc que devuelve en el acto al sistema la
    /// memoria soltada (`MallocSpaceEfficient=1`; lo pone Info.plist con `LSEnvironment`; VISOR.md §9, «Memoria apartada:
    /// medida en el Mac»). malloc lo lee al arrancar el proceso y solo con «1»; si falta, la app no se abrió con macOS
    /// (Dock, Finder, `open` o la tarea de instalar), sino, por ejemplo, lanzando el programa directamente.
    static func lineaMalloc(_ entorno: [String: String]) -> String {
        guard let valor = entorno["MallocSpaceEfficient"] else {
            return "memoria malloc: sin MallocSpaceEfficient, como viene (la app no se abrió desde el Dock, el Finder o open)"
        }
        if valor == "1" {
            return "memoria malloc: MallocSpaceEfficient=1 puesto al arrancar (Info.plist, LSEnvironment)"
        }
        return "memoria malloc: MallocSpaceEfficient=\(valor), no lo activa (malloc solo lo activa con 1)"
    }
}

/// Una racha de desplazamiento o de zoom: los cambios de la parte visible del documento, hasta que pasan 600 ms sin ninguno.
/// Un hueco largo entre dos cambios seguidos, con el dedo o la inercia moviendo la página, es un tirón.
struct SesionDesplazamiento {
    static let umbralTiron: Double = 50     // ms entre dos cambios seguidos
    static let fin: Double = 600            // ms sin cambios que cierran la racha
    let inicio: Double
    let paginaInicial: Int
    private(set) var ultimo: Double
    private(set) var paginaFinal: Int
    private(set) var cambios = 1
    private(set) var peorHueco: Double = 0
    private(set) var tirones = 0

    init(ms: Double, pagina: Int) {
        inicio = ms
        ultimo = ms
        paginaInicial = pagina
        paginaFinal = pagina
    }

    mutating func anotar(ms: Double, pagina: Int) {
        let hueco = ms - ultimo
        if hueco > peorHueco { peorHueco = hueco }
        if hueco > SesionDesplazamiento.umbralTiron { tirones += 1 }
        ultimo = ms
        paginaFinal = pagina
        cambios += 1
    }

    var duracion: Double { return ultimo - inicio }

    /// «2.4 s, 143 cambios, peor hueco 81.0 ms, tirones (> 50 ms): 3, páginas 1→37»
    var resumen: String {
        let segundos = String(format: "%.1f s", duracion / 1000)
        return "\(segundos), \(cambios) cambios, peor hueco \(Medidas.ms(peorHueco)), tirones (> 50 ms): \(tirones), páginas \(paginaInicial)→\(paginaFinal)"
    }
}

/// Atascos del hilo principal (0.25; VISOR.md §9, «Medidas que faltan para la puerta 2»): mientras dura una racha de
/// desplazamiento, un temporizador cada 8 ms en el bucle principal, también mientras se arrastra (modos comunes). Si una
/// vuelta llega más de un fotograma tarde (16,7 ms: la pantalla va a 60 Hz), el hilo principal estuvo parado: un atasco. Los
/// «tirones» de `SesionDesplazamiento` no sirven para esto: cuentan también las pausas entre dos gestos. Igual para los dos
/// visores. Solo en el hilo principal. De prueba: se quita en F5.
final class VigiaAtascos {
    static let periodo: Double = 8                  // ms entre vueltas
    static let umbral: Double = 1000.0 / 60         // ms de retraso: un fotograma
    private var reloj: Timer?
    private var ultimo: Double = 0
    private(set) var atascos = 0
    private(set) var peor: Double = 0               // el mayor retraso, en ms
    private(set) var parado: Double = 0             // la suma de los retrasos de los atascos, en ms

    /// Empieza a vigilar desde `ahora` (ms de Medidas.ahora()), con las cuentas a cero; si ya vigilaba, sigue como estaba.
    func empezar(ahora: Double) {
        guard reloj == nil else { return }
        reiniciar(ahora: ahora)
        let r = Timer(timeInterval: VigiaAtascos.periodo / 1000, repeats: true) { [weak self] _ in
            self?.vuelta(ahora: Medidas.ahora())
        }
        r.tolerance = 0
        RunLoop.main.add(r, forMode: .common)
        reloj = r
    }

    /// Deja de vigilar; las cuentas se quedan hasta el próximo `empezar`.
    func parar() {
        reloj?.invalidate()
        reloj = nil
    }

    func reiniciar(ahora: Double) {
        ultimo = ahora
        atascos = 0
        peor = 0
        parado = 0
    }

    /// Una vuelta del temporizador en el instante `ahora` (ms)
    func vuelta(ahora: Double) {
        let retraso = ahora - ultimo - VigiaAtascos.periodo
        if retraso > peor { peor = retraso }
        if retraso > VigiaAtascos.umbral {
            atascos += 1
            parado += retraso
        }
        ultimo = ahora
    }

    /// «atascos (> 16.7 ms): 2, parado 60.0 ms, peor retraso 34.0 ms»
    var resumen: String {
        return "atascos (> 16.7 ms): \(atascos), parado \(Medidas.ms(parado)), peor retraso \(Medidas.ms(peor))"
    }
}

/// Un arrastre para seleccionar texto: cuánto espera cada evento del ratón antes de llegar a la app y cuánto tarda el visor en
/// poner al día la selección después de recibirlo.
struct MedidaSeleccion {
    var espera: [Double] = []
    var procesado: [Double] = []
    var ultimoEvento: Double?

    var resumen: String {
        return "visor \(Medidas.resumen(procesado)); espera del evento \(Medidas.resumen(espera))"
    }
}

/// Tiempos de dibujo que llegan de varios hilos (PDFKit dibuja cada mosaico fuera del hilo principal), separados por escala:
/// a 0,5 o más, la página en la vista; por debajo, las miniaturas.
final class AcumuladorDibujos {
    static let escalaMinimaVista: Double = 0.5
    private let cerrojo = NSLock()
    private var vista: [Double] = []
    private var miniaturas: [Double] = []
    private var primero: (doc: Int, desde: Double)?

    /// Apunta un dibujo. Si es el primero en la vista tras pedir abrir un documento, devuelve la línea para el registro.
    func anotar(ms: Double, escala: Double, fin: Double) -> String? {
        cerrojo.lock()
        defer { cerrojo.unlock() }
        guard escala >= AcumuladorDibujos.escalaMinimaVista else {
            miniaturas.append(ms)
            return nil
        }
        vista.append(ms)
        guard let p = primero else { return nil }
        primero = nil
        return "medida primer dibujo doc=\(p.doc): \(Medidas.ms(fin - p.desde)) desde que se pidió abrir"
    }

    /// El próximo dibujo en la vista será el primero del documento doc, que se pidió abrir en el instante desde (ms).
    func esperarPrimero(doc: Int, desde: Double) {
        cerrojo.lock()
        primero = (doc: doc, desde: desde)
        cerrojo.unlock()
    }

    /// Los dibujos apuntados desde la última vez, y los olvida.
    func vaciar() -> (vista: [Double], miniaturas: [Double]) {
        cerrojo.lock()
        defer { cerrojo.unlock() }
        let r = (vista: vista, miniaturas: miniaturas)
        vista = []
        miniaturas = []
        return r
    }
}
