// La app del iPad (0.60.1, F6; main/VISOR.md §13) · Escribir en un cuadro de texto, encima de la página.
//
// Como el editor de mesa.js en el Mac (abrirEditorTexto, medirTexto y terminarTexto; mesa.css, .mesa-escribir): el texto, en
// la letra del cuadro (Helvetica de su tamaño por el zoom de ahora), sin fondo y con un filo discontinuo del color de acento,
// justo donde quedará el cuadro y del tamaño que tendrá (lo mide MesaTactil con CajaTexto.caja, lo mismo que medirá al
// acabar), y «Introduce el texto aquí» mientras está vacío; encima (o debajo, si arriba no cabe), la barrita del Mac: A−,
// A+, el tamaño y la papelera, y en el iPad, «Listo». Se acaba con Listo, con Esc, con ⌘↩ o tocando fuera (lo decide
// MesaTactil); la papelera lo borra. VistaLecturaTactil lo pone encima de la página y MesaTactil lo coloca en cada
// desplazamiento y zoom. Lo escrito no va a ningún sitio hasta acabar: entonces, al diario de la pestaña, como un paso.

import UIKit

/// El campo del texto: Esc y ⌘↩ acaban, como en el Mac (en un teclado; con el de la pantalla, Listo o tocar fuera)
final class CampoTextoTactil: UITextView {
    var alAcabar: () -> Void = {}

    override var keyCommands: [UIKeyCommand]? {
        return (super.keyCommands ?? []) + [
            UIKeyCommand(title: "Acabar de escribir", action: #selector(acabar), input: UIKeyCommand.inputEscape, modifierFlags: []),
            UIKeyCommand(title: "Acabar de escribir", action: #selector(acabar), input: "\r", modifierFlags: .command),
        ]
    }

    @objc private func acabar() {
        alAcabar()
    }
}

final class EditorTextoTactil: UIView, UITextViewDelegate {
    let campo = CampoTextoTactil(frame: .zero, textContainer: nil)
    /// Lo escrito cambió (MesaTactil lo mide otra vez y lo coloca)
    var alCambiar: (String) -> Void = { _ in }
    /// A− (false) o A+ (true)
    var alTamano: (Bool) -> Void = { _ in }
    var alBorrar: () -> Void = {}
    var alAcabar: () -> Void = {}

    private let barra = UIView()
    private let menos = UIButton(type: .system)
    private let mas = UIButton(type: .system)
    private let rotuloTamano = UILabel()
    private let papelera = UIButton(type: .system)
    private let listo = UIButton(type: .system)
    private let pista = UILabel()
    private let filo = CAShapeLayer()
    /// Lo alto de la barrita y lo que la separa del cuadro
    static let altoBarra: CGFloat = 36
    static let separacion: CGFloat = 6

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = nil
        // el cuadro (mesa.css, .mesa-escribir-texto: sin fondo, filo discontinuo del acento, Helvetica)
        campo.backgroundColor = UIColor.clear
        campo.isScrollEnabled = false
        campo.textContainer.lineFragmentPadding = 0
        campo.autocorrectionType = .no
        campo.spellCheckingType = .no
        campo.smartInsertDeleteType = .no
        campo.delegate = self
        campo.accessibilityLabel = "Texto en la página"
        campo.alAcabar = { [weak self] in self?.alAcabar() }
        filo.fillColor = UIColor.clear.cgColor
        filo.lineWidth = 1
        filo.lineDashPattern = [4, 3]
        campo.layer.addSublayer(filo)
        pista.text = "Introduce el texto aquí"
        pista.isUserInteractionEnabled = false
        pista.numberOfLines = 1
        campo.addSubview(pista)
        addSubview(campo)
        // la barrita (mesa.css, .mesa-escribir-barra: el papel de la Mesa, su filo y su sombra)
        barra.backgroundColor = EstiloTactil.papel
        barra.layer.cornerRadius = 9
        barra.layer.borderWidth = 1
        barra.layer.shadowColor = UIColor.black.cgColor
        barra.layer.shadowOpacity = 0.14
        barra.layer.shadowRadius = 9
        barra.layer.shadowOffset = CGSize(width: 0, height: 6)
        for (b, titulo, ayuda) in [(menos, "A−", "Letra más pequeña"), (mas, "A+", "Letra más grande")] {
            b.setTitle(titulo, for: .normal)
            b.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
            b.accessibilityLabel = ayuda
            barra.addSubview(b)
        }
        menos.addAction(UIAction { [weak self] _ in self?.alTamano(false) }, for: .touchUpInside)
        mas.addAction(UIAction { [weak self] _ in self?.alTamano(true) }, for: .touchUpInside)
        rotuloTamano.font = UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        rotuloTamano.textAlignment = .center
        barra.addSubview(rotuloTamano)
        papelera.setImage(UIImage(systemName: "trash"), for: .normal)
        papelera.accessibilityLabel = "Borrar el texto"
        papelera.addAction(UIAction { [weak self] _ in self?.alBorrar() }, for: .touchUpInside)
        barra.addSubview(papelera)
        listo.setTitle("Listo", for: .normal)
        listo.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        listo.addAction(UIAction { [weak self] _ in self?.alAcabar() }, for: .touchUpInside)
        barra.addSubview(listo)
        addSubview(barra)
        _ = registerForTraitChanges([UITraitUserInterfaceStyle.self], action: #selector(colorear))
        colorear()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    @objc private func colorear() {
        barra.layer.borderColor = EstiloTactil.linea.resolvedColor(with: traitCollection).cgColor
        filo.strokeColor = UIColor.systemBlue.resolvedColor(with: traitCollection).cgColor
        for b in [menos, mas, listo] { b.setTitleColor(EstiloTactil.tinta, for: .normal) }
        papelera.tintColor = EstiloTactil.tinta
        rotuloTamano.textColor = EstiloTactil.gris
    }

    /// Lo escrito y la letra del cuadro (su color y su tamaño, el del PDF)
    func poner(texto: String, color: UIColor, tam: CGFloat) {
        campo.text = texto
        campo.textColor = color
        pista.textColor = color.withAlphaComponent(0.45)
        ponerTamano(tam)
        pista.isHidden = !texto.isEmpty
    }

    /// El tamaño de la letra (en puntos del PDF) que dice la barrita
    func ponerTamano(_ tam: CGFloat) {
        rotuloTamano.text = "\(Int(tam.rounded())) pt"
    }

    var texto: String { campo.text ?? "" }

    /// En su sitio: `caja`, el cuadro en las medidas de la vista que lo contiene; `zoom`, para la letra (`tam` puntos del PDF)
    /// y el margen; `dentro`, lo que se ve de esa vista (la barrita no sale de ella)
    func colocar(caja: CGRect, zoom: CGFloat, tam: CGFloat, dentro: CGRect) {
        let z = max(zoom, 0.05)
        let letra = UIFont(name: "Helvetica", size: tam * z) ?? UIFont.systemFont(ofSize: tam * z)
        if campo.font != letra {
            campo.font = letra
            pista.font = letra
        }
        let m = CajaTexto.margen * z
        let margenes = UIEdgeInsets(top: m, left: m, bottom: m, right: m)
        if campo.textContainerInset != margenes { campo.textContainerInset = margenes }
        // lo que necesita el texto con la letra de UIKit, por si mide algo más que CoreText
        let alto = max(caja.height, ceil(campo.sizeThatFits(CGSize(width: caja.width, height: .greatestFiniteMagnitude)).height))
        let cuadro = CGRect(x: caja.minX, y: caja.minY, width: max(caja.width, 24 * z), height: alto)
        // la barrita: encima del cuadro o, si no cabe, debajo; sin salirse a lo ancho
        let anchoBarra: CGFloat = 4 * 34 + 64 + 12
        var b = CGRect(x: cuadro.minX, y: cuadro.minY - EditorTextoTactil.separacion - EditorTextoTactil.altoBarra,
                       width: anchoBarra, height: EditorTextoTactil.altoBarra)
        if b.minY < dentro.minY + 4 { b.origin.y = cuadro.maxY + EditorTextoTactil.separacion }
        b.origin.x = min(max(dentro.minX + 4, b.minX), max(dentro.minX + 4, dentro.maxX - b.width - 4))
        let todo = cuadro.union(b)
        frame = todo
        campo.frame = cuadro.offsetBy(dx: -todo.minX, dy: -todo.minY)
        barra.frame = b.offsetBy(dx: -todo.minX, dy: -todo.minY)
        var x: CGFloat = 4
        for v in [menos, mas] {
            v.frame = CGRect(x: x, y: 2, width: 34, height: EditorTextoTactil.altoBarra - 4)
            x += 34
        }
        rotuloTamano.frame = CGRect(x: x, y: 2, width: 40, height: EditorTextoTactil.altoBarra - 4)
        x += 40
        papelera.frame = CGRect(x: x, y: 2, width: 34, height: EditorTextoTactil.altoBarra - 4)
        x += 34
        listo.frame = CGRect(x: x, y: 2, width: anchoBarra - x - 4, height: EditorTextoTactil.altoBarra - 4)
        barra.layer.shadowPath = UIBezierPath(roundedRect: barra.bounds, cornerRadius: 9).cgPath
        filo.frame = campo.bounds
        filo.path = UIBezierPath(roundedRect: campo.bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 2).cgPath
        pista.frame = CGRect(x: m, y: m, width: max(0, cuadro.width - 2 * m), height: letra.lineHeight)
    }

    /// Escribir ya: el cursor, al final
    func empezar() {
        campo.becomeFirstResponder()
        let fin = campo.endOfDocument
        campo.selectedTextRange = campo.textRange(from: fin, to: fin)
    }

    func textViewDidChange(_ textView: UITextView) {
        pista.isHidden = !(textView.text ?? "").isEmpty
        alCambiar(textView.text ?? "")
    }

    /// Lo que toca el dedo: el cuadro y la barrita, no lo que queda entre ellos (que es de la página)
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        return campo.frame.contains(point) || barra.frame.contains(point)
    }
}
