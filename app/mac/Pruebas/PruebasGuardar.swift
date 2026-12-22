// Pruebas de Visor/GuardarTemas.swift (0.56, E1; main/APP.md §8 y main/EDICION_SIMULTANEA.md, «En la app»), en el disco del
// Mac de verdad, en carpetas temporales: la huella de git, la regla de «completo», el intercambio de dos ficheros
// (renamex_np con RENAME_SWAP: guardar, lo que había cambiado entre medias, lo apartado a medias y lo que falta), la vuelta
// atrás sin intercambio (comprobar y cambiar de nombre), el fichero temporal dentro de temario/.git, la firma de autoría
// (dónde está el tema, el modo, la marca y la firma, con su formato) y cuándo avisar de un cambio de fuera (VigiaTema).
// Cada comprobación se hace una sola vez (sin bucles), así que el total sube en tantas como `r.comprobar` hay aquí.

import Foundation

func probarGuardar(_ r: inout ResultadoPruebas) {
    probarHuellaGuardar(&r)
    probarCompletoGuardar(&r)
    probarIntercambioGuardar(&r)
    probarSinIntercambioGuardar(&r)
    probarTemarioGuardar(&r)
    probarFirmaGuardar(&r)
    probarVigiaGuardar(&r)
}

private func carpetaGuardar(_ nombre: String) -> URL {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-guardar-\(getpid())-\(nombre)", isDirectory: true)
    try? FileManager.default.removeItem(at: d)
    try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    return d
}

private func temaGuardar(_ cuerpo: String) -> Data {
    Data("\\documentclass{article}\n\\begin{document}\n\(cuerpo)\n\\end{document}\n".utf8)
}

/// Lo que hay en una carpeta, sin lo oculto de macOS
private func contenidoGuardar(_ d: URL) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: d.path)) ?? []).filter { $0 != ".DS_Store" }.sorted()
}

private func probarHuellaGuardar(_ r: inout ResultadoPruebas) {
    // los valores de `git hash-object`
    r.comprobar(TemaDisco.huella(Data("hola\n".utf8)) == "5c1b14949828006ed75a3e8858957f86a2f7e2eb",
                "0.56: la huella de git de «hola\\n»: \(TemaDisco.huella(Data("hola\n".utf8)))")
    r.comprobar(TemaDisco.huella(Data()) == "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391",
                "0.56: la huella de git de un fichero vacío: \(TemaDisco.huella(Data()))")
    r.comprobar(TemaDisco.huella(Data("uno\n\\end{document}\n".utf8)) == "9420429112cc44d29ce038d93762c810847a16fe",
                "0.56: la huella de git de un tema mínimo: \(TemaDisco.huella(Data("uno\n\\end{document}\n".utf8)))")
}

private func probarCompletoGuardar(_ r: inout ResultadoPruebas) {
    r.comprobar(TemaDisco.completo(temaGuardar("Texto.")), "0.56: un tema con \\end{document} al final está completo")
    r.comprobar(!TemaDisco.completo(Data("\\begin{document}\nA medias".utf8)), "0.56: un tema sin \\end{document} no está completo")
    let lejos = Data(("\\end{document}" + String(repeating: "x", count: 2100)).utf8)
    r.comprobar(!TemaDisco.completo(lejos), "0.56: \\end{document} a más de 2 KB del final no cuenta")
    let cerca = Data((String(repeating: "x", count: 5000) + "\\end{document}" + String(repeating: "\n", count: 2000)).utf8)
    r.comprobar(TemaDisco.completo(cerca), "0.56: \\end{document} en los 2 últimos KB, aunque lo sigan líneas en blanco, sí")
}

private func probarIntercambioGuardar(_ r: inout ResultadoPruebas) {
    let fm = FileManager.default
    let d = carpetaGuardar("intercambio")
    defer { try? fm.removeItem(at: d) }
    let url = d.appendingPathComponent("main.tex")
    let a = temaGuardar("Versión A.")
    let b = temaGuardar("Versión B.")
    do { try a.write(to: url) } catch {
        r.comprobar(false, "0.56: no se pudo escribir el tema de prueba del intercambio")
        return
    }
    // 1. guardar lo que la página espera (y «escrito», en cuanto lo está: la firma de autoría)
    var avisos = 0
    let r1 = TemaDisco.guardar(url, b, esperado: TemaDisco.huella(a), escrito: { avisos += 1 })
    r.comprobar(r1.ok && r1.escrito && r1.metodo == "intercambio",
                "0.56: guardar con el intercambio (renamex_np): ok \(r1.ok), escrito \(r1.escrito), método «\(r1.metodo)», \(r1.codigo) \(r1.error)")
    r.comprobar(!r1.cambiado && r1.apartado == nil && r1.huellaApartado == TemaDisco.huella(a),
                "0.56: lo apartado era lo esperado: cambiado \(r1.cambiado)")
    r.comprobar((try? Data(contentsOf: url)) == b, "0.56: tras guardar, el tema tiene lo guardado")
    r.comprobar(contenidoGuardar(d) == ["main.tex"], "0.56: tras guardar no queda ningún temporal: \(contenidoGuardar(d))")
    r.comprobar(r1.firma != nil && r1.firma == FirmaFichero.de(url),
                "0.56: la firma de lo guardado (la del temporal, antes del intercambio) es la del tema después: \(String(describing: r1.firma)) / \(String(describing: FirmaFichero.de(url)))")
    r.comprobar(r1.huella == TemaDisco.huella(b) && avisos == 1, "0.56: la huella de lo guardado, y «escrito» llamado una vez: \(avisos)")

    // 2. alguien escribió entre medias: lo apartado vuelve para juntarlo
    let c = temaGuardar("Versión C, de otro.")
    let dd = temaGuardar("Versión D.")
    try? c.write(to: url)
    let r2 = TemaDisco.guardar(url, dd, esperado: TemaDisco.huella(b))
    r.comprobar(r2.ok && r2.escrito && r2.cambiado && r2.apartado == c && r2.huellaApartado == TemaDisco.huella(c),
                "0.56: lo que otro escribió entre medias vuelve apartado: cambiado \(r2.cambiado), \(r2.apartado?.count ?? -1) bytes")
    r.comprobar((try? Data(contentsOf: url)) == dd && contenidoGuardar(d) == ["main.tex"],
                "0.56: y el tema tiene lo guardado, sin temporales: \(contenidoGuardar(d))")

    // 3. lo apartado a medias: quien lo escribía dentro sigue haciéndolo allí, y se espera a que acabe
    let completoE = temaGuardar("Versión E, " + String(repeating: "larga ", count: 600))
    let mitad = completoE.prefix(1200)
    try? Data(mitad).write(to: url)
    guard let h = try? FileHandle(forWritingTo: url) else {
        r.comprobar(false, "0.56: no se pudo abrir el tema para escribirlo a medias")
        return
    }
    h.seekToEndOfFile()
    let resto = completoE.suffix(from: completoE.startIndex + 1200)
    let hilo = Thread {
        Thread.sleep(forTimeInterval: 0.25)
        h.write(resto)
        try? h.close()
    }
    hilo.start()
    let f = temaGuardar("Versión F.")
    let r3 = TemaDisco.guardar(url, f, esperado: TemaDisco.huella(dd))
    r.comprobar(r3.ok && r3.cambiado && r3.apartado == completoE,
                "0.56: lo apartado a medias se espera hasta que está completo: \(r3.apartado?.count ?? -1) de \(completoE.count) bytes")
    r.comprobar(r3.espera >= 0.15 && r3.espera < 5, "0.56: lo que se esperó a lo apartado a medias: \(r3.espera) s")
    r.comprobar((try? Data(contentsOf: url)) == f && contenidoGuardar(d) == ["main.tex"],
                "0.56: tras esperar, el tema tiene lo guardado y no queda el temporal: \(contenidoGuardar(d))")

    // 4. el tema ya no está
    let falta = d.appendingPathComponent("no-esta.tex")
    let r4 = TemaDisco.guardar(falta, f, esperado: "")
    r.comprobar(!r4.ok && r4.codigo == "falta" && !fm.fileExists(atPath: falta.path) && contenidoGuardar(d) == ["main.tex"],
                "0.56: guardar un tema que ya no está: «\(r4.codigo)», sin crearlo ni dejar temporales")
}

private func probarSinIntercambioGuardar(_ r: inout ResultadoPruebas) {
    let fm = FileManager.default
    let d = carpetaGuardar("sin-intercambio")
    defer { try? fm.removeItem(at: d) }
    let url = d.appendingPathComponent("main.tex")
    let b = temaGuardar("Versión B.")
    let n = temaGuardar("Versión nueva.")
    do { try b.write(to: url) } catch {
        r.comprobar(false, "0.56: no se pudo escribir el tema de prueba sin intercambio")
        return
    }
    let r1 = TemaDisco.guardar(url, n, esperado: TemaDisco.huella(b), intercambio: false)
    r.comprobar(r1.ok && r1.escrito && !r1.cambiado && r1.metodo == "renombrar",
                "0.56: sin intercambio, con el tema como se esperaba, se cambia de nombre: ok \(r1.ok), escrito \(r1.escrito), «\(r1.metodo)»")
    r.comprobar((try? Data(contentsOf: url)) == n && r1.firma == FirmaFichero.de(url),
                "0.56: sin intercambio, el tema tiene lo guardado, con la firma del temporal")
    let x = temaGuardar("Versión X, de otro.")
    try? x.write(to: url)
    var avisos = 0
    let r2 = TemaDisco.guardar(url, temaGuardar("Otra más."), esperado: TemaDisco.huella(n), intercambio: false, escrito: { avisos += 1 })
    r.comprobar(r2.ok && !r2.escrito && r2.cambiado && r2.apartado == x && avisos == 0,
                "0.56: sin intercambio, si el tema tenía otra cosa no se escribe y vuelve para juntarlo: escrito \(r2.escrito), cambiado \(r2.cambiado)")
    r.comprobar((try? Data(contentsOf: url)) == x && contenidoGuardar(d) == ["main.tex"],
                "0.56: y el tema sigue con lo del otro, sin temporales: \(contenidoGuardar(d))")
}

private func probarTemarioGuardar(_ r: inout ResultadoPruebas) {
    let fm = FileManager.default
    let d = carpetaGuardar("temario")
    defer { try? fm.removeItem(at: d) }
    let temario = d.appendingPathComponent("temario", isDirectory: true)
    let carpeta = temario.appendingPathComponent("Ejercicio-3/Parte-A/3.A.99", isDirectory: true)
    try? fm.createDirectory(at: temario.appendingPathComponent(".git", isDirectory: true), withIntermediateDirectories: true)
    try? fm.createDirectory(at: carpeta, withIntermediateDirectories: true)
    let url = carpeta.appendingPathComponent("main.tex")
    let a = temaGuardar("A.")
    try? a.write(to: url)
    let b = temaGuardar("B.")
    let r1 = TemaDisco.guardar(url, b, esperado: TemaDisco.huella(a))
    let editor = temario.appendingPathComponent(".git/autoria/editor", isDirectory: true)
    r.comprobar(r1.ok && r1.escrito && r1.metodo == "intercambio" && (try? Data(contentsOf: url)) == b,
                "0.56: en el temario, el temporal va en .git/autoria/editor y el intercambio funciona igual: «\(r1.metodo)» \(r1.codigo) \(r1.error)")
    r.comprobar(contenidoGuardar(carpeta) == ["main.tex"] && fm.fileExists(atPath: editor.path) && contenidoGuardar(editor).isEmpty,
                "0.56: en el temario no queda nada en la carpeta del tema ni en .git/autoria/editor: \(contenidoGuardar(carpeta)) / \(contenidoGuardar(editor))")
}

private func probarFirmaGuardar(_ r: inout ResultadoPruebas) {
    let fm = FileManager.default
    let d = carpetaGuardar("firma")
    defer { try? fm.removeItem(at: d) }
    let temario = d.appendingPathComponent("temario", isDirectory: true)
    let rel = "Ejercicio-3/Parte-A/3.A.99/main.tex"
    let url = temario.appendingPathComponent(rel)
    try? fm.createDirectory(at: temario.appendingPathComponent(".git", isDirectory: true), withIntermediateDirectories: true)
    try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? temaGuardar("A.").write(to: url)

    // el formato de las dos líneas, el de extension/autoria.js
    r.comprobar(FirmaAutoria.lineaMarca(rel, 1766400000) == "Ejercicio-3/Parte-A/3.A.99/main.tex\t1766400000\n",
                "0.56: la línea de la marca de «guardando»: \(FirmaAutoria.lineaMarca(rel, 1766400000).debugDescription)")
    r.comprobar(FirmaAutoria.lineaFirma("abc123", rel, 1766400000) == "abc123\tEjercicio-3/Parte-A/3.A.99/main.tex\t1766400000\tapp\n",
                "0.56: la línea de la firma, con el origen «app»: \(FirmaAutoria.lineaFirma("abc123", rel, 1766400000).debugDescription)")

    // dónde está el tema
    let s = FirmaAutoria.situar(url)
    r.comprobar(s?.rel == rel && s?.raiz.lastPathComponent == "temario",
                "0.56: el tema dentro del temario: \(String(describing: s?.rel)) en \(String(describing: s?.raiz.path))")
    r.comprobar(FirmaAutoria.situar(temario.appendingPathComponent(".git/config")) == nil
                && FirmaAutoria.situar(temario.appendingPathComponent("Ejercicio-3/Parte-A/3.A.99/.build/main.fuente.tex")) == nil
                && FirmaAutoria.situar(d.appendingPathComponent("fuera.tex")) == nil,
                "0.56: lo de .git, lo de .build y lo de fuera del temario no se firman")
    // la ruta en NFC, como la da git en el Mac, aunque el nombre del fichero esté descompuesto
    let nfd = "Ejercicio-3/Parte-A/3.A.99/notas-camio\u{0301}n.tex"
    let urlNFD = temario.appendingPathComponent(nfd)
    try? Data("x".utf8).write(to: urlNFD)
    let esperadoNFC = "Ejercicio-3/Parte-A/3.A.99/notas-cami\u{00F3}n.tex"
    let relNFD = FirmaAutoria.situar(urlNFD)?.rel ?? ""
    r.comprobar(Array(relNFD.unicodeScalars) == Array(esperadoNFC.unicodeScalars),
                "0.56: la ruta de la firma, en NFC: \(relNFD.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: " "))")

    // el modo
    r.comprobar(!FirmaAutoria.automatica(temario), "0.56: sin temario/.git/autoria/modo, no se firma")
    let autoria = temario.appendingPathComponent(".git/autoria", isDirectory: true)
    try? fm.createDirectory(at: autoria, withIntermediateDirectories: true)
    try? Data("anterior\n".utf8).write(to: autoria.appendingPathComponent("modo"))
    FirmaAutoria.marcar(url)
    FirmaAutoria.firmar(url, huella: "abc123")
    r.comprobar(!FirmaAutoria.automatica(temario) && !fm.fileExists(atPath: autoria.appendingPathComponent("guardando.tsv").path)
                && !fm.fileExists(atPath: autoria.appendingPathComponent("usuario.tsv").path),
                "0.56: con el modo «anterior», ni marca ni firma")
    try? Data("automatico\n".utf8).write(to: autoria.appendingPathComponent("modo"))
    FirmaAutoria.marcar(url)
    FirmaAutoria.firmar(url, huella: "abc123")
    let marcas = (try? String(contentsOf: autoria.appendingPathComponent("guardando.tsv"), encoding: .utf8)) ?? ""
    let firmas = (try? String(contentsOf: autoria.appendingPathComponent("usuario.tsv"), encoding: .utf8)) ?? ""
    r.comprobar(FirmaAutoria.automatica(temario) && marcas.range(of: "^Ejercicio-3/Parte-A/3\\.A\\.99/main\\.tex\\t[0-9]{9,}\\n$", options: .regularExpression) != nil,
                "0.56: con el modo «automatico», la marca de «guardando»: \(marcas.debugDescription)")
    r.comprobar(firmas.range(of: "^abc123\\tEjercicio-3/Parte-A/3\\.A\\.99/main\\.tex\\t[0-9]{9,}\\tapp\\n$", options: .regularExpression) != nil,
                "0.56: con el modo «automatico», la firma en usuario.tsv: \(firmas.debugDescription)")
}

private func probarVigiaGuardar(_ r: inout ResultadoPruebas) {
    let f0 = FirmaFichero(bytes: 10, fecha: Date(timeIntervalSince1970: 1000), numero: 1, disco: 1)
    let f1 = FirmaFichero(bytes: 12, fecha: Date(timeIntervalSince1970: 1001), numero: 2, disco: 1)
    let f2 = FirmaFichero(bytes: 14, fecha: Date(timeIntervalSince1970: 1002), numero: 3, disco: 1)
    var v = VigiaTema(conocida: f0)
    r.comprobar(v.mirar(f0, ahora: 0) == .nada, "0.56: el vigía no avisa de lo conocido (lo escrito por la app)")
    let p1 = v.mirar(f1, ahora: 1)
    r.comprobar(p1 == .leer && v.entregar(completo: true, ahora: 1) && !v.entregar(completo: false, ahora: 1.5),
                "0.56: un cambio se lee; completo se entrega en el acto y, a medias, todavía no")
    let p2 = v.mirar(f1, ahora: 3.1)
    r.comprobar(p2 == .leer && v.entregar(completo: false, ahora: 3.1),
                "0.56: sin \\end{document}, se entrega cuando lleva 2 s sin cambiar")
    v.conocer(f1)
    r.comprobar(v.mirar(f1, ahora: 4) == .nada, "0.56: lo entregado ya no se vuelve a avisar")
    let p3 = v.mirar(nil, ahora: 5)
    let p4 = v.mirar(nil, ahora: 6.5)
    let p5 = v.mirar(nil, ahora: 7.1)
    let p6 = v.mirar(nil, ahora: 8)
    r.comprobar(p3 == .nada && p4 == .nada && p5 == .falta && p6 == .nada,
                "0.56: un tema que falta se avisa una vez y solo si sigue sin estar 2 s: \(p3) \(p4) \(p5) \(p6)")
    r.comprobar(v.mirar(f1, ahora: 9) == .leer, "0.56: si vuelve, se lee aunque tenga la firma conocida (la página vuelve a guardar)")
    v.conocer(f1)
    let p7 = v.mirar(nil, ahora: 10)
    let p8 = v.mirar(f2, ahora: 10.5)
    r.comprobar(p7 == .nada && p8 == .leer,
                "0.56: quien lo borra y lo escribe otra vez enseguida no hace que se avise de que falta: \(p7) \(p8)")
    // al guardar, no estaba: si vuelve, aunque sea con la misma firma, se entrega; mientras no está, no se avisa otra vez
    v.conocer(f2)
    v.darPorPerdido()
    let p9 = v.mirar(nil, ahora: 20)
    let p10 = v.mirar(nil, ahora: 23)
    let p11 = v.mirar(f2, ahora: 24)
    r.comprobar(p9 == .nada && p10 == .nada && p11 == .leer,
                "0.56: lo que no estaba al guardar se entrega al volver, aunque sea igual, sin avisar dos veces: \(p9) \(p10) \(p11)")
}
