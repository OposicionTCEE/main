// Pruebas de los documentos del motor (app/mac/Visor/Motor.swift, desde la 0.17; main/VISOR.md §8): abrir un PDF que dura,
// tamaño visto de cada página sin cargarla, caja y giro, todas las letras con sus marcas (las generadas por PDFium, el guion
// de fin de renglón, el error de Unicode), qué letra toca cada punto, cerrar, soltar y usarlo desde muchos hilos.
//
// El PDF y lo que debe salir los genera scripts/visor/casos_motor.py con el PDFium de la nube, que es la misma versión que la
// app. El PDF lleva su propia fuente (Tipo 3), así que las cajas no dependen de las fuentes del Mac y se comparan a 0,01 pt.

import Foundation
import CoreGraphics

/// Una letra de CasosMotor.swift: lo que tiene que dar el motor.
struct LetraEsperada {
    let codigo: UInt32
    let caja: CGRect
    let holgada: CGRect
    let origen: CGPoint
    let generada: Bool
    let guion: Bool
    let error: Bool
    let angulo: Float
    let tamano: Double
}

/// Un punto del espacio PDF, la tolerancia (la misma en los dos ejes) y la letra que tiene que tocar (nil: ninguna).
struct PuntoEsperado {
    let punto: CGPoint
    let tolerancia: CGFloat
    let letra: Int?
}

/// Una página del PDF de prueba y todo lo que el motor tiene que dar de ella.
struct CasoPaginaMotor {
    let pagina: Int
    let tamano: CGSize
    let caja: CGRect
    let giro: Int
    let letras: [LetraEsperada]
    let puntos: [PuntoEsperado]
}

/// Lo que no coincide entre una letra del motor y la esperada, en palabras; vacío si coincide todo. Sin `cajas`, no se
/// comparan las dos cajas, que dependen del dibujo de la letra (fuentes sin incrustar: PruebasCorpus.swift).
func diferencias(_ l: LetraPDF, _ e: LetraEsperada, cajas: Bool = true) -> [String] {
    var d: [String] = []
    if l.codigo != e.codigo { d.append("código \(l.codigo), no \(e.codigo)") }
    if l.generada != e.generada { d.append(l.generada ? "generada" : "no generada") }
    if l.guion != e.guion { d.append(l.guion ? "guion" : "sin guion") }
    if l.errorUnicode != e.error { d.append(l.errorUnicode ? "con error de Unicode" : "sin error de Unicode") }
    if cajas && !cerca(l.caja, e.caja, 0.01) { d.append("caja \(l.caja), no \(e.caja)") }
    if cajas && !cerca(l.cajaHolgada, e.holgada, 0.01) { d.append("caja holgada \(l.cajaHolgada), no \(e.holgada)") }
    if !cerca(l.origen, e.origen, 0.01) { d.append("origen \(l.origen), no \(e.origen)") }
    if abs(l.angulo - e.angulo) > 0.001 { d.append("ángulo \(l.angulo), no \(e.angulo)") }
    if abs(l.tamano - e.tamano) > 0.01 { d.append("tamaño \(l.tamano), no \(e.tamano)") }
    return d
}

func probarMotor(_ r: inout ResultadoPruebas) {
    let motor = MotorPDFium.compartido

    // Lo que no necesita PDFium: los fallos nuevos en palabras y las cuentas de un TextoPagina
    r.comprobar(FalloMotor.cerrado.description == "el documento ya está cerrado", "texto de FalloMotor.cerrado")
    r.comprobar(FalloMotor.texto(pagina: 3).description == "no se pudo leer el texto de la página 3", "texto de FalloMotor.texto")
    let nada = CGRect.zero
    let real = LetraPDF(codigo: 97, caja: nada, cajaHolgada: nada, origen: .zero, generada: false, guion: false,
                        errorUnicode: false, angulo: 0, tamano: 12)
    let salto = LetraPDF(codigo: 13, caja: nada, cajaHolgada: nada, origen: .zero, generada: true, guion: false,
                         errorUnicode: false, angulo: 0, tamano: 1)
    let guion = LetraPDF(codigo: 2, caja: nada, cajaHolgada: nada, origen: .zero, generada: false, guion: true,
                         errorUnicode: true, angulo: 0, tamano: 12)
    let t = TextoPagina(pagina: 1, geometria: GeometriaPagina(caja: nada, giro: 0), letras: [real, salto, guion, salto])
    let cuentas = [t.generadas, t.guiones, t.erroresUnicode]
    r.comprobar(cuentas == [2, 1, 1], "cuentas de un TextoPagina (generadas, guiones, errores): \(cuentas)")
    let suelta = LetraPDF(codigo: 0xD800, caja: nada, cajaHolgada: nada, origen: .zero, generada: false, guion: false,
                          errorUnicode: false, angulo: 0, tamano: 1)
    let a: Unicode.Scalar = "a"
    r.comprobar(real.escalar == a, "LetraPDF.escalar de 97: \(String(describing: real.escalar))")
    r.comprobar(suelta.escalar == nil, "LetraPDF.escalar de una mitad de surrogado")

    guard MotorPDFium.disponible else {
        // Sin PDFium, abrir dice por qué
        let sin = motor.esperando { motor.abrir(URL(fileURLWithPath: "/no/importa.pdf")) }
        if case .failure(let fallo) = sin {
            r.comprobar(fallo == .sinPDFium, "sin PDFium, abrir da \(fallo)")
        } else {
            r.comprobar(false, "sin PDFium, abrir tenía que fallar")
        }
        return
    }

    // El PDF de prueba, en un fichero temporal
    guard let datos = Data(base64Encoded: pdfMotorBase64) else {
        r.comprobar(false, "el PDF de prueba del motor no se puede leer del base64")
        return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-motor-\(getpid()).pdf")
    do {
        try datos.write(to: url)
    } catch {
        r.comprobar(false, "no se pudo escribir el PDF de prueba del motor: \(error)")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }

    let antes = motor.esperando { motor.documentosAbiertos }
    let abierto = motor.esperando { motor.abrir(url) }
    guard case .success(let doc) = abierto else {
        r.comprobar(false, "no se pudo abrir el PDF de prueba del motor: \(abierto)")
        return
    }
    r.comprobar(doc.paginas == paginasPDFMotor, "el PDF de prueba tiene \(doc.paginas) páginas, no \(paginasPDFMotor)")
    r.comprobar(motor.esperando { motor.documentosAbiertos } == antes + 1, "al abrir, un documento abierto más")

    // Página a página: tamaño sin cargarla, geometría, letras y puntos. El documento sigue abierto entre una llamada y otra.
    for caso in casosMotor {
        let n = "página \(caso.pagina)"
        switch motor.esperando({ doc.tamano(pagina: caso.pagina) }) {
        case .success(let tam): r.comprobar(cerca(tam, caso.tamano, 0.01), "\(n): tamaño \(tam), no \(caso.tamano)")
        case .failure(let fallo): r.comprobar(false, "\(n): tamaño: \(fallo)")
        }
        switch motor.esperando({ doc.geometria(pagina: caso.pagina) }) {
        case .success(let g):
            r.comprobar(cerca(g.caja, caso.caja, 0.01) && g.giro == caso.giro, "\(n): caja \(g.caja) y giro \(g.giro), no \(caso.caja) y \(caso.giro)")
            r.comprobar(cerca(g.tamanoVisto, caso.tamano, 0.01), "\(n): GeometriaPagina ve \(g.tamanoVisto), no \(caso.tamano)")
        case .failure(let fallo):
            r.comprobar(false, "\(n): geometría: \(fallo)")
        }
        switch motor.esperando({ doc.texto(pagina: caso.pagina) }) {
        case .success(let texto):
            r.comprobar(texto.pagina == caso.pagina && texto.letras.count == caso.letras.count,
                        "\(n): \(texto.letras.count) letras, no \(caso.letras.count)")
            r.comprobar(cerca(texto.geometria.caja, caso.caja, 0.01), "\(n): el texto trae la caja \(texto.geometria.caja)")
            for (i, (l, e)) in zip(texto.letras, caso.letras).enumerated() {
                let d = diferencias(l, e)
                r.comprobar(d.isEmpty, "\(n), letra \(i): " + d.joined(separator: "; "))
            }
        case .failure(let fallo):
            r.comprobar(false, "\(n): texto: \(fallo)")
        }
        // Los puntos, de una vez por tolerancia (la página se carga una vez para todos)
        for tolerancia in Set(caso.puntos.map { $0.tolerancia }).sorted() {
            let grupo = caso.puntos.filter { $0.tolerancia == tolerancia }
            let tam = CGSize(width: tolerancia, height: tolerancia)
            switch motor.esperando({ doc.letras(pagina: caso.pagina, en: grupo.map { $0.punto }, tolerancia: tam) }) {
            case .success(let res):
                for (p, i) in zip(grupo, res) {
                    let dice = i.map { String($0) } ?? "ninguna"
                    let espera = p.letra.map { String($0) } ?? "ninguna"
                    r.comprobar(i == p.letra, "\(n): el punto \(p.punto) ±\(tolerancia) toca la letra \(dice), no \(espera)")
                }
                r.comprobar(res.count == grupo.count, "\(n): \(res.count) respuestas para \(grupo.count) puntos")
            case .failure(let fallo):
                r.comprobar(false, "\(n): puntos ±\(tolerancia): \(fallo)")
            }
        }
    }

    // Un punto suelto
    if let caso = casosMotor.first, let p = caso.puntos.first {
        let res = motor.esperando { doc.letra(pagina: caso.pagina, en: p.punto, tolerancia: CGSize(width: p.tolerancia, height: p.tolerancia)) }
        if case .success(let i) = res {
            r.comprobar(i == p.letra, "un punto suelto toca la letra \(String(describing: i))")
        } else {
            r.comprobar(false, "un punto suelto: \(res)")
        }
    }

    // Páginas que no existen
    let ultima = paginasPDFMotor
    for mala in [0, ultima + 1] {
        let tam = motor.esperando { doc.tamano(pagina: mala) }
        let txt = motor.esperando { doc.texto(pagina: mala) }
        var bien = false
        if case .failure(.pagina(mala)) = tam, case .failure(.pagina(mala)) = txt { bien = true }
        r.comprobar(bien, "la página \(mala) no existe: tamaño \(tam), texto \(txt)")
    }

    // El mismo documento desde 16 hilos a la vez: la cola los pone en fila y todos salen bien (I1)
    let grupo = DispatchGroup()
    let candado = NSLock()
    var bien = 0
    for i in 0..<16 {
        grupo.enter()
        DispatchQueue.global().async {
            motor.en {
                let caso = casosMotor[i % 2]
                if case .success(let texto) = doc.texto(pagina: caso.pagina), texto.letras.count == caso.letras.count {
                    candado.lock()
                    bien += 1
                    candado.unlock()
                }
                grupo.leave()
            }
        }
    }
    let aTiempo = grupo.wait(timeout: .now() + 30) == .success
    r.comprobar(aTiempo && bien == 16, "16 lecturas del mismo documento a la vez: \(bien) bien\(aTiempo ? "" : ", y no acabaron en 30 s")")

    // Cerrar: después todo da .cerrado, cerrar otra vez no hace nada y el documento ya no cuenta
    let cerrado = motor.esperando { () -> (Bool, Result<TextoPagina, FalloMotor>, Result<CGSize, FalloMotor>, Int) in
        doc.cerrar()
        doc.cerrar()
        return (doc.abierto, doc.texto(pagina: 1), doc.tamano(pagina: 1), motor.documentosAbiertos)
    }
    var cerradoBien = !cerrado.0 && cerrado.3 == antes
    if case .failure(.cerrado) = cerrado.1, case .failure(.cerrado) = cerrado.2 {} else { cerradoBien = false }
    r.comprobar(cerradoBien, "después de cerrar: abierto \(cerrado.0), texto \(cerrado.1), tamaño \(cerrado.2), abiertos \(cerrado.3) (antes \(antes))")

    // Soltar sin cerrar: el deinit manda el cierre a la cola y el documento deja de contar
    do {
        let otro = motor.esperando { motor.abrir(url) }
        if case .success(let d) = otro {
            r.comprobar(motor.esperando { d.abierto }, "el segundo documento se abre")
        } else {
            r.comprobar(false, "no se pudo abrir el PDF de prueba otra vez: \(otro)")
        }
    }
    let despues = motor.esperando { motor.documentosAbiertos }
    r.comprobar(despues == antes, "al soltar un documento sin cerrarlo se cierra solo: \(despues) abiertos, no \(antes)")

    // Abrir lo que no existe
    let noHay = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-no-existe-motor-\(getpid()).pdf")
    let fallo = motor.esperando { motor.abrir(noHay) }
    if case .failure(.abrir(let codigo)) = fallo {
        r.comprobar(codigo == errorFicheroQueNoExiste, "abrir un fichero que no existe da el error \(codigo)")
    } else {
        r.comprobar(false, "abrir un fichero que no existe tenía que fallar: \(fallo)")
    }
}
