// Generado por scripts/visor/casos_motor.py: no editar a mano (se rehace con ese script).
// Casos sacados de PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-18.
// El PDF de prueba de los documentos del motor (tres páginas, escrito a mano con una fuente Tipo 3 que va dentro
// del PDF, enlaces e índice) y lo que PDFium tiene que dar con él; las búsquedas, con scripts/visor/busqueda.py.
// Los usa app/mac/Pruebas/PruebasMotor.swift.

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
private func dp(_ pagina: Int, _ x: CGFloat?, _ y: CGFloat?) -> DestinoPDF { DestinoPDF(pagina: pagina, x: x, y: y) }
private func ei(_ titulo: String, _ nivel: Int, _ destino: DestinoPDF?) -> EntradaIndice {
    EntradaIndice(titulo: titulo, nivel: nivel, destino: destino)
}
private func en(_ caja: CGRect, _ accion: AccionEnlace) -> EnlacePDF { EnlacePDF(caja: caja, accion: accion) }
private func ha(_ pagina: Int, _ primera: Int, _ ultima: Int, _ cajas: [CGRect]) -> Hallazgo {
    Hallazgo(pagina: pagina, primera: primera, ultima: ultima, cajas: cajas)
}

let origenCasosMotor = "PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-18"

let paginasPDFMotor = 3

let pdfMotorBase64 = ""
    + "JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgL091dGxpbmVzIDM1IDAgUiAvRGVzdHMgPDwg"
    + "L2NhcGl0dWxvIFsyMSAwIFIgL1hZWiAxNSAxNTAgMF0gPj4gPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUgL1BhZ2VzIC9LaWRz"
    + "IFsyMCAwIFIgMjEgMCBSIDIyIDAgUl0gL0NvdW50IDMgPj4KZW5kb2JqCjMgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0K"
    + "NTU2IDAgNDAgMCA1MTYgNTIwIGQxIDQwIDAgNDc2IDUyMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKNCAwIG9iago8PCAvTGVuZ3Ro"
    + "IDM5ID4+CnN0cmVhbQo1NTYgMCA0MCAwIDUxNiA3MjAgZDEgNDAgMCA0NzYgNzIwIHJlIGYKZW5kc3RyZWFtCmVuZG9iago1IDAg"
    + "b2JqCjw8IC9MZW5ndGggNDUgPj4Kc3RyZWFtCjU1NiAwIDQwIC0yMTAgNTE2IDUyMCBkMSA0MCAtMjEwIDQ3NiA3MzAgcmUgZgpl"
    + "bmRzdHJlYW0KZW5kb2JqCjYgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjIyIDAgNjAgMCAxNjAgNzIwIGQxIDYwIDAg"
    + "MTAwIDcyMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKNyAwIG9iago8PCAvTGVuZ3RoIDM5ID4+CnN0cmVhbQoyNzggMCAyMCAwIDI2"
    + "MCA2ODAgZDEgMjAgMCAyNDAgNjgwIHJlIGYKZW5kc3RyZWFtCmVuZG9iago4IDAgb2JqCjw8IC9MZW5ndGggMzkgPj4Kc3RyZWFt"
    + "CjY2NyAwIDYwIDAgNjAwIDcyMCBkMSA2MCAwIDU0MCA3MjAgcmUgZgplbmRzdHJlYW0KZW5kb2JqCjkgMCBvYmoKPDwgL0xlbmd0"
    + "aCAzOSA+PgpzdHJlYW0KNTU2IDAgNDAgMCA1MTYgNzQwIGQxIDQwIDAgNDc2IDc0MCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTAg"
    + "MCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjc4IDAgNDAgMCAyNDAgNzQwIGQxIDQwIDAgMjAwIDc0MCByZSBmCmVuZHN0"
    + "cmVhbQplbmRvYmoKMTEgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjc4IDAgODAgMCAxODAgMTAwIGQxIDgwIDAgMTAw"
    + "IDEwMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTIgMCBvYmoKPDwgL0xlbmd0aCAzOSA+PgpzdHJlYW0KMjc4IDAgODAgMCAxODAg"
    + "NTIwIGQxIDgwIDAgMTAwIDUyMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTMgMCBvYmoKPDwgL0xlbmd0aCA0MiA+PgpzdHJlYW0K"
    + "MzMzIDAgNDAgMjMwIDI5MCAzMjAgZDEgNDAgMjMwIDI1MCA5MCByZSBmCmVuZHN0cmVhbQplbmRvYmoKMTQgMCBvYmoKPDwgL0xl"
    + "bmd0aCAxNiA+PgpzdHJlYW0KMjc4IDAgMCAwIDAgMCBkMQplbmRzdHJlYW0KZW5kb2JqCjE1IDAgb2JqCjw8IC9MZW5ndGggNjky"
    + "ID4+CnN0cmVhbQovQ0lESW5pdCAvUHJvY1NldCBmaW5kcmVzb3VyY2UgYmVnaW4gMTIgZGljdCBiZWdpbiBiZWdpbmNtYXAgL0NJ"
    + "RFN5c3RlbUluZm8gPDwgL1JlZ2lzdHJ5IChBZG9iZSkgL09yZGVyaW5nIChVQ1MpIC9TdXBwbGVtZW50IDAgPj4gZGVmIC9DTWFw"
    + "TmFtZSAvQWRvYmUtSWRlbnRpdHktVUNTIGRlZiAvQ01hcFR5cGUgMiBkZWYgMSBiZWdpbmNvZGVzcGFjZXJhbmdlIDwwMD4gPEZG"
    + "PiBlbmRjb2Rlc3BhY2VyYW5nZSAzMSBiZWdpbmJmY2hhcgo8MjA+IDwwMDIwPgo8MkQ+IDwwMDJEPgo8MkU+IDwwMDJFPgo8M0E+"
    + "IDwwMDNBPgo8NDE+IDwwMDQxPgo8NDI+IDwwMDQyPgo8NDM+IDwwMDQzPgo8NDc+IDwwMDQ3Pgo8NTA+IDwwMDUwPgo8NTQ+IDww"
    + "MDU0Pgo8NTU+IDwwMDU1Pgo8NjE+IDwwMDYxPgo8NjM+IDwwMDYzPgo8NjQ+IDwwMDY0Pgo8NjU+IDwwMDY1Pgo8NjY+IDwwMDY2"
    + "Pgo8Njc+IDwwMDY3Pgo8Njk+IDwwMDY5Pgo8NkM+IDwwMDZDPgo8NkU+IDwwMDZFPgo8NkY+IDwwMDZGPgo8NzA+IDwwMDcwPgo8"
    + "NzE+IDwwMDcxPgo8NzI+IDwwMDcyPgo8NzM+IDwwMDczPgo8NzQ+IDwwMDc0Pgo8NzU+IDwwMDc1Pgo8RTE+IDwwMEUxPgo8RUQ+"
    + "IDwwMEVEPgo8RjE+IDwwMEYxPgo8RjM+IDwwMEYzPgplbmRiZmNoYXIgZW5kY21hcCBDTWFwTmFtZSBjdXJyZW50ZGljdCAvQ01h"
    + "cCBkZWZpbmVyZXNvdXJjZSBwb3AgZW5kIGVuZAplbmRzdHJlYW0KZW5kb2JqCjE2IDAgb2JqCjw8IC9UeXBlIC9Gb250RGVzY3Jp"
    + "cHRvciAvRm9udE5hbWUgL1RDRUVQcnVlYmEgL0ZsYWdzIDMyIC9Gb250QkJveCBbMCAtMjUwIDEwMDAgODAwXSAvSXRhbGljQW5n"
    + "bGUgMCAvQXNjZW50IDgwMCAvRGVzY2VudCAtMjUwIC9DYXBIZWlnaHQgNzIwIC9TdGVtViA4MCA+PgplbmRvYmoKMTcgMCBvYmoK"
    + "PDwgL1R5cGUgL0ZvbnQgL1N1YnR5cGUgL1R5cGUzIC9Gb250QkJveCBbMCAtMjUwIDEwMDAgODAwXSAvRm9udE1hdHJpeCBbMC4w"
    + "MDEgMCAwIDAuMDAxIDAgMF0gL0NoYXJQcm9jcyA8PCAvc3BhY2UgMTQgMCBSIC9oeXBoZW4gMTMgMCBSIC9wZXJpb2QgMTEgMCBS"
    + "IC9jb2xvbiAxMiAwIFIgL0EgOCAwIFIgL0IgOCAwIFIgL0MgOCAwIFIgL0cgOCAwIFIgL1AgOCAwIFIgL1QgOCAwIFIgL1UgOCAw"
    + "IFIgL2EgMyAwIFIgL2MgMyAwIFIgL2QgNCAwIFIgL2UgMyAwIFIgL2YgNyAwIFIgL2cgNSAwIFIgL2kgNiAwIFIgL2wgNiAwIFIg"
    + "L24gMyAwIFIgL28gMyAwIFIgL3AgNSAwIFIgL3EgNSAwIFIgL3IgMyAwIFIgL3MgMyAwIFIgL3QgNyAwIFIgL3UgMyAwIFIgL3gg"
    + "MyAwIFIgL2FhY3V0ZSA5IDAgUiAvaWFjdXRlIDEwIDAgUiAvbnRpbGRlIDkgMCBSIC9vYWN1dGUgOSAwIFIgPj4gL0VuY29kaW5n"
    + "IDw8IC9UeXBlIC9FbmNvZGluZyAvRGlmZmVyZW5jZXMgWzMyIC9zcGFjZSA0NSAvaHlwaGVuIDQ2IC9wZXJpb2QgNTggL2NvbG9u"
    + "IDY1IC9BIDY2IC9CIDY3IC9DIDcxIC9HIDgwIC9QIDg0IC9UIDg1IC9VIDk3IC9hIDk5IC9jIDEwMCAvZCAxMDEgL2UgMTAyIC9m"
    + "IDEwMyAvZyAxMDUgL2kgMTA4IC9sIDExMCAvbiAxMTEgL28gMTEyIC9wIDExMyAvcSAxMTQgL3IgMTE1IC9zIDExNiAvdCAxMTcg"
    + "L3UgMTIwIC94IDIyNSAvYWFjdXRlIDIzNyAvaWFjdXRlIDI0MSAvbnRpbGRlIDI0MyAvb2FjdXRlXSA+PiAvRmlyc3RDaGFyIDMy"
    + "IC9MYXN0Q2hhciAyNDMgL1dpZHRocyBbMjc4IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDMzMyAyNzggMCAwIDAgMCAwIDAgMCAw"
    + "IDAgMCAwIDI3OCAwIDAgMCAwIDAgMCA2NjcgNjY3IDY2NyAwIDAgMCA2NjcgMCAwIDAgMCAwIDAgMCAwIDY2NyAwIDAgMCA2Njcg"
    + "NjY3IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCA1NTYgMCA1NTYgNTU2IDU1NiAyNzggNTU2IDAgMjIyIDAgMCAyMjIgMCA1NTYgNTU2"
    + "IDU1NiA1NTYgNTU2IDU1NiAyNzggNTU2IDAgMCA1NTYgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAg"
    + "MCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAw"
    + "IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAg"
    + "MCAwIDAgMCAwIDAgMCAwIDU1NiAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMjc4IDAgMCAwIDU1NiAwIDU1Nl0gL0ZvbnREZXNjcmlw"
    + "dG9yIDE2IDAgUiAvVG9Vbmljb2RlIDE1IDAgUiAvUmVzb3VyY2VzIDw8ID4+ID4+CmVuZG9iagoxOCAwIG9iago8PCAvTGVuZ3Ro"
    + "IDI3NSA+PgpzdHJlYW0KQlQgL0YxIDEyIFRmIDIwIDI3MCBUZCAoVW5hIGztbmVhIGNvbiBh8W8pIFRqIEVUCkJUIC9GMSAxMiBU"
    + "ZiAyMCAyNTAgVGQgKFRleHRvIHF1ZSBzZSBwYXJ0ZTogc2VsZWMtKSBUaiBFVApCVCAvRjEgMTIgVGYgMjAgMjM2IFRkIChjafNu"
    + "IGZpbmFsLikgVGogRVQKQlQgL0YxIDEyIFRmIDIwIDIwMCBUZCAoQ2VsZGEgQSkgVGogRVQKQlQgL0YxIDEyIFRmIDI1MCAyMDAg"
    + "VGQgKENlbGRhIEIpIFRqIEVUCkJUIC9GMSAxMiBUZiAwIDEgLTEgMCAzODAgNDAgVG0gKEdpcmFkbykgVGogRVQKZW5kc3RyZWFt"
    + "CmVuZG9iagoxOSAwIG9iago8PCAvTGVuZ3RoIDQzID4+CnN0cmVhbQpCVCAvRjEgMTggVGYgMzAgNjAgVGQgKFDhZ2luYSBnaXJh"
    + "ZGEpIFRqIEVUCmVuZHN0cmVhbQplbmRvYmoKMjAgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAgUiAvTWVkaWFCb3gg"
    + "WzAgMCA0MDAgMzAwXSAvQ29udGVudHMgMTggMCBSIC9Bbm5vdHMgWzIzIDAgUiAyNCAwIFIgMjUgMCBSIDI2IDAgUiAyNyAwIFIg"
    + "MjggMCBSIDI5IDAgUiAzMCAwIFIgMzEgMCBSIDMyIDAgUiAzMyAwIFIgMzQgMCBSXSAvUmVzb3VyY2VzIDw8IC9Gb250IDw8IC9G"
    + "MSAxNyAwIFIgPj4gPj4gPj4KZW5kb2JqCjIxIDAgb2JqCjw8IC9UeXBlIC9QYWdlIC9QYXJlbnQgMiAwIFIgL01lZGlhQm94IFsw"
    + "IDAgMzAwIDIwMF0gL0Nyb3BCb3ggWzEwIDIwIDI5MCAxODBdIC9Sb3RhdGUgOTAgL0NvbnRlbnRzIDE5IDAgUiAvUmVzb3VyY2Vz"
    + "IDw8IC9Gb250IDw8IC9GMSAxNyAwIFIgPj4gPj4gPj4KZW5kb2JqCjIyIDAgb2JqCjw8IC9UeXBlIC9QYWdlIC9QYXJlbnQgMiAw"
    + "IFIgL01lZGlhQm94IFs1MCA1MCAyNTAgMTUwXSA+PgplbmRvYmoKMjMgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9M"
    + "aW5rIC9SZWN0IFsxOCAxOTYgNjQgMjEwXSAvQm9yZGVyIFswIDAgMF0gL0Rlc3QgWzIxIDAgUiAvWFlaIDE1IDE1MCAwXSA+Pgpl"
    + "bmRvYmoKMjQgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9MaW5rIC9SZWN0IFsyNDggMTk2IDI5NCAyMTBdIC9Cb3Jk"
    + "ZXIgWzAgMCAwXSAvQSA8PCAvUyAvVVJJIC9VUkkgKGh0dHBzOi8vZXhhbXBsZS5jb20vdGNlZT9hPTEpID4+ID4+CmVuZG9iagoy"
    + "NSAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL0xpbmsgL1JlY3QgWzE4IDI2NiAxMTggMjgyXSAvQm9yZGVyIFswIDAg"
    + "MF0gL0EgPDwgL1MgL1VSSSAvVVJJIChtYWlsdG86YWxndWllbkBleGFtcGxlLmNvbSkgPj4gPj4KZW5kb2JqCjI2IDAgb2JqCjw8"
    + "IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvTGluayAvUmVjdCBbMTggMjMyIDcyIDI0Nl0gL0JvcmRlciBbMCAwIDBdIC9BIDw8IC9T"
    + "IC9MYXVuY2ggL0YgKHByb2dyYW1hLmFwcCkgPj4gPj4KZW5kb2JqCjI3IDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAv"
    + "TGluayAvUmVjdCBbMzY2IDM2IDM4NCA4MF0gL0JvcmRlciBbMCAwIDBdIC9BIDw8IC9TIC9Hb1RvIC9EIFsyMiAwIFIgL0ZpdF0g"
    + "Pj4gPj4KZW5kb2JqCjI4IDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvTGluayAvUmVjdCBbMjAwIDEwMCAyMjAgMTIw"
    + "XSAvQm9yZGVyIFswIDAgMF0gL0Rlc3QgL2NhcGl0dWxvID4+CmVuZG9iagoyOSAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5"
    + "cGUgL0xpbmsgL1JlY3QgWzMwMCAxMDAgMzIwIDEyMF0gL0JvcmRlciBbMCAwIDBdICA+PgplbmRvYmoKMzAgMCBvYmoKPDwgL1R5"
    + "cGUgL0Fubm90IC9TdWJ0eXBlIC9MaW5rIC9SZWN0IFszMzAgMTAwIDM1MCAxMjBdIC9Cb3JkZXIgWzAgMCAwXSAvRGVzdCBbMjAg"
    + "MCBSIC9GaXRSIDMwIDEyMCAyNjAgMTIwXSA+PgplbmRvYmoKMzEgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9MaW5r"
    + "IC9SZWN0IFszMzAgMTMwIDM1MCAxNTBdIC9Cb3JkZXIgWzAgMCAwXSAvRGVzdCBbMjAgMCBSIC9GaXRSIDAgMzAwIDQwMCAwXSA+"
    + "PgplbmRvYmoKMzIgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9MaW5rIC9SZWN0IFszMzAgMTYwIDM1MCAxODBdIC9C"
    + "b3JkZXIgWzAgMCAwXSAvQSA8PCAvUyAvR29UbyAvRCBbMjAgMCBSIC9GaXRIIDI1MF0gPj4gPj4KZW5kb2JqCjMzIDAgb2JqCjw8"
    + "IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvTGluayAvUmVjdCBbMzYwIDE2MCAzODAgMTgwXSAvQm9yZGVyIFswIDAgMF0gL0Rlc3Qg"
    + "WzIwIDAgUiAvRml0ViA0MF0gPj4KZW5kb2JqCjM0IDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvTGluayAvUmVjdCBb"
    + "MzMwIDE5MCAzNTAgMjEwXSAvQm9yZGVyIFswIDAgMF0gL0Rlc3QgWzIwIDAgUiAvRml0SCBudWxsXSA+PgplbmRvYmoKMzUgMCBv"
    + "YmoKPDwgL1R5cGUgL091dGxpbmVzIC9GaXJzdCAzNiAwIFIgL0xhc3QgNDEgMCBSIC9Db3VudCA0ID4+CmVuZG9iagozNiAwIG9i"
    + "ago8PCAvVGl0bGUgKFByaW1lcmEgcGFydGUpIC9QYXJlbnQgMzUgMCBSIC9OZXh0IDM5IDAgUiAvRmlyc3QgMzcgMCBSIC9MYXN0"
    + "IDM4IDAgUiAvQ291bnQgMiAvRGVzdCBbMjAgMCBSIC9YWVogMjAgMjgwIDBdID4+CmVuZG9iagozNyAwIG9iago8PCAvVGl0bGUg"
    + "KFVuYSBs7W5lYSkgL1BhcmVudCAzNiAwIFIgL05leHQgMzggMCBSIC9BIDw8IC9TIC9Hb1RvIC9EIFsyMCAwIFIgL1hZWiBudWxs"
    + "IDI3MCBudWxsXSA+PiA+PgplbmRvYmoKMzggMCBvYmoKPDwgL1RpdGxlIDxGRUZGMDA1MDAwRTEwMDY3MDA2OTAwNkUwMDYxMDAy"
    + "MDAwNjcwMDY5MDA3MjAwNjEwMDY0MDA2MT4gL1BhcmVudCAzNiAwIFIgL1ByZXYgMzcgMCBSIC9EZXN0IFsyMSAwIFIgL0ZpdF0g"
    + "Pj4KZW5kb2JqCjM5IDAgb2JqCjw8IC9UaXRsZSAoV2ViKSAvUGFyZW50IDM1IDAgUiAvUHJldiAzNiAwIFIgL05leHQgNDAgMCBS"
    + "IC9BIDw8IC9TIC9VUkkgL1VSSSAoaHR0cHM6Ly9leGFtcGxlLmNvbS9pbmRpY2UpID4+ID4+CmVuZG9iago0MCAwIG9iago8PCAv"
    + "VGl0bGUgKFZhY+1hKSAvUGFyZW50IDM1IDAgUiAvUHJldiAzOSAwIFIgL05leHQgNDEgMCBSIC9EZXN0IFsyMiAwIFIgL1hZWiA2"
    + "MCAxNDAgMF0gPj4KZW5kb2JqCjQxIDAgb2JqCjw8IC9UaXRsZSAoQ2ljbG8pIC9QYXJlbnQgMzUgMCBSIC9QcmV2IDQwIDAgUiAv"
    + "TmV4dCAzNiAwIFIgL0Rlc3QgL2NhcGl0dWxvID4+CmVuZG9iagp4cmVmCjAgNDIKMDAwMDAwMDAwMCA2NTUzNSBmIAowMDAwMDAw"
    + "MDA5IDAwMDAwIG4gCjAwMDAwMDAxMjEgMDAwMDAgbiAKMDAwMDAwMDE5MyAwMDAwMCBuIAowMDAwMDAwMjgyIDAwMDAwIG4gCjAw"
    + "MDAwMDAzNzEgMDAwMDAgbiAKMDAwMDAwMDQ2NiAwMDAwMCBuIAowMDAwMDAwNTU1IDAwMDAwIG4gCjAwMDAwMDA2NDQgMDAwMDAg"
    + "biAKMDAwMDAwMDczMyAwMDAwMCBuIAowMDAwMDAwODIyIDAwMDAwIG4gCjAwMDAwMDA5MTIgMDAwMDAgbiAKMDAwMDAwMTAwMiAw"
    + "MDAwMCBuIAowMDAwMDAxMDkyIDAwMDAwIG4gCjAwMDAwMDExODUgMDAwMDAgbiAKMDAwMDAwMTI1MiAwMDAwMCBuIAowMDAwMDAx"
    + "OTk2IDAwMDAwIG4gCjAwMDAwMDIxNjYgMDAwMDAgbiAKMDAwMDAwMzUwNiAwMDAwMCBuIAowMDAwMDAzODMzIDAwMDAwIG4gCjAw"
    + "MDAwMDM5MjcgMDAwMDAgbiAKMDAwMDAwNDE1MCAwMDAwMCBuIAowMDAwMDA0MzE1IDAwMDAwIG4gCjAwMDAwMDQzODkgMDAwMDAg"
    + "biAKMDAwMDAwNDUwNiAwMDAwMCBuIAowMDAwMDA0NjQ5IDAwMDAwIG4gCjAwMDAwMDQ3ODkgMDAwMDAgbiAKMDAwMDAwNDkxNSAw"
    + "MDAwMCBuIAowMDAwMDA1MDM4IDAwMDAwIG4gCjAwMDAwMDUxNDQgMDAwMDAgbiAKMDAwMDAwNTIzNSAwMDAwMCBuIAowMDAwMDA1"
    + "MzYxIDAwMDAwIG4gCjAwMDAwMDU0ODQgMDAwMDAgbiAKMDAwMDAwNTYxNCAwMDAwMCBuIAowMDAwMDA1NzI4IDAwMDAwIG4gCjAw"
    + "MDAwMDU4NDQgMDAwMDAgbiAKMDAwMDAwNTkxOCAwMDAwMCBuIAowMDAwMDA2MDU2IDAwMDAwIG4gCjAwMDAwMDYxNzQgMDAwMDAg"
    + "biAKMDAwMDAwNjMxMCAwMDAwMCBuIAowMDAwMDA2NDM3IDAwMDAwIG4gCjAwMDAwMDY1NDQgMDAwMDAgbiAKdHJhaWxlcgo8PCAv"
    + "U2l6ZSA0MiAvUm9vdCAxIDAgUiA+PgpzdGFydHhyZWYKNjYzOAolJUVPRgo="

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

/// El índice, de arriba abajo: el último marcador vuelve al primero (un ciclo) y el motor tiene que parar ahí.
let indiceMotor: [EntradaIndice] = [
    ei("Primera parte", 0, dp(1, 20, 280)),
    ei("Una línea", 1, dp(1, nil, 270)),
    ei("Página girada", 1, dp(2, nil, nil)),
    ei("Web", 0, nil),
    ei("Vacía", 0, dp(3, 60, 140)),
    ei("Ciclo", 0, dp(2, 15, 150)),
]

/// Los enlaces de cada página, en orden, y si la Mesa los sigue.
let enlacesMotor: [CasoEnlacesMotor] = [
    CasoEnlacesMotor(pagina: 1, enlaces: [en(rc(18, 196, 46, 14), .pagina(dp(2, 15, 150))), en(rc(248, 196, 46, 14), .uri("https://example.com/tcee?a=1")), en(rc(18, 266, 100, 16), .uri("mailto:alguien@example.com")), en(rc(18, 232, 54, 14), .otra("abrir: programa.app")), en(rc(366, 36, 18, 44), .pagina(dp(3, nil, nil))), en(rc(200, 100, 20, 20), .pagina(dp(2, 15, 150))), en(rc(330, 100, 20, 20), .pagina(dp(1, 30, 120))), en(rc(330, 130, 20, 20), .pagina(dp(1, 0, 300))), en(rc(330, 160, 20, 20), .pagina(dp(1, nil, 250))), en(rc(360, 160, 20, 20), .pagina(dp(1, 40, nil))), en(rc(330, 190, 20, 20), .pagina(dp(1, nil, nil)))], seSiguen: [true, true, false, false, true, true, true, true, true, true, true]),
    CasoEnlacesMotor(pagina: 2, enlaces: [], seSiguen: []),
    CasoEnlacesMotor(pagina: 3, enlaces: [], seSiguen: []),
]

/// tieneTexto(en: desde...hasta).
let tieneTextoMotor: [CasoTieneTexto] = [
    CasoTieneTexto(desde: 1, hasta: 6, tiene: true),
    CasoTieneTexto(desde: 3, hasta: 3, tiene: false),
    CasoTieneTexto(desde: 2, hasta: 2, tiene: true),
]

/// Lo buscado en todo el documento y dónde está (página, primera y última letra, un recuadro por renglón).
let busquedasMotor: [CasoBusqueda] = [
    CasoBusqueda(consulta: "LINEA", hallazgos: [ha(1, 4, 8, [rc(44.684, 267.48, 26.016, 11.4)])]),
    CasoBusqueda(consulta: "selección", hallazgos: [ha(1, 39, 48, [rc(131.42, 247.48, 33.348, 11.16), rc(20, 233.48, 22.68, 11.4)])]),
    CasoBusqueda(consulta: "celda a celda", hallazgos: [ha(1, 58, 70, [rc(20, 197.48, 42.024, 11.16), rc(250, 197.48, 30.684, 11.16)])]),
    CasoBusqueda(consulta: "a", hallazgos: [ha(1, 2, 2, [rc(34.676, 267.48, 6.672, 11.16)]), ha(1, 8, 8, [rc(64.028, 267.48, 6.672, 11.16)]), ha(1, 14, 14, [rc(97.388, 267.48, 6.672, 11.16)]), ha(1, 33, 33, [rc(101.396, 247.48, 6.672, 11.16)]), ha(1, 53, 53, [rc(58.688, 233.48, 6.672, 11.16)]), ha(1, 62, 62, [rc(44.012, 197.48, 6.672, 11.16)]), ha(1, 64, 64, [rc(54.02, 197.48, 8.004, 11.16)]), ha(1, 70, 70, [rc(274.012, 197.48, 6.672, 11.16)]), ha(1, 78, 78, [rc(371.36, 57.34, 11.16, 6.672)]), ha(2, 1, 1, [rc(42.006, 56.22, 10.008, 17.1)]), ha(2, 5, 5, [rc(76.026, 56.22, 10.008, 16.74)]), ha(2, 10, 10, [rc(115.05, 56.22, 10.008, 16.74)]), ha(2, 12, 12, [rc(135.066, 56.22, 10.008, 16.74)])]),
    CasoBusqueda(consulta: "GIRADO", hallazgos: [ha(1, 75, 80, [rc(371.36, 40, 11.16, 37.356)])]),
    CasoBusqueda(consulta: "x", hallazgos: [ha(1, 21, 21, [rc(34.676, 247.48, 6.672, 11.16)])]),
    CasoBusqueda(consulta: "  una   línea  ", hallazgos: [ha(1, 0, 8, [rc(20, 267.48, 50.7, 11.4)])]),
    CasoBusqueda(consulta: "año texto", hallazgos: [ha(1, 14, 23, [rc(97.388, 267.48, 20.016, 11.4), rc(20, 247.48, 31.356, 11.16)])]),
    CasoBusqueda(consulta: "con año", hallazgos: [ha(1, 10, 16, [rc(74.036, 267.48, 43.368, 11.4)])]),
    CasoBusqueda(consulta: "pagina girada", hallazgos: [ha(2, 0, 12, [rc(30, 56.22, 115.074, 17.1)])]),
    CasoBusqueda(consulta: "no está", hallazgos: []),
    CasoBusqueda(consulta: "   ", hallazgos: []),
]
