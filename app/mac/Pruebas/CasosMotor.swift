// Generado por scripts/visor/casos_motor.py: no editar a mano (se rehace con ese script).
// Casos sacados de PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-09.
// El PDF de prueba de los documentos del motor (tres páginas, escrito a mano con una fuente Tipo 3 que va dentro
// del PDF) y lo que PDFium tiene que dar con él. Los usa app/mac/Pruebas/PruebasMotor.swift.

import CoreGraphics

// Una sola firma por constructor: el compilador resuelve rápido cientos de casos (como en CasosCoordenadas.swift).
private func rc(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat) -> CGRect {
    CGRect(x: x, y: y, width: ancho, height: alto)
}
private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
private func tm(_ ancho: CGFloat, _ alto: CGFloat) -> CGSize { CGSize(width: ancho, height: alto) }
/// Una letra: código, caja, caja holgada, origen, marcas («g» generada, «h» guion, «e» error de Unicode), ángulo y tamaño.
private func le(_ codigo: UInt32, _ caja: CGRect, _ holgada: CGRect, _ origen: CGPoint, _ marcas: String,
                _ angulo: Float, _ tamano: Double) -> LetraEsperada {
    LetraEsperada(codigo: codigo, caja: caja, holgada: holgada, origen: origen, generada: marcas.contains("g"),
                  guion: marcas.contains("h"), error: marcas.contains("e"), angulo: angulo, tamano: tamano)
}
/// Un punto, la tolerancia y la letra que tiene que tocar (−1: ninguna).
private func pe(_ x: CGFloat, _ y: CGFloat, _ tolerancia: CGFloat, _ letra: Int) -> PuntoEsperado {
    PuntoEsperado(punto: CGPoint(x: x, y: y), tolerancia: tolerancia, letra: letra < 0 ? nil : letra)
}

let origenCasosMotor = "PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-09"

let paginasPDFMotor = 3

let pdfMotorBase64 = ""
    + "JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUg"
    + "L1BhZ2VzIC9LaWRzIFsyMCAwIFIgMjEgMCBSIDIyIDAgUl0gL0NvdW50IDMgPj4KZW5kb2JqCjMgMCBvYmoKPDwgL0xlbmd0aCAz"
    + "OSA+PgpzdHJlYW0KNTU2IDAgNDAgMCA1MTYgNTIwIGQxIDQwIDAgNDc2IDUyMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKNCAwIG9i"
    + "ago8PCAvTGVuZ3RoIDM5ID4+CnN0cmVhbQo1NTYgMCA0MCAwIDUxNiA3MjAgZDEgNDAgMCA0NzYgNzIwIHJlIGYKZW5kc3RyZWFt"
    + "CmVuZG9iago1IDAgb2JqCjw8IC9MZW5ndGggNDUgPj4Kc3RyZWFtCjU1NiAwIDQwIC0yMTAgNTE2IDUyMCBkMSA0MCAtMjEwIDQ3"
    + "NiA3MzAgcmUgZgplbmRzdHJlYW0KZW5kb2JqCjYgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjIyIDAgNjAgMCAxNjAg"
    + "NzIwIGQxIDYwIDAgMTAwIDcyMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKNyAwIG9iago8PCAvTGVuZ3RoIDM5ID4+CnN0cmVhbQoy"
    + "NzggMCAyMCAwIDI2MCA2ODAgZDEgMjAgMCAyNDAgNjgwIHJlIGYKZW5kc3RyZWFtCmVuZG9iago4IDAgb2JqCjw8IC9MZW5ndGgg"
    + "MzkgPj4Kc3RyZWFtCjY2NyAwIDYwIDAgNjAwIDcyMCBkMSA2MCAwIDU0MCA3MjAgcmUgZgplbmRzdHJlYW0KZW5kb2JqCjkgMCBv"
    + "YmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KNTU2IDAgNDAgMCA1MTYgNzQwIGQxIDQwIDAgNDc2IDc0MCByZSBmCmVuZHN0cmVh"
    + "bQplbmRvYmoKMTAgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjc4IDAgNDAgMCAyNDAgNzQwIGQxIDQwIDAgMjAwIDc0"
    + "MCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTEgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjc4IDAgODAgMCAxODAgMTAw"
    + "IGQxIDgwIDAgMTAwIDEwMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTIgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjc4"
    + "IDAgODAgMCAxODAgNTIwIGQxIDgwIDAgMTAwIDUyMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTMgMCBvYmoKPDwgL0xlbmd0aCA0"
    + "MiA+PgpzdHJlYW0KMzMzIDAgNDAgMjMwIDI5MCAzMjAgZDEgNDAgMjMwIDI1MCA5MCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTQg"
    + "MCBvYmoKPDwgL0xlbmd0aCAxNiA+PgpzdHJlYW0KMjc4IDAgMCAwIDAgMCBkMQplbmRzdHJlYW0KZW5kb2JqCjE1IDAgb2JqCjw8"
    + "IC9MZW5ndGggNjkyID4+CnN0cmVhbQovQ0lESW5pdCAvUHJvY1NldCBmaW5kcmVzb3VyY2UgYmVnaW4gMTIgZGljdCBiZWdpbiBi"
    + "ZWdpbmNtYXAgL0NJRFN5c3RlbUluZm8gPDwgL1JlZ2lzdHJ5IChBZG9iZSkgL09yZGVyaW5nIChVQ1MpIC9TdXBwbGVtZW50IDAg"
    + "Pj4gZGVmIC9DTWFwTmFtZSAvQWRvYmUtSWRlbnRpdHktVUNTIGRlZiAvQ01hcFR5cGUgMiBkZWYgMSBiZWdpbmNvZGVzcGFjZXJh"
    + "bmdlIDwwMD4gPEZGPiBlbmRjb2Rlc3BhY2VyYW5nZSAzMSBiZWdpbmJmY2hhcgo8MjA+IDwwMDIwPgo8MkQ+IDwwMDJEPgo8MkU+"
    + "IDwwMDJFPgo8M0E+IDwwMDNBPgo8NDE+IDwwMDQxPgo8NDI+IDwwMDQyPgo8NDM+IDwwMDQzPgo8NDc+IDwwMDQ3Pgo8NTA+IDww"
    + "MDUwPgo8NTQ+IDwwMDU0Pgo8NTU+IDwwMDU1Pgo8NjE+IDwwMDYxPgo8NjM+IDwwMDYzPgo8NjQ+IDwwMDY0Pgo8NjU+IDwwMDY1"
    + "Pgo8NjY+IDwwMDY2Pgo8Njc+IDwwMDY3Pgo8Njk+IDwwMDY5Pgo8NkM+IDwwMDZDPgo8NkU+IDwwMDZFPgo8NkY+IDwwMDZGPgo8"
    + "NzA+IDwwMDcwPgo8NzE+IDwwMDcxPgo8NzI+IDwwMDcyPgo8NzM+IDwwMDczPgo8NzQ+IDwwMDc0Pgo8NzU+IDwwMDc1Pgo8RTE+"
    + "IDwwMEUxPgo8RUQ+IDwwMEVEPgo8RjE+IDwwMEYxPgo8RjM+IDwwMEYzPgplbmRiZmNoYXIgZW5kY21hcCBDTWFwTmFtZSBjdXJy"
    + "ZW50ZGljdCAvQ01hcCBkZWZpbmVyZXNvdXJjZSBwb3AgZW5kIGVuZAplbmRzdHJlYW0KZW5kb2JqCjE2IDAgb2JqCjw8IC9UeXBl"
    + "IC9Gb250RGVzY3JpcHRvciAvRm9udE5hbWUgL1RDRUVQcnVlYmEgL0ZsYWdzIDMyIC9Gb250QkJveCBbMCAtMjUwIDEwMDAgODAw"
    + "XSAvSXRhbGljQW5nbGUgMCAvQXNjZW50IDgwMCAvRGVzY2VudCAtMjUwIC9DYXBIZWlnaHQgNzIwIC9TdGVtViA4MCA+PgplbmRv"
    + "YmoKMTcgMCBvYmoKPDwgL1R5cGUgL0ZvbnQgL1N1YnR5cGUgL1R5cGUzIC9Gb250QkJveCBbMCAtMjUwIDEwMDAgODAwXSAvRm9u"
    + "dE1hdHJpeCBbMC4wMDEgMCAwIDAuMDAxIDAgMF0gL0NoYXJQcm9jcyA8PCAvc3BhY2UgMTQgMCBSIC9oeXBoZW4gMTMgMCBSIC9w"
    + "ZXJpb2QgMTEgMCBSIC9jb2xvbiAxMiAwIFIgL0EgOCAwIFIgL0IgOCAwIFIgL0MgOCAwIFIgL0cgOCAwIFIgL1AgOCAwIFIgL1Qg"
    + "OCAwIFIgL1UgOCAwIFIgL2EgMyAwIFIgL2MgMyAwIFIgL2QgNCAwIFIgL2UgMyAwIFIgL2YgNyAwIFIgL2cgNSAwIFIgL2kgNiAw"
    + "IFIgL2wgNiAwIFIgL24gMyAwIFIgL28gMyAwIFIgL3AgNSAwIFIgL3EgNSAwIFIgL3IgMyAwIFIgL3MgMyAwIFIgL3QgNyAwIFIg"
    + "L3UgMyAwIFIgL3ggMyAwIFIgL2FhY3V0ZSA5IDAgUiAvaWFjdXRlIDEwIDAgUiAvbnRpbGRlIDkgMCBSIC9vYWN1dGUgOSAwIFIg"
    + "Pj4gL0VuY29kaW5nIDw8IC9UeXBlIC9FbmNvZGluZyAvRGlmZmVyZW5jZXMgWzMyIC9zcGFjZSA0NSAvaHlwaGVuIDQ2IC9wZXJp"
    + "b2QgNTggL2NvbG9uIDY1IC9BIDY2IC9CIDY3IC9DIDcxIC9HIDgwIC9QIDg0IC9UIDg1IC9VIDk3IC9hIDk5IC9jIDEwMCAvZCAx"
    + "MDEgL2UgMTAyIC9mIDEwMyAvZyAxMDUgL2kgMTA4IC9sIDExMCAvbiAxMTEgL28gMTEyIC9wIDExMyAvcSAxMTQgL3IgMTE1IC9z"
    + "IDExNiAvdCAxMTcgL3UgMTIwIC94IDIyNSAvYWFjdXRlIDIzNyAvaWFjdXRlIDI0MSAvbnRpbGRlIDI0MyAvb2FjdXRlXSA+PiAv"
    + "Rmlyc3RDaGFyIDMyIC9MYXN0Q2hhciAyNDMgL1dpZHRocyBbMjc4IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDMzMyAyNzggMCAw"
    + "IDAgMCAwIDAgMCAwIDAgMCAwIDI3OCAwIDAgMCAwIDAgMCA2NjcgNjY3IDY2NyAwIDAgMCA2NjcgMCAwIDAgMCAwIDAgMCAwIDY2"
    + "NyAwIDAgMCA2NjcgNjY3IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCA1NTYgMCA1NTYgNTU2IDU1NiAyNzggNTU2IDAgMjIyIDAgMCAy"
    + "MjIgMCA1NTYgNTU2IDU1NiA1NTYgNTU2IDU1NiAyNzggNTU2IDAgMCA1NTYgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAg"
    + "MCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAw"
    + "IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAg"
    + "MCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDU1NiAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMjc4IDAgMCAwIDU1NiAwIDU1Nl0g"
    + "L0ZvbnREZXNjcmlwdG9yIDE2IDAgUiAvVG9Vbmljb2RlIDE1IDAgUiAvUmVzb3VyY2VzIDw8ID4+ID4+CmVuZG9iagoxOCAwIG9i"
    + "ago8PCAvTGVuZ3RoIDI3NSA+PgpzdHJlYW0KQlQgL0YxIDEyIFRmIDIwIDI3MCBUZCAoVW5hIGztbmVhIGNvbiBh8W8pIFRqIEVU"
    + "CkJUIC9GMSAxMiBUZiAyMCAyNTAgVGQgKFRleHRvIHF1ZSBzZSBwYXJ0ZTogc2VsZWMtKSBUaiBFVApCVCAvRjEgMTIgVGYgMjAg"
    + "MjM2IFRkIChjafNuIGZpbmFsLikgVGogRVQKQlQgL0YxIDEyIFRmIDIwIDIwMCBUZCAoQ2VsZGEgQSkgVGogRVQKQlQgL0YxIDEy"
    + "IFRmIDI1MCAyMDAgVGQgKENlbGRhIEIpIFRqIEVUCkJUIC9GMSAxMiBUZiAwIDEgLTEgMCAzODAgNDAgVG0gKEdpcmFkbykgVGog"
    + "RVQKZW5kc3RyZWFtCmVuZG9iagoxOSAwIG9iago8PCAvTGVuZ3RoIDQzID4+CnN0cmVhbQpCVCAvRjEgMTggVGYgMzAgNjAgVGQg"
    + "KFDhZ2luYSBnaXJhZGEpIFRqIEVUCmVuZHN0cmVhbQplbmRvYmoKMjAgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAg"
    + "UiAvTWVkaWFCb3ggWzAgMCA0MDAgMzAwXSAvQ29udGVudHMgMTggMCBSIC9SZXNvdXJjZXMgPDwgL0ZvbnQgPDwgL0YxIDE3IDAg"
    + "UiA+PiA+PiA+PgplbmRvYmoKMjEgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAgUiAvTWVkaWFCb3ggWzAgMCAzMDAg"
    + "MjAwXSAvQ3JvcEJveCBbMTAgMjAgMjkwIDE4MF0gL1JvdGF0ZSA5MCAvQ29udGVudHMgMTkgMCBSIC9SZXNvdXJjZXMgPDwgL0Zv"
    + "bnQgPDwgL0YxIDE3IDAgUiA+PiA+PiA+PgplbmRvYmoKMjIgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAgUiAvTWVk"
    + "aWFCb3ggWzUwIDUwIDI1MCAxNTBdID4+CmVuZG9iagp4cmVmCjAgMjMKMDAwMDAwMDAwMCA2NTUzNSBmIAowMDAwMDAwMDA5IDAw"
    + "MDAwIG4gCjAwMDAwMDAwNTggMDAwMDAgbiAKMDAwMDAwMDEzMCAwMDAwMCBuIAowMDAwMDAwMjE5IDAwMDAwIG4gCjAwMDAwMDAz"
    + "MDggMDAwMDAgbiAKMDAwMDAwMDQwMyAwMDAwMCBuIAowMDAwMDAwNDkyIDAwMDAwIG4gCjAwMDAwMDA1ODEgMDAwMDAgbiAKMDAw"
    + "MDAwMDY3MCAwMDAwMCBuIAowMDAwMDAwNzU5IDAwMDAwIG4gCjAwMDAwMDA4NDkgMDAwMDAgbiAKMDAwMDAwMDkzOSAwMDAwMCBu"
    + "IAowMDAwMDAxMDI5IDAwMDAwIG4gCjAwMDAwMDExMjIgMDAwMDAgbiAKMDAwMDAwMTE4OSAwMDAwMCBuIAowMDAwMDAxOTMzIDAw"
    + "MDAwIG4gCjAwMDAwMDIxMDMgMDAwMDAgbiAKMDAwMDAwMzQ0MyAwMDAwMCBuIAowMDAwMDAzNzcwIDAwMDAwIG4gCjAwMDAwMDM4"
    + "NjQgMDAwMDAgbiAKMDAwMDAwMzk5MyAwMDAwMCBuIAowMDAwMDA0MTU4IDAwMDAwIG4gCnRyYWlsZXIKPDwgL1NpemUgMjMgL1Jv"
    + "b3QgMSAwIFIgPj4Kc3RhcnR4cmVmCjQyMzIKJSVFT0YK"

let casosMotor: [CasoPaginaMotor] = [
    CasoPaginaMotor(pagina: 1, tamano: tm(400, 300), caja: rc(0, 0, 400, 300), giro: 0, letras: [
        le(85, rc(20.72, 270, 6.48, 8.64), rc(20, 267.48, 8.004, 11.16), pt(20, 270), "", 0, 12),
        le(110, rc(28.484, 270, 5.712, 6.24), rc(28.004, 267.48, 6.672, 11.16), pt(28.004, 270), "", 0, 12),
        le(97, rc(35.156, 270, 5.712, 6.24), rc(34.676, 267.48, 6.672, 11.16), pt(34.676, 270), "", 0, 12),
        le(32, rc(41.348, 270, 3.336, 0.012), rc(41.348, 267.48, 3.336, 11.16), pt(41.348, 270), "", 0, 12),
        le(108, rc(45.404, 270, 1.2, 8.64), rc(44.684, 267.48, 2.664, 11.16), pt(44.684, 270), "", 0, 12),
        le(237, rc(47.828, 270, 2.4, 8.88), rc(47.348, 267.48, 3.336, 11.4), pt(47.348, 270), "", 0, 12),
        le(110, rc(51.164, 270, 5.712, 6.24), rc(50.684, 267.48, 6.672, 11.16), pt(50.684, 270), "", 0, 12),
        le(101, rc(57.836, 270, 5.712, 6.24), rc(57.356, 267.48, 6.672, 11.16), pt(57.356, 270), "", 0, 12),
        le(97, rc(64.508, 270, 5.712, 6.24), rc(64.028, 267.48, 6.672, 11.16), pt(64.028, 270), "", 0, 12),
        le(32, rc(70.7, 270, 3.336, 0.012), rc(70.7, 267.48, 3.336, 11.16), pt(70.7, 270), "", 0, 12),
        le(99, rc(74.516, 270, 5.712, 6.24), rc(74.036, 267.48, 6.672, 11.16), pt(74.036, 270), "", 0, 12),
        le(111, rc(81.188, 270, 5.712, 6.24), rc(80.708, 267.48, 6.672, 11.16), pt(80.708, 270), "", 0, 12),
        le(110, rc(87.86, 270, 5.712, 6.24), rc(87.38, 267.48, 6.672, 11.16), pt(87.38, 270), "", 0, 12),
        le(32, rc(94.052, 270, 3.336, 0.012), rc(94.052, 267.48, 3.336, 11.16), pt(94.052, 270), "", 0, 12),
        le(97, rc(97.868, 270, 5.712, 6.24), rc(97.388, 267.48, 6.672, 11.16), pt(97.388, 270), "", 0, 12),
        le(241, rc(104.54, 270, 5.712, 8.88), rc(104.06, 267.48, 6.672, 11.4), pt(104.06, 270), "", 0, 12),
        le(111, rc(111.212, 270, 5.712, 6.24), rc(110.732, 267.48, 6.672, 11.16), pt(110.732, 270), "", 0, 12),
        le(13, rc(117.404, 270, 0, 0), rc(117.404, 270, 0, 0), pt(117.404, 270), "g", 0, 1),
        le(10, rc(117.404, 270, 0, 0), rc(117.404, 270, 0, 0), pt(117.404, 270), "g", 0, 1),
        le(84, rc(20.72, 250, 6.48, 8.64), rc(20, 247.48, 8.004, 11.16), pt(20, 250), "", 0, 12),
        le(101, rc(28.484, 250, 5.712, 6.24), rc(28.004, 247.48, 6.672, 11.16), pt(28.004, 250), "", 0, 12),
        le(120, rc(35.156, 250, 5.712, 6.24), rc(34.676, 247.48, 6.672, 11.16), pt(34.676, 250), "e", 0, 12),
        le(116, rc(41.588, 250, 2.88, 8.16), rc(41.348, 247.48, 3.336, 11.16), pt(41.348, 250), "", 0, 12),
        le(111, rc(45.164, 250, 5.712, 6.24), rc(44.684, 247.48, 6.672, 11.16), pt(44.684, 250), "", 0, 12),
        le(32, rc(51.356, 250, 3.336, 0.012), rc(51.356, 247.48, 3.336, 11.16), pt(51.356, 250), "", 0, 12),
        le(113, rc(55.172, 247.48, 5.712, 8.76), rc(54.692, 247.48, 6.672, 11.16), pt(54.692, 250), "", 0, 12),
        le(117, rc(61.844, 250, 5.712, 6.24), rc(61.364, 247.48, 6.672, 11.16), pt(61.364, 250), "", 0, 12),
        le(101, rc(68.516, 250, 5.712, 6.24), rc(68.036, 247.48, 6.672, 11.16), pt(68.036, 250), "", 0, 12),
        le(32, rc(74.708, 250, 3.336, 0.012), rc(74.708, 247.48, 3.336, 11.16), pt(74.708, 250), "", 0, 12),
        le(115, rc(78.524, 250, 5.712, 6.24), rc(78.044, 247.48, 6.672, 11.16), pt(78.044, 250), "", 0, 12),
        le(101, rc(85.196, 250, 5.712, 6.24), rc(84.716, 247.48, 6.672, 11.16), pt(84.716, 250), "", 0, 12),
        le(32, rc(91.388, 250, 3.336, 0.012), rc(91.388, 247.48, 3.336, 11.16), pt(91.388, 250), "", 0, 12),
        le(112, rc(95.204, 247.48, 5.712, 8.76), rc(94.724, 247.48, 6.672, 11.16), pt(94.724, 250), "", 0, 12),
        le(97, rc(101.876, 250, 5.712, 6.24), rc(101.396, 247.48, 6.672, 11.16), pt(101.396, 250), "", 0, 12),
        le(114, rc(108.548, 250, 5.712, 6.24), rc(108.068, 247.48, 6.672, 11.16), pt(108.068, 250), "", 0, 12),
        le(116, rc(114.98, 250, 2.88, 8.16), rc(114.74, 247.48, 3.336, 11.16), pt(114.74, 250), "", 0, 12),
        le(101, rc(118.556, 250, 5.712, 6.24), rc(118.076, 247.48, 6.672, 11.16), pt(118.076, 250), "", 0, 12),
        le(58, rc(125.708, 250, 1.2, 6.24), rc(124.748, 247.48, 3.336, 11.16), pt(124.748, 250), "", 0, 12),
        le(32, rc(128.084, 250, 3.336, 0.012), rc(128.084, 247.48, 3.336, 11.16), pt(128.084, 250), "", 0, 12),
        le(115, rc(131.9, 250, 5.712, 6.24), rc(131.42, 247.48, 6.672, 11.16), pt(131.42, 250), "", 0, 12),
        le(101, rc(138.572, 250, 5.712, 6.24), rc(138.092, 247.48, 6.672, 11.16), pt(138.092, 250), "", 0, 12),
        le(108, rc(145.484, 250, 1.2, 8.64), rc(144.764, 247.48, 2.664, 11.16), pt(144.764, 250), "", 0, 12),
        le(101, rc(147.908, 250, 5.712, 6.24), rc(147.428, 247.48, 6.672, 11.16), pt(147.428, 250), "", 0, 12),
        le(99, rc(154.58, 250, 5.712, 6.24), rc(154.1, 247.48, 6.672, 11.16), pt(154.1, 250), "", 0, 12),
        le(2, rc(161.252, 252.76, 3, 1.08), rc(160.772, 247.48, 3.996, 11.16), pt(160.772, 250), "h", 0, 12),
        le(99, rc(20.48, 236, 5.712, 6.24), rc(20, 233.48, 6.672, 11.16), pt(20, 236), "", 0, 12),
        le(105, rc(27.392, 236, 1.2, 8.64), rc(26.672, 233.48, 2.664, 11.16), pt(26.672, 236), "", 0, 12),
        le(243, rc(29.816, 236, 5.712, 8.88), rc(29.336, 233.48, 6.672, 11.4), pt(29.336, 236), "", 0, 12),
        le(110, rc(36.488, 236, 5.712, 6.24), rc(36.008, 233.48, 6.672, 11.16), pt(36.008, 236), "", 0, 12),
        le(32, rc(42.68, 236, 3.336, 0.012), rc(42.68, 233.48, 3.336, 11.16), pt(42.68, 236), "", 0, 12),
        le(102, rc(46.256, 236, 2.88, 8.16), rc(46.016, 233.48, 3.336, 11.16), pt(46.016, 236), "", 0, 12),
        le(105, rc(50.072, 236, 1.2, 8.64), rc(49.352, 233.48, 2.664, 11.16), pt(49.352, 236), "", 0, 12),
        le(110, rc(52.496, 236, 5.712, 6.24), rc(52.016, 233.48, 6.672, 11.16), pt(52.016, 236), "", 0, 12),
        le(97, rc(59.168, 236, 5.712, 6.24), rc(58.688, 233.48, 6.672, 11.16), pt(58.688, 236), "", 0, 12),
        le(108, rc(66.08, 236, 1.2, 8.64), rc(65.36, 233.48, 2.664, 11.16), pt(65.36, 236), "", 0, 12),
        le(46, rc(68.984, 236, 1.2, 1.2), rc(68.024, 233.48, 3.336, 11.16), pt(68.024, 236), "", 0, 12),
        le(13, rc(71.36, 236, 0, 0), rc(71.36, 236, 0, 0), pt(71.36, 236), "g", 0, 1),
        le(10, rc(71.36, 236, 0, 0), rc(71.36, 236, 0, 0), pt(71.36, 236), "g", 0, 1),
        le(67, rc(20.72, 200, 6.48, 8.64), rc(20, 197.48, 8.004, 11.16), pt(20, 200), "", 0, 12),
        le(101, rc(28.484, 200, 5.712, 6.24), rc(28.004, 197.48, 6.672, 11.16), pt(28.004, 200), "", 0, 12),
        le(108, rc(35.396, 200, 1.2, 8.64), rc(34.676, 197.48, 2.664, 11.16), pt(34.676, 200), "", 0, 12),
        le(100, rc(37.82, 200, 5.712, 8.64), rc(37.34, 197.48, 6.672, 11.16), pt(37.34, 200), "", 0, 12),
        le(97, rc(44.492, 200, 5.712, 6.24), rc(44.012, 197.48, 6.672, 11.16), pt(44.012, 200), "", 0, 12),
        le(32, rc(50.684, 200, 3.336, 0.012), rc(50.684, 197.48, 3.336, 11.16), pt(50.684, 200), "", 0, 12),
        le(65, rc(54.74, 200, 6.48, 8.64), rc(54.02, 197.48, 8.004, 11.16), pt(54.02, 200), "", 0, 12),
        le(32, rc(62.024, 200, 0, 0), rc(62.024, 200, 0, 0), pt(62.024, 200), "g", 0, 1),
        le(67, rc(250.72, 200, 6.48, 8.64), rc(250, 197.48, 8.004, 11.16), pt(250, 200), "", 0, 12),
        le(101, rc(258.484, 200, 5.712, 6.24), rc(258.004, 197.48, 6.672, 11.16), pt(258.004, 200), "", 0, 12),
        le(108, rc(265.396, 200, 1.2, 8.64), rc(264.676, 197.48, 2.664, 11.16), pt(264.676, 200), "", 0, 12),
        le(100, rc(267.82, 200, 5.712, 8.64), rc(267.34, 197.48, 6.672, 11.16), pt(267.34, 200), "", 0, 12),
        le(97, rc(274.492, 200, 5.712, 6.24), rc(274.012, 197.48, 6.672, 11.16), pt(274.012, 200), "", 0, 12),
        le(32, rc(280.684, 200, 3.336, 0.012), rc(280.684, 197.48, 3.336, 11.16), pt(280.684, 200), "", 0, 12),
        le(66, rc(284.74, 200, 6.48, 8.64), rc(284.02, 197.48, 8.004, 11.16), pt(284.02, 200), "", 0, 12),
        le(13, rc(292.024, 200, 0, 0), rc(292.024, 200, 0, 0), pt(292.024, 200), "g", 0, 1),
        le(10, rc(292.024, 200, 0, 0), rc(292.024, 200, 0, 0), pt(292.024, 200), "g", 0, 1),
        le(71, rc(371.36, 40.72, 8.64, 6.48), rc(371.36, 40, 11.16, 8.004), pt(380, 40), "", 4.7124, 12),
        le(105, rc(371.36, 48.724, 8.64, 1.2), rc(371.36, 48.004, 11.16, 2.664), pt(380, 48.004), "", 4.7124, 12),
        le(114, rc(373.76, 51.148, 6.24, 5.712), rc(371.36, 50.668, 11.16, 6.672), pt(380, 50.668), "", 4.7124, 12),
        le(97, rc(373.76, 57.82, 6.24, 5.712), rc(371.36, 57.34, 11.16, 6.672), pt(380, 57.34), "", 4.7124, 12),
        le(100, rc(371.36, 64.492, 8.64, 5.712), rc(371.36, 64.012, 11.16, 6.672), pt(380, 64.012), "", 4.7124, 12),
        le(111, rc(373.76, 71.164, 6.24, 5.712), rc(371.36, 70.684, 11.16, 6.672), pt(380, 70.684), "", 4.7124, 12),
    ], puntos: [
        pe(23.96, 274.32, 5, 0),
        pe(23.96, 274.32, 20, 0),
        pe(72.368, 270.006, 5, 9),
        pe(72.368, 270.006, 20, 9),
        pe(31.34, 253.12, 5, 20),
        pe(31.34, 253.12, 20, 20),
        pe(81.38, 253.12, 5, 29),
        pe(81.38, 253.12, 20, 29),
        pe(129.752, 250.006, 5, 38),
        pe(129.752, 250.006, 20, 38),
        pe(32.672, 240.44, 5, 47),
        pe(32.672, 240.44, 20, 47),
        pe(23.96, 204.32, 5, 58),
        pe(23.96, 204.32, 20, 58),
        pe(265.996, 204.32, 5, 68),
        pe(265.996, 204.32, 20, 68),
        pe(375.68, 67.348, 5, 79),
        pe(375.68, 67.348, 20, 79),
        pe(162.752, 253.3, 5, 44),
        pe(162.752, 253.3, 20, 44),
        pe(38.012, 253.12, 5, 21),
        pe(38.012, 253.12, 20, 21),
        pe(375.68, 43.96, 5, 75),
        pe(375.68, 43.96, 20, 75),
        pe(375.68, 49.324, 5, 76),
        pe(375.68, 49.324, 20, 76),
        pe(376.88, 54.004, 5, 77),
        pe(376.88, 54.004, 20, 77),
        pe(376.88, 60.676, 5, 78),
        pe(376.88, 60.676, 20, 78),
        pe(376.88, 74.02, 5, 80),
        pe(376.88, 74.02, 20, 80),
        pe(155.97, 204.32, 5, -1),
        pe(155.97, 204.32, 20, -1),
        pe(62.72, 204.32, 5, 64),
        pe(62.72, 204.32, 20, 65),
        pe(3, 3, 5, -1),
        pe(3, 3, 20, -1),
        pe(200, 150, 5, -1),
        pe(200, 150, 20, -1),
        pe(-100, -100, 5, -1),
        pe(-100, -100, 20, -1),
    ]),
    CasoPaginaMotor(pagina: 2, tamano: tm(160, 280), caja: rc(10, 20, 280, 160), giro: 90, letras: [
        le(80, rc(31.08, 60, 9.72, 12.96), rc(30, 56.22, 12.006, 16.74), pt(30, 60), "", 0, 18),
        le(225, rc(42.726, 60, 8.568, 13.32), rc(42.006, 56.22, 10.008, 17.1), pt(42.006, 60), "", 0, 18),
        le(103, rc(52.734, 56.22, 8.568, 13.14), rc(52.014, 56.22, 10.008, 16.74), pt(52.014, 60), "", 0, 18),
        le(105, rc(63.102, 60, 1.8, 12.96), rc(62.022, 56.22, 3.996, 16.74), pt(62.022, 60), "", 0, 18),
        le(110, rc(66.738, 60, 8.568, 9.36), rc(66.018, 56.22, 10.008, 16.74), pt(66.018, 60), "", 0, 18),
        le(97, rc(76.746, 60, 8.568, 9.36), rc(76.026, 56.22, 10.008, 16.74), pt(76.026, 60), "", 0, 18),
        le(32, rc(86.034, 60, 5.004, 0.018), rc(86.034, 56.22, 5.004, 16.74), pt(86.034, 60), "", 0, 18),
        le(103, rc(91.758, 56.22, 8.568, 13.14), rc(91.038, 56.22, 10.008, 16.74), pt(91.038, 60), "", 0, 18),
        le(105, rc(102.126, 60, 1.8, 12.96), rc(101.046, 56.22, 3.996, 16.74), pt(101.046, 60), "", 0, 18),
        le(114, rc(105.762, 60, 8.568, 9.36), rc(105.042, 56.22, 10.008, 16.74), pt(105.042, 60), "", 0, 18),
        le(97, rc(115.77, 60, 8.568, 9.36), rc(115.05, 56.22, 10.008, 16.74), pt(115.05, 60), "", 0, 18),
        le(100, rc(125.778, 60, 8.568, 12.96), rc(125.058, 56.22, 10.008, 16.74), pt(125.058, 60), "", 0, 18),
        le(97, rc(135.786, 60, 8.568, 9.36), rc(135.066, 56.22, 10.008, 16.74), pt(135.066, 60), "", 0, 18),
    ], puntos: [
        pe(35.94, 66.48, 5, 0),
        pe(35.94, 66.48, 20, 0),
        pe(47.01, 66.66, 5, 1),
        pe(47.01, 66.66, 20, 1),
        pe(57.018, 62.79, 5, 2),
        pe(57.018, 62.79, 20, 2),
        pe(64.002, 66.48, 5, 3),
        pe(64.002, 66.48, 20, 3),
        pe(71.022, 64.68, 5, 4),
        pe(71.022, 64.68, 20, 4),
        pe(81.03, 64.68, 5, 5),
        pe(81.03, 64.68, 20, 5),
        pe(88.536, 60.009, 5, 6),
        pe(88.536, 60.009, 20, 6),
        pe(96.042, 62.79, 5, 7),
        pe(96.042, 62.79, 20, 7),
        pe(103.026, 66.48, 5, 8),
        pe(103.026, 66.48, 20, 8),
        pe(110.046, 64.68, 5, 9),
        pe(110.046, 64.68, 20, 9),
        pe(120.054, 64.68, 5, 10),
        pe(120.054, 64.68, 20, 10),
        pe(130.062, 66.48, 5, 11),
        pe(130.062, 66.48, 20, 11),
        pe(140.07, 64.68, 5, 12),
        pe(140.07, 64.68, 20, 12),
        pe(13, 23, 5, -1),
        pe(13, 23, 20, -1),
        pe(150, 100, 5, -1),
        pe(150, 100, 20, -1),
        pe(-90, -80, 5, -1),
        pe(-90, -80, 20, -1),
    ]),
    CasoPaginaMotor(pagina: 3, tamano: tm(200, 100), caja: rc(50, 50, 200, 100), giro: 0, letras: [
    ], puntos: [
        pe(53, 53, 5, -1),
        pe(53, 53, 20, -1),
        pe(150, 100, 5, -1),
        pe(150, 100, 20, -1),
        pe(-50, -50, 5, -1),
        pe(-50, -50, 20, -1),
    ]),
]
