// Memoria apartada (0.30; de prueba: se quita al decidir qué hacer con ella o, como mucho, en F5; main/VISOR.md §9,
// «Memoria apartada: medida en el Mac»). No es una prueba: la pide el instalador después de las pruebas, con
// `--apartada <pdf> <ajuste>`, tres veces y cada una en un proceso nuevo: con malloc como viene, con MallocLargeCache=0 y con
// MallocSpaceEfficient=1 (los dos piden a malloc que devuelva antes al sistema lo que se suelta; malloc los lee al arrancar
// el proceso, por eso cada medida es un proceso). Dibuja las `paginasApartada` primeras páginas a la escala de leer en una
// pantalla ×2 sin quedarse con las imágenes (como la app al bajar por un libro), cierra el documento y mira cuánta memoria
// queda apartada: la huella del proceso por encima de la de antes de abrirlo, sin nada de PDFium vivo. Solo informa:
// devuelve una línea y no falla nunca.

import Foundation
import CoreGraphics

let paginasApartada = 80
let escalaApartada = 2.6
let esperaApartada: Double = 3          // segundos después de cerrar

/// La línea del registro de una medida: tiempo de dibujo, huella antes, máxima, con el documento abierto, al cerrarlo y a
/// los `esperaApartada` s, y cómo se reparte entonces (malloc en uso, retenida por malloc y anónima fuera de malloc)
func medirApartada(_ url: URL, ajuste: String) -> String {
    let cabeza = "Memoria apartada (\(ajuste)):"
    guard MotorPDFium.disponible else { return "\(cabeza) sin PDFium, no se mide" }
    guard let antes = Medidas.memoriaMB() else { return "\(cabeza) el sistema no da la huella del proceso" }
    let motor = MotorPDFium.compartido
    var maxima = antes
    var abierto = antes
    var dibujadas = 0
    var fallidas = 0
    var ms: Double = 0
    let fallo: String? = motor.esperando { () -> String? in
        let d: DocumentoPDFium
        switch motor.abrir(url) {
        case .failure(let f): return f.description
        case .success(let doc): d = doc
        }
        let n = min(paginasApartada, d.paginas)
        let inicio = Medidas.ahora()
        for p in stride(from: 1, through: n, by: 1) {
            switch d.imagen(pagina: p, escala: escalaApartada) {      // la imagen se suelta aquí mismo
            case .success: dibujadas += 1
            case .failure: fallidas += 1
            }
            if let m = Medidas.memoriaMB() { maxima = max(maxima, m) }
        }
        ms = Medidas.ahora() - inicio
        abierto = Medidas.memoriaMB() ?? abierto
        d.cerrar()
        return nil
    }
    if let f = fallo { return "\(cabeza) no se pudo abrir el PDF (\(f))" }
    let alCerrar = Medidas.memoriaMB() ?? 0
    Thread.sleep(forTimeInterval: esperaApartada)
    guard let luego = Medidas.desglose() else { return "\(cabeza) el sistema no da la huella del proceso al final" }
    let mb = { (x: Double) in String(format: "%.0f", x) }
    let media = dibujadas + fallidas > 0 ? ms / Double(dibujadas + fallidas) : 0
    var linea = "\(cabeza) \(dibujadas) páginas a escala \(escalaApartada) en \(mb(ms)) ms (\(Medidas.ms(media)) por página)"
    if fallidas > 0 { linea += ", \(fallidas) sin dibujar" }
    linea += "; huella \(mb(antes)) MB antes de abrir, hasta \(mb(maxima)) dibujando, \(mb(abierto)) con el documento abierto, "
    linea += "\(mb(alCerrar)) al cerrarlo y \(mb(luego.huella)) a los \(mb(esperaApartada)) s: "
    linea += "apartados \(mb(luego.huella - antes)) MB (malloc en uso \(mb(luego.mallocEnUso)), "
    linea += "retenida \(mb(luego.mallocRetenida)), fuera de malloc \(mb(luego.anonimaFueraDeMalloc)))"
    return linea
}
