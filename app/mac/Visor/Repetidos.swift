// Cabeceras, pies y números de página al seleccionar y copiar de una página a otra (desde la 0.45; main/VISOR.md §7,
// «Cabeceras y pies (0.45)»; decisión 5 de F3, la C, y las reglas aprobadas el 14/12/2026 a las 23:06). Sin AppKit ni
// PDFium: lo que se quita sale de las letras de las páginas (Motor.swift las da, con los artefactos) y lo usan MesaLectura,
// para pintar y para copiar, y las pruebas. Su copia en Python, función a función: scripts/visor/seleccion_regla.py.
//
// La regla, medida con el corpus (VISOR.md §7):
//   - Franjas: el 10 % de arriba y el 10 % de abajo de la caja de la página (con el 5 % casi no se encuentra nada). Un
//     renglón cuenta si cae entero dentro de una de las dos; los girados y las páginas giradas, no.
//   - Repetido: el mismo renglón en una página a 1 o 2 de distancia, en la misma franja, con el texto igual con las cifras
//     como # (el número de página cambia), en minúsculas y con los blancos juntados, y a la misma altura (± 1 alto).
//     Desde la 0.45.1 (aprobada el 15/12/2026 a las 00:01, tras probar la 0.45 con un libro escaneado), como Lin (HP,
//     2002): se compara sin blancos ni signos (`clave`; el OCR parte las palabras distinto en cada página), vale también lo
//     parecido (≥ 0,8 de las letras en orden, `parecido`, con el alto ± 20 %), y la altura puede cambiar el mayor de 1
//     alto y el 2,5 % del alto de la página (`tolerancia`; el escaneo mueve la cabecera hasta 14 puntos).
//   - Fuera de la regla, los rótulos de figuras y tablas (Gráfico 3, Cuadro 2, Table 1…), que también se repiten arriba,
//     y, desde la 0.45.1, los renglones justo debajo de un rótulo (`delRotulo`: el título de un recuadro bajo «Recuadro 1»).
//   - Además, las letras que el PDF marca como artefacto (los PDF etiquetados marcan así cabeceras, pies y adornos).
//   - Solo cuando lo seleccionado pasa de una página a otra, y nunca el renglón donde empieza o acaba lo seleccionado (si
//     se arrastra desde una cabecera, es que se quiere).

import Foundation
import CoreGraphics

/// Un renglón de una de las dos franjas de una página: si es la de arriba, su texto para comparar (`Repetidos.mascara`) y,
/// desde la 0.45.1, su clave (`Repetidos.clave`), su altura desde abajo de la caja de la página (puntos PDF), su alto, lo
/// que puede cambiar su altura en otra página (0.45.1) y sus letras primera y última
struct RenglonFranja: Equatable {
    let arriba: Bool
    let mascara: String
    let clave: String
    let y: CGFloat
    let alto: CGFloat
    let tolerancia: CGFloat
    let primera: Int
    let ultima: Int
}

/// De una página leída, lo que hace falta para saber qué se quita al pasar de una página a otra: sus renglones de las
/// franjas y sus artefactos
struct BordesPagina: Equatable {
    let franjas: [RenglonFranja]
    let artefactos: IndexSet
}

enum Repetidos {
    /// De la página: la franja de arriba y la de abajo
    static let franja: CGFloat = 0.10
    /// Páginas antes y después en las que buscar el mismo renglón
    static let vecinas = 2
    /// Altos de diferencia de altura con el de la vecina…
    static let altura: CGFloat = 1.0
    /// …o, si es más, esta parte del alto de la página (0.45.1)
    static let alturaPagina: CGFloat = 0.025
    /// 0.45.1: lo que tienen que parecerse dos claves que no son iguales (`parecido`)
    static let parecidoMinimo = 0.8
    /// Los nombres de figuras y tablas, en minúsculas
    static let rotulos = ["gráfico", "grafico", "cuadro", "recuadro", "tabla", "table", "figura", "figure", "fig.", "chart",
                          "esquema", "mapa", "ilustración", "ilustracion", "exhibit", "box"]

    /// El texto de un renglón para compararlo: cada grupo de cifras seguidas, un #; en minúsculas; los blancos, juntados
    static func mascara(_ t: String) -> String {
        var s = String.UnicodeScalarView()
        var cifra = false
        for u in t.unicodeScalars {
            if u.properties.generalCategory == .decimalNumber {
                if !cifra { s.append("#") }
                cifra = true
            } else {
                s.append(u)
                cifra = false
            }
        }
        return String(s).lowercased().split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    /// Si un renglón empieza por el nombre de una figura o una tabla, sin más letras ni cifras pegadas
    static func esRotulo(_ t: String) -> Bool {
        let b = t.lowercased()
        for w in rotulos where b.hasPrefix(w) {
            guard let sigue = b.dropFirst(w.count).first else { return true }
            if !(sigue.isLetter || sigue.isNumber) { return true }
        }
        return false
    }

    /// 0.45.1: la máscara de un renglón para compararlo: solo sus letras y los #, sin blancos ni signos
    static func clave(_ m: String) -> String {
        var s = String.UnicodeScalarView()
        for u in m.unicodeScalars {
            switch u.properties.generalCategory {
            case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter:
                s.append(u)
            default:
                if u == "#" { s.append(u) }
            }
        }
        return String(s)
    }

    /// 0.45.1: cuánto se parecen dos claves: las letras que casan en orden (la subsecuencia común más larga) entre las de la
    /// más larga; 1 si son iguales, 0 si una está vacía. Letra a letra del texto (escalares de Unicode), como en Python
    static func parecido(_ a: String, _ b: String) -> Double {
        if a.unicodeScalars.elementsEqual(b.unicodeScalars) { return 1 }
        let x = Array(a.unicodeScalars)
        let y = Array(b.unicodeScalars)
        if x.isEmpty || y.isEmpty { return 0 }
        var previa = [Int](repeating: 0, count: y.count + 1)
        for ca in x {
            var fila = [Int](repeating: 0, count: y.count + 1)
            for j in 0..<y.count {
                fila[j + 1] = ca == y[j] ? previa[j] + 1 : max(previa[j + 1], fila[j])
            }
            previa = fila
        }
        return Double(previa[y.count]) / Double(max(x.count, y.count))
    }

    /// 0.45.1: si el renglón `b`, el siguiente con texto tras `a`, es del mismo bloque: debajo (hueco de −0,5 a 0,8 altos),
    /// solapados a lo ancho y con el alto ± 20 % (el título de un recuadro, en varios renglones bajo su rótulo)
    static func delRotulo(_ a: RenglonCopia, _ b: RenglonCopia) -> Bool {
        if a.vertical || b.vertical { return false }
        var alto = max(a.alto, b.alto)
        if alto <= 0 { alto = 1 }
        let ca = a.caja
        let cb = b.caja
        guard min(ca.maxX, cb.maxX) - max(ca.minX, cb.minX) > 0 else { return false }
        let hueco = (ca.minY - cb.maxY) / alto
        return hueco >= -0.5 && hueco <= Copiar.huecoParrafo && abs(a.alto - b.alto) / alto <= Copiar.tamano
    }

    /// Los renglones de las franjas de una página, sin los rótulos ni, desde la 0.45.1, los renglones de su bloque
    /// (`delRotulo`). `caja`: la de la página, en el espacio PDF; `giro`, en grados (con la página girada, ninguno)
    static func franjas(letras: [LetraPDF], renglones: [RenglonCopia], caja: CGRect, giro: Int) -> [RenglonFranja] {
        guard giro == 0 else { return [] }
        let h = caja.height
        var res: [RenglonFranja] = []
        var previo: (renglon: RenglonCopia, rotulo: Bool)? = nil      // el anterior con texto y si es rótulo o de su bloque
        for r in renglones where r.primera <= r.ultima {
            var cuentas = CuentasCopia()
            let leido = Copiar.textoRenglon(letras, r, dentro: IndexSet(integersIn: r.primera...r.ultima), cuentas: &cuentas)
            let t = leido.texto + (leido.guion ? "-" : "")
            if t.isEmpty { continue }
            var rotulo = esRotulo(t)
            if !rotulo, let p = previo, p.rotulo, delRotulo(p.renglon, r) { rotulo = true }
            previo = (renglon: r, rotulo: rotulo)
            if r.vertical || rotulo { continue }
            let c = r.caja
            let arriba: Bool
            if c.minY >= caja.maxY - franja * h {
                arriba = true
            } else if c.maxY <= caja.minY + franja * h {
                arriba = false
            } else {
                continue
            }
            let alto = r.alto > 0 ? r.alto : 1
            let m = mascara(t)
            res.append(RenglonFranja(arriba: arriba, mascara: m, clave: clave(m), y: c.minY - caja.minY, alto: alto,
                                     tolerancia: max(altura * alto, alturaPagina * h), primera: r.primera, ultima: r.ultima))
        }
        return res
    }

    /// Los de una página leída por el motor
    static func franjas(_ tp: TextoPagina) -> [RenglonFranja] {
        let trozos = Seleccion.trozos(tp.letras)
        return franjas(letras: tp.letras, renglones: Copiar.renglones(tp.letras, trozos: trozos), caja: tp.geometria.caja,
                       giro: tp.geometria.giro)
    }

    /// 0.45.1: si dos renglones de franja dicen lo mismo: la misma clave, o claves parecidas (≥ `parecidoMinimo`) con el
    /// alto ± 20 %
    static func iguales(_ a: RenglonFranja, _ b: RenglonFranja) -> Bool {
        if a.clave.unicodeScalars.elementsEqual(b.clave.unicodeScalars) { return true }
        let alto = max(a.alto, b.alto)
        return abs(a.alto - b.alto) / alto <= Copiar.tamano && parecido(a.clave, b.clave) >= parecidoMinimo
    }

    /// Los renglones de las franjas de una página que salen en alguna vecina: en la misma franja, a la misma altura (± su
    /// tolerancia) y diciendo lo mismo (`iguales`)
    static func repetidos(_ propia: [RenglonFranja], vecinas: [[RenglonFranja]]) -> [ClosedRange<Int>] {
        return propia.filter { l in
            vecinas.contains { v in
                v.contains { o in o.arriba == l.arriba && abs(o.y - l.y) <= l.tolerancia && iguales(l, o) }
            }
        }.map { $0.primera...$0.ultima }
    }

    /// Índices seguidos, en tramos
    static func tramos(_ s: IndexSet) -> [ClosedRange<Int>] {
        return s.rangeView.map { $0.lowerBound...($0.upperBound - 1) }
    }

    /// Lo que se quita de la página `p` (desde 1) de un documento de `paginas` páginas al pasar de una a otra: sus renglones
    /// repetidos en las franjas y sus artefactos. `franjas(q)`: las de la página q (vacías si no se pudo leer)
    static func deLaPagina(_ p: Int, paginas: Int, franjas: (Int) -> [RenglonFranja], artefactos: IndexSet) -> [ClosedRange<Int>] {
        var lejos: [[RenglonFranja]] = []
        for q in (p - vecinas)...(p + vecinas) where q != p && q >= 1 && q <= paginas {
            lejos.append(franjas(q))
        }
        return repetidos(franjas(p), vecinas: lejos) + tramos(artefactos)
    }

    /// Las letras que se quitan de la página `p` de lo seleccionado de `desde` a `hasta`: las de los tramos, salvo los tramos
    /// donde empieza o acaba; ninguna si no pasa de una página a otra
    static func quitar(_ rangos: [ClosedRange<Int>], pagina p: Int, desde: LetraDePagina, hasta: LetraDePagina) -> IndexSet {
        guard desde.pagina != hasta.pagina else { return IndexSet() }
        var res = IndexSet()
        for r in rangos {
            if (p == desde.pagina && r.contains(desde.indice)) || (p == hasta.pagina && r.contains(hasta.indice)) { continue }
            res.insert(integersIn: r)
        }
        return res
    }
}
