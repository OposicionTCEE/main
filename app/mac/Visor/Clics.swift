// Doble y triple clic (desde la 0.46; main/VISOR.md §7, «Doble y triple clic y ⇧+clic (0.46)»; aprobada el 18/12/2026 a las
// 16:46). Sin AppKit ni PDFium: la palabra o el párrafo de una letra salen de las letras de la página (y del párrafo de
// copiar, Copiar.swift), y lo seleccionado por unidades, de la del ancla y la del foco. Lo usan MesaLectura, al pulsar y
// al arrastrar, y las pruebas. Su copia en Python, función a función: scripts/visor/seleccion_regla.py.
//
// La regla:
//   - Doble clic: la palabra, letras, marcas y cifras seguidas (Unicode L, M y N), con el apóstrofo de dentro y el punto o
//     la coma entre dos cifras («1.000», «2,5»); el guion parte («Mankiw-Romer» son dos). Partida a final de renglón por el
//     guion de PDFium (FPDFText_IsHyphen), entera, con su otra mitad. En un signo o un blanco, nada.
//   - Triple clic: el párrafo, con las reglas de copiar (los renglones que se juntarían al pegar: Copiar.salto y las
//     listas); en un renglón de varios trozos (una tabla), el trozo de la celda.
//   - Arrastrar después: por palabras o por párrafos (`extremos`): hacia delante, del principio de la unidad del ancla al
//     final de la del foco; hacia atrás, al revés. ⇧+clic, igual, desde el ancla de lo seleccionado (MesaLectura).

import Foundation
import CoreGraphics

/// 0.46: con qué se selecciona: letra a letra (arrastrar), por palabras (doble clic) o por párrafos (triple clic)
enum UnidadSeleccion: String {
    case letra
    case palabra
    case parrafo = "párrafo"
}

enum Clics {
    /// Los apóstrofos que unen las dos partes de una palabra
    static let apostrofos: Set<UInt32> = [0x27, 0x2019, 0x2BC]

    /// Si la letra k es de palabra: letra, marca o cifra (Unicode L, M o N), ni generada ni el guion de PDFium
    static func dePalabra(_ letras: [LetraPDF], _ k: Int) -> Bool {
        let l = letras[k]
        if l.generada || l.guion { return false }
        guard l.codigo > 0, let u = Unicode.Scalar(l.codigo) else { return false }
        switch u.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
             .nonspacingMark, .spacingMark, .enclosingMark,
             .decimalNumber, .letterNumber, .otherNumber:
            return true
        default:
            return false
        }
    }

    /// Si la letra k es una cifra (Unicode Nd) no generada
    static func cifra(_ letras: [LetraPDF], _ k: Int) -> Bool {
        let l = letras[k]
        guard !l.generada, l.codigo > 0, let u = Unicode.Scalar(l.codigo) else { return false }
        return u.properties.generalCategory == .decimalNumber
    }

    /// Si la letra k une dos partes de una palabra: un apóstrofo entre letras de palabra, o un punto o una coma entre dos
    /// cifras
    static func une(_ letras: [LetraPDF], _ k: Int) -> Bool {
        guard k > 0, k < letras.count - 1, !letras[k].generada else { return false }
        let c = letras[k].codigo
        if apostrofos.contains(c) { return dePalabra(letras, k - 1) && dePalabra(letras, k + 1) }
        if c == 0x2E || c == 0x2C { return cifra(letras, k - 1) && cifra(letras, k + 1) }
        return false
    }

    /// La palabra de `a0` a `b0`, alargada a los dos lados con las letras de palabra y las que unen
    static func extender(_ letras: [LetraPDF], _ a0: Int, _ b0: Int) -> (Int, Int) {
        var a = a0
        var b = b0
        while a > 0 {
            if dePalabra(letras, a - 1) {
                a -= 1
            } else if a >= 2 && une(letras, a - 1) {
                a -= 2
            } else {
                break
            }
        }
        let n = letras.count
        while b < n - 1 {
            if dePalabra(letras, b + 1) {
                b += 1
            } else if b + 2 < n && une(letras, b + 1) {
                b += 2
            } else {
                break
            }
        }
        return (a, b)
    }

    /// La palabra de la letra `i` (de su primera letra a la última); partida a final de renglón por el guion de PDFium, con
    /// su otra mitad; nil si la letra no es de palabra
    static func palabra(_ letras: [LetraPDF], _ i: Int) -> ClosedRange<Int>? {
        guard i >= 0, i < letras.count, dePalabra(letras, i) else { return nil }
        var (a, b) = extender(letras, i, i)
        let n = letras.count
        // sigue tras el guion de PDFium: el guion, lo generado (el salto de renglón, si lo hay) y la otra mitad
        if b + 1 < n && letras[b + 1].guion {
            var c = b + 2
            while c < n && letras[c].generada { c += 1 }
            if c < n && dePalabra(letras, c) { b = extender(letras, c, c).1 }
        }
        // viene de antes del guion de PDFium
        var c = a - 1
        while c >= 0 && letras[c].generada { c -= 1 }
        if c >= 1 && c < a && letras[c].guion && dePalabra(letras, c - 1) { a = extender(letras, c - 1, c - 1).0 }
        return a...b
    }

    /// Si el renglón `y` sigue el párrafo del renglón `x`, como al copiar: sin salto ni lista
    static func sigueParrafo(_ letras: [LetraPDF], _ x: RenglonCopia, _ y: RenglonCopia) -> Bool {
        if Copiar.salto(x, y) != nil { return false }
        guard y.primera <= y.ultima else { return true }
        var cuentas = CuentasCopia()
        let t = Copiar.textoRenglon(letras, y, dentro: IndexSet(integersIn: y.primera...y.ultima), cuentas: &cuentas).texto
        return !Copiar.empiezaLista(t)
    }

    /// El párrafo de la letra `i`, con las reglas de copiar; en un renglón de varios trozos (una tabla), el trozo de la
    /// letra; nil si la letra no está en ningún renglón
    static func parrafo(_ letras: [LetraPDF], trozos: [TrozoPagina], _ i: Int) -> ClosedRange<Int>? {
        let rs = Copiar.renglones(letras, trozos: trozos)
        guard let k = rs.firstIndex(where: { $0.primera <= i && i <= $0.ultima }) else { return nil }
        let r = rs[k]
        if r.trozos.count > 1 {
            if let t = r.trozos.first(where: { $0.primera <= i && i <= $0.ultima }) { return t.primera...t.ultima }
            return r.primera...r.ultima
        }
        var a = k
        var b = k
        while a > 0 && rs[a - 1].trozos.count == 1 && sigueParrafo(letras, rs[a - 1], rs[a]) { a -= 1 }
        while b < rs.count - 1 && rs[b + 1].trozos.count == 1 && sigueParrafo(letras, rs[b], rs[b + 1]) { b += 1 }
        return rs[a].primera...rs[b].ultima
    }

    /// La unidad de la letra `i`: ella sola, su palabra o su párrafo
    static func unidad(_ u: UnidadSeleccion, letras: [LetraPDF], trozos: [TrozoPagina], _ i: Int) -> ClosedRange<Int>? {
        switch u {
        case .letra: return i...i
        case .palabra: return palabra(letras, i)
        case .parrafo: return parrafo(letras, trozos: trozos, i)
        }
    }

    /// Lo seleccionado por unidades: hacia delante (la unidad del foco acaba en la del ancla o después), del principio de
    /// la del ancla al final de la del foco; hacia atrás, del final de la del ancla al principio de la del foco
    static func extremos(ancla: (pagina: Int, rango: ClosedRange<Int>),
                         foco: (pagina: Int, rango: ClosedRange<Int>)) -> (ancla: LetraDePagina, foco: LetraDePagina) {
        if (foco.pagina, foco.rango.upperBound) >= (ancla.pagina, ancla.rango.lowerBound) {
            return (ancla: LetraDePagina(pagina: ancla.pagina, indice: ancla.rango.lowerBound),
                    foco: LetraDePagina(pagina: foco.pagina, indice: foco.rango.upperBound))
        }
        return (ancla: LetraDePagina(pagina: ancla.pagina, indice: ancla.rango.upperBound),
                foco: LetraDePagina(pagina: foco.pagina, indice: foco.rango.lowerBound))
    }
}
