// Visor propio de la Mesa · Selección (main/VISOR.md §7). Desde la 0.40 (F3).
//
// La regla con la que se selecciona texto arrastrando el ratón y lo que se pinta de lo seleccionado. Es la regla v0 de
// scripts/visor/seleccion.py, la especificación ejecutable con el corpus del usuario, y su copia en Python,
// scripts/visor/seleccion_regla.py, función a función: si se cambia una regla aquí, se cambia también allí.
//   - La letra de un punto: la que da PDFium con tolerancias de 5, 10 y 20 puntos (`letraEn`, una copia de
//     CPDF_TextPage::GetIndexAtPos en Float, como PDFium: la de Python dio lo mismo que FPDFText_GetCharIndexAtPos en
//     45 900 puntos de 10 PDF del corpus) y, si no hay ninguna (un margen, un hueco), la que no es un blanco con la caja más
//     cerca (`letraCercana`, la regla del margen). Se calcula aquí, con las letras de la página ya leídas (R6), y no en la
//     cola del motor: el arrastre no espera a que el motor acabe de dibujar.
//   - Lo seleccionado: de la letra donde se pulsó a la de donde está el ratón, las dos dentro, en el orden del texto de
//     PDFium, también de una página a otra (`SeleccionTexto`).
//   - Lo que se pinta: decidido con el usuario el 11/12/2026, partido en los huecos grandes, como pdfrx 2.4.5: por
//     renglones y cada renglón partido donde el hueco entre dos letras seguidas pasa de `hueco` veces el alto holgado
//     mediano del renglón (`huecoConEspacio` si entre ellas hay un espacio de verdad del PDF). Los límites, de los huecos
//     del corpus (VISOR.md §7). Desde la 0.41, los trozos se calculan una vez por página con los renglones enteros
//     (`trozos`; en la 0.40, con el tramo seleccionado: lo pintado cambiaba de forma al arrastrar en fórmulas y renglones
//     en el límite) y de cada uno se pinta lo que cae dentro del tramo (`pagina`).
//   - La regla de columnas (0.41; decisión 6 de F3, acordada con el usuario el 11/12/2026): dentro de una página, la franja
//     va, a lo ancho del renglón, del trozo donde empieza lo seleccionado al trozo donde acaba (`franja`); si en la página
//     hay partes lado a lado (un renglón con trozos dentro y fuera de la franja), solo quedan los trozos que la tocan
//     (`pagina`): hacia abajo por una columna, esa columna; de una columna a otra, las de en medio; de punta a punta, filas
//     enteras. Sin partes lado a lado (prosa, columnas guardadas una detrás de otra) y entre páginas (pasar a otra es
//     cruzar el hueco grande que hay entre las dos), el orden del texto, como la regla v0.
// Sin AppKit ni PDFium: se prueba sin ellos (PruebasSeleccion.swift).
// `letraEn` traduce (no copia) la lógica de CPDF_TextPage::GetIndexAtPos de PDFium (BSD-3-Clause; su licencia va en la app,
// Contents/Resources/PDFium/LICENSE; main/TERCEROS.md).

import Foundation
import CoreGraphics

/// Una letra de una página: la página (desde 1) y su índice en `TextoPagina.letras`. Se ordenan por página y después por
/// letra: el orden del texto de PDFium.
struct LetraDePagina: Hashable, Comparable {
    let pagina: Int
    let indice: Int

    static func < (a: LetraDePagina, b: LetraDePagina) -> Bool {
        if a.pagina != b.pagina { return a.pagina < b.pagina }
        return a.indice < b.indice
    }
}

/// Lo seleccionado: de la letra donde se pulsó (`ancla`) a la de donde está el ratón (`foco`), las dos dentro, en el orden
/// del texto, en cualquier sentido y también de una página a otra; si van en la misma página, con la franja de la regla de
/// columnas (0.41; `Seleccion.franja(de:trozos:)`; nil: el orden del texto).
struct SeleccionTexto: Equatable {
    var ancla: LetraDePagina
    var foco: LetraDePagina
    var franja: FranjaColumnas? = nil

    var desde: LetraDePagina { min(ancla, foco) }
    var hasta: LetraDePagina { max(ancla, foco) }
    var paginas: ClosedRange<Int> { desde.pagina...hasta.pagina }

    /// Las letras de una página que están dentro, de la primera a la última; nil si no toca la página. `cuantas`: las letras
    /// que tiene la página.
    func tramo(pagina: Int, cuantas: Int) -> ClosedRange<Int>? {
        guard cuantas > 0, paginas.contains(pagina) else { return nil }
        let a = pagina == desde.pagina ? desde.indice : 0
        let b = pagina == hasta.pagina ? hasta.indice : cuantas - 1
        let lo = max(0, a)
        let hi = min(cuantas - 1, b)
        return lo <= hi ? lo...hi : nil
    }
}

/// Un trozo de renglón (0.41): lo que se pinta de una vez. Su renglón (desde 0, en el orden del texto), sus letras primera y
/// última que se pintan (índices en `TextoPagina.letras`; entre ellas, solo letras de ese renglón y blancos o generadas),
/// la unión de las cajas holgadas de sus letras (espacio PDF) y si el renglón va girado 90° o 270°.
struct TrozoPagina: Equatable {
    let renglon: Int
    let primera: Int
    let ultima: Int
    let caja: CGRect
    let vertical: Bool

    /// De dónde a dónde va a lo ancho del renglón: en x; en y si va girado
    var eje: (inicio: CGFloat, fin: CGFloat) {
        return vertical ? (inicio: caja.minY, fin: caja.maxY) : (inicio: caja.minX, fin: caja.maxX)
    }
}

/// La franja de la regla de columnas (0.41): de dónde a dónde va, a lo ancho del renglón (en x; en y si va girado), en
/// espacio PDF
struct FranjaColumnas: Equatable {
    let inicio: CGFloat
    let fin: CGFloat
    let vertical: Bool
}

/// Lo seleccionado de una página (0.41): lo que se pinta (un recuadro por trozo, en espacio PDF) y los trozos que la regla de
/// columnas deja fuera (sus índices en los trozos de la página)
struct SeleccionDePagina: Equatable {
    var cajas: [CGRect]
    var fuera: [Int]
}

enum Seleccion {
    /// Las tolerancias con las que se busca la letra de un punto, en puntos (la de PDFium se reparte a medias a cada lado)
    static let tolerancias: [CGFloat] = [5, 10, 20]
    /// Dónde se parte lo que se pinta: un hueco de más de estas veces el alto holgado mediano del renglón
    static let hueco: CGFloat = 1.0
    /// Lo mismo cuando en el hueco hay un espacio de verdad del PDF (no uno que añadió PDFium)
    static let huecoConEspacio: CGFloat = 3.0

    /// Si una letra es un blanco (Unicode White_Space, como `isWhitespace`; la letra 0 no lo es)
    static func esBlanco(_ l: LetraPDF) -> Bool {
        return l.escalar?.properties.isWhitespace ?? false
    }

    /// La letra que toca un punto (espacio PDF) con una tolerancia, como FPDFText_GetCharIndexAtPos(x, y, t, t): la primera
    /// cuya caja contiene el punto; si ninguna, de las de caja ampliada media tolerancia por cada lado que lo contienen, la
    /// de la suma más pequeña de distancias del punto a sus bordes (la primera, si empatan). Con Float, como PDFium.
    static func letraEn(_ punto: CGPoint, letras: [LetraPDF], tolerancia: CGFloat) -> Int? {
        let px = Float(punto.x)
        let py = Float(punto.y)
        let h = Float(tolerancia) / 2
        var cerca = -1
        var mejor = 10_000.0
        for i in letras.indices {
            let c = letras[i].caja
            let iz = Float(c.minX)
            let ab = Float(c.minY)
            let de = Float(c.maxX)
            let ar = Float(c.maxY)
            if px <= de && px >= iz && py <= ar && py >= ab { return i }
            if tolerancia <= 0 { continue }
            if !(px <= de + h && px >= iz - h && py <= ar + h && py >= ab - h) { continue }
            let dx = Double(min(abs(px - iz), abs(px - de)))
            let dy = Double(min(abs(py - ab), abs(py - ar)))
            if dx + dy < mejor {
                mejor = dx + dy
                cerca = i
            }
        }
        return cerca >= 0 ? cerca : nil
    }

    /// La regla del margen: la letra que no es un blanco con la caja más cerca del punto, y a qué distancia; nil si la página
    /// no tiene ninguna (un escaneado sin texto)
    static func letraCercana(_ punto: CGPoint, letras: [LetraPDF]) -> (indice: Int, distancia: CGFloat)? {
        var res: (indice: Int, distancia: CGFloat)? = nil
        for i in letras.indices where !esBlanco(letras[i]) {
            let c = letras[i].caja
            let dx = max(c.minX - punto.x, 0, punto.x - c.maxX)
            let dy = max(c.minY - punto.y, 0, punto.y - c.maxY)
            let d = CGFloat(hypot(Double(dx), Double(dy)))      // como math.hypot en seleccion_regla.py
            if res == nil || d < res!.distancia { res = (indice: i, distancia: d) }
        }
        return res
    }

    /// La letra de un punto con la regla v0 y cómo se encontró (para el registro); nil en una página sin letras que no sean
    /// blancos
    static func letra(en punto: CGPoint, letras: [LetraPDF]) -> (indice: Int, como: String)? {
        for t in tolerancias {
            if let i = letraEn(punto, letras: letras, tolerancia: t) {
                return (indice: i, como: t == tolerancias[0] ? "debajo" : "a menos de \(Int(t)) pt")
            }
        }
        guard let c = letraCercana(punto, letras: letras) else { return nil }
        return (indice: c.indice, como: "la más cercana, a \(Int(c.distancia.rounded())) pt")
    }

    /// Las letras que se pintan de las de `desde` a `hasta` (ni blancos ni generadas, con caja holgada), por renglones:
    /// una letra sigue el renglón si su caja holgada se solapa con la del renglón hasta ahí como en la búsqueda
    /// (Busqueda.mismoRenglon). `vertical`: el renglón va girado 90° o 270° (se mira su primera letra).
    static func renglones(_ letras: [LetraPDF], desde: Int, hasta: Int) -> [(indices: [Int], vertical: Bool)] {
        var res: [(indices: [Int], vertical: Bool)] = []
        let lo = max(0, desde)
        let hi = min(letras.count - 1, hasta)
        guard lo <= hi else { return res }
        var actual: [Int] = []
        var union = CGRect.null
        var vertical = false
        for i in lo...hi {
            let l = letras[i]
            if l.generada || esBlanco(l) { continue }
            let c = l.cajaHolgada
            if c.width <= 0 && c.height <= 0 { continue }
            if !actual.isEmpty && Busqueda.mismoRenglon(union, c, vertical: vertical) {
                actual.append(i)
                union = union.union(c)
                continue
            }
            if !actual.isEmpty { res.append((indices: actual, vertical: vertical)) }
            actual = [i]
            union = c
            vertical = abs(sin(Double(l.angulo))) > 0.7
        }
        if !actual.isEmpty { res.append((indices: actual, vertical: vertical)) }
        return res
    }

    /// La mediana (la media de las dos de en medio si son pares); 0 sin ninguna
    static func mediana(_ v: [CGFloat]) -> CGFloat {
        let s = v.sorted()
        let n = s.count
        if n == 0 { return 0 }
        return n % 2 == 1 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2
    }

    /// Si entre las letras `a` y `b` (sin contarlas) hay un blanco de verdad del PDF, no uno que añadió PDFium
    static func conEspacio(_ letras: [LetraPDF], _ a: Int, _ b: Int) -> Bool {
        guard a + 1 < b else { return false }
        for i in (a + 1)..<b where esBlanco(letras[i]) && !letras[i].generada { return true }
        return false
    }

    /// Los trozos de toda la página (0.41), en el orden del texto: sus renglones enteros, cada uno partido donde el hueco
    /// entre dos letras seguidas (medido con sus cajas de dibujo, a lo largo del renglón) pasa de `hueco` veces el alto
    /// holgado mediano del renglón, o de `huecoConEspacio` veces si entre ellas hay un espacio de verdad. Se calculan una vez
    /// por página (LetrasRecientes.trozos).
    static func trozos(_ letras: [LetraPDF]) -> [TrozoPagina] {
        var res: [TrozoPagina] = []
        for (n, r) in renglones(letras, desde: 0, hasta: letras.count - 1).enumerated() {
            let alto = mediana(r.indices.map { r.vertical ? letras[$0].cajaHolgada.width : letras[$0].cajaHolgada.height })
            var trozo = CGRect.null
            var primera = -1
            var ultima = -1
            var aMin: CGFloat = 0
            var aMax: CGFloat = 0
            for i in r.indices {
                let l = letras[i]
                let c = (l.caja.width > 0 || l.caja.height > 0) ? l.caja : l.cajaHolgada
                let a0 = r.vertical ? c.minY : c.minX
                let a1 = r.vertical ? c.maxY : c.maxX
                if !trozo.isNull {
                    let limite = (conEspacio(letras, ultima, i) ? huecoConEspacio : hueco) * alto
                    if max(0, a0 - aMax, aMin - a1) > limite {
                        res.append(TrozoPagina(renglon: n, primera: primera, ultima: ultima, caja: trozo, vertical: r.vertical))
                        trozo = .null
                    }
                }
                if trozo.isNull {
                    trozo = l.cajaHolgada
                    primera = i
                    aMin = a0
                    aMax = a1
                } else {
                    trozo = trozo.union(l.cajaHolgada)
                    aMin = min(aMin, a0)
                    aMax = max(aMax, a1)
                }
                ultima = i
            }
            if !trozo.isNull {
                res.append(TrozoPagina(renglon: n, primera: primera, ultima: ultima, caja: trozo, vertical: r.vertical))
            }
        }
        return res
    }

    /// El trozo de la letra `i` (su índice en `trozos`): el que la contiene; si es un blanco o una generada que queda entre dos
    /// trozos, el siguiente en el orden del texto (`haciaDelante`: donde empieza lo seleccionado) o el anterior (donde acaba);
    /// nil sin trozos
    static func trozoDe(_ trozos: [TrozoPagina], letra i: Int, haciaDelante: Bool) -> Int? {
        guard !trozos.isEmpty else { return nil }
        if let k = trozos.firstIndex(where: { $0.primera <= i && i <= $0.ultima }) { return k }
        if haciaDelante { return trozos.firstIndex(where: { $0.primera > i }) ?? trozos.count - 1 }
        return trozos.lastIndex(where: { $0.ultima < i }) ?? 0
    }

    /// La franja de columnas de un trozo a otro (de dónde empieza lo seleccionado a dónde acaba): de lo que más a la
    /// izquierda llega de los dos a lo que más a la derecha (arriba y abajo si van girados); nil si falta alguno o si uno va
    /// girado y el otro no
    static func franja(_ a: TrozoPagina?, _ b: TrozoPagina?) -> FranjaColumnas? {
        guard let a = a, let b = b, a.vertical == b.vertical else { return nil }
        return FranjaColumnas(inicio: min(a.eje.inicio, b.eje.inicio), fin: max(a.eje.fin, b.eje.fin), vertical: a.vertical)
    }

    /// La franja de lo seleccionado con los trozos de su página; nil si va de una página a otra: pasar a otra es cruzar el
    /// hueco grande que hay entre las dos, y entonces manda el orden del texto (decisión 6 de F3)
    static func franja(de s: SeleccionTexto, trozos: [TrozoPagina]) -> FranjaColumnas? {
        guard s.desde.pagina == s.hasta.pagina else { return nil }
        let a = trozoDe(trozos, letra: s.desde.indice, haciaDelante: true)
        let b = trozoDe(trozos, letra: s.hasta.indice, haciaDelante: false)
        return franja(a.map { trozos[$0] }, b.map { trozos[$0] })
    }

    /// Si un trozo toca la franja (los bordes cuentan); uno que va en el otro sentido no se puede comparar y se queda
    static func toca(_ t: TrozoPagina, _ f: FranjaColumnas) -> Bool {
        guard t.vertical == f.vertical else { return true }
        return t.eje.fin >= f.inicio && t.eje.inicio <= f.fin
    }

    /// Lo seleccionado de una página: los trozos que tocan el tramo, cada uno pintado por lo que cae dentro (la unión de las
    /// cajas holgadas de sus letras que se pintan). Con una franja y alguna parte lado a lado en la página (un renglón con
    /// trozos dentro y fuera de ella), solo los que la tocan; los demás, en `fuera`. Desde la 0.45, sin los trozos cuyas
    /// letras están todas en `quitar` (las cabeceras y los pies al pasar de una página a otra: Repetidos.swift).
    static func pagina(letras: [LetraPDF], trozos: [TrozoPagina], tramo: ClosedRange<Int>, franja: FranjaColumnas?,
                       quitar: IndexSet = IndexSet()) -> SeleccionDePagina {
        var dentro = trozos.indices.filter { trozos[$0].ultima >= tramo.lowerBound && trozos[$0].primera <= tramo.upperBound }
        if !quitar.isEmpty {
            dentro = dentro.filter { !quitar.contains(integersIn: trozos[$0].primera..<(trozos[$0].ultima + 1)) }
        }
        var fuera: [Int] = []
        if let f = franja {
            var tocan: [Int: (si: Bool, no: Bool)] = [:]
            for k in dentro {
                var v = tocan[trozos[k].renglon] ?? (si: false, no: false)
                if toca(trozos[k], f) { v.si = true } else { v.no = true }
                tocan[trozos[k].renglon] = v
            }
            if tocan.values.contains(where: { $0.si && $0.no }) {
                fuera = dentro.filter { !toca(trozos[$0], f) }
                dentro = dentro.filter { toca(trozos[$0], f) }
            }
        }
        var cajas: [CGRect] = []
        for k in dentro {
            let t = trozos[k]
            if let c = pintadas(letras, max(t.primera, tramo.lowerBound), min(t.ultima, tramo.upperBound)) { cajas.append(c) }
        }
        return SeleccionDePagina(cajas: cajas, fuera: fuera)
    }

    /// Las letras seleccionadas de una página: las del tramo menos las de los trozos que la regla de columnas deja fuera (los
    /// blancos y las generadas de entre medias se quedan: sin nada fuera, el texto es el de PDFium)
    static func seleccionadas(tramo: ClosedRange<Int>, fuera: [Int], trozos: [TrozoPagina]) -> IndexSet {
        var s = IndexSet(integersIn: tramo)
        for k in fuera where trozos.indices.contains(k) { s.remove(integersIn: trozos[k].primera...trozos[k].ultima) }
        return s
    }

    /// La unión de las cajas holgadas de las letras que se pintan de `a` a `b` (ni blancos ni generadas, con caja); nil si
    /// ninguna
    private static func pintadas(_ letras: [LetraPDF], _ a: Int, _ b: Int) -> CGRect? {
        let lo = max(0, a)
        let hi = min(letras.count - 1, b)
        guard lo <= hi else { return nil }
        var caja = CGRect.null
        for i in lo...hi {
            let l = letras[i]
            if l.generada || esBlanco(l) { continue }
            let h = l.cajaHolgada
            if h.width <= 0 && h.height <= 0 { continue }
            caja = caja.union(h)
        }
        return caja.isNull ? nil : caja
    }

    /// Lo que se pinta de las letras de `desde` a `hasta` (las dos dentro; se recorta a las de la página) sin la regla de
    /// columnas, en espacio PDF: un recuadro por trozo (`trozos`, `pagina`). Calcula los trozos de la página cada vez: para
    /// las pruebas; la Mesa los guarda (LetrasRecientes.trozos).
    static func cajas(_ letras: [LetraPDF], desde: Int, hasta: Int) -> [CGRect] {
        let lo = max(0, desde)
        let hi = min(letras.count - 1, hasta)
        guard lo <= hi else { return [] }
        return pagina(letras: letras, trozos: trozos(letras), tramo: lo...hi, franja: nil).cajas
    }

    /// El texto de las letras de `desde` a `hasta`, como FPDFText_GetText (comprobado en el corpus): la letra de cada una, el
    /// guion de fin de renglón como U+FFFE y la letra que PDFium no sabe cuál es como U+0000
    static func texto(_ letras: [LetraPDF], desde: Int, hasta: Int) -> String {
        let lo = max(0, desde)
        let hi = min(letras.count - 1, hasta)
        guard lo <= hi else { return "" }
        return texto(letras, indices: IndexSet(integersIn: lo...hi))
    }

    /// Lo mismo con las letras de un conjunto (0.41: las seleccionadas con la regla de columnas), en orden; las que no son de
    /// la página no cuentan
    static func texto(_ letras: [LetraPDF], indices: IndexSet) -> String {
        var s = String.UnicodeScalarView()
        for i in indices where i >= 0 && i < letras.count {
            let l = letras[i]
            if l.guion {
                s.append("\u{FFFE}")
            } else if let e = l.escalar {
                s.append(e)
            } else {
                s.append("\u{FFFD}")
            }
        }
        return String(s)
    }

    /// La página (desde 1) cuyo marco está más cerca de un punto del lienzo (dentro: distancia 0); la primera si empatan; nil
    /// sin páginas
    static func paginaCercana(_ punto: CGPoint, marcos: [CGRect]) -> Int? {
        var mejor: (pagina: Int, distancia: CGFloat)? = nil
        for (i, m) in marcos.enumerated() {
            let dx = max(m.minX - punto.x, 0, punto.x - m.maxX)
            let dy = max(m.minY - punto.y, 0, punto.y - m.maxY)
            let d = dx * dx + dy * dy
            if mejor == nil || d < mejor!.distancia { mejor = (pagina: i + 1, distancia: d) }
        }
        return mejor?.pagina
    }

    /// El punto dentro de un recuadro, lo más cerca posible (para que el arrastre se quede en lo que se ve)
    static func dentro(_ punto: CGPoint, de r: CGRect) -> CGPoint {
        guard !r.isNull, r.width >= 0, r.height >= 0 else { return punto }
        return CGPoint(x: min(max(punto.x, r.minX), r.maxX), y: min(max(punto.y, r.minY), r.maxY))
    }
}

/// R6 (VISOR.md §9, «Memoria»; desde la 0.40): las letras (TextoPagina) de las últimas páginas usadas, en total (no por
/// documento): al pasar de `capacidad`, fuera la que hace más tiempo que no se usa. Desde la 0.41, también sus trozos
/// (Seleccion.trozos), que se calculan la primera vez que se piden y se van con sus letras. Solo en el hilo principal. Sin
/// AppKit ni PDFium: se prueba sin ellos.
final class LetrasRecientes {
    struct Clave: Hashable {
        let doc: Int
        let pagina: Int
    }

    let capacidad: Int
    private var textos: [Clave: TextoPagina] = [:]
    private var trozosHechos: [Clave: [TrozoPagina]] = [:]
    private var orden: [Clave] = []         // de la que hace más que no se usa a la última usada

    init(capacidad: Int = 10) {
        self.capacidad = max(1, capacidad)
    }

    /// Las letras de una página, si están (y pasa a ser la última usada)
    func letras(doc: Int, pagina: Int) -> TextoPagina? {
        let k = Clave(doc: doc, pagina: pagina)
        guard let t = textos[k] else { return nil }
        usar(k)
        return t
    }

    /// 0.41: los trozos de una página cuyas letras están (y pasa a ser la última usada); se calculan la primera vez
    func trozos(doc: Int, pagina: Int) -> [TrozoPagina]? {
        let k = Clave(doc: doc, pagina: pagina)
        guard let t = textos[k] else { return nil }
        usar(k)
        if let hechos = trozosHechos[k] { return hechos }
        let hechos = Seleccion.trozos(t.letras)
        trozosHechos[k] = hechos
        return hechos
    }

    /// Guarda las letras de una página (la última usada); si pasa de la capacidad, fuera la que hace más que no se usa
    func poner(_ t: TextoPagina, doc: Int) {
        let k = Clave(doc: doc, pagina: t.pagina)
        textos[k] = t
        trozosHechos.removeValue(forKey: k)
        usar(k)
        while orden.count > capacidad {
            let fuera = orden.removeFirst()
            textos.removeValue(forKey: fuera)
            trozosHechos.removeValue(forKey: fuera)
        }
    }

    /// Fuera las de un documento (al cerrarlo o vaciarlo, R3)
    func soltar(doc: Int) {
        orden.removeAll { $0.doc == doc }
        textos = textos.filter { $0.key.doc != doc }
        trozosHechos = trozosHechos.filter { $0.key.doc != doc }
    }

    /// Fuera todas, salvo las de un documento (R4, aviso grave: las de la pestaña a la vista se quedan)
    func soltarTodo(salvo doc: Int?) {
        orden.removeAll { $0.doc != doc }
        textos = textos.filter { $0.key.doc == doc }
        trozosHechos = trozosHechos.filter { $0.key.doc == doc }
    }

    var paginas: Int { textos.count }

    /// Lo que ocupan, aproximado: las letras y los trozos por lo que mide cada uno
    var bytes: Int {
        let letras = textos.values.reduce(0) { $0 + $1.letras.count * MemoryLayout<LetraPDF>.stride }
        return letras + trozosHechos.values.reduce(0) { $0 + $1.count * MemoryLayout<TrozoPagina>.stride }
    }

    private func usar(_ k: Clave) {
        if let i = orden.firstIndex(of: k) { orden.remove(at: i) }
        orden.append(k)
    }
}
