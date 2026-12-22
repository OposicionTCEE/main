// Pruebas de app/mac/Visor/Medidas.swift (el reloj) y de la memoria del proceso que usan las pruebas (MemoriaPrueba.swift).
// Desde la 0.15. En la 0.55 (F5) se quitaron con las medidas de prueba de la app las de percentiles, resúmenes, rachas de
// desplazamiento, atascos, la medida de una selección y el acumulador de dibujos del visor de Apple (18 comprobaciones), y
// la del desglose con las imágenes de página vivas, que se fue con `ImagenesVivas`.

import Foundation

func probarMedidas(_ r: inout ResultadoPruebas) {
    // el reloj no va hacia atrás y la memoria se puede leer
    let t1 = Medidas.ahora()
    let t2 = Medidas.ahora()
    r.comprobar(t2 >= t1 && t1 > 0, "reloj: \(t1) y luego \(t2)")
    let memoria = Medidas.memoriaMB() ?? -1
    r.comprobar(memoria > 1 && memoria < 100_000, "memoria del proceso: \(memoria) MB")

    // el desglose de la huella (0.20): con un bloque de 64 MB escrito, malloc tiene que verlo en uso
    let bloque = UnsafeMutableRawPointer.allocate(byteCount: 64 << 20, alignment: 16)
    bloque.initializeMemory(as: UInt8.self, repeating: 1, count: 64 << 20)
    let conBloque = Medidas.desglose()
    bloque.deallocate()
    r.comprobar(conBloque != nil, "desglose de la memoria del proceso")
    if let d = conBloque {
        r.comprobar(d.huella > 1 && d.mallocEnUso >= 64 && d.mallocReservada >= d.mallocEnUso,
                    "desglose con 64 MB en malloc: huella \(d.huella), en uso \(d.mallocEnUso), reservada \(d.mallocReservada)")
        r.comprobar(d.anonima >= 64 && d.resto >= 0 && d.mallocRetenida >= 0 && d.anonimaFueraDeMalloc >= 0,
                    "desglose: la anónima cuenta el bloque (\(d.anonima) MB) y las partes no son negativas")
        let otra = Medidas.memoriaMB() ?? -1
        r.comprobar(abs(otra - d.huella) < 128, "desglose: la huella es la de memoriaMB (\(d.huella) y \(otra), sin el bloque)")
    }
}
