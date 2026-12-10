// Pruebas de app/mac/Visor/Medidas.swift: percentiles, resúmenes, rachas de desplazamiento, el acumulador de dibujos (también
// desde muchos hilos a la vez), el reloj y la memoria del proceso. Desde la 0.15.

import Foundation

/// a existe y difiere de b en menos de una millonésima (las cuentas en coma flotante no son exactas).
func casiIgual(_ a: Double?, _ b: Double) -> Bool {
    guard let a = a else { return false }
    return abs(a - b) < 1e-6
}

func probarMedidas(_ r: inout ResultadoPruebas) {
    // percentiles: interpolación lineal, como numpy
    let cinco: [Double] = [0, 10, 20, 30, 40]
    r.comprobar(casiIgual(Medidas.percentil(cinco, 50), 20), "percentil 50 de 0…40: \(String(describing: Medidas.percentil(cinco, 50)))")
    r.comprobar(casiIgual(Medidas.percentil(cinco, 95), 38), "percentil 95 de 0…40: \(String(describing: Medidas.percentil(cinco, 95)))")
    r.comprobar(casiIgual(Medidas.percentil(cinco, 0), 0) && casiIgual(Medidas.percentil(cinco, 100), 40), "percentiles 0 y 100 de 0…40")
    r.comprobar(casiIgual(Medidas.percentil([7], 95), 7), "percentil de un solo valor")
    r.comprobar(Medidas.percentil([], 50) == nil, "percentil sin valores")

    // resúmenes para el registro (con punto decimal)
    let resumen = Medidas.resumen([40, 0, 30, 10, 20])
    r.comprobar(resumen == "n=5, p50 20.0 ms, p95 38.0 ms, peor 40.0 ms", "resumen: «\(resumen)»")
    r.comprobar(Medidas.resumen([]) == "n=0", "resumen vacío: «\(Medidas.resumen([]))»")

    // una racha de desplazamiento: un hueco de 68 ms es un tirón
    var s = SesionDesplazamiento(ms: 1000, pagina: 1)
    s.anotar(ms: 1016, pagina: 1)
    s.anotar(ms: 1032, pagina: 2)
    s.anotar(ms: 1100, pagina: 3)
    s.anotar(ms: 1116, pagina: 5)
    r.comprobar(s.cambios == 5 && s.tirones == 1 && s.peorHueco == 68 && s.duracion == 116,
                "racha: \(s.cambios) cambios, \(s.tirones) tirones, peor hueco \(s.peorHueco), duración \(s.duracion)")
    let linea = s.resumen
    r.comprobar(linea == "0.1 s, 5 cambios, peor hueco 68.0 ms, tirones (> 50 ms): 1, páginas 1→5", "racha: «\(linea)»")

    // 0.25: los atascos del hilo principal: una vuelta que llega más de un fotograma (16,7 ms) tarde es un atasco; 16 ms, no
    let v = VigiaAtascos()
    v.reiniciar(ahora: 0)
    for t in [8.0, 16, 50, 58, 100, 108, 132] { v.vuelta(ahora: t) }
    r.comprobar(v.atascos == 2 && v.peor == 34 && v.parado == 60,
                "atascos: \(v.atascos), peor retraso \(v.peor), parado \(v.parado)")
    r.comprobar(v.resumen == "atascos (> 16.7 ms): 2, parado 60.0 ms, peor retraso 34.0 ms", "atascos: «\(v.resumen)»")

    // la medida de una selección
    var m = MedidaSeleccion()
    m.espera = [2, 4]
    m.procesado = [1]
    r.comprobar(m.resumen == "visor n=1, p50 1.0 ms, p95 1.0 ms, peor 1.0 ms; espera del evento n=2, p50 3.0 ms, p95 3.9 ms, peor 4.0 ms",
                "selección: «\(m.resumen)»")

    // el acumulador de dibujos: el primero tras abrir da su línea una sola vez; las miniaturas van aparte
    let a = AcumuladorDibujos()
    a.esperarPrimero(doc: 3, desde: 100)
    let miniatura = a.anotar(ms: 1, escala: 0.2, fin: 120)
    let primero = a.anotar(ms: 5, escala: 2, fin: 150)
    let segundo = a.anotar(ms: 6, escala: 2, fin: 160)
    r.comprobar(miniatura == nil, "una miniatura no cuenta como primer dibujo")
    r.comprobar(primero == "medida primer dibujo doc=3: 50.0 ms desde que se pidió abrir", "primer dibujo: «\(primero ?? "nada")»")
    r.comprobar(segundo == nil, "el primer dibujo se cuenta una sola vez")
    let vaciado = a.vaciar()
    r.comprobar(vaciado.vista == [5, 6] && vaciado.miniaturas == [1], "vaciar: \(vaciado.vista) y \(vaciado.miniaturas)")
    let otraVez = a.vaciar()
    r.comprobar(otraVez.vista.isEmpty && otraVez.miniaturas.isEmpty, "vaciar deja el acumulador vacío")

    // desde muchos hilos a la vez no se pierde ninguno (el cerrojo)
    let muchos = AcumuladorDibujos()
    DispatchQueue.concurrentPerform(iterations: 2000) { i in
        _ = muchos.anotar(ms: Double(i % 7), escala: i % 2 == 0 ? 1 : 0.1, fin: 0)
    }
    let total = muchos.vaciar()
    r.comprobar(total.vista.count == 1000 && total.miniaturas.count == 1000,
                "2000 dibujos desde varios hilos: \(total.vista.count) + \(total.miniaturas.count)")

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

    // 0.24: las imágenes de página van fuera de malloc; el desglose las cuenta en uso y no como «fuera de malloc»
    let ejemplo = Medidas.Desglose(huella: 300, anonima: 250, mallocEnUso: 100, mallocReservada: 120, paginas: 64)
    r.comprobar(ejemplo.enUso == 164 && ejemplo.mallocRetenida == 20 && ejemplo.anonimaFueraDeMalloc == 66
                && ejemplo.resto == 50,
                "desglose 0.24: en uso \(ejemplo.enUso), retenida \(ejemplo.mallocRetenida), " +
                "fuera de malloc \(ejemplo.anonimaFueraDeMalloc), resto \(ejemplo.resto)")
}
