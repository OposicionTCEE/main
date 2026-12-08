// Generado por scripts/visor/casos_pdfium.py: no editar a mano (se rehace con ese script).
// Casos sacados de PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-09.
// El PDF de prueba (dos páginas, escrito a mano) y lo que PDFium tiene que dar con él al dibujarlo como Motor.swift.
// Los usa app/mac/Pruebas/PruebasPDFium.swift.

import CoreGraphics

private func rc(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat) -> CGRect {
    CGRect(x: x, y: y, width: ancho, height: alto)
}
private func tm(_ ancho: CGFloat, _ alto: CGFloat) -> CGSize { CGSize(width: ancho, height: alto) }

let origenCasosPDFium = "PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-09"

/// FPDF_GetLastError al abrir un fichero que no existe (FPDF_ERR_FILE).
let errorFicheroQueNoExiste = 2

let pdfPruebaBase64 = ""
    + "JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUg"
    + "L1BhZ2VzIC9LaWRzIFszIDAgUiA2IDAgUl0gL0NvdW50IDIgPj4KZW5kb2JqCjMgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVu"
    + "dCAyIDAgUiAvTWVkaWFCb3ggWzAgMCAzMDAgMjAwXSAvQ29udGVudHMgNCAwIFIgL1Jlc291cmNlcyA8PCAvRm9udCA8PCAvRjEg"
    + "NSAwIFIgPj4gPj4gPj4KZW5kb2JqCjQgMCBvYmoKPDwgL0xlbmd0aCA2OCA+PgpzdHJlYW0KQlQgL0YxIDI0IFRmIDIwIDEyMCBU"
    + "ZCAoTWVzYSAwLjE2KSBUaiBFVAowIDAgMSByZyAyMDAgMzAgNjAgNDAgcmUgZgplbmRzdHJlYW0KZW5kb2JqCjUgMCBvYmoKPDwg"
    + "L1R5cGUgL0ZvbnQgL1N1YnR5cGUgL1R5cGUxIC9CYXNlRm9udCAvSGVsdmV0aWNhID4+CmVuZG9iago2IDAgb2JqCjw8IC9UeXBl"
    + "IC9QYWdlIC9QYXJlbnQgMiAwIFIgL01lZGlhQm94IFswIDAgMzAwIDIwMF0gL0Nyb3BCb3ggWzEwIDIwIDI5MCAxODBdIC9Sb3Rh"
    + "dGUgOTAgL0NvbnRlbnRzIDcgMCBSIC9SZXNvdXJjZXMgPDwgL0ZvbnQgPDwgL0YxIDUgMCBSID4+ID4+ID4+CmVuZG9iago3IDAg"
    + "b2JqCjw8IC9MZW5ndGggMzcgPj4Kc3RyZWFtCkJUIC9GMSAxOCBUZiAzMCA2MCBUZCAoUERGaXVtKSBUaiBFVAplbmRzdHJlYW0K"
    + "ZW5kb2JqCnhyZWYKMCA4CjAwMDAwMDAwMDAgNjU1MzUgZiAKMDAwMDAwMDAwOSAwMDAwMCBuIAowMDAwMDAwMDU4IDAwMDAwIG4g"
    + "CjAwMDAwMDAxMjEgMDAwMDAgbiAKMDAwMDAwMDI0NyAwMDAwMCBuIAowMDAwMDAwMzY0IDAwMDAwIG4gCjAwMDAwMDA0MzQgMDAw"
    + "MDAgbiAKMDAwMDAwMDU5NiAwMDAwMCBuIAp0cmFpbGVyCjw8IC9TaXplIDggL1Jvb3QgMSAwIFIgPj4Kc3RhcnR4cmVmCjY4Mgol"
    + "JUVPRgo="

let casosPDFium: [CasoPDFium] = [
    CasoPDFium(pagina: 1, escala: 1, paginas: 2, caja: rc(0, 0, 300, 200), giro: 0, tamano: tm(300, 200), letras: 9, ancho: 300, alto: 200, tinta: 0.056583, cajaTinta: rc(21, 62, 239, 108)),
    CasoPDFium(pagina: 1, escala: 2, paginas: 2, caja: rc(0, 0, 300, 200), giro: 0, tamano: tm(300, 200), letras: 9, ancho: 600, alto: 400, tinta: 0.052883, cajaTinta: rc(43, 125, 477, 215)),
    CasoPDFium(pagina: 2, escala: 1, paginas: 2, caja: rc(10, 20, 280, 160), giro: 90, tamano: tm(160, 280), letras: 6, ancho: 160, alto: 280, tinta: 0.010603, cajaTinta: rc(39, 21, 15, 63)),
    CasoPDFium(pagina: 2, escala: 2, paginas: 2, caja: rc(10, 20, 280, 160), giro: 90, tamano: tm(160, 280), letras: 6, ancho: 320, alto: 560, tinta: 0.008198, cajaTinta: rc(79, 43, 28, 125)),
]
