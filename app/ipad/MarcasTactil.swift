// La app del iPad (0.60, F6; main/VISOR.md §13) · Las marcas: hacerlas, cambiarlas y guardarlas en el PDF.
//
// Lo que no depende de las pestañas ni de los gestos, para MesaTactil (que decide cuándo) y para las pruebas:
// - MarcasTactil: una marca nueva de lo seleccionado (como MesaLectura.marcar en el Mac, con el id de nuevoId de mesa.js), lo
//   que lleva el menú de una marca elegida según su tipo y lo que el iPad sabe guardar, y el encargo de guardar que sale del
//   diario (como `guardar` de mesa.js: lo nuevo o cambiado, `poner`, y lo borrado del fichero, `quitar`).
// - GuardadoTactil: guardar con MuPDF en C dentro de la app (tcee_guardar, de app/mac/MuPDF/guardar.c, con el mismo encargo
//   y la misma respuesta que la herramienta del Mac y que scripts/mesa_guardar.py: VISOR.md §10b), en una copia del PDF que,
//   si sale bien y parece entera, sustituye al fichero de una vez (FileManager.replaceItemAt): un fallo a medias nunca deja
//   el PDF roto. En el iPad no hay Python: lo que la herramienta del Mac le pasaría («usar-python», unos casos raros de
//   marcas de otros programas) no se guarda; se dice y las marcas siguen sin guardar en su pestaña.
// Sin MuPDF (la app se fabricó sin él: scripts/instalar_mupdf_ios.sh no pudo), las marcas se hacen y se ven, pero no se
// guardan: GuardadoTactil.disponible lo dice.

import UIKit
#if canImport(CMuPDFGuardar)
import CMuPDFGuardar
#endif

/// 0.60: lo que hace una opción del menú de edición
enum AccionMenuTactil: Equatable {
    case copiar
    /// Resaltar, subrayar o tachar lo seleccionado (resaltado, subrayado o tachado)
    case marcar(String)
    /// Otro color para la marca elegida (amarillo, verde, azul o rojo: ColorMarca.pincel)
    case color(String)
    case comentar
    case borrar
}

/// 0.60: una opción del menú de edición, como la decide MesaTactil; VistaLecturaTactil la convierte en UIAction o, con
/// `hijos`, en un submenú
struct OpcionMenuTactil: Equatable {
    var titulo: String
    /// Un símbolo de SF Symbols
    var icono: String? = nil
    /// El color del icono (#RRGGBB), para los colores de las marcas
    var colorIcono: String? = nil
    var accion: AccionMenuTactil? = nil
    var marcada = false
    var destructiva = false
    var hijos: [OpcionMenuTactil] = []
}

/// 0.60: lo que pasó al guardar las marcas de una pestaña
enum ResultadoGuardarTactil: Equatable {
    /// Guardadas en el PDF (puestas y quitadas)
    case hecho(puestas: Int, quitadas: Int)
    /// No había nada sin guardar
    case nada
    /// No se ha podido: el texto para el usuario. Las marcas siguen sin guardar en su pestaña
    case fallo(String)

    var bien: Bool {
        if case .fallo = self { return false }
        return true
    }
}

enum MarcasTactil {
    /// Los nombres de los colores del pincel, para el menú
    static let nombresColor: [String: String] = ["amarillo": "Amarillo", "verde": "Verde", "azul": "Azul", "rojo": "Rojo"]
    /// Lo que se puede errar con el dedo al tocar una marca, en puntos del PDF (en el Mac, con el ratón, 2)
    static let holgura: CGFloat = 4
    /// Como mucho tantos renglones por marca (como MesaLectura.marcar)
    static let maximoRenglones = 2000
    /// Dónde se recuerda el último color usado para resaltar y subrayar (como colorPincel de mesa.js)
    static let claveColor = "TCEE.colorPincel"

    private static var cuenta = 0

    /// Un id nuevo, como nuevoId de mesa.js: «tcee-» y los milisegundos de ahora y una cuenta, en base 36. Solo en el hilo
    /// principal
    static func nuevoId(ahora: Date = Date()) -> String {
        cuenta += 1
        let ms = Int64((ahora.timeIntervalSince1970 * 1000).rounded(.down))
        return "tcee-\(String(ms, radix: 36))-\(String(cuenta, radix: 36))"
    }

    /// El color del pincel recordado (amarillo si no hay ninguno o no es de los cuatro)
    static func colorRecordado(_ guardado: String?) -> String {
        guard let c = guardado, ColorMarca.pincel.contains(c) else { return "amarillo" }
        return c
    }

    /// Una marca nueva de renglones (resaltado, subrayado o tachado) con los recuadros de lo seleccionado (espacio del PDF),
    /// como MesaLectura.marcar en el Mac: solo los renglones de páginas del documento y de más de medio punto por lado (como
    /// mucho `maximoRenglones`); los de un resaltado, en franjas (Marcas.franjasPorPagina); el color, el de la Mesa para su
    /// tipo (ColorMarca.hexDe: tachar, siempre rojo). nil si no queda ningún renglón
    static func nueva(tipo: String, color: String, lineas: [LineaMarca], paginas: Int, id: String) -> MarcaPDF? {
        guard Marcas.deLineas.contains(tipo), let clase = Marcas.claseDe(tipo: tipo) else { return nil }
        let pedidas = Array(lineas.prefix(maximoRenglones).filter {
            $0.pagina >= 1 && $0.pagina <= paginas && $0.caja.width > 0.5 && $0.caja.height > 0.5
        })
        guard !pedidas.isEmpty else { return nil }
        let renglones = clase == "Highlight" ? Marcas.franjasPorPagina(pedidas) : pedidas
        return MarcaPDF(id: id, clase: clase, tipo: Marcas.tipos[clase] ?? tipo, lineas: renglones,
                        color: ColorMarca.hexDe(tipo: tipo, color: color), comentario: "", texto: "", autor: "", tamano: nil)
    }

    /// Un mensaje para un agente (lo hace la Mesa del Mac): un resaltado o un subrayado cuyo comentario lo dice
    static func esMensaje(_ m: MarcaPDF) -> Bool {
        return (m.tipo == "resaltado" || m.tipo == "subrayado") && ColorMarca.esMensaje(m.comentario)
    }

    /// Si una marca tiene comentario (sin contar los blancos)
    static func conComentario(_ m: MarcaPDF) -> Bool {
        return !m.comentario.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// El menú de una marca elegida, según su tipo y lo que sabe guardar el iPad (guardar.c, sin Python):
    /// - un resaltado y un subrayado: su color (los cuatro del pincel, con el suyo marcado), su comentario y borrarla;
    /// - un tachado (siempre rojo) y una nota: su comentario y borrarla;
    /// - un mensaje para un agente (es de la bandeja del Mac), un cuadro de texto (en la 0.60.1) y las de otros tipos (trazos,
    ///   formas, sellos…): solo borrarla.
    static func menu(de m: MarcaPDF) -> [OpcionMenuTactil] {
        var r: [OpcionMenuTactil] = []
        let mensaje = esMensaje(m)
        if (m.tipo == "resaltado" || m.tipo == "subrayado") && !mensaje {
            let suyo = ColorMarca.nombre(m.color, tipo: m.tipo)
            let colores = ColorMarca.pincel.map { c in
                OpcionMenuTactil(titulo: nombresColor[c] ?? c, icono: "circle.fill",
                                 colorIcono: ColorMarca.hexDe(tipo: m.tipo, color: c), accion: .color(c), marcada: c == suyo)
            }
            r.append(OpcionMenuTactil(titulo: "Color", icono: "paintpalette", hijos: colores))
        }
        if (Marcas.deLineas.contains(m.tipo) || m.tipo == "nota") && !mensaje {
            r.append(OpcionMenuTactil(titulo: conComentario(m) ? "Comentario…" : "Comentar…", icono: "text.bubble",
                                      accion: .comentar))
        }
        r.append(OpcionMenuTactil(titulo: "Borrar", icono: "trash", accion: .borrar, destructiva: true))
        return r
    }

    /// El menú de lo seleccionado: copiarlo y marcarlo (el resaltado y el subrayado, con el color del pincel)
    static func menuSeleccion() -> [OpcionMenuTactil] {
        return [
            OpcionMenuTactil(titulo: "Copiar", icono: "doc.on.doc", accion: .copiar),
            OpcionMenuTactil(titulo: "Resaltar", icono: "highlighter", accion: .marcar("resaltado")),
            OpcionMenuTactil(titulo: "Subrayar", icono: "underline", accion: .marcar("subrayado")),
            OpcionMenuTactil(titulo: "Tachar", icono: "strikethrough", accion: .marcar("tachado")),
        ]
    }

    /// La marca con otro color del pincel (nil si no es un resaltado ni un subrayado, o si ya lo tiene), como la manda
    /// mesa.js a MesaLectura.marcar: los renglones de un resaltado, en franjas
    static func conColor(_ m: MarcaPDF, _ color: String) -> MarcaPDF? {
        guard m.tipo == "resaltado" || m.tipo == "subrayado", ColorMarca.pincel.contains(color) else { return nil }
        var x = m
        x.color = ColorMarca.hexDe(tipo: m.tipo, color: color)
        if x.clase == "Highlight" { x.lineas = Marcas.franjasPorPagina(m.lineas) }
        return x == m ? nil : x
    }

    /// El cambio de una marca con otro comentario, como lo hace MesaLectura.marcar en el Mac: una nota que no estaba ya en el
    /// diario como dibujo, solo su comentario (su dibujo no cambia); las de renglones, la marca entera otra vez (en franjas,
    /// un resaltado). nil si el comentario es el mismo o si la marca no se comenta en el iPad (`menu`)
    static func conComentario(_ m: MarcaPDF, _ comentario: String, enDiario: CambioMarca?) -> (cambio: CambioMarca, nueva: MarcaPDF)? {
        guard comentario != m.comentario, (Marcas.deLineas.contains(m.tipo) || m.tipo == "nota"), !esMensaje(m) else { return nil }
        var x = m
        x.comentario = comentario
        if m.tipo == "nota" {
            if case .dibujo? = enDiario { return (cambio: CambioMarca.dibujo(x), nueva: x) }
            return (cambio: CambioMarca.comentario(comentario), nueva: x)
        }
        if x.clase == "Highlight" { x.lineas = Marcas.franjasPorPagina(m.lineas) }
        return (cambio: CambioMarca.dibujo(x), nueva: x)
    }

    /// Si dos versiones de una marca se pintan igual (otro comentario, sin dejar de ser o pasar a ser un mensaje): entonces
    /// no hace falta volver a dibujar sus páginas
    static func mismoDibujo(_ a: MarcaPDF?, _ b: MarcaPDF?) -> Bool {
        guard let a = a, let b = b else { return false }
        return a.clase == b.clase && a.lineas == b.lineas && a.color == b.color && a.oculta == b.oculta
            && ColorMarca.esMensaje(a.comentario) == ColorMarca.esMensaje(b.comentario)
    }

    /// Lo que hay que guardar de un diario, como `guardar` de mesa.js: `poner`, cada marca nueva o cambiada como la pide
    /// tcee_guardar ({id, tipo, color, lineas, comentario, texto, tamano}: paraGuardar), en el orden del diario; las de
    /// solo otro comentario (una nota del fichero), con lo demás como en el fichero; y `quitar`, los ids de las del fichero
    /// borradas
    static func encargo(_ d: DiarioMarcas, fichero: [MarcaPDF], deFichero: Set<String>) -> (poner: [[String: Any]], quitar: [String]) {
        var poner: [[String: Any]] = []
        var quitar: [String] = []
        for id in d.orden {
            switch d[id] {
            case .dibujo(let m)?:
                poner.append(paraGuardar(m))
            case .comentario(let c)?:
                guard var x = fichero.first(where: { $0.id == id }) else { continue }
                x.comentario = c
                poner.append(paraGuardar(x))
            case .borrada?:
                if deFichero.contains(id) { quitar.append(id) }
            case nil:
                continue
            }
        }
        return (poner, quitar)
    }

    /// Una marca como la pide guardar (paraGuardar de mesa.js, con el tipo y el color que le da la página: deLaEnvoltura):
    /// un mensaje, «mensaje»; el color, el de la Mesa más parecido (ColorMarca.nombre y hexDe; un cuadro de texto, el de su
    /// letra); los renglones con su página, en el espacio del PDF; el texto, solo el de un cuadro de texto; su letra, 0 si
    /// no la tiene
    static func paraGuardar(_ m: MarcaPDF) -> [String: Any] {
        let tipo = m.tipo == "resaltado" && ColorMarca.esMensaje(m.comentario) ? "mensaje" : m.tipo
        let color = tipo == "texto" ? ColorMarca.hexDe(tipo: "texto", color: m.color)
                                    : ColorMarca.hexDe(tipo: tipo, color: ColorMarca.nombre(m.color, tipo: tipo))
        return ["id": m.id, "tipo": tipo, "color": color, "lineas": m.lineas.map { Marcas.caja($0.caja, pagina: $0.pagina) },
                "comentario": m.comentario, "texto": tipo == "texto" ? m.texto : "", "tamano": m.tamano ?? 0]
    }

    /// Lo que se apunta en el registro de un diario: cuántos cambios de cada clase (nunca su texto)
    static func resumen(_ d: DiarioMarcas) -> String {
        var cuentas: [String: Int] = [:]
        for id in d.orden {
            switch d[id] {
            case .dibujo?: cuentas["dibujo", default: 0] += 1
            case .comentario?: cuentas["comentario", default: 0] += 1
            case .borrada?: cuentas["borrada", default: 0] += 1
            case nil: break
            }
        }
        let r = cuentas.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
        return r.isEmpty ? "nada" : r
    }

    /// Un color #RRGGBB para UIKit (gris si no lo es)
    static func color(_ hex: String, alfa: CGFloat = 1) -> UIColor {
        guard let c = ColorMarca.rgb(hex) else { return UIColor(white: 0.5, alpha: alfa) }
        return UIColor(red: CGFloat(c.0) / 255, green: CGFloat(c.1) / 255, blue: CGFloat(c.2) / 255, alpha: alfa)
    }
}

/// 0.60: la respuesta de tcee_guardar (la misma que la de la herramienta del Mac y mesa_guardar.py): {ok, incremental,
/// puestas, quitadas} o {ok: false, codigo, error}
struct RespuestaGuardar: Equatable {
    var ok = false
    var incremental = true
    var puestas = 0
    var quitadas = 0
    var codigo = ""
    var error = ""

    static func de(_ texto: String) -> RespuestaGuardar {
        var r = RespuestaGuardar()
        guard let datos = texto.data(using: .utf8),
              let d = (try? JSONSerialization.jsonObject(with: datos)) as? [String: Any] else {
            r.codigo = "respuesta"
            r.error = "MuPDF ha contestado algo que no se entiende."
            return r
        }
        r.ok = (d["ok"] as? Bool) == true
        r.incremental = (d["incremental"] as? Bool) ?? true
        r.puestas = (d["puestas"] as? NSNumber)?.intValue ?? 0
        r.quitadas = (d["quitadas"] as? NSNumber)?.intValue ?? 0
        r.codigo = d["codigo"] as? String ?? (r.ok ? "" : "?")
        r.error = d["error"] as? String ?? ""
        return r
    }

    /// Un fallo, con su código y su texto
    static func fallo(_ codigo: String, _ error: String) -> RespuestaGuardar {
        return RespuestaGuardar(ok: false, incremental: true, puestas: 0, quitadas: 0, codigo: codigo, error: error)
    }

    /// Lo que se le dice al usuario de un fallo
    var paraElUsuario: String {
        switch codigo {
        case "usar-python":
            return "El iPad aún no sabe guardar algún cambio de una marca de otro programa (\(error)). En el Mac sí: guárdalo "
                + "desde la Mesa del Mac o deshaz ese cambio."
        case "protegido":
            return "El PDF pide contraseña: la Mesa no puede guardar en él."
        case "sin-mupdf":
            return error
        default:
            return error.isEmpty ? "MuPDF no ha podido guardarlas (\(codigo))." : error
        }
    }
}

/// 0.60: guardar las marcas en un PDF con MuPDF en C, dentro de la app, sin tocar el fichero hasta el final
enum GuardadoTactil {
    /// Si la app se fabricó con MuPDF (la tarea del iPad, con scripts/instalar_mupdf_ios.sh)
    static var disponible: Bool {
        #if canImport(CMuPDFGuardar)
        return true
        #else
        return false
        #endif
    }

    /// La versión de MuPDF con la que se fabricó (para el registro); nil sin él
    static var version: String? {
        #if canImport(CMuPDFGuardar)
        guard let v = tcee_guardar_version_mupdf() else { return nil }
        return String(cString: v)
        #else
        return nil
        #endif
    }

    /// Su cola: de una en una, ni en el hilo principal ni en la del motor (I9: PDFium no espera a MuPDF)
    static let cola = DispatchQueue(label: "es.oposiciontcee.ipad.guardar", qos: .userInitiated)

    /// Guarda en el PDF de `url` las marcas de `poner` y quita las de `quitar` (el encargo de MarcasTactil.encargo). En una
    /// copia en la carpeta de sustituir de su mismo disco: tcee_guardar trabaja en ella y, si sale bien y la copia parece
    /// entera («%PDF-» al principio y «%%EOF» al final: Recarga.pareceCompleto), sustituye al fichero de una vez; si no, el
    /// fichero no se ha tocado. Solo en `cola`
    static func guardar(_ url: URL, poner: [[String: Any]], quitar: [String]) -> RespuestaGuardar {
        dispatchPrecondition(condition: .onQueue(cola))
        guard disponible else {
            return .fallo("sin-mupdf", "Esta app del iPad se fabricó sin MuPDF, lo que guarda las marcas: se ven, pero no se "
                          + "pueden guardar en el PDF. Vuelve a lanzar la tarea «Probar la app en el simulador de iPad» y, si "
                          + "sigue igual, díselo a Claude (el registro está en main/app/.ipad.log).")
        }
        let fm = FileManager.default
        let carpeta: URL
        do {
            carpeta = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: url, create: true)
        } catch {
            return .fallo("copia", "No he podido preparar la copia del PDF para guardar: \(error.localizedDescription)")
        }
        defer { try? fm.removeItem(at: carpeta) }
        let copia = carpeta.appendingPathComponent(url.lastPathComponent)
        do {
            try fm.copyItem(at: url, to: copia)
        } catch {
            return .fallo("copia", "No he podido hacer la copia del PDF para guardar: \(error.localizedDescription)")
        }
        let encargo: [String: Any] = ["pdf": copia.path, "poner": poner, "quitar": quitar]
        guard let datos = try? JSONSerialization.data(withJSONObject: encargo) else {
            return .fallo("encargo", "No he podido preparar el encargo de guardar.")
        }
        let r = RespuestaGuardar.de(llamar(datos))
        guard r.ok else { return r }
        guard r.puestas > 0 || r.quitadas > 0 else { return r }        // nada cambió en la copia: el fichero se queda
        let bytes = (try? fm.attributesOfItem(atPath: copia.path)[.size] as? NSNumber)?.int64Value ?? 0
        guard bytes > 0, empiezaComoPDF(copia), let ultimos = Recarga.ultimos(copia, bytes: bytes),
              Recarga.pareceCompleto(ultimos) else {
            return .fallo("comprobar", "Lo guardado no parece un PDF entero: no he tocado el fichero.")
        }
        do {
            _ = try fm.replaceItemAt(url, withItemAt: copia, backupItemName: nil, options: [])
        } catch {
            return .fallo("sustituir", "No he podido poner el PDF guardado en su sitio: \(error.localizedDescription)")
        }
        return r
    }

    /// tcee_guardar con el encargo (JSON en UTF-8): su respuesta
    private static func llamar(_ datos: Data) -> String {
        #if canImport(CMuPDFGuardar)
        let texto: String? = datos.withUnsafeBytes { (b: UnsafeRawBufferPointer) -> String? in
            guard let base = b.baseAddress?.assumingMemoryBound(to: CChar.self), let r = tcee_guardar(base, b.count) else {
                return nil
            }
            defer { free(r) }
            return String(cString: r)
        }
        return texto ?? "{\"ok\": false, \"codigo\": \"memoria\", \"error\": \"MuPDF se ha quedado sin memoria.\"}"
        #else
        return "{\"ok\": false, \"codigo\": \"sin-mupdf\", \"error\": \"Sin MuPDF.\"}"
        #endif
    }

    /// «%PDF-» en su primer kilobyte (donde lo buscan los lectores: algunos PDF traen algo antes)
    private static func empiezaComoPDF(_ u: URL) -> Bool {
        guard let h = try? FileHandle(forReadingFrom: u) else { return false }
        defer { try? h.close() }
        let cabeza = (try? h.read(upToCount: 1024)) ?? Data()
        return cabeza.range(of: Data("%PDF-".utf8)) != nil
    }
}
