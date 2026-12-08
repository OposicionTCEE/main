// Visor propio de la Mesa · Coordenadas (main/VISOR.md §5). Desde la 0.14.
//
// Conversión entre tres sistemas, sin estado:
//   - espacio PDF de la página: puntos, origen abajo a la izquierda, y hacia arriba, sin girar. Es el de las «cajas» del
//     puente, las anotaciones del fichero y las cajas de texto de PDFium (FPDFText_GetCharBox);
//   - página vista: puntos, origen arriba a la izquierda de la página tal como se ve, recortada a su caja efectiva y girada
//     por /Rotate;
//   - dispositivo: la página vista por una escala y puesta en un origen, como FPDF_PageToDevice con rotate = 0.
// La caja efectiva es la de FPDF_GetPageBoundingBox (CropBox ∩ MediaBox; la MediaBox si no hay CropBox).
//
// Invariante: no depende de nada de TCEE.swift, de AppKit ni de PDFium, para que las pruebas al instalar (app/mac/Pruebas)
// lo compilen solo. Las fórmulas están comprobadas contra PDFium: scripts/visor/casos_coordenadas.py las repite en Python, las
// compara con FPDF_PageToDevice y FPDF_DeviceToPage, y genera app/mac/Pruebas/CasosCoordenadas.swift, que las pruebas al
// instalar comparan con esta implementación. Si se cambia una fórmula aquí, se cambia también en ese script.

import CoreGraphics

/// Caja efectiva y giro de una página; todas las conversiones entre el espacio PDF, la página vista y un dispositivo.
struct GeometriaPagina: Equatable {
    /// Caja efectiva (FPDF_GetPageBoundingBox), en el espacio PDF.
    let caja: CGRect
    /// 0, 90, 180 o 270 grados en el sentido de las agujas del reloj, normalizado como PDFium.
    let giro: Int

    init(caja: CGRect, giro: Int) {
        self.caja = caja.standardized
        self.giro = GeometriaPagina.normalizar(giro)
    }

    /// El /Rotate del fichero como lo usa PDFium (CPDF_Page::GetPageRotation): (valor / 90) % 4 con división entera hacia
    /// cero y, si el resto es negativo, más 4. Así -90 → 270, 45 → 0, -45 → 0, 450 → 90, -270 → 90.
    static func normalizar(_ valor: Int) -> Int {
        var vueltas = (valor / 90) % 4
        if vueltas < 0 { vueltas += 4 }
        return vueltas * 90
    }

    /// Tamaño de la página vista: con 90° y 270° se cruzan ancho y alto (FPDF_GetPageWidthF y FPDF_GetPageHeightF).
    var tamanoVisto: CGSize {
        giro % 180 == 0 ? caja.size : CGSize(width: caja.height, height: caja.width)
    }

    /// Del espacio PDF a la página vista.
    func aVista(_ p: CGPoint) -> CGPoint {
        switch giro {
        case 90: return CGPoint(x: p.y - caja.minY, y: p.x - caja.minX)
        case 180: return CGPoint(x: caja.maxX - p.x, y: p.y - caja.minY)
        case 270: return CGPoint(x: caja.maxY - p.y, y: caja.maxX - p.x)
        default: return CGPoint(x: p.x - caja.minX, y: caja.maxY - p.y)
        }
    }

    /// De la página vista al espacio PDF (la inversa exacta de aVista).
    func aPDF(_ v: CGPoint) -> CGPoint {
        switch giro {
        case 90: return CGPoint(x: caja.minX + v.y, y: caja.minY + v.x)
        case 180: return CGPoint(x: caja.maxX - v.x, y: caja.minY + v.y)
        case 270: return CGPoint(x: caja.maxX - v.y, y: caja.maxY - v.x)
        default: return CGPoint(x: caja.minX + v.x, y: caja.maxY - v.y)
        }
    }

    /// Un recuadro del espacio PDF en la página vista. Los giros son de 90°: dos esquinas opuestas siguen siendo opuestas.
    func aVista(_ r: CGRect) -> CGRect {
        GeometriaPagina.entre(aVista(CGPoint(x: r.minX, y: r.minY)), aVista(CGPoint(x: r.maxX, y: r.maxY)))
    }

    /// Un recuadro de la página vista en el espacio PDF.
    func aPDF(_ r: CGRect) -> CGRect {
        GeometriaPagina.entre(aPDF(CGPoint(x: r.minX, y: r.minY)), aPDF(CGPoint(x: r.maxX, y: r.maxY)))
    }

    /// Del espacio PDF a un dispositivo en el que la página vista mide tamanoVisto × escala y empieza en origen
    /// (FPDF_PageToDevice con start = origen y rotate = 0; PDFium además redondea el resultado a enteros).
    func aDispositivo(_ p: CGPoint, escala: CGFloat, origen: CGPoint = .zero) -> CGPoint {
        let v = aVista(p)
        return CGPoint(x: origen.x + v.x * escala, y: origen.y + v.y * escala)
    }

    /// Un recuadro del espacio PDF en el dispositivo.
    func aDispositivo(_ r: CGRect, escala: CGFloat, origen: CGPoint = .zero) -> CGRect {
        GeometriaPagina.entre(aDispositivo(CGPoint(x: r.minX, y: r.minY), escala: escala, origen: origen),
                              aDispositivo(CGPoint(x: r.maxX, y: r.maxY), escala: escala, origen: origen))
    }

    /// De un punto del dispositivo al espacio PDF (FPDF_DeviceToPage con los mismos datos).
    func aPDF(dispositivo d: CGPoint, escala: CGFloat, origen: CGPoint = .zero) -> CGPoint {
        aPDF(CGPoint(x: (d.x - origen.x) / escala, y: (d.y - origen.y) / escala))
    }

    /// El recuadro que tiene a dos puntos por esquinas opuestas.
    static func entre(_ a: CGPoint, _ b: CGPoint) -> CGRect {
        CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }
}
