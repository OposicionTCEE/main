// La app del iPad (0.58, F6; main/VISOR.md §13) · Qué imágenes se piden al motor y en qué orden, y cuál se enseña.
//
// Son las reglas del visor del Mac (MesaLectura.swift, de la 0.26 a la 0.36.2), copiadas tal cual: el Mac no cambia en la
// 0.58 (MesaLectura es del Mac, con AppKit, y moverlas al núcleo obligaría a tocar y reinstalar la app del Mac sin
// compilador en la nube). `sintaxis_swift.py --ipad` comprueba que cada función y cada número de aquí siguen siendo iguales
// que los de MesaLectura; cuando se toque el Mac, pasan al núcleo y las usan los dos (VISOR.md §13, «Pendiente»). Sin UIKit
// ni PDFium.

import Foundation
import CoreGraphics

enum PedidosTactil {
    /// 0.26: lado mayor, en píxeles, de la versión pequeña de una página: la que se ve, estirada, mientras llega la buena
    static let ladoPequeno: Double = 400
    /// 0.26: cuántas imágenes se piden al motor a la vez; las demás esperan en la cola, en orden
    static let enVueloMaximo = 2
    /// 0.30: de ellas, cuántas pueden no ser versiones pequeñas (buenas o trozos)
    static let buenasEnVueloMaximo = 1
    /// 0.27 y 0.30: cuántas pantallas más allá de lo de alrededor se piden las pequeñas, hacia donde se va
    static let pantallasLejos = 6
    /// 0.19.3: durante un pellizco, pedir imágenes como mucho cada 0,15 s
    static let pausaPellizco: TimeInterval = 0.15
    /// 0.36.2: cuántas veces, como mucho, se encoge la imagen de una página (de ancho)
    static let encogerMaximo = 4

    /// Escala, en milésimas, de la versión pequeña de una página cuyo lado mayor mide `lado` puntos
    static func escalaPequena(lado: CGFloat) -> Int {
        return max(1, Int((ladoPequeno / Double(max(lado, 1)) * 1000).rounded()))
    }

    /// R1 (desde la 0.28): lo que sobra de una página cuando llega la imagen `k`: lo mismo (la página entera o el mismo trozo)
    /// a otras escalas, salvo la versión pequeña de la página (escala `pequena`); si lo que llega es la versión pequeña, nada.
    /// `claves`: las de esa página que hay en el cupo.
    static func sobranAlLlegar(_ k: ClaveImagen, _ claves: [ClaveImagen], pequena: Int) -> [ClaveImagen] {
        if k.trozo == 0 && k.escala == pequena { return [] }
        return claves.filter { $0 != k && $0.trozo == k.trozo && !($0.trozo == 0 && $0.escala == pequena) }
    }

    /// El orden de lo que se pide al motor (0.26): primero la versión pequeña de las páginas que no tienen ninguna imagen (las
    /// visibles, las de alrededor y las de `lejos`), luego la buena de las visibles, sus `trozos`, las `miniaturas` (en el
    /// iPad aún no hay) y, al final, la buena de las de alrededor. De las de lejos, solo la pequeña.
    static func ordenDibujos(visibles: [Int], alrededor: [Int], lejos: [Int] = [], trozos: [ClaveImagen] = [],
                             miniaturas: [ClaveImagen] = [],
                             buena: (Int) -> ClaveImagen, pequena: (Int, ClaveImagen) -> ClaveImagen?,
                             falta: (ClaveImagen) -> Bool, sinNada: (Int) -> Bool) -> [ClaveImagen] {
        var pequenas: [ClaveImagen] = []
        var buenasVisibles: [ClaveImagen] = []
        var buenasAlrededor: [ClaveImagen] = []
        for (p, esVisible) in visibles.map({ ($0, true) }) + alrededor.map({ ($0, false) }) {
            let k = buena(p)
            guard falta(k) else { continue }
            if esVisible { buenasVisibles.append(k) } else { buenasAlrededor.append(k) }
            if sinNada(p), let kp = pequena(p, k), falta(kp) { pequenas.append(kp) }
        }
        for p in lejos where sinNada(p) {
            let k = buena(p)
            if falta(k), let kp = pequena(p, k), falta(kp) { pequenas.append(kp) }
        }
        var vistas = Set(pequenas)
        var deMiniaturas: [ClaveImagen] = []
        for k in miniaturas where falta(k) && !vistas.contains(k) {
            vistas.insert(k)
            deMiniaturas.append(k)
        }
        return pequenas + buenasVisibles + trozos.filter(falta) + deMiniaturas + buenasAlrededor
    }

    /// 0.36.2: de las imágenes que hay de una página (sus escalas, en milésimas), la que mejor cabe en la `necesaria`: la más
    /// pequeña que llega sin tener que encogerla más de `encogerMaximo` veces (la versión pequeña, escala `pequena`, vale
    /// siempre) y, si no hay, la más grande de las que no llegan (se estira); nil si solo hay imágenes demasiado grandes.
    static func mejorQueCabe(_ escalas: [Int], necesaria: Int, pequena: Int = 0) -> Int? {
        let tope = max(necesaria * encogerMaximo, pequena)
        if let e = escalas.filter({ $0 >= necesaria && $0 <= tope }).min() { return e }
        return escalas.filter { $0 < necesaria }.max()
    }

    /// 0.30: lo siguiente que se pide al motor de `cola`, con `enCamino` ya pedidas: nada si ya van `enVueloMaximo`; si ya va
    /// `buenasEnVueloMaximo` que no son pequeñas, solo una pequeña (las buenas y los trozos que se saltan siguen en la cola).
    static func siguienteParaPedir(_ cola: inout ColaDibujos, enCamino: [ClaveImagen], sobra: (ClaveImagen) -> Bool,
                                   esPequena: (ClaveImagen) -> Bool) -> ClaveImagen? {
        guard enCamino.count < enVueloMaximo else { return nil }
        let buenas = enCamino.filter { !esPequena($0) }.count
        if buenas >= buenasEnVueloMaximo {
            return cola.siguiente(sobra: sobra, vale: esPequena)
        }
        return cola.siguiente(sobra: sobra)
    }

    /// R3: dónde queda una posición al reabrir un documento que ahora tiene `paginas` páginas: la misma o, si ya no tiene esa
    /// página, el principio de la última
    static func posicionReabierta(_ p: (pagina: Int, fraccion: CGFloat), paginas: Int) -> (pagina: Int, fraccion: CGFloat) {
        if p.pagina > paginas { return (max(1, paginas), 0) }
        return (max(1, p.pagina), p.fraccion)
    }
}

/// Un conjunto con cerrojo, como ConjuntoSeguro del Mac (MesaLectura.swift): el hilo principal dice qué imágenes siguen
/// haciendo falta y la cola del motor lo mira antes de dibujar una (así no dibuja las que ya no se van a ver; I11)
final class ConjuntoConCerrojo<T: Hashable> {
    private var elementos = Set<T>()
    private let cerrojo = NSLock()

    func poner(_ nuevos: Set<T>) {
        cerrojo.lock()
        elementos = nuevos
        cerrojo.unlock()
    }

    func contiene(_ x: T) -> Bool {
        cerrojo.lock()
        defer { cerrojo.unlock() }
        return elementos.contains(x)
    }
}
