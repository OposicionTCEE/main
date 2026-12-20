// Generado por scripts/visor/casos_marcas.py: no editar a mano (se rehace con ese script).
// Casos sacados de PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-20.
// 0.48 (F4): el PDF de prueba de las marcas (dos páginas con anotaciones como las de Acrobat, Vista Previa y la Mesa)
// y lo que el motor tiene que dar con él. Los usa app/mac/Pruebas/PruebasMarcas.swift.

import CoreGraphics

private func li(_ p: Int, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> LineaMarca {
    LineaMarca(pagina: p, caja: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))
}
private func ma(_ id: String, _ clase: String, _ tipo: String, _ lineas: [LineaMarca], _ color: String, _ comentario: String,
                _ texto: String, _ autor: String, _ tamano: Double?, _ oculta: Bool) -> MarcaPDF {
    MarcaPDF(id: id, clase: clase, tipo: tipo, lineas: lineas, color: color, comentario: comentario, texto: texto,
             autor: autor, tamano: tamano, oculta: oculta)
}

let origenCasosMarcas = "PDFium 160.0.8193.0, pypdfium2 5.15.2, 2026-12-20"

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
    + "NSAwIFIgMjYgMCBSIDI3IDAgUiAyOCAwIFIgMjkgMCBSIDMwIDAgUiAzMSAwIFJdIC9SZXNvdXJjZXMgPDwgL0ZvbnQgPDwgL0Yx"
    + "IDE2IDAgUiA+PiA+PiA+PgplbmRvYmoKMjAgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAgUiAvTWVkaWFCb3ggWzAg"
    + "MCAzMDAgMjAwXSAvQ29udGVudHMgMTggMCBSIC9Bbm5vdHMgWzMyIDAgUl0gL1Jlc291cmNlcyA8PCAvRm9udCA8PCAvRjEgMTYg"
    + "MCBSID4+ID4+ID4+CmVuZG9iagoyMSAwIG9iago8PCAvTGVuZ3RoIDY1IC9UeXBlIC9YT2JqZWN0IC9TdWJ0eXBlIC9Gb3JtIC9C"
    + "Qm94IFsxOCAxMjYgMTQyLjA3MiAxNjFdIC9SZXNvdXJjZXMgPDwgL0V4dEdTdGF0ZSA8PCAvRzAgPDwgL0JNIC9NdWx0aXBseSAv"
    + "Q0EgMC40IC9jYSAwLjQgPj4gPj4gPj4gPj4Kc3RyZWFtCi9HMCBncyAxIDAuNzU3IDAgcmcgMTggMTQ2IDEyMi4wNjggMTUgcmUg"
    + "ZiAxOCAxMjYgMTI0LjA3MiAxNSByZSBmCmVuZHN0cmVhbQplbmRvYmoKMjIgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBl"
    + "IC9IaWdobGlnaHQgL05NICh0Y2VlLTEpIC9SZWN0IFsxOCAxMjYgMTQyLjA3MiAxNjFdIC9RdWFkUG9pbnRzIFsxOCAxNjEgMTQw"
    + "LjA2OCAxNjEgMTggMTQ2IDE0MC4wNjggMTQ2IDE4IDE0MSAxNDIuMDcyIDE0MSAxOCAxMjYgMTQyLjA3MiAxMjZdIC9DIFsxIDAu"
    + "NzU3IDBdIC9DQSAwLjQgL0NvbnRlbnRzIChVbiBjb21lbnRhcmlvKSAvVCAoQW5hKSAvQVAgPDwgL04gMjEgMCBSID4+ID4+CmVu"
    + "ZG9iagoyMyAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL1VuZGVybGluZSAvUmVjdCBbMTggOTYgMTM2LjA3MiAxMTFd"
    + "IC9RdWFkUG9pbnRzIFsxOCAxMTEgMTM2LjA3MiAxMTEgMTggOTYgMTM2LjA3MiA5Nl0gL0MgWzAuODU5IDAuMjA0IDAuMTQ1XSA+"
    + "PgplbmRvYmoKMjQgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9TdHJpa2VPdXQgL05NICh0Y2VlLTMpIC9SZWN0IFsx"
    + "OCA2NiAxMjkuNCA4MV0gL1F1YWRQb2ludHMgWzE4IDgxIDEyOS40IDgxIDE4IDY2IDEyOS40IDY2XSAvQyBbMC45NzMgMC4zOTIg"
    + "MC4zOTJdID4+CmVuZG9iagoyNSAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL0hpZ2hsaWdodCAvTk0gKG1lbnNhamUt"
    + "MSkgL1JlY3QgWzE1OCAxMjEgMjU2LjcxMiAxMzZdIC9RdWFkUG9pbnRzIFsxNTggMTM2IDI1Ni43MTIgMTM2IDE1OCAxMjEgMjU2"
    + "LjcxMiAxMjFdIC9DIFsxIDAuNzU3IDBdIC9Db250ZW50cyAoTWVuc2FqZSBwYXJhIHVuIGFnZW50ZSBbMy5BLjQzXTogbWlyYSBl"
    + "c3RvKSA+PgplbmRvYmoKMjYgMCBvYmoKPDwgL1R5cGUgL0Fubm90IC9TdWJ0eXBlIC9IaWdobGlnaHQgL05NIChvY3VsdGEpIC9G"
    + "IDIgL1JlY3QgWzIwMCA5MiAyODUgMTEyXSAvUXVhZFBvaW50cyBbMjAwIDExMiAyODUgMTEyIDIwMCA5MiAyODUgOTJdIC9DIFsw"
    + "IDAuOCAwLjRdID4+CmVuZG9iagoyNyAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL0ZyZWVUZXh0IC9SZWN0IFsyMDAg"
    + "MTYwIDI5MCAxOTBdIC9EQSAoL0hlbHYgMTEgVGYgMC4xMSAwLjExIDAuMTIgcmcpIC9Db250ZW50cyAoSG9sYSwgY2FqYSkgPj4K"
    + "ZW5kb2JqCjI4IDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvVGV4dCAvUmVjdCBbMjcwIDEwIDI5MCAzMF0gL05hbWUg"
    + "L0NvbW1lbnQgL0NvbnRlbnRzIChVbmEgbm90YSkgL0MgWzEgMSAwXSA+PgplbmRvYmoKMjkgMCBvYmoKPDwgL1R5cGUgL0Fubm90"
    + "IC9TdWJ0eXBlIC9JbmsgL1JlY3QgWzIwMCAyMCAyNTAgNjBdIC9JbmtMaXN0IFtbMjAwIDIwIDI1MCA2MF1dIC9DIFswIDAgMV0g"
    + "L0JTIDw8IC9XIDIgPj4gPj4KZW5kb2JqCjMwIDAgb2JqCjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvUG9wdXAgL1JlY3QgWzEw"
    + "MCAxMCAxODAgNTBdIC9QYXJlbnQgMjIgMCBSID4+CmVuZG9iagozMSAwIG9iago8PCAvVHlwZSAvQW5ub3QgL1N1YnR5cGUgL0xp"
    + "bmsgL1JlY3QgWzAgMCAxMCAxMF0gL0JvcmRlciBbMCAwIDBdIC9EZXN0IFsyMCAwIFIgL0ZpdF0gPj4KZW5kb2JqCjMyIDAgb2Jq"
    + "Cjw8IC9UeXBlIC9Bbm5vdCAvU3VidHlwZSAvU3RyaWtlT3V0IC9OTSAodGNlZS0zKSAvUmVjdCBbMTggMTQ2IDE1Ni4wODggMTYx"
    + "XSAvUXVhZFBvaW50cyBbMTggMTYxIDE1Ni4wODggMTYxIDE4IDE0NiAxNTYuMDg4IDE0Nl0gL0MgWzAuOTczIDAuMzkyIDAuMzky"
    + "XSA+PgplbmRvYmoKeHJlZgowIDMzCjAwMDAwMDAwMDAgNjU1MzUgZiAKMDAwMDAwMDAwOSAwMDAwMCBuIAowMDAwMDAwMDU4IDAw"
    + "MDAwIG4gCjAwMDAwMDAxMjMgMDAwMDAgbiAKMDAwMDAwMDIxMiAwMDAwMCBuIAowMDAwMDAwMzAxIDAwMDAwIG4gCjAwMDAwMDAz"
    + "OTYgMDAwMDAgbiAKMDAwMDAwMDQ4NSAwMDAwMCBuIAowMDAwMDAwNTc0IDAwMDAwIG4gCjAwMDAwMDA2NjMgMDAwMDAgbiAKMDAw"
    + "MDAwMDc1MiAwMDAwMCBuIAowMDAwMDAwODQyIDAwMDAwIG4gCjAwMDAwMDA5MzIgMDAwMDAgbiAKMDAwMDAwMTAyMiAwMDAwMCBu"
    + "IAowMDAwMDAxMTE1IDAwMDAwIG4gCjAwMDAwMDExODIgMDAwMDAgbiAKMDAwMDAwMTkyNiAwMDAwMCBuIAowMDAwMDAzMjQzIDAw"
    + "MDAwIG4gCjAwMDAwMDM1MzcgMDAwMDAgbiAKMDAwMDAwMzY0MCAwMDAwMCBuIAowMDAwMDAzODQ5IDAwMDAwIG4gCjAwMDAwMDM5"
    + "OTUgMDAwMDAgbiAKMDAwMDAwNDI0MiAwMDAwMCBuIAowMDAwMDA0NTA1IDAwMDAwIG4gCjAwMDAwMDQ2NTkgMDAwMDAgbiAKMDAw"
    + "MDAwNDgxNyAwMDAwMCBuIAowMDAwMDA1MDQwIDAwMDAwIG4gCjAwMDAwMDUxOTUgMDAwMDAgbiAKMDAwMDAwNTMzMiAwMDAwMCBu"
    + "IAowMDAwMDA1NDUxIDAwMDAwIG4gCjAwMDAwMDU1NzUgMDAwMDAgbiAKMDAwMDAwNTY2MyAwMDAwMCBuIAowMDAwMDA1NzY3IDAw"
    + "MDAwIG4gCnRyYWlsZXIKPDwgL1NpemUgMzMgL1Jvb3QgMSAwIFIgPj4Kc3RhcnR4cmVmCjU5MzcKJSVFT0YK"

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
    ma("oculta", "Highlight", "resaltado", [li(1, 200, 92, 285, 112)], "#6FCF97",
       "", "", "", nil, true),
    ma("p1-FreeText-200.0,160.0,290.0,190.0", "FreeText", "texto", [li(1, 200, 160, 290, 190)], "#1C1C1F",
       "", "Hola, caja", "", 11, false),
    ma("p1-Text-270.0,10.0,290.0,30.0", "Text", "nota", [li(1, 270, 10, 290, 30)], "#FFFF00",
       "Una nota", "", "", nil, false),
    ma("p1-Ink-200.0,20.0,250.0,60.0", "Ink", "otra", [li(1, 200, 20, 250, 60)], "#0000FF",
       "", "", "", nil, false),
]

/// La geometría de las páginas con marcas: caja efectiva y giro
let geometriasMarcasPrueba: [Int: GeometriaPagina] = [
    1: GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 300, height: 200), giro: 0),
    2: GeometriaPagina(caja: CGRect(x: 0, y: 0, width: 300, height: 200), giro: 0),
]

/// Las marcas de la página 1 que cambia AnotacionesPDFium.homogeneizar
let homogeneizadasPagina1Prueba = 5

/// La página 1 dibujada a escala 2 con el dibujo de la Mesa: (qué es, x, y, r, g, b) en píxeles desde arriba a la izquierda
let escalaPixelesMarcas = 2.0
let pixelesMarcasPrueba: [(String, Int, Int, Int, Int, Int)] = [
    ("resaltado", 268, 88, 249, 230, 174),
    ("mensaje", 493, 140, 236, 163, 188),
    ("oculta", 480, 200, 255, 255, 255),
]
