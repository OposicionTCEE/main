// Pruebas de la lectura del visor propio (0.19, F2; VISOR.md §8 y §9, «Memoria»): el cupo de imágenes (R1) y la disposición de
// las páginas, sin PDFium; con él, las páginas leídas y el reciclado (R2), las páginas abiertas (R5) y la imagen ligera de una
// página, con el PDF de prueba del motor (CasosMotor.swift). Desde la 0.19.1, el encaje en píxeles enteros (I12).

import Foundation
import CoreGraphics

func probarLectura(_ r: inout ResultadoPruebas) {
    probarCupo(&r)
    probarDisposicion(&r)
    probarEncaje(&r)
    probarImagenSinCopia(&r)
    probarAyudasMesaLectura(&r)
    probarReciclado(&r)
}

private func clave(_ doc: Int, _ pagina: Int, _ escala: Int = 2000) -> ClaveImagen {
    return ClaveImagen(doc: doc, pagina: pagina, escala: escala)
}

private func probarCupo(_ r: inout ResultadoPruebas) {
    let cupo = CupoImagenes<Int>(limite: 100)
    let a = clave(1, 1)
    let b = clave(1, 2)
    let c = clave(1, 3)
    let d = clave(2, 1)
    let e = clave(2, 2)

    cupo.poner(a, 10, coste: 40)
    cupo.poner(b, 20, coste: 40)
    r.comprobar(cupo.usado == 80 && cupo.cuenta == 2, "R1: dos imágenes de 40 ocupan 80 (\(cupo.usado), \(cupo.cuenta))")
    r.comprobar(cupo.valor(a) == 10 && cupo.valor(c) == nil, "R1: valor de una clave puesta y de una que no está")

    var fuera = cupo.poner(c, 30, coste: 40)
    r.comprobar(fuera == [a], "R1: al pasarse, sale la que lleva más tiempo sin mostrarse (salió \(fuera))")
    r.comprobar(cupo.usado == 80, "R1: tras hacer sitio, 80 (\(cupo.usado))")

    cupo.usar(b)
    fuera = cupo.poner(d, 40, coste: 40)
    r.comprobar(fuera == [c], "R1: la recién mostrada no sale; sale la siguiente más vieja (salió \(fuera))")

    cupo.proteger([b, d])
    r.comprobar(cupo.cuentaProtegidas == 2, "R1: dos protegidas guardadas (\(cupo.cuentaProtegidas))")
    fuera = cupo.poner(e, 50, coste: 40)
    r.comprobar(fuera.isEmpty && cupo.pasado == 1, "R1: si solo queda lo protegido, no sale nada y se apunta (\(fuera), \(cupo.pasado))")
    r.comprobar(cupo.usado == 120 && cupo.cuenta == 3, "R1: lo protegido puede pasar del cupo (\(cupo.usado))")

    let sueltas = cupo.soltarNoProtegidas()
    r.comprobar(sueltas == 1 && cupo.valor(e) == nil && cupo.usado == 80, "R4: soltar lo no protegido quita solo esa (\(sueltas), \(cupo.usado))")

    cupo.poner(b, 21, coste: 10)
    r.comprobar(cupo.valor(b) == 21 && cupo.usado == 50 && cupo.cuenta == 2, "R1: poner otra vez una clave la sustituye (\(cupo.usado))")

    let otraEscala = clave(1, 2, 1000)
    cupo.poner(otraEscala, 22, coste: 5)
    let deLaPagina = Set(cupo.claves(doc: 1, pagina: 2))
    r.comprobar(deLaPagina == [b, otraEscala], "R1: las claves de una página, de todas las escalas (\(deLaPagina.count))")

    r.comprobar(cupo.quitar(otraEscala) && !cupo.quitar(otraEscala), "R1: quitar dice si estaba")
    let delDoc2 = cupo.soltar(doc: 2)
    r.comprobar(delDoc2 == 1 && cupo.valor(d) == nil && cupo.cuenta == 1, "R1: soltar un documento quita las suyas (\(delDoc2))")
    r.comprobar(cupo.usado == 10, "R1: lo usado cuadra al final (\(cupo.usado))")
    r.comprobar(cupo.cuentaProtegidas == 1, "R1: de las protegidas, solo queda guardada una (\(cupo.cuentaProtegidas))")

    let grande = CupoImagenes<Int>(limite: MesaLectura.limiteCupo)
    r.comprobar(grande.limite == 268_435_456, "R1: el cupo de la Mesa es de 256 MiB")
    r.comprobar(MesaLectura.umbralReciclado == 100, "R2: se recicla a las 100 páginas leídas")
}

private func probarDisposicion(_ r: inout ResultadoPruebas) {
    let d = DisposicionPaginas(tamanos: [CGSize(width: 600, height: 800), CGSize(width: 400, height: 500)])
    r.comprobar(d.paginas == 2, "disposición: dos páginas")
    r.comprobar(d.tamano == CGSize(width: 632, height: 1344), "disposición: tamaño del lienzo \(d.tamano)")
    r.comprobar(d.marco(1) == CGRect(x: 16, y: 16, width: 600, height: 800), "disposición: marco de la página 1 \(d.marco(1))")
    r.comprobar(d.marco(2) == CGRect(x: 116, y: 828, width: 400, height: 500), "disposición: la página 2, centrada debajo \(d.marco(2))")
    r.comprobar(d.marco(0) == .zero && d.marco(3) == .zero, "disposición: marcos de páginas que no existen")

    r.comprobar(d.paginas(en: CGRect(x: 0, y: 0, width: 632, height: 100)) == [1], "disposición: arriba, solo la 1")
    r.comprobar(d.paginas(en: CGRect(x: 0, y: 820, width: 632, height: 20)) == [2], "disposición: en el hueco y la 2, solo la 2")
    r.comprobar(d.paginas(en: CGRect(x: 0, y: 810, width: 632, height: 30)) == [1, 2], "disposición: el final de la 1 y el principio de la 2")
    r.comprobar(d.paginas(en: CGRect(x: 0, y: 1400, width: 632, height: 50)).isEmpty, "disposición: por debajo del lienzo, ninguna")
    r.comprobar(d.paginas(en: CGRect(x: 0, y: 100, width: 0, height: 50)).isEmpty, "disposición: zona vacía, ninguna")
    r.comprobar(d.paginas(en: CGRect(x: 0, y: 900, width: 100, height: 50)).isEmpty, "disposición: a la izquierda de la 2, ninguna")

    r.comprobar(d.actual(en: CGRect(x: 0, y: 700, width: 632, height: 300)) == 2, "disposición: la que más se ve es la 2")
    r.comprobar(d.actual(en: CGRect(x: 0, y: 500, width: 632, height: 400)) == 1, "disposición: la que más se ve es la 1")
    r.comprobar(d.actual(en: CGRect(x: 0, y: 2000, width: 632, height: 10)) == 0, "disposición: fuera del lienzo, ninguna")

    let p1 = d.posicion(arriba: 416)
    r.comprobar(p1.pagina == 1 && abs(p1.fraccion - 0.5) < 1e-9, "disposición: a media página 1 (\(p1))")
    r.comprobar(abs(d.altura(de: p1) - 416) < 1e-9, "disposición: y vuelta (\(d.altura(de: p1)))")
    let p2 = d.posicion(arriba: 828 + 250)
    r.comprobar(p2.pagina == 2 && abs(p2.fraccion - 0.5) < 1e-9, "disposición: a media página 2 (\(p2))")
    let enHueco = d.posicion(arriba: 820)
    r.comprobar(enHueco.pagina == 2 && enHueco.fraccion == 0, "disposición: en el hueco, el principio de la 2 (\(enHueco))")
    let arriba = d.posicion(arriba: 0)
    r.comprobar(arriba.pagina == 1 && arriba.fraccion == 0, "disposición: en el margen de arriba, el principio de la 1 (\(arriba))")

    let vacia = DisposicionPaginas(tamanos: [])
    r.comprobar(vacia.paginas == 0 && vacia.tamano.height == 32, "disposición vacía: sin páginas y 32 de alto")
    r.comprobar(vacia.paginas(en: CGRect(x: 0, y: 0, width: 100, height: 100)).isEmpty, "disposición vacía: ninguna página a la vista")
    let pv = vacia.posicion(arriba: 50)
    r.comprobar(pv.pagina == 1 && pv.fraccion == 0, "disposición vacía: posición (1, 0)")
}

/// Memoria (0.21): la imagen sin copia enseña la memoria que se le da y la suelta cuando nadie la usa ya
private func probarImagenSinCopia(_ r: inout ResultadoPruebas) {
    let bytes: [UInt8] = [10, 20, 30, 255, 40, 50, 60, 255, 70, 80, 90, 255, 100, 110, 120, 255]
    let memoria = UnsafeMutableRawPointer.allocate(byteCount: bytes.count, alignment: 16)
    bytes.withUnsafeBytes { memoria.copyMemory(from: $0.baseAddress!, byteCount: bytes.count) }
    let img = MotorPDFium.imagen(sinCopia: memoria, ancho: 2, alto: 2, fila: 8)
    r.comprobar(img?.width == 2 && img?.height == 2 && img?.shouldInterpolate == true, "0.21: imagen sin copia de 2 × 2")
    let leidos: [UInt8] = img?.dataProvider?.data.map { [UInt8]($0 as Data) } ?? []
    r.comprobar(leidos == bytes, "0.21: la imagen sin copia enseña la misma memoria (\(leidos.prefix(4)))")

    // doce imágenes de 16 MB hechas y soltadas: malloc vuelve a lo de antes, porque la memoria se va con la imagen
    let antes = Medidas.desglose()?.mallocEnUso ?? 0
    for _ in 0..<12 {
        let lado = 2048
        let grande = UnsafeMutableRawPointer.allocate(byteCount: lado * 4 * lado, alignment: 16)
        grande.initializeMemory(as: UInt8.self, repeating: 0xFF, count: lado * 4 * lado)
        let i = MotorPDFium.imagen(sinCopia: grande, ancho: lado, alto: lado, fila: lado * 4)
        if i?.width != lado { break }
    }
    let despues = Medidas.desglose()?.mallocEnUso ?? 0
    r.comprobar(despues - antes < 32,
                "0.21: 12 imágenes sin copia de 16 MB, ya soltadas: malloc en uso \(Int(antes)) → \(Int(despues)) MB")
}

/// Nitidez (0.19.1, I12): Encaje lleva las páginas y lo desplazado a píxeles enteros, sin salirse del documento
private func probarEncaje(_ r: inout ResultadoPruebas) {
    func entero(_ v: CGFloat) -> Bool { abs(v - v.rounded()) < 1e-6 }

    // la página 1 del libro de De Grauwe como se vio en la 0.19: A4, margen 16, zoom 2,29, sin Retina
    let s: CGFloat = 2.29
    let m = CGRect(x: 16, y: 16, width: 595.2, height: 842.1)
    let buena = Encaje.sitio(m, escala: s, imagen: CGSize(width: 1363, height: 1928))
    r.comprobar(buena.exacta, "I12: la imagen de la escala de la pantalla se pinta píxel a píxel")
    r.comprobar(entero(buena.marco.minX * s) && entero(buena.marco.minY * s),
                "I12: la página empieza en un píxel entero (\(buena.marco.minX * s), \(buena.marco.minY * s))")
    r.comprobar(cerca(buena.marco.width * s, 1363, 1e-6) && cerca(buena.marco.height * s, 1928, 1e-6),
                "I12: el sitio mide lo que la imagen (\(buena.marco.width * s) × \(buena.marco.height * s) píxeles)")
    r.comprobar(abs(buena.marco.minX - m.minX) * s <= 0.5 + 1e-9 && abs(buena.marco.minY - m.minY) * s <= 0.5 + 1e-9,
                "I12: la página se mueve medio píxel como mucho")

    let otra = Encaje.sitio(m, escala: s, imagen: CGSize(width: 1000, height: 1415))
    r.comprobar(!otra.exacta, "I12: una imagen de otra escala se estira")
    let bordes = [otra.marco.minX, otra.marco.maxX, otra.marco.minY, otra.marco.maxY]
    r.comprobar(bordes.allSatisfy { entero($0 * s) }, "I12: estirada, los cuatro bordes en píxeles enteros (\(otra.marco))")
    let sinImagen = Encaje.sitio(m, escala: s, imagen: nil)
    r.comprobar(!sinImagen.exacta && sinImagen.marco == otra.marco, "I12: sin imagen, el papel va donde iría la estirada")

    // la holgura: 1,5 píxeles, por los redondeos de la escala en milésimas
    let justo = Encaje.sitio(m, escala: s, imagen: CGSize(width: 595.2 * s + 1.4, height: 842.1 * s - 1.4))
    let pasado = Encaje.sitio(m, escala: s, imagen: CGSize(width: 595.2 * s + 1.6, height: 842.1 * s))
    r.comprobar(justo.exacta && !pasado.exacta, "I12: holgura de 1,5 píxeles")

    // con Retina y zoom 1, medio punto ya es un píxel entero
    let retina = Encaje.sitio(CGRect(x: 16.25, y: 100.5, width: 100, height: 50), escala: 2,
                              imagen: CGSize(width: 200, height: 100))
    r.comprobar(retina.exacta && retina.marco.minX == 16.5 && retina.marco.minY == 100.5,
                "I12: con Retina, al medio punto más cercano (\(retina.marco))")
    let nada = Encaje.sitio(m, escala: 0, imagen: CGSize(width: 1, height: 1))
    r.comprobar(nada.marco == m && !nada.exacta, "I12: con escala 0, la página como está")

    // en los píxeles del contexto, escala 1 (como lo usa el lienzo desde la 0.19.2)
    let px = Encaje.sitio(CGRect(x: 36.64, y: 1928.3, width: 1363, height: 1928), escala: 1,
                          imagen: CGSize(width: 1363, height: 1928))
    r.comprobar(px.exacta && px.marco == CGRect(x: 37, y: 1928, width: 1363, height: 1928),
                "I12: en píxeles del contexto, al píxel entero y del tamaño de la imagen (\(px.marco))")
    let pxEstirada = Encaje.sitio(CGRect(x: 0.4, y: 0.6, width: 99.2, height: 50.1), escala: 1,
                                  imagen: CGSize(width: 50, height: 25))
    r.comprobar(!pxEstirada.exacta && pxEstirada.marco == CGRect(x: 0, y: 1, width: 100, height: 50),
                "I12: en píxeles del contexto, estirada con los bordes al píxel entero (\(pxEstirada.marco))")

    // lo desplazado: al píxel entero más cercano, sin sacar del documento lo que estaba dentro
    r.comprobar(cerca(Encaje.alPixel(10.3, 2), 10.5, 1e-9), "I12: 10,3 puntos con Retina van a 10,5")
    let fin: CGFloat = 1000.6           // lo más abajo que se puede ir (con zoom 1, sin Retina)
    r.comprobar(Encaje.alPixel(1000.6, 1, dentroDe: 0, fin) == 1000, "I12: en el final, hacia dentro (no deja ver fondo)")
    r.comprobar(Encaje.alPixel(1003.7, 1, dentroDe: 0, fin) == 1004, "I12: pasado el final (el rebote), solo se redondea")
    r.comprobar(Encaje.alPixel(0.4, 1, dentroDe: 0.4, fin) == 1, "I12: en el principio, hacia dentro")

    r.comprobar(cerca(Encaje.desvio(36.64), 0.36, 1e-9) && Encaje.desvio(37) == 0 && cerca(Encaje.desvio(-0.25), 0.25, 1e-9),
                "I12: lo que se aparta de un píxel entero")

    // el suavizado lo decide quien pinta la imagen, no la imagen
    let blanco = [UInt8](repeating: 255, count: 16)
    r.comprobar(MotorPDFium.imagen(blanco, ancho: 2, alto: 2, fila: 8)?.shouldInterpolate == true,
                "I12: la imagen deja el suavizado a quien la pinta")
}

private func probarAyudasMesaLectura(_ r: inout ResultadoPruebas) {
    let raiz = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-raiz-\(getpid())")
    try? FileManager.default.createDirectory(at: raiz.appendingPathComponent("x"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: raiz) }

    let absoluta = MesaLectura.fichero(["ruta": "/tmp/algo/libro.pdf"], raiz: raiz)
    r.comprobar(absoluta?.path == "/tmp/algo/libro.pdf", "MesaLectura: ruta absoluta (\(absoluta?.path ?? "nil"))")
    r.comprobar(MesaLectura.fichero(["ruta": "libro.pdf"], raiz: raiz) == nil, "MesaLectura: una ruta relativa no vale")
    r.comprobar(MesaLectura.fichero(["ruta": "/tmp/notas.txt"], raiz: raiz) == nil, "MesaLectura: solo PDF")
    let dentro = MesaLectura.fichero(["datos": "x/tema.pdf"], raiz: raiz)
    r.comprobar(dentro?.lastPathComponent == "tema.pdf", "MesaLectura: {datos} dentro de la carpeta TCEE (\(dentro?.path ?? "nil"))")
    r.comprobar(MesaLectura.fichero(["datos": "../fuera.pdf"], raiz: raiz) == nil, "MesaLectura: {datos} no sale de la carpeta")

    let conPagina = MesaLectura.entrada(EntradaIndice(titulo: "Capítulo", nivel: 1, destino: DestinoPDF(pagina: 4, x: nil, y: nil)))
    r.comprobar(conPagina["titulo"] as? String == "Capítulo" && conPagina["nivel"] as? Int == 1 && conPagina["pagina"] as? Int == 4,
                "MesaLectura: entrada del índice como la de MesaMac")
    let sinPagina = MesaLectura.entrada(EntradaIndice(titulo: "Fuera", nivel: 0, destino: nil))
    r.comprobar(sinPagina["pagina"] == nil, "MesaLectura: entrada sin destino, sin página")

    let conjunto = ConjuntoSeguro<Int>()
    conjunto.poner([1, 2])
    r.comprobar(conjunto.contiene(2) && !conjunto.contiene(3), "ConjuntoSeguro: lo que se pone está")
    conjunto.poner([])
    r.comprobar(!conjunto.contiene(1), "ConjuntoSeguro: poner sustituye")
}

/// Los mismos píxeles en dos imágenes (los bytes de sus mapas)
private func mismosPixeles(_ a: CGImage, _ b: CGImage) -> Bool {
    guard a.width == b.width, a.height == b.height, a.bytesPerRow == b.bytesPerRow,
          let da = a.dataProvider?.data, let db = b.dataProvider?.data else { return false }
    return (da as Data) == (db as Data)
}

private func probarReciclado(_ r: inout ResultadoPruebas) {
    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    guard let datos = Data(base64Encoded: pdfMotorBase64) else {
        r.comprobar(false, "reciclado: el PDF de prueba no se puede leer del base64")
        return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-reciclado-\(getpid()).pdf")
    do {
        try datos.write(to: url)
    } catch {
        r.comprobar(false, "reciclado: no se pudo escribir el PDF de prueba")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }

    let base = motor.esperando { motor.documentosAbiertos }
    guard case .success(let doc) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "reciclado: no abre el PDF de prueba")
        return
    }

    // R2: páginas leídas
    let c0 = motor.esperando { doc.paginasLeidas }
    r.comprobar(c0 == 0, "R2: recién abierto, 0 páginas leídas (\(c0))")
    _ = motor.esperando { doc.tamano(pagina: 3) }
    let c1 = motor.esperando { doc.paginasLeidas }
    r.comprobar(c1 == 0, "R2: el tamaño de una página no la lee (\(c1))")
    let antes = motor.esperando { doc.texto(pagina: 1) }
    _ = motor.esperando { doc.texto(pagina: 1) }
    let c2 = motor.esperando { doc.paginasLeidas }
    r.comprobar(c2 == 1, "R2: leer dos veces la página 1 cuenta una (\(c2))")
    _ = motor.esperando { doc.geometria(pagina: 2) }
    let c3 = motor.esperando { doc.paginasLeidas }
    r.comprobar(c3 == 2, "R2: la geometría de la página 2 también cuenta (\(c3))")
    let noToca = motor.esperando { doc.reciclarSiToca(umbral: 3) }
    r.comprobar(noToca == nil, "R2: con 2 leídas y umbral 3, no recicla")

    let hecho = motor.esperando { doc.reciclarSiToca(umbral: 2) }
    r.comprobar(hecho?.hecho == true, "R2: con 2 leídas y umbral 2, recicla (\(hecho?.motivo ?? "nada"))")
    r.comprobar(hecho?.leidas == 2, "R2: el reciclado dice cuántas llevaba (\(hecho?.leidas ?? -1))")
    let c4 = motor.esperando { doc.paginasLeidas }
    let veces = motor.esperando { doc.reciclados }
    r.comprobar(c4 == 0 && veces == 1, "R2: tras reciclar, la cuenta a 0 y un reciclado (\(c4), \(veces))")
    let abiertosTras = motor.esperando { motor.documentosAbiertos }
    r.comprobar(abiertosTras == base + 1, "R2: reciclar no deja documentos de más (\(abiertosTras) y antes \(base))")
    let despues = motor.esperando { doc.texto(pagina: 1) }
    if case .success(let a) = antes, case .success(let b) = despues {
        r.comprobar(a.letras == b.letras, "R2: tras reciclar, las mismas letras en la página 1")
    } else {
        r.comprobar(false, "R2: no se leyeron las letras antes o después de reciclar")
    }

    // R5: páginas abiertas
    motor.esperando { doc.mantenerAbiertas([1, 3]) }
    let a0 = motor.esperando { doc.paginasAbiertas }
    r.comprobar(a0 == 0, "R5: pedirlas no abre nada hasta usarlas (\(a0))")
    _ = motor.esperando { doc.imagen(pagina: 1, escala: 1) }
    let a1 = motor.esperando { doc.paginasAbiertas }
    r.comprobar(a1 == 1, "R5: la página 1, usada, queda abierta (\(a1))")
    let leidasAntes = motor.esperando { doc.paginasLeidas }
    _ = motor.esperando { doc.imagen(pagina: 1, escala: 1) }
    let leidasDespues = motor.esperando { doc.paginasLeidas }
    r.comprobar(leidasAntes == leidasDespues, "R5: usar otra vez una página abierta no la vuelve a cargar")
    _ = motor.esperando { doc.imagen(pagina: 2, escala: 1) }
    let a2 = motor.esperando { doc.paginasAbiertas }
    r.comprobar(a2 == 1, "R5: la página 2, no pedida, se cierra al acabar (\(a2))")
    motor.esperando { doc.mantenerAbiertas([]) }
    let a3 = motor.esperando { doc.paginasAbiertas }
    r.comprobar(a3 == 0, "R5: sin pedidas, se cierran (\(a3))")

    // la imagen ligera, igual que dibujar
    let ligera = motor.esperando { doc.imagen(pagina: 2, escala: 1.5) }
    let completa = motor.esperando { doc.dibujar(pagina: 2, escala: 1.5, conImagen: true) }
    if case .success(let img) = ligera, case .success(let pd) = completa, let otra = pd.imagen {
        r.comprobar(img.width == pd.ancho && img.height == pd.alto,
                    "imagen ligera: \(img.width)×\(img.height), como dibujar (\(pd.ancho)×\(pd.alto))")
        r.comprobar(mismosPixeles(img, otra), "imagen ligera: los mismos píxeles que dibujar")
    } else {
        r.comprobar(false, "imagen ligera: no se pudo dibujar la página 2")
    }
    if case .failure(let f) = motor.esperando({ doc.imagen(pagina: 9, escala: 1) }) {
        r.comprobar(f == .pagina(9), "imagen ligera: una página que no existe da \(f)")
    } else {
        r.comprobar(false, "imagen ligera: la página 9 tenía que fallar")
    }

    // reciclar con páginas abiertas: las cierra antes
    motor.esperando { doc.mantenerAbiertas([2]) }
    _ = motor.esperando { doc.imagen(pagina: 2, escala: 1) }
    let otra = motor.esperando { doc.reciclarSiToca(umbral: 1) }
    let a4 = motor.esperando { doc.paginasAbiertas }
    r.comprobar(otra?.hecho == true, "R2: recicla otra vez (\(otra?.motivo ?? "nada"))")
    r.comprobar(a4 == 0, "R2: reciclar cierra antes las páginas abiertas (\(a4))")
    motor.esperando { doc.mantenerAbiertas([]) }

    // fichero cambiado: no recicla, lo dice una vez y el documento sigue sirviendo
    _ = motor.esperando { doc.texto(pagina: 1) }
    let futuro = Date().addingTimeInterval(120)
    try? FileManager.default.setAttributes([.modificationDate: futuro], ofItemAtPath: url.path)
    let cambiado = motor.esperando { doc.reciclarSiToca(umbral: 1) }
    r.comprobar(cambiado != nil && cambiado?.hecho == false, "R2: con el fichero cambiado, no recicla (\(cambiado?.motivo ?? "nada"))")
    let otraVez = motor.esperando { doc.reciclarSiToca(umbral: 1) }
    r.comprobar(otraVez == nil, "R2: tras no poder reciclar, no lo vuelve a intentar")
    if case .success = motor.esperando({ doc.texto(pagina: 2) }) {
        r.comprobar(true, "")
    } else {
        r.comprobar(false, "R2: el documento tenía que seguir sirviendo tras no reciclar")
    }

    // cerrar con una página abierta
    motor.esperando { doc.mantenerAbiertas([1]) }
    _ = motor.esperando { doc.imagen(pagina: 1, escala: 1) }
    motor.esperando { doc.cerrar() }
    let alFinal = motor.esperando { motor.documentosAbiertos }
    r.comprobar(alFinal == base, "cerrar con una página abierta deja los documentos como antes (\(alFinal) y antes \(base))")
}
