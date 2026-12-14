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
//   - Fuera de la regla, los rótulos de figuras y tablas (Gráfico 3, Cuadro 2, Table 1…), que también se repiten arriba.
//   - Además, las letras que el PDF marca como artefacto (los PDF etiquetados marcan así cabeceras, pies y adornos).
//   - Solo cuando lo seleccionado pasa de una página a otra, y nunca el renglón donde empieza o acaba lo seleccionado (si
//     se arrastra desde una cabecera, es que se quiere).

import Foundation
import CoreGraphics

/// Un renglón de una de las dos franjas de una página: si es la de arriba, su texto para comparar (`Repetidos.mascara`), su
/// altura desde abajo de la caja de la página (puntos PDF), su alto y sus letras primera y última
struct RenglonFranja: Equatable {
    let arriba: Bool
    let mascara: String
    let y: CGFloat
    let alto: CGFloat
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
    /// Altos de diferencia de altura con el de la vecina
    static let altura: CGFloat = 1.0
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

    /// Los renglones de las franjas de una página, sin los rótulos. `caja`: la de la página, en el espacio PDF; `giro`, en
    /// grados (con la página girada, ninguno)
    static func franjas(letras: [LetraPDF], renglones: [RenglonCopia], caja: CGRect, giro: Int) -> [RenglonFranja] {
        guard giro == 0 else { return [] }
        let h = caja.height
        var res: [RenglonFranja] = []
        for r in renglones where !r.vertical && r.primera <= r.ultima {
            let c = r.caja
            let arriba: Bool
            if c.minY >= caja.maxY - franja * h {
                arriba = true
            } else if c.maxY <= caja.minY + franja * h {
                arriba = false
            } else {
                continue
            }
            var cuentas = CuentasCopia()
            let leido = Copiar.textoRenglon(letras, r, dentro: IndexSet(integersIn: r.primera...r.ultima), cuentas: &cuentas)
            let t = leido.texto + (leido.guion ? "-" : "")
            if t.isEmpty || esRotulo(t) { continue }
            res.append(RenglonFranja(arriba: arriba, mascara: mascara(t), y: c.minY - caja.minY, alto: r.alto > 0 ? r.alto : 1,
                                     primera: r.primera, ultima: r.ultima))
        }
        return res
    }

    /// Los de una página leída por el motor
    static func franjas(_ tp: TextoPagina) -> [RenglonFranja] {
        let trozos = Seleccion.trozos(tp.letras)
        return franjas(letras: tp.letras, renglones: Copiar.renglones(tp.letras, trozos: trozos), caja: tp.geometria.caja,
                       giro: tp.geometria.giro)
    }

    /// Los renglones de las franjas de una página que salen en alguna vecina: en la misma franja, con la misma máscara y a
    /// la misma altura (± `altura` altos)
    static func repetidos(_ propia: [RenglonFranja], vecinas: [[RenglonFranja]]) -> [ClosedRange<Int>] {
        return propia.filter { l in
            vecinas.contains { v in
                v.contains { o in o.arriba == l.arriba && o.mascara == l.mascara && abs(o.y - l.y) <= altura * l.alto }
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
