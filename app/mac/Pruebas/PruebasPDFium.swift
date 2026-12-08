// Pruebas de app/mac/Visor/Motor.swift: la puerta 0 del visor propio (main/VISOR.md §8 y §10). Desde la 0.16.
//
// El PDF de prueba y lo que debe salir los genera scripts/visor/casos_pdfium.py con el PDFium de la nube, que es la misma
// versión que la app (app/mac/pdfium.conf). Si la app se fabricó sin PDFium (VISOR.md §10), solo se prueba lo que no lo
// necesita y la primera línea del programa lo dice.

import Foundation
import CoreGraphics

/// Un caso de CasosPDFium.swift: una página del PDF de prueba dibujada a una escala, y lo que tiene que dar.
struct CasoPDFium {
    let pagina: Int
    let escala: Double
    let paginas: Int
    let caja: CGRect
    let giro: Int
    let tamano: CGSize
    let letras: Int
    let ancho: Int
    let alto: Int
    let tinta: Double
    let cajaTinta: CGRect
}

func cerca(_ a: CGSize, _ b: CGSize, _ tolerancia: CGFloat) -> Bool {
    return cerca(a.width, b.width, tolerancia) && cerca(a.height, b.height, tolerancia)
}

/// La tinta medida en el Mac puede variar un poco respecto a la de la nube (el suavizado de las letras): un 15 %.
func tintaParecida(_ a: Double, _ b: Double) -> Bool {
    return abs(a - b) <= b * 0.15 + 0.0005
}

func probarPDFium(_ r: inout ResultadoPruebas) {
    // Lo que no necesita PDFium: la cuenta de la tinta, la imagen y las medidas del mapa de bits
    var mapa = [UInt8](repeating: 255, count: 4 * 4 * 3)          // 4×3 píxeles BGRA, todos blancos
    let blanca = MotorPDFium.tinta(mapa, ancho: 4, alto: 3, fila: 16)
    r.comprobar(blanca.fraccion == 0 && blanca.caja == nil, "tinta de una imagen blanca: \(blanca)")
    mapa[1 * 16 + 2 * 4] = 0                                        // el azul del píxel (2, 1)
    let unPixel = MotorPDFium.tinta(mapa, ancho: 4, alto: 3, fila: 16)
    let cajaUno = CGRect(x: 2, y: 1, width: 1, height: 1)
    r.comprobar(abs(unPixel.fraccion - 1.0 / 12.0) < 1e-9 && unPixel.caja == cajaUno, "tinta de un píxel: \(unPixel)")
    mapa[2 * 16 + 0 * 4 + 2] = 249                                  // el rojo del píxel (0, 2): por debajo de 250
    let dos = MotorPDFium.tinta(mapa, ancho: 4, alto: 3, fila: 16)
    r.comprobar(dos.caja == CGRect(x: 0, y: 1, width: 3, height: 2), "tinta de dos píxeles: \(dos)")
    let img = MotorPDFium.imagen(mapa, ancho: 4, alto: 3, fila: 16)
    r.comprobar(img?.width == 4 && img?.height == 3, "imagen de 4×3")
    let normal = MotorPDFium.medidasMapa(CGSize(width: 300, height: 200), escala: 2)
    r.comprobar(normal.ancho == 600 && normal.alto == 400 && normal.escala == 2, "mapa de 300×200 a ×2: \(normal)")
    let enorme = MotorPDFium.medidasMapa(CGSize(width: 3000, height: 1000), escala: 2)
    r.comprobar(enorme.ancho == MotorPDFium.ladoMaximo && enorme.alto == 1365, "mapa de una página enorme: \(enorme)")
    let medio = MotorPDFium.medidasMapa(CGSize(width: 0.5, height: 1.5), escala: 1)
    r.comprobar(medio.ancho == 1 && medio.alto == 2, "redondeo de la mitad hacia arriba: \(medio)")

    guard MotorPDFium.disponible else { return }

    // El PDF de prueba, en un fichero temporal
    guard let datos = Data(base64Encoded: pdfPruebaBase64) else {
        r.comprobar(false, "el PDF de prueba no se puede leer del base64")
        return
    }
    let carpeta = FileManager.default.temporaryDirectory
    let url = carpeta.appendingPathComponent("tcee-prueba-pdfium-\(getpid()).pdf")
    do {
        try datos.write(to: url)
    } catch {
        r.comprobar(false, "no se pudo escribir el PDF de prueba: \(error)")
        return
    }
    defer { try? FileManager.default.removeItem(at: url) }

    for caso in casosPDFium {
        let nombre = "página \(caso.pagina) a ×\(caso.escala)"
        switch MotorPDFium.compartido.dibujarEsperando(url: url, pagina: caso.pagina, escala: caso.escala) {
        case .failure(let fallo):
            r.comprobar(false, "\(nombre): \(fallo)")
        case .success(let p):
            r.comprobar(p.paginas == caso.paginas, "\(nombre): \(p.paginas) páginas, no \(caso.paginas)")
            r.comprobar(cerca(p.caja, caso.caja, 0.01), "\(nombre): caja \(p.caja), no \(caso.caja)")
            r.comprobar(p.giro == caso.giro, "\(nombre): giro \(p.giro), no \(caso.giro)")
            r.comprobar(cerca(p.tamano, caso.tamano, 0.01), "\(nombre): tamaño \(p.tamano), no \(caso.tamano)")
            r.comprobar(p.letras == caso.letras, "\(nombre): \(p.letras) letras, no \(caso.letras)")
            r.comprobar(p.ancho == caso.ancho && p.alto == caso.alto, "\(nombre): mapa \(p.ancho)×\(p.alto), no \(caso.ancho)×\(caso.alto)")
            r.comprobar(tintaParecida(p.tinta, caso.tinta), "\(nombre): tinta \(p.tinta), no \(caso.tinta)")
            if let ct = p.cajaTinta {
                r.comprobar(cerca(ct, caso.cajaTinta, 2), "\(nombre): tinta en \(ct), no en \(caso.cajaTinta)")
            } else {
                r.comprobar(false, "\(nombre): la página sale en blanco")
            }
            // la geometría de la 0.14 con la caja y el giro que da el motor: el mismo tamaño visto que PDFium
            let g = GeometriaPagina(caja: p.caja, giro: p.giro)
            r.comprobar(cerca(g.tamanoVisto, p.tamano, 0.01), "\(nombre): GeometriaPagina da \(g.tamanoVisto) y PDFium \(p.tamano)")
        }
    }

    // Errores: un fichero que no existe y una página que no existe
    let noHay = carpeta.appendingPathComponent("tcee-no-existe-\(getpid()).pdf")
    switch MotorPDFium.compartido.dibujarEsperando(url: noHay) {
    case .failure(.abrir(let codigo)):
        r.comprobar(codigo == errorFicheroQueNoExiste, "abrir un fichero que no existe da el error \(codigo)")
    default:
        r.comprobar(false, "abrir un fichero que no existe tenía que fallar con FPDF_ERR_FILE")
    }
    switch MotorPDFium.compartido.dibujarEsperando(url: url, pagina: 9) {
    case .failure(.pagina(let n)):
        r.comprobar(n == 9, "la página que no existe: \(n)")
    default:
        r.comprobar(false, "la página 9 no existe y tenía que fallar")
    }

    // Con imagen: un CGImage del tamaño del mapa
    if case .success(let p) = MotorPDFium.compartido.dibujarEsperando(url: url, pagina: 1, escala: 1, conImagen: true) {
        r.comprobar(p.imagen?.width == p.ancho && p.imagen?.height == p.alto, "la imagen de la página 1 mide \(p.ancho)×\(p.alto)")
    } else {
        r.comprobar(false, "no se pudo dibujar la página 1 con imagen")
    }

    // Desde muchos hilos a la vez: la cola serie del motor los pone en fila y todos salen bien (I1)
    let grupo = DispatchGroup()
    let candado = NSLock()
    var bien = 0
    for i in 0..<16 {
        grupo.enter()
        MotorPDFium.compartido.dibujar(url: url, pagina: 1 + i % 2, escala: 1) { resultado in
            if case .success = resultado {
                candado.lock()
                bien += 1
                candado.unlock()
            }
            grupo.leave()
        }
    }
    let a_tiempo = grupo.wait(timeout: .now() + 30) == .success
    r.comprobar(a_tiempo && bien == 16, "16 dibujos pedidos a la vez: \(bien) bien\(a_tiempo ? "" : ", y no acabaron en 30 s")")
}
