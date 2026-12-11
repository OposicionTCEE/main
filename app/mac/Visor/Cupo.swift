// Cupo de imágenes de la vista de lectura del visor propio (0.19; VISOR.md §9, «Memoria», regla R1). Desde la 0.19.
//
// Todas las imágenes ya pintadas de todos los documentos (páginas y, más adelante en F2, trozos y miniaturas) comparten un
// límite de bytes. Lo que está en pantalla en la pestaña a la vista se protege y nunca sale; cuando una imagen nueva no
// cabe, salen las demás empezando por la que lleva más tiempo sin mostrarse. Desde la 0.35, lo que la vista retiene fuera
// del cupo cuenta en el límite: MesaLectura le pide que guarde como mucho el límite menos eso (`ajustar`). Sin AppKit ni
// PDFium: el valor es genérico, para probarlo en PruebasLectura.swift con números. Se usa solo en el hilo principal.

import Foundation

/// Una imagen del cupo: de qué documento y página (desde 1), a qué escala (en milésimas de píxel por punto) y qué trozo
/// (0: la página entera; desde la 0.27, los trozos del zoom alto, desde 1: `Trozos`).
struct ClaveImagen: Hashable {
    let doc: Int
    let pagina: Int
    let escala: Int
    let trozo: Int

    init(doc: Int, pagina: Int, escala: Int, trozo: Int = 0) {
        self.doc = doc
        self.pagina = pagina
        self.escala = escala
        self.trozo = trozo
    }
}

/// Lo que falta pedir al motor (0.26), en orden: el primero es lo más urgente. Se pide de poco en poco (MesaLectura,
/// `enVueloMaximo` a la vez y, desde la 0.30, como mucho `buenasEnVueloMaximo` que no sean pequeñas), así lo urgente no
/// espera detrás de lo que se pidió antes y ya no corre prisa. Sin AppKit ni PDFium; solo en el hilo principal.
struct ColaDibujos {
    private(set) var pendientes: [ClaveImagen] = []

    /// Cambia lo pendiente por `claves`, ya en orden
    mutating func poner(_ claves: [ClaveImagen]) { pendientes = claves }

    /// La siguiente que hay que pedir: la primera pendiente para la que `sobra` dice que no (ya está, ya va de camino o ya no
    /// es de la pestaña). Las que sobran se quitan por el camino.
    mutating func siguiente(sobra: (ClaveImagen) -> Bool) -> ClaveImagen? {
        return siguiente(sobra: sobra, vale: { _ in true })
    }

    /// 0.30: lo mismo, pero solo una para la que `vale` dice que sí (MesaLectura: con una buena ya en camino, solo una
    /// pequeña). Las que no valen ahora se quedan en la cola, en su sitio y en su orden, para la próxima vez; las que sobran
    /// se quitan por el camino.
    mutating func siguiente(sobra: (ClaveImagen) -> Bool, vale: (ClaveImagen) -> Bool) -> ClaveImagen? {
        var i = 0
        while i < pendientes.count {
            let k = pendientes[i]
            if sobra(k) {
                pendientes.remove(at: i)
            } else if vale(k) {
                pendientes.remove(at: i)
                return k
            } else {
                i += 1
            }
        }
        return nil
    }
}

/// R1: un cupo de `limite` bytes para todas las imágenes. Solo en el hilo principal.
final class CupoImagenes<Valor> {
    private struct Entrada {
        let valor: Valor
        let coste: Int
        var uso: UInt64
    }

    let limite: Int
    private(set) var usado = 0
    private(set) var protegidas = Set<ClaveImagen>()
    /// Veces que lo protegido, solo, no cabía (no se suelta: se apunta en el registro)
    private(set) var pasado = 0
    private var entradas: [ClaveImagen: Entrada] = [:]
    private var reloj: UInt64 = 0

    init(limite: Int) {
        self.limite = limite
    }

    /// Imágenes guardadas
    var cuenta: Int { entradas.count }

    /// Imágenes protegidas que están guardadas
    var cuentaProtegidas: Int {
        var n = 0
        for k in protegidas where entradas[k] != nil { n += 1 }
        return n
    }

    /// La imagen de una clave, sin cambiar su uso
    func valor(_ clave: ClaveImagen) -> Valor? {
        return entradas[clave]?.valor
    }

    /// Marca la imagen como mostrada ahora: será la última en salir
    func usar(_ clave: ClaveImagen) {
        guard var e = entradas[clave] else { return }
        reloj += 1
        e.uso = reloj
        entradas[clave] = e
    }

    /// Las protegidas: lo que está en pantalla en la pestaña a la vista. Sustituye a las de antes.
    func proteger(_ claves: Set<ClaveImagen>) {
        protegidas = claves
    }

    /// Pone una imagen (si ya estaba, la sustituye) y hace sitio. Devuelve las claves que han salido.
    @discardableResult
    func poner(_ clave: ClaveImagen, _ valor: Valor, coste: Int) -> [ClaveImagen] {
        if let vieja = entradas.removeValue(forKey: clave) {
            usado -= vieja.coste
        }
        reloj += 1
        entradas[clave] = Entrada(valor: valor, coste: max(0, coste), uso: reloj)
        usado += max(0, coste)
        return hacerSitio(salvo: clave)
    }

    /// Mientras se pase del límite, saca la que lleva más tiempo sin mostrarse, sin contar las protegidas ni `nueva`
    private func hacerSitio(salvo nueva: ClaveImagen) -> [ClaveImagen] {
        var fuera: [ClaveImagen] = []
        while usado > limite {
            var candidata: ClaveImagen? = nil
            var masVieja = UInt64.max
            for (k, e) in entradas {
                if k == nueva || protegidas.contains(k) { continue }
                if e.uso < masVieja {
                    masVieja = e.uso
                    candidata = k
                }
            }
            guard let k = candidata, let e = entradas.removeValue(forKey: k) else {
                pasado += 1
                break
            }
            usado -= e.coste
            fuera.append(k)
        }
        return fuera
    }

    /// Quita una imagen; true si estaba
    @discardableResult
    func quitar(_ clave: ClaveImagen) -> Bool {
        guard let e = entradas.removeValue(forKey: clave) else { return false }
        usado -= e.coste
        return true
    }

    /// Quita todas las de un documento (al cerrarlo o vaciarlo). Devuelve cuántas.
    @discardableResult
    func soltar(doc: Int) -> Int {
        let suyas = entradas.keys.filter { $0.doc == doc }
        for k in suyas { quitar(k) }
        return suyas.count
    }

    /// Quita todas las que no están protegidas (R4, cuando macOS avisa de que falta memoria). Devuelve cuántas.
    @discardableResult
    func soltarNoProtegidas() -> Int {
        let sueltas = entradas.keys.filter { !protegidas.contains($0) }
        for k in sueltas { quitar(k) }
        return sueltas.count
    }

    /// Las claves guardadas de una página, a cualquier escala
    func claves(doc: Int, pagina: Int) -> [ClaveImagen] {
        return entradas.keys.filter { $0.doc == doc && $0.pagina == pagina }
    }

    /// 0.35 (R1 con lo retenido): saca, como al poner, las que llevan más tiempo sin mostrarse hasta que lo guardado quepa en
    /// `objetivo` bytes, sin contar las protegidas ni `salvo` (la que acaba de llegar); si solo queda eso, para (sin
    /// apuntarlo en `pasado`, que es del límite de siempre). Devuelve las claves que han salido.
    @discardableResult
    func ajustar(a objetivo: Int, salvo: ClaveImagen? = nil) -> [ClaveImagen] {
        var fuera: [ClaveImagen] = []
        while usado > objetivo {
            var candidata: ClaveImagen? = nil
            var masVieja = UInt64.max
            for (k, e) in entradas {
                if k == salvo || protegidas.contains(k) { continue }
                if e.uso < masVieja {
                    masVieja = e.uso
                    candidata = k
                }
            }
            guard let k = candidata, let e = entradas.removeValue(forKey: k) else { break }
            usado -= e.coste
            fuera.append(k)
        }
        return fuera
    }

    /// 0.33: cuántas imágenes guardadas cumplen `incluir` y lo que cuestan; desde la 0.35, también para R1 (lo retenido)
    func suma(_ incluir: (ClaveImagen) -> Bool) -> (cuantas: Int, bytes: Int) {
        var n = 0
        var b = 0
        for (k, e) in entradas where incluir(k) {
            n += 1
            b += e.coste
        }
        return (n, b)
    }
}
