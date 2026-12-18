// Pruebas del doble y el triple clic (desde la 0.46; main/VISOR.md §7, «Doble y triple clic y ⇧+clic (0.46)», y §8):
// Clics.swift con renglones hechos a mano (lo que tiene que dar sale de scripts/visor/seleccion_regla.py con esas mismas
// letras): la palabra (sin los signos de alrededor, con el apóstrofo de dentro, las cifras con punto o coma, el guion que
// parte y el guion de PDFium a final de renglón, con y sin salto generado), nada en un signo o un blanco, el párrafo con
// las reglas de copiar (dos párrafos, una lista y la celda de una tabla) y los extremos por unidades.

import Foundation
import CoreGraphics

func probarClics(_ r: inout ResultadoPruebas) {
    // la palabra
    let l = renglonC("(condicional, l’État didn't 1.000 y 2,5 a.b Mankiw-Romer fin", y: 700)
    let codigos = l.map { $0.codigo }
    func en(_ t: String) -> Int {
        let buscado = t.unicodeScalars.map { $0.value }
        for i in 0...(codigos.count - buscado.count) where Array(codigos[i..<(i + buscado.count)]) == buscado { return i }
        return -1
    }
    let pedidas: [(String, ClosedRange<Int>)] = [("condicional", 1...11), ("État", 14...19), ("didn't", 21...26),
                                                ("1.000", 28...32), ("2,5", 36...38), ("a.b", 40...40),
                                                ("Mankiw", 44...49), ("Romer", 51...55)]
    let mal = pedidas.filter { Clics.palabra(l, en($0.0)) != $0.1 }.map { "\($0.0): \(Clics.palabra(l, en($0.0)).map { "\($0)" } ?? "nada")" }
    r.comprobar(mal.isEmpty && Clics.palabra(l, en(",")) == nil && Clics.palabra(l, en(" ")) == nil
                && Clics.palabra(l, en("(")) == nil,
                "0.46: la palabra del doble clic: sin signos alrededor, con el apóstrofo y las cifras con punto o coma, partida por el guion; en un signo o un blanco, nada (\(mal))")
    // partida por el guion de PDFium a final de renglón: entera, desde cualquiera de las dos mitades
    let g = renglonC("convergen", y: 700, guion: true) + renglonC("cia sigue", y: 686)
    let g2 = renglonC("convergen", y: 700, guion: true, salto: false) + renglonC("cia", y: 686)
    r.comprobar(g.count == 23 && Clics.palabra(g, 0) == 0...14 && Clics.palabra(g, 12) == 0...14
                && g2.count == 15 && Clics.palabra(g2, 0) == 0...12 && Clics.palabra(g2, 10) == 0...12,
                "0.46: la palabra partida por el guion de PDFium, entera (\(String(describing: Clics.palabra(g, 0))), \(String(describing: Clics.palabra(g, 12))), \(String(describing: Clics.palabra(g2, 10))))")
    // el párrafo del triple clic: dos párrafos separados por un hueco, una lista y una fila de tabla
    let cuerpo = "Texto del cuerpo de la pagina que es largo"
    var p = renglonC(cuerpo, y: 700) + renglonC(cuerpo, y: 686) + renglonC(cuerpo, y: 672)
    p += renglonC("fin del primero.", y: 658)
    p += renglonC(cuerpo, y: 630) + renglonC("segundo acaba.", y: 616)
    p += renglonC("1. Primer punto de la lista", y: 590) + renglonC("2. Segundo punto", y: 576)
    p += renglonC("Celda uno", x: 50, y: 540, salto: false) + renglonC("Celda dos", x: 300, y: 540)
    let tp = Seleccion.trozos(p)
    let codigosP = p.map { $0.codigo }
    func enP(_ t: String) -> Int {
        let buscado = t.unicodeScalars.map { $0.value }
        for i in 0...(codigosP.count - buscado.count) where Array(codigosP[i..<(i + buscado.count)]) == buscado { return i }
        return -1
    }
    let parrafos: [(String, ClosedRange<Int>)] = [("cuerpo", 0...147), ("primero", 0...147), ("segundo", 150...207),
                                                 ("Primer", 210...236), ("Segundo", 239...254), ("uno", 257...265),
                                                 ("dos", 266...274)]
    let malP = parrafos.filter { Clics.parrafo(p, trozos: tp, enP($0.0)) != $0.1 }
        .map { "\($0.0): \(Clics.parrafo(p, trozos: tp, enP($0.0)).map { "\($0)" } ?? "nada")" }
    r.comprobar(p.count == 277 && malP.isEmpty,
                "0.46: el párrafo del triple clic, con las reglas de copiar; en una tabla, la celda (\(p.count) letras, \(malP))")
    // los extremos por unidades: hacia delante, hacia atrás, en la misma y de una página a otra
    let e1 = Clics.extremos(ancla: (pagina: 1, rango: 10...20), foco: (pagina: 1, rango: 30...40))
    let e2 = Clics.extremos(ancla: (pagina: 1, rango: 10...20), foco: (pagina: 1, rango: 0...5))
    let e3 = Clics.extremos(ancla: (pagina: 1, rango: 10...20), foco: (pagina: 1, rango: 12...15))
    let e4 = Clics.extremos(ancla: (pagina: 2, rango: 10...20), foco: (pagina: 1, rango: 300...310))
    func par(_ e: (ancla: LetraDePagina, foco: LetraDePagina)) -> [Int] {
        return [e.ancla.pagina, e.ancla.indice, e.foco.pagina, e.foco.indice]
    }
    r.comprobar(par(e1) == [1, 10, 1, 40] && par(e2) == [1, 20, 1, 0] && par(e3) == [1, 10, 1, 15] && par(e4) == [2, 20, 1, 300],
                "0.46: lo seleccionado por unidades, hacia delante y hacia atrás (\(par(e1)), \(par(e2)), \(par(e3)), \(par(e4)))")
    r.comprobar(Clics.unidad(.letra, letras: l, trozos: Seleccion.trozos(l), 5) == 5...5
                && Clics.unidad(.palabra, letras: l, trozos: Seleccion.trozos(l), 5) == 1...11,
                "0.46: la unidad de una letra: ella sola o su palabra")
}
