// Pruebas de app/mac/Visor/Busqueda.swift y de EnlacePDF.seSigue (desde la 0.18; main/VISOR.md §8), sin PDFium: letras
// hechas a mano, con lo que da cada regla (plegar, blancos, palabra partida, letra desconocida, huecos generados, renglones).

import Foundation
import CoreGraphics

/// Una letra de prueba de 5 × 10 pt con el origen abajo a la izquierda en (x, y).
private func letraDePrueba(_ c: Unicode.Scalar, _ x: CGFloat, _ y: CGFloat = 100, generada: Bool = false,
                           guion: Bool = false, codigo: UInt32? = nil) -> LetraPDF {
    let caja = generada ? CGRect(x: x, y: y, width: 0, height: 0) : CGRect(x: x, y: y, width: 5, height: 10)
    return LetraPDF(codigo: codigo ?? c.value, caja: caja, cajaHolgada: caja, origen: CGPoint(x: x, y: y),
                    generada: generada, guion: guion, errorUnicode: false, angulo: 0, tamano: generada ? 1 : 10)
}

/// Letras seguidas de un texto, en un renglón que empieza en x.
private func renglon(_ texto: String, desde x: CGFloat, y: CGFloat = 100) -> [LetraPDF] {
    var res: [LetraPDF] = []
    var posicion = x
    for c in texto.unicodeScalars {
        res.append(letraDePrueba(c, posicion, y))
        posicion += 5
    }
    return res
}

private func paginaDePrueba(_ letras: [LetraPDF]) -> TextoPagina {
    return TextoPagina(pagina: 1, geometria: GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 600, height: 800), giro: 0),
                       letras: letras)
}

private func cadena(_ escalares: [Unicode.Scalar]) -> String {
    var s = ""
    s.unicodeScalars.append(contentsOf: escalares)
    return s
}

func probarBusqueda(_ r: inout ResultadoPruebas) {
    // Plegar: sin mayúsculas, tildes, ligaduras ni anchos
    r.comprobar(Busqueda.plegar("ÁÉÍÓÚÑÜ áéíóúñü") == "aeiounu aeiounu", "plegar las vocales con tilde, la ñ y la ü")
    r.comprobar(Busqueda.plegar("\u{FB01}nanzas") == "finanzas", "plegar la ligadura fi")
    r.comprobar(Busqueda.plegar("ＡＢＣ") == "abc", "plegar letras de ancho completo")
    r.comprobar(cadena(Busqueda.consulta("  Hola \n  MUNDO\t ")) == "hola mundo",
                "la consulta, con los blancos juntos y sin los de los extremos: «\(cadena(Busqueda.consulta("  Hola \n  MUNDO\t ")))»")
    r.comprobar(Busqueda.consulta(" \n\t ").isEmpty, "una consulta solo de blancos queda vacía")

    // El texto plegado de unas letras: blancos y generadas en un espacio, el guion fuera, la desconocida como U+FFFD
    let espacio: Unicode.Scalar = " "
    let salto = [letraDePrueba("A", 0), letraDePrueba(espacio, 5), letraDePrueba(espacio, 10),
                 letraDePrueba("\r", 15, generada: true), letraDePrueba("\n", 15, generada: true), letraDePrueba("b", 0, 80)]
    let plegado = Busqueda.plegado(salto)
    r.comprobar(cadena(plegado.escalares) == "a b" && plegado.letra == [0, 1, 5],
                "plegado con blancos y un salto: «\(cadena(plegado.escalares))» \(plegado.letra)")
    let desconocida = [letraDePrueba("a", 0), letraDePrueba("?", 5, codigo: 0), letraDePrueba("b", 10)]
    r.comprobar(cadena(Busqueda.plegado(desconocida).escalares) == "a\u{FFFD}b", "una letra sin Unicode queda como U+FFFD")
    r.comprobar(Busqueda.buscar("ab", en: paginaDePrueba(desconocida)).isEmpty, "la letra sin Unicode no se salta al buscar")

    // La palabra partida con guion a final de renglón se encuentra entera, con un recuadro por renglón
    var partida = renglon("selec", desde: 0, y: 100)
    partida.append(letraDePrueba("-", 25, 100, guion: true, codigo: 2))
    partida += renglon("ción", desde: 0, y: 80)
    let hp = Busqueda.buscar("SELECCION", en: paginaDePrueba(partida))
    let cajasPartida = [CGRect(x: 0, y: 100, width: 30, height: 10), CGRect(x: 0, y: 80, width: 20, height: 10)]
    r.comprobar(hp.count == 1 && hp.first?.primera == 0 && hp.first?.ultima == 9 && hp.first?.cajas == cajasPartida,
                "la palabra partida: \(hp)")

    // Un hueco con un espacio generado parte el recuadro: no se tapa el hueco entre dos celdas
    let celdas = [letraDePrueba("A", 0), letraDePrueba(espacio, 5, generada: true), letraDePrueba("B", 200)]
    let hc = Busqueda.buscar("a b", en: paginaDePrueba(celdas))
    let cajasCeldas = [CGRect(x: 0, y: 100, width: 5, height: 10), CGRect(x: 200, y: 100, width: 5, height: 10)]
    r.comprobar(hc.count == 1 && hc.first?.primera == 0 && hc.first?.ultima == 2 && hc.first?.cajas == cajasCeldas,
                "dos celdas lejanas: \(hc)")

    // Hallazgos sin solaparse, y las mayúsculas y tildes no cuentan
    r.comprobar(Busqueda.buscar("aa", en: paginaDePrueba(renglon("aaaa", desde: 0))).map { $0.primera } == [0, 2],
                "«aa» en «aaaa»: dos hallazgos sin solaparse")
    r.comprobar(Busqueda.buscar("A", en: paginaDePrueba(renglon("Aaáx", desde: 0))).count == 3, "«A» encuentra a, A y á")
    r.comprobar(Busqueda.buscar("", en: paginaDePrueba(renglon("abc", desde: 0))).isEmpty, "buscar nada no encuentra nada")
    r.comprobar(Busqueda.buscar("abcd", en: paginaDePrueba(renglon("abc", desde: 0))).isEmpty, "buscar más de lo que hay")

    // 0.29: con la consulta y el plegado ya hechos, lo mismo; y la cuenta en el texto guardado (R7), sin la página
    let partidaPagina = paginaDePrueba(partida)
    let q = Busqueda.consulta("SELECCION")
    let pl = Busqueda.plegado(partida)
    r.comprobar(Busqueda.buscar(q, en: partidaPagina, plegado: pl) == hp && Busqueda.cuenta(q, en: pl.escalares) == 1,
                "0.29: buscar con la consulta y el plegado ya hechos da lo mismo, y la cuenta en el texto guardado, 1")
    let aaaa = Busqueda.plegado(renglon("aaaa xaa", desde: 0)).escalares
    r.comprobar(Busqueda.cuenta(Busqueda.consulta("aa"), en: aaaa) == 3 && Busqueda.cuenta([], en: aaaa) == 0
                && Busqueda.cuenta(Busqueda.consulta("aaaaaaaaaa"), en: aaaa) == 0,
                "0.29: la cuenta, sin solaparse, como buscar: «aa» en «aaaa xaa», 3; nada, 0; más de lo que hay, 0")

    // Renglones
    let a = CGRect(x: 0, y: 100, width: 10, height: 10)
    r.comprobar(Busqueda.mismoRenglon(a, CGRect(x: 20, y: 102, width: 10, height: 10), vertical: false), "mismo renglón")
    r.comprobar(!Busqueda.mismoRenglon(a, CGRect(x: 0, y: 86, width: 10, height: 10), vertical: false), "el renglón de abajo")
    r.comprobar(Busqueda.mismoRenglon(a, CGRect(x: 2, y: 130, width: 10, height: 10), vertical: true), "mismo renglón girado")

    // Qué enlaces se siguen: los de otra página, http, https y file; ni correo ni teléfono ni otros
    let caja = CGRect(x: 0, y: 0, width: 10, height: 10)
    let siguen: [(AccionEnlace, Bool)] = [
        (.pagina(DestinoPDF(pagina: 2, x: nil, y: nil)), true), (.uri("https://example.com"), true),
        (.uri("HTTP://EXAMPLE.COM"), true), (.uri("file:///Users/x/a.pdf"), true), (.uri("mailto:a@b.es"), false),
        (.uri("tel:+34600000000"), false), (.uri("https"), false), (.otra("abrir: programa.app"), false),
    ]
    for (accion, sigue) in siguen {
        r.comprobar(EnlacePDF(caja: caja, accion: accion).seSigue == sigue, "se sigue \(accion): tenía que ser \(sigue)")
    }
}
