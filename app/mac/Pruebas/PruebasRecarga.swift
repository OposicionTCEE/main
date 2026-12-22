// Pruebas de Recarga.swift (0.54; main/VISOR.md §7b, «Recargar (0.54)»): la firma de un fichero (escrito al final y
// sustituido por otro), su final («%%EOF»), cuándo recargar (VigiaFichero: el segundo quieto, mientras cambia o falta, su
// fecha, los intentos y lo conocido) y la fusión de las marcas sin guardar con las del fichero de ahora (gana la Mesa, marca a
// marca); con PDFium, el PDF sustituido por otro mientras está abierto.

import Foundation
import CoreGraphics

func probarRecarga(_ r: inout ResultadoPruebas) {
    probarFirmaFichero(&r)
    probarFinalFichero(&r)
    probarVigiaFichero(&r)
    probarFusionRecarga(&r)
    probarRecargaPDFium(&r)
}

private func temporalRecarga(_ nombre: String) -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-recarga-\(getpid())-\(nombre)")
}

private func probarFirmaFichero(_ r: inout ResultadoPruebas) {
    let fm = FileManager.default
    let url = temporalRecarga("firma.pdf")
    let otro = temporalRecarga("firma-nuevo.pdf")
    defer {
        try? fm.removeItem(at: url)
        try? fm.removeItem(at: otro)
    }
    do {
        try Data(repeating: 0x41, count: 1000).write(to: url)
    } catch {
        r.comprobar(false, "0.54: no se pudo escribir el fichero de prueba de la firma")
        return
    }
    let f0 = FirmaFichero.de(url)
    r.comprobar(f0?.bytes == 1000 && (f0?.numero ?? 0) != 0 && FirmaFichero.de(url) == f0,
                "0.54: la firma de un fichero: su tamaño y su número de fichero, la misma si no cambia: \(String(describing: f0))")
    // escrito al final (como guardan Acrobat y mesa_guardar.py al añadir)
    var f1: FirmaFichero? = nil
    if let h = try? FileHandle(forWritingTo: url) {
        h.seekToEndOfFile()
        h.write(Data(repeating: 0x42, count: 10))
        try? h.close()
        f1 = FirmaFichero.de(url)
    }
    r.comprobar(f1 != nil && f1 != f0 && f1?.bytes == 1010 && f1?.numero == f0?.numero,
                "0.54: escrito al final, otra firma: otro tamaño, el mismo fichero: \(String(describing: f1))")
    // sustituido por otro del mismo tamaño, escrito aparte y cambiado de nombre (como guardan Vista Previa y Acrobat)
    var f2: FirmaFichero? = nil
    do {
        try Data(repeating: 0x43, count: 1010).write(to: otro)
        try fm.removeItem(at: url)
        try fm.moveItem(at: otro, to: url)
        f2 = FirmaFichero.de(url)
    } catch {}
    r.comprobar(f2 != nil && f2 != f1 && f2?.bytes == f1?.bytes && f2?.numero != f1?.numero,
                "0.54: sustituido por otro del mismo tamaño, otra firma: su número de fichero: \(String(describing: f2))")
    try? fm.removeItem(at: url)
    r.comprobar(FirmaFichero.de(url) == nil, "0.54: sin el fichero, sin firma")
}

private func probarFinalFichero(_ r: inout ResultadoPruebas) {
    func d(_ s: String) -> Data { Data(s.utf8) }
    r.comprobar(Recarga.pareceCompleto(d("%PDF-1.4\n…\nstartxref\n123\n%%EOF\n"))
                && Recarga.pareceCompleto(d("%%EOF") + Data(repeating: 0x20, count: 1500))
                && !Recarga.pareceCompleto(d("%PDF-1.4\n1 0 obj\n<< /Type /Catalog"))
                && !Recarga.pareceCompleto(d("startxref\n123\n%%EO"))
                && !Recarga.pareceCompleto(Data()),
                "0.54: un PDF parece completo con «%%EOF» al final (también con espacios detrás), y no a medio escribir")
    let url = temporalRecarga("final.pdf")
    defer { try? FileManager.default.removeItem(at: url) }
    var largo: Data? = nil
    var corto: Data? = nil
    do {
        try (Data(repeating: 0x41, count: 5000) + d("\n%%EOF\n")).write(to: url)
        largo = Recarga.ultimos(url, bytes: 5007)
        try d("%PDF-1.4 %%EOF").write(to: url)
        corto = Recarga.ultimos(url, bytes: 14)
    } catch {}
    r.comprobar(largo?.count == Recarga.cola && largo.map { Recarga.pareceCompleto($0) } == true
                && corto == d("%PDF-1.4 %%EOF") && Recarga.ultimos(temporalRecarga("no-existe.pdf"), bytes: 10) == nil,
                "0.54: el final del fichero: sus últimos \(Recarga.cola) bytes (o todo, si es más corto): \(largo?.count ?? -1)")
}

private func probarVigiaFichero(_ r: inout ResultadoPruebas) {
    let cero = Date(timeIntervalSince1970: 2_000_000_000)
    func firma(_ b: Int64, _ s: TimeInterval) -> FirmaFichero {
        FirmaFichero(bytes: b, fecha: cero.addingTimeInterval(s), numero: 7, disco: 1)
    }
    func pared(_ s: TimeInterval) -> Date { cero.addingTimeInterval(s) }
    let a = firma(100, 0)
    // cambiado: se espera a que lleve 1 s sin cambiar
    var v = VigiaFichero(conocida: a)
    let p0 = v.mirar(a, ahora: 10, pared: pared(10))
    let b = firma(200, 20)
    let p1 = v.mirar(b, ahora: 20, pared: pared(20.1))
    let p2 = v.mirar(b, ahora: 20.5, pared: pared(20.6))
    let p3 = v.mirar(b, ahora: 21, pared: pared(21.1))
    r.comprobar(p0 == .nada && p1 == .esperar && p2 == .esperar && p3 == .recargar(b),
                "0.54: el vigía: sin cambios, nada; cambiado, espera a que lleve 1 s sin cambiar y entonces toca recargar: "
                + "\(p1), \(p2), \(p3)")
    // mientras su programa lo escribe (cambia otra vez) o lo sustituye (falta un momento), vuelve a contar
    var w = VigiaFichero(conocida: a)
    let c = firma(300, 30)
    let d = firma(400, 30.8)
    let e = firma(500, 32.3)
    let q1 = w.mirar(c, ahora: 30, pared: pared(30.1))
    let q2 = w.mirar(d, ahora: 30.9, pared: pared(31))
    let q3 = w.mirar(d, ahora: 31.5, pared: pared(31.6))
    let q4 = w.mirar(nil, ahora: 32, pared: pared(32.1))
    let q5 = w.mirar(e, ahora: 32.4, pared: pared(32.5))
    let q6 = w.mirar(e, ahora: 33.4, pared: pared(33.5))
    r.comprobar(q1 == .esperar && q2 == .esperar && q3 == .esperar && q4 == .esperar && q5 == .esperar && q6 == .recargar(e),
                "0.54: mientras cambia o falta, el vigía vuelve a contar el segundo: \(q3), \(q4), \(q5), \(q6)")
    // cambió con la pestaña detrás o la Mesa oculta (su fecha dice que lleva más de 1 s sin cambiar): enseguida; y sin
    // nada conocido ni fichero, nada
    var x = VigiaFichero(conocida: a)
    let vieja = firma(600, 40)
    let s1 = x.mirar(vieja, ahora: 100, pared: pared(100))
    var sinNada = VigiaFichero(conocida: nil)
    let s2 = sinNada.mirar(nil, ahora: 1, pared: pared(1))
    r.comprobar(s1 == .recargar(vieja) && s2 == .nada,
                "0.54: si su fecha dice que lleva más de 1 s sin cambiar, enseguida: \(s1); sin nada conocido ni fichero, nada")
    // no se ha podido abrir: otra vez a los 2 s; tras 8 intentos, se deja hasta que vuelva a cambiar; lo conocido (lo que
    // guarda o recarga la Mesa) no cuenta
    var y = VigiaFichero(conocida: a)
    let f = firma(700, 50)
    _ = y.mirar(f, ahora: 50, pared: pared(50.1))
    let t1 = y.mirar(f, ahora: 51, pared: pared(51.1))
    let dejo1 = y.fallo(ahora: 51)
    let t2 = y.mirar(f, ahora: 52, pared: pared(52.1))
    let t3 = y.mirar(f, ahora: 53, pared: pared(53.1))
    var dejo = false
    for k in 2...VigiaFichero.intentos { dejo = y.fallo(ahora: 53 + Double(k)) }
    let t4 = y.mirar(f, ahora: 70, pared: pared(70))
    let g = firma(800, 71)
    let t5 = y.mirar(g, ahora: 71.1, pared: pared(71.2))
    y.conocer(g)
    let t6 = y.mirar(g, ahora: 72, pared: pared(72))
    r.comprobar(t1 == .recargar(f) && !dejo1 && t2 == .esperar && t3 == .recargar(f) && dejo && t4 == .nada && t5 == .esperar
                && t6 == .nada && VigiaFichero.intentos == 8 && VigiaFichero.reintento == 2 && VigiaFichero.quieto == 1,
                "0.54: sin poder abrirlo, otra vez a los 2 s y, tras 8 intentos, se deja hasta que cambie; lo conocido, nada: "
                + "\(t2), \(t3), \(t4), \(t5), \(t6)")
}

private func probarFusionRecarga(_ r: inout ResultadoPruebas) {
    func ma(_ id: String, _ clase: String, _ tipo: String, _ y: CGFloat, pagina: Int = 1, color: String = "#F2C94C",
            comentario: String = "") -> MarcaPDF {
        MarcaPDF(id: id, clase: clase, tipo: tipo, lineas: [LineaMarca(pagina: pagina, caja: CGRect(x: 10, y: y, width: 50, height: 12))],
                 color: color, comentario: comentario, texto: "", autor: "", tamano: nil)
    }
    // el fichero de antes
    let a = ma("a", "Highlight", "resaltado", 10)                       // cambiada en la Mesa y también fuera
    let b = ma("b", "Highlight", "resaltado", 30)                       // cambiada en la Mesa y borrada fuera
    let c = ma("c", "Text", "nota", 50, pagina: 2, comentario: "c")     // otro comentario en la Mesa; fuera, movida
    let e = ma("e", "Text", "nota", 70, pagina: 2, comentario: "e")     // otro comentario en la Mesa y fuera
    let f = ma("f", "Text", "nota", 90, pagina: 3, comentario: "f")     // otro comentario en la Mesa; borrada fuera
    let g = ma("g", "Ink", "otra", 110, pagina: 3)                      // otro comentario en la Mesa; borrada fuera
    let h = ma("h", "Underline", "subrayado", 130)                      // borrada en la Mesa; fuera, cambiada
    let i = ma("i", "Underline", "subrayado", 150)                      // borrada en la Mesa y fuera
    let j = ma("j", "StrikeOut", "tachado", 170)                        // borrada en la Mesa; fuera, igual
    let k = ma("k", "Highlight", "resaltado", 190)                      // sin cambios en la Mesa; fuera, cambiada
    let antes = [a, b, c, e, f, g, h, i, j, k]
    let aMesa = ma("a", "Highlight", "resaltado", 10, color: "#6FCF97")
    let bMesa = ma("b", "Highlight", "resaltado", 30, color: "#56CCF2")
    let nMesa = ma("n", "StrikeOut", "tachado", 210, color: "#E03131")    // nueva en la Mesa
    var d = DiarioMarcas()
    d.poner("a", .dibujo(aMesa))
    d.poner("b", .dibujo(bMesa))
    d.poner("c", .comentario("c de la Mesa"))
    d.poner("e", .comentario("e de la Mesa"))
    d.poner("f", .comentario("f de la Mesa"))
    d.poner("g", .comentario("g de la Mesa"))
    d.poner("h", .borrada)
    d.poner("i", .borrada)
    d.poner("j", .borrada)
    d.poner("n", .dibujo(nMesa))
    // el fichero de ahora
    let aFuera = ma("a", "Highlight", "resaltado", 10, color: "#E03131")
    let cFuera = ma("c", "Text", "nota", 60, pagina: 2, comentario: "c")
    let eFuera = ma("e", "Text", "nota", 70, pagina: 2, comentario: "e de fuera")
    let hFuera = ma("h", "Underline", "subrayado", 130, color: "#2B8A3E")
    let kFuera = ma("k", "Highlight", "resaltado", 190, comentario: "k de fuera")
    let x = ma("x", "Highlight", "resaltado", 230, comentario: "nueva de fuera")
    let ahora = [aFuera, cFuera, eFuera, hFuera, j, kFuera, x]
    let fu = Recarga.fusionar(d, antes: antes, ahora: ahora)
    var fMesa = f
    fMesa.comentario = "f de la Mesa"
    // choques: a (cambiada fuera), b (borrada fuera), e (otro comentario también fuera), f (borrada fuera: vuelve la nota) y
    // h (cambiada fuera, sigue borrada); g se pierde (de otro programa, borrada fuera)
    r.comprobar(fu.choques == 5 && fu.perdidas == 1 && fu.diario["a"] == .dibujo(aMesa) && fu.diario["b"] == .dibujo(bMesa)
                && fu.diario["c"] == .comentario("c de la Mesa") && fu.diario["e"] == .comentario("e de la Mesa")
                && fu.diario["f"] == .dibujo(fMesa) && fu.diario["g"] == nil && fu.diario["h"] == .borrada && fu.diario["i"] == nil
                && fu.diario["j"] == .borrada && fu.diario["n"] == .dibujo(nMesa) && fu.soloComentario == ["c", "e"]
                && fu.diario.orden == ["a", "b", "c", "e", "f", "h", "j", "n"],
                "0.54: al recargar gana la Mesa, marca a marca (choques \(fu.choques), perdidas \(fu.perdidas)): \(fu.diario.orden)")
    // lo que se ve: lo de la Mesa encima del fichero de ahora
    let vista = Marcas.aplicar(fu.diario, a: ahora)
    var cVista = cFuera
    cVista.comentario = "c de la Mesa"
    var eVista = eFuera
    eVista.comentario = "e de la Mesa"
    r.comprobar(vista == [aMesa, cVista, eVista, kFuera, x, bMesa, fMesa, nMesa],
                "0.54: lo que se ve tras recargar: lo de la Mesa encima del fichero de ahora (la nota movida fuera, en su sitio nuevo "
                + "con el comentario de la Mesa; las cambiadas fuera sin cambios en la Mesa, como fuera; las nuevas de fuera, "
                + "dentro; las borradas en la Mesa, fuera): \(vista.map { $0.id })")
    // las páginas que hay que volver a pintar: las de lo que la fusión cambia del diario (f, ahora la pinta la Mesa; g e i,
    // fuera); y sin nada sin guardar, nada que fusionar
    let pags = Recarga.paginasCambiadas(de: d, a: fu.diario, marcas: ahora + antes)
    let vacia = Recarga.fusionar(DiarioMarcas(), antes: antes, ahora: ahora)
    r.comprobar(pags == [1, 3] && vacia.diario.vacio && vacia.choques == 0 && vacia.perdidas == 0 && vacia.soloComentario.isEmpty,
                "0.54: se vuelven a pintar las páginas de lo que cambia del diario (\(pags.sorted())); sin nada sin guardar, nada")
}

/// Con PDFium: otro programa sustituye el PDF abierto (lo escribe aparte y le cambia el nombre): la firma cambia, el de ahora
/// parece completo y se abre (otras páginas), y el de antes se sigue leyendo hasta cerrarlo (es otro fichero en el disco)
private func probarRecargaPDFium(_ r: inout ResultadoPruebas) {
    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    let fm = FileManager.default
    guard let tres = Data(base64Encoded: pdfMotorBase64), let dos = Data(base64Encoded: pdfPruebaBase64) else {
        r.comprobar(false, "0.54: los PDF de prueba no se pueden leer del base64")
        return
    }
    let url = temporalRecarga("pdfium.pdf")
    let nuevo = temporalRecarga("pdfium-nuevo.pdf")
    defer {
        try? fm.removeItem(at: url)
        try? fm.removeItem(at: nuevo)
    }
    do {
        try tres.write(to: url)
    } catch {
        r.comprobar(false, "0.54: no se pudo escribir el PDF de prueba")
        return
    }
    guard case .success(let viejo) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "0.54: no abre el PDF de prueba")
        return
    }
    let antes = FirmaFichero.de(url)
    var despues: FirmaFichero? = nil
    var completo = false
    do {
        try dos.write(to: nuevo)
        try fm.removeItem(at: url)
        try fm.moveItem(at: nuevo, to: url)
        despues = FirmaFichero.de(url)
        if let f = despues, let fin = Recarga.ultimos(url, bytes: f.bytes) { completo = Recarga.pareceCompleto(fin) }
    } catch {}
    var paginasAhora = 0
    if case .success(let d) = motor.esperando({ motor.abrir(url) }) {
        paginasAhora = d.paginas
        motor.esperando { d.cerrar() }
    }
    let sigue = motor.esperando { () -> Bool in
        if case .success(let ts) = viejo.tamanos() { return ts.count == paginasPDFMotor }
        return false
    }
    motor.esperando { viejo.cerrar() }
    r.comprobar(despues != nil && despues != antes && completo && paginasAhora == 2 && sigue,
                "0.54: el PDF sustituido mientras está abierto: otra firma, completo, PDFium abre el de ahora (\(paginasAhora) "
                + "páginas) y el de antes se sigue leyendo hasta cerrarlo")
}
