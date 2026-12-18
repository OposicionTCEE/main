// Visor propio de la Mesa · Copiar (main/VISOR.md §7, «Copiar (0.44): lo que hacen otros y lo medido»). Desde la 0.44 (F3).
//
// El texto de lo seleccionado, para el portapapeles, con lo acordado con el usuario (decisión 3 de F3, del 11/12/2026, y
// las normas que aprobó el 14/12/2026 a las 22:35: «empecemos con estas normas, me parecen razonables»):
//   - Los renglones de un párrafo se juntan con un espacio. Un renglón no se junta con el siguiente (`salto`) si alguno de
//     los dos tiene partes separadas por huecos grandes (tablas y fórmulas, que salen renglón a renglón, como están:
//     Seleccion.trozos), va girado, cambia el alto más de `tamano`, hay más de `huecoParrafo` altos de hueco entre ellos,
//     el siguiente no está debajo en su columna ni arriba en la siguiente, al renglón le faltan más de `corto` altos hasta el
//     borde de su columna (final de párrafo, título, elemento de lista) o el siguiente empieza con viñeta o número de lista
//     (`empiezaLista`). Desde la 0.45, el último renglón de una página y el primero de la siguiente se juntan igual, sin lo
//     que compara sitios de dos páginas (`saltoEntrePaginas`); las cabeceras y los pies ya no están (Repetidos.swift).
//   - Desde la 0.45.2, las notas al pie van al final (Notas.swift): `texto(…, notas: true)` las copia, cada renglón con
//     llamada en otro renglón y con la llamada separada si va pegada.
//   - La palabra partida a final de renglón (el guion que marca PDFium, `LetraPDF.guion`) se une sin guion; si detrás va una
//     mayúscula o una cifra, el guion se queda («Herfindahl-Hirschmann»).
//   - Limpieza: las ligaduras pasan a letras, fuera los guiones blandos (U+00AD) y las letras sin texto (código 0), y los
//     blancos y las letras generadas, juntos en un espacio.
// Los números salen del corpus del usuario (VISOR.md §7). Su copia en Python, scripts/visor/seleccion_regla.py (`copiar`),
// función a función: si se cambia una regla aquí, se cambia también allí (el instalador compara las dos con el corpus).
// Sin AppKit ni PDFium: se prueba sin ellos (PruebasCopiar.swift).

import Foundation
import CoreGraphics

/// Un renglón de una página para copiar: sus trozos (Seleccion.trozos, seguidos), la unión de sus cajas, el alto mediano
/// de sus letras que se pintan (el ancho si va girado), sus letras primera y última, si va girado y el borde derecho de su
/// columna (de los renglones de un trozo que se solapan con él a lo ancho, el borde que deja a su izquierda el 90 %)
struct RenglonCopia {
    let trozos: [TrozoPagina]
    let caja: CGRect
    let alto: CGFloat
    let primera: Int
    let ultima: Int
    let vertical: Bool
    var borde: CGFloat
}

/// Lo que se hizo al copiar, para el registro: nunca el texto
struct CuentasCopia: Equatable {
    /// 0.45: los tramos de cabeceras, pies, números de página y artefactos que se quitaron (lo pone quien copia)
    var quitados = 0
    var paginas = 0
    var renglones = 0
    var juntados = 0
    var saltos: [String: Int] = [:]
    var guionesQuitados = 0
    var guionesDejados = 0
    var ligaduras = 0
    var guionesBlandos = 0
    var sinTexto = 0
    /// 0.45.2: los renglones de notas al pie que se copiaron al final (Notas.copiar)
    var notas = 0

    /// 0.45.2: las cuentas de dos copias juntas (las páginas, las de esta)
    mutating func sumar(_ o: CuentasCopia) {
        quitados += o.quitados
        renglones += o.renglones
        juntados += o.juntados
        for (k, v) in o.saltos { saltos[k, default: 0] += v }
        guionesQuitados += o.guionesQuitados
        guionesDejados += o.guionesDejados
        ligaduras += o.ligaduras
        guionesBlandos += o.guionesBlandos
        sinTexto += o.sinTexto
        notas += o.notas
    }
}

enum Copiar {
    /// Altos de hueco entre dos renglones a partir de los que empieza otro párrafo (corpus: dentro de un párrafo, hasta 0,5;
    /// entre párrafos, desde 1)
    static let huecoParrafo: CGFloat = 0.8
    /// Altos que le faltan a un renglón hasta el borde de su columna para que ahí acabe el párrafo
    static let corto: CGFloat = 2.0
    /// Cambio del alto (un título, una nota al pie) que separa dos bloques
    static let tamano: CGFloat = 0.2
    /// Las ligaduras de Unicode, en letras (como pdf.js al copiar)
    static let ligaduras: [UInt32: String] = [0xFB00: "ff", 0xFB01: "fi", 0xFB02: "fl", 0xFB03: "ffi", 0xFB04: "ffl",
                                              0xFB05: "st", 0xFB06: "st"]
    /// Lo que hace de viñeta al principio de un renglón, seguido de un espacio
    static let vinetas: Set<Character> = ["•", "‣", "◦", "▪", "▫", "●", "○", "■", "□", "►", "✓", "✔", "*", "·", "–", "—", "-"]
    static let romanos: Set<Character> = ["i", "v", "x", "l", "c"]

    /// Los renglones de una página, de sus trozos (en el orden del texto, como salen de Seleccion.trozos)
    static func renglones(_ letras: [LetraPDF], trozos: [TrozoPagina]) -> [RenglonCopia] {
        var res: [RenglonCopia] = []
        var i = 0
        while i < trozos.count {
            var j = i
            while j + 1 < trozos.count && trozos[j + 1].renglon == trozos[i].renglon { j += 1 }
            let ts = Array(trozos[i...j])
            var caja = ts[0].caja
            for t in ts.dropFirst() { caja = caja.union(t.caja) }
            let vertical = ts[0].vertical
            var altos: [CGFloat] = []
            for t in ts where t.primera >= 0 && t.ultima < letras.count && t.primera <= t.ultima {
                for k in t.primera...t.ultima {
                    let l = letras[k]
                    if l.generada || Seleccion.esBlanco(l) || l.cajaHolgada.height <= 0 { continue }
                    altos.append(vertical ? l.cajaHolgada.width : l.cajaHolgada.height)
                }
            }
            res.append(RenglonCopia(trozos: ts, caja: caja, alto: Seleccion.mediana(altos), primera: ts[0].primera,
                                    ultima: ts[ts.count - 1].ultima, vertical: vertical, borde: caja.maxX))
            i = j + 1
        }
        let unos = res.filter { $0.trozos.count == 1 && !$0.vertical }
        for k in res.indices {
            let c = res[k].caja
            let derechos = unos.filter { min($0.caja.maxX, c.maxX) - max($0.caja.minX, c.minX) > 0 }
                .map { $0.caja.maxX }.sorted()
            if !derechos.isEmpty { res[k].borde = derechos[derechos.count * 9 / 10] }
        }
        return res
    }

    /// Si una letra no tiene texto: código 0 (PDFium no sabe cuál es) o que no es un escalar de Unicode
    static func sinTexto(_ codigo: UInt32) -> Bool {
        return codigo == 0 || (codigo >= 0xD800 && codigo <= 0xDFFF) || codigo > 0x10FFFF
    }

    /// El texto de las letras de un renglón que están dentro (`dentro`): blancos y generadas, juntos en un espacio (ni al
    /// principio ni al final); ligaduras, en letras; sin guiones blandos ni letras sin texto. Si acaba en el guion de PDFium,
    /// el guion va fuera del texto y `guion` es true (lo decide quien junta).
    static func textoRenglon(_ letras: [LetraPDF], _ r: RenglonCopia, dentro: IndexSet,
                             cuentas: inout CuentasCopia) -> (texto: String, guion: Bool) {
        var s: [String] = []
        var espacio = false
        var guion = false
        guard r.primera >= 0, r.ultima < letras.count, r.primera <= r.ultima else { return ("", false) }
        for k in r.primera...r.ultima where dentro.contains(k) {
            let l = letras[k]
            let trozo: String
            if l.guion {
                trozo = "-"
            } else if l.generada || Seleccion.esBlanco(l) {
                espacio = true
                continue
            } else if sinTexto(l.codigo) {
                cuentas.sinTexto += 1
                continue
            } else if l.codigo == 0xAD {
                cuentas.guionesBlandos += 1
                continue
            } else if let lig = ligaduras[l.codigo] {
                trozo = lig
                cuentas.ligaduras += 1
            } else if let e = Unicode.Scalar(l.codigo) {
                trozo = String(Character(e))
            } else {
                cuentas.sinTexto += 1
                continue
            }
            if espacio && !s.isEmpty { s.append(" ") }
            espacio = false
            s.append(trozo)
            guion = l.guion
        }
        if guion {
            s.removeLast()
            if s.last == " " { s.removeLast() }
        }
        return (s.joined(), guion)
    }

    /// Por qué no se junta el renglón `a` con el siguiente, `b`; nil: se juntan
    static func salto(_ a: RenglonCopia, _ b: RenglonCopia) -> String? {
        if a.trozos.count > 1 || b.trozos.count > 1 { return "tabla" }
        if a.vertical || b.vertical { return "girado" }
        var alto = max(a.alto, b.alto)
        if alto <= 0 { alto = 1 }
        if abs(a.alto - b.alto) / alto > tamano { return "tamaño" }
        let ca = a.caja
        let cb = b.caja
        if min(ca.maxX, cb.maxX) - max(ca.minX, cb.minX) > 0 {
            let hueco = (ca.minY - cb.maxY) / alto          // espacio PDF, y hacia arriba: a encima de b
            if hueco > huecoParrafo { return "hueco" }
            if hueco < -0.5 { return "arriba" }
        } else if cb.maxY < ca.minY - 0.5 * alto {
            return "otro sitio"                             // ni debajo en la misma columna ni arriba en la siguiente
        }
        if (a.borde - ca.maxX) / alto > corto { return "corto" }
        return nil
    }

    /// 0.45: por qué no se junta el último renglón de una página, `a`, con el primero de la siguiente, `b`: como `salto`,
    /// sin lo que compara sitios de dos páginas (hueco, arriba, otro sitio); nil: se juntan
    static func saltoEntrePaginas(_ a: RenglonCopia, _ b: RenglonCopia) -> String? {
        if a.trozos.count > 1 || b.trozos.count > 1 { return "tabla" }
        if a.vertical || b.vertical { return "girado" }
        var alto = max(a.alto, b.alto)
        if alto <= 0 { alto = 1 }
        if abs(a.alto - b.alto) / alto > tamano { return "tamaño" }
        if (a.borde - a.caja.maxX) / alto > corto { return "corto" }
        return nil
    }

    /// Si un renglón empieza con viñeta y espacio, o con 1 o 2 cifras, una letra o de 1 a 5 números romanos en minúscula,
    /// entre paréntesis o no, seguidos de punto o paréntesis y espacio
    static func empiezaLista(_ texto: String) -> Bool {
        let t = Array(texto)
        if t.count >= 2 && vinetas.contains(t[0]) && t[1] == " " { return true }
        func cierra(_ j: Int) -> Bool {
            return j < t.count && (t[j] == "." || t[j] == ")") && j + 1 < t.count && t[j + 1] == " "
        }
        let i = (t.first == "(") ? 1 : 0
        var j = i
        while j < t.count && j - i < 3 && t[j] >= "0" && t[j] <= "9" { j += 1 }
        if j > i { return j - i <= 2 && cierra(j) }
        if i < t.count && t[i].isASCII && t[i].isLetter && cierra(i + 1) { return true }
        j = i
        while j < t.count && j - i < 6 && romanos.contains(t[j]) { j += 1 }
        return j - i >= 1 && j - i <= 5 && cierra(j)
    }

    /// Si un texto empieza con una mayúscula o una cifra (Unicode: Lu o Nd)
    static func mayusculaOCifra(_ texto: String) -> Bool {
        guard let e = texto.unicodeScalars.first else { return false }
        let c = e.properties.generalCategory
        return c == .uppercaseLetter || c == .decimalNumber
    }

    /// Lo copiado de varias páginas, en orden: de cada una, sus letras, sus trozos y las letras que están dentro
    /// (Seleccion.seleccionadas, sin las cabeceras y los pies que quita Repetidos). Entre páginas, desde la 0.45, la regla
    /// de `saltoEntrePaginas`. Desde la 0.45.2, con `notas`, lo copiado son notas al pie (Notas.copiar): cada renglón que
    /// empieza con llamada empieza otro renglón, y la llamada pegada se separa.
    static func texto(paginas: [(letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet)],
                      notas: Bool = false) -> (texto: String, cuentas: CuentasCopia) {
        var cuentas = CuentasCopia()
        var salida: [String] = []
        var pendiente = false
        var hay = false
        var ultimo: RenglonCopia? = nil
        for p in paginas {
            var anterior: RenglonCopia? = nil
            var enPagina = false
            for r in renglones(p.letras, trozos: p.trozos) {
                let leido = textoRenglon(p.letras, r, dentro: p.dentro, cuentas: &cuentas)
                var t = leido.texto
                let guion = leido.guion
                if t.isEmpty && !guion { continue }
                let llamada = notas && Notas.empiezaLlamada(t)
                if llamada { t = Notas.separarLlamada(t) }
                cuentas.renglones += 1
                enPagina = true
                if hay {
                    var motivo: String?
                    if let a = anterior {
                        motivo = salto(a, r) ?? (empiezaLista(t) ? "lista" : nil)
                    } else if let u = ultimo {
                        motivo = saltoEntrePaginas(u, r) ?? (empiezaLista(t) ? "lista" : nil)
                    } else {
                        motivo = nil
                    }
                    if motivo == nil && llamada { motivo = "nota" }
                    if let m = motivo {
                        cuentas.saltos[m, default: 0] += 1
                        if pendiente { salida.append("-") }
                        salida.append("\n")
                    } else if pendiente {
                        if mayusculaOCifra(t) {
                            salida.append("-")
                            cuentas.guionesDejados += 1
                        } else {
                            cuentas.guionesQuitados += 1
                        }
                        cuentas.juntados += 1
                    } else {
                        salida.append(" ")
                        cuentas.juntados += 1
                    }
                }
                salida.append(t)
                pendiente = guion
                hay = true
                anterior = r
                ultimo = r
            }
            if enPagina { cuentas.paginas += 1 }
        }
        if pendiente { salida.append("-") }
        return (salida.joined(), cuentas)
    }

    /// Lo que dice el registro de una copia: solo cuentas, nunca el texto
    static func linea(_ c: CuentasCopia, caracteres: Int) -> String {
        var l = "\(caracteres) caracteres de \(c.paginas) págs., \(c.renglones) renglones, \(c.juntados) juntados"
        if c.quitados > 0 { l += "; cabeceras y pies quitados \(c.quitados)" }
        if c.notas > 0 { l += "; notas al final \(c.notas) renglones" }
        if !c.saltos.isEmpty {
            l += "; saltos " + c.saltos.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
        }
        l += "; guiones quitados \(c.guionesQuitados), dejados \(c.guionesDejados)"
        if c.ligaduras > 0 { l += "; ligaduras \(c.ligaduras)" }
        if c.guionesBlandos > 0 { l += "; guiones blandos \(c.guionesBlandos)" }
        if c.sinTexto > 0 { l += "; letras sin texto \(c.sinTexto)" }
        return l
    }
}
