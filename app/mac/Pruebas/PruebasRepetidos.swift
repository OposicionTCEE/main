// Pruebas de las cabeceras, los pies y los números de página al pasar de una página a otra (desde la 0.45; main/VISOR.md §7,
// «Cabeceras y pies (0.45)», y §8): Repetidos.swift con renglones hechos a mano (lo que tiene que dar sale de
// scripts/visor/seleccion_regla.py con esas mismas letras: la máscara, los rótulos, las franjas, lo repetido en las vecinas,
// la excepción de donde empieza o acaba lo seleccionado y la copia de dos páginas sin cabecera ni pie; desde la 0.45.1, la
// clave, el parecido, la cabecera de un escaneado, el alto en lo parecido y el bloque de un rótulo) y, con PDFium, los
// artefactos de un PDF etiquetado hecho a mano (su cabecera, marcada /Artifact) y de uno sin etiquetar (ninguno).

import Foundation
import CoreGraphics

let pdfArtefactoBase64 = ""
    + "JVBERi0xLjQKMSAwIG9iago8PCAvVHlwZSAvQ2F0YWxvZyAvUGFnZXMgMiAwIFIgPj4KZW5kb2JqCjIgMCBvYmoKPDwgL1R5cGUg"
    + "L1BhZ2VzIC9LaWRzIFszIDAgUl0gL0NvdW50IDEgPj4KZW5kb2JqCjMgMCBvYmoKPDwgL1R5cGUgL1BhZ2UgL1BhcmVudCAyIDAg"
    + "UiAvTWVkaWFCb3ggWzAgMCA2MDAgODAwXSAvQ29udGVudHMgNCAwIFIgL1Jlc291cmNlcyA8PCAvRm9udCA8PCAvRjEgNSAwIFIg"
    + "Pj4gPj4gPj4KZW5kb2JqCjQgMCBvYmoKPDwgL0xlbmd0aCAxMTcgPj4Kc3RyZWFtCi9BcnRpZmFjdCA8PC9UeXBlIC9QYWdpbmF0"
    + "aW9uPj4gQkRDIEJUIC9GMSAxMCBUZiA1MCA3NjAgVGQgKENhYmVjZXJhKSBUaiBFVCBFTUMKQlQgL0YxIDEyIFRmIDUwIDQwMCBU"
    + "ZCAoVGV4dG8pIFRqIEVUCmVuZHN0cmVhbQplbmRvYmoKNSAwIG9iago8PCAvVHlwZSAvRm9udCAvU3VidHlwZSAvVHlwZTEgL0Jh"
    + "c2VGb250IC9IZWx2ZXRpY2EgPj4KZW5kb2JqCnhyZWYKMCA2CjAwMDAwMDAwMDAgNjU1MzUgZiAKMDAwMDAwMDAwOSAwMDAwMCBu"
    + "IAowMDAwMDAwMDU4IDAwMDAwIG4gCjAwMDAwMDAxMTUgMDAwMDAgbiAKMDAwMDAwMDI0MSAwMDAwMCBuIAowMDAwMDAwNDA4IDAw"
    + "MDAwIG4gCnRyYWlsZXIKPDwgL1NpemUgNiAvUm9vdCAxIDAgUiA+PgpzdGFydHhyZWYKNDc4CiUlRU9GCg=="

/// Una página de 600 × 800 hecha a mano: la cabecera arriba (en `yCabecera`), el cuerpo a media altura y el pie abajo
private func paginaR(_ cabecera: String, _ yCabecera: CGFloat, _ pie: String, _ yPie: CGFloat) -> [LetraPDF] {
    return renglonC(cabecera, y: yCabecera) + renglonC("Texto del cuerpo", y: 400) + renglonC(pie, y: yPie)
}

/// Sus renglones de las franjas, como en la app (Repetidos.franjas con la caja de la página)
private func franjasR(_ letras: [LetraPDF], giro: Int = 0) -> [RenglonFranja] {
    let renglones = Copiar.renglones(letras, trozos: Seleccion.trozos(letras))
    return Repetidos.franjas(letras: letras, renglones: renglones, caja: CGRect(x: 0, y: 0, width: 600, height: 800), giro: giro)
}

func probarRepetidos(_ r: inout ResultadoPruebas) {
    // la máscara: las cifras, #; minúsculas; blancos juntados
    let m1 = Repetidos.mascara("Pág. 12 de 30")
    let m2 = Repetidos.mascara("  BANCO  DE ESPAÑA 2024\t")
    let m3 = Repetidos.mascara("Ⅻ 1٣")
    r.comprobar(m1 == "pág. # de #" && m2 == "banco de españa #" && m3 == "ⅻ #",
                "0.45: la máscara para comparar renglones (\(m1.debugDescription), \(m2.debugDescription), \(m3.debugDescription))")
    // los rótulos de figuras y tablas no son cabeceras
    let rotulos = ["Gráfico 3. Paro", "Fig. 2", "Table", "TABLA 1", "Box 2", "Recuadro", "Mapa: x", "Figura"]
    let noRotulos = ["Gráficos y tablas", "Tablet", "Boxes", "figuras", "Informe anual"]
    r.comprobar(rotulos.allSatisfy { Repetidos.esRotulo($0) } && !noRotulos.contains { Repetidos.esRotulo($0) },
                "0.45: los rótulos de figuras y tablas (\(rotulos.filter { !Repetidos.esRotulo($0) }), \(noRotulos.filter { Repetidos.esRotulo($0) }))")
    // las franjas: la cabecera y el pie, sin el rótulo de arriba ni el cuerpo; con la página girada, nada
    let letras = renglonC("Informe anual 2024", y: 770) + renglonC("Grafico 3. Paro", y: 740) + renglonC("Texto del cuerpo", y: 400)
        + renglonC("Pagina 12", y: 20)
    let f = franjasR(letras)
    r.comprobar(f == [RenglonFranja(arriba: true, mascara: "informe anual #", clave: "informeanual#", y: 767, alto: 12,
                                    tolerancia: 20, primera: 0, ultima: 17),
                      RenglonFranja(arriba: false, mascara: "pagina #", clave: "pagina#", y: 17, alto: 12, tolerancia: 20,
                                    primera: 55, ultima: 63)]
                && franjasR(letras, giro: 90).isEmpty,
                "0.45: los renglones de las franjas de arriba y abajo, sin el rótulo (\(f))")
    // lo repetido en las vecinas: con otra cifra y medio punto más arriba, sí; 26 puntos más arriba (más que el 2,5 % de la
    // página, 20, desde la 0.45.1) u otro texto, no
    let paginas = [1: paginaR("Informe anual 2024", 770, "Pagina 12", 20), 2: paginaR("Informe anual 2025", 770.5, "Pagina 13", 20),
                   3: paginaR("Informe anual 2024", 796, "Otra cosa", 20)]
    var memo: [Int: [RenglonFranja]] = [:]
    func franjasDe(_ p: Int) -> [RenglonFranja] {
        if let ya = memo[p] { return ya }
        let fr = paginas[p].map { franjasR($0) } ?? []
        memo[p] = fr
        return fr
    }
    let d1 = Repetidos.deLaPagina(1, paginas: 3, franjas: { franjasDe($0) }, artefactos: IndexSet())
    let d2 = Repetidos.deLaPagina(2, paginas: 3, franjas: { franjasDe($0) }, artefactos: IndexSet())
    let d3 = Repetidos.deLaPagina(3, paginas: 3, franjas: { franjasDe($0) }, artefactos: IndexSet(integersIn: 4...6))
    r.comprobar(d1 == [0...17, 38...46] && d2 == [0...17, 38...46] && d3 == [4...6],
                "0.45: la cabecera y el pie repetidos en las vecinas, y los artefactos (\(d1), \(d2), \(d3))")
    // se quitan solo entre páginas, y nunca el renglón donde empieza o acaba lo seleccionado
    let rangos = [0...17, 37...45]
    func letraP(_ p: Int, _ i: Int) -> LetraDePagina { LetraDePagina(pagina: p, indice: i) }
    let q1 = Repetidos.quitar(rangos, pagina: 1, desde: letraP(1, 3), hasta: letraP(2, 5))
    let q2 = Repetidos.quitar(rangos, pagina: 2, desde: letraP(1, 3), hasta: letraP(2, 5))
    let q3 = Repetidos.quitar(rangos, pagina: 1, desde: letraP(1, 40), hasta: letraP(2, 5))
    let q4 = Repetidos.quitar(rangos, pagina: 1, desde: letraP(1, 3), hasta: letraP(1, 50))
    r.comprobar(q1 == IndexSet(integersIn: 37...45) && q2 == IndexSet(integersIn: 37...45) && q3 == IndexSet(integersIn: 0...17)
                && q4.isEmpty,
                "0.45: entre páginas se quitan, salvo donde empieza o acaba lo seleccionado; en una sola página, nada (\(Repetidos.tramos(q1)), \(Repetidos.tramos(q2)), \(Repetidos.tramos(q3)), \(Repetidos.tramos(q4)))")
    var suelto = IndexSet(integersIn: 1...3)
    suelto.insert(7)
    suelto.insert(integersIn: 9...10)
    r.comprobar(Repetidos.tramos(suelto) == [1...3, 7...7, 9...10], "0.45: índices seguidos, en tramos (\(Repetidos.tramos(suelto)))")
    // copiar de la página 1 (desde la letra 20) a la 2 (hasta la 30): sin cabecera ni pie, y el párrafo sigue
    let desde = letraP(1, 20)
    let hasta = letraP(2, 30)
    var paraCopiar: [(letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet)] = []
    var pintados: [Int] = []
    for p in 1...2 {
        guard let l = paginas[p] else { continue }
        let tramo = p == 1 ? 20...(l.count - 1) : 0...30
        let tr = Seleccion.trozos(l)
        let q = Repetidos.quitar(p == 1 ? d1 : d2, pagina: p, desde: desde, hasta: hasta)
        let sel = Seleccion.pagina(letras: l, trozos: tr, tramo: tramo, franja: nil, quitar: q)
        pintados.append(sel.cajas.count)
        paraCopiar.append((letras: l, trozos: tr, dentro: Seleccion.seleccionadas(tramo: tramo, fuera: sel.fuera, trozos: tr).subtracting(q)))
    }
    let c = Copiar.texto(paginas: paraCopiar)
    r.comprobar(c.texto == "Texto del cuerpo Texto del c" && c.cuentas.juntados == 1 && pintados == [1, 1],
                "0.45: copiar de una página a otra sin la cabecera ni el pie (\(c.texto.debugDescription), \(pintados) recuadros)")
    // 0.45.1: la clave y el parecido
    let k1 = Repetidos.clave(Repetidos.mascara("8 ECO NOM ICS OF MONETA RY UNION"))
    let s1 = Repetidos.parecido("#thecostsofacommoncurrency", "lthecostsofacommoncurrency")
    r.comprobar(k1 == "#economicsofmonetaryunion" && abs(s1 - 25.0 / 26.0) < 1e-12 && Repetidos.parecido("", "a") == 0
                && Repetidos.parecido("abc", "abc") == 1 && Repetidos.parecido("abcd", "abxd") == 0.75,
                "0.45.1: la clave sin blancos ni signos y el parecido (\(k1.debugDescription), \(s1))")
    // 0.45.1: la cabecera de un escaneado, con otros blancos y 9 puntos más abajo; con un error del OCR; y un título
    // parecido, con otro alto (no) y con el mismo (sí)
    let ra = renglonC("8 ECO NOM ICS OF MONETA RY UNION", y: 780) + renglonC("Texto del cuerpo", y: 400)
    let rb = renglonC("10 ECONOMICS OF MONETARY UNION", y: 771) + renglonC("Otro texto", y: 400)
    let rc = renglonC("THE C0STS OF A COMMON CURRENCY", y: 782) + renglonC("Mas texto", y: 400)
    let rd = renglonC("THE COSTS OF A COMMON CURRENCY", y: 782) + renglonC("Y mas", y: 400)
    let re = renglonC("LOS EFECTOS DEL SALARIO MINIMO INTERPROFESIONAL EN EL EMPLEO", y: 760, alto: 9) + renglonC("Cuerpo", y: 400)
    let rf = renglonC("LOS EFECTOS DEL SALARIO MINIMO INTERPROFESIONAL", y: 760, alto: 13.3) + renglonC("Cuerpo dos", y: 400)
    let rg = renglonC("LOS EFECTOS DEL SALARIO MINIMO INTERPROFESIONAL", y: 760, alto: 9) + renglonC("Cuerpo dos", y: 400)
    let ab = Repetidos.repetidos(franjasR(ra), vecinas: [franjasR(rb)])
    let ba = Repetidos.repetidos(franjasR(rb), vecinas: [franjasR(ra)])
    let cd = Repetidos.repetidos(franjasR(rc), vecinas: [franjasR(rd)])
    let ef = Repetidos.repetidos(franjasR(re), vecinas: [franjasR(rf)])
    let eg = Repetidos.repetidos(franjasR(re), vecinas: [franjasR(rg)])
    r.comprobar(ab == [0...31] && ba == [0...29] && cd == [0...29] && ef.isEmpty && eg == [0...59],
                "0.45.1: la cabecera de un escaneado (otros blancos, 9 puntos más abajo, un error del OCR) y lo parecido solo con el mismo alto (\(ab), \(ba), \(cd), \(ef), \(eg))")
    // 0.45.1: el título justo debajo de «Recuadro 1» es del rótulo y no cuenta; más lejos, sí
    let bloque = renglonC("Informe anual 2024", y: 790) + renglonC("Recuadro 1", y: 770) + renglonC("Titulo del recuadro", y: 758)
        + renglonC("Texto del cuerpo", y: 400)
    let lejos = renglonC("Informe anual 2024", y: 790) + renglonC("Recuadro 1", y: 770) + renglonC("Titulo lejos", y: 730)
        + renglonC("Texto del cuerpo", y: 400)
    let mb = franjasR(bloque).map { $0.mascara }
    let ml = franjasR(lejos).map { $0.mascara }
    r.comprobar(mb == ["informe anual #"] && ml == ["informe anual #", "titulo lejos"],
                "0.45.1: el bloque de un rótulo se queda con él (\(mb), \(ml))")
    var cuentas = CuentasCopia()
    cuentas.quitados = 3
    r.comprobar(Copiar.linea(cuentas, caracteres: 0).contains("cabeceras y pies quitados 3"),
                "0.45: el registro de copiar cuenta las cabeceras y los pies quitados")
    probarRepetidosConPDFium(&r)
}

/// Con PDFium: los artefactos de un PDF etiquetado hecho a mano (la cabecera, «Cabecera», dentro de /Artifact BDC … EMC:
/// sus letras 0 a 7, como da pypdfium2 con el mismo PDFium) y de la página 1 del PDF de prueba del motor (ninguno)
private func probarRepetidosConPDFium(_ r: inout ResultadoPruebas) {
    guard MotorPDFium.disponible else { return }
    let motor = MotorPDFium.compartido
    for (nombre, b64) in [("artefacto", pdfArtefactoBase64), ("motor", pdfMotorBase64)] {
        guard let datos = Data(base64Encoded: b64) else {
            r.comprobar(false, "0.45: artefactos con PDFium: el PDF de prueba «\(nombre)» no se puede leer del base64")
            continue
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("tcee-prueba-repetidos-\(nombre)-\(getpid()).pdf")
        do {
            try datos.write(to: url)
        } catch {
            r.comprobar(false, "0.45: artefactos con PDFium: no se pudo escribir el PDF de prueba «\(nombre)»: \(error)")
            continue
        }
        defer { try? FileManager.default.removeItem(at: url) }
        guard case .success(let doc) = motor.esperando({ motor.abrir(url) }) else {
            r.comprobar(false, "0.45: artefactos con PDFium: no se pudo abrir el PDF de prueba «\(nombre)»")
            continue
        }
        let solos = motor.esperando { doc.artefactos(pagina: 1) }
        let juntos = motor.esperando { doc.textoYArtefactos(pagina: 1) }
        if case .success(let a) = solos, case .success(let j) = juntos {
            if nombre == "artefacto" {
                let fr = Repetidos.franjas(j.texto)
                let quitar = Repetidos.deLaPagina(1, paginas: 1, franjas: { _ in fr }, artefactos: j.artefactos)
                r.comprobar(a == IndexSet(integersIn: 0...7) && j.artefactos == a && j.texto.letras.count == 15
                            && fr.map { $0.mascara } == ["cabecera"] && quitar == [0...7],
                            "0.45: con PDFium, la cabecera marcada como artefacto (\(Repetidos.tramos(a)), \(j.texto.letras.count) letras, \(fr.map { $0.mascara }))")
            } else {
                r.comprobar(a.isEmpty && j.artefactos.isEmpty, "0.45: con PDFium, un PDF sin etiquetar no tiene artefactos (\(Repetidos.tramos(a)))")
            }
        } else {
            r.comprobar(false, "0.45: artefactos con PDFium: sin la página 1 del PDF de prueba «\(nombre)»")
        }
        motor.esperando { doc.cerrar() }
    }
}
