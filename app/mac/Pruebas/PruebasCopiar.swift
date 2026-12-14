// Pruebas de copiar del visor propio (desde la 0.44; main/VISOR.md §7, «Copiar (0.44)», y §8): Copiar.swift con letras hechas
// a mano (lo que tiene que dar sale de scripts/visor/seleccion_regla.py, `copiar`, con esas mismas letras: el guion, la
// mayúscula, los saltos por hueco, renglón corto, tamaño, lista y tabla, la limpieza, un trozo de renglón, la columna que
// queda fuera y, desde la 0.45, el paso de una página a otra), con las letras del PDF de prueba del motor (CasosMotor.swift,
// sin PDFium) y, con PDFium, con las que da el motor de ese mismo PDF. Las cabeceras y los pies, en PruebasRepetidos.swift.

import Foundation
import CoreGraphics

/// Una letra hecha a mano para copiar: su código, su caja de dibujo (x, y, ancho, 0,7 del alto) y su caja holgada (x,
/// y − 0,25 del alto, ancho, alto). `generada`: sin caja, en x, y. `guion`: el guion de PDFium (código 2).
func letraC(_ codigo: UInt32, _ x: CGFloat, _ y: CGFloat, alto: CGFloat = 12, ancho: CGFloat = 5,
                    generada: Bool = false, guion: Bool = false) -> LetraPDF {
    let caja = generada ? CGRect(x: x, y: y, width: 0, height: 0) : CGRect(x: x, y: y, width: ancho, height: alto * 0.7)
    let holgada = generada ? caja : CGRect(x: x, y: y - alto * 0.25, width: ancho, height: alto)
    return LetraPDF(codigo: codigo, caja: caja, cajaHolgada: holgada, origen: CGPoint(x: x, y: y), generada: generada,
                    guion: guion, errorUnicode: false, angulo: 0, tamano: Double(alto))
}

/// Un renglón hecho a mano: sus letras de 5 puntos desde x (los espacios, de verdad, de 2,5), en la altura y; con `guion`,
/// acaba en el guion de PDFium; con `salto`, detrás el salto de renglón que añade PDFium (dos letras generadas)
func renglonC(_ texto: String, x: CGFloat = 50, y: CGFloat, alto: CGFloat = 12, guion: Bool = false,
                      salto: Bool = true) -> [LetraPDF] {
    var res: [LetraPDF] = []
    var cx = x
    for e in texto.unicodeScalars {
        if e == " " {
            res.append(letraC(32, cx, y, alto: alto, ancho: 2.5))
            cx += 2.5
        } else {
            res.append(letraC(e.value, cx, y, alto: alto))
            cx += 5
        }
    }
    if guion {
        res.append(letraC(2, cx, y, alto: alto, guion: true))
        cx += 5
    }
    if salto {
        res.append(letraC(13, cx, y, generada: true))
        res.append(letraC(10, cx, y, generada: true))
    }
    return res
}

/// Una fila de tabla hecha a mano: cada celda desde su x, con un espacio generado entre una y otra, y el salto de renglón
private func filaC(_ celdas: [(String, CGFloat)], y: CGFloat) -> [LetraPDF] {
    var res: [LetraPDF] = []
    for (n, (texto, x)) in celdas.enumerated() {
        if n > 0, let ultima = res.last { res.append(letraC(32, ultima.caja.minX + 5, y, generada: true)) }
        res += renglonC(texto, x: x, y: y, salto: false)
    }
    res.append(letraC(13, 400, y, generada: true))
    res.append(letraC(10, 400, y, generada: true))
    return res
}

/// Una página entera para copiar: sus letras, sus trozos y todas dentro
func entera(_ letras: [LetraPDF]) -> (letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet) {
    return (letras: letras, trozos: Seleccion.trozos(letras), dentro: IndexSet(integersIn: 0..<letras.count))
}

/// Lo que da `scripts/visor/seleccion_regla.py` (`copiar`) con la página 1 del PDF de prueba del motor, entera
/// (PDFium 160.0.8193.0, 14/12/2026): la palabra partida, unida; los renglones cortos y la tabla, cada uno en el suyo
let copiaPaginaMotor = "Una línea con año\nTexto que se parte: selección final.\nCelda A Celda B\nGirado"

func probarCopiar(_ r: inout ResultadoPruebas) {
    // un párrafo con una palabra partida, su último renglón corto, otro párrafo y un bloque tras un hueco
    let p1 = renglonC("Prima sexta septi inter", y: 700, guion: true) + renglonC("nacio quedo antes ahora", y: 686)
        + renglonC("fin.", y: 672) + renglonC("Nuevo parrafo aqui ya", y: 658) + renglonC("Otro bloque tras hueco", y: 620)
    let c1 = Copiar.texto(paginas: [entera(p1)])
    r.comprobar(c1.texto == "Prima sexta septi internacio quedo antes ahora fin.\nNuevo parrafo aqui ya\nOtro bloque tras hueco",
                "0.44: copiar un párrafo con la palabra partida, el renglón corto y el hueco (\(c1.texto.debugDescription))")
    r.comprobar(c1.cuentas.guionesQuitados == 1 && c1.cuentas.juntados == 2 && c1.cuentas.saltos == ["corto": 1, "hueco": 1]
                && c1.cuentas.renglones == 5 && c1.cuentas.paginas == 1,
                "0.44: lo que cuenta al copiar ese párrafo (\(c1.cuentas))")
    // con mayúscula detrás, el guion se queda
    let c2 = Copiar.texto(paginas: [entera(renglonC("Herfindahl", y: 700, guion: true) + renglonC("Hirschmann index", y: 686))])
    r.comprobar(c2.texto == "Herfindahl-Hirschmann index" && c2.cuentas.guionesDejados == 1 && c2.cuentas.guionesQuitados == 0,
                "0.44: con mayúscula detrás del guion, el guion se queda (\(c2.texto.debugDescription))")
    // un título más grande, el texto y una lista
    let p3 = renglonC("Titulo grande", y: 700, alto: 18) + renglonC("texto normal que sigue", y: 680)
        + renglonC("• punto uno", y: 666) + renglonC("• punto dos", y: 652)
    let c3 = Copiar.texto(paginas: [entera(p3)])
    r.comprobar(c3.texto == "Titulo grande\ntexto normal que sigue\n• punto uno\n• punto dos"
                && c3.cuentas.saltos == ["tamaño": 1, "lista": 1, "corto": 1],
                "0.44: el título (otro tamaño) y la lista, cada uno en su renglón (\(c3.texto.debugDescription), \(c3.cuentas.saltos))")
    // una fila de tabla: renglón a renglón, como está
    let p4 = renglonC("Antes de la tabla", y: 700) + filaC([("Celda A", 50), ("Celda B", 300)], y: 686) + renglonC("Fila dos", y: 672)
    let c4 = Copiar.texto(paginas: [entera(p4)])
    r.comprobar(c4.texto == "Antes de la tabla\nCelda A Celda B\nFila dos" && c4.cuentas.saltos == ["tabla": 2],
                "0.44: la fila de una tabla, en su renglón y como está (\(c4.texto.debugDescription))")
    // la limpieza: ligadura, guion blando, letra sin texto y dos espacios
    let c5 = Copiar.texto(paginas: [entera(renglonC("o\u{FB01}cina  eco\u{AD}nomia x\u{0}y", y: 700))])
    r.comprobar(c5.texto == "oficina economia xy" && c5.cuentas.ligaduras == 1 && c5.cuentas.guionesBlandos == 1
                && c5.cuentas.sinTexto == 1,
                "0.44: la ligadura en letras, fuera el guion blando y la letra sin texto, un solo espacio (\(c5.texto.debugDescription))")
    // 0.45: de una página a otra, el párrafo sigue (Copiar.saltoEntrePaginas), salvo tras un renglón corto, con otro tamaño
    // o con una lista; la palabra partida al final de la página, unida
    let c6 = Copiar.texto(paginas: [entera(renglonC("Fin de pagina", y: 100)), entera(renglonC("Principio", y: 700))])
    r.comprobar(c6.texto == "Fin de pagina Principio" && c6.cuentas.saltos == [:] && c6.cuentas.juntados == 1
                && c6.cuentas.paginas == 2,
                "0.45: de una página a otra, el párrafo sigue (\(c6.texto.debugDescription), \(c6.cuentas.saltos))")
    let c6b = Copiar.texto(paginas: [entera(renglonC("Una linea larga de verdad aqui", y: 114) + renglonC("Fin.", y: 100)),
                                     entera(renglonC("Principio", y: 700))])
    let c6c = Copiar.texto(paginas: [entera(renglonC("Fin de pagina", y: 100)), entera(renglonC("Titulo", y: 700, alto: 18))])
    let c6d = Copiar.texto(paginas: [entera(renglonC("Fin de pagina", y: 100)), entera(renglonC("• punto", y: 700))])
    let c6e = Copiar.texto(paginas: [entera(renglonC("Fin de pagi", y: 100, guion: true)), entera(renglonC("na sigue", y: 700))])
    r.comprobar(c6b.texto == "Una linea larga de verdad aqui Fin.\nPrincipio" && c6b.cuentas.saltos == ["corto": 1]
                && c6c.texto == "Fin de pagina\nTitulo" && c6c.cuentas.saltos == ["tamaño": 1]
                && c6d.texto == "Fin de pagina\n• punto" && c6d.cuentas.saltos == ["lista": 1]
                && c6e.texto == "Fin de pagina sigue" && c6e.cuentas.guionesQuitados == 1,
                "0.45: de una página a otra, salto tras un renglón corto, con otro tamaño o con una lista, y la palabra partida unida (\(c6b.texto.debugDescription), \(c6c.texto.debugDescription), \(c6d.texto.debugDescription), \(c6e.texto.debugDescription))")
    // solo una parte de un renglón, la columna que queda fuera y la selección que acaba en el guion
    let l7 = renglonC("Prima sexta septi", y: 700)
    let c7 = Copiar.texto(paginas: [(letras: l7, trozos: Seleccion.trozos(l7), dentro: IndexSet(integersIn: 6...10))])
    let f8 = filaC([("Celda A", 50), ("Celda B", 300)], y: 686)
    let t8 = Seleccion.trozos(f8)
    var d8 = IndexSet(integersIn: 0..<f8.count)
    if t8.count == 2 { d8.remove(integersIn: t8[1].primera...t8[1].ultima) }
    let c8 = Copiar.texto(paginas: [(letras: f8, trozos: t8, dentro: d8)])
    let c9 = Copiar.texto(paginas: [entera(renglonC("inter", y: 700, guion: true))])
    r.comprobar(c7.texto == "sexta" && t8.count == 2 && c8.texto == "Celda A" && c9.texto == "inter-",
                "0.44: un trozo de renglón, sin la columna de fuera y acabando en el guion (\(c7.texto.debugDescription), \(c8.texto.debugDescription), \(c9.texto.debugDescription))")
    // qué empieza una lista y qué empieza con mayúscula o cifra
    let listas = ["• uno", "1. uno", "(a) uno", "iv) uno", "c. 1990", "12) doce", "(3) tres", "- guion"]
    let noListas = ["123. no", "1.5 no", "Nada", "i.e. no", ""]
    r.comprobar(listas.allSatisfy { Copiar.empiezaLista($0) } && !noListas.contains { Copiar.empiezaLista($0) },
                "0.44: lo que empieza una lista (\(listas.filter { !Copiar.empiezaLista($0) }), \(noListas.filter { Copiar.empiezaLista($0) }))")
    r.comprobar(Copiar.mayusculaOCifra("Hola") && Copiar.mayusculaOCifra("3d") && Copiar.mayusculaOCifra("Él")
                && !Copiar.mayusculaOCifra("hola") && !Copiar.mayusculaOCifra("") && !Copiar.mayusculaOCifra("(a"),
                "0.44: qué empieza con mayúscula o cifra")
    // el registro: solo cuentas, nunca el texto
    let linea = Copiar.linea(c2.cuentas, caracteres: c2.texto.count)
    r.comprobar(!linea.contains("Herfindahl") && linea.contains("27 caracteres") && linea.contains("dejados 1"),
                "0.44: la línea del registro lleva cuentas y no el texto (\(linea))")
    // las letras del PDF de prueba del motor, sin PDFium: lo mismo que la copia en Python
    if let p = casosMotor.first(where: { $0.pagina == 1 }) {
        let letras = p.letras.map { letraDeCaso($0) }
        let c = Copiar.texto(paginas: [entera(letras)])
        r.comprobar(c.texto == copiaPaginaMotor && c.cuentas.guionesQuitados == 1,
                    "0.44: la página 1 del PDF de prueba, como la copia en Python (\(c.texto.debugDescription))")
    } else {
        r.comprobar(false, "0.44: falta la página 1 en CasosMotor.swift")
    }
    probarCopiarConPDFium(&r)
}

/// Con PDFium: la página 1 del PDF de prueba, con las letras que da el motor de verdad
private func probarCopiarConPDFium(_ r: inout ResultadoPruebas) {
    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    guard let datos = Data(base64Encoded: pdfMotorBase64) else {
        r.comprobar(false, "0.44: copiar con PDFium: el PDF de prueba no se puede leer del base64")
        return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-copiar-\(getpid()).pdf")
    do {
        try datos.write(to: url)
    } catch {
        r.comprobar(false, "0.44: copiar con PDFium: no se pudo escribir el PDF de prueba: \(error)")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }
    guard case .success(let doc) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "0.44: copiar con PDFium: no se pudo abrir el PDF de prueba")
        return
    }
    if case .success(let t) = motor.esperando({ doc.texto(pagina: 1) }) {
        let c = Copiar.texto(paginas: [entera(t.letras)])
        r.comprobar(c.texto == copiaPaginaMotor, "0.44: copiar con PDFium la página 1 del PDF de prueba (\(c.texto.debugDescription))")
    } else {
        r.comprobar(false, "0.44: copiar con PDFium: sin el texto de la página 1")
    }
    motor.esperando { doc.cerrar() }
}
