// Pruebas de la lectura del visor propio (0.19, F2; VISOR.md §8 y §9, «Memoria»): el cupo de imágenes (R1) y la disposición de
// las páginas, sin PDFium; con él, las páginas leídas y el reciclado (R2), las páginas abiertas (R5) y la imagen ligera de una
// página, con el PDF de prueba del motor (CasosMotor.swift). Desde la 0.19.1, el encaje en píxeles enteros (I12). Desde la
// 0.22, R3: las cuentas de las pestañas que no están a la vista y sus fotos, sin PDFium; con él, cerrar y volver a abrir.
// Desde la 0.24, la memoria de las imágenes de página: fuera de malloc y de vuelta al sistema en cuanto se sueltan.
// Desde la 0.27, los trozos del zoom alto: la cuadrícula, sin PDFium; con él, que un trozo es la misma parte de la página.
// Desde la 0.28, las miniaturas: dónde va cada una, qué se pide para ellas y qué ya no tira R1 (la versión pequeña); desde
// la 0.28.1, dónde queda en medio la de la página que se lee; desde la 0.28.2, lo justo para ver entera la pulsada.
// Desde la 0.29, las ayudas de la búsqueda: el primer hallazgo desde una página, pasar al siguiente y páginas sin letras.
// Desde la 0.30, qué se pide al motor con una buena ya en camino (solo una pequeña) y la cola que guarda lo que se salta.
// Desde la 0.31, la línea del registro que dice si la app arrancó con MallocSpaceEfficient=1.
// Desde la 0.32, el orden de la preparación, los libros en disco (huella, pequeñas, texto y recorte, en una carpeta temporal)
// y las pequeñas del disco en la línea de la racha (las dos de las letras más negras se fueron con ellas en la 0.33).
// Desde la 0.33, la carpeta vieja de las pequeñas negras se borra sola, y las vueltas largas del hilo principal (VigiaVueltas:
// las cuentas con un reloj de prueba, sin el bucle de verdad) y sus líneas del registro. Desde la 0.34, el suavizado con
// que se pinta cada página (ninguno, bajo al encoger, alto al agrandar). Desde la 0.35, el trozo de la imagen que cae en lo
// que se pinta (R1 con lo retenido, de la 0.35, se quitó en la 0.36 con su prueba). Desde la 0.36, la prueba fija del visor:
// su plan, las cuentas de cada instante, lo medido por fases y sus líneas (sin panel ni PDFium); desde la 0.36.1, calentar
// antes de medir y la pantalla de la prueba; desde la 0.36.2, el panel que cabe en la pantalla y la imagen que mejor cabe en
// una página (`mejorQueCabe`). Desde la 0.37, el lienzo por capas: la zona con vistas de página y su subclase (lo de AppKit se
// ve en el Mac, con la prueba fija). Desde la 0.38, las vueltas de más de un fotograma (VigiaVueltas.lentas) y su paso a la
// prueba fija. Desde la 0.43.2, las IOSurface de las imágenes del motor (sin PDFium: la superficie, la imagen sobre ella, su
// apunte, lo que se da a la capa y que todo se suelta con la imagen; con él, la página y un trozo dibujados en una).

import Foundation
import CoreGraphics
import IOSurface

func probarLectura(_ r: inout ResultadoPruebas) {
    probarCupo(&r)
    probarDisposicion(&r)
    probarEncaje(&r)
    probarImagenSinCopia(&r)
    probarSuperficies(&r)       // 0.43.2
    probarAyudasMesaLectura(&r)
    probarVaciado(&r)
    probarAncho(&r)
    probarFoto(&r)
    probarReciclado(&r)
    probarReabrir(&r)
    probarTrozos(&r)
    probarTrozosMotor(&r)
    probarMiniaturas(&r)
    probarBuscarLectura(&r)
    probarDespacho(&r)
    probarLineaMalloc(&r)
    probarLibrosEnDisco(&r)
    probarVueltas(&r)
    probarSuavizado(&r)
    probarRecorte(&r)
    probarPruebaFija(&r)
    probarImagenQueCabe(&r)
    probarLienzoCapas(&r)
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

/// Memoria (0.21): la imagen sin copia enseña la memoria que se le da y la suelta cuando nadie la usa ya. Desde la 0.24, esa
/// memoria es de `MemoriaPagina`: no pasa por malloc y, al soltar la imagen, vuelve al sistema en el acto.
private func probarImagenSinCopia(_ r: inout ResultadoPruebas) {
    // 0.22.1: la cuenta de imágenes vivas sube con la imagen y baja al soltarla (hasta tres intentos, por si en medio otro
    // hilo soltara una imagen de antes y movería la cuenta)
    var cuentaExacta = false
    for _ in 0..<3 where !cuentaExacta {
        let vivasAntes = ImagenesVivas.ahora()
        var vivasDurante = vivasAntes
        guard let memoriaPrueba = MemoriaPagina.reservar(64) else { break }
        memoriaPrueba.initializeMemory(as: UInt8.self, repeating: 0xFF, count: 64)
        if let imagenPrueba = MotorPDFium.imagen(sinCopia: memoriaPrueba, ancho: 4, alto: 4, fila: 16) {
            withExtendedLifetime(imagenPrueba) { vivasDurante = ImagenesVivas.ahora() }
        }
        let vivasDespues = ImagenesVivas.ahora()
        cuentaExacta = vivasDurante.cuantas == vivasAntes.cuantas + 1 && vivasDurante.bytes == vivasAntes.bytes + 64
            && vivasDespues.cuantas == vivasAntes.cuantas && vivasDespues.bytes == vivasAntes.bytes
    }
    r.comprobar(cuentaExacta, "0.22.1: una imagen sin copia cuenta como viva mientras existe y deja de contar al soltarla")

    let bytes: [UInt8] = [10, 20, 30, 255, 40, 50, 60, 255, 70, 80, 90, 255, 100, 110, 120, 255]
    var img: CGImage? = nil
    if let memoria = MemoriaPagina.reservar(bytes.count) {
        bytes.withUnsafeBytes { memoria.copyMemory(from: $0.baseAddress!, byteCount: bytes.count) }
        img = MotorPDFium.imagen(sinCopia: memoria, ancho: 2, alto: 2, fila: 8)
    }
    r.comprobar(img?.width == 2 && img?.height == 2 && img?.shouldInterpolate == true, "0.21: imagen sin copia de 2 × 2")
    let leidos: [UInt8] = img?.dataProvider?.data.map { [UInt8]($0 as Data) } ?? []
    r.comprobar(leidos == bytes, "0.21: la imagen sin copia enseña la misma memoria (\(leidos.prefix(4)))")
    img = nil

    // 0.24: con una imagen de 64 MB escrita, la huella sube y malloc no; al soltarla, la huella baja en ese mismo momento
    // (hasta tres intentos, por si en medio otro hilo moviera la huella)
    let ladoGrande = 4096                           // 4096 × 4096 × 4 bytes = 64 MB
    let bytesGrande = ladoGrande * 4 * ladoGrande
    var sube = 0.0, enMalloc = 0.0, baja = 0.0
    var devuelta = false
    for _ in 0..<3 where !devuelta {
        guard let sinImagen = Medidas.desglose() else { break }
        var durante: Medidas.Desglose? = nil
        autoreleasepool {
            guard let memoria = MemoriaPagina.reservar(bytesGrande) else { return }
            memoria.initializeMemory(as: UInt8.self, repeating: 0xFF, count: bytesGrande)   // escrita: así cuenta en la huella
            if let imagen = MotorPDFium.imagen(sinCopia: memoria, ancho: ladoGrande, alto: ladoGrande, fila: ladoGrande * 4) {
                withExtendedLifetime(imagen) { durante = Medidas.desglose() }
            }
        }
        guard let d = durante, let trasSoltar = Medidas.desglose() else { break }
        sube = d.huella - sinImagen.huella
        enMalloc = d.mallocEnUso - sinImagen.mallocEnUso
        baja = d.huella - trasSoltar.huella
        devuelta = sube >= 48 && enMalloc < 8 && baja >= 48
    }
    r.comprobar(sube >= 48, "0.24: una imagen de página de 64 MB, escrita, sube la huella (\(Int(sube)) MB)")
    r.comprobar(enMalloc < 8, "0.24: su memoria no pasa por malloc (malloc en uso, \(Int(enMalloc)) MB más)")
    r.comprobar(baja >= 48, "0.24: al soltar la imagen, la huella baja en el acto (\(Int(baja)) MB)")

    // doce imágenes de 16 MB hechas y soltadas: malloc vuelve a lo de antes, porque la memoria se va con la imagen (0.21), y
    // la huella también, porque vuelve al sistema y no se queda apartada (0.24)
    let antes = Medidas.desglose()
    for _ in 0..<12 {
        let lado = 2048
        guard let grande = MemoriaPagina.reservar(lado * 4 * lado) else { break }
        grande.initializeMemory(as: UInt8.self, repeating: 0xFF, count: lado * 4 * lado)
        let i = MotorPDFium.imagen(sinCopia: grande, ancho: lado, alto: lado, fila: lado * 4)
        if i?.width != lado { break }
    }
    let despues = Medidas.desglose()
    let mallocAntes = antes?.mallocEnUso ?? 0
    let mallocDespues = despues?.mallocEnUso ?? 0
    r.comprobar(mallocDespues - mallocAntes < 32,
                "0.21: 12 imágenes sin copia de 16 MB, ya soltadas: malloc en uso \(Int(mallocAntes)) → \(Int(mallocDespues)) MB")
    let huellaAntes = antes?.huella ?? 0
    let huellaDespues = despues?.huella ?? 0
    r.comprobar(antes != nil && despues != nil && huellaDespues - huellaAntes < 32,
                "0.24: y la huella no se queda con ellas: \(Int(huellaAntes)) → \(Int(huellaDespues)) MB")
}

/// 0.43.2: las IOSurface de las imágenes del motor, sin PDFium: una superficie nueva (BGRA, filas alineadas, color marcado),
/// una imagen sobre ella con sus píxeles, apuntada en Superficies y contada entre las vivas, lo que se da a la capa y, al
/// soltar la imagen, fuera del apunte y de la cuenta (hasta tres intentos, por si otro hilo soltara algo en medio)
private func probarSuperficies(_ r: inout ResultadoPruebas) {
    guard let s = SuperficiePagina.crear(ancho: 37, alto: 5) else {
        r.comprobar(false, "0.43.2: el sistema no da una IOSurface de 37 × 5")
        return
    }
    let fila = IOSurfaceGetBytesPerRow(s)
    let alineacion = max(1, IOSurfaceGetPropertyAlignment(kIOSurfaceBytesPerRow))
    r.comprobar(IOSurfaceGetWidth(s) == 37 && IOSurfaceGetHeight(s) == 5 && fila >= 37 * 4 && fila % alineacion == 0
                && IOSurfaceGetPixelFormat(s) == SuperficiePagina.formato
                && IOSurfaceCopyValue(s, SuperficiePagina.claveColor) != nil,
                "0.43.2: una IOSurface de 37 × 5, BGRA, con las filas alineadas (\(fila) bytes) y su color marcado")
    var pixeles: [UInt8] = []
    var bien = false
    var contada = false
    var aLaCapa = false
    var suelta = false
    for _ in 0..<3 where !suelta {
        let supAntes = Superficies.ahora()
        let vivasAntes = ImagenesVivas.ahora()
        autoreleasepool {
            guard let nueva = SuperficiePagina.crear(ancho: 37, alto: 5) else { return }
            let filaNueva = IOSurfaceGetBytesPerRow(nueva)
            // un píxel de color arriba a la izquierda (BGRA: azul 0x11, verde 0x22, rojo 0x33) y el resto, blanco
            IOSurfaceLock(nueva, [], nil)
            let base = IOSurfaceGetBaseAddress(nueva)
            base.initializeMemory(as: UInt8.self, repeating: 0xFF, count: filaNueva * 5)
            base.storeBytes(of: 0x11, toByteOffset: 0, as: UInt8.self)
            base.storeBytes(of: 0x22, toByteOffset: 1, as: UInt8.self)
            base.storeBytes(of: 0x33, toByteOffset: 2, as: UInt8.self)
            IOSurfaceUnlock(nueva, [], nil)
            guard let img = MotorPDFium.imagen(superficie: nueva, ancho: 37, alto: 5) else { return }
            let datos: Data? = img.dataProvider?.data.map { $0 as Data }
            pixeles = datos.map { Array($0.prefix(4)) } ?? []
            bien = img.width == 37 && img.height == 5 && img.bytesPerRow == filaNueva && pixeles == [0x11, 0x22, 0x33, 0xFF]
            contada = Superficies.de(img) === nueva && Superficies.ahora().cuantas == supAntes.cuantas + 1
                && ImagenesVivas.ahora().bytes == vivasAntes.bytes + IOSurfaceGetAllocSize(nueva)
            let normal = MotorPDFium.imagen([UInt8](repeating: 0xFF, count: 16), ancho: 2, alto: 2, fila: 8)
            aLaCapa = mismoObjeto(VistaPagina.contenido(para: img), nueva)
                && normal.map { mismoObjeto(VistaPagina.contenido(para: $0), $0) } == true
                && normal.map { Superficies.de($0) == nil } == true && VistaPagina.contenido(para: nil) == nil
        }
        suelta = Superficies.ahora().cuantas == supAntes.cuantas && ImagenesVivas.ahora().bytes == vivasAntes.bytes
    }
    r.comprobar(bien, "0.43.2: la imagen sobre la IOSurface, con sus píxeles (\(pixeles))")
    r.comprobar(contada, "0.43.2: la imagen, apuntada con su superficie y contada entre las vivas")
    r.comprobar(aLaCapa, "0.43.2: a la capa, la superficie; sin superficie, la imagen")
    r.comprobar(suelta, "0.43.2: soltada la imagen, su superficie deja de estar apuntada y de contar")
}

/// 0.43.2: si lo que se da a una capa es justo ese objeto (la superficie o la imagen)
private func mismoObjeto(_ a: Any?, _ b: AnyObject) -> Bool {
    guard let a = a else { return false }
    return (a as AnyObject) === b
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

    // 0.25: la línea de una racha del visor propio, como la del visor de Apple más el pintado, el zoom y el pellizco
    var s = SesionDesplazamiento(ms: 1000, pagina: 3)
    s.anotar(ms: 1016, pagina: 3)
    s.anotar(ms: 1090, pagina: 4)
    let atascos = "atascos (> 16.7 ms): 1, parado 20.0 ms, peor retraso 20.0 ms"
    let racha = MesaLectura.lineaRacha(doc: 2, s, atascos: atascos, pintado: [4, 2, 6], enBlanco: 7, pequenas: 3, buenas: 2,
                                       trozos: 4, zoom: 1.25, pellizco: true)
    r.comprobar(racha == "medida desplazar doc=2 (visor propio): 0.1 s, 3 cambios, peor hueco 74.0 ms, tirones (> 50 ms): 1, "
                + "páginas 3→4; atascos (> 16.7 ms): 1, parado 20.0 ms, peor retraso 20.0 ms; "
                + "pintar el lienzo n=3, p50 4.0 ms, p95 5.8 ms, peor 6.0 ms; páginas pintadas en blanco 7; "
                + "imágenes llegadas: pequeñas 3, buenas 2, trozos 4; zoom 1.25; con pellizco",
                "0.25: línea de una racha: «\(racha)»")
    let sola = MesaLectura.lineaRacha(doc: 1, SesionDesplazamiento(ms: 5000, pagina: 1), atascos: VigiaAtascos().resumen,
                                      pintado: [], enBlanco: 0, pequenas: 0, buenas: 0, trozos: 0, zoom: 1, pellizco: false)
    r.comprobar(sola == "medida desplazar doc=1 (visor propio): 0.0 s, 1 cambios, peor hueco 0.0 ms, tirones (> 50 ms): 0, "
                + "páginas 1→1; atascos (> 16.7 ms): 0, parado 0.0 ms, peor retraso 0.0 ms; pintar el lienzo n=0; "
                + "páginas pintadas en blanco 0; imágenes llegadas: pequeñas 0, buenas 0, trozos 0; zoom 1.00",
                "0.25: línea de una racha de un solo cambio, sin pintar: «\(sola)»")

    // 0.26: la versión pequeña (400 px en el lado mayor), el orden de lo que se pide y la cola que salta lo que sobra
    r.comprobar(MesaLectura.escalaPequena(lado: 842) == 475 && MesaLectura.escalaPequena(lado: 400) == 1000
                && MesaLectura.escalaPequena(lado: 0) == 400_000,
                "0.26: escala de la versión pequeña de una página de 842 pt: \(MesaLectura.escalaPequena(lado: 842))")
    let conBuena: Set<Int> = [6]            // la 6 ya tiene la imagen buena
    let conAlgo: Set<Int> = [6, 7]          // la 7 tiene la de otra escala (se estira mientras llega la buena)
    let orden = MesaLectura.ordenDibujos(
        visibles: [5, 6], alrededor: [4, 7, 8],
        buena: { ClaveImagen(doc: 1, pagina: $0, escala: 2800) },
        pequena: { p, _ in p == 4 ? nil : ClaveImagen(doc: 1, pagina: p, escala: 475) },
        falta: { k in !(k.escala == 2800 && conBuena.contains(k.pagina)) },
        sinNada: { !conAlgo.contains($0) })
    let ordenTexto = orden.map { String($0.pagina) + "/" + String($0.escala) }
    r.comprobar(ordenTexto == ["5/475", "8/475", "5/2800", "4/2800", "7/2800", "8/2800"],
                "0.26: primero las pequeñas de las páginas sin nada, luego las buenas, las visibles antes: \(ordenTexto)")
    // 0.27: de las de lejos, solo la pequeña (y antes que las buenas); los trozos de las visibles, tras sus buenas
    let trozoA = ClaveImagen(doc: 1, pagina: 5, escala: 9000, trozo: 1)
    let trozoB = ClaveImagen(doc: 1, pagina: 5, escala: 9000, trozo: 2)
    let ordenLejos = MesaLectura.ordenDibujos(
        visibles: [5], alrededor: [6], lejos: [9, 10], trozos: [trozoA, trozoB],
        buena: { ClaveImagen(doc: 1, pagina: $0, escala: 2800) },
        pequena: { p, _ in ClaveImagen(doc: 1, pagina: p, escala: 475) },
        falta: { k in k != trozoB && k.pagina != 10 },      // el trozo 2 ya está; la 10 ya tiene la buena
        sinNada: { $0 != 6 })                                // la 6 tiene otra imagen
    let ordenLejosTexto = ordenLejos.map { String($0.pagina) + "/" + String($0.escala) + "/" + String($0.trozo) }
    r.comprobar(ordenLejosTexto == ["5/475/0", "9/475/0", "5/2800/0", "5/9000/1", "6/2800/0"],
                "0.27: las pequeñas de lejos antes que las buenas, y los trozos tras las buenas visibles: \(ordenLejosTexto)")
    var colaPrueba = ColaDibujos()
    let k1 = ClaveImagen(doc: 1, pagina: 1, escala: 475)
    let k2 = ClaveImagen(doc: 1, pagina: 2, escala: 475)
    let k3 = ClaveImagen(doc: 2, pagina: 1, escala: 475)
    colaPrueba.poner([k1, k2, k3])
    let primera = colaPrueba.siguiente(sobra: { $0 == k1 })        // la 1 ya está: sobra
    let segunda = colaPrueba.siguiente(sobra: { $0.doc != 1 })     // la última es de otra pestaña: sobra
    r.comprobar(primera == k2 && segunda == nil && colaPrueba.pendientes.isEmpty,
                "0.26: la cola salta lo que sobra: \(String(describing: primera)), \(String(describing: segunda))")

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

/// R3 (0.22): las cuentas de las pestañas que no están a la vista, con un reloj de mentira (en segundos), y dónde se queda
/// la posición al reabrir
private func probarVaciado(_ r: inout ResultadoPruebas) {
    r.comprobar(VaciadoPestanas.esperaProduccion == 120, "R3: en producción, 120 s sin estar a la vista")
    r.comprobar(MesaLectura.esperaVaciar == 5, "R3: en las versiones de prueba, 5 s (en F5 vuelve a 120: VISOR.md §1)")

    let v = VaciadoPestanas(espera: 5)
    r.comprobar(v.siguiente(ahora: 0) == nil && v.tocaVaciar(ahora: 1000).isEmpty, "R3: sin pestañas contando, nada que vaciar")
    v.dejaDeVerse(1, ahora: 10)
    v.dejaDeVerse(1, ahora: 12)
    let falta11 = v.siguiente(ahora: 11) ?? -1
    r.comprobar(falta11 == 4, "R3: la cuenta empieza al dejar de verse y no vuelve a empezar (faltan \(falta11) s)")
    r.comprobar(v.tocaVaciar(ahora: 14.9).isEmpty, "R3: antes de la espera, nada")
    v.dejaDeVerse(2, ahora: 13)
    let a15 = v.tocaVaciar(ahora: 15)
    r.comprobar(a15 == [1], "R3: a los 5 s justos, la 1 (\(a15))")
    r.comprobar(!v.cuenta(1) && v.cuenta(2), "R3: la vaciada deja de contar y la otra sigue")
    let falta15 = v.siguiente(ahora: 15) ?? -1
    r.comprobar(falta15 == 3, "R3: a la 2 le faltan 3 s (\(falta15))")
    v.vuelve(2)
    r.comprobar(v.tocaVaciar(ahora: 100).isEmpty && v.siguiente(ahora: 100) == nil, "R3: si vuelve antes, no se vacía")
    v.dejaDeVerse(4, ahora: 2)
    v.dejaDeVerse(3, ahora: 0)
    let a7 = v.tocaVaciar(ahora: 7)
    r.comprobar(a7 == [3, 4], "R3: varias a la vez, en orden (\(a7))")
    v.dejaDeVerse(5, ahora: 0)
    let falta9 = v.siguiente(ahora: 9) ?? -1
    r.comprobar(falta9 == 0, "R3: pasada la hora, no falta nada (\(falta9))")
    v.olvidarTodo()
    r.comprobar(v.siguiente(ahora: 9) == nil && !v.cuenta(5), "R3: al reiniciar la Mesa, ninguna cuenta")

    let misma = MesaLectura.posicionReabierta((pagina: 3, fraccion: 0.25), paginas: 5)
    r.comprobar(misma.pagina == 3 && misma.fraccion == 0.25, "R3: al reabrir, la misma página y el mismo punto")
    let ultima = MesaLectura.posicionReabierta((pagina: 7, fraccion: 0.25), paginas: 5)
    r.comprobar(ultima.pagina == 5 && ultima.fraccion == 0, "R3: si ya no tiene esa página, el principio de la última")
    let sinPaginas = MesaLectura.posicionReabierta((pagina: 2, fraccion: 0.5), paginas: 0)
    r.comprobar(sinPaginas.pagina == 1 && sinPaginas.fraccion == 0, "R3: sin páginas, la 1")
}

/// 0.23.1: la posición a lo ancho de cada pestaña: el centro que se veía vuelve a quedar en medio
private func probarAncho(_ r: inout ResultadoPruebas) {
    let x = VistaLectura.origenX(centro: 500, ancho: 300, actual: 0)
    r.comprobar(x == 350, "0.23.1: con el centro guardado en 500 y 300 de ancho, lo que se ve empieza en 350 (\(x))")
    let igual = VistaLectura.origenX(centro: nil, ancho: 300, actual: 42)
    r.comprobar(igual == 42, "0.23.1: sin centro guardado, se queda donde está (\(igual))")
}

/// Una imagen de un solo color, como las del motor (BGRA de 32 bits en orden pequeño, opaca)
private func imagenLisa(ancho: Int, alto: Int) -> CGImage? {
    var bytes = [UInt8](repeating: 255, count: ancho * alto * 4)
    for i in stride(from: 0, to: bytes.count, by: 4) {
        bytes[i] = 40           // azul
        bytes[i + 1] = 80       // verde
        bytes[i + 2] = 200      // rojo
    }
    return MotorPDFium.imagen(bytes, ancho: ancho, alto: alto, fila: ancho * 4)
}

/// Los cuatro bytes del primer píxel de una imagen
private func primerPixel(_ img: CGImage) -> [UInt8] {
    guard let cf = img.dataProvider?.data else { return [] }
    let datos = cf as Data
    guard datos.count >= 4 else { return [] }
    return [UInt8](datos.prefix(4))
}

/// R3 (0.22): la foto de una pestaña cabe en lo que le toca, conserva la forma y los colores, y no agranda
private func probarFoto(_ r: inout ResultadoPruebas) {
    guard let grande = imagenLisa(ancho: 1000, alto: 1400) else {
        r.comprobar(false, "R3: no se pudo hacer la imagen de prueba de la foto")
        return
    }
    let foto = FotoPestana.reducir(grande, bytes: FotoPestana.maximo)
    let bytes = foto.map { FotoPestana.bytes($0) } ?? 0
    r.comprobar(foto != nil && bytes <= FotoPestana.maximo, "R3: la foto de una página de 5,6 MB cabe en 1 MiB (\(bytes) bytes)")
    let w = foto?.width ?? 0
    let h = foto?.height ?? 0
    r.comprobar(w >= 400 && h >= 560, "R3: sin quedarse más pequeña de lo que cabe (\(w) × \(h))")
    r.comprobar(h > 0 && abs(Double(w) / Double(max(1, h)) - 1000.0 / 1400.0) < 0.01, "R3: con la misma forma (\(w) × \(h))")
    let tercio = FotoPestana.reducir(grande, bytes: FotoPestana.maximo / 3).map { FotoPestana.bytes($0) } ?? 0
    r.comprobar(tercio > 0 && tercio <= FotoPestana.maximo / 3,
                "R3: con tres páginas a la vista, cada foto en su tercio (\(tercio) bytes)")
    let pequena = imagenLisa(ancho: 100, alto: 140).flatMap { FotoPestana.reducir($0, bytes: FotoPestana.maximo) }
    r.comprobar(pequena?.width == 100 && pequena?.height == 140, "R3: una imagen que ya cabe se queda como está")
    r.comprobar(FotoPestana.reducir(grande, bytes: 0) == nil, "R3: sin bytes, no hay foto")
    let original = primerPixel(grande)
    let reducido = foto.map { primerPixel($0) } ?? []
    let parecidos = original.count == 4 && reducido.count == 4
        && zip(original, reducido).allSatisfy { par in abs(Int(par.0) - Int(par.1)) <= 2 }
    r.comprobar(parecidos, "R3: la foto conserva los colores (\(original) → \(reducido))")
}

/// Los mismos píxeles en dos imágenes (los bytes de sus mapas)
/// 0.27: la cuadrícula de trozos de una página (sin PDFium)
private func probarTrozos(_ r: inout ResultadoPruebas) {
    // 595 × 842 pt a 4: 2380 × 3368 px, en 3 columnas y 4 filas; la última columna, de 332 px, y la última fila, de 296
    let rejilla = Trozos(tamano: CGSize(width: 595, height: 842), escala: 4)
    let r1 = rejilla.rect(1)
    let r3 = rejilla.rect(3)
    let r12 = rejilla.rect(12)
    r.comprobar(rejilla.anchoPagina == 2380 && rejilla.altoPagina == 3368 && rejilla.columnas == 3 && rejilla.filas == 4
                && r1?.x == 0 && r1?.ancho == 1024 && r3?.x == 2048 && r3?.ancho == 332
                && r12?.y == 3072 && r12?.alto == 296 && rejilla.rect(13) == nil && rejilla.rect(0) == nil,
                "trozos: cuadrícula de \(rejilla.columnas) × \(rejilla.filas) en \(rejilla.anchoPagina) × \(rejilla.altoPagina) px")
    let esquina = rejilla.trozos(en: CGRect(x: 1000, y: 1000, width: 100, height: 100))
    r.comprobar(esquina == [1, 2, 4, 5], "trozos: una zona en la esquina de cuatro los toca a los cuatro: \(esquina)")
    let abajo = rejilla.trozos(en: CGRect(x: -50, y: 3300, width: 5000, height: 500))
    let fuera = rejilla.trozos(en: CGRect(x: 2380, y: 0, width: 10, height: 10))
    r.comprobar(abajo == [10, 11, 12] && fuera.isEmpty, "trozos: lo que se sale de la página se recorta: \(abajo), \(fuera)")
}

/// 0.27: con PDFium, un trozo es la misma parte de la página entera, píxel a píxel
private func probarTrozosMotor(_ r: inout ResultadoPruebas) {
    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    guard let datos = Data(base64Encoded: pdfMotorBase64) else {
        r.comprobar(false, "trozos: el PDF de prueba no se puede leer del base64")
        return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-trozos-\(getpid()).pdf")
    do {
        try datos.write(to: url)
    } catch {
        r.comprobar(false, "trozos: no se pudo escribir el PDF de prueba")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }
    guard case .success(let doc) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "trozos: no abre el PDF de prueba")
        return
    }
    // la página 1 (400 × 300 pt) a 3: 1200 × 900 px; entera (cabe) y en dos trozos, de 1024 y 176 px de ancho
    let entera = motor.esperando { doc.imagen(pagina: 1, escala: 3) }
    let primero = motor.esperando { doc.imagen(pagina: 1, escala: 3, trozo: 1) }
    let segundo = motor.esperando { doc.imagen(pagina: 1, escala: 3, trozo: 2) }
    if case .success(let e) = entera, case .success(let t1) = primero, case .success(let t2) = segundo {
        r.comprobar(t1.width == 1024 && t1.height == 900 && mismaParte(t1, de: e, x: 0, y: 0),
                    "trozos: el 1 (\(t1.width) × \(t1.height)) es la misma parte de la página entera")
        r.comprobar(t2.bytesPerRow == MotorPDFium.filaAlineada(ancho: t2.width) && t2.bytesPerRow >= t2.width * 4,
                    "0.43: los trozos, con las filas alineadas (\(t2.bytesPerRow) bytes para \(t2.width) píxeles)")
        // 0.43.2: el mismo trozo en una IOSurface
        if case .success(let t2s) = motor.esperando({ doc.imagen(pagina: 1, escala: 3, trozo: 2, enSuperficie: true) }) {
            r.comprobar(Superficies.de(t2s) != nil && t2s.width == 176 && t2s.height == 900 && mismaParte(t2s, de: e, x: 1024, y: 0),
                        "0.43.2: el trozo 2 en una IOSurface, la misma parte de la página entera")
        } else {
            r.comprobar(false, "0.43.2: no se pudo dibujar el trozo 2 en una IOSurface")
        }
        r.comprobar(t2.width == 176 && t2.height == 900 && mismaParte(t2, de: e, x: 1024, y: 0),
                    "trozos: el 2 (\(t2.width) × \(t2.height)) también")
    } else {
        r.comprobar(false, "trozos: no se pudo dibujar la página 1 entera o en trozos")
    }
    motor.esperando { doc.cerrar() }
}

/// 0.27: si un trozo tiene los mismos píxeles que la parte de la página entera que empieza en (x, y)
private func mismaParte(_ trozo: CGImage, de entera: CGImage, x: Int, y: Int) -> Bool {
    guard x + trozo.width <= entera.width, y + trozo.height <= entera.height,
          let dt = trozo.dataProvider?.data, let de = entera.dataProvider?.data else { return false }
    let datosTrozo = dt as Data
    let datosEntera = de as Data
    let anchoBytes = trozo.width * 4
    for fila in 0..<trozo.height {
        let a = fila * trozo.bytesPerRow
        let b = (y + fila) * entera.bytesPerRow + x * 4
        if datosTrozo.subdata(in: a..<(a + anchoBytes)) != datosEntera.subdata(in: b..<(b + anchoBytes)) { return false }
    }
    return true
}

/// Si dos imágenes del motor tienen los mismos píxeles, fila a fila (desde la 0.43, sin el relleno del final de cada fila:
/// las del motor lo llevan y las de `dibujar`, no)
private func mismosPixeles(_ a: CGImage, _ b: CGImage) -> Bool {
    guard a.width == b.width, a.height == b.height,
          let da = a.dataProvider?.data, let db = b.dataProvider?.data else { return false }
    let x = da as Data
    let y = db as Data
    let anchoBytes = a.width * 4
    for fila in 0..<a.height {
        let i = fila * a.bytesPerRow
        let j = fila * b.bytesPerRow
        guard i + anchoBytes <= x.count, j + anchoBytes <= y.count else { return false }
        if x.subdata(in: i..<(i + anchoBytes)) != y.subdata(in: j..<(j + anchoBytes)) { return false }
    }
    return true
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
        // 0.43: filas alineadas como pide la memoria de la tarjeta gráfica, y en sRGB
        let alineacion = max(1, IOSurfaceGetPropertyAlignment(kIOSurfaceBytesPerRow))
        r.comprobar(img.bytesPerRow == MotorPDFium.filaAlineada(ancho: img.width) && img.bytesPerRow % alineacion == 0
                    && img.bytesPerRow >= img.width * 4 && img.bytesPerRow < img.width * 4 + alineacion,
                    "0.43: la imagen ligera, con las filas alineadas (\(img.bytesPerRow) bytes para \(img.width) píxeles; de \(alineacion) en \(alineacion))")
        r.comprobar((img.colorSpace?.name as String?) == (CGColorSpace.sRGB as String),
                    "0.43: la imagen ligera, en sRGB (\(String(describing: img.colorSpace?.name)))")
        // 0.43.2: la misma página en una IOSurface: los mismos píxeles, y apuntada con su superficie
        if case .success(let enSup) = motor.esperando({ doc.imagen(pagina: 2, escala: 1.5, enSuperficie: true) }) {
            let s = Superficies.de(enSup)
            r.comprobar(s != nil && enSup.bytesPerRow == s.map { IOSurfaceGetBytesPerRow($0) } && mismosPixeles(img, enSup),
                        "0.43.2: la página en una IOSurface, con los mismos píxeles que en memoria nuestra")
        } else {
            r.comprobar(false, "0.43.2: no se pudo dibujar la página 2 en una IOSurface")
        }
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

/// R3 (0.22), con PDFium: vaciar una pestaña es cerrar su documento; al volver se abre otra vez el fichero y, si cambió
/// mientras tanto, el nuevo (con el PDF del motor, de tres páginas, cambiado por el de las pruebas de PDFium, de dos)
private func probarReabrir(_ r: inout ResultadoPruebas) {
    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    guard let tres = Data(base64Encoded: pdfMotorBase64), let dos = Data(base64Encoded: pdfPruebaBase64) else {
        r.comprobar(false, "R3: los PDF de prueba no se pueden leer del base64")
        return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-reabrir-\(getpid()).pdf")
    do {
        try tres.write(to: url)
    } catch {
        r.comprobar(false, "R3: no se pudo escribir el PDF de prueba")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }

    let base = motor.esperando { motor.documentosAbiertos }
    guard case .success(let primero) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "R3: no abre el PDF de prueba")
        return
    }
    let huella = HuellaFichero.de(url)
    let antes = motor.esperando { primero.tamanos() }
    motor.esperando { primero.cerrar() }
    let vaciada = motor.esperando { motor.documentosAbiertos }
    r.comprobar(vaciada == base, "R3: vaciada, su documento ya no está abierto en PDFium (\(vaciada) y antes \(base))")

    guard case .success(let segundo) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "R3: no se reabre el PDF de prueba")
        return
    }
    let despues = motor.esperando { segundo.tamanos() }
    r.comprobar(segundo.paginas == paginasPDFMotor && antes == despues,
                "R3: al volver, el mismo documento (\(segundo.paginas) páginas)")
    r.comprobar(HuellaFichero.de(url) == huella, "R3: sin tocar el fichero, la misma huella")
    motor.esperando { segundo.cerrar() }

    // el fichero cambia mientras la pestaña está vaciada
    do {
        try dos.write(to: url)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(60)], ofItemAtPath: url.path)
    } catch {
        r.comprobar(false, "R3: no se pudo cambiar el PDF de prueba")
        return
    }
    r.comprobar(HuellaFichero.de(url) != huella, "R3: el cambio del fichero se ve en su huella")
    guard case .success(let tercero) = motor.esperando({ motor.abrir(url) }) else {
        r.comprobar(false, "R3: no se abre el PDF de prueba cambiado")
        return
    }
    r.comprobar(tercero.paginas == 2, "R3: con el fichero cambiado, se abre el nuevo (\(tercero.paginas) páginas)")
    let pos = MesaLectura.posicionReabierta((pagina: 3, fraccion: 0.5), paginas: tercero.paginas)
    r.comprobar(pos.pagina == 2 && pos.fraccion == 0, "R3: la página 3 ya no está: el principio de la última")
    motor.esperando { tercero.cerrar() }
    let alFinal = motor.esperando { motor.documentosAbiertos }
    r.comprobar(alFinal == base, "R3: al final, los documentos abiertos como antes (\(alFinal) y antes \(base))")
}

/// 0.28: dónde va cada miniatura en el panel (una A4, una apaisada y una cuadrada pequeña, en los 279 puntos del panel), cuáles
/// tocan una zona y en cuál cae un clic; el orden de lo que se pide con las del panel; y R1, que ya no tira la versión pequeña
private func probarMiniaturas(_ r: inout ResultadoPruebas) {
    let d = DisposicionMiniaturas(tamanos: [CGSize(width: 595, height: 842), CGSize(width: 842, height: 595),
                                            CGSize(width: 100, height: 100)], ancho: 279)
    r.comprobar(d.marco(1) == CGRect(x: 70, y: 12, width: 139, height: 196)
                && d.marco(2) == CGRect(x: 65, y: 239, width: 150, height: 106)
                && d.marco(3) == CGRect(x: 65, y: 376, width: 150, height: 150)
                && d.tamano == CGSize(width: 279, height: 559) && d.marco(4) == .zero,
                "miniaturas: cada una en la caja de 150 × 196, centrada, con su número debajo: \(d.marcos), \(d.tamano)")
    r.comprobar(d.celda(1) == CGRect(x: 0, y: 7, width: 279, height: 227) && d.celda(2).minY == d.celda(1).maxY
                && d.celda(3) == CGRect(x: 0, y: 371, width: 279, height: 181),
                "miniaturas: las celdas, seguidas y de lado a lado: \(d.celda(1)), \(d.celda(2)), \(d.celda(3))")
    let enZona = d.paginas(en: CGRect(x: 0, y: 240, width: 279, height: 10))
    let entreDos = d.paginas(en: CGRect(x: 0, y: 230, width: 279, height: 10))
    let fuera = d.paginas(en: CGRect(x: 0, y: 600, width: 279, height: 10))
    r.comprobar(enZona == [2] && entreDos == [1, 2] && fuera.isEmpty,
                "miniaturas: las que tocan una zona: \(enZona), \(entreDos), \(fuera)")
    let clics = [CGPoint(x: 5, y: 300), CGPoint(x: 5, y: 371), CGPoint(x: 5, y: 370.5), CGPoint(x: 5, y: 553),
                 CGPoint(x: 300, y: 300)].map { d.pagina(en: $0) }
    r.comprobar(clics == [2, 3, 2, 0, 0], "miniaturas: en qué página cae un clic (fuera de las celdas, ninguna): \(clics)")
    let estrecha = DisposicionMiniaturas(tamanos: [CGSize(width: 595, height: 842)], ancho: 100)
    let vacia = DisposicionMiniaturas(tamanos: [], ancho: 279)
    r.comprobar(estrecha.marco(1) == CGRect(x: 12, y: 12, width: 76, height: 108) && vacia.paginas == 0
                && vacia.tamano == CGSize(width: 279, height: 24) && vacia.paginas(en: CGRect(x: 0, y: 0, width: 279, height: 24)).isEmpty,
                "miniaturas: en un panel estrecho, más pequeñas; sin páginas, nada: \(estrecha.marco(1))")

    // el orden: las del panel, tras los trozos y antes de las buenas de alrededor; sin repetir las pequeñas que ya van, ni
    // las que ya están
    let pequenaDe = { (p: Int) in ClaveImagen(doc: 1, pagina: p, escala: 475) }
    let orden = MesaLectura.ordenDibujos(
        visibles: [5], alrededor: [6], miniaturas: [pequenaDe(4), pequenaDe(5), pequenaDe(9), pequenaDe(4)],
        buena: { ClaveImagen(doc: 1, pagina: $0, escala: 2800) },
        pequena: { p, _ in pequenaDe(p) },
        falta: { k in k != pequenaDe(9) },              // la miniatura de la 9 ya está
        sinNada: { $0 == 5 })                            // la 5 no tiene nada; la 6, sí
    let ordenTexto = orden.map { String($0.pagina) + "/" + String($0.escala) }
    r.comprobar(ordenTexto == ["5/475", "5/2800", "4/475", "6/2800"],
                "0.28: las miniaturas, tras las buenas visibles y antes de las de alrededor, sin repetir: \(ordenTexto)")

    // R1 desde la 0.28: al llegar la buena, sobra la de la escala de antes, pero no la pequeña (es la miniatura) ni los
    // trozos; al llegar la pequeña, nada; al llegar un trozo, el mismo trozo a otra escala
    let buena = ClaveImagen(doc: 1, pagina: 3, escala: 2800)
    let antes = ClaveImagen(doc: 1, pagina: 3, escala: 1400)
    let pequena = ClaveImagen(doc: 1, pagina: 3, escala: 475)
    let trozoViejo = ClaveImagen(doc: 1, pagina: 3, escala: 8000, trozo: 1)
    let otroTrozo = ClaveImagen(doc: 1, pagina: 3, escala: 8000, trozo: 2)
    let trozoNuevo = ClaveImagen(doc: 1, pagina: 3, escala: 9000, trozo: 1)
    let todas = [buena, antes, pequena, trozoViejo, otroTrozo]
    let alLlegarBuena = MesaLectura.sobranAlLlegar(buena, todas, pequena: 475)
    let alLlegarPequena = MesaLectura.sobranAlLlegar(pequena, todas, pequena: 475)
    let alLlegarTrozo = MesaLectura.sobranAlLlegar(trozoNuevo, todas + [trozoNuevo], pequena: 475)
    r.comprobar(alLlegarBuena == [antes] && alLlegarPequena.isEmpty && alLlegarTrozo == [trozoViejo],
                "0.28: R1 ya no tira la versión pequeña: \(alLlegarBuena), \(alLlegarPequena), \(alLlegarTrozo)")

    // 0.28.1: la miniatura de la página que se lee, en medio del panel; al principio y al final, lo más cerca que se pueda
    let enMedio = VistaMiniaturas.origenCentrado(celda: CGRect(x: 0, y: 400, width: 279, height: 227), alto: 600,
                                                 altoLienzo: 5000)
    r.comprobar(enMedio == 214, "0.28.1: la celda (de 400 a 627) queda en medio de 600 puntos: empieza en \(enMedio)")
    let alPrincipio = VistaMiniaturas.origenCentrado(celda: CGRect(x: 0, y: 7, width: 279, height: 227), alto: 600,
                                                     altoLienzo: 5000)
    let alFinal = VistaMiniaturas.origenCentrado(celda: CGRect(x: 0, y: 4760, width: 279, height: 227), alto: 600,
                                                 altoLienzo: 5000)
    let corto = VistaMiniaturas.origenCentrado(celda: CGRect(x: 0, y: 7, width: 279, height: 227), alto: 600, altoLienzo: 300)
    r.comprobar(alPrincipio == 0 && alFinal == 4400 && corto == 0,
                "0.28.1: sin salirse del lienzo: \(alPrincipio), \(alFinal), \(corto)")

    // 0.28.2: al pulsar una que se ve a medias, lo justo para verla entera (con 4 puntos de margen); entera, nada
    let celda = CGRect(x: 0, y: 1000, width: 279, height: 227)          // de 1000 a 1227
    let yaEntera = VistaMiniaturas.origenParaVerEntera(celda: celda, arriba: 900, alto: 600, altoLienzo: 5000)
    let alPie = VistaMiniaturas.origenParaVerEntera(celda: celda, arriba: 500, alto: 600, altoLienzo: 5000)
    let arribaCortada = VistaMiniaturas.origenParaVerEntera(celda: celda, arriba: 1100, alto: 600, altoLienzo: 5000)
    r.comprobar(yaEntera == 900 && alPie == 631 && arribaCortada == 996,
                "0.28.2: entera no se mueve; a medias, lo justo: \(yaEntera), \(alPie), \(arribaCortada)")
    let noCabe = VistaMiniaturas.origenParaVerEntera(celda: celda, arriba: 1100, alto: 200, altoLienzo: 5000)
    let alFinalDelLienzo = VistaMiniaturas.origenParaVerEntera(celda: CGRect(x: 0, y: 4800, width: 279, height: 227),
                                                               arriba: 4300, alto: 600, altoLienzo: 5000)
    r.comprobar(noCabe == 996 && alFinalDelLienzo == 4400,
                "0.28.2: si no cabe, su parte de arriba; sin salirse del lienzo: \(noCabe), \(alFinalDelLienzo)")
}

/// 0.29: las ayudas de la búsqueda del visor de lectura, sin PDFium (lo demás de la búsqueda, en PruebasBusqueda.swift)
private func probarBuscarLectura(_ r: inout ResultadoPruebas) {
    let paginas = [3, 5, 5, 9]
    r.comprobar(MesaLectura.primerHallado(paginas, desde: 5) == 1 && MesaLectura.primerHallado(paginas, desde: 1) == 0
                && MesaLectura.primerHallado(paginas, desde: 10) == 0 && MesaLectura.primerHallado([], desde: 1) == -1,
                "0.29: el primer hallazgo desde la página a la vista (si todos están antes, el primero; sin ninguno, −1)")
    r.comprobar(MesaLectura.pasoHallado(3, 1, de: 4) == 0 && MesaLectura.pasoHallado(0, -1, de: 4) == 3
                && MesaLectura.pasoHallado(1, 1, de: 4) == 2 && MesaLectura.pasoHallado(0, 1, de: 0) == -1,
                "0.29: el siguiente y el anterior, con la vuelta")
    let blancos: [Unicode.Scalar] = [" ", " "]
    let conLetra: [Unicode.Scalar] = [" ", "a"]
    r.comprobar(MesaLectura.sinLetras(blancos) && MesaLectura.sinLetras([]) && !MesaLectura.sinLetras(conLetra),
                "0.29: una página sin letras (solo blancos, o nada) no tiene nada que hallar")
}

/// 0.30: al motor, como mucho una que no sea pequeña a la vez (el otro hueco, para las pequeñas); lo que se salta se queda en
/// la cola, en su orden
private func probarDespacho(_ r: inout ResultadoPruebas) {
    r.comprobar(MesaLectura.enVueloMaximo == 2 && MesaLectura.buenasEnVueloMaximo == 1 && MesaLectura.pantallasLejos == 6,
                "0.30: dos en camino, como mucho una buena; las pequeñas, seis pantallas por delante")
    let buena = { (p: Int) in ClaveImagen(doc: 1, pagina: p, escala: 2800) }
    let pequena = { (p: Int) in ClaveImagen(doc: 1, pagina: p, escala: 475) }
    let trozo = ClaveImagen(doc: 1, pagina: 5, escala: 9000, trozo: 1)
    var cola = ColaDibujos()
    cola.poner([buena(2), buena(3), pequena(9), buena(4)])
    let soloPequena = cola.siguiente(sobra: { $0 == buena(3) }, vale: { $0.escala == 475 })
    r.comprobar(soloPequena == pequena(9) && cola.pendientes == [buena(2), buena(4)],
                "0.30: la cola da la primera que vale, quita lo que sobra y guarda lo saltado: \(cola.pendientes)")
    // la llegada de las imágenes, paso a paso: B5, P7, nada (dos en camino), llega B5 → B6, llega P7 → P8
    var turno = ColaDibujos()
    turno.poner([buena(5), buena(6), pequena(7), pequena(8)])
    var enCamino: [ClaveImagen] = []
    var pedidas: [String] = []
    func pedir() {
        let k = MesaLectura.siguienteParaPedir(&turno, enCamino: enCamino, sobra: { _ in false },
                                               esPequena: { $0.trozo == 0 && $0.escala == 475 })
        if let k = k { enCamino.append(k) }
        pedidas.append(k.map { ($0.escala == 475 ? "P" : "B") + String($0.pagina) } ?? "-")
    }
    pedir(); pedir(); pedir()
    enCamino.removeAll { $0 == buena(5) }
    pedir()
    enCamino.removeAll { $0 == pequena(7) }
    pedir()
    var conTrozo = ColaDibujos()
    conTrozo.poner([buena(1), pequena(1)])
    let trasTrozo = MesaLectura.siguienteParaPedir(&conTrozo, enCamino: [trozo], sobra: { _ in false },
                                                   esPequena: { $0.trozo == 0 && $0.escala == 475 })
    r.comprobar(pedidas == ["B5", "P7", "-", "B6", "P8"] && trasTrozo == pequena(1),
                "0.30: con una buena o un trozo en camino, solo una pequeña: \(pedidas), \(String(describing: trasTrozo))")
}

/// 0.31: la línea del registro dice si la app arrancó con el ajuste de malloc (Info.plist lo pone con LSEnvironment)
private func probarLineaMalloc(_ r: inout ResultadoPruebas) {
    let puesto = Medidas.lineaMalloc(["MallocSpaceEfficient": "1", "HOME": "/Users/x"])
    let sin = Medidas.lineaMalloc(["HOME": "/Users/x"])
    let otro = Medidas.lineaMalloc(["MallocSpaceEfficient": "0"])
    r.comprobar(puesto.contains("=1 puesto al arrancar") && sin.contains("como viene") && otro.contains("no lo activa"),
                "0.31: la línea de malloc dice si el ajuste está puesto: «\(puesto)», «\(sin)», «\(otro)»")
}

/// 0.32: el orden de la preparación, los libros en disco y la línea de la racha con las del disco; desde la 0.33, sin las
/// letras más negras y con la carpeta vieja de sus pequeñas borrada al preparar el libro
private func probarLibrosEnDisco(_ r: inout ResultadoPruebas) {
    // el orden de la preparación: desde la página que se lee hacia delante y luego hacia atrás
    r.comprobar(MesaLectura.ordenPreparar(paginas: 5, desde: 3) == [3, 4, 5, 2, 1]
                && MesaLectura.ordenPreparar(paginas: 5, desde: 9) == [5, 4, 3, 2, 1]
                && MesaLectura.ordenPreparar(paginas: 3, desde: 1) == [1, 2, 3] && MesaLectura.ordenPreparar(paginas: 0, desde: 1).isEmpty,
                "0.32: el orden de la preparación")
    // los libros en disco, en una carpeta temporal que se borra al acabar
    let fm = FileManager.default
    let raiz = fm.temporaryDirectory.appendingPathComponent("tcee-pruebas-libros-\(UUID().uuidString)", isDirectory: true)
    defer { try? fm.removeItem(at: raiz) }
    try? fm.createDirectory(at: raiz, withIntermediateDirectories: true)
    let abc = raiz.appendingPathComponent("abc.txt")
    try? Data("abc".utf8).write(to: abc)
    r.comprobar(LibrosEnDisco.huella(de: abc) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
                "0.32: la huella es el SHA-256 del fichero")
    let h = String(repeating: "a", count: 64)
    let libro = LibrosEnDisco.preparar(huella: h, variante: LibrosEnDisco.variante(lado: 400), raiz: raiz)
    var leida: CGImage? = nil
    if let ctx = CGContext(data: nil, width: 30, height: 40, bitsPerComponent: 8, bytesPerRow: 0,
                           space: CGColorSpaceCreateDeviceRGB(),
                           bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) {
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 30, height: 40))
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 5, y: 5, width: 10, height: 10))
        if let img = ctx.makeImage(), LibrosEnDisco.guardarPequena(img, en: libro.urlPequena(7)) {
            leida = LibrosEnDisco.leerPequena(libro.urlPequena(7))
        }
    }
    let otraVez = LibrosEnDisco.preparar(huella: h, variante: LibrosEnDisco.variante(lado: 400), raiz: raiz)
    r.comprobar(libro.pequenas.isEmpty && leida?.width == 30 && leida?.height == 40 && otraVez.pequenas == [7]
                && libro.urlPequena(7).lastPathComponent == "0007.jpg"
                && libro.urlPequena(7).deletingLastPathComponent().lastPathComponent == "pequenas-400-resaltados",
                "0.32: una pequeña se guarda en JPEG, se lee y se encuentra al volver: \(String(describing: leida?.width))")
    let hola: [Unicode.Scalar] = Array("hola".unicodeScalars)
    let guardado = LibrosEnDisco.guardarTexto([1: hola, 3: Array("x".unicodeScalars)], paginas: 3, en: libro.urlTexto)
    let texto = LibrosEnDisco.leerTexto(libro.urlTexto, paginas: 3)
    r.comprobar(guardado && texto?[1] == hola && texto?[2] == [] && texto?.count == 3
                && LibrosEnDisco.leerTexto(libro.urlTexto, paginas: 4) == nil
                && LibrosEnDisco.preparar(huella: h, variante: LibrosEnDisco.variante(lado: 400), raiz: raiz).tieneTexto,
                "0.32: el texto plegado se guarda y se lee, solo con las mismas páginas")
    // 0.33: la carpeta de las pequeñas con las letras más negras (0.32) se borra al preparar el libro; lo demás se queda
    let negras = libro.carpeta.appendingPathComponent("pequenas-400-negras", isDirectory: true)
    try? fm.createDirectory(at: negras, withIntermediateDirectories: true)
    try? Data(repeating: 7, count: 1000).write(to: negras.appendingPathComponent("0001.jpg"))
    let limpio = LibrosEnDisco.preparar(huella: h, variante: LibrosEnDisco.variante(lado: 400), raiz: raiz)
    let sinNada = LibrosEnDisco.preparar(huella: h, variante: LibrosEnDisco.variante(lado: 400), raiz: raiz)
    r.comprobar(limpio.otrasBorradas == ["pequenas-400-negras"] && limpio.bytesOtrasBorradas == 1000
                && !fm.fileExists(atPath: negras.path) && limpio.pequenas == [7] && limpio.tieneTexto
                && sinNada.otrasBorradas.isEmpty && LibrosEnDisco.variante(lado: 400) == "pequenas-400-resaltados",
                "0.33: la carpeta vieja de las negras se borra al preparar y nada más: \(limpio.otrasBorradas), \(limpio.bytesOtrasBorradas) B")
    // el recorte: quedan los tres usados más recientemente
    let ahora = Date()
    for (i, nombre) in ["b", "c", "d", "e"].enumerated() {
        LibrosEnDisco.marcarUso(raiz.appendingPathComponent(String(repeating: nombre, count: 64), isDirectory: true),
                                fecha: ahora.addingTimeInterval(Double(i - 10)))
    }
    LibrosEnDisco.marcarUso(libro.carpeta, fecha: ahora)
    let fuera = Set(LibrosEnDisco.recortar(raiz: raiz, maximo: 3))
    let quedan = Set(((try? fm.contentsOfDirectory(atPath: raiz.path)) ?? []).filter { $0.count == 64 })
    r.comprobar(fuera == [String(repeating: "b", count: 64), String(repeating: "c", count: 64)]
                && quedan == [h, String(repeating: "d", count: 64), String(repeating: "e", count: 64)]
                && LibrosEnDisco.cuenta(raiz: raiz).libros == 3,
                "0.32: el recorte deja los tres libros usados más recientemente: fuera \(fuera.map { $0.prefix(1) })")
    // la línea de la racha, con las pequeñas que llegaron del disco
    let racha = MesaLectura.lineaRacha(doc: 1, SesionDesplazamiento(ms: 5000, pagina: 1), atascos: VigiaAtascos().resumen,
                                       pintado: [], enBlanco: 0, pequenas: 9, buenas: 1, trozos: 0, zoom: 1, pellizco: false,
                                       delDisco: 7)
    r.comprobar(racha.contains("imágenes llegadas: pequeñas 9 (del disco 7), buenas 1, trozos 0"),
                "0.32: la racha dice cuántas pequeñas llegaron del disco: «\(racha)»")
}

/// 0.33: las vueltas largas del hilo principal, con un reloj de prueba (los observadores del bucle de verdad solo se ven en el
/// Mac, en el registro): las partes de cada vuelta, lo nuestro, las páginas estiradas, que solo cuente con una racha, sus
/// líneas, el tope de líneas por racha, la suma del cupo y la línea de la racha con lo de más
private func probarVueltas(_ r: inout ResultadoPruebas) {
    let v = VigiaVueltas()
    var largas: [VigiaVueltas.Vuelta] = []
    v.alAcabarLarga = { largas.append($0) }
    v.empezar()
    // una vuelta corta (12 ms): nada
    v.despertar(1000)
    v.antesDeDormir(0, 1005)
    v.antesDeDormir(1, 1006)
    v.antesDeDormir(2, 1010)
    v.antesDeDormir(3, 1012)
    // una larga (312 ms): 10 atendiendo (4 nuestros, llegó una nítida), 3 antes de Core Animation, 290 en Core Animation y 9
    // después; se pintaron dos páginas, una estirada de 2895×4096 y otra píxel a píxel
    v.despertar(2000)
    v.anotarNuestro(4)
    v.anotarLlegada()
    v.antesDeDormir(0, 2010)
    v.anotarDibujo(0.5)
    v.anotarPagina(ancho: 2895, alto: 4096, exacta: false, encogida: true)
    v.anotarPagina(ancho: 1667, alto: 2358, exacta: true)
    v.antesDeDormir(1, 2013)
    v.antesDeDormir(2, 2303)
    v.antesDeDormir(3, 2312)
    let l = largas.first
    r.comprobar(largas.count == 1 && v.largas == 1 && v.parado == 312 && l?.total == 312 && l?.atender == 10 && l?.antesCA == 3
                && l?.coreAnimation == 290 && l?.despues == 9,
                "0.33: una vuelta larga se parte en atender, antes de Core Animation, Core Animation y después: \(String(describing: l))")
    r.comprobar(l?.nuestro == 4 && l?.dibujo == 0.5 && l?.llegadas == 1 && l?.paginas == 2 && l?.estiradas == 1
                && l?.pixelesEstirados == 2895 * 4096 && l?.mayorAncho == 2895 && l?.mayorAlto == 4096
                && l?.suavizadoBajo == 1 && l?.pixelesUsados == 2895 * 4096,
                "0.33: la vuelta larga lleva lo nuestro, lo pintado y la mayor estirada")
    // sin racha no cuenta; sin despertar antes, tampoco; sin las marcas de en medio, todo es atender
    v.activa = false
    v.despertar(3000)
    v.antesDeDormir(3, 3400)
    v.activa = true
    v.antesDeDormir(3, 5000)
    v.despertar(6000)
    v.antesDeDormir(3, 6100)
    r.comprobar(largas.count == 2 && v.largas == 2 && largas[1].atender == 100 && largas[1].coreAnimation == 0
                && largas[1].paginas == 0 && v.peor?.total == 312,
                "0.33: sin racha o sin despertar no cuenta; sin marcas, todo es atender: \(largas.count), \(v.largas)")
    // 0.38: una de 20 ms (más de un fotograma, no larga): cuenta entre las de más de un fotograma, con sus partes
    v.despertar(7000)
    v.anotarNuestro(2)
    v.antesDeDormir(0, 7015)
    v.antesDeDormir(1, 7016)
    v.antesDeDormir(2, 7019)
    v.antesDeDormir(3, 7020)
    let pl = v.partesLentas
    r.comprobar(v.lentas == 3 && v.largas == 2 && pl.total == 432 && pl.atender == 125 && pl.nuestro == 6 && pl.antesCA == 4
                && pl.coreAnimation == 293 && pl.despues == 10
                && pl.dibujo == 0.5
                && v.resumenLentas == "vueltas de más de un fotograma (> 16.7 ms): 3 (432.0 ms: atender 125.0 ms, nuestro 6.0 ms, pintar el lienzo 0.5 ms, antes de Core Animation 4.0 ms, Core Animation 293.0 ms, después 10.0 ms)",
                "0.38: las vueltas de más de un fotograma y sus partes: «\(v.resumenLentas)»")
    let linea = VigiaVueltas.linea(doc: 1, largas[0], pellizco: true, zoom: 1.62)
    r.comprobar(linea.hasPrefix("lectura vuelta larga doc=1: 312.0 ms (con pellizco, zoom 1.62): atender 10.0 ms (nuestro 4.0 ms, llegaron 1 nítidas)")
                && linea.contains("Core Animation 290.0 ms, después 9.0 ms; pintar el lienzo 0.5 ms: 2 páginas, 1 estiradas (11.9 Mpx, la mayor 2895×4096; con suavizado bajo 1; usados tras recortar 11.9 Mpx)"),
                "0.33: la línea de una vuelta larga: «\(linea)»")
    r.comprobar(v.resumen == "vueltas largas (> 50 ms): 2, parado 412.0 ms, la peor 312.0 ms (atender 10.0, antes de Core Animation 3.0, Core Animation 290.0, después 9.0)",
                "0.33: el resumen para la racha: «\(v.resumen)»")
    // como mucho maximoLineas líneas por racha; empezar otra vez lo pone todo a cero
    var conLinea = 0
    for _ in 0..<(VigiaVueltas.maximoLineas + 5) where v.tocaLinea() { conLinea += 1 }
    v.empezar()
    r.comprobar(conLinea == VigiaVueltas.maximoLineas && v.tocaLinea() && v.largas == 0 && v.parado == 0 && v.peor == nil
                && v.resumen == "vueltas largas (> 50 ms): 0, parado 0.0 ms" && v.lentas == 0
                && v.resumenLentas == "vueltas de más de un fotograma (> 16.7 ms): 0",
                "0.33: \(VigiaVueltas.maximoLineas) líneas por racha y una racha nueva empieza a cero: \(conLinea)")
    // la suma del cupo (las imágenes del motor que hay en él) y la línea de la racha con lo de más
    let cupo = CupoImagenes<Int>(limite: 1000)
    cupo.poner(clave(1, 1), 1, coste: 10)
    cupo.poner(clave(1, 2), 2, coste: 20)
    cupo.poner(clave(1, 3), 3, coste: 30)
    let suma = cupo.suma { $0.pagina != 2 }
    let racha = MesaLectura.lineaRacha(doc: 1, SesionDesplazamiento(ms: 5000, pagina: 1), atascos: VigiaAtascos().resumen,
                                       pintado: [], enBlanco: 0, pequenas: 0, buenas: 0, trozos: 0, zoom: 1, pellizco: true,
                                       extra: ["vueltas largas (> 50 ms): 0, parado 0.0 ms", "", "lienzo preparado: x"])
    r.comprobar(suma.cuantas == 2 && suma.bytes == 40
                && racha.hasSuffix("; con pellizco; vueltas largas (> 50 ms): 0, parado 0.0 ms; lienzo preparado: x"),
                "0.33: la suma del cupo y la línea de la racha con lo de más: \(suma), «\(racha)»")
}

/// 0.34: el suavizado con que se pinta la imagen de una página: ninguno si cae píxel a píxel; el bajo si hay que encogerla
/// (como la de 4096 px a zoom 1,74 o la de 3529 px a zoom 0,52, en la prueba de la 0.33); el alto si hay que agrandarla o
/// cabe casi igual (solo se aparta del píxel entero)
private func probarSuavizado(_ r: inout ResultadoPruebas) {
    let s = LienzoLectura.suavizado
    let exacta = s(true, CGSize(width: 1298, height: 1836), CGSize(width: 1298, height: 1836))
    let encoge = s(false, CGSize(width: 2895, height: 4096), CGSize(width: 2071, height: 2930))
    let encogeMucho = s(false, CGSize(width: 2494, height: 3529), CGSize(width: 619, height: 876))
    let agranda = s(false, CGSize(width: 283, height: 400), CGSize(width: 1298, height: 1836))
    let casiIgual = s(false, CGSize(width: 1298, height: 1836), CGSize(width: 1298.4, height: 1836.3))
    let volteado = s(false, CGSize(width: 2895, height: 4096), CGSize(width: 2071, height: -2930))
    r.comprobar(exacta == CGInterpolationQuality.none && encoge == .low && encogeMucho == .low && agranda == .high
                && casiIgual == .high && volteado == .low,
                "0.34: el suavizado: ninguno si es exacta, bajo al encoger, alto al agrandar o casi igual")
}

/// 0.35: el trozo de la imagen que cae en lo que se pinta, con 4 píxeles de margen, y dónde va (a la misma escala); entera
/// si lo pintado abarca casi toda la página o no la toca
private func probarRecorte(_ r: inout ResultadoPruebas) {
    let imagen = CGSize(width: 400, height: 800)
    let sitio = CGRect(x: 0, y: 0, width: 100, height: 200)
    let arriba = LienzoLectura.recorte(sitio: sitio, pintado: CGRect(x: 0, y: 0, width: 100, height: 50), imagen: imagen)
    let medio = LienzoLectura.recorte(sitio: sitio, pintado: CGRect(x: 10, y: 100, width: 30, height: 20), imagen: imagen)
    let lejos = LienzoLectura.recorte(sitio: sitio.offsetBy(dx: 50, dy: 1000),
                                      pintado: CGRect(x: 60, y: 1100, width: 30, height: 20), imagen: imagen)
    let toda = LienzoLectura.recorte(sitio: sitio, pintado: CGRect(x: -10, y: -10, width: 200, height: 400), imagen: imagen)
    let fuera = LienzoLectura.recorte(sitio: sitio, pintado: CGRect(x: 300, y: 300, width: 10, height: 10), imagen: imagen)
    r.comprobar(arriba?.fuente == CGRect(x: 0, y: 0, width: 400, height: 204)
                && arriba?.destino == CGRect(x: 0, y: 0, width: 100, height: 51)
                && medio?.fuente == CGRect(x: 36, y: 396, width: 128, height: 88)
                && medio?.destino == CGRect(x: 9, y: 99, width: 32, height: 22)
                && lejos?.fuente == CGRect(x: 36, y: 396, width: 128, height: 88)
                && lejos?.destino == CGRect(x: 59, y: 1099, width: 32, height: 22)
                && toda == nil && fuera == nil,
                "0.35: el trozo que cae en lo que se pinta: \(String(describing: medio)), \(String(describing: lejos))")
}

/// 0.36: la prueba fija: el plan (las fases en orden, tres pellizcos de cada clase, entre 75 y 100 s, y baja hasta 0,6; desde la
/// 0.36.1, antes, calentar sin medir), la pantalla (0.36.1: la más nítida; entre ellas, la de la app), el
/// procesador del Mac entre dos lecturas, las cuentas de cada instante (el desplazamiento, recto; el zoom, igual de deprisa
/// en cada duplicación; las dos, sin pasarse del final), lo medido por fases y el resumen (su línea y el JSON de ida y vuelta)
private func probarPruebaFija(_ r: inout ResultadoPruebas) {
    let pasos = PlanPrueba.pasos()
    let total = pasos.reduce(0) { $0 + $1.segundos }
    var orden: [String] = []
    for p in pasos where orden.last != p.fase { orden.append(p.fase) }
    let pellizcos = pasos.filter { if case .pellizco = $0.accion { return true } else { return false } }
    let medidos = pellizcos.filter { $0.fase != PlanPrueba.calentar }
    let alejar = pellizcos.filter { $0.fase == "alejar" }
    let calentar = pasos.prefix { $0.fase == PlanPrueba.calentar }
    var esperado = [PlanPrueba.calentar, "bajar", "subir"]
    for _ in 0..<3 { esperado += ["acercar", "alejar", "volver"] }
    esperado.append("quieto")
    let bajar = pasos.first { $0.fase == "bajar" }
    let tiempos = total >= 75 && total <= 100 && medidos.count == 9 && alejar.count == 3
    let alejarBien = alejar.allSatisfy { $0.accion == .pellizco(desde: PlanPrueba.zoomMaximo, hasta: PlanPrueba.zoomMinimo) }
    let bajarBien = bajar?.accion == .desplazar(desde: 0, hasta: PlanPrueba.bajarHasta) && PlanPrueba.bajarHasta == 0.6
    let calentarBien = calentar.count == 5 && calentar.last?.accion == .esperar
    r.comprobar(tiempos && alejarBien && orden == esperado && bajarBien && calentarBien,
                "0.36: el plan de la prueba fija (0.36.1: calentar antes, sin medir): \(total) s, \(medidos.count) pellizcos medidos, fases \(orden)")
    let dos = PruebaFija.elegirPantalla(escalas: [1, 2], deLaApp: 0)
    let laDeLaApp = PruebaFija.elegirPantalla(escalas: [2, 1, 2], deLaApp: 2)
    let primera = PruebaFija.elegirPantalla(escalas: [2, 2], deLaApp: nil)
    let ninguna = PruebaFija.elegirPantalla(escalas: [], deLaApp: 0)
    let cabe = PruebaFija.encajar(tamano: CGSize(width: 1000, height: 720), titulo: 22,
                                  en: CGRect(x: 0, y: 0, width: 1920, height: 1055))
    let pequena = PruebaFija.encajar(tamano: CGSize(width: 1000, height: 720), titulo: 22,
                                     en: CGRect(x: 0, y: 0, width: 1133, height: 700))
    let izquierda = PruebaFija.encajar(tamano: CGSize(width: 1000, height: 720), titulo: 22,
                                       en: CGRect(x: -1194, y: 100, width: 1194, height: 800))
    r.comprobar(cabe == CGRect(x: 904, y: 297, width: 1000, height: 720)
                && pequena == CGRect(x: 220, y: 16, width: 897, height: 646)
                && izquierda == CGRect(x: -1016, y: 142, width: 1000, height: 720),
                "0.36.2: el panel, arriba a la derecha y, si no cabe, más pequeño: \(cabe), \(pequena), \(izquierda)")
    r.comprobar(dos == 1 && laDeLaApp == 2 && primera == 0 && ninguna == nil,
                "0.36.1: la pantalla de la prueba, la más nítida y, entre ellas, la de la app: \(String(describing: dos)), \(String(describing: laDeLaApp))")
    let a = PruebaFija.TicsMac(usuario: UInt32.max - 49, sistema: 10, nice: 0)
    let b2 = PruebaFija.TicsMac(usuario: 50, sistema: 110, nice: 100)
    let mac = PruebaFija.segundosMac(desde: a, hasta: b2, ticsPorSegundo: 100)
    r.comprobar(mac == 3, "0.36: los segundos de procesador del Mac, también si el contador da la vuelta: \(mac)")
    let medio = PlanPrueba.fraccion(t: 8.5, desde: 0, hasta: 1, segundos: 17)
    let pasado = PlanPrueba.fraccion(t: 30, desde: 1, hasta: 0, segundos: 17)
    let antes = PlanPrueba.fraccion(t: -1, desde: 0, hasta: 1, segundos: 17)
    let z0 = PlanPrueba.zoomEn(t: 0, desde: 8, hasta: 0.1, segundos: 2.5)
    let zMedio = PlanPrueba.zoomEn(t: 1.25, desde: 8, hasta: 0.1, segundos: 2.5)
    let zFin = PlanPrueba.zoomEn(t: 9, desde: 8, hasta: 0.1, segundos: 2.5)
    r.comprobar(abs(medio - 0.5) < 1e-9 && pasado == 0 && antes == 0 && abs(z0 - 8) < 1e-9
                && abs(zMedio - (8 * 0.1).squareRoot()) < 1e-9 && abs(zFin - 0.1) < 1e-9,
                "0.36: las cuentas de cada instante: \(medio), \(pasado), \(zMedio), \(zFin)")
    func racha(_ atascos: Int, _ vueltas: Int, _ peor: Double, _ blanco: Int) -> MesaLectura.ResumenRacha {
        return MesaLectura.ResumenRacha(atascos: atascos, parado: Double(atascos) * 20, peorAtasco: 20 + Double(atascos),
                                        vueltasLargas: vueltas, paradoVueltas: peor, peorVuelta: peor, enBlanco: blanco,
                                        pequenas: 2, buenas: 3, trozos: 0, retenidoMax: 0, pellizco: vueltas > 0)
    }
    var f = MedidaFase(nombre: "alejar")
    f.sumar(racha(1, 2, 120, 0))
    f.sumar(racha(0, 1, 80, 3))
    f.sumar(MesaLectura.ResumenRacha(atascos: 0, parado: 0, peorAtasco: 0, vueltasLargas: 0, paradoVueltas: 0, peorVuelta: 0,
                                     enBlanco: 0, pequenas: 0, buenas: 0, trozos: 0, retenidoMax: 0, pellizco: false,
                                     lentas: 4, lentasAtender: 50, lentasNuestro: 2, lentasDibujo: 1, lentasCA: 20,
                                     lentasOtras: 6))
    f.memoria(huella: 300, enUso: 200, retenido: 50)
    f.memoria(huella: 250, enUso: 260, retenido: 10)
    f.segundos = 7.5
    f.procesador = 3.3
    r.comprobar(f.rachas == 3 && f.atascos == 1 && f.vueltasLargas == 3 && f.peorVuelta == 120 && f.enBlanco == 3
                && f.buenas == 6 && f.huellaMax == 300 && f.enUsoMax == 260 && f.retenidoMax == 50
                && f.lentas == 4 && f.lentasAtender == 50 && f.lentasNuestro == 2 && f.lentasDibujo == 1 && f.lentasCA == 20
                && f.lentasOtras == 6,
                "0.36: lo medido en una fase suma las rachas y se queda con lo más alto de la memoria: \(f)")
    var res = ResultadoPrueba(version: "0.36", lienzo: "de ahora", fecha: "2026-12-11T12-00-00")
    var b = MedidaFase(nombre: "bajar")
    b.procesador = 4.5
    b.memoria(huella: 100, enUso: 120, retenido: 0)
    res.fases = [b, f]
    res.baseEnUso = 180
    res.valida = false
    res.motivo = "el panel no se vio 3.0 s"
    let lineas = res.lineas()
    let resumen = lineas.last ?? ""
    let datos = try? JSONEncoder().encode(res)
    let vuelta = datos.flatMap { try? JSONDecoder().decode(ResultadoPrueba.self, from: $0) }
    r.comprobar(lineas.count == 3 && lineas[0].hasPrefix("prueba fija · bajar: ")
                && resumen.hasPrefix("prueba fija 0.36 (lienzo de ahora): no válida (el panel no se vio 3.0 s)")
                && resumen.contains("procesador 7.8 s") && resumen.contains("en uso máx +260 MB (al empezar 180)")
                && resumen.contains("alejar: vueltas largas 3") && resumen.contains("vueltas de más de un fotograma 4")
                && lineas[1].contains("vueltas de más de un fotograma 4 (atender 50.0 ms, nuestro 2.0 ms, pintar el lienzo 1.0 ms, Core Animation 20.0 ms, lo demás 6.0 ms)")
                && vuelta == res,
                "0.36: el resumen de la prueba fija y su JSON: \(resumen)")
}

/// 0.36.2: la imagen que mejor cabe en una página: la más pequeña que llega sin encogerla más de 4 veces (la pequeña al
/// alejar mucho, no la de 4096 px; la versión pequeña vale siempre, también a ×1 y zoom 0,1); si solo hay más pequeñas, la
/// más grande de ellas; si solo hay demasiado grandes, ninguna
private func probarImagenQueCabe(_ r: inout ResultadoPruebas) {
    let alejar = MesaLectura.mejorQueCabe([4864, 475], necesaria: 200)
    let soloGrande = MesaLectura.mejorQueCabe([4864], necesaria: 200)
    let estirar = MesaLectura.mejorQueCabe([4864, 100], necesaria: 200)
    let acercar = MesaLectura.mejorQueCabe([2800, 475], necesaria: 4864)
    let volver = MesaLectura.mejorQueCabe([4864, 475], necesaria: 2800)
    let justa = MesaLectura.mejorQueCabe([2800, 475], necesaria: 2800)
    let nada = MesaLectura.mejorQueCabe([], necesaria: 2800)
    let pequenaSiempre = MesaLectura.mejorQueCabe([4864, 475], necesaria: 100, pequena: 475)
    let sinPequena = MesaLectura.mejorQueCabe([4864, 475], necesaria: 100)
    r.comprobar(alejar == 475 && soloGrande == nil && estirar == 100 && acercar == 2800 && volver == 4864 && justa == 2800
                && nada == nil && pequenaSiempre == 475 && sinPequena == nil && MesaLectura.encogerMaximo == 4,
                "0.36.2: la imagen que mejor cabe: \(String(describing: alejar)), \(String(describing: soloGrande)), \(String(describing: estirar)), \(String(describing: volver))")
}

/// 0.37: el lienzo por capas: las páginas con vista son las que tocan lo que se ve y media pantalla más arriba y abajo, y es
/// un LienzoLectura (MesaLectura le pone y le pide lo mismo; si no lo fuera, no compilaría). Sin crear vistas: lo de AppKit
/// se ve en el Mac, con la prueba fija. Desde la 0.38, dónde van los trozos y los hallazgos; desde la 0.39, que es el de
/// siempre
private func probarLienzoCapas(_ r: inout ResultadoPruebas) {
    let z = LienzoCapas.zona(visible: CGRect(x: 0, y: 1000, width: 800, height: 600))
    let tipo: LienzoLectura.Type = LienzoCapas.self
    r.comprobar(z == CGRect(x: 0, y: 700, width: 800, height: 1200)
                && ObjectIdentifier(tipo) == ObjectIdentifier(LienzoCapas.self) && LienzoCapas.reservaMaxima > 0,
                "0.37: el lienzo por capas: la zona con vistas \(z)")
    // 0.38: un trozo de 512 px que empieza en el píxel (1024, 512) de una página de 2448 px de ancho a ×2 (sitio de 1224 pt
    // en x 10, y 20): medio punto por píxel. Un hallazgo, en puntos desde la esquina de su página
    let sitioPagina = CGRect(x: 10, y: 20, width: 1224, height: 1584)
    let t = LienzoCapas.sitioTrozo(sitioPagina, ancho: 2448, CGRect(x: 1024, y: 512, width: 512, height: 512))
    let h = LienzoCapas.sitioHallazgo(CGRect(x: 0, y: 900, width: 612, height: 792), CGRect(x: 72, y: 100, width: 40, height: 12))
    r.comprobar(t == CGRect(x: 522, y: 276, width: 256, height: 256) && h == CGRect(x: 72, y: 1000, width: 40, height: 12)
                && LienzoCapas.reservaHallazgosMaxima > 0 && VistaHallazgo.opacidad > 0 && VistaHallazgo.opacidad < 1,
                "0.38: dónde van un trozo y un hallazgo en el lienzo por capas: \(t), \(h)")
    // 0.39: por capas es el de siempre; el de antes, solo si la página lo pide ("ahora")
    r.comprobar(MesaLectura.lienzoPorCapas(nil) && MesaLectura.lienzoPorCapas("capas") && MesaLectura.lienzoPorCapas("")
                && !MesaLectura.lienzoPorCapas("ahora"),
                "0.39: el lienzo por capas, por defecto; el de antes, solo si se pide")
}
