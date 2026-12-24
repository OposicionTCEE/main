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
// 0.55 (F5): solo el visor propio. Fuera el visor de Apple (VistaMesa, PDFMesa, RecuadroMesa, las anotaciones de PDFKit y casi
// todo MesaMac, que se queda con lo que no es del visor: el aviso a la página, el panel de abrir, el portapapeles de «Copiar
// con la cita» y el guardado con mesa_guardar.py), sus medidas (PaginaMedida, DelegadoMedidas, el modo de medida, probarPDFium
// con su línea «pdfium»), el menú Pruebas (los avisos de memoria fingidos y la prueba fija) y la elección del lienzo. Todas las
// órdenes de la Mesa van a MesaLectura; mesaReiniciar admite aún {motor, lienzo}, que ya no cambian nada, y, si la app se
// fabricó sin PDFium, la Mesa contesta que no puede abrir PDF y por qué (VISOR.md §1 y §6).
import Cocoa
import Security
import WebKit
import EventKit
import AVFoundation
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
// El PDF de la Mesa: el visor propio (Visor/MesaLectura.swift, con PDFium) en una vista nativa encima del hueco que deja la
// página (mesa.js); hasta la 0.54, también el de Apple (PDFKit, VistaMesa), que se quitó en F5. La página manda dónde está el
// hueco y si se ve («mesaMarco»); el teclado se queda en la página, que manda aquí las flechas, ⌘C y el zoom. Lo que pasa aquí
// (la página a la vista, los ficheros soltados encima, lo que se selecciona y lo que se pulsa) se le cuenta con
// PantallaMesa.evento({tipo, …}) (MesaMac.avisar).
// Marcas (0.9–0.10, main/APP.md §21): anotaciones normales del PDF (resaltado, subrayado, tachado, cuadro de texto y nota, con el
// comentario dentro), como en Acrobat. Qué marcas hay lo decide la página, que las manda con «mesaMarcar». Las guarda en el PDF
// scripts/mesa_guardar.py (PyMuPDF, añadiendo al final del fichero, como Acrobat): nunca se reescribe el fichero entero.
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
/// mismos que tenía el visor de Apple (hasta la 0.54), puestos en la capa de controles del visor. Lo que se pulsa se cuenta a
/// la página («herramienta» y «menu», con MesaMac.avisar); el botón con el ratón encima se calcula aquí
final class ControlesDeLaMesa: ControlesMesa {
    private let paletaMesa = PaletaMesa(frame: .zero)
    private let menuMesa = MenuMesa(frame: .zero)
    private let tarjetaRecorte = TarjetaRecorte(frame: .zero)     // 0.53: la del recorte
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

    // 0.53: la tarjeta del recorte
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

/// La tarjetita del recorte, abajo a la derecha (como la de Acrobat): la imagen y «Copiado al portapapeles». Desde la 0.54,
/// 5 s, como la miniatura de ⇧⌘4, y más mientras tenga el puntero encima (lo cuenta `alRaton`), o hasta que se cierre con la ×
/// (hasta la 0.54, con el visor de Apple, mientras la imagen siguiera en el portapapeles)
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

/// La Mesa, del lado de la app (0.8): lo que no es del visor. Hasta la 0.54 era también el visor de Apple (con PDFKit: VistaMesa,
/// sus marcas, su ratón, su búsqueda y sus medidas), que en la 0.55 (F5) se quitó: desde entonces dibuja solo el visor propio
/// (MesaLectura). Se queda: el aviso a la página (PantallaMesa.evento, que MesaLectura usa por `avisar`), el panel de abrir PDF
/// (mesaElegir), el portapapeles de «Copiar con la cita» (mesaPortapapeles) y lo que guarda las marcas en el PDF
/// (scripts/mesa_guardar.py, que llama MesaLectura.guardar por el puente). No depende del visor: el puente lo une con él.
final class MesaMac: NSObject {
    /// La página, para los avisos (la pone el Delegado al crear la ventana)
    weak var web: WKWebView?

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

    func avisar(_ datos: [String: Any]) {
        guard JSONSerialization.isValidJSONObject(datos),
              let json = try? JSONSerialization.data(withJSONObject: datos),
              let texto = String(data: json, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.PantallaMesa && window.PantallaMesa.evento(\(texto))", completionHandler: nil)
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

    /// scripts/mesa_guardar.py sobre un PDF, con el Python de ~/.tcee/mesa (PyMuPDF): {poner, quitar} al final del fichero.
    /// Contesta (en el hilo principal) lo que conteste el script. Desde la 0.50 lo usa el visor propio (MesaLectura.guardar),
    /// con la copia «(copia Mesa)» (desde la 0.60.2, con la copia de trabajo que luego sustituye al PDF); desde la 0.55, solo él. Desde la 0.57 (F6), primero la herramienta en C (tcee-guardar, con
    /// MuPDF: VISOR.md §10b) si el instalador la aprobó (GuardarMarcas.enC): el mismo encargo y la misma respuesta; si contesta
    /// «usar-python» (lo que no sabe hacer igual, sin haber escrito nada), el script. En mesa.log, por qué camino y cuántas
    static func ejecutarGuardado(pdf url: URL, poner: [Any], quitar: [Any], raiz: URL, git: GitMac,
                                 listo: @escaping ([String: Any]) -> Void) {
        let casa = FileManager.default.homeDirectoryForCurrentUser
        let python = casa.appendingPathComponent(".tcee/mesa/bin/python")
        let enC = GuardarMarcas.enC(casa: casa)
        let sinInstalar: [String: Any] = ["ok": false, "codigo": "sin-instalar",
                                          "error": "Falta lo que guarda en el PDF: ejecuta la tarea «Instalar o actualizar la app TCEE»."]
        guard enC != nil || FileManager.default.isExecutableFile(atPath: python.path) else {
            listo(sinInstalar)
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
            /// La respuesta: la última línea de la salida, si es JSON
            func respuesta(_ salida: String, _ error: String) -> [String: Any] {
                let ultima = salida.split(separator: "\n").last.map(String.init) ?? ""
                if let d = ultima.data(using: .utf8), let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] {
                    return j
                }
                return ["ok": false, "codigo": "script", "error": "No se ha podido guardar en el PDF. \(String(error.suffix(300)))"]
            }
            var r: [String: Any] = [:]
            var camino = "Python"
            if let c = enC {
                let x = git.ejecutar([fichero.path], en: raiz, espera: 300, programa: c.path)
                r = respuesta(x.salida, x.error)
                camino = "MuPDF en C"
            }
            if enC == nil || GuardarMarcas.pidePython(r) {
                if enC != nil { camino = "Python (la herramienta en C se lo pasó)" }
                if FileManager.default.isExecutableFile(atPath: python.path) {
                    let x = git.ejecutar([script.path, fichero.path], en: raiz, espera: 300, programa: python.path)
                    r = respuesta(x.salida, x.error)
                } else {
                    r = sinInstalar
                }
            }
            try? FileManager.default.removeItem(at: fichero)
            let bien = (r["ok"] as? Bool) == true
            RegistroMesa.anotar("guardar: con \(camino): " + (bien
                ? "\(r["puestas"] as? Int ?? 0) puestas, \(r["quitadas"] as? Int ?? 0) quitadas"
                : "no (\(r["codigo"] as? String ?? "?"))"))
            DispatchQueue.main.async { listo(r) }
        }
    }
}

// MARK: - Temas del Editor (0.56, E1)

/// 0.56 (E1): los temas que el Editor tiene abiertos (main/APP.md §8 y main/EDICION_SIMULTANEA.md, «En la app»). Lee cada uno
/// con su huella de git, lo guarda sin pisar nada (TemaDisco y FirmaAutoria, en Visor/GuardarTemas.swift) y lo vigila para
/// avisar a la página (PantallaEditor.evento, editor.js) de lo que cambia fuera: la carpeta del tema (Claude Code guarda
/// escribiendo otro fichero y cambiándole el nombre, así que vigilar solo el fichero lo perdería de vista), el propio fichero
/// (lo que se escribe dentro) y, de respaldo, una mirada cada segundo, como la Mesa con sus PDF (Recarga.swift). Lo que
/// escribe la app no se avisa: su firma se da por conocida (VigiaTema.conocer). Guardar y leer van por turnos, en una cola
/// aparte (un disco lento no para la app); lo demás, en el hilo principal
final class TemasEditor {
    weak var web: WKWebView?
    let raiz: URL

    private final class Abierto {
        let ruta: String
        let url: URL
        var vigia: VigiaTema
        var carpeta: DispatchSourceFileSystemObject?
        var fichero: DispatchSourceFileSystemObject?
        var numero: UInt64 = 0
        var guardando = 0
        var leyendo = false
        var otraMirada = false
        init(ruta: String, url: URL, firma: FirmaFichero?) {
            self.ruta = ruta
            self.url = url
            vigia = VigiaTema(conocida: firma)
        }
    }

    private var abiertos: [String: Abierto] = [:]
    private var reloj: Timer?
    private let cola = DispatchQueue(label: "tcee.editor.temas", qos: .userInitiated)

    init(raiz: URL) { self.raiz = raiz.standardizedFileURL }

    private static func ahora() -> TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// La ruta de la página (temario/…/main.tex, relativa a la carpeta TCEE), si es la de un .tex del temario
    private func url(de ruta: String) -> URL? {
        let partes = ruta.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard ruta.hasPrefix("temario/"), ruta.hasSuffix(".tex"), !partes.contains(".."), !partes.contains("."),
              !partes.contains(""), !partes.contains(".git") else { return nil }
        return raiz.appendingPathComponent(ruta)
    }

    /// Para el registro: el código del tema (la carpeta), nunca su texto
    private static func codigo(_ ruta: String) -> String {
        let p = ruta.split(separator: "/")
        return p.count >= 2 ? String(p[p.count - 2]) : ruta
    }

    /// temaAbrir {ruta} → {ok, texto, huella, completo}; {ok:false, codigo: "falta" | "utf8" | "ruta"}
    func abrir(_ c: [String: Any], _ listo: @escaping ([String: Any]) -> Void) {
        guard let ruta = c["ruta"] as? String, let url = self.url(de: ruta) else {
            listo(["ok": false, "codigo": "ruta", "error": "Esa ruta no es la de un tema del temario."])
            return
        }
        cola.async {
            guard let l = TemaDisco.leer(url) else {
                DispatchQueue.main.async { listo(["ok": false, "codigo": "falta", "error": "No encuentro el fichero del tema."]) }
                return
            }
            guard let texto = String(data: l.datos, encoding: .utf8) else {
                RegistroEditor.anotar("\(TemasEditor.codigo(ruta)): abierto sin guardar: no es UTF-8 (\(l.datos.count) bytes)")
                DispatchQueue.main.async {
                    listo(["ok": false, "codigo": "utf8", "error": "El fichero del tema no está en UTF-8: el Editor no lo guarda."])
                }
                return
            }
            let huella = TemaDisco.huella(l.datos)
            let completo = TemaDisco.completo(l.datos)
            DispatchQueue.main.async {
                self.dejar(ruta)
                let a = Abierto(ruta: ruta, url: url, firma: l.firma)
                self.abiertos[ruta] = a
                self.vigilar(a)
                RegistroEditor.anotar("\(TemasEditor.codigo(ruta)): abierto, \(l.datos.count) bytes\(completo ? "" : ", sin \\end{document}")")
                listo(["ok": true, "texto": texto, "huella": huella, "completo": completo])
            }
        }
    }

    /// temaCerrar {ruta}: deja de vigilarlo
    func cerrar(_ c: [String: Any]) -> [String: Any] {
        guard let ruta = c["ruta"] as? String else { return ["ok": false, "codigo": "ruta"] }
        if abiertos[ruta] != nil { RegistroEditor.anotar("\(TemasEditor.codigo(ruta)): cerrado") }
        dejar(ruta)
        return ["ok": true]
    }

    /// temaGuardar {ruta, texto, esperado} → {ok, escrito, cambiado, huella, apartado?, huellaApartado, metodo}; o {ok:false,
    /// codigo: "falta" | "error" | "ruta", error}. La marca de autoría, justo antes de escribir, y la firma, después
    func guardar(_ c: [String: Any], _ listo: @escaping ([String: Any]) -> Void) {
        guard let ruta = c["ruta"] as? String, let url = self.url(de: ruta), let texto = c["texto"] as? String else {
            listo(["ok": false, "codigo": "ruta", "error": "Esa ruta no es la de un tema del temario."])
            return
        }
        let esperado = c["esperado"] as? String ?? ""
        let a = abiertos[ruta]
        a?.guardando += 1
        let datos = Data(texto.utf8)
        cola.async {
            let empezar = Date()
            FirmaAutoria.marcar(url)
            let huellaNueva = TemaDisco.huella(datos)
            let r = TemaDisco.guardar(url, datos, esperado: esperado, escrito: { FirmaAutoria.firmar(url, huella: huellaNueva) })
            let ms = Int(Date().timeIntervalSince(empezar) * 1000)
            let cod = TemasEditor.codigo(ruta)
            if r.ok {
                // por partes (una sola expresión con tantas sumas tarda demasiado en compilar)
                var linea = "\(cod): guardar, \(datos.count) bytes, \(r.metodo), \(ms) ms"
                if !r.escrito { linea += ", no escrito: el tema tenía otra cosa" }
                if r.cambiado {
                    let apartados = r.apartado?.count ?? 0
                    let esperando = Int(r.espera * 1000)
                    linea += ", había cambiado (\(apartados) bytes apartados, \(esperando) ms esperando)"
                }
                var firmado = false
                if let s = FirmaAutoria.situar(url) { firmado = FirmaAutoria.automatica(s.raiz) }
                linea += firmado ? ", firmado" : ", sin firma (autoría no automática)"
                RegistroEditor.anotar(linea)
            } else {
                RegistroEditor.anotar("\(cod): guardar, \(datos.count) bytes, no guardado: \(r.codigo)")
            }
            var d: [String: Any] = ["ok": r.ok, "escrito": r.escrito, "cambiado": r.cambiado, "huella": r.huella,
                                    "huellaApartado": r.huellaApartado, "metodo": r.metodo]
            if let ap = r.apartado { d["apartado"] = String(decoding: ap, as: UTF8.self) }
            if !r.ok { d["codigo"] = r.codigo; d["error"] = r.error }
            DispatchQueue.main.async {
                if let a = a {
                    a.guardando -= 1
                    if r.escrito, let f = r.firma { a.vigia.conocer(f) }
                    if r.codigo == "falta" { a.vigia.darPorPerdido() }   // si vuelve, se entrega y la página sigue guardando
                }
                listo(d)
                if let a = a, a.guardando == 0 { self.mirar(a) }   // lo que haya llegado mientras tanto
            }
        }
    }

    private func dejar(_ ruta: String) {
        guard let a = abiertos.removeValue(forKey: ruta) else { return }
        a.carpeta?.cancel()
        a.fichero?.cancel()
        a.carpeta = nil
        a.fichero = nil
        if abiertos.isEmpty { reloj?.invalidate(); reloj = nil }
    }

    private func vigilar(_ a: Abierto) {
        let dir = a.url.deletingLastPathComponent()
        let fd = Darwin.open(dir.path, O_EVTONLY)
        if fd >= 0 {
            let fuente = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename, .delete, .link], queue: .main)
            fuente.setEventHandler { [weak self, weak a] in if let a = a { self?.mirar(a) } }
            fuente.setCancelHandler { Darwin.close(fd) }
            fuente.resume()
            a.carpeta = fuente
        }
        vigilarFichero(a)
        if reloj == nil {
            let r = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.mirarTodos() }
            r.tolerance = 0.25
            RunLoop.main.add(r, forMode: .common)
            reloj = r
        }
    }

    /// El propio fichero (lo que se escribe dentro). Cuando lo sustituyen por otro (otro número), se vuelve a vigilar el nuevo
    private func vigilarFichero(_ a: Abierto) {
        a.fichero?.cancel()
        a.fichero = nil
        a.numero = FirmaFichero.de(a.url)?.numero ?? 0
        let fd = Darwin.open(a.url.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let fuente = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .extend, .delete, .rename, .attrib], queue: .main)
        fuente.setEventHandler { [weak self, weak a] in if let a = a { self?.mirar(a) } }
        fuente.setCancelHandler { Darwin.close(fd) }
        fuente.resume()
        a.fichero = fuente
    }

    private func mirarTodos() {
        for a in abiertos.values { mirar(a) }
    }

    private func mirar(_ a: Abierto) {
        guard abiertos[a.ruta] === a else { return }
        if a.guardando > 0 || a.leyendo { a.otraMirada = true; return }
        let firma = FirmaFichero.de(a.url)
        if let f = firma, f.numero != a.numero { vigilarFichero(a) }
        switch a.vigia.mirar(firma, ahora: TemasEditor.ahora()) {
        case .nada:
            return
        case .falta:
            RegistroEditor.anotar("\(TemasEditor.codigo(a.ruta)): el fichero ya no está")
            avisar(["tipo": "falta", "ruta": a.ruta])
        case .leer:
            a.leyendo = true
            cola.async {
                let l = TemaDisco.leer(a.url)
                let huella = l.map { TemaDisco.huella($0.datos) } ?? ""
                DispatchQueue.main.async {
                    a.leyendo = false
                    self.entregar(a, l, huella)
                    if a.otraMirada { a.otraMirada = false; self.mirar(a) }
                }
            }
        }
    }

    private func entregar(_ a: Abierto, _ l: TemaDisco.Lectura?, _ huella: String) {
        guard abiertos[a.ruta] === a, let l = l else { return }   // cerrado, o ya no está: lo dirá la siguiente mirada
        if a.guardando > 0 { a.otraMirada = true; return }
        if l.firma == a.vigia.conocida && !a.vigia.faltaAvisada { return }
        let completo = TemaDisco.completo(l.datos)
        // a medias: solo cuando lleva 2 s quieto, y si lo leído es lo que se miró (si cambió entre medias, la siguiente mirada)
        guard completo || l.firma == a.vigia.vista else { return }
        guard a.vigia.entregar(completo: completo, ahora: TemasEditor.ahora()) else { return }
        a.vigia.conocer(l.firma)
        guard let texto = String(data: l.datos, encoding: .utf8) else {
            RegistroEditor.anotar("\(TemasEditor.codigo(a.ruta)): cambio de fuera que no es UTF-8 (\(l.datos.count) bytes): no se junta")
            return
        }
        var linea = "\(TemasEditor.codigo(a.ruta)): cambio de fuera, \(l.datos.count) bytes"
        if !completo { linea += ", sin \\end{document}: entregado tras 2 s quieto" }
        RegistroEditor.anotar(linea)
        avisar(["tipo": "cambio", "ruta": a.ruta, "texto": texto, "huella": huella])
    }

    private func avisar(_ datos: [String: Any]) {
        guard JSONSerialization.isValidJSONObject(datos),
              let json = try? JSONSerialization.data(withJSONObject: datos),
              let texto = String(data: json, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.PantallaEditor && window.PantallaEditor.evento && window.PantallaEditor.evento(\(texto))", completionHandler: nil)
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
    /// El visor propio con PDFium (0.19, F2): de la 0.19 a la 0.54, la Mesa lo usaba si la página lo pedía al cargarse
    /// (mesaReiniciar {motor}); desde la 0.55 (F5), siempre: el de Apple se quitó
    let lectura = MesaLectura()
    /// 0.56 (E1): los temas que el Editor tiene abiertos: leerlos, guardarlos y vigilarlos
    let temas: TemasEditor
    private var sincronizando = false
    /// 0.52: lo que se puede deshacer y rehacer en la Mesa (mesaHistorial, de la página): Edición › Deshacer y Rehacer
    /// (Delegado.validateMenuItem)
    private(set) var historialMesa = HistorialMesa()

    init(raiz: URL) {
        let c = CuentaGitHub(raiz: raiz)
        cuenta = c
        git = GitMac(raiz: raiz, cuenta: c)
        temas = TemasEditor(raiz: raiz)
        super.init()
        lectura.anotar = { texto in RegistroMesa.anotar(texto) }
        lectura.avisar = { [weak self] datos in self?.mesa.avisar(datos) }
        // 0.48 (F4): la paleta y el menú de la Mesa (lo pulsado va a la página con MesaMac.avisar)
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
        // la Mesa (0.8, main/APP.md §21): «doc» es el número de cada documento abierto. De la 0.8 a la 0.18, con MesaMac (PDFKit);
        // de la 0.19 a la 0.54, con el visor elegido en Ajustes › Mesa (el de Apple o el propio); desde la 0.55 (F5), todo va al
        // visor propio, MesaLectura (VISOR.md §6). El contrato no cambia (I4): las mismas órdenes, con las mismas respuestas
        case "mesaAbrir":
            // sin PDFium (I8: la app se fabrica igual si falla), no hay visor: se dice claro, en vez de abrir a medias
            guard MotorPDFium.disponible else {
                contestar(id, ["ok": false, "codigo": "sin-pdfium", "error": Puente.sinPDFium])
                return
            }
            lectura.abrir(cuerpo, raiz: git.raiz) { r in self.contestar(id, r) }
        case "mesaMostrar":
            contestar(id, lectura.mostrar((cuerpo["doc"] as? NSNumber)?.intValue ?? 0))
        case "mesaCerrar":
            contestar(id, lectura.cerrar((cuerpo["doc"] as? NSNumber)?.intValue ?? 0))
        case "mesaMarco":
            contestar(id, lectura.marco(cuerpo))
        case "mesaIr":
            contestar(id, lectura.ir(cuerpo))
        case "mesaBuscar":
            // 0.29: contesta al acabar de recorrer el documento (en la cola del motor)
            lectura.buscar(cuerpo) { r in self.contestar(id, r) }
        case "mesaSiguiente":
            contestar(id, lectura.siguienteHallado(cuerpo))
        case "mesaDesplazar":
            contestar(id, lectura.desplazar(cuerpo))
        case "mesaVolver":
            // 0.47: Volver y Adelante tras seguir un enlace (órdenes mesa.volver y mesa.adelante de la página)
            contestar(id, lectura.volver(cuerpo))
        case "mesaZoom":
            contestar(id, lectura.zoom(cuerpo))
        case "mesaCopiar":
            // 0.44: lo seleccionado se copia con la regla de Copiar.swift (en la cola del motor)
            lectura.copiar { r in self.contestar(id, r) }
        case "mesaReiniciar":
            // La página se ha cargado (o recargado). Hasta la 0.54 elegía aquí el motor y el lienzo ({motor, lienzo}); desde la
            // 0.55, siempre el visor propio con el lienzo por capas: lo que pida se contesta con lo que se usa de verdad
            _ = lectura.reiniciar()
            historialMesa = HistorialMesa()     // 0.52: la página empieza sin nada que deshacer
            var r: [String: Any] = ["ok": true, "motor": MotorPDFium.disponible ? "pdfium" : "ninguno", "lienzo": "capas"]
            if !MotorPDFium.disponible { r["aviso"] = Puente.sinPDFium }
            RegistroMesa.anotar("motor de la Mesa: " + (MotorPDFium.disponible ? "PDFium (visor propio)"
                                                                               : "ninguno (la app se fabricó sin PDFium)"))
            contestar(id, r)
        case "mesaElegir":
            mesa.elegir(en: web?.window) { r in self.contestar(id, r) }
        // las marcas (0.9; desde la 0.49, también en el visor propio): las guarda en el PDF scripts/mesa_guardar.py
        case "mesaMarcar":
            contestar(id, lectura.marcar(cuerpo))
        case "mesaQuitarMarca":
            contestar(id, lectura.quitarMarca(cuerpo))
        case "mesaOcultarMarca":
            contestar(id, lectura.ocultarMarca(cuerpo))
        // 0.52: deshacer y rehacer las marcas (el historial es de la página, mesa.js)
        case "mesaRestaurarMarca":
            contestar(id, lectura.restaurarMarca(cuerpo))
        case "mesaDestacar":
            contestar(id, lectura.destacar(cuerpo))
        case "mesaHistorial":
            historialMesa = HistorialMesa(cuerpo)
            contestar(id, ["ok": true])
        case "mesaMenu":
            contestar(id, lectura.ponerMenu(cuerpo))
        case "mesaHerramienta":
            contestar(id, lectura.ponerHerramienta(cuerpo))
        case "mesaSeleccion":
            contestar(id, lectura.quitarSeleccion())
        case "mesaRecortar":
            // 0.53: contesta al acabar de dibujar la zona (en la cola del motor)
            lectura.recortar(cuerpo) { r in self.contestar(id, r) }
        case "mesaPortapapeles":
            contestar(id, mesa.alPortapapeles(cuerpo))
        case "mesaGuardar":
            // 0.60.2: guarda en el mismo PDF, por una copia de trabajo que lo sustituye si sale bien (de la 0.50 a la 0.60.1, de
            // prueba, en una copia «(copia Mesa)» junto al original)
            let g = git
            lectura.guardar(cuerpo, ejecutar: { pdf, poner, quitar, hecho in
                MesaMac.ejecutarGuardado(pdf: pdf, poner: poner, quitar: quitar, raiz: g.raiz, git: g, listo: hecho)
            }, listo: { r in self.contestar(id, r) })
        case "temaAbrir":
            // 0.56 (E1): el Editor abre un tema para guardarlo (TemasEditor)
            temas.abrir(cuerpo) { r in self.contestar(id, r) }
        case "temaCerrar":
            contestar(id, temas.cerrar(cuerpo))
        case "temaGuardar":
            temas.guardar(cuerpo) { r in self.contestar(id, r) }
        case "editorAnotar":
            // 0.56: una línea de la página en ~/.tcee/editor.log (solo cuentas: la página nunca manda texto de un tema)
            RegistroEditor.anotar("página: " + String((cuerpo["texto"] as? String ?? "").prefix(300)))
            contestar(id, ["ok": true])
        default:
            contestar(id, ["ok": false, "codigo": "op", "error": "La app no sabe hacer «\(op)»."])
        }
    }

    /// 0.55: lo que dice la Mesa si la app se fabricó sin PDFium (el instalador lo hace así si PDFium falla, I8): sin él no
    /// hay con qué dibujar los PDF
    static let sinPDFium = "Esta app se fabricó sin PDFium, el motor que dibuja los PDF de la Mesa, así que no puede abrirlos. "
        + "Vuelve a instalarla con la tarea «Instalar o actualizar la app TCEE»; si vuelve a pasar, su registro "
        + "(main/app/.instalacion.log) dice por qué."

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
        puente.temas.web = web      // 0.56: los avisos del Editor (lo que cambia fuera en un tema abierto)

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
        puente.mesa.web = web       // para los avisos de la Mesa a la página
        puente.lectura.vista.desplazamiento.backgroundColor = EstiloMesa.papel   // el visor (0.19), oculto hasta que se use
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
    func applicationWillTerminate(_ aviso: Notification) {
        RegistroMesa.esperar()
        RegistroEditor.esperar()
    }

    /// motivo: "salir" o "recargar" (lo que dice la pregunta); origen, para el registro (solo palabras, nunca nombres de
    /// documentos). `listo(true)`: se sigue. Desde la 0.56, primero guarda el Editor lo que tenga pendiente
    /// (guardarEditorAntes) y, después, lo de la Mesa (preguntarMesaAntesDe)
    private func preguntarAntesDe(_ motivo: String, origen: String, _ listo: @escaping (Bool) -> Void) {
        preguntandoSalida = true
        guardarEditorAntes(motivo, origen: origen) { seguir in
            guard seguir else {
                self.preguntandoSalida = false
                listo(false)
                return
            }
            self.preguntarMesaAntesDe(motivo, origen: origen, listo)
        }
    }

    // MARK: - Salir o recargar con temas sin guardar en el Editor (0.56, E1)
    // Antes de salir o recargar, el Editor guarda lo que le quede (PantallaEditor.guardarTodo, editor.js: espera a lo que se
    // esté guardando y guarda lo escrito; 8 s como mucho). Si no puede (el fichero de un tema ya no está, el freno de un texto
    // vacío o sin \end{document}, un error del disco) o no contesta, pregunta la app, con el Editor a la vista

    /// La consulta del Editor en curso: lo que llega tarde no cuenta
    private var consultaEditor = 0
    static let jsGuardarEditor = "return (window.PantallaEditor && window.PantallaEditor.guardarTodo) ? await window.PantallaEditor.guardarTodo() : true"

    private func guardarEditorAntes(_ motivo: String, origen: String, _ listo: @escaping (Bool) -> Void) {
        consultaEditor += 1
        let n = consultaEditor
        let acabar: (Bool?, String) -> Void = { ok, como in
            guard self.consultaEditor == n else { return }
            self.consultaEditor += 1
            RegistroEditor.anotar("app: \(motivo) (\(origen)), \(como)")
            if ok == true { listo(true); return }
            self.preguntarEditor(motivo, sinRespuesta: ok == nil, listo)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { acabar(nil, "el Editor no ha acabado de guardar en 8 s") }
        web.callAsyncJavaScript(Delegado.jsGuardarEditor, arguments: [:], in: nil, in: .page) { resultado in
            switch resultado {
            case .success(let v):
                let ok = (v as? Bool) ?? (v as? NSNumber)?.boolValue ?? false
                acabar(ok, ok ? "el Editor lo tiene todo guardado" : "el Editor no ha podido guardarlo todo")
            case .failure:
                acabar(nil, "la página no contesta al guardado del Editor")
            }
        }
    }

    /// El Editor tiene algo sin guardar (o no se sabe): volver (lo que hace ↩) o seguir igualmente
    private func preguntarEditor(_ motivo: String, sinRespuesta: Bool, _ listo: @escaping (Bool) -> Void) {
        traerVentana()
        web.evaluateJavaScript("window.App && window.App.ir && window.App.ir('editor')", completionHandler: nil)
        let salir = motivo == "salir"
        let alerta = NSAlert()
        alerta.alertStyle = .warning
        alerta.messageText = sinRespuesta ? "No se ha podido comprobar si el Editor lo tiene todo guardado"
            : "Hay temas del Editor sin guardar"
        let cuando = salir ? "cerrar la app." : "recargar la app."
        if sinRespuesta {
            alerta.informativeText = "Si algún tema tiene cambios sin guardar, se pierden al " + cuando
        } else {
            alerta.informativeText = "El Editor no ha podido guardar algún tema (lo dice arriba, en cada uno). Si sigues, lo que "
                + "no se ha guardado se pierde al " + cuando
        }
        alerta.addButton(withTitle: "Volver")
        let seguir = alerta.addButton(withTitle: salir ? "Salir igualmente" : "Recargar igualmente")
        seguir.hasDestructiveAction = true
        alerta.beginSheetModal(for: ventana) { respuesta in
            let si = respuesta == .alertSecondButtonReturn
            RegistroEditor.anotar("app: \(motivo), sin guardar en el Editor: \(si ? "el usuario sigue" : "vuelve")")
            listo(si)
        }
    }

    /// Lo de la Mesa (0.50.1)
    private func preguntarMesaAntesDe(_ motivo: String, origen: String, _ listo: @escaping (Bool) -> Void) {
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
        // el menú Pruebas (los avisos de memoria fingidos, 0.23, y la prueba fija del visor, 0.36) se quitó en la 0.55 (F5)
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
