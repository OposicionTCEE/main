// Enlaces del visor propio (desde la 0.47; main/VISOR.md §7, «Enlaces (0.47)»; aprobado por el usuario el 18/12/2026 a las
// 18:08). Sin AppKit ni PDFium: cuál hay bajo el ratón, si un clic lo sigue (los de otra página del documento, siempre; los de
// web y fichero, con ⌘, como en Word), qué se enseña abajo a la izquierda, adónde se va en el lienzo, qué franja enseña la
// vista previa y el historial de saltos de cada pestaña (volver y adelante). Lo usa MesaLectura; se prueba en
// app/mac/Pruebas/PruebasEnlaces.swift.

import Foundation
import CoreGraphics

enum Enlaces {
    /// El enlace bajo un punto del espacio PDF de la página: el más pequeño de los que lo contienen (pueden solaparse), con
    /// `holgura` puntos de margen; nil si no hay ninguno
    static func enPunto(_ p: CGPoint, enlaces: [EnlacePDF], holgura: CGFloat = 1) -> EnlacePDF? {
        var mejor: EnlacePDF? = nil
        var area = CGFloat.greatestFiniteMagnitude
        for e in enlaces where e.caja.insetBy(dx: -holgura, dy: -holgura).contains(p) {
            let a = e.caja.width * e.caja.height
            if a < area {
                area = a
                mejor = e
            }
        }
        return mejor
    }

    /// Si es de otra página de este documento
    static func interno(_ e: EnlacePDF) -> Bool {
        if case .pagina = e.accion { return true }
        return false
    }

    /// Si un clic lo sigue: los de otra página del documento, siempre; los de web y fichero, solo con ⌘ (el usuario,
    /// 18/12/2026: «con command y clic se utilizan, como Word»); los de correo, teléfono, otro PDF o un programa, nunca
    /// (EnlacePDF.seSigue)
    static func seSigue(_ e: EnlacePDF, comando: Bool) -> Bool {
        guard e.seSigue else { return false }
        return interno(e) || comando
    }

    /// Lo que se enseña abajo a la izquierda con el ratón encima: «Página 31» o «⌘+clic: dirección» (la del medio, con «…» si
    /// es muy larga); nil si no se sigue nunca
    static func rotulo(_ e: EnlacePDF, maximo: Int = 90) -> String? {
        guard e.seSigue else { return nil }
        switch e.accion {
        case .pagina(let d): return "Página \(d.pagina)"
        case .uri(let u): return "⌘+clic: " + recortar(u, maximo: maximo)
        case .otra: return nil
        }
    }

    /// Un texto largo, con «…» en medio, para que se vean el principio y el final; como mucho `maximo` caracteres
    static func recortar(_ t: String, maximo: Int) -> String {
        let letras = Array(t)
        guard letras.count > maximo, maximo >= 5 else { return t }
        let delante = (maximo - 1) * 2 / 3
        let detras = maximo - 1 - delante
        return String(letras[0..<delante]) + "…" + String(letras[(letras.count - detras)...])
    }

    /// Para el registro: de una web, solo su sitio (nunca la dirección entera); de un fichero, «fichero»
    static func sitio(_ u: String) -> String {
        let esquema = u.contains(":") ? (u.split(separator: ":", maxSplits: 1).first.map { $0.lowercased() } ?? "") : ""
        if esquema == "file" { return "fichero" }
        if let c = URLComponents(string: u), let h = c.host, !h.isEmpty { return h }
        return esquema.isEmpty ? "?" : esquema
    }

    /// La dirección para abrirla con el Mac; si trae espacios o letras sin escapar, escapadas; nil si no se entiende
    static func url(_ u: String) -> URL? {
        let limpia = u.trimmingCharacters(in: .whitespacesAndNewlines)
        if let x = URL(string: limpia), x.scheme != nil { return x }
        let permitidas = CharacterSet.urlQueryAllowed.union(CharacterSet(charactersIn: "#%"))
        if let e = limpia.addingPercentEncoding(withAllowedCharacters: permitidas), let x = URL(string: e), x.scheme != nil {
            return x
        }
        return nil
    }

    /// El punto de un destino en la página vista (con la geometría de su página); sin x, el borde izquierdo, y sin y, el de
    /// arriba. nil si el destino no trae sitio (va al principio de la página)
    static func enPaginaVista(_ d: DestinoPDF, geometria g: GeometriaPagina) -> CGPoint? {
        guard d.x != nil || d.y != nil else { return nil }
        let v = g.aVista(CGPoint(x: d.x ?? g.caja.minX, y: d.y ?? g.caja.maxY))
        let t = g.tamanoVisto
        return CGPoint(x: min(max(0, v.x), t.width), y: min(max(0, v.y), t.height))
    }

    /// La altura del lienzo a la que lleva un destino dentro del marco de su página: la de su punto, sin salirse de la página;
    /// sin sitio o sin geometría, el principio de la página
    static func altura(de d: DestinoPDF, geometria g: GeometriaPagina?, marco m: CGRect) -> CGFloat {
        guard let g = g, let v = enPaginaVista(d, geometria: g) else { return m.minY }
        return m.minY + min(v.y, m.height)
    }

    /// La x del lienzo de un destino que la trae; nil si no
    static func izquierda(de d: DestinoPDF, geometria g: GeometriaPagina?, marco m: CGRect) -> CGFloat? {
        guard let g = g, d.x != nil, let v = enPaginaVista(d, geometria: g) else { return nil }
        return m.minX + min(v.x, m.width)
    }

    /// La franja de la página vista que enseña la vista previa de un destino: todo el ancho de la página, desde `encima`
    /// puntos por encima de su sitio (sin sitio, desde arriba) y `alto` puntos hacia abajo, sin salirse de la página
    static func franjaPrevia(de d: DestinoPDF, geometria g: GeometriaPagina, alto: CGFloat = 150, encima: CGFloat = 12) -> CGRect {
        let t = g.tamanoVisto
        let h = min(alto, t.height)
        var y0: CGFloat = 0
        if let v = enPaginaVista(d, geometria: g) { y0 = min(max(0, v.y - encima), max(0, t.height - h)) }
        return CGRect(x: 0, y: y0, width: t.width, height: h)
    }
}

/// 0.47: un sitio de una pestaña al que volver: la posición de lo de arriba (DisposicionPaginas.posicion, que vale con
/// cualquier zoom), el centro a lo ancho (en puntos del lienzo) y la página que más se veía (la del botón «Volver a la
/// página N»)
struct SitioLectura: Equatable {
    let pagina: Int
    let fraccion: CGFloat
    let centroX: CGFloat?
    let paginaVista: Int
}

/// 0.47: el historial de saltos de una pestaña, como Atrás y Adelante de un navegador: cada salto guarda de dónde se salía;
/// volver lleva al último guardado y guarda dónde se estaba, para ir adelante; un salto nuevo borra lo de adelante. Como
/// mucho `maximo` sitios hacia atrás.
struct HistorialSaltos {
    static let maximo = 50
    private(set) var atras: [SitioLectura] = []
    private(set) var adelante: [SitioLectura] = []

    mutating func saltar(desde s: SitioLectura) {
        atras.append(s)
        if atras.count > HistorialSaltos.maximo { atras.removeFirst(atras.count - HistorialSaltos.maximo) }
        adelante = []
    }

    /// Adónde se vuelve (nil si no hay dónde); `actual` queda para ir adelante
    mutating func volver(desde actual: SitioLectura) -> SitioLectura? {
        guard let s = atras.popLast() else { return nil }
        adelante.append(actual)
        return s
    }

    /// Adónde se va adelante (nil si no hay dónde); `actual` queda para volver
    mutating func avanzar(desde actual: SitioLectura) -> SitioLectura? {
        guard let s = adelante.popLast() else { return nil }
        atras.append(actual)
        return s
    }
}
