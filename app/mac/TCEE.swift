// TCEE: la app propia de la oposición (main/APP.md). Envoltura nativa mínima de macOS: una ventana con las pantallas web de
// main/app/ui, que se leen de la carpeta cada vez que se abre la app (para ver un cambio basta con reabrirla o pulsar ⌘R).
// Se fabrica con scripts/instalar_app.sh: swiftc -parse-as-library (el arranque es el @main del final).
//
// La app lee la carpeta TCEE y nunca escribe en ella. Todo pasa por el esquema tcee:// (un único origen):
//   tcee://tcee/app/<ruta>      → main/app/ui/<ruta>
//   tcee://tcee/datos/<ruta>    → <TCEE>/<ruta>                 (?hasta=N: solo los N primeros bytes;
//                                                                ?opcional=1: si no existe, respuesta vacía 204, no un error;
//                                                                con la cabecera Range, solo ese trozo: audios de las clases)
//   tcee://tcee/lista/<ruta>    → lo que hay en una carpeta de <TCEE>, en JSON: [{"nombre", "carpeta", "modificado", "tamano"}]
//   tcee://tcee/audio/<fichero> → un audio de los cantes, de su carpeta (la misma que usa el panel: carpetaAudio), por trozos
//                                 (cabecera Range) para poder escucharlo y saltar; 503 si iCloud aún lo está bajando
// La carpeta TCEE la deja el instalador (scripts/instalar_app.sh) en Info.plist, clave TCEERaiz.
//
// Puente con la página (clase Puente, main/APP.md §13): la página manda {op, id, …} por window.webkit.messageHandlers.tcee y
// la envoltura contesta con window.Nativo.respuesta({id, ok, …}). Sirve para el Calendario del Mac (EventKit, clase
// CalendarioMac): publicar el plan de estudio en un calendario «TCEE» de iCloud, leer las citas de los demás calendarios y
// decir qué calendarios hay. Es lo único que escribe la app, y solo en ese calendario suyo.
// Desde la 0.3: la orden Visualización › Mostrar u ocultar el menú lateral (⌥S) y el panel de abrir de macOS para los
// <input type="file"> de la página (la app solo lee lo elegido).
// Desde la 0.4 (clase GitMac, main/APP.md §15): git del Mac para leer el estado de los repositorios, comprobar GitHub y el historial
// de un tema, y «Sincronizar», que ejecuta el mismo script que la tarea de VS Code (scripts/sincronizar_todo.sh): lo único que
// escribe en la carpeta TCEE, y solo cuando el usuario lo pide. Y TCEE › Ajustes… (⌘,).
// Desde la 0.5 (clase CuentaGitHub, main/APP.md §15): la cuenta de GitHub se vincula desde la app con el código de GitHub (sin
// contraseñas en la app); la sesión va al llavero del Mac, se renueva sola y git la usa en lo que lanza la app.
// Desde la 0.6 (clase OndaAudio, main/APP.md §12): la forma de onda de un audio del cante, que la página pide por el puente (op
// «onda»). Solo lee el audio.
// Desde la 0.8 (clase MesaMac, main/APP.md §21): la Mesa. El documento lo dibuja PDFKit en una vista nativa puesta encima del hueco
// que deja la página; la página le dice dónde está y si se ve (op «mesaMarco») y se queda con el teclado. Solo lee los PDF.
// 0.8.1: soltar un PDF con otro abierto; con algo de la página encima (Ajustes, ⌃Tab), la vista pasa por debajo y se sigue viendo.
// 0.9: las marcas de la Mesa (paleta, menú al seleccionar, recuadros, recortes al portapapeles), como anotaciones normales del PDF.
// Las guarda en el mismo PDF scripts/mesa_guardar.py (PyMuPDF, al final del fichero, como Acrobat), solo cuando el usuario lo pide.
// 0.10: la paleta como la de Acrobat (asa para moverla; Seleccionar, Comentario, Resaltador con su menú de colores y modos, Texto,
// Recortar y Agente), el menú de lo seleccionado con el mismo aspecto, el recorte que se queda marcado mientras siga en el
// portapapeles, cuadros de texto sin fondo, notas, subrayado y el registro de la Mesa (~/.tcee/mesa.log).
// 0.11: el cursor sobre el documento como en Acrobat (la I sobre el texto…); notas y cuadros de texto que se eligen, se arrastran
// y se ensanchan, como en una pizarra (el doble clic los abre); las miniaturas en el panel lateral fijo; el Resaltador, pulsado otra
// vez, despliega su menú; botones que se iluminan, tarjetas que aparecen y se van con suavidad y los colores de la app (EstiloMesa).
// 0.12: la selección de texto la hace la Mesa (PDFKit ya no ve los clics: sin los detectores de datos del Mac, que abrían Teléfono o
// Mail); solo se siguen los enlaces a páginas, webs y ficheros; miniaturas de una en una sobre blanco; tachar en rojo; doble clic en
// una marca, su comentario; y los fallos de la app, en ~/.tcee/fallos.log.
// 0.12.1: arreglado el cierre de la 0.11 (los avisos de PDFKit que quedaban en hilos de GCD; git ya no hace girar su bucle).
// 0.12.2: seleccionar de carácter a carácter (dentro de las tablas no se podía).
// 0.13: la selección de texto vuelve a ser la de PDFKit, como en Vista Previa (la propia de la 0.12 y la 0.12.2 fallaba en tablas y
// facturas); se quedan el interruptor de los detectores de datos y el filtro de enlaces, y el registro dice si los detectores siguen.
// 0.14: sin cambios en la app. Empieza el visor propio (main/VISOR.md): app/mac/Visor/ (Coordenadas.swift) se compila junto a
// este fichero, y el instalador compila y pasa antes las pruebas de app/mac/Pruebas; si fallan, no instala.
// 0.15: medidas del visor de Apple en ~/.tcee/mesa.log (líneas «medida …», VISOR.md §9): abrir, cerrar (memoria), rachas de
// desplazamiento y selección; con ~/.tcee/medir-visor, además, el tiempo de cada dibujo de PDFKit (PaginaMedida). Nada más cambia.
// 0.16: PDFium enlazado (puerta 0, VISOR.md §10): al abrir un PDF en la Mesa, el motor del visor propio (Visor/Motor.swift) lo abre
// también, dibuja la página 1 y lo apunta en ~/.tcee/mesa.log junto a lo que dice PDFKit (MesaMac.probarPDFium); la imagen queda en
// ~/.tcee/pdfium/ultima-pagina-1.png. Lo que se ve no cambia: sigue dibujando PDFKit.
// 0.17: el motor abre documentos que duran y lee las letras con sus marcas (VISOR.md §1). La línea «pdfium» del registro dice
// además cuántas letras de la página 1 añade PDFium por su cuenta (generadas), cuántos guiones de fin de renglón hay y lo que
// tarda en leerlas. Lo que se ve no cambia.
// 0.18: el motor sabe también el índice, los enlaces y buscar (VISOR.md §1); la línea «pdfium» dice cuántas entradas tiene el
// índice (al lado de las de PDFKit) y cuántos enlaces hay en la página 1. Lo que se ve no cambia.
// 0.19: F2, primera parte. En Ajustes › Mesa se puede elegir el visor de prueba con PDFium (Visor/MesaLectura.swift): leer con
// desplazamiento, zoom, pestañas, índice e ir a una página, con las reglas de memoria R1, R2, R5 y R8 (VISOR.md §9). El puente
// lo elige en mesaReiniciar {motor}; con el de Apple, todo sigue como en la 0.18.
// 0.19.1: nitidez del visor de prueba (VISOR.md §4, I12): cada página cae justa en los píxeles de la pantalla y su imagen se
// pinta sin suavizar; línea «nitidez» en ~/.tcee/mesa.log (de prueba). Este fichero solo cambia en este comentario.
// 0.19.2: la 0.19.1 no llegó a actuar (leía la escala de `ctm`, que no lleva el zoom); el encaje se hace ahora en los
// píxeles del contexto (VISOR.md §11). Este fichero, otra vez, solo cambia en este comentario.
// 0.19.3: durante el pellizco, el visor de prueba vuelve a pedir las páginas que se ven al zoom del momento (como mucho
// cada 0,15 s), sin esperar a que se levanten los dedos. Este fichero solo cambia en este comentario.
// 0.20: solo mide. Tras cada línea «memoria» del visor de prueba, una «memoria desglose» dice en qué se va la huella
// (VISOR.md §9). Este fichero solo cambia en este comentario.
// 0.21: cada página del visor de prueba pide su memoria una sola vez (PDFium dibuja en la de la imagen, sin copia).
// Este fichero solo cambia en este comentario.
// 0.22: R3 en el visor de prueba: las pestañas que no están a la vista se vacían (5 s en las versiones de prueba, 120 s en
// F5) y al volver se ve su foto hasta que llega la página (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.22.1: solo mide: cuántas imágenes de página siguen vivas, para saber quién retiene las de la pestaña vaciada con la
// Mesa oculta (VISOR.md §9). Este fichero solo cambia en este comentario.
// 0.22.2: al vaciar la pestaña que se miraba con la Mesa oculta, el visor de prueba cambia su lienzo por uno nuevo, que
// suelta las imágenes que retenía el viejo (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.23: R4 en el visor de prueba (los avisos de memoria de macOS); aquí, el menú Pruebas, que los finge (⌃⌥⌘M y ⌃⌥⇧⌘M),
// de prueba: en F5, fuera (VISOR.md §1).
// 0.23.1: cada pestaña del visor de prueba guarda también su posición a lo ancho. Este fichero solo cambia en este comentario.
// 0.24: el visor de prueba pide la memoria de cada página directamente al sistema y se la devuelve en el acto al soltarla
// (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.25: los atascos del hilo principal al desplazarse (VigiaAtascos, VISOR.md §9), en los dos visores: aquí, en la línea
// «medida desplazar» del de Apple (MesaMac); de prueba, en F5 fuera.
// 0.26: en el visor de prueba, una versión pequeña de cada página mientras llega la nítida (VISOR.md §1). Este fichero solo
// cambia en este comentario.
// 0.27: en el visor de prueba, trozos nítidos con mucho zoom (Visor/Trozos.swift) y las pequeñas, con más antelación
// (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.28: en el visor de prueba, las miniaturas del panel lateral (Visor/Miniaturas.swift; VISOR.md §1); aquí, solo su color de
// fondo, el papel de la Mesa, como el de la vista de lectura.
// 0.28.1: la miniatura de la página que se lee, en medio del panel (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.28.2: al pulsar una miniatura que se ve a medias, el panel la enseña entera (VISOR.md §1). Solo cambia este comentario.
// 0.29: la búsqueda en el visor de prueba (VISOR.md §1): aquí, mesaBuscar contesta cuando acaba (lectura.buscar con listo) y
// mesaSiguiente pasa al hallazgo siguiente o al anterior.
// 0.30: en el visor de prueba, una sola página nítida a la vez en el motor y las pequeñas más por delante; y el instalador
// mide la memoria apartada (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.31: la app arranca con MallocSpaceEfficient=1 (Info.plist, LSEnvironment), que hace que malloc devuelva en el acto al
// sistema la memoria soltada (VISOR.md §9, «Memoria apartada: medida en el Mac»); MesaMac apunta al crearse si lo tiene
// (Medidas.lineaMalloc).
// 0.32: en el visor de prueba, libros en disco (LibrosEnDisco.swift: las versiones pequeñas y el texto de los tres últimos
// libros puestos en pantalla), preparados en los ratos libres del motor, y las letras más negras, que elige Ajustes › Mesa:
// mesaReiniciar {motor, letras} (VISOR.md §1).
// 0.33: fuera las letras más negras (a petición del usuario): mesaReiniciar vuelve a ser {motor} y la línea «motor de la
// Mesa», la de antes. En el visor de prueba, la medida de las vueltas largas del hilo principal (VigiaVueltas, en
// Medidas.swift) y del lienzo que AppKit tiene preparado (VISOR.md §1); aquí, nada más.
// 0.34: en el visor de prueba, las páginas que hay que encoger se pintan con el suavizado bajo (LienzoLectura.suavizado), y
// fuera la medida del lienzo preparado (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.35: en el visor de prueba, el cupo cuenta lo que retiene la vista (R1) y las páginas que se encogen se dibujan solo por
// el trozo que se pinta (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.36: fuera la regla de la 0.35 en el cupo (el recorte se queda) y la prueba fija del visor (Visor/PruebaFija.swift):
// sola al abrirse tras cada instalación, si el instalador dejó ~/.tcee/visor/prueba-fija-pendiente, y en Pruebas › Prueba
// fija del visor (lanzarPruebaFija; VISOR.md §9, «Prueba fija»).
// 0.36.1: la prueba fija, a los 15 s de abrirse (antes, 6) y en la pantalla más nítida (Visor/PruebaFija.swift).
// 0.36.2: en el visor de prueba, la imagen que mejor cabe en cada página, y la prueba fija, bien colocada con dos pantallas
// (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.37: el lienzo por capas del visor de prueba (Visor/LienzoCapas.swift), que se elige en Ajustes › Mesa › Lienzo
// (mesaReiniciar {motor, lienzo}); la prueba fija mide los dos lienzos, uno detrás de otro (lanzarPruebaFija).
// 0.38: en el lienzo por capas, los trozos del zoom alto y lo hallado; en el visor de prueba, la medida de las vueltas de más
// de un fotograma (VISOR.md §1). Este fichero solo cambia en este comentario.
// 0.39: el lienzo por capas es el de siempre: mesaReiniciar sin `lienzo` (o con cualquier otro) lo usa; el de antes, solo
// con `lienzo: "ahora"`, de reserva hasta F5 (MesaLectura.lienzoPorCapas).
// 0.42: la prueba fija, solo con el lienzo por capas (lanzarPruebaFija; lo pidió el usuario el 12/12/2026).
import Cocoa
import Security
import WebKit
import EventKit
import AVFoundation
import PDFKit
import ImageIO
import UniformTypeIdentifiers

final class Esquema: NSObject, WKURLSchemeHandler {
    let raiz: URL
    let ui: URL

    init(raiz: URL) {
        self.raiz = raiz.standardizedFileURL.resolvingSymlinksInPath()
        self.ui = self.raiz.appendingPathComponent("main/app/ui", isDirectory: true)
    }

    func webView(_ webView: WKWebView, start tarea: WKURLSchemeTask) {
        guard let url = tarea.request.url, let partes = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            responder(tarea, 400, Data("Petición no válida".utf8), "text/plain; charset=utf-8")
            return
        }
        var trozos = partes.path.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        guard !trozos.isEmpty else {
            responder(tarea, 404, Data("Sin ruta".utf8), "text/plain; charset=utf-8")
            return
        }
        let tipo = trozos.removeFirst()
        let resto = trozos.joined(separator: "/")
        switch tipo {
        case "app":
            servirFichero(tarea, base: ui, rel: resto.isEmpty ? "index.html" : resto, hasta: nil, opcional: false)
        case "datos":
            let hasta = partes.queryItems?.first(where: { $0.name == "hasta" })?.value.flatMap { Int($0) }
            let opcional = partes.queryItems?.contains(where: { $0.name == "opcional" }) ?? false
            servirFichero(tarea, base: raiz, rel: resto, hasta: hasta, opcional: opcional)
        case "lista":
            servirLista(tarea, rel: resto)
        case "audio":
            servirAudio(tarea, nombre: resto)
        default:
            responder(tarea, 404, Data("No existe: \(tipo)".utf8), "text/plain; charset=utf-8")
        }
    }

    func webView(_ webView: WKWebView, stop tarea: WKURLSchemeTask) {}

    /// La ruta pedida, solo si queda dentro de base (ni «..» ni enlaces que lleven fuera)
    private func dentro(_ base: URL, _ rel: String) -> URL? {
        let destino = base.appendingPathComponent(rel).standardizedFileURL.resolvingSymlinksInPath()
        let prefijo = base.path.hasSuffix("/") ? base.path : base.path + "/"
        return (destino.path == base.path || destino.path.hasPrefix(prefijo)) ? destino : nil
    }

    private func servirFichero(_ tarea: WKURLSchemeTask, base: URL, rel: String, hasta: Int?, opcional: Bool) {
        guard let fichero = dentro(base, rel) else {
            responder(tarea, 403, Data("Fuera de la carpeta TCEE".utf8), "text/plain; charset=utf-8")
            return
        }
        var esCarpeta: ObjCBool = false
        guard FileManager.default.fileExists(atPath: fichero.path, isDirectory: &esCarpeta), !esCarpeta.boolValue else {
            if opcional { responder(tarea, 204, Data(), "text/plain; charset=utf-8") }
            else { responder(tarea, 404, Data("No existe".utf8), "text/plain; charset=utf-8") }
            return
        }
        if hasta == nil, let rango = tarea.request.value(forHTTPHeaderField: "Range"), rango.hasPrefix("bytes=") {
            servirTrozo(tarea, fichero, tipoMime(fichero.pathExtension))
            return
        }
        do {
            let datos: Data
            if let n = hasta, n > 0 {
                let manejador = try FileHandle(forReadingFrom: fichero)
                defer { try? manejador.close() }
                datos = manejador.readData(ofLength: n)
            } else {
                datos = try Data(contentsOf: fichero, options: .mappedIfSafe)
            }
            responder(tarea, 200, datos, tipoMime(fichero.pathExtension))
        } catch {
            responder(tarea, 500, Data("\(error.localizedDescription)".utf8), "text/plain; charset=utf-8")
        }
    }

    private func servirLista(_ tarea: WKURLSchemeTask, rel: String) {
        guard let carpeta = dentro(raiz, rel) else {
            responder(tarea, 403, Data("Fuera de la carpeta TCEE".utf8), "text/plain; charset=utf-8")
            return
        }
        let fm = FileManager.default
        guard let nombres = try? fm.contentsOfDirectory(atPath: carpeta.path) else {
            responder(tarea, 404, Data("No existe".utf8), "text/plain; charset=utf-8")
            return
        }
        var lista: [[String: Any]] = []
        for nombre in nombres.sorted() where !nombre.hasPrefix(".") {
            let ruta = carpeta.appendingPathComponent(nombre).path
            var esCarpeta: ObjCBool = false
            _ = fm.fileExists(atPath: ruta, isDirectory: &esCarpeta)
            var entrada: [String: Any] = ["nombre": nombre, "carpeta": esCarpeta.boolValue]
            // fecha de la última modificación (milisegundos, como en JavaScript) y tamaño: la app no relee lo que no ha cambiado
            if let atributos = try? fm.attributesOfItem(atPath: ruta) {
                if let fecha = atributos[.modificationDate] as? Date { entrada["modificado"] = (fecha.timeIntervalSince1970 * 1000).rounded() }
                if let tamano = atributos[.size] as? NSNumber { entrada["tamano"] = tamano.int64Value }
            }
            lista.append(entrada)
        }
        let json = (try? JSONSerialization.data(withJSONObject: lista)) ?? Data("[]".utf8)
        responder(tarea, 200, json, "application/json; charset=utf-8")
    }

    /// Carpeta de los audios del cante, la misma que usa el panel (extension/cante.js, carpetaAudio): la que diga
    /// ~/.tcee_carpeta_cantes si existe; si no, «OPO - TCEE/Cantes» en iCloud Drive; si no, <TCEE>/.cantes-audio.
    /// También la usa el puente para la forma de onda (op «onda», clase OndaAudio)
    func carpetaAudio() -> URL {
        let casa = FileManager.default.homeDirectoryForCurrentUser
        let conf = casa.appendingPathComponent(".tcee_carpeta_cantes")
        if let texto = try? String(contentsOf: conf, encoding: .utf8) {
            var ruta = texto.trimmingCharacters(in: .whitespacesAndNewlines)
            if ruta.hasPrefix("~") { ruta = casa.path + String(ruta.dropFirst()) }
            if !ruta.isEmpty { return URL(fileURLWithPath: ruta, isDirectory: true) }
        }
        let icloud = casa.appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs/OPO - TCEE", isDirectory: true)
        if FileManager.default.fileExists(atPath: icloud.path) { return icloud.appendingPathComponent("Cantes", isDirectory: true) }
        return raiz.appendingPathComponent(".cantes-audio", isDirectory: true)
    }

    /// Un audio del cante, entero o el trozo que pida la cabecera Range («bytes=inicio-fin», «bytes=inicio-» o «bytes=-últimos»)
    private func servirAudio(_ tarea: WKURLSchemeTask, nombre: String) {
        let tipos = ["m4a": "audio/mp4", "mp4": "audio/mp4", "mp3": "audio/mpeg", "wav": "audio/wav", "aac": "audio/aac",
                     "opus": "audio/ogg", "ogg": "audio/ogg", "caf": "audio/x-caf"]
        let ext = (nombre as NSString).pathExtension.lowercased()
        guard !nombre.isEmpty, !nombre.contains("/"), !nombre.hasPrefix("."), let tipo = tipos[ext] else {
            responder(tarea, 403, Data("No es un audio del cante".utf8), "text/plain; charset=utf-8")
            return
        }
        let fm = FileManager.default
        let carpeta = carpetaAudio()
        let fichero = carpeta.appendingPathComponent(nombre)
        // iCloud Drive puede tenerlo solo en la nube: se le pide que lo baje y la página vuelve a probar al rato
        let marcador = carpeta.appendingPathComponent("." + nombre + ".icloud")
        var enLaNube = !fm.fileExists(atPath: fichero.path) && fm.fileExists(atPath: marcador.path)
        if !enLaNube, let valores = try? fichero.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]),
           let estado = valores.ubiquitousItemDownloadingStatus, estado == .notDownloaded {
            enLaNube = true
        }
        if enLaNube {
            try? fm.startDownloadingUbiquitousItem(at: fichero)
            responder(tarea, 503, Data("Bajando el audio de iCloud".utf8), "text/plain; charset=utf-8")
            return
        }
        guard fm.fileExists(atPath: fichero.path) else {
            responder(tarea, 404, Data("No está el audio".utf8), "text/plain; charset=utf-8")
            return
        }
        servirTrozo(tarea, fichero, tipo)
    }

    /// Un fichero entero o, si la petición trae la cabecera Range («bytes=inicio-fin», «bytes=inicio-» o «bytes=-últimos»),
    /// solo ese trozo (206 con Content-Range): es como pide el audio y el vídeo el reproductor de WebKit
    private func servirTrozo(_ tarea: WKURLSchemeTask, _ fichero: URL, _ tipo: String) {
        guard let atributos = try? FileManager.default.attributesOfItem(atPath: fichero.path),
              let numero = atributos[.size] as? NSNumber else {
            responder(tarea, 404, Data("No existe".utf8), "text/plain; charset=utf-8")
            return
        }
        let tamano = numero.int64Value
        var inicio: Int64 = 0
        var fin: Int64 = tamano - 1
        var parcial = false
        if let rango = tarea.request.value(forHTTPHeaderField: "Range"), rango.hasPrefix("bytes=") {
            let partes = rango.dropFirst(6).split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
                .map { String($0).trimmingCharacters(in: .whitespaces) }
            if partes.count == 2 {
                if partes[0].isEmpty, let ultimos = Int64(partes[1]) {
                    inicio = max(0, tamano - ultimos)
                    parcial = true
                } else if let a = Int64(partes[0]) {
                    inicio = a
                    if let b = Int64(partes[1]) { fin = min(b, tamano - 1) }
                    parcial = true
                }
            }
        }
        if tamano <= 0 || inicio > fin || inicio >= tamano {
            responder(tarea, 416, Data(), "text/plain; charset=utf-8", ["Content-Range": "bytes */\(tamano)"])
            return
        }
        do {
            let manejador = try FileHandle(forReadingFrom: fichero)
            defer { try? manejador.close() }
            try manejador.seek(toOffset: UInt64(inicio))
            let datos = manejador.readData(ofLength: Int(fin - inicio + 1))
            var extra = ["Accept-Ranges": "bytes"]
            if parcial { extra["Content-Range"] = "bytes \(inicio)-\(inicio + Int64(datos.count) - 1)/\(tamano)" }
            responder(tarea, parcial ? 206 : 200, datos, tipo, extra)
        } catch {
            responder(tarea, 500, Data("\(error.localizedDescription)".utf8), "text/plain; charset=utf-8")
        }
    }

    private func responder(_ tarea: WKURLSchemeTask, _ codigo: Int, _ datos: Data, _ tipo: String, _ extra: [String: String] = [:]) {
        var cabeceras = ["Content-Type": tipo, "Content-Length": String(datos.count), "Cache-Control": "no-store"]
        for (clave, valor) in extra { cabeceras[clave] = valor }
        guard let url = tarea.request.url,
              let respuesta = HTTPURLResponse(url: url, statusCode: codigo, httpVersion: "HTTP/1.1", headerFields: cabeceras) else { return }
        tarea.didReceive(respuesta)
        tarea.didReceive(datos)
        tarea.didFinish()
    }

    private func tipoMime(_ ext: String) -> String {
        switch ext.lowercased() {
        case "html": return "text/html; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "js", "mjs": return "text/javascript; charset=utf-8"
        case "json": return "application/json; charset=utf-8"
        case "svg": return "image/svg+xml"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "pdf": return "application/pdf"
        case "woff2": return "font/woff2"
        case "m4a", "mp4": return "audio/mp4"
        case "mp3": return "audio/mpeg"
        case "wav": return "audio/wav"
        case "opus", "ogg": return "audio/ogg"
        default: return "text/plain; charset=utf-8"
        }
    }
}

/// Forma de onda de un audio del cante (desde la 0.6; main/APP.md §12), como la del panel (extension/cante.js, «escucha»): el
/// sonido más alto de cada 0,1 s, escalado de 0 a 100 (100 = el más alto de todo el audio). El audio se lee a trozos de 10 s con
/// AVFoundation (sin cargarlo entero en memoria) y, si tiene dos canales, cuenta el más alto. Solo lee el fichero. Lo calculado
/// se guarda mientras la app siga abierta, por ruta, tamaño y fecha (si el audio cambia, se vuelve a calcular).
final class OndaAudio {
    private var hechas: [String: [Int]] = [:]
    private let cerrojo = NSLock()

    func calcular(_ fichero: URL) -> [String: Any] {
        guard let atributos = try? FileManager.default.attributesOfItem(atPath: fichero.path),
              let tamano = (atributos[.size] as? NSNumber)?.int64Value else {
            return ["ok": false, "codigo": "falta", "error": "El audio no está en este Mac."]
        }
        let fecha = (atributos[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let clave = "\(fichero.path)|\(tamano)|\(fecha)"
        cerrojo.lock()
        let antes = hechas[clave]
        cerrojo.unlock()
        if let onda = antes { return ["ok": true, "onda": onda, "paso": 0.1] }

        let archivo: AVAudioFile
        do {
            archivo = try AVAudioFile(forReading: fichero)
        } catch {
            return ["ok": false, "codigo": "formato", "error": "No se puede leer este audio: \(error.localizedDescription)"]
        }
        let formato = archivo.processingFormat
        let canales = Int(formato.channelCount)
        let porPico = max(1, Int((formato.sampleRate * 0.1).rounded()))
        let capacidad = AVAudioFrameCount(porPico * 100)
        guard canales > 0, let trozo = AVAudioPCMBuffer(pcmFormat: formato, frameCapacity: capacidad) else {
            return ["ok": false, "codigo": "formato", "error": "No se puede leer este audio."]
        }
        var picos: [Float] = []
        var maximo: Float = 0
        var cuenta = 0
        while archivo.framePosition < archivo.length {
            let quedan = archivo.length - archivo.framePosition
            do {
                try archivo.read(into: trozo, frameCount: AVAudioFrameCount(min(Int64(capacidad), quedan)))
            } catch {
                if picos.isEmpty {
                    return ["ok": false, "codigo": "formato", "error": "No se puede leer este audio: \(error.localizedDescription)"]
                }
                break
            }
            let n = Int(trozo.frameLength)
            guard n > 0, let datos = trozo.floatChannelData else { break }
            for i in 0..<n {
                var a: Float = 0
                for c in 0..<canales {
                    let v = abs(datos[c][i])
                    if v > a && v.isFinite { a = v }
                }
                if a > maximo { maximo = a }
                cuenta += 1
                if cuenta == porPico {
                    picos.append(maximo)
                    maximo = 0
                    cuenta = 0
                }
            }
        }
        if cuenta > 0 { picos.append(maximo) }
        let tope = max(picos.max() ?? 0, 0.000001)
        let onda = picos.map { min(100, Int(($0 / tope * 100).rounded())) }
        cerrojo.lock()
        hechas[clave] = onda
        cerrojo.unlock()
        return ["ok": true, "onda": onda, "paso": 0.1]
    }
}

/// El Calendario del Mac (EventKit): el permiso, el calendario «TCEE» con el plan de estudio y las citas de los demás calendarios.
/// Los eventos de la app llevan la dirección tcee://calendario/<día> (y una frase fija en las notas): solo esos se cambian o se borran.
final class CalendarioMac {
    private var almacen = EKEventStore()
    private let claveCalendario = "TCEE.calendario"
    private let firmaNotas = "Lo pone al día la app TCEE"
    private let formatoDia: DateFormatter
    private let formatoHora: DateFormatter

    init() {
        let d = DateFormatter()
        d.locale = Locale(identifier: "en_US_POSIX")
        d.calendar = Calendar(identifier: .gregorian)
        d.dateFormat = "yyyy-MM-dd"
        formatoDia = d
        let h = DateFormatter()
        h.locale = Locale(identifier: "en_US_POSIX")
        h.dateFormat = "HH:mm"
        formatoHora = h
    }

    /// 'sin-pedir' | 'concedido' | 'denegado' | 'restringido' | 'solo-escritura'
    /// (3 es «authorized» hasta macOS 13 y «fullAccess» desde macOS 14: los dos valen)
    func permiso() -> String {
        switch EKEventStore.authorizationStatus(for: .event).rawValue {
        case 0: return "sin-pedir"
        case 1: return "restringido"
        case 3: return "concedido"
        case 4: return "solo-escritura"
        default: return "denegado"
        }
    }

    func estado() -> [String: Any] {
        var r: [String: Any] = ["ok": true, "permiso": permiso()]
        if permiso() == "concedido", let cal = buscarCalendario(nombre: "TCEE") { r["calendario"] = describir(cal) }
        return r
    }

    /// Pide permiso (el Mac enseña su aviso la primera vez). listo se llama en cualquier hilo: quien lo usa vuelve al principal
    func pedirPermiso(_ listo: @escaping () -> Void) {
        if #available(macOS 14.0, *) {
            almacen.requestFullAccessToEvents { _, _ in listo() }
        } else {
            almacen.requestAccess(to: .event) { _, _ in listo() }
        }
    }

    /// Tras dar el permiso, un almacén nuevo ve ya los calendarios
    func renovar() { almacen = EKEventStore() }

    private func describir(_ cal: EKCalendar) -> [String: Any] {
        return ["id": cal.calendarIdentifier, "titulo": cal.title, "fuente": cal.source?.title ?? ""]
    }

    /// El calendario de la app: el que se guardó; si no, uno que se llame así y se pueda cambiar (mejor el de iCloud)
    private func buscarCalendario(nombre: String) -> EKCalendar? {
        if let id = UserDefaults.standard.string(forKey: claveCalendario), let cal = almacen.calendar(withIdentifier: id) {
            return cal
        }
        let candidatos = almacen.calendars(for: .event).filter { $0.title == nombre && $0.allowsContentModifications }
        let elegido = candidatos.first(where: { $0.source?.sourceType == .calDAV }) ?? candidatos.first
        if let cal = elegido { UserDefaults.standard.set(cal.calendarIdentifier, forKey: claveCalendario) }
        return elegido
    }

    /// Uno nuevo, en la cuenta de iCloud si la hay (si no, en la de los eventos nuevos o en la local)
    private func crearCalendario(nombre: String) throws -> EKCalendar {
        let fuentes = almacen.sources
        let icloud = fuentes.first(where: { $0.sourceType == .calDAV && $0.title.lowercased().contains("icloud") })
        guard let fuente = icloud ?? almacen.defaultCalendarForNewEvents?.source ?? fuentes.first(where: { $0.sourceType == .local }) else {
            throw NSError(domain: "TCEE", code: 1, userInfo: [NSLocalizedDescriptionKey: "No hay ninguna cuenta de calendarios en este Mac."])
        }
        let cal = EKCalendar(for: .event, eventStore: almacen)
        cal.title = nombre
        cal.source = fuente
        cal.cgColor = NSColor(srgbRed: 0.69, green: 0.07, blue: 0.24, alpha: 1).cgColor   // carmesí, como los títulos del editor
        try almacen.saveCalendar(cal, commit: true)
        UserDefaults.standard.set(cal.calendarIdentifier, forKey: claveCalendario)
        return cal
    }

    private func dia(_ texto: String?) -> Date? {
        guard let t = texto else { return nil }
        formatoDia.timeZone = TimeZone.current
        return formatoDia.date(from: t)
    }

    /// Deja en el calendario «TCEE», entre desde y hasta (días AAAA-MM-DD), los eventos de día entero que manda la página
    /// ({dia, titulo, notas}): crea los que faltan, cambia los distintos y borra los de la app que ya no tocan. Lo demás no se toca.
    func publicar(_ cuerpo: [String: Any]) -> [String: Any] {
        guard permiso() == "concedido" else {
            return ["ok": false, "codigo": "permiso", "error": "Sin permiso para el Calendario del Mac."]
        }
        let nombre = (cuerpo["nombre"] as? String) ?? "TCEE"
        guard let desde = dia(cuerpo["desde"] as? String), let ultimo = dia(cuerpo["hasta"] as? String),
              let hasta = Calendar.current.date(byAdding: .day, value: 1, to: ultimo) else {
            return ["ok": false, "error": "Faltan las fechas."]
        }
        let eventos = (cuerpo["eventos"] as? [[String: Any]]) ?? []
        do {
            let cal: EKCalendar
            if let existente = buscarCalendario(nombre: nombre) { cal = existente } else { cal = try crearCalendario(nombre: nombre) }
            formatoDia.timeZone = TimeZone.current
            let predicado = almacen.predicateForEvents(withStart: desde, end: hasta, calendars: [cal])
            var existentes: [String: EKEvent] = [:]
            var sobran: [EKEvent] = []
            for ev in almacen.events(matching: predicado) {
                let deLaApp = ev.url?.scheme == "tcee" || (ev.notes ?? "").contains(firmaNotas)
                guard deLaApp, let inicio = ev.startDate else { continue }
                let clave = ev.url?.scheme == "tcee" ? (ev.url?.lastPathComponent ?? "") : formatoDia.string(from: inicio)
                if existentes[clave] == nil { existentes[clave] = ev } else { sobran.append(ev) }
            }
            var creados = 0
            var cambiados = 0
            var borrados = 0
            var vistos = Set<String>()
            for e in eventos {
                guard let clave = e["dia"] as? String, let inicio = dia(clave) else { continue }
                let titulo = (e["titulo"] as? String) ?? ""
                let notas = (e["notas"] as? String) ?? ""
                vistos.insert(clave)
                if let ev = existentes[clave] {
                    let igual = (ev.title ?? "") == titulo && (ev.notes ?? "") == notas && ev.isAllDay && ev.url?.scheme == "tcee"
                    if !igual {
                        ev.title = titulo
                        ev.notes = notas
                        ev.isAllDay = true
                        ev.startDate = inicio
                        ev.endDate = inicio
                        ev.url = URL(string: "tcee://calendario/\(clave)")
                        try almacen.save(ev, span: .thisEvent, commit: false)
                        cambiados += 1
                    }
                } else {
                    let ev = EKEvent(eventStore: almacen)
                    ev.calendar = cal
                    ev.title = titulo
                    ev.notes = notas
                    ev.isAllDay = true
                    ev.startDate = inicio
                    ev.endDate = inicio
                    ev.url = URL(string: "tcee://calendario/\(clave)")
                    try almacen.save(ev, span: .thisEvent, commit: false)
                    creados += 1
                }
            }
            for (clave, ev) in existentes where !vistos.contains(clave) {
                try almacen.remove(ev, span: .thisEvent, commit: false)
                borrados += 1
            }
            for ev in sobran {
                try almacen.remove(ev, span: .thisEvent, commit: false)
                borrados += 1
            }
            try almacen.commit()
            return ["ok": true, "creados": creados, "cambiados": cambiados, "borrados": borrados, "calendario": describir(cal)]
        } catch {
            almacen.reset()
            return ["ok": false, "error": error.localizedDescription]
        }
    }

    /// Los calendarios de eventos del Mac, para elegir cuáles se ven en la app: [{id, titulo, fuente, color, propio}]
    func calendarios() -> [String: Any] {
        guard permiso() == "concedido" else {
            return ["ok": false, "codigo": "permiso", "error": "Sin permiso para el Calendario del Mac."]
        }
        let propio = buscarCalendario(nombre: "TCEE")?.calendarIdentifier
        var lista: [[String: Any]] = []
        for cal in almacen.calendars(for: .event) {
            let entrada: [String: Any] = [
                "id": cal.calendarIdentifier,
                "titulo": cal.title,
                "fuente": cal.source?.title ?? "",
                "color": hex(cal.cgColor),
                "propio": cal.calendarIdentifier == propio,
            ]
            lista.append(entrada)
        }
        return ["ok": true, "calendarios": lista]
    }

    /// Las citas de los demás calendarios entre desde y hasta (días AAAA-MM-DD), sin las canceladas
    func citas(_ cuerpo: [String: Any]) -> [String: Any] {
        guard permiso() == "concedido" else {
            return ["ok": false, "codigo": "permiso", "error": "Sin permiso para el Calendario del Mac."]
        }
        guard let desde = dia(cuerpo["desde"] as? String), let ultimo = dia(cuerpo["hasta"] as? String),
              let hasta = Calendar.current.date(byAdding: .day, value: 1, to: ultimo) else {
            return ["ok": false, "error": "Faltan las fechas."]
        }
        let propio = buscarCalendario(nombre: "TCEE")?.calendarIdentifier
        let otros = almacen.calendars(for: .event).filter { $0.calendarIdentifier != propio }
        var lista: [[String: Any]] = []
        if !otros.isEmpty {
            formatoDia.timeZone = TimeZone.current
            formatoHora.timeZone = TimeZone.current
            let predicado = almacen.predicateForEvents(withStart: desde, end: hasta, calendars: otros)
            for ev in almacen.events(matching: predicado) {
                guard ev.status != .canceled, let inicio = ev.startDate, let fin = ev.endDate else { continue }
                let ultimoInstante = fin > inicio ? fin.addingTimeInterval(-1) : inicio
                lista.append([
                    "titulo": ev.title ?? "",
                    "dia": formatoDia.string(from: inicio),
                    "diaFin": formatoDia.string(from: ultimoInstante),
                    "hora": ev.isAllDay ? "" : formatoHora.string(from: inicio),
                    "horaFin": ev.isAllDay ? "" : formatoHora.string(from: fin),
                    "todoElDia": ev.isAllDay,
                    "calendario": ev.calendar?.title ?? "",
                    "calendarioId": ev.calendar?.calendarIdentifier ?? "",
                    "color": hex(ev.calendar?.cgColor),
                ])
                if lista.count >= 3000 { break }
            }
        }
        return ["ok": true, "citas": lista]
    }

    private func hex(_ color: CGColor?) -> String {
        guard let c = color, let n = NSColor(cgColor: c)?.usingColorSpace(.sRGB) else { return "" }
        let canal = { (x: CGFloat) -> Int in x.isFinite ? max(0, min(255, Int((x * 255).rounded()))) : 0 }
        return String(format: "#%02X%02X%02X", canal(n.redComponent), canal(n.greenComponent), canal(n.blueComponent))
    }
}

/// La cuenta de GitHub de la app (main/APP.md §15). Se vincula con el «device flow» de GitHub: la app pide un código, el usuario lo
/// pega en github.com/login/device y pulsa Authorize; la app no ve nunca su contraseña. La sesión se guarda en el llavero del Mac; si
/// GitHub la da con caducidad (8 horas, renovable durante 6 meses sin usarla), se renueva sola. git la usa con un ayudante de
/// credenciales propio, solo en lo que lanza la app (GitMac). El «Client ID» de la app registrada en GitHub, en main/config/github.json.
final class CuentaGitHub {
    struct Sesion {
        let token: String
        let usuario: String
    }

    let raiz: URL
    private let servicio = "TCEE GitHub"
    private let cerrojo = NSLock()          // el inicio de sesión en marcha
    private let cerrojoToken = NSLock()     // el llavero y la renovación, de uno en uno
    private var guardada: [String: Any]?
    private var leida = false
    private var estadoFlujo = "ninguno"     // ninguno | esperando | hecho | denegado | caducado | error
    private var errorFlujo = ""
    private var codigo = ""
    private var url = ""
    private var turno = 0

    init(raiz: URL) { self.raiz = raiz }

    /// El «Client ID» de la app registrada en GitHub; nil si aún no está (entonces no se puede vincular)
    func clientId() -> String? {
        let fichero = raiz.appendingPathComponent("main/config/github.json")
        guard let datos = try? Data(contentsOf: fichero),
              let obj = (try? JSONSerialization.jsonObject(with: datos)) as? [String: Any],
              let id = obj["clientId"] as? String,
              id.range(of: "^[A-Za-z0-9._-]{8,60}$", options: .regularExpression) != nil else { return nil }
        return id
    }

    // MARK: el llavero (siempre con cerrojoToken)
    private func consulta() -> [String: Any] {
        return [kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: servicio,
                kSecAttrAccount as String: "cuenta"]
    }

    private func leer() -> [String: Any]? {
        if leida { return guardada }
        var q = consulta()
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultado: CFTypeRef?
        let estado = SecItemCopyMatching(q as CFDictionary, &resultado)
        if estado == errSecSuccess, let datos = resultado as? Data,
           let obj = (try? JSONSerialization.jsonObject(with: datos)) as? [String: Any] {
            guardada = obj
        } else {
            guardada = nil
        }
        leida = true
        return guardada
    }

    private func guardar(_ c: [String: Any]) {
        guard JSONSerialization.isValidJSONObject(c), let datos = try? JSONSerialization.data(withJSONObject: c) else { return }
        _ = SecItemDelete(consulta() as CFDictionary)
        var q = consulta()
        q[kSecValueData as String] = datos
        q[kSecAttrLabel as String] = "TCEE: cuenta de GitHub"
        _ = SecItemAdd(q as CFDictionary, nil)
        guardada = c
        leida = true
    }

    private func borrar() {
        _ = SecItemDelete(consulta() as CFDictionary)
        guardada = nil
        leida = true
    }

    // MARK: GitHub
    private final class Respuesta {
        var codigo = 0
        var json: [String: Any] = [:]
    }

    /// Una petición a GitHub, esperando la respuesta (se llama en segundo plano): (código HTTP, JSON)
    private func pedir(_ direccion: String, formulario: [String: String]? = nil, token: String? = nil) -> (Int, [String: Any]) {
        guard let u = URL(string: direccion) else { return (0, [:]) }
        var pet = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        pet.setValue("application/json", forHTTPHeaderField: "Accept")
        pet.setValue("TCEE", forHTTPHeaderField: "User-Agent")
        if let t = token { pet.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization") }
        if let f = formulario {
            pet.httpMethod = "POST"
            pet.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            let cuerpo = f.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? $0.value)" }.joined(separator: "&")
            pet.httpBody = cuerpo.data(using: .utf8)
        }
        let caja = Respuesta()
        let espera = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: pet) { datos, respuesta, _ in
            caja.codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
            if let d = datos, let obj = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] { caja.json = obj }
            espera.signal()
        }.resume()
        _ = espera.wait(timeout: .now() + 25)
        return (caja.codigo, caja.json)
    }

    /// Un número de un JSON leído (NSNumber) o puesto aquí (Double)
    private func numero(_ v: Any?) -> Double? {
        if let d = v as? Double { return d }
        if let n = v as? NSNumber { return n.doubleValue }
        if let i = v as? Int { return Double(i) }
        return nil
    }

    private func tokens(_ r: [String: Any]) -> [String: Any] {
        var c: [String: Any] = ["access": (r["access_token"] as? String) ?? ""]
        let ahora = Date().timeIntervalSince1970
        if let t = r["refresh_token"] as? String { c["refresh"] = t }
        if let e = numero(r["expires_in"]) { c["expira"] = ahora + e }
        if let e = numero(r["refresh_token_expires_in"]) { c["renovarHasta"] = ahora + e }
        return c
    }

    /// Lo que ha dicho GitHub, en castellano cuando se sabe qué es
    private func explicar(_ r: [String: Any], _ http: Int) -> String {
        let error = (r["error"] as? String) ?? ""
        switch error {
        case "device_flow_disabled":
            return "En GitHub falta marcar «Enable Device Flow» en la app TCEE (github.com/settings/developers › TCEE)."
        case "incorrect_client_credentials":
            return "GitHub no reconoce el Client ID de main/config/github.json."
        case "":
            return http == 0 ? "Sin conexión con GitHub." : "GitHub ha contestado \(http)."
        default:
            return (r["error_description"] as? String) ?? error
        }
    }

    /// Empieza a vincular: pide un código a GitHub, lo copia, abre github.com/login/device y espera (en segundo plano) a que se autorice
    func vincular() -> [String: Any] {
        guard let id = clientId() else {
            return ["ok": false, "codigo": "sinApp", "error": "Falta registrar la app en GitHub (main/config/github.json)."]
        }
        cerrojo.lock()
        if estadoFlujo == "esperando" {
            let r: [String: Any] = ["ok": true, "codigo": codigo, "url": url]
            cerrojo.unlock()
            return r
        }
        cerrojo.unlock()
        let (http, r) = pedir("https://github.com/login/device/code", formulario: ["client_id": id, "scope": "repo"])
        guard let dispositivo = r["device_code"] as? String, let deUsuario = r["user_code"] as? String else {
            let motivo = explicar(r, http)
            cerrojo.lock()
            estadoFlujo = "error"   // para que Ajustes lo enseñe al volver a leer la cuenta
            errorFlujo = motivo
            cerrojo.unlock()
            return ["ok": false, "codigo": "github", "error": motivo]
        }
        let pagina = (r["verification_uri"] as? String) ?? "https://github.com/login/device"
        let intervalo = max(5, Int(numero(r["interval"]) ?? 5))
        let caduca = Date().addingTimeInterval(numero(r["expires_in"]) ?? 900)
        cerrojo.lock()
        turno += 1
        let miTurno = turno
        estadoFlujo = "esperando"
        errorFlujo = ""
        codigo = deUsuario
        url = pagina
        cerrojo.unlock()
        DispatchQueue.main.async {
            _ = NSPasteboard.general.clearContents()
            _ = NSPasteboard.general.setString(deUsuario, forType: .string)
            if let u = URL(string: pagina) { _ = NSWorkspace.shared.open(u) }
        }
        DispatchQueue.global(qos: .utility).async { self.esperar(id, dispositivo, intervalo, caduca, miTurno) }
        return ["ok": true, "codigo": deUsuario, "url": pagina]
    }

    private func terminar(_ estado: String, _ error: String, _ miTurno: Int) {
        cerrojo.lock()
        if turno == miTurno {
            estadoFlujo = estado
            errorFlujo = error
            codigo = ""
            url = ""
        }
        cerrojo.unlock()
    }

    /// Pregunta a GitHub cada «intervalo» segundos si ya se ha autorizado (como dice su documentación del device flow)
    private func esperar(_ id: String, _ dispositivo: String, _ intervaloInicial: Int, _ caduca: Date, _ miTurno: Int) {
        var intervalo = intervaloInicial
        while true {
            Thread.sleep(forTimeInterval: Double(intervalo))
            cerrojo.lock()
            let sigue = turno == miTurno && estadoFlujo == "esperando"
            cerrojo.unlock()
            if !sigue { return }
            if Date() > caduca { terminar("caducado", "", miTurno); return }
            let (http, r) = pedir("https://github.com/login/oauth/access_token",
                                  formulario: ["client_id": id, "device_code": dispositivo, "grant_type": "urn:ietf:params:oauth:grant-type:device_code"])
            if let token = r["access_token"] as? String, !token.isEmpty {
                var c = tokens(r)
                let (_, u) = pedir("https://api.github.com/user", token: token)
                c["login"] = (u["login"] as? String) ?? ""
                c["nombre"] = (u["name"] as? String) ?? ""
                c["avatar"] = (u["avatar_url"] as? String) ?? ""
                cerrojoToken.lock()
                guardar(c)
                cerrojoToken.unlock()
                terminar("hecho", "", miTurno)
                return
            }
            let error = (r["error"] as? String) ?? ""
            switch error {
            case "", "authorization_pending":
                continue   // sin respuesta (la red) o aún sin autorizar: se vuelve a preguntar
            case "slow_down":
                intervalo += 5
            case "expired_token", "token_expired":
                terminar("caducado", "", miTurno)
                return
            case "access_denied":
                terminar("denegado", "", miTurno)
                return
            default:
                terminar("error", explicar(r, http), miTurno)
                return
            }
        }
    }

    /// La sesión para git, renovada si le quedan menos de 5 minutos. nil: sin cuenta, caducada o sin poder renovarla ahora
    func sesion() -> Sesion? {
        cerrojoToken.lock()
        defer { cerrojoToken.unlock() }
        guard var c = leer(), let access = c["access"] as? String, !access.isEmpty, (c["caducada"] as? Bool) != true else { return nil }
        let login = (c["login"] as? String) ?? ""
        let usuario = login.isEmpty ? "x-access-token" : login
        if let expira = numero(c["expira"]), expira < Date().timeIntervalSince1970 + 300 {
            guard let id = clientId(), let renovar = c["refresh"] as? String else { return nil }
            let (_, r) = pedir("https://github.com/login/oauth/access_token",
                               formulario: ["client_id": id, "grant_type": "refresh_token", "refresh_token": renovar])
            guard let nuevo = r["access_token"] as? String, !nuevo.isEmpty else {
                if let e = r["error"] as? String, !e.isEmpty {   // GitHub ha dicho que no (no es la red): hay que volver a vincular
                    c["caducada"] = true
                    guardar(c)
                }
                return nil
            }
            for (k, v) in tokens(r) { c[k] = v }
            guardar(c)
            return Sesion(token: nuevo, usuario: usuario)
        }
        return Sesion(token: access, usuario: usuario)
    }

    /// Lo que enseña Ajustes › General: si se puede vincular, si está vinculada (con quién) y el inicio de sesión en marcha
    func info() -> [String: Any] {
        var r: [String: Any] = ["ok": true]
        let id = clientId()
        r["configurado"] = id != nil
        r["clientId"] = id ?? ""
        cerrojoToken.lock()
        let c = leer()
        cerrojoToken.unlock()
        if let c = c, let access = c["access"] as? String, !access.isEmpty {
            r["vinculada"] = true
            r["login"] = (c["login"] as? String) ?? ""
            r["nombre"] = (c["nombre"] as? String) ?? ""
            r["avatar"] = (c["avatar"] as? String) ?? ""
            r["caducada"] = (c["caducada"] as? Bool) ?? false
        } else {
            r["vinculada"] = false
        }
        cerrojo.lock()
        r["flujo"] = estadoFlujo
        r["flujoError"] = errorFlujo
        if estadoFlujo == "esperando" {
            r["codigo"] = codigo
            r["url"] = url
        }
        cerrojo.unlock()
        return r
    }

    func cancelar() -> [String: Any] {
        cerrojo.lock()
        turno += 1
        estadoFlujo = "ninguno"
        errorFlujo = ""
        codigo = ""
        url = ""
        cerrojo.unlock()
        return ["ok": true]
    }

    /// Quita la sesión del llavero (el permiso sigue en GitHub hasta que se retire allí: Settings › Applications)
    func desvincular() -> [String: Any] {
        _ = cancelar()
        cerrojoToken.lock()
        borrar()
        cerrojoToken.unlock()
        return ["ok": true]
    }
}

/// git del Mac (main/APP.md §15). Lee (estado de cada repositorio, GitHub, historial y versiones de un tema) y, solo cuando el
/// usuario pulsa «Sincronizar», ejecuta scripts/sincronizar_todo.sh, el mismo de la tarea de VS Code, que guarda, baja y sube
/// cumpliendo las reglas de la autoría (main/AUTORIA.md). Nunca pide contraseñas: con GitHub usa la cuenta vinculada en Ajustes
/// (CuentaGitHub) o, si no la hay, lo que tenga guardado el git del Mac; si no basta, falla.
final class GitMac {
    let raiz: URL
    let cuenta: CuentaGitHub?
    static let repositorios = ["main", "temario", "progreso", "test", "idiomas"]

    init(raiz: URL, cuenta: CuentaGitHub? = nil) {
        self.raiz = raiz
        self.cuenta = cuenta
    }

    struct Resultado {
        let codigo: Int32
        let salida: String
        let error: String
    }

    /// Ejecuta un programa (git, por defecto) en una carpeta y espera a que acabe (como mucho «espera» segundos).
    /// La salida de errores va a un fichero temporal: leerla a la vez que la normal pediría dos hilos.
    /// conCuenta: lo que habla con GitHub usa la sesión de la cuenta vinculada (si la hay), con un ayudante de credenciales propio que
    /// sustituye a los del Mac solo en este proceso (GIT_CONFIG_*: primero se vacía la lista de ayudantes y luego se pone el nuestro).
    func ejecutar(_ argumentos: [String], en carpeta: URL, espera: TimeInterval = 30, programa: String = "/usr/bin/git", conCuenta: Bool = false) -> Resultado {
        let proceso = Process()
        proceso.executableURL = URL(fileURLWithPath: programa)
        proceso.arguments = argumentos
        proceso.currentDirectoryURL = carpeta
        var entorno = ProcessInfo.processInfo.environment
        entorno["GIT_TERMINAL_PROMPT"] = "0"   // sin contraseña guardada, falla en vez de quedarse esperando
        entorno["GIT_OPTIONAL_LOCKS"] = "0"    // git status sin tocar el índice (no choca con VS Code ni con la autoría)
        entorno["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"   // como en la Terminal
        if conCuenta, let s = cuenta?.sesion() {
            entorno["GIT_CONFIG_COUNT"] = "2"
            entorno["GIT_CONFIG_KEY_0"] = "credential.helper"
            entorno["GIT_CONFIG_VALUE_0"] = ""
            entorno["GIT_CONFIG_KEY_1"] = "credential.helper"
            entorno["GIT_CONFIG_VALUE_1"] = "!f() { if test \"$1\" = get; then printf 'username=%s\\npassword=%s\\n' \"$TCEE_GITHUB_USUARIO\" \"$TCEE_GITHUB_TOKEN\"; fi; }; f"
            entorno["TCEE_GITHUB_USUARIO"] = s.usuario
            entorno["TCEE_GITHUB_TOKEN"] = s.token
        }
        proceso.environment = entorno
        let tubo = Pipe()
        proceso.standardOutput = tubo
        proceso.standardInput = FileHandle.nullDevice
        let ficheroError = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tcee-git-\(UUID().uuidString).txt")
        FileManager.default.createFile(atPath: ficheroError.path, contents: nil)
        let manejadorError = FileHandle(forWritingAtPath: ficheroError.path)
        if let m = manejadorError { proceso.standardError = m }
        defer {
            try? manejadorError?.close()
            try? FileManager.default.removeItem(at: ficheroError)
        }
        // se espera a que acabe con un semáforo y no con «waitUntilExit», que hace girar el bucle de este hilo (uno cualquiera de
        // GCD) y dispara lo que otro trabajo hubiera dejado apuntado en él: así se cerró la app el 8/12/2026 (ver anularAvisosPendientes)
        let fin = DispatchSemaphore(value: 0)
        proceso.terminationHandler = { _ in fin.signal() }
        do {
            try proceso.run()
        } catch let fallo {
            return Resultado(codigo: -1, salida: "", error: "No se pudo ejecutar \(programa): \(fallo.localizedDescription)")
        }
        let reloj = DispatchWorkItem { if proceso.isRunning { proceso.terminate() } }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + espera, execute: reloj)
        let datos = tubo.fileHandleForReading.readDataToEndOfFile()
        fin.wait()
        reloj.cancel()
        let textoError = (try? String(contentsOf: ficheroError, encoding: .utf8)) ?? ""
        return Resultado(codigo: proceso.terminationStatus, salida: String(decoding: datos, as: UTF8.self), error: textoError)
    }

    private func carpeta(_ nombre: String) -> URL { raiz.appendingPathComponent(nombre, isDirectory: true) }
    private func esRepositorio(_ nombre: String) -> Bool {
        FileManager.default.fileExists(atPath: carpeta(nombre).appendingPathComponent(".git").path)
    }

    /// Estado local de cada repositorio, sin red: rama, lo que hay por subir y por bajar (según lo último que se bajó) y lo
    /// pendiente de guardar. Un solo «git status --porcelain=v2 --branch» por repositorio.
    func estado() -> [String: Any] {
        var repos: [[String: Any]] = []
        for nombre in GitMac.repositorios {
            var r: [String: Any] = ["nombre": nombre, "existe": esRepositorio(nombre)]
            if esRepositorio(nombre) {
                let st = ejecutar(["status", "--porcelain=v2", "--branch"], en: carpeta(nombre), espera: 20)
                var pendientes = 0
                for linea in st.salida.split(separator: "\n") {
                    if linea.hasPrefix("# branch.head ") { r["rama"] = String(linea.dropFirst(14)) }
                    else if linea.hasPrefix("# branch.oid ") { r["cabeza"] = String(linea.dropFirst(13)) }
                    else if linea.hasPrefix("# branch.upstream ") { r["arriba"] = String(linea.dropFirst(18)) }
                    else if linea.hasPrefix("# branch.ab ") {
                        let partes = linea.dropFirst(12).split(separator: " ")
                        if partes.count == 2 {
                            r["porSubir"] = Int(partes[0].dropFirst()) ?? 0
                            r["porBajar"] = Int(partes[1].dropFirst()) ?? 0
                        }
                    } else if !linea.hasPrefix("#") && !linea.isEmpty { pendientes += 1 }
                }
                r["sinGuardar"] = pendientes
                if st.codigo != 0 { r["error"] = st.error.trimmingCharacters(in: .whitespacesAndNewlines) }
                let url = ejecutar(["remote", "get-url", "origin"], en: carpeta(nombre), espera: 10)
                r["url"] = url.salida.trimmingCharacters(in: .whitespacesAndNewlines)
                let ultimo = ejecutar(["log", "-1", "--format=%ct"], en: carpeta(nombre), espera: 10)
                r["ultimo"] = Int(ultimo.salida.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
            }
            repos.append(r)
        }
        let usuario = ejecutar(["config", "--global", "user.name"], en: raiz, espera: 10).salida.trimmingCharacters(in: .whitespacesAndNewlines)
        return ["ok": true, "repos": repos, "usuario": usuario]
    }

    /// GitHub, sin bajar nada: lo que tiene cada repositorio allí (git ls-remote) frente a lo de este Mac, los cinco a la vez.
    /// porSubir: guardados de aquí que GitHub no tiene (-1: no se sabe); porBajar: GitHub tiene algo que aquí no está.
    func remoto() -> [String: Any] {
        let nombres = GitMac.repositorios.filter { esRepositorio($0) }
        let caja = Caja(nombres.count)
        DispatchQueue.concurrentPerform(iterations: nombres.count) { k in
            let r = self.remotoDe(nombres[k])
            caja.poner(k, r)
        }
        return ["ok": true, "repos": caja.todos()]
    }

    /// Resultados de varios hilos, cada uno en su casilla
    final class Caja {
        private var casillas: [[String: Any]]
        private let cerrojo = NSLock()
        init(_ n: Int) { casillas = Array(repeating: [:], count: n) }
        func poner(_ k: Int, _ r: [String: Any]) { cerrojo.lock(); casillas[k] = r; cerrojo.unlock() }
        func todos() -> [[String: Any]] { cerrojo.lock(); defer { cerrojo.unlock() }; return casillas }
    }

    private func contar(_ argumentos: [String], _ nombre: String) -> Int {
        Int(ejecutar(argumentos, en: carpeta(nombre), espera: 20).salida.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }

    private func remotoDe(_ nombre: String) -> [String: Any] {
        var r: [String: Any] = ["nombre": nombre]
        let rama = ejecutar(["rev-parse", "--abbrev-ref", "HEAD"], en: carpeta(nombre), espera: 10).salida.trimmingCharacters(in: .whitespacesAndNewlines)
        let lr = ejecutar(["ls-remote", "origin", "refs/heads/\(rama.isEmpty || rama == "HEAD" ? "main" : rama)"], en: carpeta(nombre), espera: 25, conCuenta: true)
        if lr.codigo != 0 {
            r["conectado"] = false
            r["error"] = lr.error.trimmingCharacters(in: .whitespacesAndNewlines)
            return r
        }
        r["conectado"] = true
        let sha = String(lr.salida.split(separator: "\t").first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let cabeza = ejecutar(["rev-parse", "HEAD"], en: carpeta(nombre), espera: 10).salida.trimmingCharacters(in: .whitespacesAndNewlines)
        r["remoto"] = sha
        if sha.isEmpty {
            r["porBajar"] = false
            r["porSubir"] = contar(["rev-list", "--count", "HEAD"], nombre)
        } else if sha == cabeza {
            r["porBajar"] = false
            r["porSubir"] = 0
        } else if ejecutar(["merge-base", "--is-ancestor", sha, "HEAD"], en: carpeta(nombre), espera: 20).codigo == 0 {
            r["porBajar"] = false
            r["porSubir"] = contar(["rev-list", "--count", "\(sha)..HEAD"], nombre)
        } else {
            r["porBajar"] = true
            let conocido = ejecutar(["cat-file", "-e", "\(sha)^{commit}"], en: carpeta(nombre), espera: 10).codigo == 0
            r["porSubir"] = conocido ? contar(["rev-list", "--count", "\(sha)..HEAD"], nombre) : -1
        }
        return r
    }

    /// Carpeta de un tema dentro del temario (Ejercicio-3/Parte-A/3.A.13) y su main.tex: nada más se deja pedir
    private func carpetaTema(_ ruta: String?) -> String? {
        guard let r = ruta, r.range(of: "^Ejercicio-[34]/Parte-[AB]/[34]\\.[AB]\\.[0-9]+$", options: .regularExpression) != nil else { return nil }
        return r
    }
    private func rutaTema(_ ruta: String?) -> String? {
        guard let r = ruta, r.range(of: "^Ejercicio-[34]/Parte-[AB]/[34]\\.[AB]\\.[0-9]+/main\\.tex$", options: .regularExpression) != nil else { return nil }
        return r
    }
    private func esHuella(_ x: String?) -> Bool {
        guard let h = x else { return false }
        return h.range(of: "^[0-9a-f]{7,40}$", options: .regularExpression) != nil
    }

    /// Historial de un tema (su carpeta: el texto y las figuras): cada guardado con su autor, fecha, mensaje y, por fichero,
    /// las líneas añadidas y quitadas; los más recientes primero
    func historial(_ cuerpo: [String: Any]) -> [String: Any] {
        guard let ruta = carpetaTema(cuerpo["carpeta"] as? String) else { return ["ok": false, "codigo": "ruta", "error": "Carpeta de tema no válida."] }
        let tope = max(1, min(5000, (cuerpo["max"] as? NSNumber)?.intValue ?? 2000))
        let r = ejecutar(["-c", "core.quotepath=false", "log", "-n", "\(tope)", "--format=%x1e%H%x1f%an%x1f%ct%x1f%s", "--numstat", "--", ruta],
                         en: carpeta("temario"), espera: 60)
        if r.codigo != 0 { return ["ok": false, "codigo": "git", "error": r.error.trimmingCharacters(in: .whitespacesAndNewlines)] }
        return ["ok": true, "texto": r.salida]
    }

    /// El main.tex de un tema tal como quedó en un guardado (o justo antes de él, con padre: true).
    /// Si entonces no existía, texto vacío y existe: false
    func version(_ cuerpo: [String: Any]) -> [String: Any] {
        guard let ruta = rutaTema(cuerpo["ruta"] as? String) else { return ["ok": false, "codigo": "ruta", "error": "Ruta de tema no válida."] }
        guard let sha = cuerpo["sha"] as? String, esHuella(sha) else { return ["ok": false, "codigo": "sha", "error": "Guardado no válido."] }
        let padre = (cuerpo["padre"] as? Bool) ?? false
        let r = ejecutar(["show", "\(sha)\(padre ? "^" : ""):\(ruta)"], en: carpeta("temario"), espera: 30)
        if r.codigo != 0 { return ["ok": true, "texto": "", "existe": false] }
        return ["ok": true, "texto": r.salida, "existe": true]
    }

    /// Quién escribió cada línea del main.tex en una sesión (git blame --incremental, del guardado anterior a «primero» hasta «ultimo»)
    func autoria(_ cuerpo: [String: Any]) -> [String: Any] {
        guard let ruta = rutaTema(cuerpo["ruta"] as? String) else { return ["ok": false, "codigo": "ruta", "error": "Ruta de tema no válida."] }
        guard let primero = cuerpo["primero"] as? String, esHuella(primero),
              let ultimo = cuerpo["ultimo"] as? String, esHuella(ultimo) else { return ["ok": false, "codigo": "sha", "error": "Guardado no válido."] }
        var r = ejecutar(["blame", "--incremental", "\(primero)^..\(ultimo)", "--", ruta], en: carpeta("temario"), espera: 60)
        if r.codigo != 0 {   // «primero» es el primer guardado del repositorio: sin anterior
            r = ejecutar(["blame", "--incremental", ultimo, "--", ruta], en: carpeta("temario"), espera: 60)
        }
        if r.codigo != 0 { return ["ok": false, "codigo": "git", "error": r.error.trimmingCharacters(in: .whitespacesAndNewlines)] }
        return ["ok": true, "texto": r.salida]
    }

    /// «Sincronizar»: el script de siempre, con su informe. Puede tardar (hasta 10 minutos)
    func sincronizar() -> [String: Any] {
        let guion = raiz.appendingPathComponent("main/scripts/sincronizar_todo.sh").path
        guard FileManager.default.fileExists(atPath: guion) else { return ["ok": false, "codigo": "guion", "error": "No encuentro main/scripts/sincronizar_todo.sh."] }
        let r = ejecutar([guion], en: raiz, espera: 600, programa: "/bin/bash", conCuenta: true)
        return ["ok": true, "codigo": Int(r.codigo), "salida": r.salida, "error": r.error]
    }
}

/// Puente con la página: recibe {op, id, …} y contesta con window.Nativo.respuesta({id, ok, …}) (main/APP.md §13)
// ---------------------------------------------------------------- Mesa (0.8, main/APP.md §21)
// El PDF de la Mesa: PDFKit en una vista nativa encima del hueco que deja la página (mesa.js). La página manda dónde está el hueco
// y si se ve («mesaMarco»); el teclado se queda en la página, que manda aquí las flechas, ⌘C y el zoom. Lo que pasa aquí (la página
// a la vista, los ficheros soltados encima, lo que se selecciona y lo que se pulsa) se le cuenta con PantallaMesa.evento({tipo, …}).
// Marcas (0.9–0.10, main/APP.md §21): anotaciones normales del PDF (resaltado, subrayado, tachado, cuadro de texto y nota, con el
// comentario dentro), como en Acrobat. Aquí solo se dibujan en el documento abierto: qué marcas hay lo decide la página, que las
// manda con «mesaMarcar». Las guarda en el mismo PDF scripts/mesa_guardar.py (PyMuPDF, añadiendo al final del fichero, como
// Acrobat); PDFKit no escribe nunca, porque reescribiría el fichero entero.
// La paleta (0.10) es como la de Acrobat: Seleccionar, Comentario, Resaltador (con sus tres colores y Resaltar, Subrayar o Tachar),
// Texto, Recortar y Agente. Lo que se hace con el ratón queda en ~/.tcee/mesa.log (RegistroMesa).

/// Los colores de las marcas (plan de la Mesa, Estilo): resaltar, subrayar o tachar en amarillo, verde o azul (las rayas, en un tono
/// más oscuro, que pone la página); los mensajes para un agente, en magenta
enum ColoresMesa {
    static let amarillo = "#F2C94C", verde = "#6FCF97", azul = "#56CCF2", magenta = "#D6336C", rojo = "#E03131"
    static let alfaSubrayado: CGFloat = 0.45   // la misma opacidad que escribe scripts/mesa_guardar.py

    static func color(_ hex: String?, alfa: CGFloat = 1) -> NSColor? {
        var s = (hex ?? "").trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        return NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                       blue: CGFloat(v & 0xFF) / 255, alpha: alfa)
    }

    static func hex(_ c: NSColor?) -> String {
        guard let c = c?.usingColorSpace(.sRGB) else { return "" }
        func canal(_ x: CGFloat) -> Int { x.isFinite ? max(0, min(255, Int((x * 255).rounded()))) : 0 }
        return String(format: "#%02X%02X%02X", canal(c.redComponent), canal(c.greenComponent), canal(c.blueComponent))
    }
}

/// La señal de una marca con comentario: un punto de su color al final de la marca. Solo se ve en la Mesa; no va al PDF (lo que
/// se guarda lo escribe mesa_guardar.py con las marcas de la página)
final class SenalComentario: PDFAnnotation {
    var tinta: NSColor = .systemYellow

    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        let r = bounds.insetBy(dx: 1, dy: 1)
        context.saveGState()
        context.setFillColor(tinta.cgColor)
        context.fillEllipse(in: r)
        context.setStrokeColor(CGColor(gray: 1, alpha: 0.95))
        context.setLineWidth(1)
        context.strokeEllipse(in: r)
        context.restoreGState()
    }
}

/// Un cuadro de texto escrito en la Mesa (herramienta Texto, 0.10): sin fondo ni borde, en Helvetica, como «Escribir texto» de
/// Acrobat. Lo dibuja la Mesa; en el PDF lo escribe mesa_guardar.py como una anotación de texto libre (FreeText) normal
final class CuadroTexto: PDFAnnotation {
    var texto = ""
    var letra = MesaMac.letraTexto(MesaMac.tamTexto)
    var tinta: NSColor = .black

    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        guard shouldDisplay, !texto.isEmpty else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        (texto as NSString).draw(with: bounds.insetBy(dx: 2, dy: 2), options: [.usesLineFragmentOrigin, .usesFontLeading],
                                 attributes: [.font: letra, .foregroundColor: tinta])
        NSGraphicsContext.restoreGraphicsState()
    }
}

/// Los colores de la app (app/ui/css/app.css: --papel, --tinta, --gris, --linea y --realce), claros y oscuros, para que lo nativo de
/// la Mesa (paleta, menú, tarjeta) se vea como lo demás (0.11: «el aspecto en sí» no encajaba). El acento es el del Mac, como en la app
enum EstiloMesa {
    static func dinamico(_ claro: String, _ oscuro: String) -> NSColor {
        NSColor(name: nil) { a in
            ColoresMesa.color(a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? oscuro : claro) ?? .labelColor
        }
    }
    static let papel = dinamico("#FBFBFA", "#19191B")
    static let tinta = dinamico("#1D1E20", "#ECECEA")
    static let gris = dinamico("#6C6F75", "#9C9FA5")
    static let linea = dinamico("#E6E6E3", "#2B2B2E")
    static let realce = dinamico("#F0F0ED", "#242427")
    /// Lo que tardan las transiciones (como las de la app: 120–180 ms)
    static let rapido: TimeInterval = 0.12
    static let normal: TimeInterval = 0.16

    static var sinMovimiento: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    /// Un cambio con transición (o sin ella, si en Ajustes del Sistema se ha pedido reducir el movimiento)
    static func animar(_ duracion: TimeInterval = EstiloMesa.normal, _ cambios: @escaping () -> Void, al terminar: (() -> Void)? = nil) {
        if sinMovimiento {
            cambios()
            terminar?()
            return
        }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = duracion
            ctx.allowsImplicitAnimation = true
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.7, 0.2, 1)
            cambios()
        }, completionHandler: terminar)
    }

}

/// Lo que hace un botón de un menú de AppKit, sin un objeto aparte que lo reciba (el elemento del menú lo retiene)
final class AccionMenu: NSObject {
    let hacer: () -> Void
    init(_ hacer: @escaping () -> Void) { self.hacer = hacer }
    @objc func ejecutar(_ sender: Any?) { hacer() }

    static func elemento(_ titulo: String, imagen: NSImage?, marcado: Bool, _ hacer: @escaping () -> Void) -> NSMenuItem {
        let a = AccionMenu(hacer)
        let e = NSMenuItem(title: titulo, action: #selector(AccionMenu.ejecutar(_:)), keyEquivalent: "")
        e.target = a
        e.representedObject = a
        e.image = imagen
        e.state = marcado ? .on : .off
        return e
    }
}

/// Los tres colores del resaltador, arriba de su menú (como en Acrobat): un clic elige el color y cierra el menú
final class FilaColores: NSView {
    var alElegir: ((String) -> Void)?

    init(actual: String) {
        super.init(frame: NSRect(x: 0, y: 0, width: 166, height: 32))
        var x: CGFloat = 16
        for c in ["amarillo", "verde", "azul", "rojo"] {
            guard let def = BotonesMesa.colores[c] else { continue }
            let b = NSButton(frame: NSRect(x: x, y: 5, width: 22, height: 22))
            b.isBordered = false
            b.image = BotonesMesa.punto(def.hex, lado: 22, marcado: c == actual)
            b.imagePosition = .imageOnly
            b.identifier = NSUserInterfaceItemIdentifier(c)
            b.target = self
            b.action = #selector(pulsado(_:))
            b.toolTip = def.ayuda
            b.setAccessibilityLabel(def.ayuda)
            addSubview(b)
            x += 32
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    @objc private func pulsado(_ boton: NSButton) {
        guard let c = boton.identifier?.rawValue else { return }
        enclosingMenuItem?.menu?.cancelTracking()
        alElegir?(c)
    }
}

/// Los símbolos, colores y menús de la Mesa (paleta, menú de lo seleccionado)
enum BotonesMesa {
    struct Definicion {
        let simbolos: [String]
        let ayuda: String
        let alternativa: String
    }
    static let definiciones: [String: Definicion] = [
        "seleccionar": Definicion(simbolos: ["cursorarrow", "arrow.up.left"], ayuda: "Seleccionar texto y marcas", alternativa: "Sel."),
        "comentario": Definicion(simbolos: ["text.bubble", "bubble.left"], ayuda: "Comentario", alternativa: "Com."),
        "resaltar": Definicion(simbolos: ["highlighter", "paintbrush.pointed"], ayuda: "Resaltador (1, 2 y 3: el color; el triángulo: colores y modo)", alternativa: "Res."),
        "subrayar": Definicion(simbolos: ["underline"], ayuda: "Resaltador: subrayar (1, 2 y 3: el color; el triángulo: colores y modo)", alternativa: "Sub."),
        "tachar": Definicion(simbolos: ["strikethrough"], ayuda: "Resaltador: tachar (1, 2 y 3: el color; el triángulo: colores y modo)", alternativa: "Tach."),
        "texto": Definicion(simbolos: ["character.textbox", "textbox", "t.square"], ayuda: "Escribir texto en la página", alternativa: "Texto"),
        "recortar": Definicion(simbolos: ["camera.viewfinder", "crop"], ayuda: "Recortar: copia una zona como imagen", alternativa: "Rec."),
        "agente": Definicion(simbolos: ["sparkles", "wand.and.stars"], ayuda: "Mensaje para un agente", alternativa: "Agente"),
        "cuaderno": Definicion(simbolos: ["book.closed", "book"], ayuda: "Al cuaderno: llega con los cuadernos", alternativa: "Cuad."),
        "copiar": Definicion(simbolos: ["doc.on.doc"], ayuda: "Copiar con la cita", alternativa: "Copiar"),
        "editar": Definicion(simbolos: ["pencil", "square.and.pencil"], ayuda: "Escribir en el cuadro de texto (también con doble clic o ↩)", alternativa: "Editar"),
        "borrar": Definicion(simbolos: ["trash"], ayuda: "Borrar la marca", alternativa: "Borrar"),
    ]
    static let colores: [String: (hex: String, ayuda: String)] = [
        "amarillo": (ColoresMesa.amarillo, "Amarillo (1)"),
        "verde": (ColoresMesa.verde, "Verde (2)"),
        "azul": (ColoresMesa.azul, "Azul (3)"),
        "rojo": (ColoresMesa.rojo, "Rojo (4)"),     // 0.48: el usuario, 20/12/2026: «La mesa también debe tener color rojo»
    ]
    static let modos: [(id: String, titulo: String)] = [("resaltar", "Resaltar"), ("subrayar", "Subrayar"), ("tachar", "Tachar")]

    static func simbolo(_ id: String, tam: CGFloat = 15) -> NSImage? {
        guard let d = definiciones[id] else { return nil }
        let configuracion = NSImage.SymbolConfiguration(pointSize: tam, weight: .light)
        for s in d.simbolos {
            if let i = NSImage(systemSymbolName: s, accessibilityDescription: d.ayuda)?.withSymbolConfiguration(configuracion) { return i }
        }
        return nil
    }

    /// Un punto de color; con un aro alrededor si es el elegido
    static func punto(_ hex: String, lado: CGFloat, marcado: Bool) -> NSImage {
        NSImage(size: NSSize(width: lado, height: lado), flipped: false) { r in
            (ColoresMesa.color(hex) ?? .systemYellow).setFill()
            let hueco: CGFloat = marcado ? 4 : 3
            NSBezierPath(ovalIn: r.insetBy(dx: hueco, dy: hueco)).fill()
            if marcado {
                NSColor.labelColor.setStroke()
                let aro = NSBezierPath(ovalIn: r.insetBy(dx: 1, dy: 1))
                aro.lineWidth = 1.5
                aro.stroke()
            }
            return true
        }
    }

    /// Un botón de herramienta de la Mesa (icono del sistema, fondo de color cuando está elegido)
    static func hacer(_ id: String, objetivo: AnyObject, accion: Selector, lado: CGFloat) -> BotonMesa {
        let b = BotonMesa(frame: NSRect(x: 0, y: 0, width: lado, height: lado))
        b.identifier = NSUserInterfaceItemIdentifier(id)
        b.target = objetivo
        b.action = accion
        b.isBordered = false
        b.configurar()
        b.ponerIcono(id)
        return b
    }

    /// El menú del resaltador: arriba, los tres colores; debajo, Resaltar, Subrayar o Tachar (el elegido, marcado)
    static func menuResaltador(modo: String, color: String, elegir: @escaping (_ modo: String, _ color: String) -> Void) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let fila = FilaColores(actual: color)
        fila.alElegir = { c in elegir(modo, c) }
        let deColores = NSMenuItem()
        deColores.view = fila
        menu.addItem(deColores)
        menu.addItem(NSMenuItem.separator())
        for m in modos {
            menu.addItem(AccionMenu.elemento(m.titulo, imagen: simbolo(m.id, tam: 13), marcado: m.id == modo) { elegir(m.id, color) })
        }
        return menu
    }

    /// Despliega un menú junto a un botón: debajo (el del menú de lo seleccionado, que va en fila) o a un lado (el de la paleta: a
    /// la izquierda si la paleta está en la mitad derecha de la ventana)
    static func desplegar(_ menu: NSMenu, junto boton: NSView, debajo: Bool, izquierda: Bool = false) {
        let arriba: CGFloat = boton.isFlipped ? 0 : boton.bounds.height
        let p: NSPoint
        if debajo {
            p = NSPoint(x: 0, y: boton.isFlipped ? boton.bounds.height + 4 : -4)
        } else if izquierda {
            p = NSPoint(x: -menu.size.width - 8, y: arriba)
        } else {
            p = NSPoint(x: boton.bounds.width + 8, y: arriba)
        }
        _ = menu.popUp(positioning: nil, at: p, in: boton)
    }
}

/// Un botón de herramienta: icono del sistema; elegido, con el fondo del color de realce del Mac y el icono en blanco, como en
/// Acrobat. Puede llevar una rayita de color bajo el icono (el del resaltador) y un triángulo en la esquina que despliega su menú
final class BotonMesa: NSButton {
    var elegido = false { didSet { pintar() } }
    var barra: NSColor? { didSet { pintar() } }
    var alDesplegar: (() -> Void)?
    private let raya = NSView()
    private var flecha: NSButton?
    private var encima = false { didSet { if encima != oldValue { pintar(animado: true) } } }   // el ratón, encima (0.11)
    private var apretado = false { didSet { if apretado != oldValue { pintar() } } }
    private var rastro: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let r = rastro { removeTrackingArea(r) }
        let r = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(r)
        rastro = r
    }

    override func mouseEntered(with evento: NSEvent) { encima = true }
    override func mouseExited(with evento: NSEvent) { encima = false }
    /// Lo mismo, desde la Mesa (MesaMac.ponerEncima), que lo calcula con cada movimiento del ratón
    func ratonEncima(_ si: Bool) { encima = si }

    override func highlight(_ flag: Bool) {
        super.highlight(flag)
        apretado = flag
    }

    func configurar() {
        wantsLayer = true
        layer?.cornerRadius = 7
        raya.wantsLayer = true
        raya.layer?.cornerRadius = 1.25
        raya.isHidden = true
        addSubview(raya)
        colocarHijos()
        pintar()
    }

    func ponerIcono(_ id: String) {
        let d = BotonesMesa.definiciones[id]
        if let i = BotonesMesa.simbolo(id) {
            image = i
            title = ""
            imagePosition = .imageOnly
        } else {
            image = nil
            title = d?.alternativa ?? id
        }
        toolTip = d?.ayuda ?? id
        setAccessibilityLabel(d?.ayuda ?? id)
    }

    /// El triángulo de la esquina, que despliega el menú del botón (también con el botón derecho)
    func conMenu(_ desplegar: @escaping () -> Void) {
        alDesplegar = desplegar
        guard flecha == nil else { return }
        let f = NSButton(frame: NSRect(x: 0, y: 0, width: 11, height: 11))
        f.isBordered = false
        let triangulo = NSImage(size: NSSize(width: 6, height: 6), flipped: false) { r in
            NSColor.black.setFill()
            let p = NSBezierPath()
            p.move(to: NSPoint(x: r.maxX, y: r.minY))
            p.line(to: NSPoint(x: r.maxX, y: r.maxY))
            p.line(to: NSPoint(x: r.minX, y: r.minY))
            p.close()
            p.fill()
            return true
        }
        triangulo.isTemplate = true
        f.image = triangulo
        f.imagePosition = .imageOnly
        f.target = self
        f.action = #selector(desplegarMenu(_:))
        f.toolTip = "Colores y modo"
        f.setAccessibilityLabel("Colores y modo")
        addSubview(f)
        flecha = f
        colocarHijos()
        pintar()
    }

    @objc private func desplegarMenu(_ sender: Any?) { alDesplegar?() }

    override func rightMouseDown(with evento: NSEvent) {
        if let d = alDesplegar { d() } else { super.rightMouseDown(with: evento) }
    }

    override func layout() {
        super.layout()
        colocarHijos()
    }

    override func setFrameSize(_ tam: NSSize) {
        super.setFrameSize(tam)
        colocarHijos()
    }

    /// La rayita de color, abajo en el centro, y el triángulo, en la esquina de abajo a la derecha
    private func colocarHijos() {
        let abajo = isFlipped ? bounds.maxY - 5 : 2.5
        raya.frame = NSRect(x: bounds.midX - 7, y: abajo, width: 14, height: 2.5)
        flecha?.frame = NSRect(x: bounds.maxX - 11, y: isFlipped ? bounds.maxY - 11 : 0, width: 11, height: 11)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        pintar()
    }

    /// El fondo: el acento del Mac si es la herramienta elegida; si no, el gris de la app al pasar por encima y algo más al apretar
    private func pintar(animado: Bool = false) {
        let fondo: NSColor? = elegido ? .controlAccentColor : apretado ? EstiloMesa.linea : (encima && isEnabled) ? EstiloMesa.realce : nil
        let cambiar = {
            self.effectiveAppearance.performAsCurrentDrawingAppearance {
                self.layer?.backgroundColor = fondo?.cgColor
                self.raya.layer?.backgroundColor = self.barra?.cgColor
            }
        }
        if animado { EstiloMesa.animar(EstiloMesa.rapido, cambiar) } else { cambiar() }
        contentTintColor = elegido ? .white : (isEnabled ? EstiloMesa.tinta : EstiloMesa.gris.withAlphaComponent(0.45))
        flecha?.contentTintColor = elegido ? .white : EstiloMesa.gris
        raya.isHidden = barra == nil
    }

    override var isEnabled: Bool { didSet { pintar() } }
}

/// La tarjeta de la paleta, del menú y del recorte: blanca (gris oscuro en modo oscuro), con un filo y sombra, como en Acrobat
class TarjetaMesa: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 11
        layer?.masksToBounds = false
        layer?.borderWidth = 1
        layer?.shadowOpacity = 0.16
        layer?.shadowRadius = 10
        layer?.shadowOffset = CGSize(width: 0, height: -4)
        colorear()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    override var isFlipped: Bool { true }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        colorear()
    }

    func colorear() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = EstiloMesa.papel.cgColor
            layer?.borderColor = EstiloMesa.linea.cgColor
        }
        layer?.shadowColor = NSColor.black.cgColor
    }

    /// A la vista (lo que se le ha pedido, aunque aún se esté yendo o llegando)
    private(set) var visible = false
    private var generacion = 0   // cada aparecer o desaparecer anula lo que quedaba del anterior

    /// Aparece: de transparente a opaca, desde unos puntos más abajo (o más arriba, con un desplazamiento negativo), como las
    /// ventanitas de la app. Sin animado (o si ya estaba), solo se asegura de que se vea
    func aparecer(desde desplazamiento: CGFloat = 6, animado: Bool = true) {
        generacion += 1
        visible = true
        guard animado, !EstiloMesa.sinMovimiento else {
            alphaValue = 1
            isHidden = false
            return
        }
        let destino = frame.origin
        alphaValue = 0
        setFrameOrigin(NSPoint(x: destino.x, y: destino.y + desplazamiento))
        isHidden = false
        EstiloMesa.animar(EstiloMesa.normal, {
            self.animator().alphaValue = 1
            self.animator().setFrameOrigin(destino)
        })
    }

    /// Se va: se desvanece y luego se oculta (si entretanto no se le ha pedido volver)
    func desaparecer() {
        visible = false
        guard !isHidden else { return }
        generacion += 1
        let g = generacion
        EstiloMesa.animar(EstiloMesa.rapido, { self.animator().alphaValue = 0 }, al: { [weak self] in
            guard let self = self, self.generacion == g else { return }
            self.isHidden = true
            self.alphaValue = 1
        })
    }

    /// Mientras se arrastra, se «levanta»: más sombra (como una tarjeta que se coge de la mesa)
    func levantar(_ si: Bool) {
        EstiloMesa.animar(EstiloMesa.rapido, {
            self.layer?.shadowRadius = si ? 18 : 10
            self.layer?.shadowOpacity = si ? 0.26 : 0.16
        })
    }
}

/// El asa de la paleta: la rayita de arriba, por donde se arrastra (como en Acrobat)
final class AsaPaleta: NSView {
    var alEmpezar: (() -> Void)?
    var alMover: ((CGFloat, CGFloat) -> Void)?   // lo desplazado desde el inicio, en puntos de la ventana
    var alSoltar: (() -> Void)?
    private var inicio: NSPoint?

    override var isFlipped: Bool { true }

    override func draw(_ sucio: NSRect) {
        NSColor.tertiaryLabelColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: bounds.midX - 10, y: bounds.midY - 1.5, width: 20, height: 3), xRadius: 1.5, yRadius: 1.5).fill()
    }

    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }

    override func mouseDown(with evento: NSEvent) {
        inicio = evento.locationInWindow
        NSCursor.closedHand.push()
        alEmpezar?()
    }

    override func mouseDragged(with evento: NSEvent) {
        guard let i = inicio else { return }
        alMover?(evento.locationInWindow.x - i.x, evento.locationInWindow.y - i.y)
    }

    override func mouseUp(with evento: NSEvent) {
        if inicio != nil {
            NSCursor.pop()
            alSoltar?()
        }
        inicio = nil
    }
}

/// La paleta de la Mesa (plan, «Herramientas del documento»), como la de Acrobat: vertical, con su asa arriba para moverla.
/// Seleccionar, Comentario, Resaltador (con el triángulo: los tres colores y Resaltar, Subrayar o Tachar), Texto, Recortar y
/// Agente. Lo que se pulsa se cuenta a la página, que decide la herramienta y la devuelve con «mesaHerramienta»
final class PaletaMesa: TarjetaMesa {
    static let orden = ["seleccionar", "comentario", "resaltador", "texto", "recortar", "agente"]
    var alPulsar: ((String) -> Void)?
    var alResaltador: ((String, String) -> Void)?
    var alMover: (() -> Void)?
    private let asa = AsaPaleta(frame: .zero)
    private var botones: [String: BotonMesa] = [:]
    private var herramienta = "seleccionar"
    private var modo = "resaltar"
    private var color = "amarillo"
    private var origen = NSPoint.zero
    private var inicio: NSPoint?
    private let lado: CGFloat = 32

    override init(frame: NSRect) {
        super.init(frame: frame)
        asa.alEmpezar = { [weak self] in self?.empezar() }
        asa.alMover = { [weak self] dx, dy in self?.mover(dx, dy) }
        asa.alSoltar = { [weak self] in self?.soltar(movida: true) }
        addSubview(asa)
        for id in PaletaMesa.orden {
            let b = BotonesMesa.hacer(id == "resaltador" ? "resaltar" : id, objetivo: self, accion: #selector(pulsado(_:)), lado: lado)
            b.identifier = NSUserInterfaceItemIdentifier(id)
            if id == "resaltador" { b.conMenu { [weak self] in self?.desplegarResaltador() } }
            addSubview(b)
            botones[id] = b
        }
        let alto = 18 + CGFloat(PaletaMesa.orden.count) * (lado + 4) + 2
        setFrameSize(NSSize(width: lado + 12, height: alto))
        colocar()
        pintar()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    private func colocar() {
        asa.frame = NSRect(x: 0, y: 0, width: bounds.width, height: 18)
        var y: CGFloat = 18
        for id in PaletaMesa.orden {
            botones[id]?.frame = NSRect(x: 6, y: y, width: lado, height: lado)
            y += lado + 4
        }
    }

    func marcar(herramienta h: String, modo m: String, color c: String) {
        herramienta = h
        modo = m
        color = c
        pintar()
    }

    private func pintar() {
        for (id, b) in botones { b.elegido = id == herramienta }
        if let r = botones["resaltador"] {
            r.ponerIcono(modo)
            r.barra = ColoresMesa.color(modo == "tachar" ? ColoresMesa.rojo : BotonesMesa.colores[color]?.hex)
        }
    }

    private func desplegarResaltador() {
        guard let b = botones["resaltador"] else { return }
        let menu = BotonesMesa.menuResaltador(modo: modo, color: color) { [weak self] m, c in self?.alResaltador?(m, c) }
        let izquierda = superview.map { frame.midX > $0.bounds.midX } ?? true
        BotonesMesa.desplegar(menu, junto: b, debajo: false, izquierda: izquierda)
    }

    /// Pulsar la herramienta elegida no la suelta si tiene menú: el Resaltador, pulsado otra vez, despliega sus colores y modos
    /// (0.11, como en Acrobat); las demás vuelven a Seleccionar
    @objc private func pulsado(_ boton: NSButton) {
        guard let id = boton.identifier?.rawValue else { return }
        if id == "resaltador" && herramienta == "resaltador" {
            desplegarResaltador()
            return
        }
        alPulsar?(id)
    }

    /// Dónde puede ir: dentro del documento (no encima de las miniaturas)
    var limites: (() -> NSRect)?

    /// ¿Está el punto (de la vista de encima) sobre el asa? (para el cursor: la mano abierta)
    func sobreAsa(_ p: NSPoint) -> Bool { asa.frame.contains(convert(p, from: superview)) }

    // se mueve por el asa o por el fondo (la Mesa está volteada: hacia abajo, y crece); mientras, se «levanta»
    private func empezar() {
        origen = frame.origin
        levantar(true)
    }

    private func soltar(movida: Bool) {
        levantar(false)
        if movida || frame.origin != origen { alMover?() }
    }

    private func mover(_ dx: CGFloat, _ dy: CGFloat) {
        guard let arriba = superview else { return }
        let caja = limites?() ?? arriba.bounds
        var o = NSPoint(x: origen.x + dx, y: origen.y - dy)
        o.x = min(max(caja.minX + 4, o.x), max(caja.minX + 4, caja.maxX - frame.width - 4))
        o.y = min(max(caja.minY + 4, o.y), max(caja.minY + 4, caja.maxY - frame.height - 4))
        setFrameOrigin(o)
    }

    override func mouseDown(with evento: NSEvent) {
        inicio = evento.locationInWindow
        empezar()
    }

    override func mouseDragged(with evento: NSEvent) {
        guard let i = inicio else { return }
        mover(evento.locationInWindow.x - i.x, evento.locationInWindow.y - i.y)
    }

    override func mouseUp(with evento: NSEvent) {
        if inicio != nil { soltar(movida: false) }
        inicio = nil
    }
}

/// El menú que sale al seleccionar texto o un recuadro, o al pulsar una marca, con el mismo aspecto que la paleta: los botones que
/// pida la página («mesaMenu»), junto a lo seleccionado. Lo que se pulsa se le cuenta a la página
final class MenuMesa: TarjetaMesa {
    var alPulsar: ((String) -> Void)?
    var alResaltador: ((String, String) -> Void)?
    private var modo = "resaltar"
    private var color = "amarillo"
    private var hijos: [NSView] = []
    private var soloMenu = false   // el resaltador de una marca: pulsarlo despliega sus colores y modos (no hay nada que resaltar)
    private let lado: CGFloat = 30

    /// [{id, marcado?, apagado?, modo?, color?, menu?}]; «|» es una raya entre grupos. modo y color: los del resaltador (por
    /// omisión, los de la herramienta); menu: pulsarlo despliega su menú
    func poner(_ botones: [[String: Any]], modo m: String, color c: String) {
        for v in hijos { v.removeFromSuperview() }
        hijos = []
        modo = m
        color = c
        soloMenu = false
        var x: CGFloat = 5
        for b in botones.prefix(16) {
            guard let id = b["id"] as? String else { continue }
            if id == "|" {
                let raya = NSBox(frame: NSRect(x: x + 3, y: 9, width: 1, height: lado - 10))
                raya.boxType = .separator
                addSubview(raya)
                hijos.append(raya)
                x += 8
                continue
            }
            let esResaltador = id == "resaltador"
            if esResaltador {
                modo = b["modo"] as? String ?? m
                color = b["color"] as? String ?? c
                soloMenu = (b["menu"] as? Bool) ?? false
            }
            let boton = BotonesMesa.hacer(esResaltador ? modo : id, objetivo: self, accion: #selector(pulsado(_:)), lado: lado)
            boton.identifier = NSUserInterfaceItemIdentifier(id)
            boton.frame = NSRect(x: x, y: 4, width: lado, height: lado)
            boton.isEnabled = !((b["apagado"] as? Bool) ?? false)
            boton.elegido = (b["marcado"] as? Bool) ?? false
            if esResaltador {
                boton.barra = ColoresMesa.color(modo == "tachar" ? ColoresMesa.rojo : BotonesMesa.colores[color]?.hex)
                boton.conMenu { [weak self, weak boton] in
                    guard let self = self, let boton = boton else { return }
                    let menu = BotonesMesa.menuResaltador(modo: self.modo, color: self.color) { [weak self] mm, cc in self?.alResaltador?(mm, cc) }
                    BotonesMesa.desplegar(menu, junto: boton, debajo: true)
                }
            }
            addSubview(boton)
            hijos.append(boton)
            x += lado + 2
        }
        setFrameSize(NSSize(width: x + 3, height: lado + 8))
    }

    @objc private func pulsado(_ boton: NSButton) {
        guard let id = boton.identifier?.rawValue else { return }
        if id == "resaltador", soloMenu, let b = boton as? BotonMesa, let desplegar = b.alDesplegar {
            desplegar()
            return
        }
        alPulsar?(id)
    }

    override func mouseDown(with evento: NSEvent) {}   // el fondo del menú no hace nada (ni deja pasar el clic al PDF)
}

/// 0.48 (F4): la paleta y el menú de la Mesa para el visor propio (MesaLectura, ControlesMesa en Visor/Marcas.swift): los
/// mismos que con el visor de Apple, puestos en la capa de controles del visor. Lo que se pulsa se cuenta a la página como con
/// MesaMac («herramienta» y «menu»); el botón con el ratón encima se calcula aquí, como en MesaMac (botonEn y ponerEncima)
final class ControlesDeLaMesa: ControlesMesa {
    private let paletaMesa = PaletaMesa(frame: .zero)
    private let menuMesa = MenuMesa(frame: .zero)
    private let tarjetaRecorte = TarjetaRecorte(frame: .zero)     // 0.53: la del recorte, como con el visor de Apple
    private weak var botonEncima: BotonMesa?
    var paleta: NSView { paletaMesa }
    var menu: NSView { menuMesa }
    var menuVisible: Bool { menuMesa.visible }
    var tarjeta: NSView { tarjetaRecorte }
    var tarjetaVisible: Bool { tarjetaRecorte.visible }

    init(avisar: @escaping ([String: Any]) -> Void) {
        menuMesa.isHidden = true
        tarjetaRecorte.isHidden = true
        paletaMesa.alPulsar = { id in avisar(["tipo": "herramienta", "boton": id]) }
        paletaMesa.alResaltador = { modo, color in avisar(["tipo": "herramienta", "boton": "resaltador", "modo": modo, "color": color]) }
        menuMesa.alPulsar = { id in avisar(["tipo": "menu", "accion": id]) }
        menuMesa.alResaltador = { modo, color in avisar(["tipo": "menu", "accion": "resaltador", "modo": modo, "color": color]) }
    }

    var limitesPaleta: (() -> NSRect)? {
        get { paletaMesa.limites }
        set { paletaMesa.limites = newValue }
    }

    var alMoverPaleta: (() -> Void)? {
        get { paletaMesa.alMover }
        set { paletaMesa.alMover = newValue }
    }

    func ponerHerramienta(_ herramienta: String, modo: String, color: String) {
        paletaMesa.marcar(herramienta: PaletaMesa.orden.contains(herramienta) ? herramienta : "seleccionar", modo: modo, color: color)
    }

    func ponerMenu(_ botones: [[String: Any]], modo: String, color: String) {
        menuMesa.poner(botones, modo: modo, color: color)
    }

    func aparecerMenu(animado: Bool) { menuMesa.aparecer(desde: 5, animado: animado) }

    func ocultarMenu() {
        if botonEncima.map({ $0.isDescendant(of: menuMesa) }) == true { ratonEncima(nil, en: menuMesa) }
        menuMesa.desaparecer()
    }

    func ratonEncima(_ punto: NSPoint?, en capa: NSView) {
        var boton: BotonMesa? = nil
        if let p = punto {
            for v in [menuMesa, paletaMesa] as [NSView] where !v.isHidden && v.frame.contains(p) {
                var x = v.hitTest(p)        // p, en la capa: la vista de encima de la paleta y del menú
                while let y = x, y !== v {
                    if let b = y as? BotonMesa { boton = b.isEnabled ? b : nil; break }
                    x = y.superview
                }
                break
            }
        }
        guard boton !== botonEncima else { return }
        botonEncima?.ratonEncima(false)
        boton?.ratonEncima(true)
        botonEncima = boton
    }

    func sobreAsa(_ punto: NSPoint, en capa: NSView) -> Bool {
        !paletaMesa.isHidden && paletaMesa.sobreAsa(punto)
    }

    // 0.53: la tarjeta del recorte (VistaMesa: conRecorte)
    func ponerTarjeta(_ imagen: NSImage) { tarjetaRecorte.poner(imagen) }
    func aparecerTarjeta() { tarjetaRecorte.aparecer(desde: 10) }
    func ocultarTarjeta() { tarjetaRecorte.desaparecer() }
    var alCerrarTarjeta: (() -> Void)? {
        get { tarjetaRecorte.alCerrar }
        set { tarjetaRecorte.alCerrar = newValue }
    }
    // 0.54: el puntero sobre la tarjeta (con él encima, el visor propio no la quita)
    var alRatonTarjeta: ((Bool) -> Void)? {
        get { tarjetaRecorte.alRaton }
        set { tarjetaRecorte.alRaton = newValue }
    }
}

/// El recuadro sobre una figura: el que se está arrastrando, el que queda elegido (mientras su menú esté abierto) y el recortado
/// (mientras su imagen siga en el portapapeles). No recibe el ratón
final class RecuadroMesa: NSView {
    var arrastre: NSRect? { didSet { needsDisplay = true } }
    var zonas: [NSRect] = [] { didSet { needsDisplay = true } }
    /// La marca elegida (0.11): su contorno, como en una pizarra; en un cuadro de texto, con el asa del ancho a la derecha
    var elegida: NSRect? { didSet { if elegida != oldValue { needsDisplay = true } } }
    var conAsa = false { didSet { if conAsa != oldValue { needsDisplay = true } } }
    /// La nota o el cuadro de texto que tiene el ratón encima (0.11): un contorno fino, para que se vea que es algo que se coge
    var sobre: NSRect? { didSet { if sobre != oldValue { needsDisplay = true } } }

    override var isFlipped: Bool { true }

    override func hitTest(_ punto: NSPoint) -> NSView? { nil }

    /// El asa del ancho de un cuadro de texto (en la vista), para saber si el ratón está encima
    static func asa(de r: NSRect) -> NSRect {
        NSRect(x: r.maxX + 3 - 5, y: r.midY - 7, width: 10, height: 14)
    }

    override func draw(_ sucio: NSRect) {
        if let s = sobre, s.width > 0, s != elegida {
            let contorno = NSBezierPath(roundedRect: s.insetBy(dx: -3, dy: -3), xRadius: 3, yRadius: 3)
            contorno.lineWidth = 1
            NSColor.controlAccentColor.withAlphaComponent(0.55).setStroke()
            contorno.stroke()
        }
        if let e = elegida, e.width > 0 {
            let r = e.insetBy(dx: -3, dy: -3)
            let contorno = NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3)
            contorno.lineWidth = 1.5
            NSColor.controlAccentColor.setStroke()
            contorno.stroke()
            if conAsa {
                let a = RecuadroMesa.asa(de: e)
                let p = NSBezierPath(roundedRect: a.insetBy(dx: 2, dy: 0), xRadius: 3, yRadius: 3)
                NSColor.white.setFill()
                p.fill()
                p.lineWidth = 1.5
                p.stroke()
            }
        }
        var todas = zonas
        if let a = arrastre { todas.append(a) }
        for z in todas where z.width > 0 && z.height > 0 {
            NSColor.controlAccentColor.withAlphaComponent(0.08).setFill()
            NSBezierPath(rect: z).fill()
            let borde = NSBezierPath(rect: z.insetBy(dx: 0.5, dy: 0.5))
            borde.setLineDash([4, 3], count: 2, phase: 0)
            borde.lineWidth = 1
            NSColor.controlAccentColor.setStroke()
            borde.stroke()
        }
    }
}

/// La tarjetita del recorte, abajo a la derecha (como la de Acrobat): la imagen y «Copiado al portapapeles». Con el visor de
/// Apple, se queda mientras la imagen siga en el portapapeles (MesaMac.mirarPortapapeles) o hasta que se cierre con la ×; con
/// el propio, desde la 0.54, 5 s, como la miniatura de ⇧⌘4, y más mientras tenga el puntero encima (lo cuenta `alRaton`)
final class TarjetaRecorte: TarjetaMesa {
    var alCerrar: (() -> Void)?
    /// 0.54: el puntero entra (true) o sale (false) de la tarjeta
    var alRaton: ((Bool) -> Void)?
    private var seguimiento: NSTrackingArea?
    private let imagen = NSImageView(frame: .zero)
    private let rotulo = NSTextField(labelWithString: "Copiado al portapapeles")
    private let cerrar = NSButton(frame: .zero)

    override init(frame: NSRect) {
        super.init(frame: frame)
        imagen.imageScaling = .scaleProportionallyUpOrDown
        imagen.wantsLayer = true
        imagen.layer?.borderWidth = 0.5
        imagen.layer?.borderColor = NSColor(white: 0.5, alpha: 0.3).cgColor
        rotulo.font = NSFont.systemFont(ofSize: 11.5)
        rotulo.textColor = .secondaryLabelColor
        cerrar.isBordered = false
        cerrar.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Cerrar")?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 10, weight: .semibold))
        if cerrar.image == nil { cerrar.title = "×" }
        cerrar.imagePosition = .imageOnly
        cerrar.contentTintColor = .secondaryLabelColor
        cerrar.toolTip = "Cerrar"
        cerrar.target = self
        cerrar.action = #selector(cerrarla(_:))
        addSubview(imagen)
        addSubview(rotulo)
        addSubview(cerrar)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    /// La imagen recortada; la tarjeta toma su tamaño (200 de ancho; la imagen, como mucho 130 de alto)
    func poner(_ i: NSImage) {
        imagen.image = i
        let ancho: CGFloat = 200
        let proporcion = i.size.width > 0 ? i.size.height / i.size.width : 0.6
        let alto = min(130, max(40, (ancho - 16) * proporcion))
        setFrameSize(NSSize(width: ancho, height: alto + 44))
        imagen.frame = NSRect(x: 8, y: 26, width: ancho - 16, height: alto)
        rotulo.frame = NSRect(x: 9, y: 6, width: ancho - 40, height: 16)
        cerrar.frame = NSRect(x: ancho - 26, y: 4, width: 20, height: 20)
    }

    @objc private func cerrarla(_ sender: Any?) { alCerrar?() }

    override func mouseDown(with evento: NSEvent) {}

    // 0.54: el área de seguimiento de toda la tarjeta, también con la app detrás (como la miniatura de ⇧⌘4)
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let s = seguimiento { removeTrackingArea(s) }
        let s = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(s)
        seguimiento = s
    }

    override func mouseEntered(with evento: NSEvent) { alRaton?(true) }
    override func mouseExited(with evento: NSEvent) { alRaton?(false) }
}

/// El registro de la Mesa (~/.tcee/mesa.log): qué documentos se abren y qué pasa con cada clic sobre ellos, para entender un fallo
/// que no se repite a voluntad (0.10: «solo se puede marcar en el primer documento»). Solo en este Mac; lo lee Claude por el puente
/// cuando el usuario lo pide. Se recorta solo: pasados 400 KB, se queda la mitad más reciente
enum RegistroMesa {
    private static let cola = DispatchQueue(label: "tcee.mesa.registro")
    private static let fichero = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee/mesa.log")
    private static let formato: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    static func anotar(_ texto: String) {
        let linea = "\(formato.string(from: Date())) \(texto)\n"
        cola.async {
            guard let datos = linea.data(using: .utf8) else { return }
            try? FileManager.default.createDirectory(at: fichero.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard let h = try? FileHandle(forWritingTo: fichero) else {
                try? datos.write(to: fichero)
                return
            }
            h.seekToEndOfFile()
            h.write(datos)
            let tam = h.offsetInFile
            try? h.close()
            if tam > 400_000, let todo = try? Data(contentsOf: fichero) { try? Data(todo.suffix(200_000)).write(to: fichero) }
        }
    }

    /// Un punto con un decimal
    static func p(_ x: NSPoint) -> String { String(format: "(%.1f,%.1f)", Double(x.x), Double(x.y)) }

    /// Espera a que esté escrito todo lo anotado (0.50.1: al salir de la app, que si no podría acabar antes que la cola)
    static func esperar() { cola.sync {} }
}

/// Si la app se cae (0.12): lo que dice Swift al caerse («Fatal error: …», que va a stderr) y la pila de llamadas quedan en
/// ~/.tcee/fallos.log, que Claude lee por el puente. El informe completo del Mac sigue en ~/Library/Logs/DiagnosticReports
enum Fallos {
    private static var fd: Int32 = -1
    private static let pila = UnsafeMutablePointer<UnsafeMutableRawPointer?>.allocate(capacity: 128)   // reservada antes: al caerse no
                                                                                                          // se puede pedir memoria
    static func vigilar() {
        let carpeta = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee", isDirectory: true)
        try? FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        let ruta = carpeta.appendingPathComponent("fallos.log").path
        if let a = try? FileManager.default.attributesOfItem(atPath: ruta), let t = a[.size] as? NSNumber, t.intValue > 200_000,
           let d = FileManager.default.contents(atPath: ruta) {
            try? Data(d.suffix(100_000)).write(to: URL(fileURLWithPath: ruta))
        }
        guard freopen(ruta, "a", stderr) != nil else { return }
        setvbuf(stderr, nil, _IONBF, 0)
        fd = fileno(stderr)
        _ = pila
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        fputs("\n--- TCEE \(version), abierta el \(Date()) ---\n", stderr)
        NSSetUncaughtExceptionHandler { e in
            fputs("*** Excepción sin atrapar: \(e.name.rawValue): \(e.reason ?? "")\n\(e.callStackSymbols.joined(separator: "\n"))\n", stderr)
        }
        // al caerse: solo lo que se puede hacer en ese momento (escribir en el fichero ya abierto y la pila), y luego, lo de siempre
        for senal in [SIGABRT, SIGILL, SIGSEGV, SIGBUS, SIGTRAP, SIGFPE] {
            signal(senal) { s in
                let aviso: StaticString = "\n*** TCEE se ha caído. Pila de llamadas:\n"
                _ = write(Fallos.fd, aviso.utf8Start, aviso.utf8CodeUnitCount)
                let n = backtrace(Fallos.pila, 128)
                backtrace_symbols_fd(Fallos.pila, n, Fallos.fd)
                signal(s, SIG_DFL)
                raise(s)
            }
        }
    }
}

/// Los enlaces del PDF que se pulsan (con Seleccionar): las webs y los ficheros se abren; los de teléfono, correo, mensajes… no
/// (0.12: abrían la app Teléfono o Mail). El registro dice si el enlace lo traía el PDF o lo puso el Mac (0.13)
extension MesaMac: PDFViewDelegate {
    func pdfViewWillClick(onLink sender: PDFView, with url: URL) {
        guard MesaMac.esquemaPermitido(url) else {
            RegistroMesa.anotar("enlace no seguido: \(url.scheme ?? "?"): " + (enlaceDelFichero(url) ? "(lo trae el PDF)" : "(no estaba en el PDF: detectores de datos)"))
            return
        }
        NSWorkspace.shared.open(url)
    }
}

/// El PDF: no se queda con el teclado (lo tiene la página, que reparte los atajos de toda la app) y lo que se suelta encima va a la
/// Mesa, que lo abre en otra pestaña (0.8.1: PDFKit registra sus vistas de dentro para lo que se arrastra y se lo quedaba)
final class PDFMesa: PDFView {
    var alSoltar: (([URL]) -> Void)?
    private var ultimaLimpieza = Date.distantPast

    override var acceptsFirstResponder: Bool { false }

    /// Quita lo que PDFKit registra en sus vistas de dentro (las páginas se crean al desplazarse: se repite, como mucho cada 0,3 s)
    func soloLaMesaRecibe(forzar: Bool = false) {
        guard forzar || Date().timeIntervalSince(ultimaLimpieza) > 0.3 else { return }
        ultimaLimpieza = Date()
        func quitar(_ v: NSView) { for s in v.subviews { s.unregisterDraggedTypes(); quitar(s) } }
        quitar(self)
        registerForDraggedTypes([.fileURL])
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        VistaMesa.ficheros(sender).isEmpty ? [] : .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        VistaMesa.ficheros(sender).isEmpty ? [] : .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let u = VistaMesa.ficheros(sender)
        guard !u.isEmpty else { return false }
        alSoltar?(u)
        return true
    }
}

/// La vista de la Mesa: el PDF, con la paleta, el menú de lo seleccionado, los recuadros y la tarjeta del recorte encima, y, si el
/// panel lateral las enseña, las miniaturas en su sitio (0.11: el panel es de la página; las miniaturas caen justo en él). Sin
/// documento es transparente (se ve la página de debajo) pero sigue recibiendo los ficheros que se sueltan.
final class VistaMesa: NSView {
    let pdf = PDFMesa()
    let miniaturas = PDFThumbnailView()
    let recuadro = RecuadroMesa(frame: .zero)
    let paleta = PaletaMesa(frame: .zero)
    let menuMarca = MenuMesa(frame: .zero)
    let tarjeta = TarjetaRecorte(frame: .zero)
    /// Dónde van, dentro de la vista, el PDF y las miniaturas (nil: sin miniaturas; el PDF ocupa toda la vista)
    var zonaMiniaturas: NSRect? { didSet { if zonaMiniaturas != oldValue { needsLayout = true } } }
    var zonaPDF: NSRect { zonaMiniaturas == nil ? bounds : NSRect(x: max(0, zonaMiniaturasFin), y: 0, width: max(0, bounds.width - zonaMiniaturasFin), height: bounds.height) }
    private var zonaMiniaturasFin: CGFloat { zonaMiniaturas.map { $0.maxX + 1 } ?? 0 }
    var hayDocumento = false { didSet { needsLayout = true } }
    var alSoltar: (([URL]) -> Void)? { didSet { pdf.alSoltar = alSoltar } }
    var alColocar: (() -> Void)?   // tras cada cambio de tamaño: el menú vuelve junto a lo seleccionado

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        // el gris de --realce de la app (claro #F0F0ED, oscuro #242427): la página del PDF sigue blanca
        let fondo = NSColor(name: nil) { apariencia in
            apariencia.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(srgbRed: 0.141, green: 0.141, blue: 0.153, alpha: 1)
                : NSColor(srgbRed: 0.941, green: 0.941, blue: 0.929, alpha: 1)
        }
        pdf.displayMode = .singlePageContinuous
        pdf.displayDirection = .vertical
        pdf.displaysPageBreaks = true
        pdf.autoScales = true
        pdf.backgroundColor = fondo
        miniaturas.pdfView = pdf
        // una por fila, de arriba abajo, sobre el blanco del panel, como sus otras vistas (0.12, el usuario: «solo una por fila,
        // como un continuo scroll»; «debería tener fondo blanco, como las otras»)
        miniaturas.thumbnailSize = NSSize(width: 150, height: 196)
        miniaturas.maximumNumberOfColumns = 1
        miniaturas.backgroundColor = EstiloMesa.papel
        miniaturas.allowsDragging = false
        pdf.acceptsDraggedFiles = false
        // sin los detectores de datos del Mac (teléfonos, correos…): la propiedad está en desuso desde macOS 15, así que solo se toca si
        // existe. Desde la 0.13 la selección vuelve a ser de PDFKit y este interruptor es lo que los aparta: el registro dice si lo hay,
        // qué vale después y en qué macOS (el experimento de la 0.13: ¿basta el interruptor?)
        let versionMac = ProcessInfo.processInfo.operatingSystemVersionString
        if pdf.responds(to: NSSelectorFromString("setEnableDataDetectors:")) {
            pdf.setValue(false, forKey: "enableDataDetectors")
            let valor = pdf.responds(to: NSSelectorFromString("enableDataDetectors"))
                ? ((pdf.value(forKey: "enableDataDetectors") as? NSNumber)?.boolValue == true ? "encendidos" : "apagados") : "sin lectura"
            RegistroMesa.anotar("detectores de datos: interruptor puesto, quedan \(valor) (macOS \(versionMac))")
        } else {
            RegistroMesa.anotar("detectores de datos: este macOS no tiene el interruptor (macOS \(versionMac))")
        }
        // 0.31: si malloc arrancó con MallocSpaceEfficient=1, que Info.plist pone con LSEnvironment (VISOR.md §9)
        RegistroMesa.anotar(Medidas.lineaMalloc(ProcessInfo.processInfo.environment))
        menuMarca.isHidden = true
        tarjeta.isHidden = true
        addSubview(miniaturas)
        addSubview(pdf)
        addSubview(recuadro)
        addSubview(paleta)
        addSubview(menuMarca)
        addSubview(tarjeta)
        paleta.alMover = { [weak self] in
            self?.guardarSitioPaleta()
            self?.colocarTarjeta()
        }
        paleta.limites = { [weak self] in self?.zonaPDF ?? .zero }
        registerForDraggedTypes([.fileURL])
    }

    /// Lo que se suelta encima del PDF o de las miniaturas llega a la Mesa (ver PDFMesa.soloLaMesaRecibe)
    func limpiarArrastres(forzar: Bool = false) {
        pdf.soloLaMesaRecibe(forzar: forzar)
        func quitar(_ v: NSView) { v.unregisterDraggedTypes(); for s in v.subviews { quitar(s) } }
        quitar(miniaturas)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no se usa") }

    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        let m = hayDocumento ? zonaMiniaturas : nil
        miniaturas.isHidden = m == nil
        pdf.isHidden = !hayDocumento
        miniaturas.frame = m ?? .zero
        pdf.frame = zonaPDF
        recuadro.frame = bounds
        paleta.isHidden = !hayDocumento
        if !hayDocumento { menuMarca.isHidden = true }
        colocarPaleta()
        colocarTarjeta()
        limpiarArrastres()
        alColocar?()
    }

    /// La tarjeta del recorte, abajo a la derecha del documento (como la de Acrobat); sin documento no se ve
    func colocarTarjeta() {
        let caja = zonaPDF
        let tam = tarjeta.frame.size
        var o = NSPoint(x: max(caja.minX + 4, caja.maxX - tam.width - 22), y: max(4, caja.maxY - tam.height - 18))
        // si la paleta está ahí (el usuario la puede dejar abajo), a su izquierda o, si no cabe, encima de ella (vídeo del 8/12/2026)
        let p = paleta.frame
        if !paleta.isHidden && NSRect(origin: o, size: tam).insetBy(dx: -8, dy: -8).intersects(p) {
            if p.minX - tam.width - 12 >= caja.minX + 4 {
                o.x = p.minX - tam.width - 12
            } else if p.minY - tam.height - 12 >= 4 {
                o.y = p.minY - tam.height - 12
            }
        }
        tarjeta.setFrameOrigin(o)
        if !hayDocumento {
            tarjeta.isHidden = true
        } else if conRecorte && tarjeta.visible && tarjeta.isHidden {
            tarjeta.isHidden = false   // al volver a un documento con el recorte aún en el portapapeles
        }
    }
    /// Con un recorte en el portapapeles, la tarjeta sale (deslizándose) y se queda; luego se desvanece
    var conRecorte = false {
        didSet {
            colocarTarjeta()
            if conRecorte && hayDocumento && !oldValue { tarjeta.aparecer(desde: 10) }
            if !conRecorte && oldValue { tarjeta.desaparecer() }
        }
    }

    /// La paleta, donde la dejó el usuario (a tantos puntos del borde derecho y de arriba del documento) o, la primera vez, arriba a
    /// la derecha; siempre dentro del documento
    private func colocarPaleta() {
        let ajustes = UserDefaults.standard
        let derecha = CGFloat((ajustes.object(forKey: "TCEE.mesa.paleta.derecha") as? NSNumber)?.doubleValue ?? 24)
        let arriba = CGFloat((ajustes.object(forKey: "TCEE.mesa.paleta.arriba") as? NSNumber)?.doubleValue ?? 14)
        let caja = zonaPDF
        let tam = paleta.frame.size
        var o = NSPoint(x: caja.maxX - tam.width - derecha, y: arriba)
        o.x = min(max(caja.minX + 4, o.x), max(caja.minX + 4, caja.maxX - tam.width - 4))
        o.y = min(max(4, o.y), max(4, bounds.height - tam.height - 4))
        paleta.setFrameOrigin(o)
    }

    private func guardarSitioPaleta() {
        UserDefaults.standard.set(Double(zonaPDF.maxX - paleta.frame.maxX), forKey: "TCEE.mesa.paleta.derecha")
        UserDefaults.standard.set(Double(paleta.frame.minY), forKey: "TCEE.mesa.paleta.arriba")
    }

    /// Los ficheros que trae lo que se arrastra (solo ficheros del Mac)
    static func ficheros(_ info: NSDraggingInfo) -> [URL] {
        let opciones: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        return (info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: opciones) as? [URL]) ?? []
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        VistaMesa.ficheros(sender).isEmpty ? [] : .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let u = VistaMesa.ficheros(sender)
        guard !u.isEmpty else { return false }
        alSoltar?(u)
        return true
    }
}

/// Medidas del visor de Apple (0.15, VISOR.md §9). Con ~/.tcee/medir-visor, las páginas de los documentos que se abren son de
/// esta clase (DelegadoMedidas) y apuntan lo que tarda PDFKit en dibujar cada trozo, desde el hilo en que dibuje. Sin ese
/// fichero, PDFKit usa PDFPage, como siempre.
final class PaginaMedida: PDFPage {
    override func draw(with box: PDFDisplayBox, to context: CGContext) {
        let inicio = Medidas.ahora()
        super.draw(with: box, to: context)
        let fin = Medidas.ahora()
        let m = context.ctm
        let escala = (Double(m.a) * Double(m.a) + Double(m.b) * Double(m.b)).squareRoot()
        if let linea = MesaMac.dibujos.anotar(ms: fin - inicio, escala: escala, fin: fin) { RegistroMesa.anotar(linea) }
    }
}

final class DelegadoMedidas: NSObject, PDFDocumentDelegate {
    func classForPage() -> AnyClass { return PaginaMedida.self }
}

final class MesaMac: NSObject {
    let vista = VistaMesa(frame: .zero)
    weak var web: WKWebView?
    weak var contenedor: NSView?
    private var docs: [Int: PDFDocument] = [:]
    private var paginaDe: [Int: Int] = [:]          // la página en la que se dejó cada documento (al cambiar de pestaña)
    private var activo: Int?
    private var contador = 0
    private var hallados: [PDFSelection] = []
    private var hallado = -1
    private var monitor: Any?
    private var debajo = false                      // con algo de la página encima (Ajustes, ⌃Tab): la vista va por debajo
    private weak var clipVigilado: NSClipView?
    // las marcas (0.9)
    private var anotaciones: [Int: [String: [PDFAnnotation]]] = [:]   // documento → marca → sus anotaciones (leídas o puestas)
    private var senales: [Int: [String: SenalComentario]] = [:]        // documento → marca → la señal de su comentario
    private var marcaDe: [ObjectIdentifier: String] = [:]              // anotación → su marca (para saber qué marca se pulsa)
    private var herramientaActiva = "seleccionar"                       // la de la paleta, tal como la dice la página
    private var gesto = Gesto.ninguno
    private var anclaMenu: (pagina: Int, zona: NSRect)?                 // junto a qué va el menú (página desde 1, espacio de la página)
    private var zonaElegida: (pagina: Int, zona: NSRect)?               // el recuadro de lo seleccionado, mientras siga elegido (0.10)
    private var recorte: (doc: Int, pagina: Int, zona: NSRect)?         // lo recortado, mientras siga en el portapapeles (0.10)
    private var cambioRecorte = -1                                       // el changeCount del portapapeles al recortar
    private var relojRecorte: Timer?
    private var elegida: String?                                         // la marca pulsada: su contorno (0.11)
    /// Una nota o un cuadro de texto que se está arrastrando (o, con ancho, cuyo ancho se está cambiando), como en una pizarra (0.11)
    private var arrastre: (id: String, anotacion: PDFAnnotation, inicio: NSPoint, original: NSRect, movido: Bool, ancho: Bool, doble: Bool)?
    private var textoDePagina: [ObjectIdentifier: NSString] = [:]       // para el cursor: el texto de cada página, leído una vez
    // Medidas del visor de Apple, el listón del visor propio (0.15, VISOR.md §9): rachas de desplazamiento, selección y, con
    // ~/.tcee/medir-visor, el tiempo de cada dibujo de PDFKit (PaginaMedida). Solo apuntan en el registro; no cambian nada.
    private var sesion: SesionDesplazamiento?
    private let vigia = VigiaAtascos()     // 0.25: los atascos del hilo principal mientras dura la racha (VISOR.md §9)
    private var finSesion: DispatchWorkItem?
    private var medidaSeleccion: MedidaSeleccion?
    static let dibujos = AcumuladorDibujos()
    static let delegadoMedidas = DelegadoMedidas()

    /// Lo que se está haciendo con el ratón sobre el documento
    private enum Gesto {
        case ninguno
        case texto                   // seleccionar texto: lo hace PDFKit
        case recuadro(NSPoint)       // un recuadro (Recortar, sobre una figura o con ⌥), desde ese punto de la vista
        case escribir(NSPoint)       // un clic con la herramienta Texto
        case nota(NSPoint)           // un clic con la herramienta Comentario, fuera del texto
        case mover                   // un cuadro de texto o una nota: se pulsa, se arrastra o se ensancha (ver arrastre)
    }

    /// La letra de los cuadros de texto: Helvetica, la misma que escribe mesa_guardar.py («helv»)
    static func letraTexto(_ tam: CGFloat) -> NSFont {
        NSFont(name: "Helvetica", size: tam) ?? NSFont.systemFont(ofSize: tam)
    }
    static let tamTexto: CGFloat = 12

    override init() {
        super.init()
        vista.isHidden = true
        vista.alSoltar = { [weak self] urls in self?.avisar(["tipo": "soltar", "rutas": urls.map { $0.path }]) }
        vista.paleta.alPulsar = { [weak self] id in self?.avisar(["tipo": "herramienta", "boton": id]) }
        vista.paleta.alResaltador = { [weak self] modo, color in
            self?.avisar(["tipo": "herramienta", "boton": "resaltador", "modo": modo, "color": color])
        }
        vista.menuMarca.alPulsar = { [weak self] id in self?.avisar(["tipo": "menu", "accion": id]) }
        vista.menuMarca.alResaltador = { [weak self] modo, color in
            self?.avisar(["tipo": "menu", "accion": "resaltador", "modo": modo, "color": color])
        }
        vista.tarjeta.alCerrar = { [weak self] in self?.olvidarRecorte() }
        vista.pdf.delegate = self   // los enlaces: solo webs y ficheros (pdfViewWillClick)
        vista.alColocar = { [weak self] in
            self?.colocarMenu()
            self?.pintarZonas()
        }
        NotificationCenter.default.addObserver(self, selector: #selector(paginaCambiada(_:)),
                                               name: .PDFViewPageChanged, object: vista.pdf)
        NotificationCenter.default.addObserver(self, selector: #selector(seleccionCambiada(_:)),
                                               name: .PDFViewSelectionChanged, object: vista.pdf)
    }

    /// Encima de la página, en la misma vista que la contiene; sigue su tamaño mientras la página no mande otro marco
    func colocar(en contenedor: NSView, web: WKWebView, ventana: NSWindow) {
        self.contenedor = contenedor
        self.web = web
        vista.autoresizingMask = [.width, .height]
        contenedor.addSubview(vista, positioned: .above, relativeTo: web)
        // el ratón sobre el documento: recuadros, la herramienta Texto y lo que se selecciona o se pulsa (ver raton)
        ventana.acceptsMouseMovedEvents = true   // para el cursor sobre el documento (0.11)
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .mouseMoved, .cursorUpdate]) { [weak self] evento in
            guard let self = self else { return evento }
            return self.raton(evento, ventana: ventana)
        }
    }

    /// La página se ha vuelto a cargar (⌘R): fuera los documentos de antes y la vista, oculta hasta que la Mesa diga dónde va
    func reiniciar() -> [String: Any] {
        docs = [:]
        paginaDe = [:]
        activo = nil
        anotaciones = [:]
        senales = [:]
        marcaDe = [:]
        herramientaActiva = "seleccionar"
        gesto = .ninguno
        ocultarMenu()
        zonaElegida = nil
        elegida = nil
        arrastre = nil
        textoDePagina = [:]
        enlacesDelFichero = [:]
        paginasRevisadas = []
        revision?.cancel()
        olvidarRecorte()
        vista.recuadro.arrastre = nil
        vista.paleta.marcar(herramienta: "seleccionar", modo: "resaltar", color: "amarillo")
        limpiarBusqueda()
        vista.pdf.document = nil
        vista.hayDocumento = false
        vista.isHidden = true
        return ["ok": true]
    }

    private func sinDocumento() -> [String: Any] {
        ["ok": false, "codigo": "sin-documento", "error": "No hay ningún documento a la vista."]
    }

    /// {x, y, ancho, alto} del hueco en la página (de arriba a la izquierda), visible (hay documento), activa (la Mesa a la vista),
    /// debajo (algo de la página encima, como Ajustes o ⌃Tab: la vista pasa por debajo de la página, que deja el hueco transparente,
    /// y el documento se sigue viendo detrás; 0.8.1) y miniaturas
    func marco(_ c: [String: Any]) -> [String: Any] {
        func num(_ k: String, _ d: [String: Any]) -> CGFloat { CGFloat((d[k] as? NSNumber)?.doubleValue ?? 0) }
        let activa = (c["activa"] as? Bool) ?? false
        // lado (0.11): las miniaturas del panel lateral, a la izquierda del hueco; la vista abarca los dos
        let hueco = NSRect(x: num("x", c), y: num("y", c), width: num("ancho", c), height: num("alto", c))
        var lado: NSRect?
        if let l = c["lado"] as? [String: Any], num("ancho", l) > 1, num("alto", l) > 1 {
            lado = NSRect(x: num("x", l), y: num("y", l), width: num("ancho", l), height: num("alto", l))
        }
        let todo = lado.map { hueco.union($0) } ?? hueco
        if let alto = contenedor?.bounds.height {
            vista.frame = NSRect(x: todo.minX, y: alto - todo.maxY, width: todo.width, height: todo.height)
        }
        vista.zonaMiniaturas = lado.map { NSRect(x: $0.minX - todo.minX, y: $0.minY - todo.minY, width: $0.width, height: $0.height) }
        let habia = (vista.hayDocumento, vista.isHidden, debajo)
        vista.hayDocumento = ((c["visible"] as? Bool) ?? false) && vista.pdf.document != nil
        let abajo = (c["debajo"] as? Bool) ?? false
        if habia != (vista.hayDocumento, !activa, abajo) {
            RegistroMesa.anotar("marco activa=\(activa) visible=\(vista.hayDocumento) debajo=\(abajo) doc=\(activo ?? 0)")
        }
        if abajo != debajo, let contenedor = contenedor, let web = web {
            debajo = abajo
            contenedor.addSubview(vista, positioned: abajo ? .below : .above, relativeTo: web)
        }
        vista.isHidden = !activa
        return ["ok": true]
    }

    /// Abre un PDF: {ruta} (absoluta: elegido o soltado) o {datos} (dentro de la carpeta TCEE). Lo lee fuera del hilo principal
    /// (si está solo en iCloud, el Mac lo baja primero) y lo pone a la vista. Contesta {doc, ruta, titulo, paginas, indice, marcas}:
    /// marcas, las anotaciones que ya tiene el PDF (ver marcasLeidas)
    func abrir(_ c: [String: Any], raiz: URL, listo: @escaping ([String: Any]) -> Void) {
        var url: URL?
        if let rel = c["datos"] as? String, !rel.isEmpty {
            let base = raiz.standardizedFileURL.resolvingSymlinksInPath()
            let u = base.appendingPathComponent(rel).standardizedFileURL.resolvingSymlinksInPath()
            if u.path.hasPrefix(base.path + "/") { url = u }
        } else if let ruta = c["ruta"] as? String, ruta.hasPrefix("/") {
            url = URL(fileURLWithPath: ruta).standardizedFileURL
        }
        guard let fichero = url, fichero.pathExtension.lowercased() == "pdf" else {
            listo(["ok": false, "codigo": "ruta", "error": "La Mesa abre PDF, y esto no lo es o no está donde debe."])
            return
        }
        let t0 = Medidas.ahora()                // medidas (0.15): cargar, preparar, mostrar y primera vista
        let midiendo = MesaMac.modoMedida()
        DispatchQueue.global(qos: .userInitiated).async {
            let documento = PDFDocument(url: fichero)
            if midiendo { documento?.delegate = MesaMac.delegadoMedidas }   // antes de tocar ninguna página: PaginaMedida
            let t1 = Medidas.ahora()
            let leidas = documento.map { MesaMac.marcasLeidas($0) }
            let conTexto = documento.map { MesaMac.tieneTexto($0) } ?? false
            let enlaces = documento.map { MesaMac.enlacesNoSeguidos($0) } ?? []
            if let d = documento { MesaMac.anularAvisosPendientes(d) }
            let t2 = Medidas.ahora()
            DispatchQueue.main.async {
                guard let documento = documento else {
                    listo(["ok": false, "codigo": "pdf",
                           "error": "No he podido abrir «\(fichero.lastPathComponent)»: no existe o no es un PDF válido."])
                    return
                }
                self.contador += 1
                let n = self.contador
                self.docs[n] = documento
                self.enlacesDelFichero[n] = enlaces
                var marcas: [[String: Any]] = []
                if let l = leidas {
                    marcas = l.lista
                    self.anotaciones[n] = l.anotaciones
                    for (id, xs) in l.anotaciones { for a in xs { self.marcaDe[ObjectIdentifier(a)] = id } }
                    for m in l.lista {
                        guard let id = m["id"] as? String, let tipo = m["tipo"] as? String, tipo != "texto", tipo != "nota" else { continue }
                        self.ponerSenal(n, id, m["color"] as? String ?? "", m["comentario"] as? String ?? "")
                    }
                }
                RegistroMesa.anotar("abrir doc=\(n) páginas=\(documento.pageCount) texto=\(conTexto ? "sí" : "no") marcas=\(marcas.count) «\(fichero.lastPathComponent)»")
                if midiendo { MesaMac.dibujos.esperarPrimero(doc: n, desde: t0) }
                _ = self.mostrar(n)
                let t3 = Medidas.ahora()
                listo(["ok": true, "doc": n, "ruta": fichero.path,
                       "titulo": fichero.deletingPathExtension().lastPathComponent, "conTexto": conTexto,
                       "paginas": documento.pageCount, "indice": MesaMac.indice(documento), "marcas": marcas])
                // la vuelta siguiente del bucle principal llega después de la primera pasada de dibujo de la vista
                DispatchQueue.main.async {
                    let t4 = Medidas.ahora()
                    let bytes = (try? fichero.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
                    let tamano = String(format: "%.1f MB", Double(bytes) / 1_048_576)
                    let tiempos = "cargar \(Medidas.ms(t1 - t0)), preparar \(Medidas.ms(t2 - t1)), mostrar \(Medidas.ms(t3 - t2)), primera vista \(Medidas.ms(t4 - t0))"
                    RegistroMesa.anotar("medida abrir doc=\(n) páginas=\(documento.pageCount) \(tamano): \(tiempos); memoria \(MesaMac.memoriaTexto())\(midiendo ? " (modo de medida)" : "")")
                    self.probarPDFium(n, fichero, documento)
                }
            }
        }
    }

    /// PDFKit, al leer las anotaciones de una página, deja apuntado en el hilo que las lee un aviso de «anotaciones cambiadas» para
    /// un momento después. Leídas fuera del hilo principal, ese aviso se quedaba esperando en un hilo de GCD y saltaba la próxima vez
    /// que algo hiciera girar su bucle (git, al esperar a que acabara): las miniaturas se ponían al día fuera del hilo principal y la
    /// app se cerraba (8/12/2026, 17:06: informe del Mac, AppKit «_AssertAutoLayoutOnAllowedThreadsOnly»). Se anulan en el mismo hilo
    static func anularAvisosPendientes(_ d: PDFDocument) {
        for i in 0..<d.pageCount {
            if let p = d.page(at: i) { NSObject.cancelPreviousPerformRequests(withTarget: p) }
        }
        NSObject.cancelPreviousPerformRequests(withTarget: d)
    }

    /// ¿Tiene texto el PDF? Mira sus primeras páginas: uno escaneado (fotos de las páginas, sin el texto reconocido) no tiene, y en
    /// él no hay texto que seleccionar
    static func tieneTexto(_ d: PDFDocument) -> Bool {
        guard d.pageCount > 0 else { return true }
        for i in 0..<min(d.pageCount, 6) {
            if let s = d.page(at: i)?.string, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
        }
        return false
    }

    /// El índice del PDF (sus marcadores): [{titulo, nivel, pagina}], página desde 1
    static func indice(_ documento: PDFDocument) -> [[String: Any]] {
        var lista: [[String: Any]] = []
        func recorrer(_ nodo: PDFOutline, _ nivel: Int) {
            for k in 0..<nodo.numberOfChildren {
                guard lista.count < 3000, let hijo = nodo.child(at: k) else { continue }
                var e: [String: Any] = ["titulo": hijo.label ?? "", "nivel": nivel]
                let destino = hijo.destination ?? (hijo.action as? PDFActionGoTo)?.destination
                if let pagina = destino?.page { e["pagina"] = documento.index(for: pagina) + 1 }
                lista.append(e)
                recorrer(hijo, nivel + 1)
            }
        }
        if let raizIndice = documento.outlineRoot { recorrer(raizIndice, 0) }
        return lista
    }

    /// Pone a la vista un documento abierto (al cambiar de pestaña), en la página en la que se dejó. 0: una pestaña vacía (nada)
    func mostrar(_ n: Int) -> [String: Any] {
        if let a = activo, let d = docs[a], let p = vista.pdf.currentPage { paginaDe[a] = d.index(for: p) }
        ocultarMenu()
        gesto = .ninguno
        zonaElegida = nil
        elegida = nil
        arrastre = nil
        textoDePagina = [:]
        defer { pintarZonas() }
        if n == 0 {
            limpiarBusqueda()
            activo = nil
            vista.pdf.document = nil
            vista.hayDocumento = false
            return ["ok": true, "pagina": 0, "paginas": 0]
        }
        guard let documento = docs[n] else {
            return ["ok": false, "codigo": "doc", "error": "Ese documento ya no está abierto."]
        }
        limpiarBusqueda()
        activo = n
        vista.pdf.document = documento
        if let k = paginaDe[n], let p = documento.page(at: k) { vista.pdf.go(to: p) }
        vista.hayDocumento = !vista.isHidden
        vigilarDesplazamiento()
        vista.limpiarArrastres(forzar: true)
        let pagina = vista.pdf.currentPage.map { documento.index(for: $0) + 1 } ?? 1
        RegistroMesa.anotar("mostrar doc=\(n) oculta=\(vista.isHidden) debajo=\(debajo)")
        revisarDetectores()
        return ["ok": true, "pagina": pagina, "paginas": documento.pageCount]
    }

    /// Al desplazarse, PDFKit crea las vistas de las páginas: que tampoco se queden con lo que se suelta encima
    private func vigilarDesplazamiento() {
        guard let clip = vista.pdf.documentView?.enclosingScrollView?.contentView, clip !== clipVigilado else { return }
        if let viejo = clipVigilado {
            NotificationCenter.default.removeObserver(self, name: NSView.boundsDidChangeNotification, object: viejo)
        }
        clipVigilado = clip
        clip.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(desplazado(_:)),
                                               name: NSView.boundsDidChangeNotification, object: clip)
    }

    /// Al desplazarse o cambiar el zoom: lo de los arrastres y el menú, que sigue a lo seleccionado
    @objc private func desplazado(_ aviso: Notification) {
        anotarDesplazamiento()
        vista.limpiarArrastres()
        colocarMenu()
        pintarZonas()
    }

    /// Medida (0.15): una racha de desplazamiento o de zoom; a los 600 ms sin cambios, su línea en el registro
    private func anotarDesplazamiento() {
        guard let n = activo, let d = docs[n] else { return }
        let t = Medidas.ahora()
        let pagina = vista.pdf.currentPage.map { d.index(for: $0) + 1 } ?? 0
        if sesion == nil {
            sesion = SesionDesplazamiento(ms: t, pagina: pagina)
            vigia.empezar(ahora: t)
        } else {
            sesion?.anotar(ms: t, pagina: pagina)
        }
        finSesion?.cancel()
        let fin = DispatchWorkItem { [weak self] in self?.cerrarSesion(doc: n) }
        finSesion = fin
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(Int(SesionDesplazamiento.fin)), execute: fin)
    }

    private func cerrarSesion(doc n: Int) {
        vigia.parar()
        guard let s = sesion else { return }
        sesion = nil
        finSesion = nil
        var linea = "medida desplazar doc=\(n): \(s.resumen); \(vigia.resumen)"
        if MesaMac.modoMedida() { linea += "; dibujos \(Medidas.resumen(MesaMac.dibujos.vaciar().vista))" }
        RegistroMesa.anotar(linea)
    }

    /// Medida (0.15): lo que tarda PDFKit en poner al día la selección después de cada evento de arrastre
    @objc private func seleccionCambiada(_ aviso: Notification) {
        guard let t = medidaSeleccion?.ultimoEvento else { return }
        medidaSeleccion?.procesado.append(Medidas.ahora() - t)
        medidaSeleccion?.ultimoEvento = nil
    }

    /// Puerta 0 del visor propio (0.16, VISOR.md §10): con el PDF ya abierto y a la vista, el motor de PDFium lo abre también por su
    /// cuenta en su cola, lee las letras de la página 1 (desde la 0.17: con las generadas por PDFium y los guiones aparte), la dibuja
    /// a ×2 y lo apunta en el registro al lado de lo que dice PDFKit (páginas, tamaño visto, giro, letras). Después lo cierra. No
    /// cambia nada de lo que se ve. La imagen de esa página queda en ~/.tcee/pdfium/ultima-pagina-1.png (se sobrescribe con cada
    /// documento), para mirarla por el puente. Solo los PDF que son un fichero (no los de {datos} sin ruta).
    private func probarPDFium(_ n: Int, _ fichero: URL, _ documento: PDFDocument) {
        let version = Bundle.main.object(forInfoDictionaryKey: "TCEEPDFium") as? String ?? "?"
        guard MotorPDFium.disponible else {
            RegistroMesa.anotar("pdfium doc=\(n): la app se fabricó sin PDFium (\(version))")
            return
        }
        let paginasKit = documento.pageCount
        let indiceKit = MesaMac.indice(documento).count
        var tamanoKit = CGSize.zero
        var giroKit = 0
        var letrasKit = 0
        if let p = documento.page(at: 0) {
            let caja = p.bounds(for: .cropBox)
            giroKit = p.rotation
            tamanoKit = giroKit % 180 == 0 ? caja.size : CGSize(width: caja.height, height: caja.width)
            letrasKit = p.numberOfCharacters
        }
        let destino = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee/pdfium/ultima-pagina-1.png")
        MotorPDFium.compartido.abrir(fichero) { abierto in
            var linea = "pdfium doc=\(n): PDFium \(version); "
            switch abierto {
            case .failure(let fallo):
                linea += "\(fallo)"
            case .success(let doc):
                let medida = { (s: CGSize) -> String in String(format: "%.1f × %.1f", Double(s.width), Double(s.height)) }
                linea += "páginas \(doc.paginas) (PDFKit \(paginasKit)); página 1: "
                let t0 = Medidas.ahora()
                let texto = doc.texto(pagina: 1)
                let msTexto = Medidas.ahora() - t0
                switch doc.dibujar(pagina: 1, escala: 2, conImagen: true) {
                case .failure(let fallo):
                    linea += "\(fallo)"
                case .success(let p):
                    linea += "\(medida(p.tamano)) pt, giro \(p.giro)°, "
                    switch texto {
                    case .success(let t):
                        linea += "letras \(t.letras.count), de ellas \(t.generadas) generadas y \(t.guiones) guiones, leídas en \(Medidas.ms(msTexto))"
                    case .failure(let fallo):
                        linea += "letras \(p.letras) (\(fallo))"
                    }
                    linea += " (PDFKit \(medida(tamanoKit)) pt, \(giroKit)°, \(letrasKit) letras); dibujada a ×\(String(format: "%.2f", p.escala))"
                    linea += " (\(p.ancho)×\(p.alto) px) en \(Medidas.ms(p.msDibujo)); tinta \(String(format: "%.1f", p.tinta * 100)) %"
                    switch doc.indice() {
                    case .success(let entradas): linea += "; índice \(entradas.count) entradas (PDFKit \(indiceKit))"
                    case .failure(let fallo): linea += "; índice: \(fallo)"
                    }
                    if case .success(let enlaces) = doc.enlaces(pagina: 1) {
                        linea += "; enlaces en la página 1: \(enlaces.count), se siguen \(enlaces.filter { $0.seSigue }.count)"
                    }
                    if let img = p.imagen {
                        try? FileManager.default.createDirectory(at: destino.deletingLastPathComponent(), withIntermediateDirectories: true)
                        if let salida = CGImageDestinationCreateWithURL(destino as CFURL, "public.png" as CFString, 1, nil) {
                            CGImageDestinationAddImage(salida, img, nil)
                            if CGImageDestinationFinalize(salida) { linea += "; imagen en ~/.tcee/pdfium/\(destino.lastPathComponent)" }
                        }
                    }
                }
                doc.cerrar()
            }
            DispatchQueue.main.async { RegistroMesa.anotar(linea) }
        }
    }

    /// Modo de medida (0.15): mientras exista ~/.tcee/medir-visor (lo pone y lo aparta Claude por el puente)
    static func modoMedida() -> Bool {
        let f = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee/medir-visor")
        return FileManager.default.fileExists(atPath: f.path)
    }

    static func memoriaTexto() -> String {
        guard let mb = Medidas.memoriaMB() else { return "?" }
        return String(format: "%.0f MB", mb)
    }

    func cerrar(_ n: Int) -> [String: Any] {
        for (_, xs) in anotaciones[n] ?? [:] { for a in xs { marcaDe[ObjectIdentifier(a)] = nil } }
        for (_, s) in senales[n] ?? [:] { marcaDe[ObjectIdentifier(s)] = nil }
        anotaciones[n] = nil
        senales[n] = nil
        docs[n] = nil
        paginaDe[n] = nil
        enlacesDelFichero[n] = nil
        if recorte?.doc == n { recorte = nil }   // la tarjeta sigue mientras la imagen siga en el portapapeles
        RegistroMesa.anotar("cerrar doc=\(n)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {   // medida (0.15): lo que queda de memoria al soltar el documento
            var linea = "medida cerrar doc=\(n): memoria \(MesaMac.memoriaTexto()) un segundo después"
            if MesaMac.modoMedida() {
                let d = MesaMac.dibujos.vaciar()
                linea += "; dibujos \(Medidas.resumen(d.vista)); miniaturas \(Medidas.resumen(d.miniaturas))"
            }
            RegistroMesa.anotar(linea)
        }
        if activo == n {
            activo = nil
            ocultarMenu()
            zonaElegida = nil
            limpiarBusqueda()
            vista.pdf.document = nil
            vista.hayDocumento = false
        }
        pintarZonas()
        return ["ok": true]
    }

    /// {pagina} y, si se quiere llegar a un sitio de la página (una marca), {x, y, ancho, alto} en el espacio de la página
    func ir(_ c: [String: Any]) -> [String: Any] {
        guard let documento = vista.pdf.document, documento.pageCount > 0 else { return sinDocumento() }
        let n = (c["pagina"] as? NSNumber)?.intValue ?? 1
        guard let p = documento.page(at: max(0, min(documento.pageCount - 1, n - 1))) else { return ["ok": true] }
        if let z = MesaMac.zona(c), z.zona.width > 0 || z.zona.height > 0 {
            vista.pdf.go(to: z.zona.insetBy(dx: -20, dy: -60), on: p)
            // dónde ha quedado a la vista y el zoom (para escribir en un cuadro de texto elegido en la lista, 0.11)
            return ["ok": true, "escala": Double(vista.pdf.scaleFactor), "pantalla": pantalla(documento.index(for: p) + 1, z.zona) ?? [:]]
        }
        vista.pdf.go(to: p)
        return ["ok": true]
    }

    /// Busca en todo el documento (sin distinguir mayúsculas ni tildes), resalta lo hallado y va al primero desde la página a la vista
    func buscar(_ c: [String: Any]) -> [String: Any] {
        limpiarBusqueda()
        guard let documento = vista.pdf.document else { return sinDocumento() }
        let texto = (c["texto"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !texto.isEmpty else { return ["ok": true, "n": 0, "i": -1] }
        hallados = documento.findString(texto, withOptions: [.caseInsensitive, .diacriticInsensitive])
        guard !hallados.isEmpty else { return ["ok": true, "n": 0, "i": -1] }
        for s in hallados { s.color = NSColor.systemYellow.withAlphaComponent(0.5) }
        vista.pdf.highlightedSelections = hallados
        let actual = vista.pdf.currentPage.map { documento.index(for: $0) } ?? 0
        hallado = hallados.firstIndex(where: { s in (s.pages.first.map { documento.index(for: $0) } ?? 0) >= actual }) ?? 0
        enfocarHallado()
        return ["ok": true, "n": hallados.count, "i": hallado]
    }

    func siguienteHallado(_ c: [String: Any]) -> [String: Any] {
        guard !hallados.isEmpty else { return ["ok": true, "n": 0, "i": -1] }
        let paso = (c["paso"] as? NSNumber)?.intValue ?? 1
        hallado = ((hallado + paso) % hallados.count + hallados.count) % hallados.count
        enfocarHallado()
        return ["ok": true, "n": hallados.count, "i": hallado]
    }

    private func enfocarHallado() {
        guard hallado >= 0, hallado < hallados.count else { return }
        let s = hallados[hallado]
        vista.pdf.setCurrentSelection(s, animate: false)
        vista.pdf.go(to: s)
    }

    private func limpiarBusqueda() {
        hallados = []
        hallado = -1
        vista.pdf.highlightedSelections = nil
    }

    /// 0.47: Volver y Adelante tras seguir un enlace ({como: "atras" o "adelante"}), con el historial de PDFKit
    func volver(_ c: [String: Any]) -> [String: Any] {
        let pdf = vista.pdf
        guard pdf.document != nil else { return sinDocumento() }
        let adelante = (c["como"] as? String) == "adelante"
        var hecho = false
        if adelante, pdf.canGoForward {
            pdf.goForward(nil)
            hecho = true
        } else if !adelante, pdf.canGoBack {
            pdf.goBack(nil)
            hecho = true
        }
        return ["ok": true, "hecho": hecho]
    }

    /// Moverse con el teclado de la página: líneas, pantallas, páginas, inicio y fin
    func desplazar(_ c: [String: Any]) -> [String: Any] {
        let pdf = vista.pdf
        guard pdf.document != nil else { return sinDocumento() }
        let como = c["como"] as? String ?? ""
        switch como {
        case "paginaSiguiente": pdf.goToNextPage(nil)
        case "paginaAnterior": pdf.goToPreviousPage(nil)
        case "inicio": pdf.goToFirstPage(nil)
        case "fin": pdf.goToLastPage(nil)
        default:
            guard let scroll = pdf.documentView?.enclosingScrollView else { break }
            let clip = scroll.contentView
            let alto = clip.bounds.height
            var paso: CGFloat = 0
            switch como {
            case "abajo": paso = 60
            case "arriba": paso = -60
            case "bajarPantalla": paso = alto - 40
            case "subirPantalla": paso = -(alto - 40)
            default: break
            }
            guard paso != 0, let documentoVista = scroll.documentView else { break }
            let maximo = max(0, documentoVista.frame.height - alto)
            var origen = clip.bounds.origin
            // en una vista sin voltear, bajar es ir hacia y menores
            origen.y = documentoVista.isFlipped ? origen.y + paso : origen.y - paso
            origen.y = min(maximo, max(0, origen.y))
            clip.scroll(to: origen)
            scroll.reflectScrolledClipView(clip)
        }
        return ["ok": true]
    }

    func zoom(_ c: [String: Any]) -> [String: Any] {
        guard vista.pdf.document != nil else { return sinDocumento() }
        switch c["como"] as? String ?? "" {
        case "mas": vista.pdf.zoomIn(nil)
        case "menos": vista.pdf.zoomOut(nil)
        default: vista.pdf.autoScales = true
        }
        return ["ok": true]
    }

    /// ⌘C con la Mesa a la vista: el texto seleccionado en el PDF, al portapapeles
    func copiar() -> [String: Any] {
        let texto = vista.pdf.currentSelection?.string ?? ""
        if !texto.isEmpty {
            let tablero = NSPasteboard.general
            tablero.clearContents()
            tablero.setString(texto, forType: .string)
        }
        return ["ok": true, "n": texto.count]
    }

    /// El panel de abrir de macOS, solo PDF: contesta {rutas} (vacío si se cancela)
    func elegir(en ventana: NSWindow?, listo: @escaping ([String: Any]) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [UTType.pdf]
        panel.message = "Elige uno o varios PDF para abrirlos en la Mesa"
        let fin: (NSApplication.ModalResponse) -> Void = { respuesta in
            listo(["ok": true, "rutas": respuesta == .OK ? panel.urls.map { $0.path } : []])
        }
        if let v = ventana { panel.beginSheetModal(for: v, completionHandler: fin) } else { fin(panel.runModal()) }
    }

    @objc private func paginaCambiada(_ aviso: Notification) {
        guard let n = activo, let documento = vista.pdf.document, let p = vista.pdf.currentPage else { return }
        avisar(["tipo": "pagina", "doc": n, "pagina": documento.index(for: p) + 1, "paginas": documento.pageCount])
        revisarDetectores()
    }

    func avisar(_ datos: [String: Any]) {
        guard JSONSerialization.isValidJSONObject(datos),
              let json = try? JSONSerialization.data(withJSONObject: datos),
              let texto = String(data: json, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.PantallaMesa && window.PantallaMesa.evento(\(texto))", completionHandler: nil)
    }

    // MARK: - El ratón sobre el documento (0.9)

    /// Todo clic sobre la ventana pasa por aquí antes de llegar a su vista. Sobre el documento, según la herramienta (0.10):
    ///   · Seleccionar: PDFKit selecciona el texto; al soltar, se cuenta lo seleccionado o, si fue un clic, la marca pulsada. Un
    ///     recuadro, solo con ⌥ (antes salía solo donde no se veía texto, y con letra grande no se veía: se dibujaba un recuadro en
    ///     vez de seleccionar);
    ///   · Resaltador y Agente: igual, pero fuera del texto (una figura) arrastrar dibuja un recuadro;
    ///   · Comentario: sobre el texto, selecciona; fuera, un clic pone una nota;
    ///   · Texto: un clic pone un cuadro de texto (lo escribe la página, encima del documento);
    ///   · Recortar: arrastrar dibuja un recuadro, que se copia como imagen.
    /// Un cuadro de texto o una nota se pulsan con cualquier herramienta. Lo de encima (paleta, menú, tarjeta, barras de
    /// desplazamiento) y los enlaces siguen su camino. Tras cualquier clic en la Mesa, el teclado vuelve a la página (sus atajos,
    /// ⌘P, ⌃Tab…, siguen funcionando). Cada clic queda en el registro (RegistroMesa)
    private func raton(_ evento: NSEvent, ventana: NSWindow) -> NSEvent? {
        guard evento.window === ventana, let web = web else { return evento }
        let enVista = vista.convert(evento.locationInWindow, from: nil)
        if vista.isHidden || debajo {
            if evento.type == .mouseMoved {
                ponerEncima(nil)
                retenido = false
                vista.recuadro.sobre = nil
            }
            if evento.type == .leftMouseDown, debajo, !vista.isHidden, vista.bounds.contains(enVista) {
                RegistroMesa.anotar("clic con algo de la página encima (la vista va por debajo) doc=\(activo ?? 0)")
            }
            return evento
        }
        switch evento.type {
        case .mouseMoved, .cursorUpdate:
            return cursor(enVista, evento)
        case .leftMouseDown:
            gesto = .ninguno
            guard vista.bounds.contains(enVista) else { return evento }
            guard vista.hayDocumento, let n = activo, let documento = vista.pdf.document else {
                RegistroMesa.anotar("clic sin documento: visible=\(vista.hayDocumento) doc=\(activo.map(String.init) ?? "ninguno")")
                return evento
            }
            for encima in [vista.paleta, vista.menuMarca, vista.tarjeta] as [NSView] where !encima.isHidden && encima.frame.contains(enVista) {
                return evento
            }
            let enPDF = vista.pdf.convert(evento.locationInWindow, from: nil)
            guard vista.pdf.bounds.contains(enPDF), !sobreBarras(enVista) else { return evento }
            olvidarZonaElegida()
            guard let pagina = vista.pdf.page(for: enPDF, nearest: false) else {
                ocultarMenu()
                return evento
            }
            let p = vista.pdf.convert(enPDF, to: pagina)
            let conTexto = hayTexto(cerca: p, en: pagina)
            let conOpcion = evento.modifierFlags.contains(.option)
            let bajo = asaElegida(enVista) ?? anotacionEn(enVista)
            RegistroMesa.anotar("clic doc=\(n) herramienta=\(herramientaActiva) pág=\(documento.index(for: pagina) + 1) "
                + "punto=\(RegistroMesa.p(p)) texto=\(conTexto ? "sí" : "no")\(conOpcion ? " ⌥" : "")\(bajo.map { " marca=\($0.id)" } ?? "")")
            if bajo?.id != elegida { elegir(nil) }
            // con la herramienta Texto, pulsar un cuadro de texto es escribir en él, como en Acrobat (0.12: el usuario lo pulsaba para
            // escribir y se movía: «se ha trasladado porque sí»)
            if let b = bajo, herramientaActiva == "texto", b.anotacion.type == "FreeText" {
                ocultarMenu()
                vista.pdf.clearSelection()
                vista.recuadro.sobre = nil
                contarMarca(b.id, en: enVista, doble: true)
                return nil
            }
            // doble clic en un resaltado, un subrayado, un tachado o un mensaje: su comentario (0.12, el usuario)
            if let b = bajo, evento.clickCount == 2, b.anotacion.type != "FreeText", b.anotacion.type != "Text" {
                ocultarMenu()
                vista.pdf.clearSelection()
                contarMarca(b.id, en: enVista, doble: true)
                return nil
            }
            // un cuadro de texto o una nota, como en una pizarra (0.11): se arrastran (por su borde derecho, un cuadro de texto se
            // ensancha); un clic sin arrastrar los elige (su contorno y su menú) y el doble clic escribe en el cuadro o abre la nota
            if let b = bajo, b.anotacion.type == "FreeText" || b.anotacion.type == "Text" {
                ocultarMenu()
                vista.pdf.clearSelection()
                vista.recuadro.sobre = nil
                arrastre = (b.id, b.anotacion, enVista, b.anotacion.bounds, false, b.anotacion.type == "FreeText" && sobreAsa(b.anotacion, enVista),
                            evento.clickCount >= 2)
                elegir(b.id)
                gesto = .mover
                return nil
            }
            switch herramientaActiva {
            case "texto":
                ocultarMenu()
                gesto = .escribir(enVista)
                return nil
            case "recortar":
                ocultarMenu()
                vista.pdf.clearSelection()
                gesto = .recuadro(enVista)
                return nil
            case "comentario":
                ocultarMenu()
                if conOpcion {
                    vista.pdf.clearSelection()
                    gesto = .recuadro(enVista)
                    return nil
                }
                if conTexto {
                    gesto = .texto
                    return evento
                }
                vista.pdf.clearSelection()
                gesto = .nota(enVista)
                return nil
            default:   // seleccionar, resaltador y agente
                if herramientaActiva == "seleccionar" && !conOpcion && hayEnlace(pagina, p) { return evento }
                ocultarMenu()
                if conOpcion || (!conTexto && herramientaActiva != "seleccionar") {
                    vista.pdf.clearSelection()
                    gesto = .recuadro(enVista)
                    return nil
                }
                gesto = .texto   // selecciona PDFKit, como en Vista Previa (0.13; en la 0.12 y la 0.12.2 lo hacía la Mesa)
                medidaSeleccion = MedidaSeleccion()
                return evento
            }
        case .leftMouseDragged:
            if case .texto = gesto {   // medida (0.15): lo que espera el evento; lo que tarda PDFKit, en seleccionCambiada
                let t = Medidas.ahora()
                medidaSeleccion?.espera.append(t - evento.timestamp * 1000)
                medidaSeleccion?.ultimoEvento = t
            }
            switch gesto {
            case .recuadro(let inicio):
                vista.recuadro.arrastre = MesaMac.recuadroEntre(inicio, dentro(enVista))
                return nil
            case .mover:
                arrastrar(enVista)
                return nil
            case .escribir, .nota:
                return nil
            default:
                return evento
            }
        case .leftMouseUp:
            let g = gesto
            gesto = .ninguno
            if vista.bounds.contains(enVista) { DispatchQueue.main.async { _ = ventana.makeFirstResponder(web) } }
            switch g {
            case .recuadro(let inicio):
                let z = MesaMac.recuadroEntre(inicio, dentro(enVista))
                vista.recuadro.arrastre = nil
                if z.width >= 6 && z.height >= 6 {
                    if herramientaActiva == "recortar" { recortarZona(z) } else { contarZona(z) }
                } else {
                    clic(en: inicio)
                }
                return nil
            case .escribir(let inicio):
                contarClicTexto(en: inicio)
                return nil
            case .nota(let inicio):
                if let id = marcaEn(inicio) { contarMarca(id, en: inicio) } else { contarClicNota(en: inicio) }
                return nil
            case .mover:
                soltarArrastre()
                return nil
            case .texto:
                if let m = medidaSeleccion, let n = activo, !m.espera.isEmpty {
                    RegistroMesa.anotar("medida seleccionar doc=\(n): \(m.resumen)")
                }
                medidaSeleccion = nil
                // PDFKit termina la selección con este mismo evento: se cuenta justo después
                DispatchQueue.main.async { self.trasSeleccionar(en: enVista) }
                return evento
            case .ninguno:
                return evento
            }
        default:
            return evento
        }
    }

    /// El cursor sobre el documento, como en Acrobat (0.11; antes era siempre la flecha: el teclado se queda en la página, así que el
    /// movimiento del ratón le llegaba a ella y no a PDFKit): la I sobre el texto, la mano sobre los enlaces, la mano abierta sobre
    /// una nota o un cuadro de texto (y la doble flecha en el asa de su ancho), la cruz para Recortar y para dibujar un recuadro y el
    /// bocadillo para dejar una nota. Fuera del documento, lo de siempre
    private func cursor(_ enVista: NSPoint, _ evento: NSEvent) -> NSEvent? {
        guard vista.bounds.contains(enVista), vista.hayDocumento else {
            ponerEncima(nil)
            return dejarPasar(evento)
        }
        // sobre la paleta, el menú o la tarjeta, el movimiento sigue su camino (las ayudas de los botones); el asa, con la mano
        for encima in [vista.paleta, vista.menuMarca, vista.tarjeta] as [NSView] where !encima.isHidden && encima.frame.contains(enVista) {
            if encima === vista.paleta && vista.paleta.sobreAsa(enVista) {
                ponerEncima(nil)
                return retener(evento, .openHand)
            }
            ponerEncima(botonEn(encima, enVista))
            NSCursor.arrow.set()
            return dejarPasar(evento)
        }
        ponerEncima(nil)
        if !vista.miniaturas.isHidden && vista.miniaturas.frame.contains(enVista) { return dejarPasar(evento) }
        if arrastre != nil { return nil }
        let enPDF = vista.pdf.convert(enVista, from: vista)
        // entre páginas y sobre las barras de desplazamiento (que se ensanchan al acercarse), lo de siempre
        guard vista.pdf.bounds.contains(enPDF), !sobreBarras(enVista), let pagina = vista.pdf.page(for: enPDF, nearest: false) else {
            NSCursor.arrow.set()
            return dejarPasar(evento)
        }
        // una nota o un cuadro de texto: su contorno, fino, mientras el ratón está encima (si no es la elegida, que ya lo lleva)
        let movible = anotacionEn(enVista).flatMap { $0.anotacion.type == "FreeText" || $0.anotacion.type == "Text" ? $0 : nil }
        vista.recuadro.sobre = movible.flatMap { $0.id == elegida ? nil : enLaVista($0.anotacion) }
        return retener(evento, cursorEn(pagina, vista.pdf.convert(enPDF, to: pagina), enVista, movible))
    }

    /// Dónde se ve una anotación, en la vista
    private func enLaVista(_ a: PDFAnnotation) -> NSRect? {
        guard let pagina = a.page else { return nil }
        return vista.convert(vista.pdf.convert(a.bounds, from: pagina), from: vista.pdf)
    }

    /// El cursor en un punto de una página (p, en el espacio de la página; enVista, el mismo en la vista; movible, la nota o el
    /// cuadro de texto que haya debajo)
    private func cursorEn(_ pagina: PDFPage, _ p: NSPoint, _ enVista: NSPoint, _ movible: (id: String, anotacion: PDFAnnotation)?) -> NSCursor {
        if asaElegida(enVista) != nil { return .resizeLeftRight }
        if let b = movible {
            if herramientaActiva == "texto" && b.anotacion.type == "FreeText" { return .iBeam }   // con Texto, se escribe en él (0.12)
            return b.anotacion.type == "FreeText" && sobreAsa(b.anotacion, enVista) ? .resizeLeftRight : .openHand
        }
        switch herramientaActiva {
        case "recortar":
            return .crosshair
        case "texto":
            return .iBeam
        default:
            if herramientaActiva == "seleccionar" && hayEnlace(pagina, p) { return .pointingHand }
            if textoEn(p, pagina) { return .iBeam }
            switch herramientaActiva {
            case "comentario": return MesaMac.cursorNota
            case "resaltador", "agente": return .crosshair
            default: return .arrow
            }
        }
    }

    /// Sobre el documento (y sobre el asa de la paleta) el movimiento del ratón no sigue su camino: si le llegara a la página, ella
    /// pondría su cursor, la flecha, y a PDFKit, los recuadros de los detectores de datos del Mac (teléfonos, correos…). Pero el
    /// primero que entra se le da a la página, y solo a ella, para que se entere de que el ratón ya no está sobre sus botones (si no,
    /// alguno se quedaría marcado); su flecha llega un momento después, así que el bueno se vuelve a poner
    private var retenido = false
    private var ultimoCursor: NSCursor?

    private func retener(_ evento: NSEvent, _ c: NSCursor) -> NSEvent? {
        c.set()
        ultimoCursor = c
        if retenido || evento.type != .mouseMoved {
            retenido = true
            return nil
        }
        retenido = true
        web?.mouseMoved(with: evento)
        for espera in [0.06, 0.25] {
            DispatchQueue.main.asyncAfter(deadline: .now() + espera) { [weak self] in
                guard let self = self, self.retenido, let c = self.ultimoCursor else { return }
                c.set()
            }
        }
        return nil
    }

    private func dejarPasar(_ evento: NSEvent) -> NSEvent? {
        retenido = false
        vista.recuadro.sobre = nil
        return evento
    }

    /// El botón (de la paleta, del menú o de la tarjeta) que tiene el ratón encima. Se calcula aquí, con cada movimiento, y no
    /// solo con las áreas de seguimiento de cada botón: los movimientos sobre el documento no siguen su camino (el cursor), así
    /// que un botón podría no enterarse de que el ratón se ha ido y quedarse marcado
    private weak var botonEncima: BotonMesa?

    private func ponerEncima(_ boton: BotonMesa?) {
        guard boton !== botonEncima else { return }
        botonEncima?.ratonEncima(false)
        boton?.ratonEncima(true)
        botonEncima = boton
    }

    /// El botón que hay en ese punto (de la vista de encima) dentro de la paleta, el menú o la tarjeta
    private func botonEn(_ encima: NSView, _ enVista: NSPoint) -> BotonMesa? {
        var v = encima.hitTest(enVista)
        while let x = v, x !== encima {
            if let b = x as? BotonMesa { return b.isEnabled ? b : nil }
            v = x.superview
        }
        return nil
    }

    /// El cursor de la herramienta Comentario fuera del texto: un bocadillo (donde se hace clic, queda la nota)
    static let cursorNota: NSCursor = {
        let conf = NSImage.SymbolConfiguration(pointSize: 17, weight: .regular)
        guard let i = NSImage(systemSymbolName: "text.bubble", accessibilityDescription: nil)?.withSymbolConfiguration(conf) else { return .crosshair }
        return NSCursor(image: i, hotSpot: NSPoint(x: 3, y: 3))
    }()

    /// ¿Hay un carácter (que no sea un espacio) bajo el punto? Para el cursor: una sola consulta, con el texto de la página leído una vez
    private func textoEn(_ p: NSPoint, _ pagina: PDFPage) -> Bool {
        let i = pagina.characterIndex(at: p)
        guard i >= 0, i != NSNotFound else { return false }
        let texto = textoDe(pagina)
        guard i < texto.length, let u = Unicode.Scalar(texto.character(at: i)) else { return false }
        return !CharacterSet.whitespacesAndNewlines.contains(u)
    }

    /// El texto de una página, leído una vez (para el cursor y para seleccionar)
    private func textoDe(_ pagina: PDFPage) -> NSString {
        let clave = ObjectIdentifier(pagina)
        if let t = textoDePagina[clave] { return t }
        let t = (pagina.string ?? "") as NSString
        textoDePagina[clave] = t
        return t
    }

    /// El cuadro de texto elegido, si el punto está sobre el asa de su ancho (que sobresale un poco de él)
    private func asaElegida(_ enVista: NSPoint) -> (id: String, anotacion: PDFAnnotation)? {
        guard let n = activo, let id = elegida, let xs = anotaciones[n]?[id], xs.count == 1, xs[0].type == "FreeText", xs[0].shouldDisplay,
              sobreAsa(xs[0], enVista) else { return nil }
        return (id, xs[0])
    }

    /// ¿Está el punto (de la vista) sobre el asa del ancho de un cuadro de texto (su borde derecho)?
    private func sobreAsa(_ a: PDFAnnotation, _ enVista: NSPoint) -> Bool {
        guard let pagina = a.page else { return false }
        let r = vista.convert(vista.pdf.convert(a.bounds, from: pagina), from: vista.pdf)
        return RecuadroMesa.asa(de: r).insetBy(dx: -3, dy: -3).contains(enVista) || (abs(enVista.x - r.maxX) <= 5 && enVista.y >= r.minY && enVista.y <= r.maxY)
    }

    /// Arrastrando una nota o un cuadro de texto: se mueve con el ratón (dentro de su página) o, por el asa, cambia su ancho (el texto
    /// se recoloca al momento). Hasta 3 puntos, es un clic
    private func arrastrar(_ enVista: NSPoint) {
        guard var a = arrastre, let pagina = a.anotacion.page else { return }
        let dx = enVista.x - a.inicio.x, dy = enVista.y - a.inicio.y
        if !a.movido {
            guard hypot(dx, dy) >= 3 else { return }
            a.movido = true
            (a.ancho ? NSCursor.resizeLeftRight : NSCursor.closedHand).set()
        }
        let escala = max(vista.pdf.scaleFactor, 0.01)
        let caja = pagina.bounds(for: .cropBox)
        var r = a.original
        if a.ancho {
            let w = min(max(24, a.original.width + dx / escala), caja.maxX - a.original.minX - 2)
            if let c = a.anotacion as? CuadroTexto {
                r = MesaMac.cuadroDeTexto(c.texto, arriba: NSPoint(x: a.original.minX, y: a.original.maxY), en: pagina, ancho: w, tam: c.letra.pointSize)
            } else {
                r.size.width = w   // uno de otro programa: al soltar, la página lo rehace como uno de la Mesa
            }
        } else {
            r = a.original.offsetBy(dx: dx / escala, dy: -dy / escala)   // en la vista, hacia abajo; en la página, hacia arriba
            r.origin.x = min(max(r.minX, caja.minX), caja.maxX - r.width)
            r.origin.y = min(max(r.minY, caja.minY), caja.maxY - r.height)
        }
        a.anotacion.bounds = r
        vista.pdf.annotationsChanged(on: pagina)
        arrastre = a
        pintarZonas()
    }

    /// Al soltar: si se ha movido o ensanchado, se le cuenta a la página (que lo apunta para guardarlo); si no, era un clic
    private func soltarArrastre() {
        guard let a = arrastre else { return }
        arrastre = nil
        guard a.movido, let n = activo, let documento = vista.pdf.document, let pagina = a.anotacion.page else {
            contarMarca(a.id, en: a.inicio, doble: a.doble)
            return
        }
        NSCursor.openHand.set()
        let k = documento.index(for: pagina) + 1
        RegistroMesa.anotar("marca \(a.ancho ? "ensanchada" : "movida") doc=\(n) marca=\(a.id)")
        avisar(["tipo": "marcaMovida", "doc": n, "marca": a.id, "caja": MesaMac.caja(a.anotacion.bounds, pagina: k), "ancho": a.ancho])
        pintarZonas()
    }

    /// La marca elegida (su contorno), o ninguna
    private func elegir(_ id: String?) {
        guard elegida != id else { return }
        elegida = id
        pintarZonas()
    }

    /// Un punto de la vista, sin salirse de ella
    private func dentro(_ p: NSPoint) -> NSPoint {
        NSPoint(x: min(max(p.x, 0), vista.bounds.width), y: min(max(p.y, 0), vista.bounds.height))
    }

    static func recuadroEntre(_ a: NSPoint, _ b: NSPoint) -> NSRect {
        NSRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// ¿Cae el punto (de la vista) sobre una barra de desplazamiento del PDF?
    private func sobreBarras(_ p: NSPoint) -> Bool {
        guard let scroll = vista.pdf.documentView?.enclosingScrollView else { return false }
        for barra in [scroll.verticalScroller, scroll.horizontalScroller] {
            if let b = barra, !b.isHidden, vista.convert(b.bounds, from: b).contains(p) { return true }
        }
        return false
    }

    private func hayEnlace(_ pagina: PDFPage, _ p: NSPoint) -> Bool {
        pagina.annotations.contains { a in
            guard a.bounds.contains(p) else { return false }
            if a.type == "Widget" { return true }
            return a.type == "Link" && MesaMac.enlaceSeSigue(a)
        }
    }

    /// Un enlace del PDF se sigue si lleva a otra página del documento, a una web o a un fichero; los de teléfono, correo, mensajes…
    /// (que además el Mac crea solo al «reconocer» el texto), no (0.12: «No quiero que se reconozca eso, como tampoco mail»)
    static func enlaceSeSigue(_ a: PDFAnnotation) -> Bool {
        guard let u = a.url ?? (a.action as? PDFActionURL)?.url else { return true }
        return MesaMac.esquemaPermitido(u)
    }

    static func esquemaPermitido(_ u: URL) -> Bool { ["http", "https", "file"].contains((u.scheme ?? "").lowercased()) }

    /// La selección de texto es la de PDFKit, la misma de Vista Previa (0.13). En la 0.12 y la 0.12.2 la hizo la Mesa con piezas
    /// sueltas de PDFKit (de punto a punto y, luego, de carácter a carácter) para que el Mac no «reconociera» teléfonos y correos, y
    /// falló en tablas y en facturas (vídeos del usuario del 8/12/2026); ese código sigue en el historial de git (2c62fc6). Lo que
    /// aparta ahora los detectores es el interruptor de VistaMesa, y el registro dice si siguen ahí (revisarDetectores)

    /// Los enlaces de teléfono, correo, mensajes… que trae el propio PDF, por documento (se leen al abrirlo): los que aparezcan
    /// después en una página los ha puesto el Mac al «reconocer» el texto (sus detectores de datos)
    private var enlacesDelFichero: [Int: Set<String>] = [:]
    private var paginasRevisadas: Set<String> = []      // «doc-página» ya anotadas en el registro
    private var revision: DispatchWorkItem?

    /// Los enlaces que la Mesa no sigue (teléfono, correo…) de cada página de un documento: «página|dirección» (al abrirlo, fuera
    /// del hilo principal, junto a las marcas)
    static func enlacesNoSeguidos(_ d: PDFDocument) -> Set<String> {
        var hallados: Set<String> = []
        for i in 0..<d.pageCount {
            guard let pagina = d.page(at: i) else { continue }
            for a in pagina.annotations where a.type == "Link" {
                if let u = a.url ?? (a.action as? PDFActionURL)?.url, !MesaMac.esquemaPermitido(u) { hallados.insert("\(i)|\(u.absoluteString)") }
            }
        }
        return hallados
    }

    /// Un momento después de ponerse a la vista una página (y la siguiente), ¿tiene enlaces de teléfono o correo que el PDF no traía?
    /// Una línea en el registro por página y documento: «detectores: doc=1 pág=1 enlaces añadidos=0» (0.13: ¿basta el interruptor?)
    private func revisarDetectores() {
        revision?.cancel()
        let trabajo = DispatchWorkItem { [weak self] in
            guard let self = self, let n = self.activo, let documento = self.vista.pdf.document, let actual = self.vista.pdf.currentPage else { return }
            let k = documento.index(for: actual)
            for i in [k, k + 1] where i < documento.pageCount && !self.paginasRevisadas.contains("\(n)-\(i)") {
                guard let pagina = documento.page(at: i) else { continue }
                var nuevos: [String: Int] = [:]
                for a in pagina.annotations where a.type == "Link" {
                    guard let u = a.url ?? (a.action as? PDFActionURL)?.url, !MesaMac.esquemaPermitido(u),
                          !(self.enlacesDelFichero[n] ?? []).contains("\(i)|\(u.absoluteString)") else { continue }
                    nuevos[(u.scheme ?? "?").lowercased(), default: 0] += 1
                }
                self.paginasRevisadas.insert("\(n)-\(i)")
                let detalle = nuevos.sorted { $0.key < $1.key }.map { "\($0.key)×\($0.value)" }.joined(separator: " ")
                RegistroMesa.anotar("detectores: doc=\(n) pág=\(i + 1) enlaces añadidos=\(nuevos.values.reduce(0, +))"
                    + (detalle.isEmpty ? "" : " (\(detalle))"))
            }
        }
        revision = trabajo
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: trabajo)
    }

    /// ¿Trae el documento a la vista este enlace, en alguna de sus páginas? (si no, lo puso el Mac: pdfViewWillClick)
    private func enlaceDelFichero(_ url: URL) -> Bool {
        guard let n = activo else { return false }
        let fin = "|" + url.absoluteString
        return (enlacesDelFichero[n] ?? []).contains { $0.hasSuffix(fin) }
    }

    /// ¿Hay texto donde se hace clic? Primero, el carácter que haya en el punto o a 4 puntos (vale con cualquier tamaño de letra);
    /// si no, lo que haya en un cuadrito de 12 puntos (lo de 0.9)
    private func hayTexto(cerca p: NSPoint, en pagina: PDFPage) -> Bool {
        if let s = pagina.string as NSString?, s.length > 0 {
            for d in [NSPoint(x: 0, y: 0), NSPoint(x: -4, y: 0), NSPoint(x: 4, y: 0), NSPoint(x: 0, y: -4), NSPoint(x: 0, y: 4)] {
                let i = pagina.characterIndex(at: NSPoint(x: p.x + d.x, y: p.y + d.y))
                guard i >= 0, i != NSNotFound, i < s.length else { continue }
                if let u = Unicode.Scalar(s.character(at: i)), !CharacterSet.whitespacesAndNewlines.contains(u) { return true }
            }
        }
        let t = pagina.selection(for: NSRect(x: p.x - 6, y: p.y - 6, width: 12, height: 12))?.string ?? ""
        return !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Al soltar tras seleccionar con PDFKit: lo seleccionado o, si no hay nada, lo que había donde se hizo clic
    private func trasSeleccionar(en punto: NSPoint) {
        if let s = vista.pdf.currentSelection, let t = s.string, !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            RegistroMesa.anotar("seleccionado \(t.count) caracteres")
            contarSeleccion(s)
        } else {
            clic(en: punto)
        }
    }

    /// Un clic sin arrastrar: la marca que haya debajo o, si no hay ninguna, que ya no hay nada seleccionado
    private func clic(en punto: NSPoint) {
        if let id = marcaEn(punto) {
            contarMarca(id, en: punto)
        } else {
            vista.pdf.clearSelection()
            ocultarMenu()
            avisar(["tipo": "seleccion", "doc": activo ?? 0, "vacia": true])
        }
    }

    /// La marca bajo un punto de la vista (la de más arriba) y la anotación pulsada; las escondidas (un cuadro de texto mientras se
    /// escribe encima) no cuentan
    private func anotacionEn(_ punto: NSPoint) -> (id: String, anotacion: PDFAnnotation)? {
        let enPDF = vista.pdf.convert(punto, from: vista)
        guard let pagina = vista.pdf.page(for: enPDF, nearest: false) else { return nil }
        let p = vista.pdf.convert(enPDF, to: pagina)
        for a in pagina.annotations.reversed() where a.shouldDisplay && a.bounds.insetBy(dx: -2, dy: -2).contains(p) {
            if let id = marcaDe[ObjectIdentifier(a)] { return (id, a) }
        }
        return nil
    }

    private func marcaEn(_ punto: NSPoint) -> String? { anotacionEn(punto)?.id }

    /// Una marca pulsada: dónde se pulsó y, para escribir encima de un cuadro de texto, su sitio y el zoom
    private func contarMarca(_ id: String, en punto: NSPoint, doble: Bool = false) {
        guard let n = activo, let documento = vista.pdf.document else { return }
        vista.pdf.clearSelection()
        elegir(id)
        var datos: [String: Any] = ["tipo": "marcaPulsada", "doc": n, "marca": id, "escala": Double(vista.pdf.scaleFactor),
                                    "pantalla": ["x": Double(punto.x), "y": Double(punto.y), "ancho": 0.0, "alto": 0.0]]
        if doble { datos["doble"] = true }   // doble clic en una nota o un cuadro de texto: abrirlo
        if let a = anotaciones[n]?[id]?.first, let pagina = a.page {
            let k = documento.index(for: pagina) + 1
            datos["caja"] = MesaMac.caja(a.bounds, pagina: k)
            datos["pantallaMarca"] = pantalla(k, a.bounds) ?? [:]
        }
        RegistroMesa.anotar("marca pulsada doc=\(n) marca=\(id)")
        avisar(datos)
    }

    /// Lo seleccionado: sus líneas (página desde 1 y recuadro en el espacio de la página), el texto, el ancla del menú (las líneas
    /// de la primera página) y dónde está en la vista
    private func contarSeleccion(_ s: PDFSelection) {
        guard let n = activo, let documento = vista.pdf.document else { return }
        var lineas: [[String: Any]] = []
        var primera: (pagina: Int, zona: NSRect)?
        for linea in s.selectionsByLine() {
            for pagina in linea.pages {
                let r = linea.bounds(for: pagina)
                guard r.width > 0.5, r.height > 0.5, lineas.count < 2000 else { continue }
                let k = documento.index(for: pagina) + 1
                lineas.append(MesaMac.caja(r, pagina: k))
                if let f = primera {
                    if f.pagina == k { primera = (k, f.zona.union(r)) }
                } else {
                    primera = (k, r)
                }
            }
        }
        guard let f = primera else { return }
        avisar(["tipo": "seleccion", "doc": n, "texto": String((s.string ?? "").prefix(20000)), "lineas": lineas, "zona": false,
                "ancla": MesaMac.caja(f.zona, pagina: f.pagina), "pantalla": pantalla(f.pagina, f.zona) ?? [:]])
    }

    /// Un recuadro de la vista en una página: la página (desde 1) y el recuadro en su espacio, sin salirse de ella
    private func zonaDe(_ z: NSRect) -> (pagina: Int, zona: NSRect)? {
        guard let documento = vista.pdf.document else { return nil }
        let enPDF = vista.pdf.convert(z, from: vista)
        guard let pagina = vista.pdf.page(for: NSPoint(x: enPDF.midX, y: enPDF.midY), nearest: true) else { return nil }
        let r = vista.pdf.convert(enPDF, to: pagina).intersection(pagina.bounds(for: .cropBox))
        guard !r.isNull, r.width >= 2, r.height >= 2 else { return nil }
        return (documento.index(for: pagina) + 1, r)
    }

    /// Un recuadro (en la vista): se cuenta como lo seleccionado, con el texto que haya dentro, y queda dibujado mientras siga elegido
    private func contarZona(_ z: NSRect) {
        guard let n = activo, let documento = vista.pdf.document, let zr = zonaDe(z), let pagina = documento.page(at: zr.pagina - 1) else { return }
        let (k, r) = zr
        let texto = pagina.selection(for: r)?.string ?? ""
        zonaElegida = (k, r)
        pintarZonas()
        RegistroMesa.anotar("recuadro doc=\(n) pág=\(k) " + String(format: "%.0f×%.0f", Double(r.width), Double(r.height)))
        avisar(["tipo": "seleccion", "doc": n, "texto": String(texto.prefix(20000)), "lineas": [MesaMac.caja(r, pagina: k)],
                "zona": true, "ancla": MesaMac.caja(r, pagina: k), "pantalla": pantalla(k, r) ?? [:]])
    }

    /// Con la herramienta Recortar: la zona, como imagen al portapapeles (queda marcada y sale la tarjeta, como en Acrobat)
    private func recortarZona(_ z: NSRect) {
        guard let n = activo, let zr = zonaDe(z) else { return }
        avisar(["tipo": "recortado", "doc": n, "ok": copiarRecorte(n, pagina: zr.pagina, zona: zr.zona)])
    }

    /// Un clic con la herramienta Texto: dónde (en el espacio de la página) y el zoom, para que la página escriba encima
    private func contarClicTexto(en punto: NSPoint) {
        guard let n = activo, let documento = vista.pdf.document else { return }
        let enPDF = vista.pdf.convert(punto, from: vista)
        guard let pagina = vista.pdf.page(for: enPDF, nearest: true) else { return }
        let p = vista.pdf.convert(enPDF, to: pagina)
        avisar(["tipo": "clicTexto", "doc": n, "pagina": documento.index(for: pagina) + 1, "x": Double(p.x), "y": Double(p.y),
                "escala": Double(vista.pdf.scaleFactor), "pantalla": ["x": Double(punto.x), "y": Double(punto.y), "ancho": 0.0, "alto": 0.0]])
    }

    /// Un clic con la herramienta Comentario fuera del texto: una nota en ese sitio
    private func contarClicNota(en punto: NSPoint) {
        guard let n = activo, let documento = vista.pdf.document else { return }
        let enPDF = vista.pdf.convert(punto, from: vista)
        guard let pagina = vista.pdf.page(for: enPDF, nearest: true) else { return }
        let p = vista.pdf.convert(enPDF, to: pagina)
        avisar(["tipo": "clicNota", "doc": n, "pagina": documento.index(for: pagina) + 1, "x": Double(p.x), "y": Double(p.y),
                "pantalla": ["x": Double(punto.x), "y": Double(punto.y), "ancho": 0.0, "alto": 0.0]])
    }

    /// Dónde está en la vista (de arriba a la izquierda) un recuadro de una página
    private func pantalla(_ pagina: Int, _ zona: NSRect) -> [String: Any]? {
        guard let documento = vista.pdf.document, let p = documento.page(at: pagina - 1) else { return nil }
        let r = vista.convert(vista.pdf.convert(zona, from: p), from: vista.pdf)
        return ["x": Double(r.minX), "y": Double(r.minY), "ancho": Double(r.width), "alto": Double(r.height)]
    }

    static func caja(_ r: NSRect, pagina: Int) -> [String: Any] {
        func d(_ v: CGFloat) -> Double {
            let x = Double(v)
            return x.isFinite ? (x * 100).rounded() / 100 : 0
        }
        return ["pagina": pagina, "x": d(r.minX), "y": d(r.minY), "ancho": d(r.width), "alto": d(r.height)]
    }

    /// {pagina, x, y, ancho, alto} → página (desde 1) y recuadro en el espacio de la página
    static func zona(_ d: [String: Any]) -> (pagina: Int, zona: NSRect)? {
        func num(_ k: String) -> CGFloat? {
            guard let v = (d[k] as? NSNumber)?.doubleValue, v.isFinite else { return nil }
            return CGFloat(v)
        }
        guard let k = (d["pagina"] as? NSNumber)?.intValue, k >= 1, let x = num("x"), let y = num("y"),
              let w = num("ancho"), let h = num("alto"), w >= 0, h >= 0 else { return nil }
        return (k, NSRect(x: x, y: y, width: w, height: h))
    }

    // MARK: - Marcas (0.9)

    /// Las anotaciones que ya tiene el PDF (de Acrobat, de Vista Previa o de la Mesa), como marcas para la página. Cada una lleva su
    /// /NM o, si no lo tiene, «p<página>-<Tipo>-<x0>,<y0>,<x1>,<y1>», el mismo id con que la encuentra scripts/mesa_guardar.py. Las
    /// de la Mesa que ocupan varias páginas llevan el mismo /NM en cada una: se juntan en una marca
    static func marcasLeidas(_ documento: PDFDocument) -> (lista: [[String: Any]], anotaciones: [String: [PDFAnnotation]]) {
        let tipos = ["Highlight": "resaltado", "Underline": "subrayado", "StrikeOut": "tachado", "FreeText": "texto", "Text": "nota",
                     "Squiggly": "otra", "Ink": "otra", "Square": "otra", "Circle": "otra", "Line": "otra",
                     "Polygon": "otra", "PolyLine": "otra", "Stamp": "otra", "Caret": "otra"]
        let deLineas: Set<String> = ["resaltado", "subrayado", "tachado"]
        var lista: [[String: Any]] = []
        var sitio: [String: Int] = [:]
        var anotaciones: [String: [PDFAnnotation]] = [:]
        for i in 0..<documento.pageCount {
            guard lista.count < 3000, let pagina = documento.page(at: i) else { continue }
            for a in pagina.annotations {
                let clase = a.type ?? ""
                guard let tipo = tipos[clase] else { continue }
                let nombre = ((a.value(forAnnotationKey: .name) as? String) ?? "").trimmingCharacters(in: .whitespaces)
                let id = nombre.isEmpty ? MesaMac.idDeRespaldo(pagina: i + 1, clase: clase, a.bounds) : nombre
                let rects = deLineas.contains(tipo) ? MesaMac.lineasDe(a) : [a.bounds]
                var texto = ""
                var comentario = a.contents ?? ""
                if tipo == "texto" {
                    texto = comentario
                    comentario = ""
                } else if deLineas.contains(tipo) {
                    texto = rects.compactMap { pagina.selection(for: $0)?.string }.joined(separator: " ")
                }
                anotaciones[id, default: []].append(a)
                let lineas = rects.map { MesaMac.caja($0, pagina: i + 1) }
                if let k = sitio[id] {
                    var e = lista[k]
                    e["lineas"] = ((e["lineas"] as? [[String: Any]]) ?? []) + lineas
                    if !texto.isEmpty { e["texto"] = ((e["texto"] as? String) ?? "") + " " + texto }
                    lista[k] = e
                    continue
                }
                sitio[id] = lista.count
                var e: [String: Any] = ["id": id, "tipo": tipo, "clase": clase, "color": ColoresMesa.hex(a.color), "lineas": lineas,
                                        "texto": String(texto.prefix(4000)), "comentario": comentario, "autor": a.userName ?? ""]
                if tipo == "texto" {
                    e["tamano"] = Double(a.font?.pointSize ?? MesaMac.tamTexto)
                    e["color"] = ColoresMesa.hex(a.fontColor)
                }
                lista.append(e)
            }
        }
        return (lista, anotaciones)
    }

    /// El id de una anotación sin /NM: su página, su tipo y su /Rect con un decimal (como mesa_guardar.py)
    static func idDeRespaldo(pagina: Int, clase: String, _ b: NSRect) -> String {
        "p\(pagina)-\(clase)-" + [b.minX, b.minY, b.maxX, b.maxY].map { String(format: "%.1f", Double($0) + 0.0) }.joined(separator: ",")
    }

    /// Los recuadros de cada línea de un resaltado o un tachado (sus /QuadPoints; PDFKit los da respecto al origen de su /Rect)
    static func lineasDe(_ a: PDFAnnotation) -> [NSRect] {
        let b = a.bounds
        guard let q = a.quadrilateralPoints, q.count >= 4 else { return [b] }
        var lineas: [NSRect] = []
        var k = 0
        while k + 3 < q.count {
            let puntos = q[k..<(k + 4)].map { $0.pointValue }
            let xs = puntos.map { $0.x }, ys = puntos.map { $0.y }
            if let x0 = xs.min(), let x1 = xs.max(), let y0 = ys.min(), let y1 = ys.max() {
                lineas.append(NSRect(x: b.minX + x0, y: b.minY + y0, width: x1 - x0, height: y1 - y0))
            }
            k += 4
        }
        return lineas.isEmpty ? [b] : lineas
    }

    /// Pone (o rehace) las anotaciones de una marca en el documento abierto: {doc, marca: {id, tipo, color, lineas, comentario,
    /// texto, tamano}}. Tipos: resaltado, mensaje (resaltado magenta, para un agente), subrayado, tachado, texto (cuadro de texto) y
    /// nota; las de otros programas (otra) y las notas que ya estaban solo cambian su comentario. Contesta las líneas que ocupa la
    /// marca (las de un cuadro de texto, calculadas aquí por el tamaño de su texto)
    func marcar(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let documento = docs[n],
              let m = c["marca"] as? [String: Any], let id = m["id"] as? String, !id.isEmpty else {
            return ["ok": false, "codigo": "marca", "error": "Falta la marca o su documento."]
        }
        var tipo = m["tipo"] as? String ?? "resaltado"
        if tipo == "encargo" { tipo = "mensaje" }   // lo de 0.9
        let comentario = m["comentario"] as? String ?? ""
        let hex = m["color"] as? String ?? ColoresMesa.amarillo
        let yaEsta = !(anotaciones[n]?[id]?.isEmpty ?? true)
        if tipo == "otra" || (tipo == "nota" && yaEsta) {
            for a in anotaciones[n]?[id] ?? [] { a.contents = comentario.isEmpty ? nil : comentario }
            if tipo == "otra" { ponerSenal(n, id, hex, comentario) }
            let k = (anotaciones[n]?[id]?.first?.page).map { documento.index(for: $0) + 1 } ?? 1
            return ["ok": true, "lineas": (anotaciones[n]?[id] ?? []).map { MesaMac.caja($0.bounds, pagina: k) }]
        }
        let lineas = (m["lineas"] as? [[String: Any]] ?? []).prefix(2000).compactMap { MesaMac.zona($0) }
        guard let primera = lineas.first else { return ["ok": false, "codigo": "lineas", "error": "La marca no dice dónde va."] }
        quitar(n, id)
        var creadas: [PDFAnnotation] = []
        var hechas: [[String: Any]] = []
        if tipo == "texto" || tipo == "nota" {
            guard let pagina = documento.page(at: primera.pagina - 1) else { return ["ok": false, "codigo": "pagina", "error": "Esa página no existe."] }
            let a: PDFAnnotation
            if tipo == "texto" {
                let texto = m["texto"] as? String ?? ""
                let pedido = (m["tamano"] as? NSNumber)?.doubleValue ?? 0
                let tam = pedido > 0 ? CGFloat(max(6, min(72, pedido))) : MesaMac.tamTexto
                let r = MesaMac.cuadroDeTexto(texto, arriba: NSPoint(x: primera.zona.minX, y: primera.zona.maxY), en: pagina,
                                              ancho: primera.zona.width >= 20 ? primera.zona.width : nil, tam: tam)
                let cuadro = CuadroTexto(bounds: r, forType: .freeText, withProperties: nil)
                cuadro.texto = texto
                cuadro.letra = MesaMac.letraTexto(tam)
                cuadro.tinta = ColoresMesa.color(hex) ?? .black
                cuadro.contents = texto
                a = cuadro
            } else {
                // una nota nueva: el icono de comentario, con su esquina de arriba a la izquierda donde se hizo clic
                let caja = pagina.bounds(for: .cropBox)
                var r = NSRect(x: primera.zona.minX, y: primera.zona.maxY - 20, width: 20, height: 20)
                r.origin.x = min(max(r.minX, caja.minX + 2), caja.maxX - r.width - 2)
                r.origin.y = min(max(r.minY, caja.minY + 2), caja.maxY - r.height - 2)
                a = PDFAnnotation(bounds: r, forType: .text, withProperties: nil)
                a.iconType = .comment
                a.color = ColoresMesa.color(hex) ?? .systemYellow
                a.contents = comentario.isEmpty ? nil : comentario
            }
            _ = a.setValue(id, forAnnotationKey: .name)
            pagina.addAnnotation(a)
            creadas.append(a)
            hechas.append(MesaMac.caja(a.bounds, pagina: primera.pagina))
        } else {
            let color = ColoresMesa.color(hex) ?? .systemYellow
            let clase: PDFAnnotationSubtype = tipo == "tachado" ? .strikeOut : tipo == "subrayado" ? .underline : .highlight
            let translucido = clase == .highlight
            var porPagina: [Int: [NSRect]] = [:]
            for l in lineas where l.zona.width > 0.5 && l.zona.height > 0.5 { porPagina[l.pagina, default: []].append(l.zona) }
            for k in porPagina.keys.sorted() {
                guard let rects = porPagina[k], let uno = rects.first, let pagina = documento.page(at: k - 1) else { continue }
                let union = rects.dropFirst().reduce(uno) { $0.union($1) }
                let a = PDFAnnotation(bounds: union, forType: clase, withProperties: nil)
                var puntos: [NSValue] = []
                for r in rects {   // cada línea, un cuadrilátero respecto al origen del /Rect (arriba izquierda y derecha, abajo…)
                    let x0 = r.minX - union.minX, x1 = r.maxX - union.minX, y0 = r.minY - union.minY, y1 = r.maxY - union.minY
                    puntos += [NSValue(point: NSPoint(x: x0, y: y1)), NSValue(point: NSPoint(x: x1, y: y1)),
                               NSValue(point: NSPoint(x: x0, y: y0)), NSValue(point: NSPoint(x: x1, y: y0))]
                }
                a.quadrilateralPoints = puntos
                a.color = translucido ? color.withAlphaComponent(ColoresMesa.alfaSubrayado) : color
                a.contents = comentario.isEmpty ? nil : comentario
                _ = a.setValue(id, forAnnotationKey: .name)
                pagina.addAnnotation(a)
                creadas.append(a)
                hechas += rects.map { MesaMac.caja($0, pagina: k) }
            }
        }
        anotaciones[n, default: [:]][id] = creadas
        for a in creadas { marcaDe[ObjectIdentifier(a)] = id }
        if elegida == id { pintarZonas() }
        if tipo != "texto" && tipo != "nota" { ponerSenal(n, id, hex, comentario) }
        return ["ok": true, "lineas": hechas]
    }

    /// El sitio de un cuadro de texto: su esquina de arriba a la izquierda y el tamaño de su texto (como mucho 300 puntos de ancho,
    /// o el ancho que se le haya dado), sin salirse de la página
    static func cuadroDeTexto(_ texto: String, arriba p: NSPoint, en pagina: PDFPage, ancho: CGFloat?, tam: CGFloat) -> NSRect {
        let maximo = ancho ?? 300
        let medida = ((texto.isEmpty ? " " : texto) as NSString).boundingRect(
            with: NSSize(width: max(16, maximo - 4), height: 10000),
            options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: letraTexto(tam)])
        let w = ancho ?? min(maximo, ceil(medida.width) + 6)
        let h = ceil(medida.height) + 4
        let caja = pagina.bounds(for: .cropBox)
        var r = NSRect(x: p.x, y: p.y - h, width: w, height: h)
        r.origin.x = min(max(r.minX, caja.minX + 2), caja.maxX - r.width - 2)
        r.origin.y = min(max(r.minY, caja.minY + 2), caja.maxY - r.height - 2)
        return r
    }

    /// La señal de comentario de una marca, al final de su última línea (sin comentario, ninguna)
    private func ponerSenal(_ n: Int, _ id: String, _ hex: String, _ comentario: String) {
        if let vieja = senales[n]?[id] {
            marcaDe[ObjectIdentifier(vieja)] = nil
            vieja.page?.removeAnnotation(vieja)
            senales[n]?[id] = nil
        }
        guard !comentario.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let ultima = anotaciones[n]?[id]?.last, ultima.type != "Text", ultima.type != "FreeText", let pagina = ultima.page else { return }
        let b = MesaMac.lineasDe(ultima).last ?? ultima.bounds
        let s = SenalComentario(bounds: NSRect(x: b.maxX + 1, y: b.maxY - 5, width: 8, height: 8), forType: .circle, withProperties: nil)
        s.tinta = ColoresMesa.color(hex) ?? .systemYellow
        s.shouldPrint = false
        pagina.addAnnotation(s)
        senales[n, default: [:]][id] = s
        marcaDe[ObjectIdentifier(s)] = id
    }

    /// Quita del documento abierto las anotaciones de una marca y su señal
    private func quitar(_ n: Int, _ id: String) {
        if arrastre?.id == id { arrastre = nil }
        for a in anotaciones[n]?[id] ?? [] {
            marcaDe[ObjectIdentifier(a)] = nil
            a.page?.removeAnnotation(a)
        }
        anotaciones[n]?[id] = nil
        if let s = senales[n]?[id] {
            marcaDe[ObjectIdentifier(s)] = nil
            s.page?.removeAnnotation(s)
        }
        senales[n]?[id] = nil
    }

    /// {doc, marca}: borra una marca del documento abierto (en el PDF, cuando se guarde)
    func quitarMarca(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, docs[n] != nil, let id = c["marca"] as? String else {
            return ["ok": false, "codigo": "marca", "error": "Falta la marca o su documento."]
        }
        quitar(n, id)
        ocultarMenu()
        return ["ok": true]
    }

    /// {mostrar, botones: [{id, marcado?, apagado?, modo?, color?}], modo, color, ancla: {pagina, x, y, ancho, alto}}: el menú junto
    /// a lo seleccionado o a la marca pulsada (modo y color: los del resaltador); sin mostrar, se oculta
    func ponerMenu(_ c: [String: Any]) -> [String: Any] {
        guard (c["mostrar"] as? Bool) ?? false, let botones = c["botones"] as? [[String: Any]], !botones.isEmpty,
              let a = c["ancla"] as? [String: Any], let z = MesaMac.zona(a) else {
            ocultarMenu()
            return ["ok": true]
        }
        let estaba = vista.menuMarca.visible
        vista.menuMarca.poner(botones, modo: c["modo"] as? String ?? "resaltar", color: c["color"] as? String ?? "amarillo")
        anclaMenu = (z.pagina, z.zona)
        colocarMenu()
        if !vista.menuMarca.isHidden { vista.menuMarca.aparecer(desde: 5, animado: !estaba) }   // sube desde lo seleccionado
        return ["ok": true]
    }

    private func ocultarMenu() {
        anclaMenu = nil
        vista.menuMarca.desaparecer()
    }

    /// El menú, encima de su ancla (o debajo, si no cabe), dentro del documento; si el ancla no se ve, se esconde hasta que vuelva
    func colocarMenu() {
        guard let a = anclaMenu else { return }
        guard vista.hayDocumento, let documento = vista.pdf.document, let pagina = documento.page(at: a.pagina - 1) else {
            vista.menuMarca.isHidden = true
            return
        }
        let r = vista.convert(vista.pdf.convert(a.zona, from: pagina), from: vista.pdf)
        let visible = vista.pdf.frame
        guard r.intersects(visible.insetBy(dx: 0, dy: 8)) else {
            vista.menuMarca.isHidden = true
            return
        }
        let tam = vista.menuMarca.frame.size
        var o = NSPoint(x: r.midX - tam.width / 2, y: r.minY - tam.height - 8)
        if o.y < visible.minY + 4 { o.y = r.maxY + 8 }
        if o.y + tam.height > visible.maxY - 4 { o.y = max(visible.minY + 4, min(r.minY + 4, visible.maxY - tam.height - 4)) }
        o.x = min(max(visible.minX + 4, o.x), max(visible.minX + 4, visible.maxX - tam.width - 4))
        vista.menuMarca.setFrameOrigin(o)
        vista.menuMarca.isHidden = false
    }

    /// {herramienta: seleccionar | comentario | resaltador | texto | recortar | agente, modo: resaltar | subrayar | tachar, color:
    /// amarillo | verde | azul}: la de la paleta, como la ha decidido la página
    func ponerHerramienta(_ c: [String: Any]) -> [String: Any] {
        let h = c["herramienta"] as? String ?? ""
        herramientaActiva = PaletaMesa.orden.contains(h) ? h : "seleccionar"
        vista.paleta.marcar(herramienta: herramientaActiva, modo: c["modo"] as? String ?? "resaltar", color: c["color"] as? String ?? "amarillo")
        return ["ok": true]
    }

    /// Quita lo seleccionado en el documento (también el recuadro elegido) y el menú
    func quitarSeleccion() -> [String: Any] {
        vista.pdf.clearSelection()
        ocultarMenu()
        olvidarZonaElegida()
        elegir(nil)
        return ["ok": true]
    }

    /// {doc, marca, ocultar}: esconde una marca mientras se escribe encima (un cuadro de texto) o la vuelve a enseñar
    func ocultarMarca(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let id = c["marca"] as? String else {
            return ["ok": false, "codigo": "marca", "error": "Falta la marca o su documento."]
        }
        let ocultar = (c["ocultar"] as? Bool) ?? true
        var todas = anotaciones[n]?[id] ?? []
        if let s = senales[n]?[id] { todas.append(s) }
        for a in todas {
            a.shouldDisplay = !ocultar
            if let p = a.page { vista.pdf.annotationsChanged(on: p) }
        }
        pintarZonas()
        return ["ok": true]
    }

    /// {doc, pagina, x, y, ancho, alto}: esa zona de la página, como imagen al portapapeles (ver copiarRecorte)
    func recortar(_ c: [String: Any]) -> [String: Any] {
        guard let n = (c["doc"] as? NSNumber)?.intValue, docs[n] != nil, let z = MesaMac.zona(c) else {
            return ["ok": false, "codigo": "zona", "error": "No sé qué zona recortar."]
        }
        guard copiarRecorte(n, pagina: z.pagina, zona: z.zona) else {
            return ["ok": false, "codigo": "imagen", "error": "No he podido recortar esa zona."]
        }
        return ["ok": true]
    }

    /// Copia una zona de una página como imagen (PNG y TIFF, sin las marcas: para pegarla en GoodNotes o donde se quiera). La zona
    /// queda marcada y sale la tarjeta del recorte, abajo a la derecha, mientras la imagen siga en el portapapeles (como en Acrobat)
    @discardableResult
    private func copiarRecorte(_ n: Int, pagina k: Int, zona: NSRect) -> Bool {
        guard let documento = docs[n], let pagina = documento.page(at: k - 1) else { return false }
        let z = zona.intersection(pagina.bounds(for: .cropBox))
        guard !z.isNull, z.width >= 2, z.height >= 2, let imagen = MesaMac.imagen(de: pagina, z) else { return false }
        let tablero = NSPasteboard.general
        tablero.clearContents()
        tablero.setData(imagen.datos, forType: .png)
        if let tiff = NSBitmapImageRep(data: imagen.datos)?.tiffRepresentation { tablero.setData(tiff, forType: .tiff) }
        cambioRecorte = tablero.changeCount
        recorte = (n, k, z)
        zonaElegida = nil
        if let i = NSImage(data: imagen.datos) { vista.tarjeta.poner(i) }
        vista.conRecorte = true
        pintarZonas()
        vigilarPortapapeles()
        RegistroMesa.anotar("recorte doc=\(n) pág=\(k) \(imagen.ancho)×\(imagen.alto) px")
        return true
    }

    /// Mientras nadie copie otra cosa, lo recortado sigue marcado y la tarjeta, a la vista
    private func vigilarPortapapeles() {
        relojRecorte?.invalidate()
        relojRecorte = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if NSPasteboard.general.changeCount != self.cambioRecorte { self.olvidarRecorte() }
        }
    }

    private func olvidarRecorte() {
        relojRecorte?.invalidate()
        relojRecorte = nil
        recorte = nil
        vista.conRecorte = false
        pintarZonas()
    }

    private func olvidarZonaElegida() {
        guard zonaElegida != nil else { return }
        zonaElegida = nil
        pintarZonas()
    }

    /// Los recuadros a la vista, donde estén ahora (tras desplazarse o cambiar el zoom): el de lo seleccionado y el recortado (si
    /// es de este documento)
    private func pintarZonas() {
        var zonas: [NSRect] = []
        if vista.hayDocumento, let documento = vista.pdf.document {
            var todas: [(pagina: Int, zona: NSRect)] = []
            if let z = zonaElegida { todas.append(z) }
            if let r = recorte, r.doc == activo { todas.append((r.pagina, r.zona)) }
            for z in todas {
                guard let pagina = documento.page(at: z.pagina - 1) else { continue }
                zonas.append(vista.convert(vista.pdf.convert(z.zona, from: pagina), from: vista.pdf))
            }
        }
        vista.recuadro.zonas = zonas
        vista.recuadro.sobre = nil   // el del ratón, al moverse otra vez (tras desplazarse, cambiar el zoom o cambiar una marca)
        // la marca elegida: su contorno (si se ve: mientras se escribe encima de un cuadro de texto, no)
        var contorno: NSRect?
        var conAsa = false
        if vista.hayDocumento, let n = activo, let id = elegida, let xs = anotaciones[n]?[id], !xs.isEmpty, xs.allSatisfy({ $0.shouldDisplay }) {
            for a in xs {
                guard let pagina = a.page else { continue }
                let r = vista.convert(vista.pdf.convert(a.bounds, from: pagina), from: vista.pdf)
                contorno = contorno.map { $0.union(r) } ?? r
            }
            conAsa = xs.count == 1 && xs[0].type == "FreeText"
        }
        vista.recuadro.conAsa = conAsa
        vista.recuadro.elegida = contorno
    }

    /// Una zona de una página (espacio de la página) dibujada a 3 píxeles por punto, sobre blanco y sin anotaciones
    static func imagen(de pagina: PDFPage, _ zona: NSRect) -> (datos: Data, ancho: Int, alto: Int)? {
        let escala: CGFloat = 3
        let z = zona.applying(pagina.transform(for: .cropBox))   // como la dibuja draw(with:to:): girada y desde el origen de la caja
        guard z.width.isFinite, z.height.isFinite, z.width < 100_000, z.height < 100_000 else { return nil }
        let ancho = Int((z.width * escala).rounded()), alto = Int((z.height * escala).rounded())
        guard ancho > 0, alto > 0, ancho * alto <= 40_000_000, let espacio = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: ancho, height: alto, bitsPerComponent: 8, bytesPerRow: 0, space: espacio,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: ancho, height: alto))
        ctx.scaleBy(x: escala, y: escala)
        ctx.translateBy(x: -z.minX, y: -z.minY)
        let conAnotaciones = pagina.displaysAnnotations
        pagina.displaysAnnotations = false
        pagina.draw(with: .cropBox, to: ctx)
        pagina.displaysAnnotations = conAnotaciones
        guard let cg = ctx.makeImage(),
              let datos = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else { return nil }
        return (datos, ancho, alto)
    }

    /// {texto}: al portapapeles (Copiar con la cita: el texto lo compone la página)
    func alPortapapeles(_ c: [String: Any]) -> [String: Any] {
        let texto = c["texto"] as? String ?? ""
        guard !texto.isEmpty else { return ["ok": false, "codigo": "vacio", "error": "No hay nada que copiar."] }
        let tablero = NSPasteboard.general
        tablero.clearContents()
        tablero.setString(texto, forType: .string)
        return ["ok": true, "n": texto.count]
    }

    /// Guarda las marcas en el mismo PDF, como Acrobat: scripts/mesa_guardar.py, con el Python de ~/.tcee/mesa (PyMuPDF), las añade
    /// al final del fichero. {doc, poner: [marca…], quitar: [id…]}; contesta lo que conteste el script
    func guardar(_ c: [String: Any], raiz: URL, git: GitMac, listo: @escaping ([String: Any]) -> Void) {
        guard let n = (c["doc"] as? NSNumber)?.intValue, let url = docs[n]?.documentURL else {
            listo(["ok": false, "codigo": "doc", "error": "Ese documento ya no está abierto."])
            return
        }
        MesaMac.ejecutarGuardado(pdf: url, poner: c["poner"] as? [Any] ?? [], quitar: c["quitar"] as? [Any] ?? [], raiz: raiz,
                                 git: git, listo: listo)
    }

    /// scripts/mesa_guardar.py sobre un PDF, con el Python de ~/.tcee/mesa (PyMuPDF): {poner, quitar} al final del fichero.
    /// Contesta (en el hilo principal) lo que conteste el script. Desde la 0.50 también lo usa el visor propio
    /// (MesaLectura.guardar), con la copia «(copia Mesa)»
    static func ejecutarGuardado(pdf url: URL, poner: [Any], quitar: [Any], raiz: URL, git: GitMac,
                                 listo: @escaping ([String: Any]) -> Void) {
        let python = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee/mesa/bin/python")
        guard FileManager.default.isExecutableFile(atPath: python.path) else {
            listo(["ok": false, "codigo": "sin-instalar",
                   "error": "Falta lo que guarda en el PDF: ejecuta la tarea «Instalar o actualizar la app TCEE»."])
            return
        }
        let script = raiz.appendingPathComponent("main/scripts/mesa_guardar.py")
        let encargo: [String: Any] = ["pdf": url.path, "poner": poner, "quitar": quitar]
        let fichero = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tcee-mesa-\(UUID().uuidString).json")
        guard JSONSerialization.isValidJSONObject(encargo), let datos = try? JSONSerialization.data(withJSONObject: encargo),
              (try? datos.write(to: fichero)) != nil else {
            listo(["ok": false, "codigo": "encargo", "error": "No he podido preparar lo que hay que guardar."])
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let r = git.ejecutar([script.path, fichero.path], en: raiz, espera: 300, programa: python.path)
            try? FileManager.default.removeItem(at: fichero)
            let ultima = r.salida.split(separator: "\n").last.map(String.init) ?? ""
            var respuesta: [String: Any] = ["ok": false, "codigo": "script",
                                            "error": "No se ha podido guardar en el PDF. \(String(r.error.suffix(300)))"]
            if let d = ultima.data(using: .utf8), let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] {
                respuesta = j
            }
            DispatchQueue.main.async { listo(respuesta) }
        }
    }
}

final class Puente: NSObject, WKScriptMessageHandler {
    weak var web: WKWebView?
    weak var esquema: Esquema?   // para la carpeta de los audios del cante (op «onda»)
    let calendario = CalendarioMac()
    let git: GitMac
    let cuenta: CuentaGitHub
    let onda = OndaAudio()
    let mesa = MesaMac()
    /// El visor de prueba con PDFium (0.19, F2): la Mesa lo usa si la página lo pide al cargarse (mesaReiniciar {motor})
    let lectura = MesaLectura()
    private var pdfium = false
    private var sincronizando = false
    /// 0.52: lo que se puede deshacer y rehacer en la Mesa (mesaHistorial, de la página): Edición › Deshacer y Rehacer
    /// (Delegado.validateMenuItem)
    private(set) var historialMesa = HistorialMesa()

    init(raiz: URL) {
        let c = CuentaGitHub(raiz: raiz)
        cuenta = c
        git = GitMac(raiz: raiz, cuenta: c)
        super.init()
        lectura.anotar = { texto in RegistroMesa.anotar(texto) }
        lectura.avisar = { [weak self] datos in self?.mesa.avisar(datos) }
        // 0.48 (F4): la paleta y el menú de la Mesa, también en el visor propio (lo pulsado va a la página como con MesaMac)
        lectura.controles = ControlesDeLaMesa(avisar: { [weak self] datos in self?.mesa.avisar(datos) })
    }

    /// Lo de git, fuera del hilo principal (git puede tardar) y con la respuesta de vuelta en él
    private func enSegundoPlano(_ id: Int, _ trabajo: @escaping () -> [String: Any]) {
        DispatchQueue.global(qos: .userInitiated).async {
            let r = trabajo()
            DispatchQueue.main.async { self.contestar(id, r) }
        }
    }

    func userContentController(_ controlador: WKUserContentController, didReceive mensaje: WKScriptMessage) {
        guard let cuerpo = mensaje.body as? [String: Any], let op = cuerpo["op"] as? String else { return }
        let id = (cuerpo["id"] as? NSNumber)?.intValue ?? 0
        switch op {
        case "estado":
            contestar(id, calendario.estado())
        case "permiso":
            calendario.pedirPermiso {
                DispatchQueue.main.async {
                    self.calendario.renovar()
                    self.contestar(id, self.calendario.estado())
                }
            }
        case "publicar":
            contestar(id, calendario.publicar(cuerpo))
        case "citas":
            contestar(id, calendario.citas(cuerpo))
        case "calendarios":
            contestar(id, calendario.calendarios())
        case "ajustes":
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                _ = NSWorkspace.shared.open(url)
            }
            contestar(id, ["ok": true])
        case "info":
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
            contestar(id, ["ok": true, "version": version, "raiz": git.raiz.path])
        case "gitEstado":
            let g = git
            enSegundoPlano(id) { g.estado() }
        case "gitRemoto":
            let g = git
            enSegundoPlano(id) { g.remoto() }
        case "gitHistorial":
            let g = git
            enSegundoPlano(id) { g.historial(cuerpo) }
        case "gitVersion":
            let g = git
            enSegundoPlano(id) { g.version(cuerpo) }
        case "gitAutoria":
            let g = git
            enSegundoPlano(id) { g.autoria(cuerpo) }
        case "githubCuenta":
            let c = cuenta
            enSegundoPlano(id) { c.info() }
        case "githubVincular":
            let c = cuenta
            enSegundoPlano(id) { c.vincular() }
        case "githubCancelar":
            let c = cuenta
            enSegundoPlano(id) { c.cancelar() }
        case "githubDesvincular":
            let c = cuenta
            enSegundoPlano(id) { c.desvincular() }
        case "gitSincronizar":
            if sincronizando {
                contestar(id, ["ok": false, "codigo": "ocupado", "error": "Ya se está sincronizando."])
                return
            }
            sincronizando = true
            let g = git
            DispatchQueue.global(qos: .userInitiated).async {
                let r = g.sincronizar()
                DispatchQueue.main.async {
                    self.sincronizando = false
                    self.contestar(id, r)
                }
            }
        case "onda":
            // forma de onda de un audio del cante (0.6): solo el nombre de un fichero de su carpeta, como tcee://tcee/audio/
            let nombre = cuerpo["fichero"] as? String ?? ""
            let ext = (nombre as NSString).pathExtension.lowercased()
            guard !nombre.isEmpty, !nombre.contains("/"), !nombre.hasPrefix("."),
                  ["m4a", "mp4", "mp3", "wav", "aac", "caf", "aif", "aiff"].contains(ext),
                  let carpeta = esquema?.carpetaAudio() else {
                contestar(id, ["ok": false, "codigo": "nombre", "error": "No es un audio del cante."])
                return
            }
            let o = onda
            let fichero = carpeta.appendingPathComponent(nombre)
            enSegundoPlano(id) { o.calcular(fichero) }
        case "menuAtajos":
            // los atajos del menú que también son atajos de la página (0.7, main/APP.md §19): TCEE › Ajustes…, Visualización ›
            // Mostrar u ocultar el menú lateral y Visualización › Recargar. {menu: {ajustes: {tecla, mods}, menuLateral: …,
            // recargar: …}}: tecla, el carácter de NSMenuItem.keyEquivalent («» deja la orden sin atajo); mods, de «ctrl», «alt»,
            // «shift» y «meta». La página manda los de ahora al abrirse (los de fábrica) y cada vez que cambia uno.
            let pedidos = cuerpo["menu"] as? [String: Any] ?? [:]
            let acciones: [String: Selector] = [
                "ajustes": #selector(Delegado.abrirAjustes(_:)),
                "menuLateral": #selector(Delegado.alternarMenu(_:)),
                "recargar": #selector(Delegado.recargar(_:)),
            ]
            var hechos = 0
            func recorrer(_ menu: NSMenu) {
                for elemento in menu.items {
                    if let sub = elemento.submenu { recorrer(sub) }
                    guard let accion = elemento.action else { continue }
                    for (clave, sel) in acciones where accion == sel {
                        guard let d = pedidos[clave] as? [String: Any] else { continue }
                        var mascara: NSEvent.ModifierFlags = []
                        for m in d["mods"] as? [String] ?? [] {
                            switch m {
                            case "meta": mascara.insert(.command)
                            case "ctrl": mascara.insert(.control)
                            case "alt": mascara.insert(.option)
                            case "shift": mascara.insert(.shift)
                            default: break
                            }
                        }
                        elemento.keyEquivalent = d["tecla"] as? String ?? ""
                        elemento.keyEquivalentModifierMask = mascara
                        hechos += 1
                    }
                }
            }
            if let menu = NSApp.mainMenu { recorrer(menu) }
            contestar(id, ["ok": true, "hechos": hechos])
        // la Mesa (0.8, main/APP.md §21): el documento de la Mesa lo lleva MesaMac; «doc» es el número de cada documento abierto
        // La Mesa (0.8–0.18: MesaMac, con PDFKit). Desde la 0.19, con el visor de prueba elegido en Ajustes › Mesa, las órdenes de
        // leer van a MesaLectura (PDFium); las de buscar y marcar aún no están en él (VISOR.md §6)
        case "mesaAbrir":
            if pdfium {
                lectura.abrir(cuerpo, raiz: git.raiz) { r in self.contestar(id, r) }
            } else {
                mesa.abrir(cuerpo, raiz: git.raiz) { r in self.contestar(id, r) }
            }
        case "mesaMostrar":
            let n = (cuerpo["doc"] as? NSNumber)?.intValue ?? 0
            contestar(id, pdfium ? lectura.mostrar(n) : mesa.mostrar(n))
        case "mesaCerrar":
            let n = (cuerpo["doc"] as? NSNumber)?.intValue ?? 0
            contestar(id, pdfium ? lectura.cerrar(n) : mesa.cerrar(n))
        case "mesaMarco":
            contestar(id, pdfium ? lectura.marco(cuerpo) : mesa.marco(cuerpo))
        case "mesaIr":
            contestar(id, pdfium ? lectura.ir(cuerpo) : mesa.ir(cuerpo))
        case "mesaBuscar":
            // 0.29: con el visor de prueba contesta al acabar de recorrer el documento (en la cola del motor)
            if pdfium {
                lectura.buscar(cuerpo) { r in self.contestar(id, r) }
            } else {
                contestar(id, mesa.buscar(cuerpo))
            }
        case "mesaSiguiente":
            contestar(id, pdfium ? lectura.siguienteHallado(cuerpo) : mesa.siguienteHallado(cuerpo))
        case "mesaDesplazar":
            contestar(id, pdfium ? lectura.desplazar(cuerpo) : mesa.desplazar(cuerpo))
        case "mesaVolver":
            // 0.47: Volver y Adelante tras seguir un enlace (órdenes mesa.volver y mesa.adelante de la página)
            contestar(id, pdfium ? lectura.volver(cuerpo) : mesa.volver(cuerpo))
        case "mesaZoom":
            contestar(id, pdfium ? lectura.zoom(cuerpo) : mesa.zoom(cuerpo))
        case "mesaCopiar":
            // 0.44: con el visor de prueba, lo seleccionado se copia con la regla de Copiar.swift (en la cola del motor)
            if pdfium {
                lectura.copiar { r in self.contestar(id, r) }
            } else {
                contestar(id, mesa.copiar())
            }
        case "mesaReiniciar":
            // el motor para esta carga de la página (0.19): el de Apple o el de prueba con PDFium, si la app lo trae
            let pide = (cuerpo["motor"] as? String) == "pdfium"
            pdfium = pide && MotorPDFium.disponible
            // 0.37: el lienzo del visor de prueba; desde la 0.39, por capas salvo que se pida el de antes ("ahora")
            let capas = MesaLectura.lienzoPorCapas(cuerpo["lienzo"] as? String)
            lectura.ponerLienzo(porCapas: capas)
            _ = lectura.reiniciar()
            historialMesa = HistorialMesa()     // 0.52: la página empieza sin nada que deshacer
            var r = mesa.reiniciar()
            r["motor"] = pdfium ? "pdfium" : "apple"
            r["lienzo"] = capas ? "capas" : "ahora"
            if pide && !pdfium { r["aviso"] = "Esta app se fabricó sin PDFium: la Mesa sigue con el visor de Apple." }
            var linea = "motor de la Mesa: \(pdfium ? "PDFium (visor de prueba)" : "Apple")"
            if pdfium { linea += capas ? "; lienzo por capas" : "; lienzo de antes (de reserva)" }
            RegistroMesa.anotar(linea)
            contestar(id, r)
        case "mesaElegir":
            mesa.elegir(en: web?.window) { r in self.contestar(id, r) }
        // las marcas (0.9): las dibuja MesaMac en el documento abierto; las guarda en el mismo PDF scripts/mesa_guardar.py
        case "mesaMarcar":
            contestar(id, pdfium ? lectura.marcar(cuerpo) : mesa.marcar(cuerpo))          // 0.49: también en el de prueba
        case "mesaQuitarMarca":
            contestar(id, pdfium ? lectura.quitarMarca(cuerpo) : mesa.quitarMarca(cuerpo))
        case "mesaOcultarMarca":
            contestar(id, pdfium ? lectura.ocultarMarca(cuerpo) : mesa.ocultarMarca(cuerpo))     // 0.51: también el visor propio
        // 0.52: deshacer y rehacer las marcas (el historial es de la página, mesa.js), solo con el visor propio, como ⌘S
        case "mesaRestaurarMarca":
            contestar(id, pdfium ? lectura.restaurarMarca(cuerpo) : Puente.soloVisorPropio)
        case "mesaDestacar":
            contestar(id, pdfium ? lectura.destacar(cuerpo) : Puente.soloVisorPropio)
        case "mesaHistorial":
            historialMesa = HistorialMesa(cuerpo)
            contestar(id, ["ok": true])
        case "mesaMenu":
            contestar(id, pdfium ? lectura.ponerMenu(cuerpo) : mesa.ponerMenu(cuerpo))              // 0.48: también en el de prueba
        case "mesaHerramienta":
            contestar(id, pdfium ? lectura.ponerHerramienta(cuerpo) : mesa.ponerHerramienta(cuerpo))
        case "mesaSeleccion":
            contestar(id, pdfium ? lectura.quitarSeleccion() : mesa.quitarSeleccion())     // 0.40: también en el de prueba
        case "mesaRecortar":
            if pdfium {
                // 0.53: también con el visor propio; contesta al acabar de dibujar la zona (en la cola del motor)
                lectura.recortar(cuerpo) { r in self.contestar(id, r) }
            } else {
                contestar(id, mesa.recortar(cuerpo))
            }
        case "mesaPortapapeles":
            contestar(id, mesa.alPortapapeles(cuerpo))
        case "mesaGuardar":
            if pdfium {
                // 0.50: el visor propio guarda, de prueba, en una copia «(copia Mesa)» junto al original, que no se toca
                let g = git
                lectura.guardar(cuerpo, ejecutar: { pdf, poner, quitar, hecho in
                    MesaMac.ejecutarGuardado(pdf: pdf, poner: poner, quitar: quitar, raiz: g.raiz, git: g, listo: hecho)
                }, listo: { r in self.contestar(id, r) })
            } else {
                mesa.guardar(cuerpo, raiz: git.raiz, git: git) { r in self.contestar(id, r) }
            }
        default:
            contestar(id, ["ok": false, "codigo": "op", "error": "La app no sabe hacer «\(op)»."])
        }
    }

    /// 0.52: lo que contesta el visor de Apple a lo que solo hace el visor propio
    static let soloVisorPropio: [String: Any] = ["ok": false, "codigo": "motor",
        "error": "Deshacer y rehacer las marcas, de momento, solo con el visor propio (Ajustes › Mesa)."]

    private func contestar(_ id: Int, _ datos: [String: Any]) {
        var respuesta = datos
        respuesta["id"] = id
        guard JSONSerialization.isValidJSONObject(respuesta),
              let json = try? JSONSerialization.data(withJSONObject: respuesta),
              let texto = String(data: json, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.Nativo && window.Nativo.respuesta(\(texto))", completionHandler: nil)
    }
}

final class Delegado: NSObject, NSApplicationDelegate, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate {
    var ventana: NSWindow!
    var web: WKWebView!
    var esquema: Esquema!   // se guarda aquí para que viva tanto como la app
    var puente: Puente!

    func applicationDidFinishLaunching(_ aviso: Notification) {
        Fallos.vigilar()
        let configuracion = WKWebViewConfiguration()
        esquema = Esquema(raiz: Delegado.carpetaTCEE())
        configuracion.setURLSchemeHandler(esquema, forURLScheme: "tcee")
        puente = Puente(raiz: Delegado.carpetaTCEE())
        puente.esquema = esquema
        configuracion.userContentController.add(puente, name: "tcee")
        configuracion.preferences.setValue(true, forKey: "developerExtrasEnabled")   // inspector: clic derecho › Inspeccionar

        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1280, height: 820), configuration: configuracion)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.setValue(false, forKey: "drawsBackground")   // sin destello blanco al abrir en modo oscuro
        if #available(macOS 13.3, *) { web.isInspectable = true }
        puente.web = web

        ventana = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 820),
                           styleMask: [.titled, .closable, .miniaturizable, .resizable],
                           backing: .buffered, defer: false)
        ventana.isReleasedWhenClosed = false   // la ventana la guarda esta clase: sin esto, cerrarla la liberaría dos veces
        ventana.delegate = self                // 0.50.1: el botón rojo pregunta antes si hay marcas sin guardar (windowShouldClose)
        ventana.title = "TCEE"
        ventana.titleVisibility = .hidden
        ventana.titlebarAppearsTransparent = true
        // la franja de arriba (la de los botones de la ventana) con el mismo color que el papel de la app
        ventana.backgroundColor = NSColor(name: nil) { apariencia in
            apariencia.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(srgbRed: 0.098, green: 0.098, blue: 0.106, alpha: 1)
                : NSColor(srgbRed: 0.984, green: 0.984, blue: 0.980, alpha: 1)
        }
        ventana.minSize = NSSize(width: 880, height: 560)
        // la página llena la ventana; la vista de la Mesa va encima de ella, donde la página diga (0.8)
        let contenedor = NSView(frame: NSRect(x: 0, y: 0, width: 1280, height: 820))
        web.frame = contenedor.bounds
        web.autoresizingMask = [.width, .height]
        contenedor.addSubview(web)
        ventana.contentView = contenedor
        puente.mesa.colocar(en: contenedor, web: web, ventana: ventana)
        puente.lectura.vista.desplazamiento.backgroundColor = EstiloMesa.papel   // el visor de prueba (0.19), oculto hasta que se use
        puente.lectura.miniaturas.fondo = EstiloMesa.papel                       // y sus miniaturas (0.28), en el panel lateral
        puente.lectura.colocar(en: contenedor, web: web)
        ventana.initialFirstResponder = web   // el teclado, para la página (ya no es ella la vista de la ventana, sino su contenedor)
        if !ventana.setFrameUsingName("TCEE.ventana") { ventana.center() }
        _ = ventana.setFrameAutosaveName("TCEE.ventana")
        ventana.makeKeyAndOrderFront(nil)
        _ = ventana.makeFirstResponder(web)

        NSApp.mainMenu = Delegado.menu()
        if let inicio = URL(string: "tcee://tcee/app/index.html") { web.load(URLRequest(url: inicio)) }
        NSApp.activate(ignoringOtherApps: true)
        // 0.36, de prueba (en F5, fuera): la prueba fija del visor, sola tras cada instalación (el instalador deja la marca);
        // desde la 0.36.1, a los 15 s, con lo del arranque de la app ya hecho
        if PruebaFija.tomarPendiente() {
            RegistroMesa.anotar("prueba fija: pendiente tras la instalación; empieza en 15 s")
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.lanzarPruebaFija() }
        }
    }

    /// 0.36, de prueba (en F5, fuera): la prueba fija del visor (Visor/PruebaFija.swift; VISOR.md §9, «Prueba fija»), en su
    /// panel y con un MesaLectura suyo; una cada vez
    private var pruebaFija: PruebaFija?

    @objc func lanzarPruebaFija(_ emisor: Any? = nil) {
        guard pruebaFija == nil else {
            RegistroMesa.anotar("prueba fija: ya hay una en marcha")
            return
        }
        let version = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "¿?"
        // 0.37: los dos lienzos, uno detrás de otro, en la misma pasada; desde la 0.42, a petición del usuario, solo el por
        // capas, el de siempre (el de antes ya no decide nada y doblaba el rato)
        empezarPruebaFija(version: version, lienzos: [PruebaFija.lienzoPorCapas])
    }

    private func empezarPruebaFija(version: String, lienzos: [String]) {
        guard let lienzo = lienzos.first else { return }
        let prueba = PruebaFija(version: version, lienzo: lienzo) { texto in RegistroMesa.anotar(texto) }
        pruebaFija = prueba
        RegistroMesa.anotar("prueba fija \(version): empieza (lienzo \(lienzo))")
        let resto = Array(lienzos.dropFirst())
        prueba.empezar { [weak self] in
            guard let self = self else { return }
            self.pruebaFija = nil
            guard !resto.isEmpty else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                guard let self = self, self.pruebaFija == nil else { return }
                self.empezarPruebaFija(version: version, lienzos: resto)
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    // MARK: - Salir o recargar con marcas sin guardar (0.50.1)
    // El usuario (21/12/2026): «El aviso no sale cuando se cierra la APP, por lo que los cambios no quedan guardados y esto no
    // puede suceder. Debería salir el mismo aviso y volver al Gadget Mesa con el aviso». Antes de salir (⌘Q, el Dock, apagar
    // el Mac o cerrar la sesión: applicationShouldTerminate; el botón rojo: windowShouldClose, y luego se sale) o de recargar
    // (⌘R), se le pregunta a la página si en la Mesa hay marcas sin guardar (PantallaMesa.hayCambios, 3 s como mucho) y, si
    // las hay, ella hace la misma pregunta que al cerrar una pestaña, en la Mesa y una por documento (PantallaMesa.antesDeSalir,
    // sin límite de tiempo: decide el usuario). Si la página no contesta, pregunta la app (preguntarSinPagina). Fuera, para la
    // fase de producción (VISOR.md §2): el instalador cierra la app sin preguntar (pkill) y no hay guardado automático ni
    // recuperación tras una caída

    /// Una pregunta abierta: otro ⌘Q, el botón rojo o ⌘R, mientras tanto, no hacen nada
    private var preguntandoSalida = false
    /// Ya se ha preguntado y el usuario sigue: se sale sin volver a preguntar
    private var salidaConfirmada = false
    /// La consulta de hayCambios en curso: lo que llega tarde (la respuesta tras los 3 s, o el reloj tras la respuesta) no cuenta
    private var consultaSalida = 0
    static let jsHayCambios = "!!(window.PantallaMesa && window.PantallaMesa.hayCambios && window.PantallaMesa.hayCambios())"

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if salidaConfirmada { return .terminateNow }
        if preguntandoSalida {
            RegistroMesa.anotar("app: salir, ya hay una pregunta abierta: no se hace nada")
            return .terminateCancel
        }
        preguntarAntesDe("salir", origen: "⌘Q, el Dock o el Mac") { seguir in
            if seguir { self.salidaConfirmada = true }
            NSApp.reply(toApplicationShouldTerminate: seguir)
        }
        return .terminateLater
    }

    /// El botón rojo (y Ventana › Cerrar): cerrar la ventana cierra la app (applicationShouldTerminateAfterLastWindowClosed), así
    /// que la ventana no se cierra mientras se pregunta (la página tiene que seguir a la vista) y, si se sigue, se sale
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard sender === ventana, !salidaConfirmada else { return true }
        if preguntandoSalida {
            RegistroMesa.anotar("app: salir, ya hay una pregunta abierta: no se hace nada")
            return false
        }
        preguntarAntesDe("salir", origen: "botón rojo") { seguir in
            guard seguir else { return }
            self.salidaConfirmada = true
            NSApp.terminate(nil)
        }
        return false
    }

    /// Lo anotado en mesa.log, escrito antes de que acabe la app (la cola del registro escribe aparte)
    func applicationWillTerminate(_ aviso: Notification) { RegistroMesa.esperar() }

    /// motivo: "salir" o "recargar" (lo que dice la pregunta); origen, para el registro (solo palabras, nunca nombres de
    /// documentos). `listo(true)`: se sigue
    private func preguntarAntesDe(_ motivo: String, origen: String, _ listo: @escaping (Bool) -> Void) {
        preguntandoSalida = true
        consultaSalida += 1
        let n = consultaSalida
        let acabar: (Bool, String) -> Void = { seguir, como in
            self.preguntandoSalida = false
            RegistroMesa.anotar("app: \(motivo) (\(origen)), \(como)")
            listo(seguir)
        }
        // si en 3 s la página no contesta (colgada o sin cargar), pregunta la app
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            guard self.consultaSalida == n else { return }
            self.consultaSalida += 1
            self.preguntarSinPagina(motivo, "la página no contesta en 3 s", acabar)
        }
        web.evaluateJavaScript(Delegado.jsHayCambios) { valor, error in
            guard self.consultaSalida == n else { return }
            self.consultaSalida += 1
            guard error == nil, let hay = valor as? Bool else {
                self.preguntarSinPagina(motivo, "la página no sabe si hay cambios", acabar)
                return
            }
            if hay {
                self.preguntarEnLaMesa(motivo, acabar)
            } else {
                acabar(true, "sin marcas sin guardar: sigue")
            }
        }
    }

    /// La pregunta de la Mesa (mesa.js, antesDeSalir): en la Mesa, con cada documento con cambios delante; contesta cuando el
    /// usuario ha decidido en todos (true) o ha cancelado (false). Si la página falla, pregunta la app
    private func preguntarEnLaMesa(_ motivo: String, _ acabar: @escaping (Bool, String) -> Void) {
        traerVentana()
        web.callAsyncJavaScript("return await window.PantallaMesa.antesDeSalir(motivo)", arguments: ["motivo": motivo],
                                in: nil, in: .page) { resultado in
            switch resultado {
            case .success(let v):
                let seguir = (v as? Bool) == true
                acabar(seguir, seguir ? "preguntado en la Mesa: sigue" : "preguntado en la Mesa: cancelado")
            case .failure:
                self.preguntarSinPagina(motivo, "la pregunta de la Mesa ha fallado", acabar)
            }
        }
    }

    /// Sin respuesta de la página: la app pregunta si se sigue igualmente, avisando de que las marcas sin guardar de la Mesa,
    /// si las hay, se perderían. Cancelar es lo que hace ↩
    private func preguntarSinPagina(_ motivo: String, _ porque: String, _ acabar: @escaping (Bool, String) -> Void) {
        traerVentana()
        let salir = motivo == "salir"
        let alerta = NSAlert()
        alerta.alertStyle = .warning
        alerta.messageText = salir ? "¿Salir de TCEE igualmente?" : "¿Recargar TCEE igualmente?"
        alerta.informativeText = "No se ha podido saber si en la Mesa hay marcas sin guardar. Si las hay, se pierden al "
            + (salir ? "cerrar la app." : "recargar la app.")
        alerta.addButton(withTitle: "Cancelar")
        let seguir = alerta.addButton(withTitle: salir ? "Salir" : "Recargar")
        seguir.hasDestructiveAction = true
        alerta.beginSheetModal(for: ventana) { respuesta in
            let si = respuesta == .alertSecondButtonReturn
            acabar(si, "\(porque): \(si ? "el usuario sigue" : "cancelado")")
        }
    }

    /// La ventana, delante y a la vista (minimizada, oculta o con la app detrás, al salir desde el Dock o al apagar el Mac),
    /// para que se vea la pregunta
    private func traerVentana() {
        if NSApp.isHidden { NSApp.unhide(nil) }
        if ventana.isMiniaturized { ventana.deminiaturize(nil) }
        ventana.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Carpeta TCEE: la que dejó el instalador; si no hay, ~/TCEE
    static func carpetaTCEE() -> URL {
        if let ruta = Bundle.main.object(forInfoDictionaryKey: "TCEERaiz") as? String, !ruta.isEmpty {
            return URL(fileURLWithPath: ruta, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("TCEE", isDirectory: true)
    }

    /// Visualización › Recargar (⌘R). Desde la 0.50.1, antes pregunta si hay marcas sin guardar en la Mesa (preguntarAntesDe)
    @objc func recargar(_ emisor: Any?) {
        guard !preguntandoSalida else {
            RegistroMesa.anotar("app: recargar, ya hay una pregunta abierta: no se hace nada")
            return
        }
        preguntarAntesDe("recargar", origen: "⌘R") { seguir in
            if seguir { self.web.reloadFromOrigin() }
        }
    }

    /// Visualización › Mostrar u ocultar el menú lateral (⌥S; queda solo el botón del menú): lo hace la página (app.js, App.alternarMenu)
    @objc func alternarMenu(_ emisor: Any?) {
        web.evaluateJavaScript("window.App && window.App.alternarMenu && window.App.alternarMenu()", completionHandler: nil)
    }

    /// Edición › Deshacer (⌘Z) y Rehacer (⇧⌘Z), desde la 0.52. Con la Mesa (visor propio) a la vista y sin escribir en un
    /// campo, deshacen y rehacen las marcas de la pestaña (PantallaMesa.deshacer y rehacer, mesa.js), con el nombre del paso
    /// en el menú (validateMenuItem); si no, lo escrito en la página, como siempre: undo: y redo: por la cadena de respuesta
    /// (la de WKWebView). ⌘Z en la Mesa lo coge antes la página (mesa.js, tecla): aquí llega solo con el ratón o si la
    /// página no lo quiere
    @objc func deshacerMenu(_ emisor: Any?) { deshacerORehacer(rehacer: false, emisor) }
    @objc func rehacerMenu(_ emisor: Any?) { deshacerORehacer(rehacer: true, emisor) }

    private func deshacerORehacer(rehacer: Bool, _ emisor: Any?) {
        let comoSiempre = { _ = NSApp.sendAction(Selector((rehacer ? "redo:" : "undo:")), to: nil, from: emisor) }
        guard puente?.historialMesa.activo == true, let web = web else { comoSiempre(); return }
        let orden = rehacer ? "rehacer" : "deshacer"
        web.evaluateJavaScript("!!(window.PantallaMesa && window.PantallaMesa.\(orden) && window.PantallaMesa.\(orden)())") { r, _ in
            if (r as? Bool) != true { comoSiempre() }   // no le tocaba a la Mesa (la página lo sabe mejor que lo publicado)
        }
    }

    /// Pruebas › Fingir aviso de memoria (⌃⌥⌘M) y aviso grave (⌃⌥⇧⌘M), 0.23, de prueba (en F5, fuera): R4 del visor de
    /// prueba sin tener que dejar el Mac sin memoria (VISOR.md §9)
    @objc func fingirAvisoMemoria(_ emisor: Any?) { puente?.lectura.avisoMemoria(grave: false, fingido: true) }
    @objc func fingirAvisoGrave(_ emisor: Any?) { puente?.lectura.avisoMemoria(grave: true, fingido: true) }

    /// TCEE › Ajustes… (⌘,): la ventanita de ajustes de la página (ajustes.js), en la pestaña de la sección a la vista
    @objc func abrirAjustes(_ emisor: Any?) {
        web.evaluateJavaScript("window.App && window.App.abrirAjustes && window.App.abrirAjustes()", completionHandler: nil)
    }

    // <input type="file"> de la página: el panel de abrir de macOS. La app solo lee lo elegido; no lo mueve ni lo cambia
    func webView(_ webView: WKWebView, runOpenPanelWith parametros: WKOpenPanelParameters,
                 initiatedByFrame marco: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = parametros.allowsMultipleSelection
        panel.beginSheetModal(for: ventana) { respuesta in
            completionHandler(respuesta == .OK ? panel.urls : nil)
        }
    }

    // Los enlaces a internet se abren en el navegador, nunca dentro de la app
    func webView(_ webView: WKWebView, decidePolicyFor accion: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = accion.request.url, let protocolo = url.scheme, protocolo == "http" || protocolo == "https" {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        // un fichero soltado sobre la página no se abre en la ventana (la app dejaría de verse): eso lo hace la Mesa (0.8.1)
        if let url = accion.request.url, url.isFileURL {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    static func menu() -> NSMenu {
        let principal = NSMenu()
        func submenu(_ titulo: String, _ elementos: [NSMenuItem]) {
            let contenedor = NSMenuItem()
            let menu = NSMenu(title: titulo)
            for elemento in elementos { menu.addItem(elemento) }
            contenedor.submenu = menu
            principal.addItem(contenedor)
        }
        func elemento(_ titulo: String, _ accion: Selector?, _ tecla: String,
                      _ modificadores: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let e = NSMenuItem(title: titulo, action: accion, keyEquivalent: tecla)
            e.keyEquivalentModifierMask = modificadores
            return e
        }
        submenu("TCEE", [
            elemento("Acerca de TCEE", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""),
            NSMenuItem.separator(),
            elemento("Ajustes…", #selector(Delegado.abrirAjustes(_:)), ","),
            NSMenuItem.separator(),
            elemento("Ocultar TCEE", #selector(NSApplication.hide(_:)), "h"),
            elemento("Ocultar las demás", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            NSMenuItem.separator(),
            elemento("Salir de TCEE", #selector(NSApplication.terminate(_:)), "q"),
        ])
        submenu("Edición", [
            // 0.52: con el nombre de lo que se deshace en la Mesa (Delegado.validateMenuItem); fuera de ella, undo: y redo:
            elemento("Deshacer", #selector(Delegado.deshacerMenu(_:)), "z"),
            elemento("Rehacer", #selector(Delegado.rehacerMenu(_:)), "z", [.command, .shift]),
            NSMenuItem.separator(),
            elemento("Cortar", #selector(NSText.cut(_:)), "x"),
            elemento("Copiar", #selector(NSText.copy(_:)), "c"),
            elemento("Pegar", #selector(NSText.paste(_:)), "v"),
            elemento("Seleccionar todo", #selector(NSText.selectAll(_:)), "a"),
        ])
        submenu("Visualización", [
            elemento("Mostrar u ocultar el menú lateral", #selector(Delegado.alternarMenu(_:)), "s", [.option]),
            NSMenuItem.separator(),
            elemento("Recargar", #selector(Delegado.recargar(_:)), "r"),
            elemento("Pantalla completa", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]),
        ])
        submenu("Ventana", [
            elemento("Minimizar", #selector(NSWindow.performMiniaturize(_:)), "m"),
            elemento("Cerrar", #selector(NSWindow.performClose(_:)), "w"),
        ])
        // 0.23, de prueba (en F5, fuera): fingir los avisos de memoria de macOS para probar R4 en el visor de prueba; 0.36, la
        // prueba fija del visor
        submenu("Pruebas", [
            elemento("Fingir aviso de memoria", #selector(Delegado.fingirAvisoMemoria(_:)), "m", [.command, .option, .control]),
            elemento("Fingir aviso grave de memoria", #selector(Delegado.fingirAvisoGrave(_:)), "m",
                     [.command, .option, .control, .shift]),
            NSMenuItem.separator(),
            elemento("Prueba fija del visor", #selector(Delegado.lanzarPruebaFija(_:)), ""),
        ])
        return principal
    }
}

/// 0.52: Edición › Deshacer y Rehacer. Con la Mesa a la vista (lo dice la página: mesaHistorial), «Deshacer Resaltar» o, sin
/// nada que deshacer, «Deshacer», apagado; fuera de ella, lo de siempre: encendido si lo escrito en la página se puede deshacer
/// (el gestor de deshacer de la ventana, donde lo apunta WKWebView). Lo demás del menú, encendido, como sin este método
extension Delegado: NSMenuItemValidation {
    func validateMenuItem(_ elemento: NSMenuItem) -> Bool {
        let rehacer: Bool
        switch elemento.action {
        case #selector(Delegado.deshacerMenu(_:))?: rehacer = false
        case #selector(Delegado.rehacerMenu(_:))?: rehacer = true
        default: return true
        }
        let h = puente?.historialMesa ?? HistorialMesa()
        if h.activo {
            let nombre = rehacer ? h.rehacer : h.deshacer
            elemento.title = HistorialMesa.titulo(rehacer: rehacer, nombre: nombre)
            return !nombre.isEmpty
        }
        elemento.title = HistorialMesa.titulo(rehacer: rehacer, nombre: "")
        guard let gestor = NSApp.keyWindow?.firstResponder?.undoManager else { return false }
        return rehacer ? gestor.canRedo : gestor.canUndo
    }
}

// Arranque. Todo corre en el hilo principal (@MainActor), como pide AppKit. NSApplication guarda el delegado sin retenerlo:
// withExtendedLifetime lo mantiene vivo mientras la app esté abierta.
@main
enum Arranque {
    @MainActor static func main() {
        let aplicacion = NSApplication.shared
        let delegado = Delegado()
        aplicacion.delegate = delegado
        aplicacion.setActivationPolicy(.regular)
        withExtendedLifetime(delegado) { aplicacion.run() }
    }
}
