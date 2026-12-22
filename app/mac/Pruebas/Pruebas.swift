// Pruebas al instalar del visor propio de la Mesa (main/VISOR.md §8). Desde la 0.14.
//
// scripts/instalar_app.sh compila este programa con los módulos de app/mac/Visor (nunca con TCEE.swift) y lo corre antes de
// tocar la app instalada: si no compila o termina con código 1, no se instala nada y se queda la versión anterior.
// Contrato con el instalador: la primera línea es «Pruebas del visor: A de T aciertan (…)»; después, un fallo por línea
// (como mucho 30); código de salida 0 si todo acierta y 1 si no. Cada grupo de pruebas vive en su fichero
// (PruebasCoordenadas.swift, PruebasMedidas.swift, PruebasBusqueda.swift, PruebasPDFium.swift, PruebasMotor.swift y, desde la 0.19,
// PruebasLectura.swift: cupo, disposición y reciclado) y se llama desde main(). Desde
// la 0.16 la primera línea dice también si el motor se probó con PDFium o si el programa se fabricó sin él. Desde la 0.17,
// después de los fallos, la comparación con el corpus del usuario (PruebasCorpus.swift), que solo informa: no cambia el
// código de salida. De la 0.30 a la 0.54, con `--apartada <pdf> <ajuste>` no probaba nada: solo medía la memoria apartada
// (MedidaApartada.swift, de prueba; sin usar desde la 0.32 y quitada en la 0.55, F5). Desde la 0.40, la selección
// (PruebasSeleccion.swift) y, tras la comparación con el corpus, los casos de selección del usuario (seleccion.json), que
// también solo informan. Desde la 0.54, la recarga del PDF cambiado por otro programa (PruebasRecarga.swift). Desde la 0.56, el
// guardado de los temas del Editor (PruebasGuardar.swift: el intercambio de dos ficheros de verdad, en el disco del Mac). Desde
// la 0.57 (F6), por qué camino se guardan las marcas de la Mesa (PruebasGuardarMarcas.swift) y, con `--comparar-pdf a b`, no
// prueba nada: compara con PDFium dos PDF guardados por los dos caminos (CompararPDF.swift; lo lanza el instalador).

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
        let argumentos = CommandLine.arguments
        if argumentos.count == 4 && argumentos[1] == "--comparar-pdf" {
            exit(compararPDF(argumentos[2], argumentos[3]))      // 0.57 (F6): CompararPDF.swift
        }
        var r = ResultadoPruebas()
        probarCoordenadas(&r)
        probarMedidas(&r)
        probarBusqueda(&r)
        probarPDFium(&r)
        probarMotor(&r)
        probarLectura(&r)
        probarSeleccion(&r)     // 0.40
        probarCopiar(&r)        // 0.44
        probarRepetidos(&r)     // 0.45
        probarNotas(&r)         // 0.45.2
        probarClics(&r)         // 0.46
        probarEnlaces(&r)       // 0.47
        probarMarcas(&r)        // 0.48 (F4)
        probarRecarga(&r)       // 0.54
        probarGuardar(&r)       // 0.56 (E1): el guardado del Editor (Visor/GuardarTemas.swift)
        probarGuardarMarcas(&r) // 0.57 (F6): por qué camino se guardan las marcas (Visor/GuardarMarcas.swift)
        let motor = MotorPDFium.disponible ? "motor probado con PDFium" : "sin PDFium: el motor no se prueba"
        print("Pruebas del visor: \(r.aciertos) de \(r.total) aciertan (casos de \(origenCasosCoordenadas); \(motor))")
        for f in r.fallos.prefix(30) { print("  ✘ \(f)") }
        if r.fallos.count > 30 { print("  … y \(r.fallos.count - 30) fallos más") }
        for linea in probarCorpus() { print(linea) }
        for linea in probarSeleccionCorpus() { print(linea) }      // 0.40
        exit(r.fallos.isEmpty ? 0 : 1)
    }
}
