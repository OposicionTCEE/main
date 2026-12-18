// El motor sobre el corpus del usuario (desde la 0.17; main/VISOR.md §8): los PDF de ~/.tcee/corpus comparados con lo que
// dio el PDFium de la nube con esos mismos ficheros (~/.tcee/corpus/motor.json, de scripts/visor/casos_corpus.py; la
// misma versión de PDFium). Solo informa: no cuenta para instalar, porque una diferencia aquí pide mirarla, no dejar la
// app sin PDFium. Un PDF que falta o que ha cambiado (otra suma sha256) se aparta; sin motor.json (otro Mac), no hay nada
// que comparar y el programa no dice nada. Desde la 0.18 compara también el índice, si tiene texto, los enlaces de las
// páginas de muestra y unas búsquedas sacadas de su texto (los campos nuevos son opcionales: un motor.json anterior vale).
//
// Con fuentes sin incrustar, PDFium usa en la nube su sustituta y en el Mac quizá otra (VISOR.md §10): las cajas de esas
// letras no se comparan, y las diferencias de esas páginas dicen cuántas letras tienen la fuente sin incrustar.
//
// Desde la 0.40, los puntos de cada muestra también con la copia de FPDFText_GetCharIndexAtPos de la selección
// (Seleccion.letraEn, con las letras del Mac) y, aparte, los casos de selección del usuario (seleccion.json, los de
// scripts/visor/seleccion.py) con la regla de la app: `probarSeleccionCorpus`, que también solo informa. Desde la 0.44, en los
// casos que lo traen («copia», escrito por `seleccion.py --escribir-copias` con la copia en Python; nunca en las facturas),
// también lo que se copia (Copiar.swift).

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
    let indice: [EntradaCorpus]?        // desde la 0.18 (un motor.json anterior no los trae: no se comparan)
    let tiene_texto: Bool?
}

struct EntradaCorpus: Decodable {
    let titulo: String
    let nivel: Int
    let pagina: Int             // −1: no lleva a ninguna página
    let x: Double?
    let y: Double?
}

struct EnlaceCorpus: Decodable {
    let caja: [Double]
    let tipo: String            // pagina, uri u otra
    let pagina: Int
    let x: Double?
    let y: Double?
    let texto: String
    let sigue: Bool
}

struct BusquedaCorpus: Decodable {
    let consulta: String
    let total: Int
    let hallazgos: [[Int]]      // primera, última, cuántos recuadros (los 50 primeros)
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
    let enlaces: [EnlaceCorpus]?
    let busquedas: [BusquedaCorpus]?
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

/// Un destino de motor.json (página −1: ninguno) como DestinoPDF.
private func destinoCorpus(_ pagina: Int, _ x: Double?, _ y: Double?) -> DestinoPDF? {
    guard pagina >= 1 else { return nil }
    return DestinoPDF(pagina: pagina, x: x.map { CGFloat($0) }, y: y.map { CGFloat($0) })
}

/// Lo que dice motor.json de un enlace, como AccionEnlace.
private func accionCorpus(_ e: EnlaceCorpus) -> AccionEnlace {
    switch e.tipo {
    case "pagina": return destinoCorpus(e.pagina, e.x, e.y).map { AccionEnlace.pagina($0) } ?? .otra("destino sin página")
    case "uri": return .uri(e.texto)
    default: return .otra(e.texto)
    }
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

        // El índice entero y si tiene texto (0.18)
        if let esperado = d.indice {
            switch motor.esperando({ doc.indice() }) {
            case .failure(let fallo):
                r.comprobar(false, "\(d.id): índice: \(fallo)")
            case .success(let entradas):
                var mal: String? = nil
                if entradas.count != esperado.count { mal = "\(entradas.count) entradas, no \(esperado.count)" }
                for (i, (e, x)) in zip(entradas, esperado).enumerated() where mal == nil {
                    let destino = destinoCorpus(x.pagina, x.x, x.y)
                    if e.titulo != x.titulo || e.nivel != x.nivel || !mismoDestino(e.destino, destino) {
                        mal = "entrada \(i): \(e), no «\(x.titulo)» (nivel \(x.nivel), página \(x.pagina))"
                    }
                }
                r.comprobar(mal == nil, "\(d.id): índice: \(mal ?? "")")
            }
        }
        if let esperado = d.tiene_texto {
            let tiene = motor.esperando { doc.tieneTexto() }
            if case .success(let t) = tiene {
                r.comprobar(t == esperado, "\(d.id): tieneTexto da \(t)")
            } else {
                r.comprobar(false, "\(d.id): tieneTexto: \(tiene)")
            }
        }

        for m in d.muestras {
            let n = "\(d.id) p\(m.pagina)" + (m.sin_incrustar > 0 ? " (\(m.sin_incrustar) letras con la fuente sin incrustar)" : "")
            var letrasMuestra: [LetraPDF] = []      // 0.40: para la copia de la selección
            switch motor.esperando({ doc.texto(pagina: m.pagina) }) {
            case .failure(let fallo):
                r.comprobar(false, "\(n): \(fallo)")
                continue
            case .success(let texto):
                letrasMuestra = texto.letras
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
                for b in m.busquedas ?? [] {
                    let hallados = Busqueda.buscar(b.consulta, en: texto)
                    let obtenido = hallados.prefix(50).map { [$0.primera, $0.ultima, $0.cajas.count] }
                    r.comprobar(hallados.count == b.total && obtenido == b.hallazgos,
                                "\(n): «\(b.consulta)» da \(hallados.count) hallazgos \(Array(obtenido.prefix(3))), no \(b.total) \(Array(b.hallazgos.prefix(3)))")
                }
            }
            if let esperados = m.enlaces {
                switch motor.esperando({ doc.enlaces(pagina: m.pagina) }) {
                case .failure(let fallo):
                    r.comprobar(false, "\(n): enlaces: \(fallo)")
                case .success(let lista):
                    var mal: String? = nil
                    if lista.count != esperados.count { mal = "\(lista.count) enlaces, no \(esperados.count)" }
                    for (i, (e, x)) in zip(lista, esperados).enumerated() where mal == nil {
                        let bien = cerca(e.caja, recuadro(x.caja), 0.01) && mismaAccion(e.accion, accionCorpus(x)) && e.seSigue == x.sigue
                        if !bien { mal = "enlace \(i): \(e), no \(x.tipo) \(x.texto) \(x.pagina)" }
                    }
                    r.comprobar(mal == nil, "\(n): enlaces: \(mal ?? "")")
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
            // 0.40: los mismos puntos con la copia de la selección, que no pregunta a PDFium
            for p in m.puntos {
                let i = Seleccion.letraEn(CGPoint(x: p.x, y: p.y), letras: letrasMuestra, tolerancia: CGFloat(p.t))
                r.comprobar((i ?? -1) == p.letra,
                            "\(n): con la copia de la selección, el punto (\(p.x), \(p.y)) ±\(p.t) toca la letra \(i ?? -1), no \(p.letra)")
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

// MARK: - Selección (0.40)

/// El texto como lo compara seleccion.py (junta): sin la marca del guion de fin de renglón (U+FFFE, con el salto que la siga)
/// ni la letra 0, y con los blancos juntos en un espacio
func juntaSeleccion(_ s: String) -> String {
    let t = s.replacingOccurrences(of: "\u{FFFE}\r\n", with: "").replacingOccurrences(of: "\u{FFFE}", with: "")
        .replacingOccurrences(of: "\u{0}", with: "")
    return t.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
}

/// Las palabras de una página como seleccion.py (Pagina.palabras): tramos de letras sin blancos ni la letra 0, en el orden
/// de PDFium, con su primera y su última letra; su texto, sin el guion de fin de renglón (la palabra partida va entera)
private func palabrasCaso(_ letras: [LetraPDF]) -> [(a: Int, b: Int, texto: String)] {
    var res: [(a: Int, b: Int, texto: String)] = []
    var inicio: Int? = nil
    for i in 0...letras.count {
        var separa = true
        if i < letras.count {
            separa = letras[i].codigo == 0 || Seleccion.esBlanco(letras[i])
        }
        if separa {
            if let a = inicio {
                var v = String.UnicodeScalarView()
                for j in a..<i where letras[j].codigo != 2 {
                    if let e = letras[j].escalar { v.append(e) }
                }
                res.append((a: a, b: i - 1, texto: String(v)))
                inicio = nil
            }
        } else if inicio == nil {
            inicio = i
        }
    }
    return res
}

private func centroCaja(_ c: CGRect) -> CGPoint {
    return CGPoint(x: c.midX, y: c.midY)
}

/// El punto de un extremo de un caso de seleccion.json, como seleccion.py (punto): [x, y] o una palabra ({palabra, n (la
/// enésima) o cerca [x, y] (la más cercana), borde: inicio, fin o centro}); nil si no está la palabra
private func puntoCaso(_ ancla: Any?, _ t: TextoPagina) -> CGPoint? {
    if let xy = ancla as? [Any], xy.count == 2, let x = (xy[0] as? NSNumber)?.doubleValue, let y = (xy[1] as? NSNumber)?.doubleValue {
        return CGPoint(x: x, y: y)
    }
    guard let d = ancla as? [String: Any], let palabra = d["palabra"] as? String else { return nil }
    let hallados = palabrasCaso(t.letras).filter { $0.texto == palabra }
    guard !hallados.isEmpty else { return nil }
    var elegida = hallados[0]
    if let cerca = d["cerca"] as? [Any], cerca.count == 2,
       let cx = (cerca[0] as? NSNumber)?.doubleValue, let cy = (cerca[1] as? NSNumber)?.doubleValue {
        func distancia(_ h: (a: Int, b: Int, texto: String)) -> Double {
            let c = centroCaja(t.letras[h.a].caja)
            return hypot(Double(c.x) - cx, Double(c.y) - cy)
        }
        for h in hallados where distancia(h) < distancia(elegida) { elegida = h }
    } else {
        let n = (d["n"] as? NSNumber)?.intValue ?? 1
        guard n >= 1, n <= hallados.count else { return nil }
        elegida = hallados[n - 1]
    }
    switch d["borde"] as? String ?? "inicio" {
    case "inicio":
        return centroCaja(t.letras[elegida.a].caja)
    case "fin":
        return centroCaja(t.letras[elegida.b].caja)
    default:
        let cajas = t.letras[elegida.a...elegida.b].map { $0.caja }
        let x0 = cajas.map { $0.minX }.min() ?? 0
        let x1 = cajas.map { $0.maxX }.max() ?? 0
        let y0 = cajas.map { $0.minY }.min() ?? 0
        let y1 = cajas.map { $0.maxY }.max() ?? 0
        return CGPoint(x: (x0 + x1) / 2, y: (y0 + y1) / 2)
    }
}

/// 0.40: los casos de selección del usuario (~/.tcee/corpus/seleccion.json) con la regla de la app (Seleccion.swift) y las
/// letras del motor del Mac: lo que queda seleccionado (comparado como seleccion.py) y, si el caso lo dice, cuántos recuadros
/// se pintan. Desde la 0.41, con la regla de columnas (la franja, dentro de una página). Solo informa; sin seleccion.json o
/// sin PDFium, nada.
func probarSeleccionCorpus() -> [String] {
    let carpeta = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".tcee/corpus")
    guard MotorPDFium.disponible,
          let datosCasos = try? Data(contentsOf: carpeta.appendingPathComponent("seleccion.json")),
          let datosCorpus = try? Data(contentsOf: carpeta.appendingPathComponent("corpus.json")) else { return [] }
    guard let jc = (try? JSONSerialization.jsonObject(with: datosCasos)) as? [String: Any],
          let casos = jc["casos"] as? [[String: Any]],
          let jd = (try? JSONSerialization.jsonObject(with: datosCorpus)) as? [String: Any],
          let documentos = jd["documentos"] as? [[String: Any]] else {
        return ["Selección en el corpus: no se pueden leer seleccion.json o corpus.json"]
    }
    var ficheros: [String: String] = [:]
    for d in documentos {
        if let id = d["id"] as? String, let f = d["fichero"] as? String { ficheros[id] = f }
    }
    let t0 = Medidas.ahora()
    let motor = MotorPDFium.compartido
    var abiertos: [String: DocumentoPDFium] = [:]
    var textos: [String: TextoPagina] = [:]
    var aciertos = 0
    var conocidos = 0
    var mal: [String] = []
    var faltan: [String] = []
    var copias = 0          // 0.44: casos con «copia»
    var copiasBien = 0
    for c in casos {
        let id = c["id"] as? String ?? "?"
        let conocido = (c["estado"] as? String) == "conocido"
        guard let docId = c["doc"] as? String, let fichero = ficheros[docId] else {
            faltan.append("\(id) (documento)")
            continue
        }
        var abierto = abiertos[docId]
        if abierto == nil, case .success(let d) = motor.esperando({ motor.abrir(carpeta.appendingPathComponent(fichero)) }) {
            abierto = d
            abiertos[docId] = d
        }
        guard let doc = abierto else {
            faltan.append("\(id) (no se abre \(fichero))")
            continue
        }
        func pagina(_ k: Int) -> TextoPagina? {
            let clave = "\(docId):\(k)"
            if let t = textos[clave] { return t }
            guard case .success(let t) = motor.esperando({ doc.texto(pagina: k) }) else { return nil }
            textos[clave] = t
            return t
        }
        let pg = (c["pagina"] as? NSNumber)?.intValue ?? 1
        func paginaDe(_ a: Any?) -> Int { ((a as? [String: Any])?["pagina"] as? NSNumber)?.intValue ?? pg }
        let hastaCaso = c["hasta"] ?? c["desde"]       // 0.46: un clic (doble o triple) sin arrastrar
        let k0 = paginaDe(c["desde"])
        let k1 = paginaDe(hastaCaso)
        guard let ta = pagina(k0), let tb = pagina(k1), let p0 = puntoCaso(c["desde"], ta), let p1 = puntoCaso(hastaCaso, tb) else {
            faltan.append("\(id) (página o palabra)")
            continue
        }
        guard let a = Seleccion.letra(en: p0, letras: ta.letras), let b = Seleccion.letra(en: p1, letras: tb.letras) else {
            if conocido { conocidos += 1 } else { mal.append("\(id): ninguna letra en los puntos") }
            continue
        }
        var ancla = LetraDePagina(pagina: k0, indice: a.indice)
        var foco = LetraDePagina(pagina: k1, indice: b.indice)
        let clics = (c["clics"] as? NSNumber)?.intValue ?? 1
        if clics >= 2 {
            // 0.46: por palabras (doble clic) o por párrafos (triple), como en la app (MesaLectura, Clics.swift)
            let u: UnidadSeleccion = clics == 2 ? .palabra : .parrafo
            func unidad(_ t: TextoPagina, _ r: (indice: Int, como: String)) -> ClosedRange<Int>? {
                if r.como.hasPrefix("la más cercana") { return nil }
                return Clics.unidad(u, letras: t.letras, trozos: Seleccion.trozos(t.letras), r.indice)
            }
            guard let ua = unidad(ta, a) else {
                let espera = c["espera"] as? String ?? ""
                if espera.isEmpty {
                    aciertos += 1
                } else if conocido {
                    conocidos += 1
                } else {
                    mal.append("\(id): no sale nada (ahí no hay \(u.rawValue)), espera «\(String(juntaSeleccion(espera).prefix(60)))»")
                }
                continue
            }
            let uf = unidad(tb, b) ?? (b.indice...b.indice)
            let e = Clics.extremos(ancla: (pagina: k0, rango: ua), foco: (pagina: k1, rango: uf))
            ancla = e.ancla
            foco = e.foco
        }
        var s = SeleccionTexto(ancla: ancla, foco: foco)
        if s.desde.pagina == s.hasta.pagina { s.franja = Seleccion.franja(de: s, trozos: Seleccion.trozos(ta.letras)) }
        // 0.45: entre páginas, sin las cabeceras, los pies ni los números de página (Repetidos.swift), como al copiar en la app;
        // 0.45.2, las notas al pie al final de lo copiado (Notas.swift)
        let entre = s.desde.pagina != s.hasta.pagina
        var bordesCaso: [Int: BordesPagina] = [:]
        func bordes(_ k: Int) -> BordesPagina {
            if let b = bordesCaso[k] { return b }
            var b = BordesPagina(franjas: [], artefactos: IndexSet())
            if case .success(let r) = motor.esperando({ doc.textoYArtefactos(pagina: k) }) {
                b = BordesPagina(franjas: Repetidos.franjas(r.texto), artefactos: r.artefactos)
            }
            bordesCaso[k] = b
            return b
        }
        var partes: [String] = []
        var trozos = 0
        var paraCopiar: [(letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet, notas: IndexSet)] = []
        var mover = true
        for k in s.paginas {
            guard let t = pagina(k), let tramo = s.tramo(pagina: k, cuantas: t.letras.count) else { continue }
            let tr = Seleccion.trozos(t.letras)
            // 0.45.2: lo repetido de cada página, también con lo seleccionado en una sola, para las notas al pie
            let propios = bordes(k).artefactos
            let rangos = Repetidos.deLaPagina(k, paginas: doc.paginas, franjas: { bordes($0).franjas }, artefactos: propios)
            let quitar = entre ? Repetidos.quitar(rangos, pagina: k, desde: s.desde, hasta: s.hasta) : IndexSet()
            var repetido = IndexSet()
            for x in rangos { repetido.insert(integersIn: x) }
            let notas = Notas.dePagina(letras: t.letras, trozos: tr, fuera: repetido)
            if k == s.desde.pagina && notas.contains(s.desde.indice) { mover = false }
            let sel = Seleccion.pagina(letras: t.letras, trozos: tr, tramo: tramo, franja: s.franja, quitar: quitar)
            let elegidas = Seleccion.seleccionadas(tramo: tramo, fuera: sel.fuera, trozos: tr).subtracting(quitar)
            partes.append(Seleccion.texto(t.letras, indices: elegidas))
            paraCopiar.append((letras: t.letras, trozos: tr, dentro: elegidas, notas: notas))
            trozos += sel.cajas.count
        }
        if let copia = c["copia"] as? String {          // 0.44; desde la 0.45.2, con las notas al final
            copias += 1
            let hecha = Notas.copiar(paginas: paraCopiar, mover: mover).texto
            if hecha == copia {
                copiasBien += 1
            } else {
                mal.append("\(id): copia «\(String(hecha.prefix(100)).debugDescription)», espera «\(String(copia.prefix(100)).debugDescription)»")
            }
        }
        let sale = partes.joined(separator: "\n")
        let espera = c["espera"] as? String ?? ""
        let exacto = (c["exacto"] as? Bool) == true
        var bien = exacto ? (sale == espera) : (juntaSeleccion(sale) == juntaSeleccion(espera))
        let trozosEsperados = (c["trozos"] as? NSNumber)?.intValue
        if let tz = trozosEsperados, tz != trozos { bien = false }
        if bien {
            aciertos += 1
        } else if conocido {
            conocidos += 1
        } else {
            var linea = "\(id): sale «\(String(juntaSeleccion(sale).prefix(120)))», espera «\(String(juntaSeleccion(espera).prefix(120)))»"
            linea += "; \(trozos) recuadros" + (trozosEsperados.map { " (espera \($0))" } ?? "")
            mal.append(linea)
        }
    }
    for d in abiertos.values { motor.esperando { d.cerrar() } }
    var cabecera = "Selección en el corpus (solo informa; regla de la 0.41, con columnas): \(aciertos) de \(casos.count) casos aciertan"
    if copias > 0 { cabecera += "; copiar (0.44): \(copiasBien) de \(copias)" }
    if conocidos > 0 { cabecera += "; \(conocidos) fallos conocidos" }
    if !faltan.isEmpty { cabecera += "; sin probar: " + faltan.joined(separator: ", ") }
    cabecera += String(format: "; %.1f s", (Medidas.ahora() - t0) / 1000)
    var lineas = [cabecera]
    for m in mal.prefix(10) { lineas.append("  ✘ " + m) }
    if mal.count > 10 { lineas.append("  … y \(mal.count - 10) más") }
    return lineas
}
