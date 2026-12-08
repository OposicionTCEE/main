// Pruebas al instalar del visor propio de la Mesa (main/VISOR.md §8). Desde la 0.14.
//
// scripts/instalar_app.sh compila este programa con los módulos de app/mac/Visor (nunca con TCEE.swift) y lo corre antes de
// tocar la app instalada: si no compila o termina con código 1, no se instala nada y se queda la versión anterior.
// Contrato con el instalador: la primera línea es «Pruebas del visor: A de T aciertan (…)»; después, un fallo por línea
// (como mucho 30); código de salida 0 si todo acierta y 1 si no. Cada grupo de pruebas vive en su fichero
// (PruebasCoordenadas.swift, PruebasMedidas.swift, PruebasPDFium.swift…) y se llama desde main(). Desde la 0.16 la primera
// línea dice también si el motor se probó con PDFium o si el programa se fabricó sin él.

import Foundation

struct ResultadoPruebas {
    var total = 0
    var aciertos = 0
    var fallos: [String] = []

    mutating func comprobar(_ ok: Bool, _ que: @autoclosure () -> String) {
        total += 1
        if ok { aciertos += 1 } else { fallos.append(que()) }
    }
}

@main
struct PruebasVisor {
    static func main() {
        var r = ResultadoPruebas()
        probarCoordenadas(&r)
        probarMedidas(&r)
        probarPDFium(&r)
        let motor = MotorPDFium.disponible ? "motor probado con PDFium" : "sin PDFium: el motor no se prueba"
        print("Pruebas del visor: \(r.aciertos) de \(r.total) aciertan (casos de \(origenCasosCoordenadas); \(motor))")
        for f in r.fallos.prefix(30) { print("  ✘ \(f)") }
        if r.fallos.count > 30 { print("  … y \(r.fallos.count - 30) fallos más") }
        exit(r.fallos.isEmpty ? 0 : 1)
    }
}
