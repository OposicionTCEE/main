// El motor sobre el corpus del usuario (desde la 0.17; main/VISOR.md §8): los PDF de ~/.tcee/corpus comparados con lo que
// dio el PDFium de la nube con esos mismos ficheros (~/.tcee/corpus/motor.json, de scripts/visor/casos_corpus.py; la
// misma versión de PDFium). Solo informa: no cuenta para instalar, porque una diferencia aquí pide mirarla, no dejar la
// app sin PDFium. Un PDF que falta o que ha cambiado (otra suma sha256) se aparta; sin motor.json (otro Mac), no hay nada
// que comparar y el programa no dice nada.
//
// Con fuentes sin incrustar, PDFium usa en la nube su sustituta y en el Mac quizá otra (VISOR.md §10): las cajas de esas
// letras no se comparan, y las diferencias de esas páginas dicen cuántas letras tienen la fuente sin incrustar.

import Foundation
import CoreGraphics
import CryptoKit

struct CorpusMotor: Decodable {
    let creado: String
    let pdfium: String
    let documentos: [DocCorpus]
}

struct DocCorpus: Decodable {
    let id: String
    let fichero: String
    let sha256: String
    let paginas: Int
    let tamanos: [[Double]]
    let muestras: [MuestraCorpus]
}

struct MuestraCorpus: Decodable {
    let pagina: Int
    let caja: [Double]          // x, y, ancho, alto
    let giro: Int
    let letras: Int
    let generadas: Int
    let guiones: Int
    let errores: Int
    let sin_incrustar: Int
    let huella: String
    let ejemplos: [EjemploCorpus]
    let puntos: [PuntoCorpus]
}

struct EjemploCorpus: Decodable {
    let i: Int
    let codigo: UInt32
    let marcas: String
    let caja: [Double]
    let holgada: [Double]
    let origen: [Double]
    let angulo: Float
    let tamano: Double
    let incrustada: Bool
}

struct PuntoCorpus: Decodable {
    let x: Double
    let y: Double
    let t: Double
    let letra: Int              // −1: ninguna
}

private func recuadro(_ v: [Double]) -> CGRect {
    v.count == 4 ? CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) : .null
}

/// Huella de las letras de una página: FNV-1a de 64 bits sobre el código (4 bytes, orden pequeño) y las marcas (1 byte:
/// 1 generada, 2 guion, 4 error de Unicode) de cada letra, en hexadecimal. La misma que casos_corpus.py.
func huellaLetras(_ letras: [LetraPDF]) -> String {
    var h: UInt64 = 0xcbf29ce484222325
    func mezclar(_ b: UInt8) {
        h ^= UInt64(b)
        h = h &* 0x100000001b3
    }
    for l in letras {
        var c = l.codigo
        for _ in 0..<4 {
            mezclar(UInt8(c & 0xff))
            c >>= 8
        }
        var marcas: UInt8 = 0
        if l.generada { marcas |= 1 }
        if l.guion { marcas |= 2 }
        if l.errorUnicode { marcas |= 4 }
        mezclar(marcas)
    }
    return String(format: "%016llx", h)
}

/// sha256 de un fichero, en hexadecimal; nil si no se puede leer.
func sumaFichero(_ url: URL) -> String? {
    guard let f = try? FileHandle(forReadingFrom: url) else { return nil }
    defer { try? f.close() }
    var h = SHA256()
    while let trozo = try? f.read(upToCount: 1 << 20), !trozo.isEmpty {
        h.update(data: trozo)
    }
    return h.finalize().map { String(format: "%02x", $0) }.joined()
}

/// Compara el motor con motor.json y devuelve las líneas que imprime el programa de pruebas (ninguna si no hay corpus).
func probarCorpus() -> [String] {
    let carpeta = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee/corpus")
    guard MotorPDFium.disponible, let datos = try? Data(contentsOf: carpeta.appendingPathComponent("motor.json")) else {
        return []
    }
    let corpus: CorpusMotor
    do {
        corpus = try JSONDecoder().decode(CorpusMotor.self, from: datos)
    } catch {
        return ["Corpus del usuario: no se puede leer motor.json (\(error))"]
    }
    let t0 = Medidas.ahora()
    let motor = MotorPDFium.compartido
    var r = ResultadoPruebas()
    var apartados: [String] = []
    var comparados = 0
    for d in corpus.documentos {
        let url = carpeta.appendingPathComponent(d.fichero)
        guard let suma = sumaFichero(url) else {
            apartados.append("\(d.id) falta")
            continue
        }
        guard suma == d.sha256 else {
            apartados.append("\(d.id) ha cambiado")
            continue
        }
        let abierto = motor.esperando { motor.abrir(url) }
        guard case .success(let doc) = abierto else {
            r.comprobar(false, "\(d.id): \(abierto)")
            continue
        }
        comparados += 1
        r.comprobar(doc.paginas == d.paginas, "\(d.id): \(doc.paginas) páginas, no \(d.paginas)")

        // El tamaño visto de todas las páginas, sin cargarlas
        let tamanos = motor.esperando { (0..<doc.paginas).map { doc.tamano(pagina: $0 + 1) } }
        var malTamano: String? = nil
        for (k, (t, e)) in zip(tamanos, d.tamanos).enumerated() where malTamano == nil {
            let esperado = CGSize(width: e.first ?? -1, height: e.last ?? -1)
            if case .success(let tam) = t, cerca(tam, esperado, 0.01) { continue }
            malTamano = "página \(k + 1): \(t), no \(esperado)"
        }
        r.comprobar(malTamano == nil, "\(d.id): tamaños de las páginas: \(malTamano ?? "")")

        for m in d.muestras {
            let n = "\(d.id) p\(m.pagina)" + (m.sin_incrustar > 0 ? " (\(m.sin_incrustar) letras con la fuente sin incrustar)" : "")
            switch motor.esperando({ doc.texto(pagina: m.pagina) }) {
            case .failure(let fallo):
                r.comprobar(false, "\(n): \(fallo)")
                continue
            case .success(let texto):
                let g = texto.geometria
                r.comprobar(cerca(g.caja, recuadro(m.caja), 0.01) && g.giro == m.giro,
                            "\(n): caja \(g.caja) y giro \(g.giro), no \(m.caja) y \(m.giro)")
                let cuentas = "\(texto.letras.count) letras, \(texto.generadas) generadas, \(texto.guiones) guiones, \(texto.erroresUnicode) errores"
                var cuentasBien = texto.letras.count == m.letras
                cuentasBien = cuentasBien && texto.generadas == m.generadas
                cuentasBien = cuentasBien && texto.guiones == m.guiones
                cuentasBien = cuentasBien && texto.erroresUnicode == m.errores
                r.comprobar(cuentasBien, "\(n): \(cuentas); en la nube \(m.letras), \(m.generadas), \(m.guiones) y \(m.errores)")
                let huella = huellaLetras(texto.letras)
                r.comprobar(huella == m.huella, "\(n): las letras no son las mismas (huella \(huella), no \(m.huella))")
                for e in m.ejemplos {
                    guard e.i < texto.letras.count else {
                        r.comprobar(false, "\(n): no hay letra \(e.i)")
                        continue
                    }
                    let esperada = LetraEsperada(codigo: e.codigo, caja: recuadro(e.caja), holgada: recuadro(e.holgada),
                                                 origen: CGPoint(x: e.origen.first ?? 0, y: e.origen.last ?? 0),
                                                 generada: e.marcas.contains("g"), guion: e.marcas.contains("h"),
                                                 error: e.marcas.contains("e"), angulo: e.angulo, tamano: e.tamano)
                    let dif = diferencias(texto.letras[e.i], esperada, cajas: e.incrustada)
                    r.comprobar(dif.isEmpty, "\(n), letra \(e.i): " + dif.joined(separator: "; "))
                }
            }
            for t in Set(m.puntos.map { $0.t }).sorted() {
                let grupo = m.puntos.filter { $0.t == t }
                let puntos = grupo.map { CGPoint(x: $0.x, y: $0.y) }
                switch motor.esperando({ doc.letras(pagina: m.pagina, en: puntos, tolerancia: CGSize(width: t, height: t)) }) {
                case .failure(let fallo):
                    r.comprobar(false, "\(n): puntos ±\(t): \(fallo)")
                case .success(let res):
                    for (p, i) in zip(grupo, res) {
                        r.comprobar((i ?? -1) == p.letra, "\(n): el punto (\(p.x), \(p.y)) ±\(t) toca la letra \(i ?? -1), no \(p.letra)")
                    }
                }
            }
        }
        motor.esperando { doc.cerrar() }
    }
    let segundos = (Medidas.ahora() - t0) / 1000
    var cabecera = "Corpus del usuario (solo informa; no cuenta para instalar): \(r.aciertos) de \(r.total) coinciden con la nube"
    cabecera += " en \(comparados) documentos"
    if !apartados.isEmpty {
        cabecera += "; apartados: \(apartados.joined(separator: ", "))"
    }
    cabecera += String(format: "; %.1f s", segundos)
    var lineas = [cabecera]
    for f in r.fallos.prefix(15) { lineas.append("  ≠ \(f)") }
    if r.fallos.count > 15 { lineas.append("  … y \(r.fallos.count - 15) diferencias más") }
    return lineas
}
