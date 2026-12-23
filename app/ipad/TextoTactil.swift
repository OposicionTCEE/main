// La app del iPad (0.59, F6; main/VISOR.md §13) · Las reglas de seleccionar, copiar, buscar y los enlaces que no son del
// núcleo: las puras de MesaLectura (el visor del Mac) que hacen falta aquí, copiadas tal cual, y las pocas que solo tiene el
// iPad (las asas de lo seleccionado).
//
// Como en PedidosTactil.swift (0.58): MesaLectura es del Mac, con AppKit, y moverlas al núcleo obligaría a tocar y reinstalar
// la app del Mac sin compilador en la nube; `sintaxis_swift.py --ipad` comprueba que cada función copiada y cada número siguen
// siendo iguales que los de MesaLectura (COPIAS_MAC). Las reglas de verdad (qué letra hay en un punto, la palabra, el
// párrafo, la regla de columnas, qué se copia, cabeceras y pies, notas al pie, la búsqueda sin tildes, los enlaces y el
// historial de saltos) son las del núcleo, tal cual: Seleccion, Clics, Copiar, Repetidos, Notas, Busqueda y Enlaces. Sin
// UIKit ni PDFium (textoDeSeleccion usa el documento del motor, en su cola).

import Foundation
import CoreGraphics

enum TextoTactil {
    /// 0.29: páginas que se recorren en cada trabajo de la búsqueda en la cola del motor, y hasta cuántos hallazgos
    static let paginasPorTanda = 4
    static let maximoHallados = 10_000
    /// R6: las páginas cuyas letras se guardan, en total
    static let paginasConLetras = 10
    /// 0.45: las páginas cuyos bordes (cabeceras, pies y artefactos) se guardan, en total
    static let paginasConBordes = 200
    /// 0.47: las páginas cuyos enlaces se guardan, en total
    static let paginasConEnlaces = 200
    /// 0.47: el ancho máximo de la vista previa de un enlace, en puntos de la pantalla, y lo que queda por encima del destino
    /// al saltar a él (también en puntos de la pantalla)
    static let anchoPrevia: CGFloat = 560
    static let margenSalto: CGFloat = 24

    // MARK: - Copiadas de MesaLectura, tal cual (sintaxis_swift.py --ipad, COPIAS_MAC)

    static func textoDeSeleccion(_ s: SeleccionTexto, _ d: DocumentoPDFium)
        -> (texto: String?, cuentas: CuentasCopia?, lineas: [LineaMarca], fallo: String?) {
        var paginas: [(letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet, notas: IndexSet)] = []
        var lineas: [LineaMarca] = []       // 0.48
        var fallo: String? = nil
        // 0.45: si pasa de una página a otra, sin las cabeceras, los pies ni los números de página (Repetidos.swift). 0.45.2:
        // las notas al pie al final (Notas.swift), que se buscan sin lo repetido, también con lo seleccionado en una sola
        // página. Así que siempre, los bordes de las páginas seleccionadas y de las dos de antes y de después, con una sola
        // lectura de cada una (una vecina que no se puede leer, sin nada)
        let entre = s.desde.pagina != s.hasta.pagina
        var textos: [Int: TextoPagina] = [:]
        var bordes: [Int: BordesPagina] = [:]
        let leer = max(1, s.desde.pagina - Repetidos.vecinas)...max(1, min(d.paginas, s.hasta.pagina + Repetidos.vecinas))
        for p in leer {
            let seleccionada = s.paginas.contains(p)
            switch d.textoYArtefactos(pagina: p) {
            case .success(let r):
                bordes[p] = BordesPagina(franjas: Repetidos.franjas(r.texto), artefactos: r.artefactos)
                if seleccionada { textos[p] = r.texto }
            case .failure(let f):
                if seleccionada { fallo = "página \(p): \(f)" }
            }
            if fallo != nil { break }
        }
        var quitados = 0
        var mover = true
        if fallo == nil {
            for p in s.paginas {
                guard let tp = textos[p], let tramo = s.tramo(pagina: p, cuantas: tp.letras.count) else { continue }
                let tr = Seleccion.trozos(tp.letras)
                var quitar = IndexSet()
                var repetido = IndexSet()
                if let b = bordes[p] {
                    let rangos = Repetidos.deLaPagina(p, paginas: d.paginas, franjas: { bordes[$0]?.franjas ?? [] },
                                                      artefactos: b.artefactos)
                    for x in rangos { repetido.insert(integersIn: x) }
                    if entre {
                        quitar = Repetidos.quitar(rangos, pagina: p, desde: s.desde, hasta: s.hasta)
                        quitados += quitar.intersection(IndexSet(integersIn: tramo)).rangeView.count
                    }
                }
                let notas = Notas.dePagina(letras: tp.letras, trozos: tr, fuera: repetido)
                if p == s.desde.pagina && notas.contains(s.desde.indice) { mover = false }   // empieza en una nota
                let sel = Seleccion.pagina(letras: tp.letras, trozos: tr, tramo: tramo, franja: s.franja, quitar: quitar)
                lineas += sel.cajas.map { LineaMarca(pagina: p, caja: $0) }     // 0.48: en el espacio del PDF (I3)
                paginas.append((letras: tp.letras, trozos: tr,
                                dentro: Seleccion.seleccionadas(tramo: tramo, fuera: sel.fuera, trozos: tr).subtracting(quitar),
                                notas: notas))
            }
        }
        textos = [:]
        let hecho: (texto: String, cuentas: CuentasCopia)?
        if fallo == nil {
            var h = Notas.copiar(paginas: paginas, mover: mover)
            h.cuentas.quitados = quitados
            hecho = h
        } else {
            hecho = nil
        }
        return (hecho?.texto, hecho?.cuentas, lineas, fallo)
    }


    /// 0.29: si el texto plegado de una página no tiene ninguna letra (solo blancos, o nada): un escaneado sin texto
    /// reconocido, donde no se puede hallar nada
    static func sinLetras(_ escalares: [Unicode.Scalar]) -> Bool {
        return !escalares.contains { $0 != " " }
    }

    /// 0.29: el primer hallazgo desde la página `desde` (o el primero de todos, si todos están antes); −1 si no hay ninguno.
    /// `paginas`: la de cada hallazgo, en orden. Sin estado, para probarlo.
    static func primerHallado(_ paginas: [Int], desde: Int) -> Int {
        guard !paginas.isEmpty else { return -1 }
        return paginas.firstIndex { $0 >= desde } ?? 0
    }

    /// 0.29: el hallazgo `paso` más allá de `i`, con la vuelta (tras el último, el primero; antes del primero, el último);
    /// −1 si no hay ninguno
    static func pasoHallado(_ i: Int, _ paso: Int, de n: Int) -> Int {
        guard n > 0 else { return -1 }
        return ((i + paso) % n + n) % n
    }

    // MARK: - Solo del iPad (0.59): las asas de lo seleccionado

    /// Cuánto se mete hacia dentro de lo seleccionado, como mucho, el punto del texto que lleva un asa, en puntos de la
    /// pantalla. Sin ello, al empezar a arrastrar el asa del principio, el punto caería justo en el borde que comparte la
    /// primera letra con la de antes (Seleccion.letraEn da la primera caja que lo contiene) y lo seleccionado crecería una
    /// letra sin mover el dedo.
    static let haciaDentro: CGFloat = 1.5

    /// La raya de un asa en el lienzo: la del principio, en el borde izquierdo del primer recuadro de lo seleccionado; la del
    /// final, en el derecho del último; tan alta como su renglón. `caja`, en la página vista; `marco`, el de su página
    static func lineaAsa(caja: CGRect, marco: CGRect, inicio: Bool) -> CGRect {
        let x = marco.minX + (inicio ? caja.minX : caja.maxX)
        return CGRect(x: x, y: marco.minY + caja.minY, width: 0, height: caja.height)
    }

    /// El punto del texto que lleva un asa (en las medidas de `linea`, su raya en la pantalla): en medio de su alto y un poco
    /// hacia lo seleccionado, `haciaDentro` o, con poco zoom, un octavo del alto del renglón (así, en el lienzo, siempre algo
    /// menos de lo que mide la letra más estrecha)
    static func puntoDeAsa(_ linea: CGRect, inicio: Bool) -> CGPoint {
        let dentro = min(haciaDentro, max(0.25, linea.height / 8))
        return CGPoint(x: inicio ? linea.minX + dentro : linea.maxX - dentro, y: linea.midY)
    }

    /// Si un punto de la página vista cae en alguno de sus recuadros de lo seleccionado, con `holgura` puntos de margen
    static func enSeleccion(_ punto: CGPoint, cajas: [CGRect], holgura: CGFloat = 4) -> Bool {
        for c in cajas where c.insetBy(dx: -holgura, dy: -holgura).contains(punto) { return true }
        return false
    }

    /// Lo que dice la barra de búsqueda: «3 de 17»; «Sin resultados» si no hay ninguno; nada sin consulta
    static func cuentaHallazgos(_ n: Int, actual i: Int, conConsulta: Bool) -> String {
        guard conConsulta else { return "" }
        guard n > 0 else { return "Sin resultados" }
        let mas = n >= maximoHallados ? "+" : ""
        return "\(max(1, min(n, i + 1))) de \(n)\(mas)"
    }
}
