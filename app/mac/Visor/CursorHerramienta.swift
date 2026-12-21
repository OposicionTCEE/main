// El cursor de las herramientas en el visor propio (desde la 0.50.1; main/VISOR.md §7b, «Cursores»): sobre el texto, con el
// Resaltador, el Comentario o el Agente puestos en la paleta, la I del sistema con una insignia abajo a la derecha: un
// cuadradito con el color de la herramienta, un borde fino oscuro (para que se vea sobre las páginas blancas) y dentro el
// mismo símbolo que su botón de la paleta. Con Seleccionar y las demás herramientas, la I de siempre; fuera del texto, nada
// cambia (la flecha, la mano con ⌘ sobre un enlace…). Lo que lleva cada herramienta lo decide `insignia`, sin ventana, para
// probarlo (PruebasMarcas.swift, probarCursorHerramienta); `cursor` dibuja cada uno una vez y lo guarda. Lo pone MesaLectura
// (sobreDocumento), con la herramienta, el modo y el color que le manda la página (mesaHerramienta).

import AppKit

enum CursorHerramienta {
    // Los símbolos de los botones de la paleta (TCEE.swift, BotonesMesa.definiciones; copiados aquí porque Visor no depende de
    // TCEE.swift, I2), por orden de preferencia: el primero que tenga el Mac
    static let simbolosResaltar = ["highlighter", "paintbrush.pointed"]
    static let simbolosSubrayar = ["underline"]
    static let simbolosTachar = ["strikethrough"]
    static let simbolosComentario = ["text.bubble", "bubble.left"]
    static let simbolosAgente = ["sparkles", "wand.and.stars"]
    /// El relleno de la insignia del Comentario: un gris claro, neutro (el comentario no tiene color propio)
    static let neutro = "#D1D1D6"
    /// El lado de la insignia y el tamaño de su símbolo, en puntos
    static let lado: CGFloat = 12
    static let tamSimbolo: CGFloat = 8

    /// La insignia de la I con una herramienta: sus símbolos y el color de su relleno (#RRGGBB); nil, la I sin nada. El
    /// Resaltador, con el color de lo que hará: al resaltar, el del resaltado (ColorMarca.colores); al subrayar, el de la raya
    /// (ColorMarca.rayas); al tachar, siempre el rojo de la raya, como el tachado (mesa.js, hexDe: «tachar es siempre rojo»,
    /// 0.12). Un modo que no conoce, como resaltar; un color que no es del pincel, como el amarillo (lo de ponerHerramienta)
    static func insignia(herramienta: String, modo: String, color: String) -> (simbolos: [String], hex: String)? {
        switch herramienta {
        case "resaltador":
            let nombre = ColorMarca.pincel.contains(color) ? color : "amarillo"
            switch modo {
            case "subrayar":
                return (simbolosSubrayar, ColorMarca.de(ColorMarca.rayas, nombre) ?? "#D4A106")
            case "tachar":
                return (simbolosTachar, ColorMarca.de(ColorMarca.rayas, "rojo") ?? "#E03131")
            default:
                return (simbolosResaltar, ColorMarca.de(ColorMarca.colores, nombre) ?? "#F2C94C")
            }
        case "agente":
            return (simbolosAgente, ColorMarca.de(ColorMarca.colores, "magenta") ?? "#D6336C")
        case "comentario":
            return (simbolosComentario, neutro)
        default:
            return nil
        }
    }

    /// La luminancia relativa de un color #RRGGBB (la de las pautas de accesibilidad WCAG, de 0 a 1); nil si no es #RRGGBB
    static func luminancia(_ hex: String) -> Double? {
        guard let c = ColorMarca.rgb(hex) else { return nil }
        func lineal(_ v: Double) -> Double {
            let s = v / 255
            return s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * lineal(c.0) + 0.7152 * lineal(c.1) + 0.0722 * lineal(c.2)
    }

    /// ¿El símbolo, blanco? Si sobre ese relleno se lee mejor que el casi negro de la Mesa (ColorMarca.tinta): el de más
    /// contraste. Si el color no se puede leer, casi negro
    static func simboloBlanco(sobre hex: String) -> Bool {
        guard let f = luminancia(hex), let t = luminancia(ColorMarca.tinta) else { return false }
        return 1.05 / (f + 0.05) > (f + 0.05) / (t + 0.05)
    }

    /// Los cursores ya dibujados, uno por insignia (sus símbolos y su color). Solo en el hilo principal, como MesaLectura (I11)
    private static var hechos: [String: NSCursor] = [:]

    /// 0.51: con el Comentario puesto, fuera del texto, el bocadillo: un clic deja ahí una nota (MesaMac.cursorNota, el mismo
    /// símbolo de 17 puntos con el punto caliente arriba a la izquierda); si el Mac no lo tiene, la cruz
    static let nota: NSCursor = {
        let conf = NSImage.SymbolConfiguration(pointSize: 17, weight: .regular)
        guard let i = NSImage(systemSymbolName: "text.bubble", accessibilityDescription: nil)?.withSymbolConfiguration(conf) else {
            return .crosshair
        }
        return NSCursor(image: i, hotSpot: NSPoint(x: 3, y: 3))
    }()

    /// El cursor sobre el texto con esa herramienta: la I del sistema, con su insignia si la lleva. Si el Mac no tiene ninguno
    /// de sus símbolos, la I sola
    static func cursor(herramienta: String, modo: String, color: String) -> NSCursor {
        guard let x = insignia(herramienta: herramienta, modo: modo, color: color) else { return .iBeam }
        let clave = x.simbolos.joined(separator: ",") + " " + x.hex
        if let c = hechos[clave] { return c }
        let c = dibujar(x.simbolos, x.hex) ?? .iBeam
        hechos[clave] = c
        return c
    }

    /// Un color de AppKit de un #RRGGBB
    private static func colorDe(_ hex: String) -> NSColor? {
        guard let c = ColorMarca.rgb(hex) else { return nil }
        return NSColor(srgbRed: CGFloat(c.0 / 255), green: CGFloat(c.1 / 255), blue: CGFloat(c.2 / 255), alpha: 1)
    }

    /// La I del sistema arriba a la izquierda, con su tamaño (así su punto caliente es el mismo: en NSCursor se cuenta desde
    /// arriba a la izquierda), y la insignia abajo a la derecha, junto a su pie. Con un dibujo y no con un mapa de bits: sale
    /// nítido también en las pantallas Retina
    private static func dibujar(_ simbolos: [String], _ hex: String) -> NSCursor? {
        var hallado: NSImage?
        for s in simbolos {
            if let i = NSImage(systemSymbolName: s, accessibilityDescription: nil) {
                hallado = i
                break
            }
        }
        guard let relleno = colorDe(hex), let simbolo = hallado else { return nil }
        let barra = NSCursor.iBeam
        let imagenBarra = barra.image
        let b = imagenBarra.size
        let punto = barra.hotSpot
        guard b.width > 0, b.height > 0 else { return nil }
        let caja = NSRect(x: max(punto.x + 2, b.width - 2).rounded(), y: max(punto.y + 2, b.height - lado * 0.6).rounded(),
                          width: lado, height: lado)
        let tam = NSSize(width: max(b.width, caja.maxX + 1).rounded(.up), height: max(b.height, caja.maxY + 1).rounded(.up))
        let tinta = simboloBlanco(sobre: hex) ? NSColor.white : (colorDe(ColorMarca.tinta) ?? .black)
        let conf = NSImage.SymbolConfiguration(pointSize: tamSimbolo, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [tinta]))
        let dibujo = simbolo.withSymbolConfiguration(conf) ?? simbolo
        let imagen = NSImage(size: tam, flipped: true) { _ in
            imagenBarra.draw(in: NSRect(origin: .zero, size: b), from: .zero, operation: .sourceOver, fraction: 1,
                             respectFlipped: true, hints: nil)
            let marco = NSBezierPath(roundedRect: caja.insetBy(dx: 0.5, dy: 0.5), xRadius: 2.5, yRadius: 2.5)
            relleno.setFill()
            marco.fill()
            NSColor(white: 0.1, alpha: 0.9).setStroke()
            marco.lineWidth = 1
            marco.stroke()
            // el símbolo, entero y centrado dentro del borde
            let dentro = caja.insetBy(dx: 2, dy: 2)
            let s = dibujo.size
            let k = min(dentro.width / max(s.width, 1), dentro.height / max(s.height, 1), 1)
            let r = NSRect(x: dentro.midX - s.width * k / 2, y: dentro.midY - s.height * k / 2, width: s.width * k, height: s.height * k)
            dibujo.draw(in: r, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            return true
        }
        return NSCursor(image: imagen, hotSpot: punto)
    }
}
