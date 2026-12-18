// Pruebas de los enlaces del visor propio (desde la 0.47; main/VISOR.md §7, «Enlaces (0.47)», y §8): Enlaces.swift sin PDFium,
// con enlaces y geometrías hechos a mano: cuál hay bajo un punto, si un clic lo sigue (con ⌘ y sin él), lo que dice el
// rótulo, el sitio para el registro, la dirección para el Mac, adónde lleva un destino en el lienzo (con y sin geometría,
// fuera de la página y en una página girada), la franja de la vista previa y el historial de saltos. Lo que da el motor con
// los destinos /FitR, /FitH y /FitV lo comprueban los casos de PDFium (CasosMotor.swift, desde la 0.47).

import Foundation
import CoreGraphics

func probarEnlaces(_ r: inout ResultadoPruebas) {
    let grande = EnlacePDF(caja: CGRect(x: 0, y: 0, width: 100, height: 20), accion: .uri("https://example.com/a"))
    let chico = EnlacePDF(caja: CGRect(x: 10, y: 5, width: 10, height: 5),
                          accion: .pagina(DestinoPDF(pagina: 31, x: nil, y: nil)))
    let correo = EnlacePDF(caja: CGRect(x: 200, y: 0, width: 50, height: 10), accion: .uri("mailto:alguien@example.com"))
    let fichero = EnlacePDF(caja: CGRect(x: 300, y: 0, width: 50, height: 10), accion: .uri("file:///Users/a/b.pdf"))
    let otra = EnlacePDF(caja: CGRect(x: 400, y: 0, width: 50, height: 10), accion: .otra("abrir: programa.app"))
    let todos = [grande, chico, correo, fichero, otra]
    r.comprobar(Enlaces.enPunto(CGPoint(x: 15, y: 7), enlaces: todos) == chico
                && Enlaces.enPunto(CGPoint(x: 50, y: 10), enlaces: todos) == grande
                && Enlaces.enPunto(CGPoint(x: 100.5, y: 10), enlaces: todos) == grande
                && Enlaces.enPunto(CGPoint(x: 150, y: 10), enlaces: todos) == nil,
                "0.47: el enlace bajo un punto: el más pequeño de los que lo contienen, con un punto de holgura")
    r.comprobar(Enlaces.seSigue(chico, comando: false) && Enlaces.seSigue(chico, comando: true)
                && !Enlaces.seSigue(grande, comando: false) && Enlaces.seSigue(grande, comando: true)
                && !Enlaces.seSigue(fichero, comando: false) && Enlaces.seSigue(fichero, comando: true)
                && !Enlaces.seSigue(correo, comando: true) && !Enlaces.seSigue(otra, comando: true),
                "0.47: un clic sigue los internos; las webs y los ficheros, solo con ⌘; correo y programas, nunca")
    let larga = "https://example.com/" + String(repeating: "abcdefghij", count: 12) + "/fin.html"
    let rotuloLargo = Enlaces.rotulo(EnlacePDF(caja: .zero, accion: .uri(larga))) ?? ""
    r.comprobar(Enlaces.rotulo(chico) == "Página 31" && Enlaces.rotulo(grande) == "⌘+clic: https://example.com/a"
                && Enlaces.rotulo(correo) == nil && Enlaces.rotulo(otra) == nil
                && rotuloLargo.count == "⌘+clic: ".count + 90 && rotuloLargo.hasPrefix("⌘+clic: https://example.com/")
                && rotuloLargo.hasSuffix("/fin.html") && rotuloLargo.contains("…"),
                "0.47: el rótulo: «Página N» o «⌘+clic: dirección», recortada en medio («\(rotuloLargo.prefix(40))…»)")
    r.comprobar(Enlaces.sitio("https://www.doi.org/10.1/x") == "www.doi.org" && Enlaces.sitio("file:///Users/a/b.pdf") == "fichero"
                && Enlaces.sitio("http://kof.ethz.ch/globalisation/") == "kof.ethz.ch"
                && Enlaces.sitio("mailto:alguien@example.com") == "mailto" && Enlaces.sitio("no es una dirección") == "?",
                "0.47: para el registro, de una web solo su sitio (\(Enlaces.sitio("https://www.doi.org/10.1/x")))")
    r.comprobar(Enlaces.url("https://example.com/a b")?.absoluteString == "https://example.com/a%20b"
                && Enlaces.url(" https://example.com/x?a=1#f ")?.absoluteString == "https://example.com/x?a=1#f"
                && Enlaces.url("sin esquema") == nil,
                "0.47: la dirección para el Mac, con lo raro escapado (\(Enlaces.url("https://example.com/a b")?.absoluteString ?? "nada"))")

    // adónde lleva un destino: página de 400 × 300 sin girar, en un marco del lienzo que empieza en (16, 100)
    let g = GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 400, height: 300), giro: 0)
    let m = CGRect(x: 16, y: 100, width: 400, height: 300)
    func d(_ x: CGFloat?, _ y: CGFloat?) -> DestinoPDF { DestinoPDF(pagina: 1, x: x, y: y) }
    let alturas = [Enlaces.altura(de: d(30, 120), geometria: g, marco: m), Enlaces.altura(de: d(0, 300), geometria: g, marco: m),
                   Enlaces.altura(de: d(0, 667), geometria: g, marco: m), Enlaces.altura(de: d(nil, 250), geometria: g, marco: m),
                   Enlaces.altura(de: d(40, nil), geometria: g, marco: m), Enlaces.altura(de: d(nil, nil), geometria: g, marco: m),
                   Enlaces.altura(de: d(30, 120), geometria: nil, marco: m)]
    let izquierdas = [Enlaces.izquierda(de: d(30, 120), geometria: g, marco: m), Enlaces.izquierda(de: d(nil, 250), geometria: g, marco: m),
                      Enlaces.izquierda(de: d(40, nil), geometria: g, marco: m), Enlaces.izquierda(de: d(30, 120), geometria: nil, marco: m)]
    r.comprobar(alturas == [280, 100, 100, 150, 100, 100, 100] && izquierdas == [46, nil, 56, nil],
                "0.47: la altura y la x del lienzo de un destino (XYZ, FitR, página entera, fuera de la página, FitH, FitV, sin sitio, "
                + "sin geometría): \(alturas), \(izquierdas)")
    // la página 2 del PDF de prueba: CropBox [10 20 290 180] y /Rotate 90 (se ve de 160 × 280); su /XYZ 15 150
    let g90 = GeometriaPagina(caja: CGRect(x: 10, y: 20, width: 280, height: 160), giro: 90)
    let v90 = Enlaces.enPaginaVista(DestinoPDF(pagina: 2, x: 15, y: 150), geometria: g90)
    r.comprobar(v90 == CGPoint(x: 130, y: 5) && Enlaces.enPaginaVista(d(nil, nil), geometria: g90) == nil,
                "0.47: el sitio de un destino en una página girada: \(String(describing: v90))")
    let franjas = [Enlaces.franjaPrevia(de: d(30, 120), geometria: g), Enlaces.franjaPrevia(de: d(30, 290), geometria: g),
                   Enlaces.franjaPrevia(de: d(nil, nil), geometria: g),
                   Enlaces.franjaPrevia(de: d(nil, nil), geometria: GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 200, height: 100), giro: 0))]
    r.comprobar(franjas == [CGRect(x: 0, y: 150, width: 400, height: 150), CGRect(x: 0, y: 0, width: 400, height: 150),
                            CGRect(x: 0, y: 0, width: 400, height: 150), CGRect(x: 0, y: 0, width: 200, height: 100)],
                "0.47: la franja de la vista previa: desde un poco por encima del destino, sin salirse de la página (\(franjas))")

    // el historial: saltar, volver, ir adelante, un salto nuevo borra lo de adelante, y como mucho 50
    func s(_ p: Int) -> SitioLectura { SitioLectura(pagina: p, fraccion: 0.5, centroX: nil, paginaVista: p) }
    var h = HistorialSaltos()
    h.saltar(desde: s(3))
    let vuelta = h.volver(desde: s(31))
    let tras = (h.atras.count, h.adelante.count)
    let ida = h.avanzar(desde: s(3))
    let otraVuelta = h.volver(desde: s(31))
    h.saltar(desde: s(7))
    let nada = HistorialSaltos().atras.isEmpty
    var vacio = HistorialSaltos()
    r.comprobar(vuelta == s(3) && tras == (0, 1) && ida == s(31) && otraVuelta == s(3) && h.atras == [s(7)] && h.adelante.isEmpty
                && nada && vacio.volver(desde: s(1)) == nil && vacio.avanzar(desde: s(1)) == nil && vacio.adelante.isEmpty,
                "0.47: el historial de saltos, como Atrás y Adelante de un navegador")
    var muchos = HistorialSaltos()
    for p in 1...60 { muchos.saltar(desde: s(p)) }
    r.comprobar(muchos.atras.count == HistorialSaltos.maximo && muchos.atras.first == s(11) && muchos.atras.last == s(60),
                "0.47: el historial guarda como mucho \(HistorialSaltos.maximo) saltos (\(muchos.atras.count))")
}
