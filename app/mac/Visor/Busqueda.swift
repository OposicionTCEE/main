// Visor propio de la Mesa · Búsqueda (main/VISOR.md §7). Desde la 0.18.
//
// Busca en las letras de una página (`TextoPagina`) sin distinguir mayúsculas, tildes ni anchos, como la búsqueda de PDFKit
// que usa hoy la Mesa (.caseInsensitive y .diacriticInsensitive); con los blancos juntos (un salto de renglón, un espacio
// que añadió PDFium o varios espacios valen por uno) y con las palabras partidas a final de renglón unidas: el guion de
// PDFium (0x02) no cuenta, así que «selec-» + «ción» se encuentra como «selección». La búsqueda de PDFium
// (FPDFText_FindStart) distingue las tildes y no une las palabras partidas (VISOR.md §11).
//
// No usa PDFium: se prueba sin él. scripts/visor/busqueda.py hace lo mismo en Python para sacar los casos de las pruebas;
// si se cambia una regla aquí, se cambia también allí. Desde la 0.29 la usa la búsqueda del visor de lectura (MesaLectura),
// con el texto plegado de cada página guardado (R7) y `cuenta` para no cargar las páginas en las que no está.

import Foundation
import CoreGraphics

/// Un sitio donde está lo buscado: las letras de la primera a la última (índices de `TextoPagina.letras`) y los recuadros
/// para resaltarlo, en espacio PDF (uno por renglón, partido donde PDFium añadió una letra: un hueco o un salto).
struct Hallazgo: Equatable {
    let pagina: Int
    let primera: Int
    let ultima: Int
    let cajas: [CGRect]
}

enum Busqueda {
    /// Un texto como se compara: NFKC (deshace ligaduras como «ﬁ» y anchos) y plegado sin mayúsculas, tildes ni anchos.
    static func plegar(_ s: String) -> String {
        return s.precomposedStringWithCompatibilityMapping
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    /// El texto plegado de unas letras, escalar a escalar, y la letra de la que sale cada uno. Las generadas y los blancos
    /// dan un solo espacio por tramo; el guion de fin de renglón, nada; una letra que PDFium no sabe cuál es, U+FFFD (no
    /// coincide con nada que se escriba).
    static func plegado(_ letras: [LetraPDF]) -> (escalares: [Unicode.Scalar], letra: [Int]) {
        var escalares: [Unicode.Scalar] = []
        var letra: [Int] = []
        escalares.reserveCapacity(letras.count)
        letra.reserveCapacity(letras.count)
        var hechas: [UInt32: [Unicode.Scalar]] = [:]      // cada letra distinta se pliega una vez
        let espacio: Unicode.Scalar = " "
        for (i, l) in letras.enumerated() {
            if l.guion { continue }
            guard let e = l.escalar, e.value != 0 else {
                escalares.append("\u{FFFD}")
                letra.append(i)
                continue
            }
            if l.generada || e.properties.isWhitespace {
                if escalares.last != espacio {
                    escalares.append(espacio)
                    letra.append(i)
                }
                continue
            }
            if e.value < 128 {
                // ASCII: basta con pasar a minúscula
                let v = (e.value >= 65 && e.value <= 90) ? e.value + 32 : e.value
                escalares.append(Unicode.Scalar(v) ?? e)
                letra.append(i)
                continue
            }
            let plegada: [Unicode.Scalar]
            if let ya = hechas[e.value] {
                plegada = ya
            } else {
                plegada = Array(plegar(String(Character(e))).unicodeScalars)
                hechas[e.value] = plegada
            }
            for s in plegada {
                escalares.append(s)
                letra.append(i)
            }
        }
        return (escalares, letra)
    }

    /// Lo buscado, plegado igual, sin blancos al principio ni al final y con los de en medio juntos en un espacio.
    static func consulta(_ texto: String) -> [Unicode.Scalar] {
        let espacio: Unicode.Scalar = " "
        var res: [Unicode.Scalar] = []
        for s in plegar(texto).unicodeScalars {
            if s.properties.isWhitespace {
                if let ultimo = res.last, ultimo != espacio { res.append(espacio) }
                continue
            }
            res.append(s)
        }
        while res.last == espacio { res.removeLast() }
        return res
    }

    /// Dónde está `texto` en una página: los hallazgos de principio a fin, sin solaparse.
    static func buscar(_ texto: String, en pagina: TextoPagina) -> [Hallazgo] {
        let q = consulta(texto)
        guard !q.isEmpty else { return [] }
        return buscar(q, en: pagina, plegado: plegado(pagina.letras))
    }

    /// Lo mismo con la consulta ya plegada (`consulta`) y el plegado de la página ya hecho (0.29: la búsqueda de la Mesa
    /// guarda el plegado de cada página, R7, y no lo repite).
    static func buscar(_ q: [Unicode.Scalar], en pagina: TextoPagina,
                       plegado p: (escalares: [Unicode.Scalar], letra: [Int])) -> [Hallazgo] {
        var res: [Hallazgo] = []
        for i in posiciones(q, en: p.escalares) {
            let primera = p.letra[i]
            let ultima = p.letra[i + q.count - 1]
            res.append(Hallazgo(pagina: pagina.pagina, primera: primera, ultima: ultima,
                                cajas: cajas(pagina.letras, desde: primera, hasta: ultima)))
        }
        return res
    }

    /// 0.29: cuántas veces está la consulta plegada en un texto plegado, sin solaparse (las mismas que `buscar`); con el
    /// texto guardado de una página (R7) se sabe sin cargarla si hay algo que resaltar en ella.
    static func cuenta(_ q: [Unicode.Scalar], en escalares: [Unicode.Scalar]) -> Int {
        return posiciones(q, en: escalares).count
    }

    /// Dónde empieza cada aparición de `q` en `escalares`, de principio a fin y sin solaparse
    private static func posiciones(_ q: [Unicode.Scalar], en escalares: [Unicode.Scalar]) -> [Int] {
        let n = escalares.count
        let m = q.count
        guard m > 0, m <= n else { return [] }
        var res: [Int] = []
        var i = 0
        while i <= n - m {
            var j = 0
            while j < m && escalares[i + j] == q[j] { j += 1 }
            if j == m {
                res.append(i)
                i += m
            } else {
                i += 1
            }
        }
        return res
    }

    /// Los recuadros de las letras de `desde` a `hasta`: la unión de sus cajas holgadas, partida donde hay una letra
    /// generada (un hueco o un salto de renglón que añadió PDFium: así no se tapa el hueco entre dos celdas) y donde una
    /// letra ya no está en el renglón de las anteriores (la palabra partida con guion sigue abajo sin salto).
    static func cajas(_ letras: [LetraPDF], desde: Int, hasta: Int) -> [CGRect] {
        guard desde >= 0, hasta < letras.count, desde <= hasta else { return [] }
        var res: [CGRect] = []
        var actual: CGRect? = nil
        var vertical = false
        for i in desde...hasta {
            let l = letras[i]
            if l.generada {
                if let a = actual { res.append(a) }
                actual = nil
                continue
            }
            let c = l.cajaHolgada
            if c.width <= 0 && c.height <= 0 { continue }
            if let a = actual, mismoRenglon(a, c, vertical: vertical) {
                actual = a.union(c)
                continue
            }
            if let a = actual { res.append(a) }
            actual = c
            vertical = abs(sin(Double(l.angulo))) > 0.7
        }
        if let a = actual { res.append(a) }
        return res
    }

    /// Si una caja sigue el renglón de otra: en el alto del renglón (en el ancho, si el texto va girado 90° o 270°) se
    /// solapan al menos la mitad del menor de los dos.
    static func mismoRenglon(_ a: CGRect, _ b: CGRect, vertical: Bool) -> Bool {
        let a0 = vertical ? a.minX : a.minY
        let a1 = vertical ? a.maxX : a.maxY
        let b0 = vertical ? b.minX : b.minY
        let b1 = vertical ? b.maxX : b.maxY
        let solape = min(a1, b1) - max(a0, b0)
        let menor = min(a1 - a0, b1 - b0)
        if menor <= 0 { return solape >= 0 }
        return solape >= menor / 2
    }
}
