// La app del iPad (0.59, F6; main/VISOR.md §13) · La barra de búsqueda: sale debajo de la de las pestañas al tocar la lupa
// (o con ⌘F) y busca en el PDF a la vista.
//
// Un campo de búsqueda, cuántos hay y cuál se ve («3 de 17»), anterior y siguiente, y «Hecho» para cerrarla. Busca sola al
// dejar de escribir (`alCambiar`, que PantallaPrincipal espera un momento) y con Intro (`alIntro`: si es lo mismo de antes,
// el siguiente). La búsqueda es la del núcleo (Busqueda.swift, sin mayúsculas ni tildes, con las palabras partidas a final
// de renglón unidas); la hace MesaTactil. Nada de lo buscado va al registro.

import UIKit

final class BarraBusquedaTactil: UIView, UITextFieldDelegate {
    let campo = UISearchTextField()
    var alCambiar: (String) -> Void = { _ in }
    var alIntro: (String) -> Void = { _ in }
    /// +1, el siguiente; −1, el anterior
    var alPaso: (Int) -> Void = { _ in }
    var alCerrar: () -> Void = {}
    /// Lo que no se puede tapar por los lados (la zona segura)
    var margenes = UIEdgeInsets.zero {
        didSet { if margenes != oldValue { setNeedsLayout() } }
    }
    /// Alto de la barra
    static let alto: CGFloat = 52

    private let cuenta = UILabel()
    private let anterior = UIButton(type: .system)
    private let siguiente = UIButton(type: .system)
    private let hecho = UIButton(type: .system)
    private let raya = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.secondarySystemBackground
        campo.placeholder = "Buscar en este PDF"
        campo.returnKeyType = .search
        campo.autocorrectionType = .no
        campo.autocapitalizationType = .none
        campo.spellCheckingType = .no
        campo.clearButtonMode = .whileEditing
        campo.delegate = self
        campo.addTarget(self, action: #selector(cambiado), for: .editingChanged)
        addSubview(campo)
        cuenta.font = UIFont.monospacedDigitSystemFont(ofSize: 14, weight: .regular)
        cuenta.textColor = UIColor.secondaryLabel
        cuenta.textAlignment = .center
        addSubview(cuenta)
        ponerBoton(anterior, simbolo: "chevron.up", nombre: "Anterior", accion: #selector(pulsarAnterior))
        ponerBoton(siguiente, simbolo: "chevron.down", nombre: "Siguiente", accion: #selector(pulsarSiguiente))
        hecho.setTitle("Hecho", for: .normal)
        hecho.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        hecho.accessibilityLabel = "Cerrar la búsqueda"
        hecho.addTarget(self, action: #selector(pulsarHecho), for: .touchUpInside)
        addSubview(hecho)
        raya.backgroundColor = UIColor.separator
        addSubview(raya)
        ponerCuenta("", hayHallazgos: false)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    private func ponerBoton(_ b: UIButton, simbolo: String, nombre: String, accion: Selector) {
        b.setImage(UIImage(systemName: simbolo), for: .normal)
        b.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold), forImageIn: .normal)
        b.accessibilityLabel = nombre
        b.addTarget(self, action: accion, for: .touchUpInside)
        addSubview(b)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let b = bounds
        let izquierda = max(12, margenes.left + 12)
        let derecha = max(12, margenes.right + 12)
        let y = (b.height - 40) / 2
        let tamHecho = hecho.sizeThatFits(CGSize(width: 200, height: 40))
        let anchoHecho = ceil(tamHecho.width) + 8
        hecho.frame = CGRect(x: b.width - derecha - anchoHecho, y: y, width: anchoHecho, height: 40)
        // el campo, lo más ancho que quepa (hasta 480 puntos) y, justo detrás, la cuenta y las flechas; «Hecho», a la derecha
        let anchoCuenta: CGFloat = 104
        let huecos: CGFloat = 12 + 8 + 4 + 80        // entre las piezas, y las dos flechas
        let libre = hecho.frame.minX - izquierda - anchoCuenta - huecos
        let anchoCampo = min(480, max(120, libre))
        campo.frame = CGRect(x: izquierda, y: (b.height - 36) / 2, width: anchoCampo, height: 36)
        cuenta.frame = CGRect(x: campo.frame.maxX + 8, y: 0, width: anchoCuenta, height: b.height)
        anterior.frame = CGRect(x: cuenta.frame.maxX + 4, y: y, width: 40, height: 40)
        siguiente.frame = CGRect(x: anterior.frame.maxX, y: y, width: 40, height: 40)
        let s = window?.windowScene?.screen.scale ?? 2
        raya.frame = CGRect(x: 0, y: b.height - 1 / s, width: b.width, height: 1 / s)
    }

    /// Lo que se busca ahora
    var texto: String { campo.text ?? "" }

    /// El campo, listo para escribir, con lo de antes elegido (así se escribe encima)
    func enfocar() {
        campo.becomeFirstResponder()
        if !texto.isEmpty { campo.selectAll(nil) }
    }

    /// Cuántos hay y cuál se ve (TextoTactil.cuentaHallazgos), y si anterior y siguiente sirven de algo
    func ponerCuenta(_ t: String, hayHallazgos: Bool) {
        cuenta.text = t
        anterior.isEnabled = hayHallazgos
        siguiente.isEnabled = hayHallazgos
    }

    @objc private func cambiado() {
        alCambiar(texto)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        alIntro(texto)
        return false
    }

    @objc private func pulsarAnterior() {
        alPaso(-1)
    }

    @objc private func pulsarSiguiente() {
        alPaso(1)
    }

    @objc private func pulsarHecho() {
        alCerrar()
    }
}
