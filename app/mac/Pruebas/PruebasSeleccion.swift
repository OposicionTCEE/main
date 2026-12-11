// Pruebas de la selección del visor propio (desde la 0.40; main/VISOR.md §7 y §8): Seleccion.swift con letras hechas a mano
// y con las del PDF de prueba del motor (CasosMotor.swift: la letra de cada punto tiene que ser la que dio PDFium en la nube;
// lo que se pinta, lo que da scripts/visor/seleccion_regla.py con esas mismas letras), LetrasRecientes (R6) y, con PDFium,
// la letra de cada punto de una rejilla del PDF de prueba frente a la del propio motor (FPDFText_GetCharIndexAtPos).

import Foundation
import CoreGraphics

/// Una letra de CasosMotor.swift como la da el motor
func letraDeCaso(_ e: LetraEsperada) -> LetraPDF {
    return LetraPDF(codigo: e.codigo, caja: e.caja, cajaHolgada: e.holgada, origen: e.origen, generada: e.generada,
                    guion: e.guion, errorUnicode: e.error, angulo: e.angulo, tamano: e.tamano)
}

/// Una letra hecha a mano: su letra, su caja de dibujo (x, y, ancho, 7 de alto) y su caja holgada (la misma, con 2,5 puntos
/// más por arriba y por abajo: 12 de alto). `generada`: un espacio que añadió PDFium (sin caja, en el punto x, y).
private func letraMano(_ c: Character, _ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, generada: Bool = false) -> LetraPDF {
    let codigo = c.unicodeScalars.first.map { $0.value } ?? 0
    let caja = generada ? CGRect(x: x, y: y, width: 0, height: 0) : CGRect(x: x, y: y, width: ancho, height: 7)
    let holgada = generada ? caja : CGRect(x: x, y: y - 2.5, width: ancho, height: 12)
    return LetraPDF(codigo: codigo, caja: caja, cajaHolgada: holgada, origen: CGPoint(x: x, y: y), generada: generada,
                    guion: false, errorUnicode: false, angulo: 0, tamano: 10)
}

/// Un renglón hecho a mano: palabras de letras de 5 puntos de ancho, cada una a partir de su x, en la altura y; entre dos
/// palabras, un espacio de verdad (`real`) o uno generado
private func renglonMano(_ palabras: [(String, CGFloat)], y: CGFloat, real: Bool) -> [LetraPDF] {
    var res: [LetraPDF] = []
    for (n, (palabra, x0)) in palabras.enumerated() {
        if n > 0 {
            let x = res.last.map { $0.caja.maxX } ?? x0
            res.append(real ? letraMano(" ", x, y, 2) : letraMano(" ", x, y, 0, generada: true))
        }
        for (i, c) in palabra.enumerated() { res.append(letraMano(c, x0 + CGFloat(i) * 5, y, 5)) }
    }
    return res
}

func probarSeleccion(_ r: inout ResultadoPruebas) {
    probarOrdenSeleccion(&r)
    probarLetraDePunto(&r)
    probarCajasSeleccion(&r)
    probarLetrasRecientes(&r)
    probarSeleccionConPDFium(&r)
}

/// El orden de las letras, lo seleccionado en cualquier sentido y su tramo en cada página
private func probarOrdenSeleccion(_ r: inout ResultadoPruebas) {
    let a = LetraDePagina(pagina: 2, indice: 5)
    r.comprobar(a < LetraDePagina(pagina: 3, indice: 0), "selección: la página manda en el orden")
    r.comprobar(a < LetraDePagina(pagina: 2, indice: 6) && !(a < a), "selección: dentro de la página, el índice")
    let s = SeleccionTexto(ancla: LetraDePagina(pagina: 3, indice: 10), foco: LetraDePagina(pagina: 1, indice: 4))
    r.comprobar(s.desde == LetraDePagina(pagina: 1, indice: 4) && s.hasta == LetraDePagina(pagina: 3, indice: 10),
                "selección hacia atrás: de \(s.desde) a \(s.hasta)")
    r.comprobar(s.paginas == 1...3, "selección: páginas \(s.paginas)")
    r.comprobar(s.tramo(pagina: 1, cuantas: 50) == 4...49, "selección: tramo de la primera página \(String(describing: s.tramo(pagina: 1, cuantas: 50)))")
    r.comprobar(s.tramo(pagina: 2, cuantas: 30) == 0...29, "selección: la página de en medio, entera")
    r.comprobar(s.tramo(pagina: 3, cuantas: 20) == 0...10, "selección: tramo de la última página")
    r.comprobar(s.tramo(pagina: 4, cuantas: 10) == nil && s.tramo(pagina: 2, cuantas: 0) == nil,
                "selección: sin tramo fuera de sus páginas o en una página sin letras")
    let atras = SeleccionTexto(ancla: LetraDePagina(pagina: 1, indice: 9), foco: LetraDePagina(pagina: 1, indice: 3))
    r.comprobar(atras.tramo(pagina: 1, cuantas: 20) == 3...9, "selección hacia atrás en una página: 3...9")
    let larga = SeleccionTexto(ancla: LetraDePagina(pagina: 1, indice: 5), foco: LetraDePagina(pagina: 1, indice: 30))
    r.comprobar(larga.tramo(pagina: 1, cuantas: 20) == 5...19, "selección: el tramo no pasa de las letras de la página")
    // la página más cercana a un punto del lienzo y un punto dentro de un recuadro
    let marcos = [CGRect(x: 16, y: 16, width: 100, height: 200), CGRect(x: 16, y: 228, width: 100, height: 200)]
    r.comprobar(Seleccion.paginaCercana(CGPoint(x: 50, y: 100), marcos: marcos) == 1, "página cercana: dentro de la 1")
    r.comprobar(Seleccion.paginaCercana(CGPoint(x: 50, y: 220), marcos: marcos) == 1, "página cercana: en el hueco, más cerca de la 1")
    r.comprobar(Seleccion.paginaCercana(CGPoint(x: 50, y: 225), marcos: marcos) == 2, "página cercana: en el hueco, más cerca de la 2")
    r.comprobar(Seleccion.paginaCercana(CGPoint(x: 500, y: 300), marcos: marcos) == 2, "página cercana: a la derecha de la 2")
    r.comprobar(Seleccion.paginaCercana(CGPoint(x: 0, y: 0), marcos: []) == nil, "página cercana: sin páginas, ninguna")
    r.comprobar(Seleccion.dentro(CGPoint(x: 5, y: 500), de: CGRect(x: 0, y: 0, width: 100, height: 100)) == CGPoint(x: 5, y: 100),
                "un punto de fuera, al borde del recuadro")
}

/// La letra de un punto: la copia de FPDFText_GetCharIndexAtPos con los puntos de CasosMotor.swift y la regla v0 entera
private func probarLetraDePunto(_ r: inout ResultadoPruebas) {
    var puntos = 0
    for caso in casosMotor {
        let letras = caso.letras.map { letraDeCaso($0) }
        for p in caso.puntos {
            let i = Seleccion.letraEn(p.punto, letras: letras, tolerancia: p.tolerancia)
            puntos += 1
            r.comprobar(i == p.letra, "letra de un punto, página \(caso.pagina): \(p.punto) ±\(p.tolerancia) da \(String(describing: i)), no \(String(describing: p.letra))")
        }
    }
    r.comprobar(puntos >= 60, "letra de un punto: solo \(puntos) puntos en CasosMotor.swift")
    guard let p1 = casosMotor.first(where: { $0.pagina == 1 }) else {
        r.comprobar(false, "CasosMotor.swift sin la página 1")
        return
    }
    let letras = p1.letras.map { letraDeCaso($0) }
    // lo mismo que seleccion_regla.letra con esas letras (11/12/2026)
    let casos: [(CGPoint, Int, String)] = [
        (CGPoint(x: 23.96, y: 274.32), 0, "debajo"),
        (CGPoint(x: 5, y: 273), 0, "la más cercana, a 16 pt"),      // el margen izquierdo del primer renglón
        (CGPoint(x: 200, y: 273), 44, "la más cercana, a 41 pt"),   // a la derecha: el guion del renglón de abajo está más cerca
        (CGPoint(x: 10, y: 240), 45, "la más cercana, a 10 pt"),
        (CGPoint(x: 330, y: 205), 72, "la más cercana, a 39 pt"),
        (CGPoint(x: 380, y: 20), 75, "la más cercana, a 21 pt"),    // bajo el texto girado
        (CGPoint(x: 64, y: 203), 65, "a menos de 10 pt"),           // el espacio que añadió PDFium entre las dos celdas
    ]
    for (p, esperada, como) in casos {
        let res = Seleccion.letra(en: p, letras: letras)
        r.comprobar(res?.indice == esperada && res?.como == como,
                    "regla v0: \(p) da \(String(describing: res)), no \(esperada) («\(como)»)")
    }
    r.comprobar(Seleccion.letra(en: CGPoint(x: 10, y: 10), letras: []) == nil, "regla v0: una página sin letras, ninguna")
    let blancos = [letraMano(" ", 10, 10, 3), letraMano(" ", 14, 10, 0, generada: true)]
    r.comprobar(Seleccion.letra(en: CGPoint(x: 100, y: 100), letras: blancos) == nil, "regla v0: solo blancos, ninguna")
    r.comprobar(Seleccion.texto(letras, desde: 39, hasta: 48) == "selec\u{FFFE}ción",
                "el texto de una palabra partida: «\(Seleccion.texto(letras, desde: 39, hasta: 48))»")
    r.comprobar(Seleccion.texto(letras, desde: 5, hasta: 2).isEmpty, "el texto de un tramo vacío")
}

/// Lo que se pinta: renglones y huecos
private func probarCajasSeleccion(_ r: inout ResultadoPruebas) {
    r.comprobar(Seleccion.mediana([3, 1, 2]) == 2 && Seleccion.mediana([4, 1, 3, 2]) == 2.5 && Seleccion.mediana([]) == 0,
                "la mediana")
    // Con las letras de la página 1 de CasosMotor.swift, lo mismo que seleccion_regla.cajas (11/12/2026)
    if let p1 = casosMotor.first(where: { $0.pagina == 1 }) {
        let letras = p1.letras.map { letraDeCaso($0) }
        let esperado: [(ClosedRange<Int>, [CGRect])] = [
            (0...16, [CGRect(x: 20, y: 267.48, width: 97.404, height: 11.4)]),
            (19...63, [CGRect(x: 20, y: 247.48, width: 144.768, height: 11.16), CGRect(x: 20, y: 233.48, width: 51.36, height: 11.4),
                       CGRect(x: 20, y: 197.48, width: 30.684, height: 11.16)]),
            (0...80, [CGRect(x: 20, y: 267.48, width: 97.404, height: 11.4), CGRect(x: 20, y: 247.48, width: 144.768, height: 11.16),
                      CGRect(x: 20, y: 233.48, width: 51.36, height: 11.4), CGRect(x: 20, y: 197.48, width: 42.024, height: 11.16),
                      CGRect(x: 250, y: 197.48, width: 42.024, height: 11.16), CGRect(x: 371.36, y: 40, width: 11.16, height: 37.356)]),
        ]
        for (tramo, cajas) in esperado {
            let res = Seleccion.cajas(letras, desde: tramo.lowerBound, hasta: tramo.upperBound)
            let bien = res.count == cajas.count && zip(res, cajas).allSatisfy { cerca($0, $1, 0.002) }
            r.comprobar(bien, "pintar las letras \(tramo) de la página de prueba: \(res), no \(cajas)")
        }
    }
    // A mano: palabras de letras de 5 puntos con 12 de alto holgado (el límite: 12 puntos; con espacio de verdad, 36)
    func trozos(_ palabras: [(String, CGFloat)], real: Bool) -> Int {
        let l = renglonMano(palabras, y: 100, real: real)
        return Seleccion.cajas(l, desde: 0, hasta: l.count - 1).count
    }
    r.comprobar(trozos([("ab", 0), ("cd", 14)], real: false) == 1, "pintar: un hueco pequeño (4 pt) con espacio generado, seguido")
    r.comprobar(trozos([("ab", 0), ("cd", 21)], real: false) == 1, "pintar: hueco de 11 pt, menos de un alto, seguido")
    r.comprobar(trozos([("ab", 0), ("cd", 23)], real: false) == 2, "pintar: hueco de 13 pt con espacio generado, partido")
    r.comprobar(trozos([("ab", 0), ("cd", 30)], real: true) == 1, "pintar: hueco de 20 pt con un espacio de verdad, seguido")
    r.comprobar(trozos([("ab", 0), ("cd", 50)], real: true) == 2, "pintar: hueco de 40 pt con un espacio de verdad, partido")
    r.comprobar(trozos([("ab", 0), ("cd", 60), ("ef", 70), ("gh", 120)], real: false) == 3,
                "pintar: una fila de tabla con tres columnas, tres trozos")
    // sin ningún espacio entre las letras y un hueco grande: partido como con uno generado
    let pegadas = [letraMano("a", 0, 100, 5), letraMano("b", 20, 100, 5)]
    r.comprobar(Seleccion.cajas(pegadas, desde: 0, hasta: 1).count == 2, "pintar: hueco de 15 pt sin espacio, partido")
    r.comprobar(!Seleccion.conEspacio(pegadas, 0, 1), "sin letras entre dos seguidas, sin espacio")
    // dos renglones: dos trozos, aunque sus letras estén seguidas en el texto
    let dos = renglonMano([("ab", 0)], y: 100, real: false) + renglonMano([("cd", 0)], y: 80, real: false)
    r.comprobar(Seleccion.cajas(dos, desde: 0, hasta: 3).count == 2, "pintar: dos renglones, dos trozos")
    // texto girado 90°: el renglón va a lo alto y el hueco se mide a lo alto
    func girada(_ y: CGFloat) -> LetraPDF {
        LetraPDF(codigo: 97, caja: CGRect(x: 100, y: y, width: 7, height: 5), cajaHolgada: CGRect(x: 97.5, y: y, width: 12, height: 5),
                 origen: CGPoint(x: 100, y: y), generada: false, guion: false, errorUnicode: false, angulo: 1.5708, tamano: 10)
    }
    let vertical = [girada(0), girada(5), girada(10), girada(40), girada(45)]
    let cv = Seleccion.cajas(vertical, desde: 0, hasta: 4)
    r.comprobar(cv.count == 2 && cerca(cv[0], CGRect(x: 97.5, y: 0, width: 12, height: 15), 0.001),
                "pintar texto girado: partido a lo alto (\(cv))")
    // lo que no se pinta: blancos, generadas y tramos vacíos o fuera
    r.comprobar(Seleccion.cajas([letraMano(" ", 0, 100, 3), letraMano(" ", 3, 100, 0, generada: true)], desde: 0, hasta: 1).isEmpty,
                "pintar: solo blancos, nada")
    let l = renglonMano([("abc", 0)], y: 100, real: false)
    r.comprobar(Seleccion.cajas(l, desde: 2, hasta: 1).isEmpty && Seleccion.cajas(l, desde: -5, hasta: 99).count == 1,
                "pintar: tramo vacío, nada; fuera de las letras, se recorta")
}

/// R6: las letras de las últimas páginas usadas, en total
private func probarLetrasRecientes(_ r: inout ResultadoPruebas) {
    let g = GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 100, height: 100), giro: 0)
    func texto(_ p: Int, _ n: Int) -> TextoPagina {
        TextoPagina(pagina: p, geometria: g, letras: Array(repeating: letraMano("a", 0, 0, 5), count: n))
    }
    let lr = LetrasRecientes(capacidad: 3)
    lr.poner(texto(1, 10), doc: 1)
    lr.poner(texto(2, 10), doc: 1)
    lr.poner(texto(3, 10), doc: 1)
    r.comprobar(lr.letras(doc: 1, pagina: 1) != nil, "R6: la página 1 está")      // y pasa a ser la última usada
    lr.poner(texto(4, 10), doc: 1)
    r.comprobar(lr.paginas == 3 && lr.letras(doc: 1, pagina: 2) == nil && lr.letras(doc: 1, pagina: 1) != nil,
                "R6: al pasar de 3, fuera la que hace más que no se usa (la 2)")
    lr.poner(texto(1, 20), doc: 2)
    r.comprobar(lr.paginas == 3 && lr.letras(doc: 1, pagina: 3) == nil, "R6: en total, no por documento")
    r.comprobar(lr.letras(doc: 2, pagina: 1)?.letras.count == 20, "R6: cada documento con lo suyo")
    r.comprobar(lr.bytes == 40 * MemoryLayout<LetraPDF>.stride, "R6: lo que ocupan, \(lr.bytes) bytes")
    lr.soltarTodo(salvo: 2)
    r.comprobar(lr.paginas == 1 && lr.letras(doc: 2, pagina: 1) != nil, "R6: aviso grave, solo las de la pestaña a la vista")
    lr.soltar(doc: 2)
    r.comprobar(lr.paginas == 0 && lr.bytes == 0, "R6: al cerrar o vaciar, fuera las de su documento")
    lr.poner(texto(5, 1), doc: 1)
    r.comprobar(lr.paginas == 1, "R6: después de soltar, se sigue guardando")
}

/// Con PDFium: la letra de cada punto de una rejilla de las páginas del PDF de prueba, con las letras que da el motor,
/// frente a FPDFText_GetCharIndexAtPos (tolerancias de 5, 10 y 20 puntos)
private func probarSeleccionConPDFium(_ r: inout ResultadoPruebas) {
    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    guard let datos = Data(base64Encoded: pdfMotorBase64) else {
        r.comprobar(false, "selección con PDFium: el PDF de prueba no se puede leer del base64")
        return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-seleccion-\(getpid()).pdf")
    do {
        try datos.write(to: url)
    } catch {
        r.comprobar(false, "selección con PDFium: no se pudo escribir el PDF de prueba: \(error)")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }
    guard case .success(let doc) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "selección con PDFium: no se pudo abrir el PDF de prueba")
        return
    }
    var comparados = 0
    var distintos: [String] = []
    for k in 1...max(1, doc.paginas) where k <= doc.paginas {
        guard case .success(let texto) = motor.esperando({ doc.texto(pagina: k) }) else {
            r.comprobar(false, "selección con PDFium: sin el texto de la página \(k)")
            continue
        }
        let caja = texto.geometria.caja.insetBy(dx: -15, dy: -15)
        var puntos: [CGPoint] = []
        var y = caja.minY
        while y <= caja.maxY {
            var x = caja.minX
            while x <= caja.maxX {
                puntos.append(CGPoint(x: x, y: y))
                x += 6.5
            }
            y += 4.5
        }
        for t: CGFloat in [5, 10, 20] {
            guard case .success(let res) = motor.esperando({
                doc.letras(pagina: k, en: puntos, tolerancia: CGSize(width: t, height: t))
            }) else {
                r.comprobar(false, "selección con PDFium: la página \(k) no contesta a los puntos ±\(t)")
                continue
            }
            for (p, i) in zip(puntos, res) {
                comparados += 1
                let copia = Seleccion.letraEn(p, letras: texto.letras, tolerancia: t)
                if copia != i && distintos.count < 5 {
                    distintos.append("página \(k), \(p) ±\(t): PDFium \(String(describing: i)), la copia \(String(describing: copia))")
                }
            }
        }
    }
    motor.esperando { doc.cerrar() }
    r.comprobar(comparados > 1000, "selección con PDFium: solo \(comparados) puntos comparados")
    r.comprobar(distintos.isEmpty, "la letra de un punto no es la de PDFium: " + distintos.joined(separator: "; "))
}
