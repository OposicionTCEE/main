// Pruebas de app/mac/Visor/Coordenadas.swift contra PDFium (casos de CasosCoordenadas.swift, que genera
// scripts/visor/casos_coordenadas.py) y de sus propiedades (ida y vuelta). Desde la 0.14.

import CoreGraphics

/// FPDF_PageToDevice: caja (FPDF_GetPageBoundingBox), giro, tamaño visto (FPDF_GetPageWidthF/HeightF), dispositivo
/// (escala, origen), un punto del espacio PDF y lo que da PDFium, redondeado a enteros.
struct CasoCoordenadas {
    let caja: CGRect
    let giro: Int
    let visto: CGSize
    let escala: CGFloat
    let origen: CGPoint
    let pdf: CGPoint
    let dispositivo: CGPoint
}

/// FPDF_DeviceToPage: un punto entero del dispositivo y el punto del espacio PDF que da PDFium.
struct CasoInverso {
    let caja: CGRect
    let giro: Int
    let escala: CGFloat
    let origen: CGPoint
    let dispositivo: CGPoint
    let pdf: CGPoint
}

/// Un recuadro del espacio PDF y el del dispositivo que forman sus dos esquinas con FPDF_PageToDevice.
struct CasoRecuadro {
    let caja: CGRect
    let giro: Int
    let escala: CGFloat
    let origen: CGPoint
    let pdf: CGRect
    let dispositivo: CGRect
}

/// a y b difieren como mucho en tolerancia (funciones pequeñas: expresiones cortas para el compilador).
func cerca(_ a: CGFloat, _ b: CGFloat, _ tolerancia: CGFloat) -> Bool {
    return abs(a - b) <= tolerancia
}

func cerca(_ a: CGPoint, _ b: CGPoint, _ tolerancia: CGFloat) -> Bool {
    return cerca(a.x, b.x, tolerancia) && cerca(a.y, b.y, tolerancia)
}

func cerca(_ a: CGRect, _ b: CGRect, _ tolerancia: CGFloat) -> Bool {
    let esquina = cerca(a.origin, b.origin, tolerancia)
    let tamano = cerca(a.width, b.width, 2 * tolerancia) && cerca(a.height, b.height, 2 * tolerancia)
    return esquina && tamano
}

func probarCoordenadas(_ r: inout ResultadoPruebas) {
    // PDFium redondea a enteros y cuenta en coma flotante de 32 bits: medio punto de dispositivo, con un margen.
    let redondeo: CGFloat = 0.51
    let exacto: CGFloat = 1e-9
    for (i, c) in casosCoordenadas.enumerated() {
        let g = GeometriaPagina(caja: c.caja, giro: c.giro)
        let t = g.tamanoVisto
        let tamanoBien = cerca(t.width, c.visto.width, 0.001) && cerca(t.height, c.visto.height, 0.001)
        r.comprobar(tamanoBien, "directo \(i): tamaño visto \(t), PDFium \(c.visto) (giro \(c.giro))")
        let d = g.aDispositivo(c.pdf, escala: c.escala, origen: c.origen)
        r.comprobar(cerca(d, c.dispositivo, redondeo), "directo \(i): giro \(c.giro), \(c.pdf) → \(d), PDFium \(c.dispositivo)")
        let vuelta = g.aPDF(g.aVista(c.pdf))
        r.comprobar(cerca(vuelta, c.pdf, exacto), "ida y vuelta \(i): giro \(c.giro), \(c.pdf) → \(vuelta)")
    }
    for (i, c) in casosInversos.enumerated() {
        let g = GeometriaPagina(caja: c.caja, giro: c.giro)
        let p = g.aPDF(dispositivo: c.dispositivo, escala: c.escala, origen: c.origen)
        r.comprobar(cerca(p, c.pdf, 0.01), "inverso \(i): giro \(c.giro), \(c.dispositivo) → \(p), PDFium \(c.pdf)")
    }
    for (i, c) in casosRecuadro.enumerated() {
        let g = GeometriaPagina(caja: c.caja, giro: c.giro)
        let d = g.aDispositivo(c.pdf, escala: c.escala, origen: c.origen)
        r.comprobar(cerca(d, c.dispositivo, redondeo), "recuadro \(i): giro \(c.giro), \(c.pdf) → \(d), PDFium \(c.dispositivo)")
        let vuelta = g.aPDF(g.aVista(c.pdf))
        r.comprobar(cerca(vuelta, c.pdf, exacto), "recuadro ida y vuelta \(i): giro \(c.giro), \(c.pdf) → \(vuelta)")
    }
    for (valor, pdfium) in casosGiro {
        let propio = GeometriaPagina.normalizar(valor)
        r.comprobar(propio == pdfium, "giro: /Rotate \(valor) → \(propio), PDFium \(pdfium)")
    }
}
