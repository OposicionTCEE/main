// Motor del visor propio de la Mesa: la única puerta a PDFium (main/VISOR.md §4, invariante I1). Desde la 0.16; documentos y
// letras desde la 0.17; enlaces, índice y búsqueda (con Busqueda.swift) desde la 0.18; desde la 0.19, la memoria de F2
// (VISOR.md §9, «Memoria»): páginas leídas y reciclado (R2), páginas abiertas solo las visibles (R5) y la imagen ligera de
// una página para la vista de lectura. Desde la 0.24, la memoria de esas imágenes se pide directamente al sistema
// (`MemoriaPagina`) y vuelve a él en cuanto se suelta la imagen. Las letras, como las dibuja PDFium: las más negras de la
// 0.32 (`Grises`) se quitaron en la 0.33, a petición del usuario (VISOR.md §2). Desde la 0.43, las imágenes de página y de
// los trozos tienen las filas alineadas como pide la memoria de la tarjeta gráfica (`filaAlineada`) y van en sRGB
// (`espacioColor`): así Core Animation puede enseñarlas sin copiarlas ni convertirlas en el hilo principal (VISOR.md §9,
// «Atascos del lienzo por capas: lo que hacen otros»). No bastó: desde la 0.43.2, con el lienzo por capas, las buenas y los
// trozos se dibujan directamente en una IOSurface (`MapaMotor`, `SuperficiePagina`), que la capa enseña tal cual
// (`Superficies`; VISOR.md §9, «IOSurface y la memoria: lo que hacen otros»).
//
// Todas las llamadas a FPDF_* van por `cola`, una DispatchQueue serie propia, porque PDFium no es seguro entre hilos. Nunca se
// hace `sync` a esa cola desde ella misma ni desde el hilo principal en caminos de dibujo: solo las pruebas esperan
// (`esperando`). Desde la 0.17 hay documentos abiertos que duran (`DocumentoPDFium`): se abren en la cola con `abrir`, cada
// método suyo se llama también en la cola (dentro de `en` o de `esperando`; lo vigila dispatchPrecondition) y se cierran
// con `cerrar()` o, si nadie lo hizo, al soltarlos (deinit, que manda el cierre a la cola). Cada método carga la página que
// necesita y la suelta, salvo las que la vista pide tener abiertas (R5: las visibles), que se cierran al dejar de pedirlas,
// al reciclar y al cerrar.
//
// PDFium llega como el módulo de C `CPDFium`, que el instalador arma con las cabeceras del paquete y enlaza con
// libpdfium.dylib (scripts/instalar_app.sh, app/mac/pdfium.conf). Si la app se fabrica sin él (Mac sin chip de Apple, o el
// paquete falta o no coincide con su suma), este fichero compila igual (I8): `MotorPDFium.disponible` es false y abrir un
// documento devuelve `.sinPDFium`. Cada método tiene una sola firma, con las dos ramas dentro del cuerpo, para que las dos
// fabricaciones compilen lo mismo. No depende de TCEE.swift (I2): lo que necesita de la app entra por parámetros.

import Foundation
import CoreGraphics
import IOSurface
#if canImport(CPDFium)
import CPDFium
#endif

/// Lo que sale de dibujar una página con PDFium. Cajas y tamaños en puntos; el mapa de bits, en píxeles.
struct PaginaDibujada {
    let paginas: Int          // del documento
    let pagina: Int           // la dibujada, desde 1
    let caja: CGRect          // caja efectiva (CropBox ∩ MediaBox), en espacio PDF (VISOR.md §5)
    let giro: Int             // /Rotate normalizado, en grados (0, 90, 180 o 270)
    let tamano: CGSize        // página vista (FPDF_GetPageWidthF y FPDF_GetPageHeightF)
    let letras: Int           // FPDFText_CountChars
    let escala: Double        // la usada (menor que la pedida si la página no cabía en ladoMaximo)
    let ancho: Int            // del mapa de bits
    let alto: Int
    let msDibujo: Double      // lo que tarda FPDF_RenderPageBitmap
    let tinta: Double         // fracción de píxeles que no son blancos (0…1)
    let cajaTinta: CGRect?    // recuadro de esos píxeles, con el origen arriba a la izquierda; nil si no hay ninguno
    let imagen: CGImage?      // solo si se pidió
}

/// Una letra de una página tal como la ve PDFium (0.17). Cajas y origen en el espacio PDF de la página (VISOR.md §5).
struct LetraPDF: Equatable {
    let codigo: UInt32        // FPDFText_GetUnicode: Unicode, o 0 si PDFium no sabe cuál es; 2 es el guion de fin de renglón
    let caja: CGRect          // FPDFText_GetCharBox: la del dibujo de la letra; plana en los espacios y vacía en las generadas
    let cajaHolgada: CGRect   // FPDFText_GetLooseCharBox: todo el alto de la fuente y todo el avance
    let origen: CGPoint       // FPDFText_GetCharOrigin: el punto de partida de la letra sobre la línea base
    let generada: Bool        // FPDFText_IsGenerated: no está en el PDF; PDFium la añade (saltos de renglón, espacios en huecos)
    let guion: Bool           // FPDFText_IsHyphen: guion que parte una palabra a final de renglón
    let errorUnicode: Bool    // FPDFText_HasUnicodeMapError: el PDF no dice bien qué letra es
    let angulo: Float         // FPDFText_GetCharAngle, en radianes (0 ≤ ángulo < 2π)
    let tamano: Double        // FPDFText_GetFontSize, en puntos (1 en las generadas)

    var escalar: Unicode.Scalar? { Unicode.Scalar(codigo) }
}

/// Las letras de una página, en el orden de lectura de PDFium, con su geometría (0.17).
struct TextoPagina {
    let pagina: Int           // desde 1
    let geometria: GeometriaPagina
    let letras: [LetraPDF]

    var generadas: Int { letras.reduce(0) { $0 + ($1.generada ? 1 : 0) } }
    var guiones: Int { letras.reduce(0) { $0 + ($1.guion ? 1 : 0) } }
    var erroresUnicode: Int { letras.reduce(0) { $0 + ($1.errorUnicode ? 1 : 0) } }
}

/// Un sitio de este documento al que lleva un enlace o una entrada del índice (0.18): la página, desde 1, y el punto, en
/// espacio PDF, si el destino lo dice (/XYZ; cada coordenada puede faltar). Desde la 0.47, también el borde de arriba de los
/// /FitH y /FitBH (y), el izquierdo de los /FitV y /FitBV (x) y la esquina de arriba a la izquierda de los /FitR (x e y).
struct DestinoPDF: Equatable {
    let pagina: Int
    let x: CGFloat?
    let y: CGFloat?
}

/// Adónde lleva un enlace del fichero (0.18).
enum AccionEnlace: Equatable {
    case pagina(DestinoPDF)
    case uri(String)
    case otra(String)         // otro PDF, abrir un programa, un PDF incrustado…: no se sigue; el texto dice cuál
}

/// Un enlace que trae el fichero (una anotación /Link), con su recuadro en espacio PDF (0.18). Los que detecta PDFium en el
/// texto (FPDFLink_LoadWebLinks) no se usan: serían otro detector (VISOR.md §7).
struct EnlacePDF: Equatable {
    let caja: CGRect
    let accion: AccionEnlace

    /// Si la Mesa lo sigue: los de otra página del documento y los http, https y file (como MesaMac.esquemaPermitido; el
    /// usuario, 8/12/2026: ni teléfono ni correo).
    var seSigue: Bool {
        switch accion {
        case .pagina: return true
        case .uri(let u):
            let esquema = u.split(separator: ":", maxSplits: 1).first.map { $0.lowercased() } ?? ""
            return u.contains(":") && ["http", "https", "file"].contains(esquema)
        case .otra: return false
        }
    }
}

/// Una entrada del índice del PDF (sus marcadores), en orden y con su nivel (0: el primero), como MesaMac.indice (0.18).
struct EntradaIndice: Equatable {
    let titulo: String
    let nivel: Int
    let destino: DestinoPDF?  // nil si no lleva a una página de este documento
}

/// Tamaño y fecha de modificación de un fichero (0.19, R2): si cambian, el documento abierto ya no es el del disco y no se
/// recicla.
struct HuellaFichero: Equatable {
    let bytes: Int64
    let fecha: Date

    static func de(_ url: URL) -> HuellaFichero? {
        guard let a = try? FileManager.default.attributesOfItem(atPath: url.path),
              let n = a[.size] as? NSNumber,
              let f = a[.modificationDate] as? Date else { return nil }
        return HuellaFichero(bytes: n.int64Value, fecha: f)
    }
}

/// Lo que pasó al intentar reciclar un documento (0.19, R2), para el registro.
struct Reciclado {
    let hecho: Bool
    let leidas: Int           // páginas leídas que llevaba
    let motivo: String        // si no se hizo
    let devueltos: Int        // bytes devueltos al sistema después (malloc_zone_pressure_relief)
}

/// Devuelve al sistema la memoria que el asignador del Mac guarda ya soltada (malloc_zone_pressure_relief en todas las zonas).
/// Se busca por nombre para no depender de cómo importe Swift <malloc/malloc.h>. Devuelve los bytes devueltos (0 si no está).
enum Alivio {
    private typealias Funcion = @convention(c) (UnsafeMutableRawPointer?, Int) -> Int
    private static let funcion: Funcion? = {
        guard let todas = UnsafeMutableRawPointer(bitPattern: -2),          // RTLD_DEFAULT
              let f = dlsym(todas, "malloc_zone_pressure_relief") else { return nil }
        return unsafeBitCast(f, to: Funcion.self)
    }()

    static func devolver() -> Int {
        guard let f = funcion else { return 0 }
        return f(nil, 0)
    }
}

enum FalloMotor: Error, Equatable, CustomStringConvertible {
    case sinPDFium
    case abrir(codigo: Int)   // FPDF_GetLastError
    case pagina(Int)
    case mapaDeBits(ancho: Int, alto: Int)
    case cerrado              // el documento ya se cerró (0.17)
    case texto(pagina: Int)   // FPDFText_LoadPage falló (0.17)

    var description: String {
        switch self {
        case .sinPDFium: return "la app se fabricó sin PDFium"
        case .abrir(let codigo): return "no se pudo abrir (\(FalloMotor.textoError(codigo)))"
        case .pagina(let n): return "no se pudo cargar la página \(n)"
        case .mapaDeBits(let ancho, let alto): return "no se pudo crear el mapa de bits de \(ancho)×\(alto)"
        case .cerrado: return "el documento ya está cerrado"
        case .texto(let n): return "no se pudo leer el texto de la página \(n)"
        }
    }

    /// Los códigos de FPDF_GetLastError (fpdfview.h), en palabras.
    static func textoError(_ codigo: Int) -> String {
        switch codigo {
        case 1: return "error 1: desconocido"
        case 2: return "error 2: no se encuentra o no se puede leer el fichero"
        case 3: return "error 3: no es un PDF o está dañado"
        case 4: return "error 4: pide contraseña"
        case 5: return "error 5: seguridad que PDFium no admite"
        case 6: return "error 6: página no encontrada"
        default: return "error \(codigo)"
        }
    }
}

/// La memoria de las imágenes de página (0.24): se pide directamente al sistema (`mmap`) y se le devuelve en el acto al
/// soltar la imagen (`munmap`), sin pasar por malloc, que a veces guardaba lo soltado un rato y lo seguía contando en la huella
/// (VISOR.md §9, «Lo soltado en la 0.23.1»). Llega alineada a página y a ceros: el sistema la borra antes de darla.
enum MemoriaPagina {
    /// `bytes` de memoria nueva, o nil si el sistema no la da. Se devuelve con `soltar`, con los mismos `bytes`.
    static func reservar(_ bytes: Int) -> UnsafeMutableRawPointer? {
        guard let memoria = mmap(nil, max(bytes, 1), PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0),
              memoria != UnsafeMutableRawPointer(bitPattern: -1)      // MAP_FAILED
        else { return nil }
        return memoria
    }

    /// Devuelve al sistema la memoria de `reservar`: deja de contar en la huella en ese mismo momento.
    static func soltar(_ memoria: UnsafeMutableRawPointer, _ bytes: Int) {
        munmap(memoria, max(bytes, 1))
    }
}

/// 0.43.2: las IOSurface de las imágenes de página: memoria que el servidor de ventanas lee tal cual, sin que Core Animation
/// copie ni convierta la imagen en el hilo principal (los atascos del lienzo por capas; VISOR.md §9, «IOSurface y la memoria:
/// lo que hacen otros»). En el MacBook Air no es otra memoria: el procesador y la tarjeta gráfica comparten la misma.
enum SuperficiePagina {
    /// 'BGRA' en memoria, como los mapas de PDFium (FPDFBitmap_BGRA) y las imágenes del motor
    static let formato: UInt32 = 0x42475241
    /// La clave con que se marca el espacio de color de una superficie (como WebKit, con la lista de CGColorSpace)
    static let claveColor = "IOSurfaceColorSpace" as CFString

    /// Una superficie nueva de `ancho` × `alto` píxeles, con las filas alineadas como las pide (`MotorPDFium.filaAlineada`) y
    /// marcada sRGB; nil si el sistema no la da (quien llama dibuja entonces en memoria nuestra, como antes)
    static func crear(ancho: Int, alto: Int) -> IOSurfaceRef? {
        guard ancho > 0, alto > 0 else { return nil }
        let fila = MotorPDFium.filaAlineada(ancho: ancho)
        let propiedades: [String: Any] = [
            kIOSurfaceWidth as String: ancho,
            kIOSurfaceHeight as String: alto,
            kIOSurfaceBytesPerElement as String: 4,
            kIOSurfaceBytesPerRow as String: fila,
            kIOSurfaceAllocSize as String: IOSurfaceAlignProperty(kIOSurfaceAllocSize, fila * alto),
            kIOSurfacePixelFormat as String: formato,
        ]
        guard let s = IOSurfaceCreate(propiedades as CFDictionary) else { return nil }
        let color: CFTypeRef = MotorPDFium.espacioColor.copyPropertyList() ?? CGColorSpace.sRGB
        IOSurfaceSetValue(s, claveColor, color)
        return s
    }
}

/// 0.43.2: quien tiene la superficie de una imagen del motor: el proveedor de datos de la imagen, que vive lo que ella. Al
/// soltarse, la imagen deja de estar apuntada en `Superficies` y la superficie se suelta (si el servidor de ventanas aún la
/// enseña, la suelta él al dejar de hacerlo). Hasta la 0.54 contaba también en `ImagenesVivas`, una medida de prueba que se
/// quitó en F5.
final class DuenoSuperficie {
    let superficie: IOSurfaceRef
    let bytes: Int
    /// La imagen y su proveedor, para borrarla de `Superficies` al soltarse (los pone `Superficies.apuntar`)
    var imagen: ObjectIdentifier?
    var proveedor: ObjectIdentifier?

    init(_ s: IOSurfaceRef) {
        superficie = s
        bytes = IOSurfaceGetAllocSize(s)
    }

    deinit {
        if let i = imagen, let p = proveedor { Superficies.borrar(i, proveedor: p) }
    }
}

/// 0.43.2: de cada imagen del motor dibujada en una IOSurface, su superficie, para que el lienzo por capas se la dé a su capa
/// en vez de la imagen (`VistaPagina.contenido`). Se busca por la imagen y se comprueba su proveedor de datos: una entrada
/// solo vale para la imagen con la que se apuntó, aunque otra caiga después en la misma dirección de memoria. Se borra al
/// soltarse la imagen (DuenoSuperficie). Desde cualquier hilo: con candado.
enum Superficies {
    private struct Apunte {
        let proveedor: ObjectIdentifier
        let superficie: IOSurfaceRef
        let bytes: Int
    }
    private static let candado = NSLock()
    private static var apuntes: [ObjectIdentifier: Apunte] = [:]

    /// La superficie de una imagen, o nil si no se dibujó en una
    static func de(_ imagen: CGImage) -> IOSurfaceRef? {
        candado.lock()
        let a = apuntes[ObjectIdentifier(imagen)]
        candado.unlock()
        guard let apunte = a, let p = imagen.dataProvider, ObjectIdentifier(p) == apunte.proveedor else { return nil }
        return apunte.superficie
    }

    /// Las superficies apuntadas ahora, en número y bytes (para el registro)
    static func ahora() -> (cuantas: Int, bytes: Int) {
        candado.lock()
        defer { candado.unlock() }
        return (apuntes.count, apuntes.values.reduce(0) { $0 + $1.bytes })
    }

    fileprivate static func apuntar(_ imagen: CGImage, _ dueno: DuenoSuperficie) {
        guard let p = imagen.dataProvider else { return }
        let i = ObjectIdentifier(imagen)
        let idp = ObjectIdentifier(p)
        dueno.imagen = i
        dueno.proveedor = idp
        candado.lock()
        apuntes[i] = Apunte(proveedor: idp, superficie: dueno.superficie, bytes: dueno.bytes)
        candado.unlock()
    }

    fileprivate static func borrar(_ imagen: ObjectIdentifier, proveedor: ObjectIdentifier) {
        candado.lock()
        if apuntes[imagen]?.proveedor == proveedor { apuntes.removeValue(forKey: imagen) }
        candado.unlock()
    }
}

/// 0.43.2: el mapa de bits en el que dibuja el motor una página o un trozo: una IOSurface (`enSuperficie`, para el lienzo
/// por capas) o memoria nuestra (`MemoriaPagina`, como desde la 0.24), en blanco y con las filas alineadas. Se acaba con
/// `imagen()` (la imagen se queda con la memoria) o, si PDFium falla, con `soltar()`.
struct MapaMotor {
    let memoria: UnsafeMutableRawPointer
    let fila: Int
    let ancho: Int
    let alto: Int
    let superficie: IOSurfaceRef?

    /// Un mapa nuevo; con `enSuperficie`, bloqueado para escribir hasta `imagen()` o `soltar()` (como pide Apple para
    /// escribir con el procesador). Si el sistema no da la superficie, en memoria nuestra; nil si tampoco esa.
    static func nuevo(ancho: Int, alto: Int, enSuperficie: Bool) -> MapaMotor? {
        if enSuperficie, let s = SuperficiePagina.crear(ancho: ancho, alto: alto), IOSurfaceLock(s, [], nil) == 0 {
            let fila = IOSurfaceGetBytesPerRow(s)
            let base = IOSurfaceGetBaseAddress(s)
            base.initializeMemory(as: UInt8.self, repeating: 0xFF, count: fila * alto)
            return MapaMotor(memoria: base, fila: fila, ancho: ancho, alto: alto, superficie: s)
        }
        let fila = MotorPDFium.filaAlineada(ancho: ancho)        // 0.43
        let bytes = fila * alto
        guard let memoria = MemoriaPagina.reservar(bytes) else { return nil }
        memoria.initializeMemory(as: UInt8.self, repeating: 0xFF, count: bytes)
        return MapaMotor(memoria: memoria, fila: fila, ancho: ancho, alto: alto, superficie: nil)
    }

    /// La imagen de lo dibujado, que se queda con la memoria; nil si no se puede hacer (la memoria ya se soltó)
    func imagen() -> CGImage? {
        if let s = superficie {
            IOSurfaceUnlock(s, [], nil)
            return MotorPDFium.imagen(superficie: s, ancho: ancho, alto: alto)
        }
        return MotorPDFium.imagen(sinCopia: memoria, ancho: ancho, alto: alto, fila: fila)
    }

    /// Sin imagen (PDFium no pudo): fuera la memoria (la superficie se suelta sola al no quedar nadie con ella)
    func soltar() {
        if let s = superficie {
            IOSurfaceUnlock(s, [], nil)
        } else {
            MemoriaPagina.soltar(memoria, fila * alto)
        }
    }
}

final class MotorPDFium {
    static let compartido = MotorPDFium()

    /// Lado mayor del mapa de bits: una página enorme se dibuja a menos escala antes que pasar de aquí.
    static let ladoMaximo = 4096

    #if canImport(CPDFium)
    static let disponible = true
    #else
    static let disponible = false
    #endif

    fileprivate let cola = DispatchQueue(label: "tcee.visor.pdfium")   // serie: una llamada a PDFium detrás de otra
    fileprivate var abiertos = 0                                        // documentos abiertos; solo se toca en la cola

    /// Uno solo: dos motores serían dos colas llamando a PDFium a la vez (I1).
    private init() {}

    /// Hace `trabajo` en la cola del motor, sin esperar. Es la forma normal de usar un documento desde la app.
    func en(_ trabajo: @escaping () -> Void) {
        cola.async { trabajo() }
    }

    /// Hace `trabajo` en la cola del motor y espera su resultado. Solo para las pruebas: nunca desde la propia cola, que
    /// se esperaría a sí misma, ni en caminos de dibujo (I1).
    func esperando<T>(_ trabajo: () -> T) -> T {
        dispatchPrecondition(condition: .notOnQueue(cola))
        return cola.sync(execute: trabajo)
    }

    /// Documentos abiertos ahora mismo en PDFium (para las pruebas: que cerrar y soltar los cierran). Solo en la cola.
    var documentosAbiertos: Int {
        dispatchPrecondition(condition: .onQueue(cola))
        return abiertos
    }

    /// Abre `url` en PDFium. Solo en la cola del motor. El documento dura hasta `cerrar()` o hasta que nadie lo usa.
    func abrir(_ url: URL) -> Result<DocumentoPDFium, FalloMotor> {
        dispatchPrecondition(condition: .onQueue(cola))
        #if canImport(CPDFium)
        iniciar()
        guard let d = FPDF_LoadDocument(url.path, nil) else {
            return .failure(.abrir(codigo: Int(FPDF_GetLastError())))
        }
        abiertos += 1
        return .success(DocumentoPDFium(motor: self, url: url, doc: d))
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// Lo mismo desde cualquier hilo: abre en la cola y llama a `listo` en la cola, donde ya se puede usar el documento.
    func abrir(_ url: URL, listo: @escaping (Result<DocumentoPDFium, FalloMotor>) -> Void) {
        cola.async { listo(self.abrir(url)) }
    }

    /// Abre `url`, dibuja `pagina` (desde 1) a `escala` y lo cierra todo, en la cola del motor. `listo` se llama en esa cola.
    func dibujar(url: URL, pagina: Int = 1, escala: Double = 2, conImagen: Bool = false,
                 listo: @escaping (Result<PaginaDibujada, FalloMotor>) -> Void) {
        cola.async {
            listo(self.dibujarYa(url: url, pagina: pagina, escala: escala, conImagen: conImagen))
        }
    }

    /// Lo mismo, esperando el resultado. Solo para las pruebas: nunca desde la cola del motor ni en caminos de dibujo (I1).
    func dibujarEsperando(url: URL, pagina: Int = 1, escala: Double = 2, conImagen: Bool = false) -> Result<PaginaDibujada, FalloMotor> {
        return esperando {
            dibujarYa(url: url, pagina: pagina, escala: escala, conImagen: conImagen)
        }
    }

    private func dibujarYa(url: URL, pagina: Int, escala: Double, conImagen: Bool) -> Result<PaginaDibujada, FalloMotor> {
        switch abrir(url) {
        case .failure(let fallo):
            return .failure(fallo)
        case .success(let doc):
            let resultado = doc.dibujar(pagina: pagina, escala: escala, conImagen: conImagen)
            doc.cerrar()
            return resultado
        }
    }

    /// Fracción de píxeles que no son blancos y su recuadro, en un mapa BGRA de 4 bytes por píxel con `fila` bytes por fila.
    /// Un píxel es tinta si algún canal de color baja de 250. Va aparte del motor para poder probarla sin PDFium.
    static func tinta(_ datos: [UInt8], ancho: Int, alto: Int, fila: Int) -> (fraccion: Double, caja: CGRect?) {
        guard ancho > 0, alto > 0, datos.count >= fila * alto else { return (0, nil) }
        var n = 0
        var x0 = ancho
        var y0 = alto
        var x1 = -1
        var y1 = -1
        datos.withUnsafeBufferPointer { p in
            for y in 0..<alto {
                let base = y * fila
                for x in 0..<ancho {
                    let i = base + x * 4
                    let azul = p[i]
                    let verde = p[i + 1]
                    let rojo = p[i + 2]
                    if azul < 250 || verde < 250 || rojo < 250 {
                        n += 1
                        if x < x0 { x0 = x }
                        if x > x1 { x1 = x }
                        if y < y0 { y0 = y }
                        if y > y1 { y1 = y }
                    }
                }
            }
        }
        guard n > 0 else { return (0, nil) }
        let total = Double(ancho * alto)
        let caja = CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)
        return (Double(n) / total, caja)
    }

    /// 0.43: los bytes de cada fila de una imagen de página de `ancho` píxeles, alineados como pide la memoria de la tarjeta
    /// gráfica (`IOSurfaceAlignProperty`, como arregló WebKit las miniaturas que Core Animation copiaba por tener filas mal
    /// alineadas). El relleno del final de cada fila queda en blanco y no se ve: CoreGraphics solo lee `ancho` píxeles.
    static func filaAlineada(ancho: Int) -> Int {
        let justa = max(1, ancho) * 4
        let alineada = IOSurfaceAlignProperty(kIOSurfaceBytesPerRow, justa)
        return alineada >= justa ? alineada : justa
    }

    /// 0.43: el espacio de color de las imágenes del motor: sRGB, el de los PDF y el que marcan Chromium y Firefox. Hasta la
    /// 0.42, DeviceRGB, que macOS porta como sRGB (los colores no cambian), pero sin nombre propio.
    static let espacioColor: CGColorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    /// Un CGImage de un mapa BGRA de PDFium: BGRA en memoria es ARGB de 32 bits en orden pequeño. Desde la 0.19.1, con
    /// shouldInterpolate: el suavizado lo decide quien la pinta (la vista de lectura: la imagen buena, sin suavizar; la que se
    /// estira mientras llega, suavizada).
    static func imagen(_ datos: [UInt8], ancho: Int, alto: Int, fila: Int) -> CGImage? {
        guard let proveedor = CGDataProvider(data: Data(datos) as CFData) else { return nil }
        let orden = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        return CGImage(width: ancho, height: alto, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: fila,
                       space: MotorPDFium.espacioColor, bitmapInfo: CGBitmapInfo(rawValue: orden), provider: proveedor,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    /// Como la anterior, pero sin copiar (0.21): la imagen se queda con `memoria` (`fila` × `alto` bytes de
    /// `MemoriaPagina.reservar`; hasta la 0.23.1, de `UnsafeMutableRawPointer.allocate`) y, cuando nadie usa ya la imagen,
    /// CoreGraphics la suelta y vuelve al sistema (0.24). Así cada página pide su memoria una sola vez (VISOR.md §9,
    /// «Memoria: diagnóstico de la 0.20») y la devuelve en el acto. Si no se puede hacer la imagen, la memoria se suelta
    /// igual y devuelve nil: quien llama no debe tocarla después.
    static func imagen(sinCopia memoria: UnsafeMutableRawPointer, ancho: Int, alto: Int, fila: Int) -> CGImage? {
        let tam = fila * alto
        guard let proveedor = CGDataProvider(dataInfo: nil, data: memoria, size: tam,
                                             releaseData: { _, datos, tamano in
                                                 MemoriaPagina.soltar(UnsafeMutableRawPointer(mutating: datos), tamano)
                                             })
        else {
            MemoriaPagina.soltar(memoria, tam)
            return nil
        }
        // desde aquí, la memoria es del proveedor hasta que lo suelte quien lo tenga
        let orden = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        return CGImage(width: ancho, height: alto, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: fila,
                       space: MotorPDFium.espacioColor, bitmapInfo: CGBitmapInfo(rawValue: orden), provider: proveedor,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    /// 0.43.2: como `imagen(sinCopia:)`, pero sobre una IOSurface ya dibujada y desbloqueada: la imagen se queda con la
    /// superficie (a través de su DuenoSuperficie, que la suelta al soltarse la imagen) y queda apuntada en `Superficies`.
    /// Con el procesador se lee como cualquier imagen (R3, las pruebas); el lienzo por capas da la superficie a su capa.
    static func imagen(superficie s: IOSurfaceRef, ancho: Int, alto: Int) -> CGImage? {
        let fila = IOSurfaceGetBytesPerRow(s)
        let dueno = DuenoSuperficie(s)
        let info = Unmanaged.passRetained(dueno).toOpaque()
        guard let proveedor = CGDataProvider(dataInfo: info, data: UnsafeRawPointer(IOSurfaceGetBaseAddress(s)),
                                             size: fila * alto,
                                             releaseData: { info, _, _ in
                                                 guard let info = info else { return }
                                                 Unmanaged<DuenoSuperficie>.fromOpaque(info).release()
                                             })
        else {
            Unmanaged<DuenoSuperficie>.fromOpaque(info).release()
            return nil
        }
        let orden = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let img = CGImage(width: ancho, height: alto, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: fila,
                                space: MotorPDFium.espacioColor, bitmapInfo: CGBitmapInfo(rawValue: orden),
                                provider: proveedor, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { return nil }         // el proveedor se suelta solo y, con él, la superficie
        Superficies.apuntar(img, dueno)
        return img
    }

    /// Ancho y alto del mapa de bits de una página vista de `tamano` puntos a `escala`, sin pasar de ladoMaximo por lado,
    /// y la escala que queda. Redondea como .rounded() (la mitad, hacia fuera del cero), igual que casos_pdfium.py.
    static func medidasMapa(_ tamano: CGSize, escala: Double) -> (ancho: Int, alto: Int, escala: Double) {
        let anchoPt = Double(tamano.width)
        let altoPt = Double(tamano.height)
        let mayor = max(anchoPt, altoPt) * escala
        let reduce = mayor > Double(ladoMaximo) ? Double(ladoMaximo) / mayor : 1
        let ancho = max(1, Int((anchoPt * escala * reduce).rounded()))
        let alto = max(1, Int((altoPt * escala * reduce).rounded()))
        return (ancho, alto, escala * reduce)
    }

    #if canImport(CPDFium)
    private var iniciado = false

    /// FPDF_InitLibraryWithConfig una sola vez, en la cola (versión 2 de la configuración, sin V8 ni XFA).
    private func iniciar() {
        guard !iniciado else { return }
        var config = FPDF_LIBRARY_CONFIG()
        config.version = 2
        FPDF_InitLibraryWithConfig(&config)
        iniciado = true
    }
    #endif
}

/// Un PDF abierto en PDFium (0.17). Todo lo suyo se llama en la cola del motor: dentro de `MotorPDFium.en` o `esperando`, o
/// en el `listo` de `abrir` (I1; si no, dispatchPrecondition para la app). Páginas desde 1, coordenadas en el espacio PDF.
/// Cada método carga su página y la suelta, salvo las abiertas de R5 (0.19).
final class DocumentoPDFium {
    let url: URL
    let paginas: Int
    fileprivate let motor: MotorPDFium

    // Memoria (0.19, VISOR.md §9, «Memoria»). Todo, solo en la cola.
    private var leidas = Set<Int>()            // R2: páginas distintas cargadas desde que se abrió o se recicló
    private var quiereAbiertas = Set<Int>()    // R5: las que se quedan abiertas entre trabajos (las visibles)
    private var reciclable = true              // R2: false si el fichero cambió o no se pudo reabrir
    private var huella: HuellaFichero?         // R2: el fichero tal como estaba al abrirlo
    private var vecesReciclado = 0
    /// 0.48 (F4): las páginas cuyas marcas ya llevan el dibujo de la Mesa en este FPDF_DOCUMENT (se pierde al reciclar)
    private var homogeneizadas = Set<Int>()
    /// 0.48: cuántas marcas se han puesto así desde que se abrió (para el registro y las pruebas)
    private(set) var marcasHomogeneizadas = 0
    /// 0.48.1: las marcas de texto de cada página, que pinta la Mesa encima de lo que dibuja PDFium (PintorMarcas; desde la
    /// 0.49, también subrayados, tachados y las del diario), y los números de las anotaciones de la página que esconde a
    /// PDFium en la memoria (las de texto, para no pintarlas dos veces, y las borradas). Desde la 0.49, cómo era cada
    /// anotación la primera vez (AnotacionesPDFium.Primera: su /F y su id) y las páginas ya contadas en
    /// `marcasHomogeneizadas`. Como `homogeneizadas`, de este FPDF_DOCUMENT: se pierden al reciclar y se rehacen al volver a
    /// cargar cada página.
    private var pintadas: [Int: [MarcaPintada]] = [:]
    private var escondidas: [Int: Set<Int>] = [:]
    private var contadas = Set<Int>()
    /// 0.49: las marcas sin guardar (de la pestaña: MesaLectura se lo da al abrir, al reabrir y con cada cambio). No se
    /// pierde al reciclar: el documento nuevo lo vuelve a aplicar al cargar cada página
    private(set) var diario = DiarioMarcas()

    #if canImport(CPDFium)
    fileprivate var doc: FPDF_DOCUMENT?
    private var abiertas: [Int: FPDF_PAGE] = [:]   // R5
    /// 0.49: cómo era cada anotación de cada página la primera vez (`pintadas`, arriba); solo con PDFium, como su tipo (I8)
    private var primeras: [Int: [Int: AnotacionesPDFium.Primera]] = [:]

    fileprivate init(motor: MotorPDFium, url: URL, doc: FPDF_DOCUMENT) {
        self.motor = motor
        self.url = url
        self.doc = doc
        paginas = max(0, Int(FPDF_GetPageCount(doc)))
        huella = HuellaFichero.de(url)
    }
    #else
    private init(motor: MotorPDFium, url: URL) {
        self.motor = motor
        self.url = url
        paginas = 0
    }
    #endif

    deinit {
        #if canImport(CPDFium)
        // Se puede soltar en cualquier hilo: el cierre va a la cola del motor (I1). Si ya estamos en ella, también vale.
        if let d = doc {
            let m = motor
            let paginasAbiertas = Array(abiertas.values)
            m.cola.async {
                for p in paginasAbiertas { FPDF_ClosePage(p) }
                FPDF_CloseDocument(d)
                m.abiertos -= 1
            }
        }
        #endif
    }

    private func enCola() {
        dispatchPrecondition(condition: .onQueue(motor.cola))
    }

    /// Si sigue abierto.
    var abierto: Bool {
        enCola()
        #if canImport(CPDFium)
        return doc != nil
        #else
        return false
        #endif
    }

    /// Cierra el documento (antes, sus páginas abiertas). Después, todo lo suyo devuelve `.cerrado`. Cerrar dos veces no hace
    /// nada.
    func cerrar() {
        enCola()
        #if canImport(CPDFium)
        cerrarAbiertas()
        if let d = doc {
            FPDF_CloseDocument(d)
            doc = nil
            motor.abiertos -= 1
        }
        #endif
    }

    // MARK: - Memoria (0.19): R2 y R5

    /// Páginas leídas desde que se abrió o se recicló (R2).
    var paginasLeidas: Int {
        enCola()
        return leidas.count
    }

    /// Páginas abiertas entre trabajos ahora mismo (R5).
    var paginasAbiertas: Int {
        enCola()
        #if canImport(CPDFium)
        return abiertas.count
        #else
        return 0
        #endif
    }

    /// Veces que se ha reciclado (R2).
    var reciclados: Int {
        enCola()
        return vecesReciclado
    }

    /// R5: las páginas (desde 1) que se quedan abiertas entre trabajos, las visibles de la pestaña a la vista. Las que ya no
    /// están en la lista se cierran ahora; las nuevas se abren la próxima vez que se usen.
    func mantenerAbiertas(_ lista: Set<Int>) {
        enCola()
        quiereAbiertas = lista
        #if canImport(CPDFium)
        let fuera = abiertas.filter { !lista.contains($0.key) }
        for (n, p) in fuera {
            FPDF_ClosePage(p)
            abiertas.removeValue(forKey: n)
        }
        #endif
    }

    /// R2: si lleva `umbral` páginas leídas, abre el mismo fichero otra vez, cierra el de antes (con lo que PDFium guardaba de
    /// cada página) y la cuenta vuelve a cero. No recicla si el fichero cambió desde que se abrió, si no se puede reabrir o si
    /// el nuevo no tiene las mismas páginas: entonces lo dice una vez y no lo vuelve a intentar. nil si no tocaba.
    func reciclarSiToca(umbral: Int = 100) -> Reciclado? {
        enCola()
        #if canImport(CPDFium)
        guard reciclable, let viejo = doc, leidas.count >= umbral else { return nil }
        let n = leidas.count
        let ahora = HuellaFichero.de(url)
        var motivo = ""
        if huella == nil || ahora == nil {
            motivo = "no se puede leer el tamaño o la fecha del fichero"
        } else if huella != ahora {
            motivo = "el fichero cambió en el disco desde que se abrió"
        }
        if !motivo.isEmpty {
            reciclable = false
            return Reciclado(hecho: false, leidas: n, motivo: motivo, devueltos: 0)
        }
        guard let nuevo = FPDF_LoadDocument(url.path, nil) else {
            reciclable = false
            return Reciclado(hecho: false, leidas: n, motivo: "no se pudo reabrir (\(FalloMotor.textoError(Int(FPDF_GetLastError()))))",
                             devueltos: 0)
        }
        guard Int(FPDF_GetPageCount(nuevo)) == paginas else {
            FPDF_CloseDocument(nuevo)
            reciclable = false
            return Reciclado(hecho: false, leidas: n, motivo: "al reabrirlo no tiene las mismas páginas", devueltos: 0)
        }
        cerrarAbiertas()
        FPDF_CloseDocument(viejo)
        doc = nuevo
        leidas = []
        homogeneizadas = []     // 0.48: el documento nuevo trae el dibujo de cada programa
        pintadas = [:]          // 0.48.1: y sus marcas de texto, sin esconder (0.49: el diario se queda)
        escondidas = [:]
        primeras = [:]
        contadas = []
        vecesReciclado += 1
        let devueltos = Alivio.devolver()
        return Reciclado(hecho: true, leidas: n, motivo: "", devueltos: devueltos)
        #else
        return nil
        #endif
    }

    #if canImport(CPDFium)
    /// Cierra las páginas abiertas (R5); antes de reciclar o de cerrar el documento.
    private func cerrarAbiertas() {
        for p in abiertas.values { FPDF_ClosePage(p) }
        abiertas = [:]
    }
    #endif

    /// Tamaño de la página vista (caja efectiva, girada por /Rotate) sin cargar la página: FPDF_GetPageSizeByIndexF.
    func tamano(pagina: Int) -> Result<CGSize, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        guard let d = doc else { return .failure(.cerrado) }
        guard pagina >= 1, pagina <= paginas else { return .failure(.pagina(pagina)) }
        var s = FS_SIZEF()
        guard FPDF_GetPageSizeByIndexF(d, Int32(pagina - 1), &s) != 0 else { return .failure(.pagina(pagina)) }
        return .success(CGSize(width: CGFloat(s.width), height: CGFloat(s.height)))
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// Caja efectiva y giro de la página, para las conversiones de Coordenadas.swift (carga la página).
    func geometria(pagina: Int) -> Result<GeometriaPagina, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conPagina(pagina) { (p: FPDF_PAGE) -> Result<GeometriaPagina, FalloMotor> in
            .success(DocumentoPDFium.geometriaDe(p))
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// Todas las letras de la página, con las que PDFium añade por su cuenta marcadas (`generada`).
    func texto(pagina: Int) -> Result<TextoPagina, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conTexto(pagina) { (p: FPDF_PAGE, tp: FPDF_TEXTPAGE) -> Result<TextoPagina, FalloMotor> in
            let n = max(0, Int(FPDFText_CountChars(tp)))
            var letras: [LetraPDF] = []
            letras.reserveCapacity(n)
            for i in 0..<n {
                letras.append(DocumentoPDFium.leerLetra(tp, Int32(i)))
            }
            return .success(TextoPagina(pagina: pagina, geometria: DocumentoPDFium.geometriaDe(p), letras: letras))
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// 0.45: las letras de una página cuyo objeto de texto lleva la marca «Artifact» (los PDF etiquetados marcan así
    /// cabeceras, pies, números de página y adornos). Índices como en `texto`; vacío si no hay ninguna.
    func artefactos(pagina: Int) -> Result<IndexSet, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conTexto(pagina) { (_: FPDF_PAGE, tp: FPDF_TEXTPAGE) -> Result<IndexSet, FalloMotor> in
            return .success(DocumentoPDFium.artefactosDe(tp))
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// 0.45: `texto` y `artefactos` de una página con una sola carga de su texto (para quitar las cabeceras y los pies al
    /// pasar de una página a otra: Repetidos.swift)
    func textoYArtefactos(pagina: Int) -> Result<(texto: TextoPagina, artefactos: IndexSet), FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conTexto(pagina) { (p: FPDF_PAGE, tp: FPDF_TEXTPAGE) -> Result<(texto: TextoPagina, artefactos: IndexSet), FalloMotor> in
            let n = max(0, Int(FPDFText_CountChars(tp)))
            var letras: [LetraPDF] = []
            letras.reserveCapacity(n)
            for i in 0..<n {
                letras.append(DocumentoPDFium.leerLetra(tp, Int32(i)))
            }
            let t = TextoPagina(pagina: pagina, geometria: DocumentoPDFium.geometriaDe(p), letras: letras)
            return .success((texto: t, artefactos: DocumentoPDFium.artefactosDe(tp)))
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    #if canImport(CPDFium)
    /// 0.45: las letras de un texto de página cargado cuyo objeto lleva la marca «Artifact» (FPDFText_GetTextObject; cada
    /// objeto se mira una vez)
    private static func artefactosDe(_ tp: FPDF_TEXTPAGE) -> IndexSet {
        let n = max(0, Int(FPDFText_CountChars(tp)))
        var res = IndexSet()
        var vistos: [OpaquePointer: Bool] = [:]
        for i in 0..<n {
            guard let o = FPDFText_GetTextObject(tp, Int32(i)) else { continue }
            let es: Bool
            if let v = vistos[o] {
                es = v
            } else {
                es = DocumentoPDFium.esArtefacto(o)
                vistos[o] = es
            }
            if es { res.insert(i) }
        }
        return res
    }

    /// 0.45: si un objeto de la página lleva la marca «Artifact» (FPDFPageObjMark_GetName, en UTF-16; el largo, en bytes)
    private static func esArtefacto(_ o: OpaquePointer) -> Bool {
        let n = Int(FPDFPageObj_CountMarks(o))
        guard n > 0 else { return false }
        for m in 0..<n {
            guard let marca = FPDFPageObj_GetMark(o, UInt(m)) else { continue }
            var largo: UInt = 0
            guard FPDFPageObjMark_GetName(marca, nil, 0, &largo) != 0, largo >= 2 else { continue }
            var nombre = [FPDF_WCHAR](repeating: 0, count: Int(largo / 2) + 1)
            let cabe = UInt(nombre.count * 2)
            var escrito: UInt = 0
            guard FPDFPageObjMark_GetName(marca, &nombre, cabe, &escrito) != 0 else { continue }
            if String(decoding: nombre.prefix(while: { $0 != 0 }), as: UTF16.self) == "Artifact" { return true }
        }
        return false
    }
    #endif

    /// Qué letra toca cada punto (espacio PDF), según PDFium (FPDFText_GetCharIndexAtPos; D10): su índice en `texto`, o
    /// nil si no hay ninguna cerca. PDFium reparte la tolerancia a medias a cada lado (VISOR.md §10). Carga el texto de la
    /// página una vez para todos los puntos.
    func letras(pagina: Int, en puntos: [CGPoint], tolerancia: CGSize) -> Result<[Int?], FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conTexto(pagina) { (_: FPDF_PAGE, tp: FPDF_TEXTPAGE) -> Result<[Int?], FalloMotor> in
            var res: [Int?] = []
            res.reserveCapacity(puntos.count)
            for punto in puntos {
                let i = FPDFText_GetCharIndexAtPos(tp, Double(punto.x), Double(punto.y),
                                                   Double(tolerancia.width), Double(tolerancia.height))
                if i < -1 { return .failure(.texto(pagina: pagina)) }   // −3: error de PDFium
                res.append(i >= 0 ? Int(i) : nil)
            }
            return .success(res)
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// La letra que toca un punto (un solo punto de `letras(pagina:en:tolerancia:)`).
    func letra(pagina: Int, en punto: CGPoint, tolerancia: CGSize) -> Result<Int?, FalloMotor> {
        switch letras(pagina: pagina, en: [punto], tolerancia: tolerancia) {
        case .failure(let fallo): return .failure(fallo)
        case .success(let res): return .success(res.first ?? nil)
        }
    }

    /// Si el documento tiene texto: alguna letra que no sea un blanco ni generada en esas páginas (por defecto, las seis
    /// primeras, como MesaMac.tieneTexto). Un escaneado sin texto reconocido no tiene. Sin páginas, true (como MesaMac).
    func tieneTexto(en paginas: ClosedRange<Int> = 1...6) -> Result<Bool, FalloMotor> {
        enCola()
        guard self.paginas > 0 else { return abierto ? .success(true) : .failure(.cerrado) }
        let desde = max(1, paginas.lowerBound)
        let hasta = min(self.paginas, paginas.upperBound)
        guard desde <= hasta else { return .success(false) }
        for k in desde...hasta {
            switch texto(pagina: k) {
            case .failure(let fallo):
                return .failure(fallo)
            case .success(let t):
                let hay = t.letras.contains { l in
                    !l.generada && !(l.escalar?.properties.isWhitespace ?? false)
                }
                if hay { return .success(true) }
            }
        }
        return .success(false)
    }

    /// Dónde está `consulta` en una página (Busqueda.swift: sin mayúsculas ni tildes, con las palabras partidas unidas).
    func buscar(_ consulta: String, pagina: Int) -> Result<[Hallazgo], FalloMotor> {
        switch texto(pagina: pagina) {
        case .failure(let fallo): return .failure(fallo)
        case .success(let t): return .success(Busqueda.buscar(consulta, en: t))
        }
    }

    /// Lo mismo en todo el documento, de la primera página a la última, hasta `maximo` hallazgos. De una vez, en la cola:
    /// para las pruebas; la app (F2) buscará página a página para no tener ocupada la cola.
    func buscarEnTodo(_ consulta: String, maximo: Int = 10000) -> Result<[Hallazgo], FalloMotor> {
        enCola()
        var res: [Hallazgo] = []
        var k = 1
        while k <= paginas && res.count < maximo {
            switch buscar(consulta, pagina: k) {
            case .failure(let fallo): return .failure(fallo)
            case .success(let h): res.append(contentsOf: h.prefix(maximo - res.count))
            }
            k += 1
        }
        return .success(res)
    }

    /// Los enlaces que trae el fichero en una página (anotaciones /Link), en su orden.
    func enlaces(pagina: Int) -> Result<[EnlacePDF], FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conPagina(pagina) { (p: FPDF_PAGE) -> Result<[EnlacePDF], FalloMotor> in
            guard let d = self.doc else { return .failure(.cerrado) }
            var res: [EnlacePDF] = []
            var posicion: Int32 = 0
            var enlace: FPDF_LINK? = nil
            while res.count < 10000, FPDFLink_Enumerate(p, &posicion, &enlace) != 0, let e = enlace {
                var r = FS_RECTF()
                guard FPDFLink_GetAnnotRect(e, &r) != 0 else { continue }
                let caja = GeometriaPagina.entre(CGPoint(x: CGFloat(r.left), y: CGFloat(r.bottom)),
                                                 CGPoint(x: CGFloat(r.right), y: CGFloat(r.top)))
                if let a = DocumentoPDFium.accion(d, FPDFLink_GetDest(d, e), FPDFLink_GetAction(e)) {
                    res.append(EnlacePDF(caja: caja, accion: a))
                }
            }
            return .success(res)
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// 0.48 (F4): las marcas de una página (sus anotaciones, menos enlaces, campos y ventanitas), en el espacio del PDF, ya
    /// con el dibujo de la Mesa (así que su color es el de la Mesa: la página lo nombra igual que el de su programa,
    /// ColorMarca.nombre). La lista del documento entero la lee LectorMarcas, en otro FPDF_DOCUMENT. Desde la 0.48.1, los
    /// resaltados que esconde la Mesa para pintarlos ella no salen como escondidos.
    func marcas(pagina: Int) -> Result<[MarcaPDF], FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conPagina(pagina) { (p: FPDF_PAGE) -> Result<[MarcaPDF], FalloMotor> in
            .success(AnotacionesPDFium.leer(p, pagina: pagina, escondidas: self.escondidas[pagina] ?? []))
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// 0.49: las marcas sin guardar de la pestaña: las de `paginas` (nil, todas) se vuelven a preparar al dibujarlas
    /// (`prepararMarcas`), también las que están abiertas (R5)
    func ponerDiario(_ d: DiarioMarcas, paginas: Set<Int>?) {
        enCola()
        diario = d
        if let ps = paginas {
            homogeneizadas.subtract(ps)
        } else {
            homogeneizadas = []
        }
    }

    /// El índice del PDF (sus marcadores), de arriba abajo y con su nivel, hasta `maximo` entradas. A prueba de PDF mal
    /// hechos: un marcador que ya salió no se vuelve a recorrer (los ciclos acabarían en un bucle) y no se baja de 64 niveles.
    func indice(maximo: Int = 3000) -> Result<[EntradaIndice], FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        guard let d = doc else { return .failure(.cerrado) }
        var res: [EntradaIndice] = []
        var vistos = Set<FPDF_BOOKMARK>()
        func recorrer(_ padre: FPDF_BOOKMARK?, _ nivel: Int) {
            var hijo = FPDFBookmark_GetFirstChild(d, padre)
            while let b = hijo, res.count < maximo, nivel < 64, !vistos.contains(b) {
                vistos.insert(b)
                var destino: DestinoPDF? = nil
                if let a = DocumentoPDFium.accion(d, FPDFBookmark_GetDest(d, b), FPDFBookmark_GetAction(b)),
                   case .pagina(let dp) = a {
                    destino = dp
                }
                res.append(EntradaIndice(titulo: DocumentoPDFium.tituloMarcador(b), nivel: nivel, destino: destino))
                recorrer(b, nivel + 1)
                hijo = FPDFBookmark_GetNextSibling(d, b)
            }
        }
        recorrer(nil, 0)
        return .success(res)
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// Los tamaños vistos de todas las páginas, sin cargarlas (0.19: para colocarlas en la vista de lectura).
    func tamanos() -> Result<[CGSize], FalloMotor> {
        enCola()
        var res: [CGSize] = []
        res.reserveCapacity(paginas)
        for n in stride(from: 1, through: paginas, by: 1) {
            switch tamano(pagina: n) {
            case .failure(let fallo): return .failure(fallo)
            case .success(let s): res.append(s)
            }
        }
        return .success(res)
    }

    /// La página dibujada para la vista de lectura (0.19): solo la imagen, sin contar letras ni medir la tinta, con fondo
    /// blanco y las anotaciones. `escala` en píxeles por punto; como mucho, ladoMaximo píxeles por lado. Desde la 0.43.2, con
    /// `enSuperficie`, en una IOSurface (MapaMotor), para el lienzo por capas.
    func imagen(pagina: Int, escala: Double, enSuperficie: Bool = false) -> Result<CGImage, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conPagina(pagina) { (pag: FPDF_PAGE) -> Result<CGImage, FalloMotor> in
            let tamano = CGSize(width: CGFloat(FPDF_GetPageWidthF(pag)), height: CGFloat(FPDF_GetPageHeightF(pag)))
            let m = MotorPDFium.medidasMapa(tamano, escala: escala)
            // 0.21: una sola reserva por página. PDFium dibuja directamente en la memoria que será la de la imagen (antes,
            // en un [UInt8] puesto a ceros, que luego se copiaba), en blanco desde el principio, como FillRect. Desde la
            // 0.24, esa memoria viene directamente del sistema (MemoriaPagina) y vuelve a él al soltar la imagen; desde la
            // 0.43.2, con `enSuperficie`, es una IOSurface (MapaMotor)
            guard let mapaMotor = MapaMotor.nuevo(ancho: m.ancho, alto: m.alto, enSuperficie: enSuperficie) else {
                return .failure(.mapaDeBits(ancho: m.ancho, alto: m.alto))
            }
            guard let mapa = FPDFBitmap_CreateEx(Int32(m.ancho), Int32(m.alto), Int32(FPDFBitmap_BGRA), mapaMotor.memoria,
                                                 Int32(mapaMotor.fila)) else {
                mapaMotor.soltar()
                return .failure(.mapaDeBits(ancho: m.ancho, alto: m.alto))
            }
            FPDF_RenderPageBitmap(mapa, pag, 0, 0, Int32(m.ancho), Int32(m.alto), 0, Int32(FPDF_ANNOT))
            FPDFBitmap_Destroy(mapa)                // el mapa de PDFium no es dueño de la memoria: no la suelta
            self.pintarMarcas(pagina, pag, memoria: mapaMotor.memoria, ancho: m.ancho, alto: m.alto, fila: mapaMotor.fila,
                                  origen: .zero, tamano: CGSize(width: m.ancho, height: m.alto))
            guard let img = mapaMotor.imagen() else {
                return .failure(.mapaDeBits(ancho: m.ancho, alto: m.alto))   // la memoria ya se soltó
            }
            return .success(img)
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// Un trozo de una página a `escala` (0.27): el rectángulo `trozo` de `Trozos` en la página entera a esa escala, sin el
    /// tope de ladoMaximo (la página entera no cabría). PDFium dibuja la página entera desplazada (origen negativo) en un mapa
    /// del tamaño del trozo y recorta el resto, como pypdfium2 al recortar; en la nube, los trozos salen iguales que la misma
    /// parte de la página entera (VISOR.md §9, «Trozos»). La memoria, como en `imagen(pagina:escala:)`, también en una
    /// IOSurface con `enSuperficie` (0.43.2).
    func imagen(pagina: Int, escala: Double, trozo: Int, enSuperficie: Bool = false) -> Result<CGImage, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conPagina(pagina) { (pag: FPDF_PAGE) -> Result<CGImage, FalloMotor> in
            let tamano = CGSize(width: CGFloat(FPDF_GetPageWidthF(pag)), height: CGFloat(FPDF_GetPageHeightF(pag)))
            let rejilla = Trozos(tamano: tamano, escala: escala)
            guard let r = rejilla.rect(trozo) else { return .failure(.mapaDeBits(ancho: 0, alto: 0)) }
            guard let mapaMotor = MapaMotor.nuevo(ancho: r.ancho, alto: r.alto, enSuperficie: enSuperficie) else {
                return .failure(.mapaDeBits(ancho: r.ancho, alto: r.alto))
            }
            guard let mapa = FPDFBitmap_CreateEx(Int32(r.ancho), Int32(r.alto), Int32(FPDFBitmap_BGRA), mapaMotor.memoria,
                                                 Int32(mapaMotor.fila)) else {
                mapaMotor.soltar()
                return .failure(.mapaDeBits(ancho: r.ancho, alto: r.alto))
            }
            FPDF_RenderPageBitmap(mapa, pag, Int32(-r.x), Int32(-r.y), Int32(rejilla.anchoPagina), Int32(rejilla.altoPagina),
                                  0, Int32(FPDF_ANNOT))
            FPDFBitmap_Destroy(mapa)
            self.pintarMarcas(pagina, pag, memoria: mapaMotor.memoria, ancho: r.ancho, alto: r.alto, fila: mapaMotor.fila,
                                  origen: CGPoint(x: -r.x, y: -r.y),
                                  tamano: CGSize(width: rejilla.anchoPagina, height: rejilla.altoPagina))
            guard let img = mapaMotor.imagen() else {
                return .failure(.mapaDeBits(ancho: r.ancho, alto: r.alto))
            }
            return .success(img)
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// 0.47: un recorte de una página para la vista previa de un enlace: `zona`, en puntos de la página vista (y hacia
    /// abajo), a `escala` píxeles por punto. Como un trozo: la página entera desplazada en un mapa del tamaño del recorte;
    /// como mucho 4096 píxeles por lado.
    /// 0.53: también el de la herramienta Recortar (Recorte.swift): con `marcas` false, sin las anotaciones del PDF (sin
    /// FPDF_ANNOT) ni las marcas que pinta la Mesa, y, con `maximo`, como mucho esos píxeles en total (Recorte.cabe) en vez de
    /// 4096 por lado
    func recorte(pagina: Int, escala: Double, zona: CGRect, marcas: Bool = true, maximo: Int? = nil) -> Result<CGImage, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conPagina(pagina) { (pag: FPDF_PAGE) -> Result<CGImage, FalloMotor> in
            let tamano = CGSize(width: CGFloat(FPDF_GetPageWidthF(pag)), height: CGFloat(FPDF_GetPageHeightF(pag)))
            let rejilla = Trozos(tamano: tamano, escala: escala)
            let x = max(0, Int((Double(zona.minX) * escala).rounded(.down)))
            let y = max(0, Int((Double(zona.minY) * escala).rounded(.down)))
            let ancho = min(rejilla.anchoPagina - x, Int((Double(zona.width) * escala).rounded(.up)))
            let alto = min(rejilla.altoPagina - y, Int((Double(zona.height) * escala).rounded(.up)))
            let cabe = maximo.map { Recorte.cabe(ancho: ancho, alto: alto, maximo: $0) } ?? (ancho <= 4096 && alto <= 4096)
            guard ancho > 0, alto > 0, cabe else {
                return .failure(.mapaDeBits(ancho: max(0, ancho), alto: max(0, alto)))
            }
            guard let mapaMotor = MapaMotor.nuevo(ancho: ancho, alto: alto, enSuperficie: false) else {
                return .failure(.mapaDeBits(ancho: ancho, alto: alto))
            }
            guard let mapa = FPDFBitmap_CreateEx(Int32(ancho), Int32(alto), Int32(FPDFBitmap_BGRA), mapaMotor.memoria,
                                                 Int32(mapaMotor.fila)) else {
                mapaMotor.soltar()
                return .failure(.mapaDeBits(ancho: ancho, alto: alto))
            }
            FPDF_RenderPageBitmap(mapa, pag, Int32(-x), Int32(-y), Int32(rejilla.anchoPagina), Int32(rejilla.altoPagina),
                                  0, marcas ? Int32(FPDF_ANNOT) : 0)
            FPDFBitmap_Destroy(mapa)
            if marcas {
                self.pintarMarcas(pagina, pag, memoria: mapaMotor.memoria, ancho: ancho, alto: alto, fila: mapaMotor.fila,
                                  origen: CGPoint(x: -x, y: -y),
                                  tamano: CGSize(width: rejilla.anchoPagina, height: rejilla.altoPagina))
            }
            guard let img = mapaMotor.imagen() else {
                return .failure(.mapaDeBits(ancho: ancho, alto: alto))
            }
            return .success(img)
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    /// Dibuja la página a `escala` en un mapa de bits BGRA con fondo blanco (y las anotaciones), y mide la tinta.
    func dibujar(pagina: Int, escala: Double = 2, conImagen: Bool = false) -> Result<PaginaDibujada, FalloMotor> {
        enCola()
        #if canImport(CPDFium)
        return conPagina(pagina) { (pag: FPDF_PAGE) -> Result<PaginaDibujada, FalloMotor> in
            let g = DocumentoPDFium.geometriaDe(pag)
            let tamano = CGSize(width: CGFloat(FPDF_GetPageWidthF(pag)), height: CGFloat(FPDF_GetPageHeightF(pag)))
            var letras = 0
            if let tp = FPDFText_LoadPage(pag) {
                letras = Int(FPDFText_CountChars(tp))
                FPDFText_ClosePage(tp)
            }

            let m = MotorPDFium.medidasMapa(tamano, escala: escala)
            let fila = m.ancho * 4
            var datos = [UInt8](repeating: 0, count: fila * m.alto)
            let t0 = Medidas.ahora()
            let hecho: Bool = datos.withUnsafeMutableBytes { buf -> Bool in
                guard let base = buf.baseAddress else { return false }
                guard let mapa = FPDFBitmap_CreateEx(Int32(m.ancho), Int32(m.alto), Int32(FPDFBitmap_BGRA), base, Int32(fila)) else {
                    return false
                }
                defer { FPDFBitmap_Destroy(mapa) }
                _ = FPDFBitmap_FillRect(mapa, 0, 0, Int32(m.ancho), Int32(m.alto), 0xFFFFFFFF)
                FPDF_RenderPageBitmap(mapa, pag, 0, 0, Int32(m.ancho), Int32(m.alto), 0, Int32(FPDF_ANNOT))
                self.pintarMarcas(pagina, pag, memoria: base, ancho: m.ancho, alto: m.alto, fila: fila, origen: .zero,
                                      tamano: CGSize(width: m.ancho, height: m.alto))
                return true
            }
            let ms = Medidas.ahora() - t0
            guard hecho else { return .failure(.mapaDeBits(ancho: m.ancho, alto: m.alto)) }

            let t = MotorPDFium.tinta(datos, ancho: m.ancho, alto: m.alto, fila: fila)
            let img = conImagen ? MotorPDFium.imagen(datos, ancho: m.ancho, alto: m.alto, fila: fila) : nil
            return .success(PaginaDibujada(paginas: self.paginas, pagina: pagina, caja: g.caja, giro: g.giro, tamano: tamano,
                                           letras: letras, escala: m.escala, ancho: m.ancho, alto: m.alto, msDibujo: ms,
                                           tinta: t.fraccion, cajaTinta: t.caja, imagen: img))
        }
        #else
        return .failure(.sinPDFium)
        #endif
    }

    #if canImport(CPDFium)
    /// Carga la página `pagina` (desde 1), hace `trabajo` con ella y la suelta. Desde la 0.19: cada carga cuenta como página
    /// leída (R2); si la página está abierta (R5) se usa esa, y si la vista la quiere abierta, se queda abierta.
    private func conPagina<T>(_ pagina: Int, _ trabajo: (FPDF_PAGE) -> Result<T, FalloMotor>) -> Result<T, FalloMotor> {
        guard let d = doc else { return .failure(.cerrado) }
        guard pagina >= 1, pagina <= paginas else { return .failure(.pagina(pagina)) }
        if let abierta = abiertas[pagina] {
            prepararMarcas(pagina, abierta)       // 0.49: también la abierta, si el diario la cambió
            return trabajo(abierta)
        }
        guard let p = FPDF_LoadPage(d, Int32(pagina - 1)) else { return .failure(.pagina(pagina)) }
        leidas.insert(pagina)
        prepararMarcas(pagina, p)                 // 0.48 (F4): antes de dibujarla o leer sus marcas
        if quiereAbiertas.contains(pagina) {
            abiertas[pagina] = p
            return trabajo(p)
        }
        defer { FPDF_ClosePage(p) }
        return trabajo(p)
    }

    /// 0.48 (F4): las marcas de una página cargada, con el dibujo de la Mesa, si no lo tienen ya en este FPDF_DOCUMENT
    /// (AnotacionesPDFium.homogeneizar, con el diario desde la 0.49): las que pinta la Mesa y las que esconde a PDFium
    private func prepararMarcas(_ pagina: Int, _ p: FPDF_PAGE) {
        guard !homogeneizadas.contains(pagina) else { return }
        homogeneizadas.insert(pagina)
        var antes = primeras[pagina] ?? [:]
        let h = AnotacionesPDFium.homogeneizar(p, pagina: pagina, diario: diario, primeras: &antes)
        primeras[pagina] = antes.isEmpty ? nil : antes
        if !contadas.contains(pagina) {
            contadas.insert(pagina)
            marcasHomogeneizadas += h.hechas
        }
        pintadas[pagina] = h.pintadas.isEmpty ? nil : h.pintadas
        escondidas[pagina] = h.escondidas.isEmpty ? nil : h.escondidas
    }

    /// 0.48.1: las marcas de texto de la página `pagina` (cargada: `pag`), pintadas por la Mesa en el mapa en el que PDFium
    /// acaba de dibujarla (`ancho` × `alto` píxeles; la página vista, `tamano` píxeles desde `origen`, los mismos datos que se
    /// le dieron a FPDF_RenderPageBitmap). Nada si no tiene.
    private func pintarMarcas(_ pagina: Int, _ pag: FPDF_PAGE, memoria: UnsafeMutableRawPointer, ancho: Int, alto: Int,
                              fila: Int, origen: CGPoint, tamano: CGSize) {
        guard let ms = pintadas[pagina], !ms.isEmpty else { return }
        PintorMarcas.pintar(ms, en: memoria, ancho: ancho, alto: alto, fila: fila, geometria: DocumentoPDFium.geometriaDe(pag),
                            origen: origen, tamano: tamano, espacio: MotorPDFium.espacioColor)
    }

    /// Lo mismo con el texto de la página cargado.
    private func conTexto<T>(_ pagina: Int, _ trabajo: (FPDF_PAGE, FPDF_TEXTPAGE) -> Result<T, FalloMotor>) -> Result<T, FalloMotor> {
        return conPagina(pagina) { (p: FPDF_PAGE) -> Result<T, FalloMotor> in
            guard let tp = FPDFText_LoadPage(p) else { return .failure(.texto(pagina: pagina)) }
            defer { FPDFText_ClosePage(tp) }
            return trabajo(p, tp)
        }
    }

    /// Caja efectiva (FPDF_GetPageBoundingBox) y giro (/Rotate normalizado) de una página cargada.
    fileprivate static func geometriaDe(_ p: FPDF_PAGE) -> GeometriaPagina {     // 0.48: también MotorPDFium.leerMarcas
        var r = FS_RECTF()
        var caja = CGRect.zero
        if FPDF_GetPageBoundingBox(p, &r) != 0 {
            caja = GeometriaPagina.entre(CGPoint(x: CGFloat(r.left), y: CGFloat(r.bottom)),
                                         CGPoint(x: CGFloat(r.right), y: CGFloat(r.top)))
        }
        let vueltas = Int(FPDFPage_GetRotation(p))     // 0…3, o −1 si falla
        return GeometriaPagina(caja: caja, giro: vueltas < 0 ? 0 : vueltas * 90)
    }

    /// Una letra del texto de una página, con todo lo que dice PDFium de ella.
    private static func leerLetra(_ tp: FPDF_TEXTPAGE, _ i: Int32) -> LetraPDF {
        var iz = 0.0
        var de = 0.0
        var ab = 0.0
        var ar = 0.0
        var caja = CGRect.zero
        if FPDFText_GetCharBox(tp, i, &iz, &de, &ab, &ar) != 0 {
            caja = GeometriaPagina.entre(CGPoint(x: iz, y: ab), CGPoint(x: de, y: ar))
        }
        var r = FS_RECTF()
        var holgada = CGRect.zero
        if FPDFText_GetLooseCharBox(tp, i, &r) != 0 {
            holgada = GeometriaPagina.entre(CGPoint(x: CGFloat(r.left), y: CGFloat(r.bottom)),
                                            CGPoint(x: CGFloat(r.right), y: CGFloat(r.top)))
        }
        var ox = 0.0
        var oy = 0.0
        _ = FPDFText_GetCharOrigin(tp, i, &ox, &oy)
        return LetraPDF(codigo: FPDFText_GetUnicode(tp, i), caja: caja, cajaHolgada: holgada, origen: CGPoint(x: ox, y: oy),
                        generada: FPDFText_IsGenerated(tp, i) == 1, guion: FPDFText_IsHyphen(tp, i) == 1,
                        errorUnicode: FPDFText_HasUnicodeMapError(tp, i) == 1, angulo: FPDFText_GetCharAngle(tp, i),
                        tamano: FPDFText_GetFontSize(tp, i))
    }

    /// Adónde lleva un enlace o un marcador: su destino directo o, si no tiene, su acción. nil si no lleva a ningún sitio.
    private static func accion(_ d: FPDF_DOCUMENT, _ destino: FPDF_DEST?, _ accion: FPDF_ACTION?) -> AccionEnlace? {
        if let dd = destino {
            return paginaDe(d, dd).map { AccionEnlace.pagina($0) } ?? .otra("destino sin página")
        }
        guard let a = accion else { return nil }
        let tipo = FPDFAction_GetType(a)
        if tipo == UInt(PDFACTION_GOTO) {
            guard let dd = FPDFAction_GetDest(d, a), let dp = paginaDe(d, dd) else { return .otra("destino sin página") }
            return .pagina(dp)
        }
        if tipo == UInt(PDFACTION_URI) {
            let n = FPDFAction_GetURIPath(d, a, nil, 0)
            guard n > 0 else { return .otra("dirección vacía") }
            var bytes = [UInt8](repeating: 0, count: Int(n))
            _ = FPDFAction_GetURIPath(d, a, &bytes, n)
            return .uri(String(decoding: bytes.prefix(while: { $0 != 0 }), as: UTF8.self))
        }
        if tipo == UInt(PDFACTION_REMOTEGOTO) || tipo == UInt(PDFACTION_LAUNCH) {
            let n = FPDFAction_GetFilePath(a, nil, 0)
            var bytes = [UInt8](repeating: 0, count: Int(n))
            if n > 0 { _ = FPDFAction_GetFilePath(a, &bytes, n) }
            let ruta = String(decoding: bytes.prefix(while: { $0 != 0 }), as: UTF8.self)
            return .otra((tipo == UInt(PDFACTION_LAUNCH) ? "abrir: " : "otro PDF: ") + ruta)
        }
        if tipo == UInt(PDFACTION_EMBEDDEDGOTO) { return .otra("PDF incrustado") }
        return .otra("acción no admitida")
    }

    /// La página (desde 1) y el punto de un destino; nil si no lleva a ninguna página de este documento.
    private static func paginaDe(_ d: FPDF_DOCUMENT, _ destino: FPDF_DEST) -> DestinoPDF? {
        let indice = Int(FPDFDest_GetDestPageIndex(d, destino))
        guard indice >= 0, indice < Int(FPDF_GetPageCount(d)) else { return nil }
        var hayX: FPDF_BOOL = 0
        var hayY: FPDF_BOOL = 0
        var hayZoom: FPDF_BOOL = 0
        var x: Float = 0
        var y: Float = 0
        var zoom: Float = 0
        var px: CGFloat? = nil
        var py: CGFloat? = nil
        if FPDFDest_GetLocationInPage(destino, &hayX, &hayY, &hayZoom, &x, &y, &zoom) != 0 {
            if hayX != 0 { px = CGFloat(x) }
            if hayY != 0 { py = CGFloat(y) }
        }
        // 0.47: GetLocationInPage solo da el sitio de los /XYZ; los demás lo traen en su vista (VISOR.md §7, «Enlaces
        // (0.47)»: las citas del KOF y de la JIE son /FitR). Del zoom que pidan, nada: se queda el que haya
        if px == nil && py == nil {
            var numeros: UInt = 0
            var v = [FS_FLOAT](repeating: 0, count: 4)
            let vista = FPDFDest_GetView(destino, &numeros, &v)
            if (vista == UInt(PDFDEST_VIEW_FITH) || vista == UInt(PDFDEST_VIEW_FITBH)) && numeros >= 1 {
                if v[0] != 0 { py = CGFloat(v[0]) }     // /FitH null: PDFium da 0 (sin sitio: al principio de la página)
            } else if (vista == UInt(PDFDEST_VIEW_FITV) || vista == UInt(PDFDEST_VIEW_FITBV)) && numeros >= 1 {
                if v[0] != 0 { px = CGFloat(v[0]) }
            } else if vista == UInt(PDFDEST_VIEW_FITR) && numeros >= 4 {
                px = CGFloat(min(v[0], v[2]))
                py = CGFloat(max(v[1], v[3]))
            }
        }
        return DestinoPDF(pagina: indice + 1, x: px, y: py)
    }

    /// El título de un marcador (PDFium lo da en UTF-16LE, terminado en 0).
    private static func tituloMarcador(_ b: FPDF_BOOKMARK) -> String {
        let n = FPDFBookmark_GetTitle(b, nil, 0)
        guard n > 2 else { return "" }
        var unidades = [UInt16](repeating: 0, count: Int(n) / 2 + 1)
        _ = FPDFBookmark_GetTitle(b, &unidades, UInt(unidades.count * 2))
        return String(decoding: unidades.prefix(while: { $0 != 0 }), as: UTF16.self)
    }
    #endif
}

/// 0.48 (F4): lo leído de unas páginas de un PDF por MotorPDFium.leerMarcas: sus marcas (sin juntar: cada página, las suyas) y
/// la geometría de las páginas que tienen alguna
struct TandaMarcas {
    var marcas: [MarcaPDF] = []
    var geometrias: [Int: GeometriaPagina] = [:]
    /// Las páginas del documento
    var paginas = 0
}

extension MotorPDFium {
    /// 0.48 (F4): las marcas de las páginas `desde...hasta` (desde 1) de un PDF, con el color de su programa, en un
    /// FPDF_DOCUMENT que se abre y se cierra aquí mismo. Así se lee la lista de un documento entero sin tocar el suyo (sus
    /// páginas, su reciclado R2, su dibujo de la Mesa) y sin guardar punteros (I10): FPDF_LoadPage analiza el contenido de
    /// cada página y PDFium lo guarda hasta cerrar el documento (con De Grauwe, 257 páginas, +207 MB en la nube si se leen
    /// todas en uno; VISOR.md §7b), así que MesaLectura la pide por tandas. Solo en la cola del motor (I1).
    func leerMarcas(url: URL, desde: Int, hasta: Int) -> Result<TandaMarcas, FalloMotor> {
        dispatchPrecondition(condition: .onQueue(cola))
        #if canImport(CPDFium)
        iniciar()
        guard let d = FPDF_LoadDocument(url.path, nil) else { return .failure(.abrir(codigo: Int(FPDF_GetLastError()))) }
        defer { FPDF_CloseDocument(d) }
        var r = TandaMarcas()
        r.paginas = max(0, Int(FPDF_GetPageCount(d)))
        let a = max(1, desde), b = min(hasta, r.paginas)
        guard a <= b else { return .success(r) }
        for n in a...b {
            guard let p = FPDF_LoadPage(d, Int32(n - 1)) else { continue }
            let suyas = AnotacionesPDFium.leer(p, pagina: n)
            if !suyas.isEmpty {
                r.marcas += suyas
                r.geometrias[n] = DocumentoPDFium.geometriaDe(p)
            }
            FPDF_ClosePage(p)
        }
        return .success(r)
        #else
        return .failure(.sinPDFium)
        #endif
    }
}

/// 0.57 (F6): una página dibujada por PDFium tal cual, con las apariencias de sus anotaciones y sin el dibujo de la Mesa: BGRA,
/// fondo blanco y filas de `ancho` × 4 bytes
struct DibujoTalCual: Equatable {
    let ancho: Int
    let alto: Int
    let datos: [UInt8]
}

extension MotorPDFium {
    /// 0.57 (F6): la página `pagina` (desde 1) de un PDF dibujada por PDFium tal cual (sin la Mesa, que pinta sus marcas por
    /// encima en la vista, I13: esto es para comparar dos ficheros, las pruebas de guardar por los dos caminos de VISOR.md §10b),
    /// en un FPDF_DOCUMENT que se abre y se cierra aquí mismo, como leerMarcas. Solo en la cola del motor (I1).
    func dibujoTalCual(url: URL, pagina: Int, escala: Double) -> Result<DibujoTalCual, FalloMotor> {
        dispatchPrecondition(condition: .onQueue(cola))
        #if canImport(CPDFium)
        iniciar()
        guard let d = FPDF_LoadDocument(url.path, nil) else { return .failure(.abrir(codigo: Int(FPDF_GetLastError()))) }
        defer { FPDF_CloseDocument(d) }
        guard pagina >= 1, pagina <= Int(FPDF_GetPageCount(d)), let p = FPDF_LoadPage(d, Int32(pagina - 1)) else {
            return .failure(.pagina(pagina))
        }
        defer { FPDF_ClosePage(p) }
        let tamano = CGSize(width: CGFloat(FPDF_GetPageWidthF(p)), height: CGFloat(FPDF_GetPageHeightF(p)))
        let m = MotorPDFium.medidasMapa(tamano, escala: escala)
        let fila = m.ancho * 4
        var datos = [UInt8](repeating: 255, count: fila * m.alto)
        let hecho: Bool = datos.withUnsafeMutableBytes { buf -> Bool in
            guard let base = buf.baseAddress,
                  let mapa = FPDFBitmap_CreateEx(Int32(m.ancho), Int32(m.alto), Int32(FPDFBitmap_BGRA), base, Int32(fila)) else {
                return false
            }
            defer { FPDFBitmap_Destroy(mapa) }
            _ = FPDFBitmap_FillRect(mapa, 0, 0, Int32(m.ancho), Int32(m.alto), 0xFFFFFFFF)
            FPDF_RenderPageBitmap(mapa, p, 0, 0, Int32(m.ancho), Int32(m.alto), 0, Int32(FPDF_ANNOT))
            return true
        }
        guard hecho else { return .failure(.mapaDeBits(ancho: m.ancho, alto: m.alto)) }
        return .success(DibujoTalCual(ancho: m.ancho, alto: m.alto, datos: datos))
        #else
        return .failure(.sinPDFium)
        #endif
    }
}

#if canImport(CPDFium)
/// 0.48 (F4): las anotaciones de una página cargada, con PDFium (solo aquí: I1): leerlas como marcas (Marcas.swift) y
/// ponerles el dibujo de la Mesa (VISOR.md §7b). Solo en la cola del motor.
enum AnotacionesPDFium {
    /// La clase (/Subtype) de las que lee la Mesa (Marcas.tipos); nil, las demás
    static func clase(_ t: FPDF_ANNOTATION_SUBTYPE) -> String? {
        switch t {
        case FPDF_ANNOT_HIGHLIGHT: return "Highlight"
        case FPDF_ANNOT_UNDERLINE: return "Underline"
        case FPDF_ANNOT_STRIKEOUT: return "StrikeOut"
        case FPDF_ANNOT_FREETEXT: return "FreeText"
        case FPDF_ANNOT_TEXT: return "Text"
        case FPDF_ANNOT_SQUIGGLY: return "Squiggly"
        case FPDF_ANNOT_INK: return "Ink"
        case FPDF_ANNOT_SQUARE: return "Square"
        case FPDF_ANNOT_CIRCLE: return "Circle"
        case FPDF_ANNOT_LINE: return "Line"
        case FPDF_ANNOT_POLYGON: return "Polygon"
        case FPDF_ANNOT_POLYLINE: return "PolyLine"
        case FPDF_ANNOT_STAMP: return "Stamp"
        case FPDF_ANNOT_CARET: return "Caret"
        default: return nil
        }
    }

    /// Un texto de su diccionario (/NM, /Contents, /T, /DA…); "" si no está (PDFium lo da en UTF-16LE, terminado en 0)
    static func texto(_ a: FPDF_ANNOTATION, _ clave: String) -> String {
        let n = FPDFAnnot_GetStringValue(a, clave, nil, 0)
        guard n > 2 else { return "" }
        var unidades = [UInt16](repeating: 0, count: Int(n) / 2 + 1)
        _ = FPDFAnnot_GetStringValue(a, clave, &unidades, UInt(unidades.count * 2))
        return String(decoding: unidades.prefix(while: { $0 != 0 }), as: UTF16.self)
    }

    /// Su /Rect, normalizado
    static func caja(_ a: FPDF_ANNOTATION) -> CGRect? {
        var r = FS_RECTF()
        guard FPDFAnnot_GetRect(a, &r) != 0 else { return nil }
        return GeometriaPagina.entre(CGPoint(x: CGFloat(r.left), y: CGFloat(r.bottom)), CGPoint(x: CGFloat(r.right), y: CGFloat(r.top)))
    }

    /// Sus renglones: el recuadro de cada cuadrilátero (/QuadPoints), en el espacio del PDF
    static func renglones(_ a: FPDF_ANNOTATION) -> [CGRect] {
        let n = FPDFAnnot_CountAttachmentPoints(a)
        var res: [CGRect] = []
        var k = 0
        while k < n && k < 2000 {
            var q = FS_QUADPOINTSF()
            if FPDFAnnot_GetAttachmentPoints(a, k, &q) != 0 {
                let xs = [q.x1, q.x2, q.x3, q.x4].map { CGFloat($0) }
                let ys = [q.y1, q.y2, q.y3, q.y4].map { CGFloat($0) }
                if let x0 = xs.min(), let x1 = xs.max(), let y0 = ys.min(), let y1 = ys.max(), x1 > x0, y1 > y0 {
                    res.append(CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))
                }
            }
            k += 1
        }
        return res
    }

    private static func hex(_ r: UInt32, _ g: UInt32, _ b: UInt32) -> String {
        String(format: "#%02X%02X%02X", min(r, 255), min(g, 255), min(b, 255))
    }

    /// Su color (#RRGGBB): su /C o, si trae dibujo propio (entonces PDFium no da el /C), el del primer relleno o trazo de su
    /// dibujo, bajando por sus formularios (en el corpus, 314 de 314 marcas: VISOR.md §7b); "" si no se sabe
    static func color(_ a: FPDF_ANNOTATION) -> String {
        var r: UInt32 = 0, g: UInt32 = 0, b: UInt32 = 0, al: UInt32 = 0
        if FPDFAnnot_GetColor(a, FPDFANNOT_COLORTYPE_Color, &r, &g, &b, &al) != 0 { return hex(r, g, b) }
        var objetos: [FPDF_PAGEOBJECT] = []
        let n = Int(FPDFAnnot_GetObjectCount(a))
        var i = 0
        while i < n && i < 64 {
            if let o = FPDFAnnot_GetObject(a, Int32(i)) { objetos.append(o) }
            i += 1
        }
        return delDibujo(objetos, nivel: 0) ?? ""
    }

    private static func delDibujo(_ objetos: [FPDF_PAGEOBJECT], nivel: Int) -> String? {
        for o in objetos {
            let t = FPDFPageObj_GetType(o)
            if t == FPDF_PAGEOBJ_PATH {
                var modo: Int32 = 0
                var trazo: FPDF_BOOL = 0
                guard FPDFPath_GetDrawMode(o, &modo, &trazo) != 0 else { continue }
                var r: UInt32 = 0, g: UInt32 = 0, b: UInt32 = 0, al: UInt32 = 0
                if modo != 0 && FPDFPageObj_GetFillColor(o, &r, &g, &b, &al) != 0 { return hex(r, g, b) }
                if trazo != 0 && FPDFPageObj_GetStrokeColor(o, &r, &g, &b, &al) != 0 { return hex(r, g, b) }
            } else if t == FPDF_PAGEOBJ_FORM && nivel < 4 {
                let n = Int(FPDFFormObj_CountObjects(o))
                var hijos: [FPDF_PAGEOBJECT] = []
                var i = 0
                while i < n && i < 64 {
                    if let h = FPDFFormObj_GetObject(o, UInt(i)) { hijos.append(h) }
                    i += 1
                }
                if let c = delDibujo(hijos, nivel: nivel + 1) { return c }
            }
        }
        return nil
    }

    /// El texto que hay debajo de unos renglones (espacio del PDF), juntos con un espacio
    static func textoDebajo(_ tp: FPDF_TEXTPAGE, _ cajas: [CGRect]) -> String {
        var partes: [String] = []
        for c in cajas.prefix(400) {
            let izq = Double(c.minX), arriba = Double(c.maxY), der = Double(c.maxX), abajo = Double(c.minY)
            let n = FPDFText_GetBoundedText(tp, izq, arriba, der, abajo, nil, 0)
            guard n > 0 else { continue }
            var u = [UInt16](repeating: 0, count: Int(n) + 1)
            let m = FPDFText_GetBoundedText(tp, izq, arriba, der, abajo, &u, Int32(u.count))
            let t = String(decoding: u.prefix(Int(max(0, m))).prefix(while: { $0 != 0 }), as: UTF16.self)
            let limpio = t.trimmingCharacters(in: .whitespacesAndNewlines)
            if !limpio.isEmpty { partes.append(limpio) }
        }
        return partes.joined(separator: " ")
    }

    /// Las marcas de una página cargada (número desde 1), como MesaMac.marcasLeidas: id (/NM o el de respaldo), clase, tipo,
    /// renglones, color, comentario, texto de debajo, autor y, en un cuadro de texto, su letra. Desde la 0.48.1, los renglones
    /// de un resaltado son los que pinta la Mesa (Marcas.franjas; el texto de debajo, con los del fichero) y `escondidas`
    /// son los números de las anotaciones que la Mesa esconde a PDFium para pintarlas ella: esas no salen como escondidas.
    static func leer(_ p: FPDF_PAGE, pagina: Int, escondidas: Set<Int> = []) -> [MarcaPDF] {
        let n = Int(FPDFPage_GetAnnotCount(p))
        guard n > 0 else { return [] }
        var res: [MarcaPDF] = []
        var conTexto: [(Int, [CGRect])] = []
        var i = 0
        while i < n && i < 5000 {
            defer { i += 1 }
            guard let a = FPDFPage_GetAnnot(p, Int32(i)) else { continue }
            defer { FPDFPage_CloseAnnot(a) }
            guard let suClase = clase(FPDFAnnot_GetSubtype(a)), let tipo = Marcas.tipos[suClase], let rect = caja(a) else { continue }
            let nm = texto(a, "NM").trimmingCharacters(in: .whitespacesAndNewlines)
            let id = nm.isEmpty ? Marcas.idDeRespaldo(pagina: pagina, clase: suClase, rect) : nm
            var cajas = [rect]
            var debajo = cajas
            if Marcas.deLineas.contains(tipo) {
                let rs = renglones(a)
                if !rs.isEmpty { cajas = rs }
                debajo = cajas
                if suClase == "Highlight" {
                    let f = Marcas.franjas(cajas)
                    if !f.isEmpty { cajas = f }
                }
            }
            var m = MarcaPDF(id: id, clase: suClase, tipo: tipo, lineas: cajas.map { LineaMarca(pagina: pagina, caja: $0) },
                             color: color(a), comentario: texto(a, "Contents"), texto: "", autor: texto(a, "T"), tamano: nil)
            m.oculta = (FPDFAnnot_GetFlags(a) & 2) != 0 && !escondidas.contains(i)     // FPDF_ANNOT_FLAG_HIDDEN
            if tipo == "texto" {
                m.texto = m.comentario
                m.comentario = ""
                let l = Marcas.letra(deDA: texto(a, "DA"))
                m.tamano = l.tamano ?? 12
                m.color = l.color ?? ""
            }
            if Marcas.deLineas.contains(tipo) { conTexto.append((res.count, debajo)) }
            res.append(m)
        }
        if !conTexto.isEmpty, let tp = FPDFText_LoadPage(p) {
            for (k, cajas) in conTexto { res[k].texto = textoDebajo(tp, cajas) }
            FPDFText_ClosePage(tp)
        }
        return res
    }

    /// 0.48.1: lo que hace `homogeneizar` con una página: cuántas marcas del PDF pinta la Mesa, lo que pinta (también las del
    /// diario) y los números de las anotaciones que esconde a PDFium
    struct Homogeneizado {
        var hechas = 0
        var pintadas: [MarcaPintada] = []
        var escondidas = Set<Int>()
    }

    /// 0.49: cómo era una anotación la primera vez que se preparó su página en un FPDF_DOCUMENT, antes de dibujarla: su /F
    /// (para volver a él) y su id. El id se guarda porque, al dibujar la página, PDFium cambia el /Rect de algunas (agranda
    /// el de los trazos a mano por su grosor y deja las notas en 20 × 20), y con él cambiaría el id de respaldo; así sigue
    /// siendo el que dio LectorMarcas, que no las dibuja.
    struct Primera: Equatable {
        let banderas: Int32
        let id: String
    }

    /// 0.48: las marcas de una página recién cargada, con el dibujo de la Mesa (VISOR.md §7b), solo en la memoria: el fichero
    /// no cambia. Desde la 0.48.1, los resaltados no los pinta PDFium (renglón a renglón, con el color dos veces donde se
    /// pisaban) sino la Mesa (PintorMarcas), de una vez y con los renglones de Marcas.franjas; desde la 0.49, también los
    /// subrayados y los tachados (I13), y con el diario: una marca de texto cambiada se pinta como dice el diario, y una
    /// borrada (de cualquier tipo) se esconde. Las de texto se esconden a PDFium con el bit Hidden de /F; las demás se quedan
    /// como las dibuja PDFium. `primeras`, cómo era cada anotación la primera vez (Primera: su /F, para volver a él si deja de
    /// estar borrada y saber si venía escondida en el fichero, que entonces no se pinta, y su id). Las de texto, la primera
    /// vez, también con el color de la Mesa en la memoria (para quien lea las marcas de la página).
    /// Desde la 0.51, también las notas: todas con el icono de la Mesa (IconoNota), como las dibuja el visor de Apple; y los
    /// cuadros de texto cambiados (los del diario) o sobre los que se escribe: los del fichero sin tocar, con su dibujo, el de
    /// PDFium. Las ocultas del diario (DiarioMarcas.ocultas) no se pintan. Desde la 0.61, lo escrito a mano (Ink) con otra
    /// versión en el diario (un «trazo» del iPad), escondido: lo pinta el iPad encima de la página.
    static func homogeneizar(_ p: FPDF_PAGE, pagina: Int, diario: DiarioMarcas, primeras: inout [Int: Primera]) -> Homogeneizado {
        let n = Int(FPDFPage_GetAnnotCount(p))
        var h = Homogeneizado()
        var i = 0
        while i < n && i < 5000 {
            defer { i += 1 }
            guard let a = FPDFPage_GetAnnot(p, Int32(i)) else { continue }
            defer { FPDFPage_CloseAnnot(a) }
            guard let c = clase(FPDFAnnot_GetSubtype(a)), Marcas.tipos[c] != nil, let rect = caja(a) else { continue }
            let ahora = FPDFAnnot_GetFlags(a)
            let antes = primeras[i]
            let primera = antes == nil
            let id: String
            if let x = antes {
                id = x.id
            } else {
                let nm = texto(a, "NM").trimmingCharacters(in: .whitespacesAndNewlines)
                id = nm.isEmpty ? Marcas.idDeRespaldo(pagina: pagina, clase: c, rect) : nm
                primeras[i] = Primera(banderas: ahora, id: id)
            }
            let original = antes?.banderas ?? ahora
            let enFichero = (original & 2) != 0         // FPDF_ANNOT_FLAG_HIDDEN, como venía
            let cambio = diario[id]
            let oculta = diario.ocultas.contains(id)    // 0.51
            var esconder = enFichero
            if case .borrada? = cambio { esconder = true }
            // 0.61: lo escrito a mano del fichero cambiado en el diario (otra versión de sus trazos, en el iPad) lo pinta la
            // Mesa encima de la página: la de PDFium, escondida (en el Mac nunca pasa: no escribe a mano)
            if case .dibujo(let x)? = cambio, x.tipo == "trazo" { esconder = true }
            var deLaMesa = false
            if let forma = FormaMarca.de(clase: c) {
                // las de texto y las notas, siempre; un cuadro de texto, si ha cambiado o se escribe encima (0.51)
                deLaMesa = forma != .texto || oculta
                if case .dibujo? = cambio { deLaMesa = true }
            }
            if let forma = FormaMarca.de(clase: c), deLaMesa {
                esconder = true                          // las pinta la Mesa (I13)
                var delFichero = !enFichero && !oculta
                if case .dibujo? = cambio { delFichero = false }
                if case .borrada? = cambio { delFichero = false }
                if delFichero, let dibujo = ColorMarca.paraDibujar(clase: c, color: color(a), comentario: texto(a, "Contents")) {
                    var cajas = forma.deRenglones ? renglones(a) : []
                    if cajas.isEmpty { cajas = [rect] }  // sin /QuadPoints, su /Rect (como `leer`); una nota, su /Rect
                    let rs = forma == .resaltado ? Marcas.franjas(cajas) : cajas
                    if !rs.isEmpty {
                        h.pintadas.append(MarcaPintada(forma: forma, franjas: rs, hex: dibujo.hex, opacidad: dibujo.opacidad))
                        h.hechas += 1
                    }
                    if primera, let rgb = ColorMarca.rgb(dibujo.hex), FPDFAnnot_SetAP(a, FPDF_ANNOT_APPEARANCEMODE_NORMAL, nil) != 0 {
                        let alfa = UInt32(max(0, min(255, (dibujo.opacidad * 255).rounded())))
                        _ = FPDFAnnot_SetColor(a, FPDFANNOT_COLORTYPE_Color, UInt32(rgb.0), UInt32(rgb.1), UInt32(rgb.2), alfa)
                    }
                }
            }
            let quiero: Int32 = esconder ? (original | 2) : original
            if quiero != ahora { _ = FPDFAnnot_SetFlags(a, quiero) }
            if esconder && !enFichero { h.escondidas.insert(i) }
        }
        // las nuevas o cambiadas del diario con renglones en esta página, encima y en el orden en que se hicieron (desde la
        // 0.51, sin las ocultas)
        for m in diario.aPintar {
            if let x = Marcas.pintada(m, pagina: pagina) { h.pintadas.append(x) }
        }
        return h
    }
}
#endif
