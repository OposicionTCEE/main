// Visor propio de la Mesa · Medidas (main/VISOR.md §9). Desde la 0.15.
//
// El reloj y el formato de los tiempos de las líneas del registro de la Mesa. Hasta la 0.54 traía también las medidas de
// fluidez y memoria de las versiones de prueba (percentiles, rachas de desplazamiento, atascos, vueltas largas del hilo
// principal, la medida de una selección, el acumulador de dibujos del visor de Apple y la memoria del proceso): en la 0.55
// (F5) se quitaron con todo lo de prueba (VISOR.md §1). La memoria del proceso y su desglose solo los usan ya las pruebas
// al instalar (Pruebas/MemoriaPrueba.swift).
// Invariante I2: no depende de TCEE.swift ni de PDFKit; devuelve textos y quien los apunta en el registro es la app.

import Foundation

enum Medidas {
    /// Milisegundos desde que arrancó el Mac: el mismo reloj que NSEvent.timestamp y ProcessInfo.systemUptime, que no salta.
    static func ahora() -> Double {
        return ProcessInfo.processInfo.systemUptime * 1000
    }

    /// Un tiempo con un decimal: «3.1 ms» (con punto: el registro se lee con programas).
    static func ms(_ x: Double) -> String {
        return String(format: "%.1f ms", x)
    }
}
