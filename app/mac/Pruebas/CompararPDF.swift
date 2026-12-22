// «pruebas-visor --comparar-pdf a.pdf b.pdf» (0.57, F6; main/VISOR.md §8 y §10b): si dos PDF guardados por los dos caminos
// (mesa_guardar.py y la herramienta en C) salen iguales para PDFium: las mismas marcas, como las lee la lista de la Mesa
// (MotorPDFium.leerMarcas y Marcas.juntar), y el mismo dibujo de cada página tal cual, sin el dibujo de la Mesa
// (MotorPDFium.dibujoTalCual). No prueba nada más: lo lanza scripts/visor/guardar_dos_caminos.py en el Mac, al instalar
// (scripts/instalar_mupdf.sh). Una línea; código de salida 0 si son iguales, 1 si no y 3 si el programa no tiene PDFium.

import Foundation
import CoreGraphics

/// Las páginas y las marcas del documento entero, juntas como en la lista de la Mesa
private func marcasDelDocumento(_ motor: MotorPDFium, _ url: URL) -> Result<(paginas: Int, marcas: [MarcaPDF]), FalloMotor> {
    switch motor.esperando({ motor.leerMarcas(url: url, desde: 1, hasta: 1_000_000) }) {
    case .failure(let f):
        return .failure(f)
    case .success(let t):
        return .success((paginas: t.paginas, marcas: Marcas.juntar(t.marcas)))
    }
}

func compararPDF(_ a: String, _ b: String) -> Int32 {
    guard MotorPDFium.disponible else {
        print("comparar-pdf: sin PDFium, no se puede comparar")
        return 3
    }
    let motor = MotorPDFium.compartido
    let ua = URL(fileURLWithPath: a)
    let ub = URL(fileURLWithPath: b)
    guard case .success(let ma) = marcasDelDocumento(motor, ua), case .success(let mb) = marcasDelDocumento(motor, ub) else {
        print("comparar-pdf: no se pudieron leer las marcas")
        return 1
    }
    guard ma.paginas == mb.paginas, ma.paginas > 0 else {
        print("comparar-pdf: distintos: \(ma.paginas) páginas y \(mb.paginas)")
        return 1
    }
    guard ma.marcas == mb.marcas else {
        print("comparar-pdf: distintos: las marcas que lee la Mesa (\(ma.marcas.count) y \(mb.marcas.count))")
        return 1
    }
    for n in 1...ma.paginas {
        let da = motor.esperando { motor.dibujoTalCual(url: ua, pagina: n, escala: 1.5) }
        let db = motor.esperando { motor.dibujoTalCual(url: ub, pagina: n, escala: 1.5) }
        guard case .success(let x) = da, case .success(let y) = db else {
            print("comparar-pdf: no se pudo dibujar la página \(n)")
            return 1
        }
        if x != y {
            print("comparar-pdf: distintos: el dibujo de la página \(n)")
            return 1
        }
    }
    print("comparar-pdf: iguales (\(ma.paginas) páginas y \(ma.marcas.count) marcas, para PDFium)")
    return 0
}
