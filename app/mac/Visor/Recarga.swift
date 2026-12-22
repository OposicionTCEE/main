// Visor propio · Recargar el PDF que otro programa ha cambiado (0.54; main/VISOR.md §7b, «Recargar (0.54)»). Cuando Acrobat,
// Vista Previa u otro programa guarda el PDF de una pestaña abierta, la pestaña se recarga sola, sin preguntar ni avisar con
// una ventana, en el mismo sitio (página, zoom, desplazamiento) y sin perder las marcas sin guardar de la Mesa. El usuario
// (22/12/2026): «lo más importante es que no salte cada dos por tres» y «que no se pierdan las cosas no guardadas», «casi
// como un merge de git».
//
// - Cuándo: el fichero de la pestaña a la vista se mira cada segundo (FirmaFichero: tamaño, fecha de cambio y su número de
//   fichero en el disco, que cambia también cuando su programa guarda escribiendo otro fichero y cambiándolo de nombre); las
//   de detrás, al volver a ellas. Solo se recarga cuando lleva `quieto` sin cambiar (su programa ha acabado de escribirlo),
//   parece completo (`%%EOF` en su último par de kilobytes, como mira Skim antes de leerlo) y PDFium lo abre; si no, se
//   vuelve a probar cada `reintento`, hasta `intentos` veces, y después se deja hasta que vuelva a cambiar (VigiaFichero).
//   Lo que escribe la propia Mesa al guardar no cuenta: su firma se apunta como conocida.
// - Las marcas: el diario de la pestaña (I14) se queda y se vuelve a poner encima del fichero de ahora; marca a marca, gana
//   la Mesa (Recarga.fusionar).
//
// Aquí, lo que no necesita PDFium ni la pantalla, para probarlo (PruebasRecarga.swift): la firma, el final del fichero, la
// decisión de cuándo recargar y la fusión de las marcas. Lo demás, MesaLectura (bloque «Recargar»).

import Foundation

/// 0.54: la firma de un fichero: su tamaño, su fecha de cambio y su número de fichero (inodo) en su disco. Cambia al escribir
/// en él y al sustituirlo por otro (guardar escribiendo otro fichero y cambiándolo de nombre)
struct FirmaFichero: Equatable {
    let bytes: Int64
    let fecha: Date
    let numero: UInt64
    let disco: Int64

    /// La del fichero de `url` ahora (nil si no está o no se puede leer)
    static func de(_ url: URL) -> FirmaFichero? {
        guard let a = try? FileManager.default.attributesOfItem(atPath: url.path),
              let n = a[.size] as? NSNumber,
              let f = a[.modificationDate] as? Date else { return nil }
        let numero = (a[.systemFileNumber] as? NSNumber)?.uint64Value ?? 0
        let disco = (a[.systemNumber] as? NSNumber)?.int64Value ?? 0
        return FirmaFichero(bytes: n.int64Value, fecha: f, numero: numero, disco: disco)
    }
}

/// 0.54: cuándo recargar una pestaña cuyo fichero ha cambiado fuera de la Mesa. Se le da la firma que se ve en cada mirada,
/// la hora de un reloj que solo avanza (segundos) y la de la pared (para la fecha de cambio del fichero); sin reloj propio
/// ni disco, para probarlo
struct VigiaFichero: Equatable {
    /// Lo que tiene que llevar el fichero sin cambiar antes de recargarlo (lo que tarda su programa en escribirlo)
    static let quieto: TimeInterval = 1
    /// Tras no poder abrirlo (aún no parece completo, PDFium no lo abre o cambió mientras se abría), cuándo se vuelve a probar
    static let reintento: TimeInterval = 2
    /// Cuántas veces se prueba con la misma firma antes de dejarlo hasta que vuelva a cambiar (unos 16 s)
    static let intentos = 8

    enum Paso: Equatable {
        /// Igual que lo abierto, o ya dejado
        case nada
        /// Ha cambiado, pero aún no toca
        case esperar
        /// Toca recargarlo: esta es la firma que se va a abrir
        case recargar(FirmaFichero)
    }

    /// La firma de lo abierto (al abrirlo, al recargarlo o al guardar la Mesa en él)
    private(set) var conocida: FirmaFichero?
    /// La última firma distinta vista, desde cuándo y cuándo se puede probar a abrirla
    private(set) var vista: FirmaFichero?
    private(set) var desde: TimeInterval = 0
    private(set) var proxima: TimeInterval = 0
    /// Los intentos fallidos con `vista` y la firma que se dejó tras `intentos` fallos
    private(set) var fallos = 0
    private(set) var dejada: FirmaFichero?

    init(conocida: FirmaFichero?) {
        self.conocida = conocida
    }

    /// Lo abierto es ahora esto (al abrirlo, al recargarlo o al guardar la Mesa): no cuenta como cambio
    mutating func conocer(_ f: FirmaFichero?) {
        conocida = f
        vista = nil
        fallos = 0
        dejada = nil
    }

    /// Una mirada al fichero: `f`, su firma ahora (nil: no está, quizá porque su programa lo está sustituyendo)
    mutating func mirar(_ f: FirmaFichero?, ahora: TimeInterval, pared: Date) -> Paso {
        guard let f = f else {
            vista = nil
            fallos = 0
            return conocida == nil ? .nada : .esperar
        }
        if f == conocida {
            vista = nil
            fallos = 0
            return .nada
        }
        if f == dejada { return .nada }
        if f != vista {
            vista = f
            desde = ahora
            fallos = 0
            // si ya lleva `quieto` sin cambiar por su fecha (cambió con la pestaña detrás o la Mesa oculta), enseguida
            proxima = pared.timeIntervalSince(f.fecha) >= VigiaFichero.quieto ? ahora : ahora + VigiaFichero.quieto
        }
        return ahora >= proxima ? .recargar(f) : .esperar
    }

    /// No se ha podido abrir `vista`: otra vez dentro de `reintento`; tras `intentos` fallos, se deja (true) hasta que cambie
    mutating func fallo(ahora: TimeInterval) -> Bool {
        fallos += 1
        if fallos >= VigiaFichero.intentos {
            dejada = vista
            vista = nil
            fallos = 0
            return true
        }
        proxima = ahora + VigiaFichero.reintento
        return false
    }
}

enum Recarga {
    /// Cada cuánto se mira el fichero de la pestaña a la vista
    static let cadaCuanto: TimeInterval = 1
    /// Lo que se mira del final del fichero: «%%EOF» tiene que estar ahí (Acrobat lo busca en el último kilobyte; el doble,
    /// por si su programa deja después espacios o saltos)
    static let cola = 2048
    private static let marcaFin = Data("%%EOF".utf8)

    /// Si el final de un PDF (sus últimos `cola` bytes, o el fichero entero si es más corto) dice que está entero
    static func pareceCompleto(_ ultimos: Data) -> Bool {
        ultimos.range(of: marcaFin) != nil
    }

    /// Los últimos `cola` bytes del fichero, que mide `bytes` (nil si no se puede leer)
    static func ultimos(_ url: URL, bytes: Int64) -> Data? {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        do {
            try h.seek(toOffset: UInt64(max(0, bytes - Int64(cola))))
            return try h.read(upToCount: cola) ?? Data()
        } catch {
            return nil
        }
    }

    /// Lo que queda sin guardar tras recargar, con las cuentas para el aviso: el diario, cómo queda, y cuántas marcas
    /// cambiadas en la Mesa lo fueron también fuera (choques: se queda lo de la Mesa) y cuántos comentarios se pierden
    struct Fusion: Equatable {
        var diario: DiarioMarcas
        var choques: Int
        var perdidas: Int
        /// Las que siguen sin guardar con solo otro comentario (para la página: su dibujo, el del fichero de ahora)
        var soloComentario: [String]
    }

    /// El diario de la pestaña frente a las marcas del fichero de antes (`antes`) y las de ahora (`ahora`). Como un «merge»
    /// de git en el que, si chocan, se queda lo de la Mesa, marca a marca (Marcas.aplicar lo pone después encima de `ahora`):
    /// - cambiada o hecha en la Mesa (.dibujo): se queda la suya; choque si fuera también la cambiaron o la borraron (borrada
    ///   fuera, al guardar se vuelve a poner);
    /// - solo con otro comentario (.comentario: una nota, o una marca de otro programa): el dibujo de ahora con su comentario;
    ///   choque si fuera cambiaron también el comentario. Borrada fuera, una nota vuelve con el dibujo de antes (.dibujo:
    ///   choque) y una de otro programa, que la Mesa no sabe dibujar, se pierde (perdida);
    /// - borrada en la Mesa: sigue borrada (choque si fuera la cambiaron); si fuera también la borraron, sale del diario.
    static func fusionar(_ d: DiarioMarcas, antes: [MarcaPDF], ahora: [MarcaPDF]) -> Fusion {
        var viejas: [String: MarcaPDF] = [:]
        for m in antes where viejas[m.id] == nil { viejas[m.id] = m }
        var nuevas: [String: MarcaPDF] = [:]
        for m in ahora where nuevas[m.id] == nil { nuevas[m.id] = m }
        var r = d
        var choques = 0
        var perdidas = 0
        for id in d.orden {
            guard let c = d[id] else { continue }
            let vieja = viejas[id]
            let nueva = nuevas[id]
            switch c {
            case .dibujo:
                if vieja != nil && vieja != nueva { choques += 1 }
            case .comentario(let texto):
                if let n = nueva {
                    if let v = vieja, v.comentario != n.comentario { choques += 1 }
                } else if var v = vieja, FormaMarca.de(clase: v.clase) == .nota {
                    v.comentario = texto
                    r.poner(id, .dibujo(v))
                    choques += 1
                } else {
                    r.quitar(id)
                    if vieja != nil { perdidas += 1 }
                }
            case .borrada:
                if nueva == nil {
                    r.quitar(id)
                } else if let v = vieja, v != nueva {
                    choques += 1
                }
            }
        }
        let solo = r.orden.filter { id in
            if case .comentario? = r[id] { return true }
            return false
        }
        return Fusion(diario: r, choques: choques, perdidas: perdidas, soloComentario: solo)
    }

    /// Las páginas cuyo dibujo cambia al pasar del diario `a` al `b` (las de las marcas que cambian, salen o entran, antes y
    /// después), para volver a pintarlas
    static func paginasCambiadas(de a: DiarioMarcas, a b: DiarioMarcas, marcas: [MarcaPDF]) -> Set<Int> {
        var r = Set<Int>()
        var porId: [String: MarcaPDF] = [:]
        for m in marcas where porId[m.id] == nil { porId[m.id] = m }
        for id in Set(a.orden).union(b.orden) where a[id] != b[id] {
            if let m = porId[id] { r.formUnion(m.paginas) }
            for x in [a[id], b[id]] {
                if case .dibujo(let m)? = x { r.formUnion(m.paginas) }
            }
        }
        return r
    }
}
