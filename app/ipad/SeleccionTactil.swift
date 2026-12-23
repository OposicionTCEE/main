// La app del iPad (0.59, F6; main/VISOR.md §13) · Lo que se ve de lo seleccionado, de lo hallado y de los enlaces: los
// recuadros de color encima de las páginas, las dos asas de lo seleccionado y la vista previa del destino de un enlace.
//
// Como en el Mac (LienzoCapas.swift y EnlacesVista.swift, de AppKit), pero con UIKit:
//   - RecuadroTactil: un recuadro de lo seleccionado (el azul de las selecciones, transparente, como VistaSeleccion) o de lo
//     hallado al buscar (amarillo y, el actual, naranja, como VistaHallazgo). Solo un color de fondo en su capa: no gasta
//     memoria y lo dibuja la tarjeta gráfica. Van en el lienzo, en sus puntos: el zoom de la vista de desplazamiento los
//     escala con las páginas.
//   - AsaTactil: la raya con su bolita de cada extremo de lo seleccionado, como las de iPadOS (la del principio, con la bolita
//     arriba; la del final, abajo). Va encima de la vista de desplazamiento, no dentro del lienzo, para que el zoom no la
//     agrande: VistaLecturaTactil la coloca cada vez que se desplaza o se amplía. Lo que toca el dedo es más ancho que la
//     raya (44 puntos, lo que pide Apple para un dedo); al arrastrarla, lo seleccionado sigue al dedo (MesaTactil).
//   - PreviaTactil: la franja de la página de destino de un enlace interno, dibujada por el motor, con borde y sombra (como
//     VistaPrevia en el Mac). Sale al mantener pulsado un enlace; un toque en ella lleva al destino.
// Sin PDFium ni estado propio: las pone y las quita VistaLecturaTactil, con lo que le da MesaTactil.

import UIKit

/// Un recuadro de color encima de una página: de lo seleccionado o de lo hallado
final class RecuadroTactil: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

/// Qué recuadro enseña una vista de recuadro: su página y su número en ella (como ClaveSeleccion y ClaveHallazgo en el Mac)
struct ClaveRecuadroTactil: Hashable {
    let pagina: Int
    let indice: Int
}

/// Un asa de lo seleccionado: la raya de su extremo y la bolita, en el color de las selecciones. `alArrastrar` dice cómo va
/// el dedo que la arrastra (en las medidas de la vista que la contiene)
final class AsaTactil: UIView {
    let inicio: Bool
    var alArrastrar: (UIGestureRecognizer.State, CGPoint) -> Void = { _, _ in }
    /// La raya de ahora, en las medidas de la vista que la contiene
    private(set) var linea = CGRect.zero
    private let raya = UIView()
    private let bolita = UIView()

    /// Lo que mide la bolita, lo ancho de la raya, lo ancho que toca el dedo y lo que toca por el lado de la bolita
    static let bola: CGFloat = 12
    static let grosor: CGFloat = 2
    static let ancho: CGFloat = 44
    static let extra: CGFloat = 22

    init(inicio: Bool) {
        self.inicio = inicio
        super.init(frame: .zero)
        backgroundColor = nil
        isOpaque = false
        for v in [raya, bolita] {
            v.backgroundColor = UIColor.systemBlue
            v.isUserInteractionEnabled = false
            addSubview(v)
        }
        bolita.layer.cornerRadius = AsaTactil.bola / 2
        let arrastre = UIPanGestureRecognizer(target: self, action: #selector(arrastrado(_:)))
        arrastre.maximumNumberOfTouches = 1
        addGestureRecognizer(arrastre)
        isAccessibilityElement = true
        accessibilityLabel = inicio ? "Principio de lo seleccionado" : "Final de lo seleccionado"
        isHidden = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// La pone en `l`, la raya de su extremo (en las medidas de la vista que la contiene): un poco más ancha que el dedo y,
    /// por el lado de la bolita, más alta
    func colocar(linea l: CGRect) {
        linea = l
        let alto = max(1, l.height)
        let arriba: CGFloat = inicio ? AsaTactil.extra : 8
        let abajo: CGFloat = inicio ? 8 : AsaTactil.extra
        let marco = CGRect(x: l.minX - AsaTactil.ancho / 2, y: l.minY - arriba, width: AsaTactil.ancho, height: alto + arriba + abajo)
        if frame != marco { frame = marco }
        let medio = AsaTactil.ancho / 2
        raya.frame = CGRect(x: medio - AsaTactil.grosor / 2, y: arriba, width: AsaTactil.grosor, height: alto)
        var y: CGFloat = arriba + alto - 2              // la del final, debajo de la raya
        if inicio { y = arriba - AsaTactil.bola + 2 }    // la del principio, encima
        bolita.frame = CGRect(x: medio - AsaTactil.bola / 2, y: y, width: AsaTactil.bola, height: AsaTactil.bola)
    }

    @objc private func arrastrado(_ g: UIPanGestureRecognizer) {
        guard let v = superview else { return }
        alArrastrar(g.state, g.location(in: v))
    }
}

/// La vista previa del destino de un enlace interno: su franja de página, con borde y sombra. Un toque en ella, `alPulsar`
final class PreviaTactil: UIView {
    var alPulsar: () -> Void = {}
    private let imagen = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = nil
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 8
        layer.shadowOffset = CGSize(width: 0, height: 2)
        imagen.backgroundColor = UIColor.white
        imagen.layer.borderColor = UIColor(white: 0, alpha: 0.25).cgColor
        imagen.layer.borderWidth = 1
        imagen.layer.cornerRadius = 6
        imagen.layer.masksToBounds = true
        imagen.layer.contentsGravity = .resize
        imagen.isUserInteractionEnabled = false
        addSubview(imagen)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tocada)))
        isAccessibilityElement = true
        accessibilityLabel = "Vista previa del destino del enlace"
        accessibilityHint = "Un toque lleva a esa página"
        isHidden = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// La imagen del recorte, en `marco` (en las medidas de la vista que la contiene)
    func poner(_ img: CGImage, marco: CGRect) {
        frame = marco
        imagen.frame = bounds
        imagen.layer.contents = img
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 6).cgPath
        isHidden = false
    }

    /// Fuera, con su imagen (vuelve al sistema)
    func quitar() {
        isHidden = true
        imagen.layer.contents = nil
    }

    /// Si enseña algo ahora
    var tieneImagen: Bool { imagen.layer.contents != nil }

    @objc private func tocada() {
        alPulsar()
    }
}
