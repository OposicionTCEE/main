// Generado por scripts/visor/casos_marcas.py: no editar a mano (se rehace con ese script).
// Casos sacados de PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-21.
// 0.48 (F4): el PDF de prueba de las marcas (dos páginas con anotaciones como las de Acrobat, Vista Previa y la Mesa)
// y lo que el motor tiene que dar con él. Los usa app/mac/Pruebas/PruebasMarcas.swift.

import CoreGraphics

private func cj(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> CGRect {
    CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
}
private func li(_ p: Int, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> LineaMarca {
    LineaMarca(pagina: p, caja: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))
}
private func ma(_ id: String, _ clase: String, _ tipo: String, _ lineas: [LineaMarca], _ color: String, _ comentario: String,
                _ texto: String, _ autor: String, _ tamano: Double?, _ oculta: Bool) -> MarcaPDF {
    MarcaPDF(id: id, clase: clase, tipo: tipo, lineas: lineas, color: color, comentario: comentario, texto: texto,
             autor: autor, tamano: tamano, oculta: oculta)
}

let origenCasosMarcas = "PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-21"

let pdfMarcasBase64 = ""
    + "JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUg"
    + "L1BhZ2VzIC9LaWRzIFsxOSAwIFIgMjAgMCBSXSAvQ291bnQgMiA+PgplbmRvYmoKMyAwIG9iago8PCAvTGVuZ3RoIDM5ID4+CnN0"
    + "cmVhbQo1NTYgMCA0MCAwIDUxNiA1MjAgZDEgNDAgMCA0NzYgNTIwIHJlIGYKZW5kc3RyZWFtCmVuZG9iago0IDAgb2JqCjw8IC9M"
    + "ZW5ndGggMzkgPj4Kc3RyZWFtCjU1NiAwIDQwIDAgNTE2IDcyMCBkMSA0MCAwIDQ3NiA3MjAgcmUgZgplbmRzdHJlYW0KZW5kb2Jq"
    + "CjUgMCBvYmoKPDwgL0xlbmd0aCA0NSA+PgpzdHJlYW0KNTU2IDAgNDAgLTIxMCA1MTYgNTIwIGQxIDQwIC0yMTAgNDc2IDczMCBy"
    + "ZSBmCmVuZHN0cmVhbQplbmRvYmoKNiAwIG9iago8PCAvTGVuZ3RoIDM5ID4+CnN0cmVhbQoyMjIgMCA2MCAwIDE2MCA3MjAgZDEg"
    + "NjAgMCAxMDAgNzIwIHJlIGYKZW5kc3RyZWFtCmVuZG9iago3IDAgb2JqCjw8IC9MZW5ndGggMzkgPj4Kc3RyZWFtCjI3OCAwIDIw"
    + "IDAgMjYwIDY4MCBkMSAyMCAwIDI0MCA2ODAgcmUgZgplbmRzdHJlYW0KZW5kb2JqCjggMCBvYmoKPDwgL0xlbmd0aCAzOSA+Pgpz"
    + "dHJlYW0KNjY3IDAgNjAgMCA2MDAgNzIwIGQxIDYwIDAgNTQwIDcyMCByZSBmCmVuZHN0cmVhbQplbmRvYmoKOSAwIG9iago8PCAv"
    + "TGVuZ3RoIDM5ID4+CnN0cmVhbQo1NTYgMCA0MCAwIDUxNiA3NDAgZDEgNDAgMCA0NzYgNzQwIHJlIGYKZW5kc3RyZWFtCmVuZG9i"
    + "agoxMCAwIG9iago8PCAvTGVuZ3RoIDM5ID4+CnN0cmVhbQoyNzggMCA0MCAwIDI0MCA3NDAgZDEgNDAgMCAyMDAgNzQwIHJlIGYK"
    + "ZW5kc3RyZWFtCmVuZG9iagoxMSAwIG9iago8PCAvTGVuZ3RoIDM5ID4+CnN0cmVhbQoyNzggMCA4MCAwIDE4MCAxMDAgZDEgODAg"
    + "MCAxMDAgMTAwIHJlIGYKZW5kc3RyZWFtCmVuZG9iagoxMiAwIG9iago8PCAvTGVuZ3RoIDM5ID4+CnN0cmVhbQoyNzggMCA4MCAw"
    + "IDE4MCA1MjAgZDEgODAgMCAxMDAgNTIwIHJlIGYKZW5kc3RyZWFtCmVuZG9iagoxMyAwIG9iago8PCAvTGVuZ3RoIDQyID4+CnN0"
    + "cmVhbQozMzMgMCA0MCAyMzAgMjkwIDMyMCBkMSA0MCAyMzAgMjUwIDkwIHJlIGYKZW5kc3RyZWFtCmVuZG9iagoxNCAwIG9iago8"
    + "PCAvTGVuZ3RoIDE2ID4+CnN0cmVhbQoyNzggMCAwIDAgMCAwIGQxCmVuZHN0cmVhbQplbmRvYmoKMTUgMCBvYmoKPDwgL0xlbmd0"
    + "aCA2OTIgPj4Kc3RyZWFtCi9DSURJbml0IC9Qcm9jU2V0IGZpbmRyZXNvdXJjZSBiZWdpbiAxMiBkaWN0IGJlZ2luIGJlZ2luY21h"
    + "cCAvQ0lEU3lzdGVtSW5mbyA8PCAvUmVnaXN0cnkgKEFkb2JlKSAvT3JkZXJpbmcgKFVDUykgL1N1cHBsZW1lbnQgMCA+PiBkZWYg"
    + "L0NNYXBOYW1lIC9BZG9iZS1JZGVudGl0eS1VQ1MgZGVmIC9DTWFwVHlwZSAyIGRlZiAxIGJlZ2luY29kZXNwYWNlcmFuZ2UgPDAw"
    + "PiA8RkY+IGVuZGNvZGVzcGFjZXJhbmdlIDMxIGJlZ2luYmZjaGFyCjwyMD4gPDAwMjA+CjwyRD4gPDAwMkQ+CjwyRT4gPDAwMkU+"
    + "CjwzQT4gPDAwM0E+Cjw0MT4gPDAwNDE+Cjw0Mj4gPDAwNDI+Cjw0Mz4gPDAwNDM+Cjw0Nz4gPDAwNDc+Cjw1MD4gPDAwNTA+Cjw1"
    + "ND4gPDAwNTQ+Cjw1NT4gPDAwNTU+Cjw2MT4gPDAwNjE+Cjw2Mz4gPDAwNjM+Cjw2ND4gPDAwNjQ+Cjw2NT4gPDAwNjU+Cjw2Nj4g"
    + "PDAwNjY+Cjw2Nz4gPDAwNjc+Cjw2OT4gPDAwNjk+Cjw2Qz4gPDAwNkM+Cjw2RT4gPDAwNkU+Cjw2Rj4gPDAwNkY+Cjw3MD4gPDAw"
    + "NzA+Cjw3MT4gPDAwNzE+Cjw3Mj4gPDAwNzI+Cjw3Mz4gPDAwNzM+Cjw3ND4gPDAwNzQ+Cjw3NT4gPDAwNzU+CjxFMT4gPDAwRTE+"
    + "CjxFRD4gPDAwRUQ+CjxGMT4gPDAwRjE+CjxGMz4gPDAwRjM+CmVuZGJmY2hhciBlbmRjbWFwIENNYXBOYW1lIGN1cnJlbnRkaWN0"
    + "IC9DTWFwIGRlZmluZXJlc291cmNlIHBvcCBlbmQgZW5kCmVuZHN0cmVhbQplbmRvYmoKMTYgMCBvYmoKPDwgL1R5cGUgL0ZvbnQg"
    + "L1N1YnR5cGUgL1R5cGUzIC9Gb250QkJveCBbMCAtMjUwIDEwMDAgODAwXSAvRm9udE1hdHJpeCBbMC4wMDEgMCAwIDAuMDAxIDAg"
    + "MF0gL0NoYXJQcm9jcyA8PCAvc3BhY2UgMTQgMCBSIC9oeXBoZW4gMTMgMCBSIC9wZXJpb2QgMTEgMCBSIC9jb2xvbiAxMiAwIFIg"
    + "L0EgOCAwIFIgL0IgOCAwIFIgL0MgOCAwIFIgL0cgOCAwIFIgL1AgOCAwIFIgL1QgOCAwIFIgL1UgOCAwIFIgL2EgMyAwIFIgL2Mg"
    + "MyAwIFIgL2QgNCAwIFIgL2UgMyAwIFIgL2YgNyAwIFIgL2cgNSAwIFIgL2kgNiAwIFIgL2wgNiAwIFIgL24gMyAwIFIgL28gMyAw"
    + "IFIgL3AgNSAwIFIgL3EgNSAwIFIgL3IgMyAwIFIgL3MgMyAwIFIgL3QgNyAwIFIgL3UgMyAwIFIgL3ggMyAwIFIgL2FhY3V0ZSA5"
    + "IDAgUiAvaWFjdXRlIDEwIDAgUiAvbnRpbGRlIDkgMCBSIC9vYWN1dGUgOSAwIFIgPj4gL0VuY29kaW5nIDw8IC9UeXBlIC9FbmNv"
    + "ZGluZyAvRGlmZmVyZW5jZXMgWzMyIC9zcGFjZSA0NSAvaHlwaGVuIDQ2IC9wZXJpb2QgNTggL2NvbG9uIDY1IC9BIDY2IC9CIDY3"
    + "IC9DIDcxIC9HIDgwIC9QIDg0IC9UIDg1IC9VIDk3IC9hIDk5IC9jIDEwMCAvZCAxMDEgL2UgMTAyIC9mIDEwMyAvZyAxMDUgL2kg"
    + "MTA4IC9sIDExMCAvbiAxMTEgL28gMTEyIC9wIDExMyAvcSAxMTQgL3IgMTE1IC9zIDExNiAvdCAxMTcgL3UgMTIwIC94IDIyNSAv"
    + "YWFjdXRlIDIzNyAvaWFjdXRlIDI0MSAvbnRpbGRlIDI0MyAvb2FjdXRlXSA+PiAvRmlyc3RDaGFyIDMyIC9MYXN0Q2hhciAyNDMg"
    + "L1dpZHRocyBbMjc4IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDMzMyAyNzggMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDI3OCAwIDAg"
    + "MCAwIDAgMCA2NjcgNjY3IDY2NyAwIDAgMCA2NjcgMCAwIDAgMCAwIDAgMCAwIDY2NyAwIDAgMCA2NjcgNjY3IDAgMCAwIDAgMCAw"
    + "IDAgMCAwIDAgMCA1NTYgMCA1NTYgNTU2IDU1NiAyNzggNTU2IDAgMjIyIDAgMCAyMjIgMCA1NTYgNTU2IDU1NiA1NTYgNTU2IDU1"
    + "NiAyNzggNTU2IDAgMCA1NTYgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAw"
    + "IDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAg"
    + "MCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMCAw"
    + "IDU1NiAwIDAgMCAwIDAgMCAwIDAgMCAwIDAgMjc4IDAgMCAwIDU1NiAwIDU1Nl0gL1RvVW5pY29kZSAxNSAwIFIgL1Jlc291cmNl"
    + "cyA8PCA+PiA+PgplbmRvYmoKMTcgMCBvYmoKPDwgL0xlbmd0aCAyNDIgPj4Kc3RyZWFtCkJUIC9GMSAxMiBUZiAyMCAxNTAgVGQg"
    + "KFVuYSBsaW5lYSByZXNhbHRhZGEpIFRqIEVUCkJUIC9GMSAxMiBUZiAyMCAxMzAgVGQgKG90cmEgbGluZWEgcmVzYWx0YWRhKSBU"
    + "aiBFVApCVCAvRjEgMTIgVGYgMjAgMTAwIFRkICh1bmEgbGluZWEgZGUgcmFzZ28pIFRqIEVUCkJUIC9GMSAxMiBUZiAyMCA3MCBU"
    + "ZCAodW5hIGxpbmVhIGNvcnRhZGEpIFRqIEVUCkJUIC9GMSAxMiBUZiAxNjAgMTI1IFRkICh1biByZWNhZG8pIFRqIEVUCmVuZHN0"
    + "cmVhbQplbmRvYmoKMTggMCBvYmoKPDwgL0xlbmd0aCA1MiA+PgpzdHJlYW0KQlQgL0YxIDEyIFRmIDIwIDE1MCBUZCAoc2VndW5k"
    + "YSBsaW5lYSBjb3J0YWRhKSBUaiBFVAplbmRzdHJlYW0KZW5kb2JqCjE5IDAgb2JqCjw8IC9UeXBlIC9QYWdlIC9QYXJlbnQgMiAw"
    + "IFIgL01lZGlhQm94IFswIDAgMzAwIDIwMF0gL0NvbnRlbnRzIDE3IDAgUiAvQW5ub3RzIFsyMiAwIFIgMjMgMCBSIDI0IDAgUiAy"
    + "NSAwIFIgMjYgMCBSIDI3IDAgUiAyOCAwIFIgMjkgMCBSIDMwIDAgUiAzMSAwIFIgMzIgMCBSXSAvUmVzb3VyY2VzIDw8IC9Gb250"
    + "IDw8IC9GMSAxNiAwIFIgPj4gPj4gPj4KZW5kb2JqCjIwIDAgb2JqCjw8IC9UeXBlIC9QYWdlIC9QYXJlbnQgMiAwIFIgL01lZGlh"
    + "Qm94IFswIDAgMzAwIDIwMF0gL0NvbnRlbnRzIDE4IDAgUiAvQW5ub3RzIFszMyAwIFJdIC9SZXNvdXJjZXMgPDwgL0ZvbnQgPDwg"
    + "L0YxIDE2IDAgUiA+PiA+PiA+PgplbmRvYmoKMjEgMCBvYmoKPDwgL0xlbmd0aCA2NSAvVHlwZSAvWE9iamVjdCAvU3VidHlwZSAv"
    + "Rm9ybSAvQkJveCBbMTggMTI2IDE0Mi4wNzIgMTYxXSAvUmVzb3VyY2VzIDw8IC9FeHRHU3RhdGUgPDwgL0cwIDw8IC9CTSAvTXVs"
    + "dGlwbHkgL0NBIDAuNCAvY2EgMC40ID4+ID4+ID4+ID4+CnN0cmVhbQovRzAgZ3MgMSAwLjc1NyAwIHJnIDE4IDE0NiAxMjIuMDY4"
    + "IDE1IHJlIGYgMTggMTI2IDEyNC4wNzIgMTUgcmUgZgplbmRzdHJlYW0KZW5kb2JqCjIyIDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAv"
    + "U3VidHlwZSAvSGlnaGxpZ2h0IC9OTSAodGNlZS0xKSAvUmVjdCBbMTggMTI2IDE0Mi4wNzIgMTYxXSAvUXVhZFBvaW50cyBbMTgg"
    + "MTYxIDE0MC4wNjggMTYxIDE4IDE0NiAxNDAuMDY4IDE0NiAxOCAxNDEgMTQyLjA3MiAxNDEgMTggMTI2IDE0Mi4wNzIgMTI2XSAv"
    + "QyBbMSAwLjc1NyAwXSAvQ0EgMC40IC9Db250ZW50cyAoVW4gY29tZW50YXJpbykgL1QgKEFuYSkgL0FQIDw8IC9OIDIxIDAgUiA+"
    + "PiA+PgplbmRvYmoKMjMgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9VbmRlcmxpbmUgL1JlY3QgWzE4IDk2IDEzNi4w"
    + "NzIgMTExXSAvUXVhZFBvaW50cyBbMTggMTExIDEzNi4wNzIgMTExIDE4IDk2IDEzNi4wNzIgOTZdIC9DIFswLjg1OSAwLjIwNCAw"
    + "LjE0NV0gPj4KZW5kb2JqCjI0IDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvU3RyaWtlT3V0IC9OTSAodGNlZS0zKSAv"
    + "UmVjdCBbMTggNjYgMTI5LjQgODFdIC9RdWFkUG9pbnRzIFsxOCA4MSAxMjkuNCA4MSAxOCA2NiAxMjkuNCA2Nl0gL0MgWzAuOTcz"
    + "IDAuMzkyIDAuMzkyXSA+PgplbmRvYmoKMjUgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9IaWdobGlnaHQgL05NICht"
    + "ZW5zYWplLTEpIC9SZWN0IFsxNTggMTIxIDI1Ni43MTIgMTM2XSAvUXVhZFBvaW50cyBbMTU4IDEzNiAyNTYuNzEyIDEzNiAxNTgg"
    + "MTIxIDI1Ni43MTIgMTIxXSAvQyBbMSAwLjc1NyAwXSAvQ29udGVudHMgKE1lbnNhamUgcGFyYSB1biBhZ2VudGUgWzMuQS40M106"
    + "IG1pcmEgZXN0bykgPj4KZW5kb2JqCjI2IDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvSGlnaGxpZ2h0IC9OTSAob2N1"
    + "bHRhKSAvRiAyIC9SZWN0IFsyMDAgOTIgMjg1IDExMl0gL1F1YWRQb2ludHMgWzIwMCAxMTIgMjg1IDExMiAyMDAgOTIgMjg1IDky"
    + "XSAvQyBbMCAwLjggMC40XSA+PgplbmRvYmoKMjcgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9IaWdobGlnaHQgL05N"
    + "IChzb2xhcGFkbykgL1JlY3QgWzIwIDE0LjggOTAgNjMuMl0gL1F1YWRQb2ludHMgWzIwIDYzLjIgOTAgNjMuMiAyMCA0MC44IDkw"
    + "IDQwLjggMjAgNTAuMiA5MCA1MC4yIDIwIDI3LjggOTAgMjcuOCAyMCAzNy4yIDkwIDM3LjIgMjAgMTQuOCA5MCAxNC44XSAvQyBb"
    + "MSAwLjc1NyAwXSA+PgplbmRvYmoKMjggMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9GcmVlVGV4dCAvUmVjdCBbMjAw"
    + "IDE2MCAyOTAgMTkwXSAvREEgKC9IZWx2IDExIFRmIDAuMTEgMC4xMSAwLjEyIHJnKSAvQ29udGVudHMgKEhvbGEsIGNhamEpID4+"
    + "CmVuZG9iagoyOSAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL1RleHQgL1JlY3QgWzI3MCAxMCAyOTAgMzBdIC9OYW1l"
    + "IC9Db21tZW50IC9Db250ZW50cyAoVW5hIG5vdGEpIC9DIFsxIDEgMF0gPj4KZW5kb2JqCjMwIDAgb2JqCjw8IC9UeXBlIC9Bbm5v"
    + "dCAvU3VidHlwZSAvSW5rIC9SZWN0IFsyMDAgMjAgMjUwIDYwXSAvSW5rTGlzdCBbWzIwMCAyMCAyNTAgNjBdXSAvQyBbMCAwIDFd"
    + "IC9CUyA8PCAvVyAyID4+ID4+CmVuZG9iagozMSAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL1BvcHVwIC9SZWN0IFsx"
    + "MDAgMTAgMTgwIDUwXSAvUGFyZW50IDIyIDAgUiA+PgplbmRvYmoKMzIgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9M"
    + "aW5rIC9SZWN0IFswIDAgMTAgMTBdIC9Cb3JkZXIgWzAgMCAwXSAvRGVzdCBbMjAgMCBSIC9GaXRdID4+CmVuZG9iagozMyAwIG9i"
    + "ago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL1N0cmlrZU91dCAvTk0gKHRjZWUtMykgL1JlY3QgWzE4IDE0NiAxNTYuMDg4IDE2"
    + "MV0gL1F1YWRQb2ludHMgWzE4IDE2MSAxNTYuMDg4IDE2MSAxOCAxNDYgMTU2LjA4OCAxNDZdIC9DIFswLjk3MyAwLjM5MiAwLjM5"
    + "Ml0gPj4KZW5kb2JqCnhyZWYKMCAzNAowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDAwMDkgMDAwMDAgbiAKMDAwMDAwMDA1OCAw"
    + "MDAwMCBuIAowMDAwMDAwMTIzIDAwMDAwIG4gCjAwMDAwMDAyMTIgMDAwMDAgbiAKMDAwMDAwMDMwMSAwMDAwMCBuIAowMDAwMDAw"
    + "Mzk2IDAwMDAwIG4gCjAwMDAwMDA0ODUgMDAwMDAgbiAKMDAwMDAwMDU3NCAwMDAwMCBuIAowMDAwMDAwNjYzIDAwMDAwIG4gCjAw"
    + "MDAwMDA3NTIgMDAwMDAgbiAKMDAwMDAwMDg0MiAwMDAwMCBuIAowMDAwMDAwOTMyIDAwMDAwIG4gCjAwMDAwMDEwMjIgMDAwMDAg"
    + "biAKMDAwMDAwMTExNSAwMDAwMCBuIAowMDAwMDAxMTgyIDAwMDAwIG4gCjAwMDAwMDE5MjYgMDAwMDAgbiAKMDAwMDAwMzI0MyAw"
    + "MDAwMCBuIAowMDAwMDAzNTM3IDAwMDAwIG4gCjAwMDAwMDM2NDAgMDAwMDAgbiAKMDAwMDAwMzg1NiAwMDAwMCBuIAowMDAwMDA0"
    + "MDAyIDAwMDAwIG4gCjAwMDAwMDQyNDkgMDAwMDAgbiAKMDAwMDAwNDUxMiAwMDAwMCBuIAowMDAwMDA0NjY2IDAwMDAwIG4gCjAw"
    + "MDAwMDQ4MjQgMDAwMDAgbiAKMDAwMDAwNTA0NyAwMDAwMCBuIAowMDAwMDA1MjAyIDAwMDAwIG4gCjAwMDAwMDU0MjEgMDAwMDAg"
    + "biAKMDAwMDAwNTU1OCAwMDAwMCBuIAowMDAwMDA1Njc3IDAwMDAwIG4gCjAwMDAwMDU4MDEgMDAwMDAgbiAKMDAwMDAwNTg4OSAw"
    + "MDAwMCBuIAowMDAwMDA1OTkzIDAwMDAwIG4gCnRyYWlsZXIKPDwgL1NpemUgMzQgL1Jvb3QgMSAwIFIgPj4Kc3RhcnR4cmVmCjYx"
    + "NjMKJSVFT0YK"

/// MotorPDFium.leerMarcas de las dos páginas, ya juntas (Marcas.juntar): el color, el de su programa
let marcasDocumentoPrueba: [MarcaPDF] = [
    ma("tcee-1", "Highlight", "resaltado", [li(1, 18, 146, 140.068, 161), li(1, 18, 126, 142.072, 141)], "#FFC100",
       "Un comentario", "Una linea resaltada otra linea resaltada", "Ana", nil, false),
    ma("p1-Underline-18.0,96.0,136.1,111.0", "Underline", "subrayado", [li(1, 18, 96, 136.072, 111)], "#DB3424",
       "", "una linea de rasgo", "", nil, false),
    ma("tcee-3", "StrikeOut", "tachado", [li(1, 18, 66, 129.4, 81), li(2, 18, 146, 156.088, 161)], "#F86363",
       "", "una linea cortada segunda linea cortada", "", nil, false),
    ma("mensaje-1", "Highlight", "resaltado", [li(1, 158, 121, 256.712, 136)], "#FFC100",
       "Mensaje para un agente [3.A.43]: mira esto", "un recado", "", nil, false),
    ma("oculta", "Highlight", "resaltado", [li(1, 200, 92, 285, 112)], "#00CC66",
       "", "", "", nil, true),
    ma("solapado", "Highlight", "resaltado", [li(1, 20, 45.5, 90, 63.2), li(1, 20, 32.5, 90, 45.5), li(1, 20, 14.8, 90, 32.5)], "#FFC100",
       "", "", "", nil, false),
    ma("p1-FreeText-200.0,160.0,290.0,190.0", "FreeText", "texto", [li(1, 200, 160, 290, 190)], "#1C1C1F",
       "", "Hola, caja", "", 11, false),
    ma("p1-Text-270.0,10.0,290.0,30.0", "Text", "nota", [li(1, 270, 10, 290, 30)], "#FFFF00",
       "Una nota", "", "", nil, false),
    ma("p1-Ink-200.0,20.0,250.0,60.0", "Ink", "otra", [li(1, 200, 20, 250, 60)], "#0000FF",
       "", "", "", nil, false),
]

/// DocumentoPDFium.marcas(pagina: 1): el color de los resaltados, subrayados y tachados, ya el de la Mesa
let marcasPagina1Prueba: [MarcaPDF] = [
    ma("tcee-1", "Highlight", "resaltado", [li(1, 18, 146, 140.068, 161), li(1, 18, 126, 142.072, 141)], "#F2C94C",
       "Un comentario", "Una linea resaltada otra linea resaltada", "Ana", nil, false),
    ma("p1-Underline-18.0,96.0,136.1,111.0", "Underline", "subrayado", [li(1, 18, 96, 136.072, 111)], "#E03131",
       "", "una linea de rasgo", "", nil, false),
    ma("tcee-3", "StrikeOut", "tachado", [li(1, 18, 66, 129.4, 81)], "#E03131",
       "", "una linea cortada", "", nil, false),
    ma("mensaje-1", "Highlight", "resaltado", [li(1, 158, 121, 256.712, 136)], "#D6336C",
       "Mensaje para un agente [3.A.43]: mira esto", "un recado", "", nil, false),
    ma("oculta", "Highlight", "resaltado", [li(1, 200, 92, 285, 112)], "#00CC66",
       "", "", "", nil, true),
    ma("solapado", "Highlight", "resaltado", [li(1, 20, 45.5, 90, 63.2), li(1, 20, 32.5, 90, 45.5), li(1, 20, 14.8, 90, 32.5)], "#F2C94C",
       "", "", "", nil, false),
    ma("p1-FreeText-200.0,160.0,290.0,190.0", "FreeText", "texto", [li(1, 200, 160, 290, 190)], "#1C1C1F",
       "", "Hola, caja", "", 11, false),
    ma("p1-Text-270.0,10.0,290.0,30.0", "Text", "nota", [li(1, 270, 10, 290, 30)], "#F2C94C",
       "Una nota", "", "", nil, false),
    ma("p1-Ink-200.0,20.0,250.0,60.0", "Ink", "otra", [li(1, 200, 20, 250, 60)], "#0000FF",
       "", "", "", nil, false),
]

/// La geometría de las páginas con marcas: caja efectiva y giro
let geometriasMarcasPrueba: [Int: GeometriaPagina] = [
    1: GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 300, height: 200), giro: 0),
    2: GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 300, height: 200), giro: 0),
]

/// 0.48.1: casos de Marcas.franjas (entrada y lo esperado, de la regla de casos_marcas.py), en el espacio del PDF
let casosFranjas: [([CGRect], [CGRect])] = [
    ([cj(20, 40.8, 90, 63.2), cj(20, 27.8, 90, 50.2), cj(20, 14.8, 90, 37.2)],
     [cj(20, 45.5, 90, 63.2), cj(20, 32.5, 90, 45.5), cj(20, 14.8, 90, 32.5)]),
    ([cj(118.4, 227.2, 156.3, 249.6), cj(182.2, 227.2, 261.8, 249.6), cj(118.4, 203.1, 501.2, 225.6), cj(118.8, 189.9, 501.2, 212.6), cj(120.6, 177.1, 501.2, 199.5), cj(120.6, 164.1, 500.9, 186.6), cj(120.2, 151.1, 499.1, 173.5), cj(118.8, 138, 499.6, 160.4), cj(120.6, 125, 182.2, 147.4)],
     [cj(118.4, 227.2, 156.3, 249.6), cj(182.2, 227.2, 261.8, 249.6), cj(118.4, 207.85, 501.2, 225.6), cj(118.8, 194.7, 501.2, 207.85), cj(120.6, 181.85, 501.2, 194.7), cj(120.6, 168.8, 500.9, 181.85), cj(120.2, 155.75, 499.1, 168.8), cj(118.8, 142.7, 499.6, 155.75), cj(120.6, 125, 182.2, 142.7)]),
    ([cj(56.7, 188.6, 259.7, 204.4), cj(56.7, 173.6, 382.9, 189.4), cj(56.7, 158.6, 327.6, 174.4), cj(56.7, 143.6, 405.7, 159.4)],
     [cj(56.7, 189, 259.7, 204.4), cj(56.7, 174, 382.9, 189), cj(56.7, 159, 327.6, 174), cj(56.7, 143.6, 405.7, 159)]),
    ([cj(10, 100, 50, 112), cj(45, 99, 75, 113), cj(75, 100, 95, 112), cj(100, 100, 110, 112)],
     [cj(10, 99, 95, 113), cj(100, 99, 110, 113)]),
    ([cj(10, 100, 60, 122), cj(100, 115, 150, 137)],
     [cj(100, 115, 150, 137), cj(10, 100, 60, 122)]),
    ([cj(10, 85, 60, 95), cj(10, 100, 60, 110)],
     [cj(10, 100, 60, 110), cj(10, 85, 60, 95)]),
    ([cj(10, 100, 60, 114), cj(20, 102, 30, 112)],
     [cj(10, 100, 60, 114)]),
    ([cj(10, 100, 60, 122), cj(50, 113, 120, 135)],
     [cj(50, 117.5, 120, 135), cj(10, 100, 60, 117.5)]),
    ([],
     []),
    ([cj(0, 0, 10, 0)],
     []),
]

/// Las marcas de la página 1 que toma AnotacionesPDFium.homogeneizar (desde la 0.48.1, los resaltados, para pintarlos la Mesa)
let homogeneizadasPagina1Prueba = 6

/// La página 1 dibujada a escala 2 con el dibujo de la Mesa (los resaltados, pintados por ella): (qué es, x, y, r, g, b) en píxeles desde arriba a la izquierda
let escalaPixelesMarcas = 2.0
let pixelesMarcasPrueba: [(String, Int, Int, Int, Int, Int)] = [
    ("resaltado", 268, 88, 249, 231, 174),
    ("mensaje", 493, 140, 237, 163, 189),
    ("oculta", 480, 200, 255, 255, 255),
    ("solapado", 120, 306, 249, 231, 174),
    ("subrayado", 80, 205, 224, 49, 49),
    ("tachado", 80, 252, 224, 49, 49),
    ("trazo", 450, 320, 0, 0, 255),
    ("nota", 560, 347, 242, 201, 76),
    ("nota, su renglón", 560, 352, 145, 121, 46),
    ("cuadro de texto", 400, 20, 28, 28, 31),
]

/// 0.49: un diario para la página 1: el resaltado de Acrobat, ahora verde; el mensaje y el trazo a mano, borrados; un tachado nuevo; el comentario de la nota; desde la 0.51, el cuadro de texto, movido, y la nota, escondida
let diarioMarcasPrueba: DiarioMarcas = {
    var d = DiarioMarcas()
    d.poner("tcee-1", .dibujo(
    ma("tcee-1", "Highlight", "resaltado", [li(1, 18, 146, 140.068, 161), li(1, 18, 126, 142.072, 141)], "#6FCF97",
       "Un comentario", "Una linea resaltada otra linea resaltada", "Ana", nil, false)))
    d.poner("mensaje-1", .borrada)
    d.poner("p1-Ink-200.0,20.0,250.0,60.0", .borrada)
    d.poner("nuevo-1", .dibujo(
    ma("nuevo-1", "StrikeOut", "tachado", [li(1, 100, 15, 180, 35)], "#E03131",
       "", "", "", nil, false)))
    d.poner("p1-Text-270.0,10.0,290.0,30.0", .comentario("Ahora otra"))
    d.poner("p1-FreeText-200.0,160.0,290.0,190.0", .dibujo(
    ma("p1-FreeText-200.0,160.0,290.0,190.0", "FreeText", "texto", [li(1, 20, 165, 110, 185)], "#1C1C1F",
       "", "Hola, caja", "", 11, false)))
    d.ocultar("p1-Text-270.0,10.0,290.0,30.0", true)
    return d
}()

/// 0.49: la página 1 dibujada otra vez a escala 2, con ese diario
let pixelesDiarioPrueba: [(String, Int, Int, Int, Int, Int)] = [
    ("resaltado, ahora verde", 268, 88, 190, 233, 208),
    ("mensaje, borrado", 493, 140, 255, 255, 255),
    ("trazo, borrado", 450, 320, 255, 255, 255),
    ("tachado nuevo", 280, 349, 224, 49, 49),
    ("subrayado, como estaba", 80, 205, 224, 49, 49),
    ("cuadro de texto, movido: su sitio de antes", 400, 20, 255, 255, 255),
    ("nota, escondida", 560, 347, 255, 255, 255),
]
