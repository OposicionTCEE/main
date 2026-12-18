// Notas al pie al final de lo copiado (desde la 0.45.2; main/VISOR.md §7, «Notas al pie (0.45.2)»; decisión 5 de F3, la C,
// y la regla aprobada el 18/12/2026 a las 14:16). Sin AppKit ni PDFium: las notas salen de las letras de la página (y de lo
// que Repetidos.swift da por cabecera, pie o número de página, que se aparta antes) y lo usan MesaLectura, al copiar, y las
// pruebas. Su copia en Python, función a función: scripts/visor/seleccion_regla.py.
//
// La regla, medida con el corpus (VISOR.md §7):
//   - El alto del texto de la página: el alto de renglón (en décimas) con más letras.
//   - La zona de notas: los renglones de menos de 0,9 de ese alto sin ningún renglón del alto del texto debajo que se
//     solape a lo ancho (por columnas), sin los rótulos de figuras y tablas ni su bloque (Repetidos.esRotulo, delRotulo;
//     un renglón con llamada no es del bloque de un rótulo).
//   - Son notas los bloques de la zona (renglones solapados a lo ancho, con huecos de hasta 0,8 altos) en los que algún
//     renglón empieza con llamada: de 1 a 3 cifras, o *, †, ‡, §, ¶ o cifras voladas, y detrás, con o sin espacio, una
//     letra. Así entra también lo que sigue de una nota de la página anterior, que no lleva llamada.
//   - Al copiar, las notas de cada página van al final, tras un renglón en blanco; cada nota empieza renglón y se separa
//     su llamada si va pegada («3El» → «3 El»). Si lo seleccionado empieza en una nota, nada se mueve.

import Foundation
import CoreGraphics

enum Notas {
    /// Del alto del texto: más pequeño que esto, puede ser nota
    static let menor: CGFloat = 0.9
    /// Las llamadas que no son cifras
    static let llamadas: Set<Unicode.Scalar> = ["*", "†", "‡", "§", "¶", "⁰", "¹", "²", "³", "⁴", "⁵", "⁶", "⁷", "⁸", "⁹"]

    /// Si un escalar es una letra (de cualquier alfabeto)
    static func esLetra(_ u: Unicode.Scalar) -> Bool {
        switch u.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter: return true
        default: return false
        }
    }

    /// Cuántos escalares de llamada hay al principio: los de `llamadas` seguidos, o de 1 a 3 cifras (0 si no hay)
    static func llamada(_ u: [Unicode.Scalar]) -> Int {
        var i = 0
        if let p = u.first, llamadas.contains(p) {
            while i < u.count && llamadas.contains(u[i]) { i += 1 }
            return i
        }
        while i < u.count && u[i].value >= 48 && u[i].value <= 57 { i += 1 }
        return i >= 1 && i <= 3 ? i : 0
    }

    /// Si un renglón empieza con la llamada de una nota y detrás, con o sin espacio, una letra («1 For…», «3El…»,
    /// «*Aquesta…»; no «1−α», «0 075», «2007» ni un número solo)
    static func empiezaLlamada(_ t: String) -> Bool {
        let todo = Array(t.unicodeScalars)
        var s = 0
        while s < todo.count && todo[s].properties.isWhitespace { s += 1 }
        let u = Array(todo[s...])
        var i = llamada(u)
        if i == 0 { return false }
        while i < u.count && u[i] == " " { i += 1 }
        return i < u.count && esLetra(u[i])
    }

    /// Con un espacio entre la llamada y el texto de la nota si van pegados («3El» → «3 El»)
    static func separarLlamada(_ t: String) -> String {
        let u = Array(t.unicodeScalars)
        let i = llamada(u)
        guard i > 0, i < u.count, esLetra(u[i]) else { return t }
        var s = String.UnicodeScalarView()
        s.append(contentsOf: u[..<i])
        s.append(" ")
        s.append(contentsOf: u[i...])
        return String(s)
    }

    /// El alto del texto de una página: el alto de renglón, en décimas, con más letras (el primero si empatan); nil sin
    /// renglones con alto
    static func altoTexto(_ renglones: [RenglonCopia]) -> CGFloat? {
        var peso: [Int: Int] = [:]
        var orden: [Int] = []
        for r in renglones where r.alto > 0 {
            let k = Int((r.alto * 10 + 0.5).rounded(.down))
            if peso[k] == nil {
                peso[k] = 0
                orden.append(k)
            }
            peso[k, default: 0] += r.ultima - r.primera + 1
        }
        guard var mejor = orden.first else { return nil }
        for k in orden.dropFirst() where peso[k, default: 0] > peso[mejor, default: 0] { mejor = k }
        return CGFloat(mejor) / 10
    }

    /// Si dos renglones se solapan a lo ancho
    static func solapan(_ a: RenglonCopia, _ b: RenglonCopia) -> Bool {
        return min(a.caja.maxX, b.caja.maxX) - max(a.caja.minX, b.caja.minX) > 0
    }

    /// Si dos renglones de la zona de notas son del mismo bloque: solapados a lo ancho y con un hueco de hasta 0,8 altos
    static func juntos(_ a: RenglonCopia, _ b: RenglonCopia) -> Bool {
        guard solapan(a, b) else { return false }
        let alto = max(a.alto, b.alto)
        let hueco = max(a.caja.minY - b.caja.maxY, b.caja.minY - a.caja.maxY)
        return hueco / alto <= Copiar.huecoParrafo
    }

    /// Las letras de las notas al pie de una página, sin contar las de `fuera` (cabeceras, pies, números de página y
    /// artefactos: Repetidos.deLaPagina)
    static func dePagina(letras: [LetraPDF], trozos: [TrozoPagina], fuera: IndexSet) -> IndexSet {
        var rs: [RenglonCopia] = []
        for r in Copiar.renglones(letras, trozos: trozos) where r.primera <= r.ultima {
            if !fuera.contains(integersIn: r.primera..<(r.ultima + 1)) { rs.append(r) }
        }
        guard let cuerpo = altoTexto(rs) else { return IndexSet() }
        var textos: [Int: String] = [:]
        func texto(_ r: RenglonCopia) -> String {
            if let t = textos[r.primera] { return t }
            var cuentas = CuentasCopia()
            let dentro = IndexSet(integersIn: r.primera...r.ultima).subtracting(fuera)
            let t = Copiar.textoRenglon(letras, r, dentro: dentro, cuentas: &cuentas).texto
            textos[r.primera] = t
            return t
        }
        var pequenos: [RenglonCopia] = []
        var grandes: [RenglonCopia] = []
        for r in rs {
            if r.alto > 0 && r.alto < menor * cuerpo && !r.vertical && !texto(r).isEmpty { pequenos.append(r) }
            if r.alto >= menor * cuerpo && !texto(r).isEmpty { grandes.append(r) }
        }
        var zona: [RenglonCopia] = []
        for r in pequenos {
            var tapado = false
            for g in grandes where g.caja.maxY <= r.caja.minY + 0.01 && solapan(g, r) {
                tapado = true
                break
            }
            if !tapado { zona.append(r) }
        }
        // de arriba abajo (a la misma altura, por su primera letra), sin los rótulos ni su bloque (un renglón con llamada
        // empieza nota, aunque vaya justo debajo de un rótulo)
        zona.sort { a, b in a.caja.minY > b.caja.minY || (a.caja.minY == b.caja.minY && a.primera < b.primera) }
        var limpia: [RenglonCopia] = []
        var previo: (renglon: RenglonCopia, rotulo: Bool)? = nil
        for r in zona {
            var rotulo = Repetidos.esRotulo(texto(r))
            if !rotulo, !empiezaLlamada(texto(r)), let p = previo, p.rotulo, Repetidos.delRotulo(p.renglon, r) { rotulo = true }
            previo = (renglon: r, rotulo: rotulo)
            if !rotulo { limpia.append(r) }
        }
        // los bloques, con la unión de conjuntos
        var padre = Array(limpia.indices)
        func raiz(_ i: Int) -> Int {
            var i = i
            while padre[i] != i {
                padre[i] = padre[padre[i]]
                i = padre[i]
            }
            return i
        }
        for i in limpia.indices {
            for j in (i + 1)..<limpia.count where juntos(limpia[i], limpia[j]) {
                let x = raiz(i)
                let y = raiz(j)
                padre[x] = y
            }
        }
        var conLlamada = Set<Int>()
        for i in limpia.indices where empiezaLlamada(texto(limpia[i])) { conLlamada.insert(raiz(i)) }
        var res = IndexSet()
        for i in limpia.indices where conLlamada.contains(raiz(i)) {
            res.insert(integersIn: limpia[i].primera...limpia[i].ultima)
        }
        return res
    }

    /// Lo copiado de varias páginas con las notas al final: primero lo demás (Copiar.texto) y, tras un renglón en blanco,
    /// las notas (Copiar.texto con `notas`). Sin `mover` (lo seleccionado empieza en una nota) o sin notas dentro, como
    /// Copiar.texto. De cada página: sus letras, sus trozos, lo que está dentro de lo seleccionado y sus notas.
    static func copiar(paginas: [(letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet, notas: IndexSet)],
                       mover: Bool) -> (texto: String, cuentas: CuentasCopia) {
        let todo = paginas.map { (letras: $0.letras, trozos: $0.trozos, dentro: $0.dentro) }
        guard mover, paginas.contains(where: { !$0.notas.isEmpty }) else { return Copiar.texto(paginas: todo) }
        let cuerpo = Copiar.texto(paginas: paginas.map {
            (letras: $0.letras, trozos: $0.trozos, dentro: $0.dentro.subtracting($0.notas))
        })
        let nota = Copiar.texto(paginas: paginas.map {
            (letras: $0.letras, trozos: $0.trozos, dentro: $0.dentro.intersection($0.notas))
        }, notas: true)
        if nota.texto.isEmpty { return cuerpo }
        var cuentas = cuerpo.cuentas
        cuentas.sumar(nota.cuentas)
        cuentas.paginas = cuerpo.cuentas.paginas > 0 ? cuerpo.cuentas.paginas : nota.cuentas.paginas
        cuentas.notas = nota.cuentas.renglones
        return (cuerpo.texto.isEmpty ? nota.texto : cuerpo.texto + "\n\n" + nota.texto, cuentas)
    }
}
