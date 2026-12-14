// Desplazar al llegar al borde arrastrando (0.42, F3; aprobado por el usuario el 12/12/2026 a las 11:02, «me parece bien esa
// forma de implementación»; lo que hacen otros, en VISOR.md §7, «Desplazar al llegar al borde»). Aquí solo la cuenta, sin
// AppKit, para probarla sola (PruebasSeleccion.swift); el reloj que desplaza está en MesaLectura. Todo en puntos de la
// pantalla, medidos desde el principio de lo que se ve en cada eje (arriba o a la izquierda).
//   - Empieza ya dentro de una franja de `franja` puntos junto al borde (Chromium usa unos 20 px; Qt, 16), no solo fuera: a
//     pantalla completa el ratón no puede salir de la ventana.
//   - Solo si el arrastre va hacia ese borde: el ratón tiene que estar `haciaElBorde` puntos más cerca de él que donde se
//     pulsó; si no, seleccionar algo pegado al borde lo dispararía (le pasaba a Firefox). Ya en marcha, sigue mientras el
//     ratón esté en la franja o fuera.
//   - La velocidad crece con el tiempo que lleva en marcha («y cada vez más rápido», lo que pidió), como en Qt:
//     `velocidadInicial` por (1 + (t/`crecimiento`)²), hasta `velocidadMaxima`. Y con lo hondo que esté el ratón: a medias en
//     el borde de dentro de la franja, entera en el borde de lo que se ve y, fuera, una vez más por cada `fueraPorVez`
//     puntos, hasta `vecesMaximo`; nunca más de `tope`. Los números, de prueba: se afinan con lo que diga el usuario.
//   - 0.43.1: cada vuelta del reloj, con `paso`, que recibe los instantes en milisegundos, los de `Medidas.ahora()`, el reloj
//     de la app. En la 0.42, MesaLectura los pasaba como si fueran segundos: empezaba ya a lo más deprisa y cada vuelta
//     contaba 50 ms en vez de unos 17 (el usuario, el 14/12 a las 09:38: «Va inmediatamente demasiado deprisa»).

import CoreGraphics

enum AlBorde {
    /// El ancho de la franja junto a cada borde
    static let franja: CGFloat = 20
    /// Lo que el ratón tiene que haberse acercado al borde desde donde se pulsó para que empiece
    static let haciaElBorde: CGFloat = 3
    /// Puntos de la pantalla por segundo al empezar (unos renglones por segundo a zoom normal)
    static let velocidadInicial: CGFloat = 60
    /// Segundos en los que la velocidad se dobla al principio (luego crece cada vez más)
    static let crecimiento: Double = 0.6
    /// Lo más que da el tiempo (unas tres pantallas por segundo)
    static let velocidadMaxima: CGFloat = 2400
    /// Fuera de lo que se ve: una vez más deprisa por cada tantos puntos
    static let fueraPorVez: CGFloat = 40
    static let vecesMaximo: CGFloat = 4
    /// Lo más que se desplaza, con todo
    static let tope: CGFloat = 6000
    /// Lo más que cuenta una vuelta del reloj, en segundos: tras un parón del hilo principal no salta de golpe
    static let pasoMaximo: Double = 0.05

    /// Lo hondo que está el ratón junto al borde del final (abajo o a la derecha: `alFinal`) o del principio de un eje: nil si
    /// no está en la franja ni fuera; en la franja, de casi 0 (su borde de dentro) a 1 (el borde de lo que se ve); fuera, 1
    /// más lo que sale entre `fueraPorVez`. `pos`: el ratón; `largo`: lo que se ve en ese eje (sin franjas si es muy pequeño).
    static func hondura(pos: CGFloat, largo: CGFloat, alFinal: Bool) -> CGFloat? {
        guard largo > 2 * franja else { return nil }
        let falta = alFinal ? largo - pos : pos     // lo que le falta al ratón para llegar al borde (negativo: fuera)
        guard falta < franja else { return nil }
        if falta >= 0 { return (franja - falta) / franja }
        return 1 + (-falta) / fueraPorVez
    }

    /// Hacia dónde desplazar en un eje (+1 hacia el final, −1 hacia el principio, 0 nada) y con qué hondura. `ancla`: dónde se
    /// pulsó, en las mismas medidas; `enMarcha`: hacia dónde iba ya (sigue sin mirar el ancla mientras esté en la franja o
    /// fuera); `puede`: si hay algo que desplazar en ese eje
    static func sentido(pos: CGFloat, largo: CGFloat, ancla: CGFloat, enMarcha: Int,
                        puede: Bool) -> (sentido: Int, hondura: CGFloat) {
        guard puede else { return (sentido: 0, hondura: 0) }
        if let h = hondura(pos: pos, largo: largo, alFinal: true), enMarcha == 1 || pos - ancla >= haciaElBorde {
            return (sentido: 1, hondura: h)
        }
        if let h = hondura(pos: pos, largo: largo, alFinal: false), enMarcha == -1 || ancla - pos >= haciaElBorde {
            return (sentido: -1, hondura: h)
        }
        return (sentido: 0, hondura: 0)
    }

    /// La velocidad, en puntos de la pantalla por segundo, tras `t` segundos en marcha y con la hondura `h`
    static func velocidad(t: Double, hondura h: CGFloat) -> CGFloat {
        let x = max(0, t) / crecimiento
        let v = min(velocidadMaxima, velocidadInicial * CGFloat(1 + x * x))
        return min(tope, v * min(vecesMaximo, max(0.5, h)))
    }

    /// 0.43.1: una vuelta del reloj en un eje. Los instantes, en MILISEGUNDOS, los de `Medidas.ahora()`: `desdeMs`, cuándo
    /// empezó a desplazar en ese sentido; `ultimoMs`, la vuelta anterior; `ahoraMs`, esta. Da la velocidad (puntos de la
    /// pantalla por segundo) y lo que hay que desplazar en esta vuelta (puntos de la pantalla), con `pasoMaximo` como mucho
    static func paso(desdeMs: Double, ultimoMs: Double, ahoraMs: Double,
                     hondura h: CGFloat) -> (velocidad: CGFloat, puntos: CGFloat) {
        let v = velocidad(t: (ahoraMs - desdeMs) / 1000, hondura: h)
        let dt = min(pasoMaximo, max(0, (ahoraMs - ultimoMs) / 1000))
        return (velocidad: v, puntos: v * CGFloat(dt))
    }
}
