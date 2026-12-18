// Pruebas de las notas al pie al final de lo copiado (desde la 0.45.2; main/VISOR.md §7, «Notas al pie (0.45.2)», y §8):
// Notas.swift con páginas hechas a mano (lo que tiene que dar sale de scripts/visor/seleccion_regla.py con esas mismas
// letras): la llamada, separarla, el alto del texto, la zona de notas (con el número de página quitado antes y sin
// quitar), lo que sigue de una nota de la página anterior, un rótulo justo encima, dos columnas, y copiar dos páginas con
// las notas al final y sin moverlas.

import Foundation
import CoreGraphics

/// El renglón del cuerpo de las páginas de prueba: 42 letras, llega al borde
private let cuerpoN = "Texto del cuerpo de la pagina que es largo"

/// `n` renglones del cuerpo, de 14 en 14 puntos desde `y0`
private func cuerpoNotas(_ n: Int, y0: CGFloat = 700) -> [LetraPDF] {
    var l: [LetraPDF] = []
    for k in 0..<n { l += renglonC(cuerpoN, y: y0 - 14 * CGFloat(k)) }
    return l
}

func probarNotas(_ r: inout ResultadoPruebas) {
    // la llamada: de 1 a 3 cifras o *, †, ‡, §, ¶ o cifras voladas, y detrás una letra
    let si = ["1 For surveys", "3El capital", "*Aquesta", "¹ Nota", "12 See", "† Died"]
    let no = ["1−α", "0 075", "2007 Q1", "10", "", "§ 3", "1234 abc"]
    r.comprobar(si.allSatisfy { Notas.empiezaLlamada($0) } && !no.contains { Notas.empiezaLlamada($0) },
                "0.45.2: la llamada de una nota (\(si.filter { !Notas.empiezaLlamada($0) }), \(no.filter { Notas.empiezaLlamada($0) }))")
    let separadas = ["3El capital", "1 For", "*Aquesta", "1−α", "12See"].map { Notas.separarLlamada($0) }
    r.comprobar(separadas == ["3 El capital", "1 For", "* Aquesta", "1−α", "12 See"],
                "0.45.2: la llamada pegada, separada (\(separadas))")
    // página 1: cuatro renglones de cuerpo, dos notas (la primera en dos renglones) y el número de página debajo
    var p1 = cuerpoNotas(4) + renglonC("1 Primera nota al pie larga como el cuerpo", y: 100, alto: 9)
        + renglonC("que sigue aqui.", y: 90, alto: 9) + renglonC("2Segunda nota que sigue en la pagina de al", y: 80, alto: 9)
    let inicioPie = p1.count
    p1 += renglonC("7", x: 50, y: 40)
    let pie = IndexSet(integersIn: inicioPie..<p1.count)
    let t1 = Seleccion.trozos(p1)
    let alto = Notas.altoTexto(Copiar.renglones(p1, trozos: t1))
    let n1 = Notas.dePagina(letras: p1, trozos: t1, fuera: pie)
    let n1sin = Notas.dePagina(letras: p1, trozos: t1, fuera: IndexSet())
    r.comprobar(p1.count == 284 && alto == 12 && Repetidos.tramos(n1) == [176...217, 220...234, 237...278] && n1sin.isEmpty,
                "0.45.2: las notas de una página, con el número de página quitado antes; sin quitarlo, lo tapa (\(p1.count) letras, alto \(alto.map { "\($0)" } ?? "-"), \(Repetidos.tramos(n1)), \(Repetidos.tramos(n1sin)))")
    // página 2: lo que sigue de una nota de antes (sin llamada) entra; una «Fuente» suelta más arriba, no
    let p2 = cuerpoNotas(4) + renglonC("Fuente: datos propios", y: 150, alto: 9)
        + renglonC("sigue la nota de antes.", y: 110, alto: 9) + renglonC("3 Tercera nota.", y: 100, alto: 9)
    let t2 = Seleccion.trozos(p2)
    let n2 = Notas.dePagina(letras: p2, trozos: t2, fuera: IndexSet())
    // página 3: un rótulo justo encima de una nota no es nota; la nota, sí. Página 4: dos columnas
    let p3 = cuerpoNotas(4) + renglonC("Figura 3. Algo", y: 110, alto: 9) + renglonC("4 Cuarta nota.", y: 100, alto: 9)
    let n3 = Notas.dePagina(letras: p3, trozos: Seleccion.trozos(p3), fuera: IndexSet())
    let p4 = renglonC("Columna izquierda con su texto", x: 50, y: 700) + renglonC("5 Nota de la izquierda", x: 50, y: 100, alto: 9)
        + renglonC("Columna derecha con su texto", x: 320, y: 700) + renglonC("Sigue la derecha hasta abajo", x: 320, y: 60)
    let n4 = Notas.dePagina(letras: p4, trozos: Seleccion.trozos(p4), fuera: IndexSet())
    r.comprobar(p2.count == 241 && Repetidos.tramos(n2) == [199...221, 224...238] && p3.count == 208
                && Repetidos.tramos(n3) == [192...205] && p4.count == 116 && Repetidos.tramos(n4) == [32...53],
                "0.45.2: lo que sigue de una nota de antes, una fuente suelta, un rótulo encima y dos columnas (\(Repetidos.tramos(n2)), \(Repetidos.tramos(n3)), \(Repetidos.tramos(n4)))")
    // copiar las páginas 1 (sin el número de página) y 2: las notas al final; sin moverlas, en su sitio
    let paginas: [(letras: [LetraPDF], trozos: [TrozoPagina], dentro: IndexSet, notas: IndexSet)] = [
        (letras: p1, trozos: t1, dentro: IndexSet(integersIn: 0..<p1.count).subtracting(pie), notas: n1),
        (letras: p2, trozos: t2, dentro: IndexSet(integersIn: 0..<p2.count), notas: n2)]
    let c = Notas.copiar(paginas: paginas, mover: true)
    let cuerpo4 = Array(repeating: cuerpoN, count: 4).joined(separator: " ")
    let esperado = Array(repeating: cuerpoN, count: 8).joined(separator: " ") + "\nFuente: datos propios\n\n"
        + "1 Primera nota al pie larga como el cuerpo que sigue aqui.\n"
        + "2 Segunda nota que sigue en la pagina de al sigue la nota de antes.\n3 Tercera nota."
    r.comprobar(c.texto == esperado && c.cuentas.notas == 5 && c.cuentas.paginas == 2,
                "0.45.2: copiar dos páginas con las notas al final (\(c.texto.suffix(160).debugDescription), notas \(c.cuentas.notas))")
    let quieta = Notas.copiar(paginas: paginas, mover: false)
    let enSuSitio = cuerpo4 + "\n1 Primera nota al pie larga como el cuerpo que sigue aqui.\n2Segunda nota que sigue en la pagina de al\n"
        + cuerpo4 + "\nFuente: datos propios\nsigue la nota de antes.\n3 Tercera nota."
    r.comprobar(quieta.texto == enSuSitio && quieta.cuentas.notas == 0,
                "0.45.2: si lo seleccionado empieza en una nota, nada se mueve (\(quitarFinal(quieta.texto)))")
    var cuentas = CuentasCopia()
    cuentas.notas = 5
    r.comprobar(Copiar.linea(cuentas, caracteres: 0).contains("notas al final 5 renglones"),
                "0.45.2: el registro de copiar cuenta los renglones de notas")
}

/// Los últimos caracteres de un texto, para el mensaje de una prueba que falla
private func quitarFinal(_ t: String) -> String {
    return String(t.suffix(120)).debugDescription
}
