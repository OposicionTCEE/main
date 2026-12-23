// La app del iPad (0.60, F6; main/VISOR.md §13) · La ventanita del comentario de una marca (o del texto de una nota).
//
// Una hoja de iPadOS (formSheet) con el texto para escribir y, arriba, «Cancelar» y «Hecho», como las del sistema; ⌘↩ es
// «Hecho» y Esc, «Cancelar»; bajarla con el dedo también cancela. La abre PantallaPrincipal cuando MesaTactil la pide
// (alPedirComentario) y le devuelve el texto nuevo, o nil si se cancela. No guarda nada: lo cambiado va al diario de la pestaña,
// que se guarda al dejarla (MesaTactil, «Guardar las marcas»).

import UIKit

final class ComentarioTactil: UIViewController, UIAdaptivePresentationControllerDelegate {
    private let campo = UITextView()
    private let inicial: String
    /// Al acabar, una sola vez: el texto nuevo o nil (cancelado)
    var alAcabar: (String?) -> Void = { _ in }
    private var acabado = false

    init(titulo: String, texto: String) {
        inicial = texto
        super.init(nibName: nil, bundle: nil)
        title = titulo
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// Dentro de su barra de navegación, como hoja (formSheet) de 540 × 340 puntos
    static func hoja(titulo: String, texto: String, alAcabar: @escaping (String?) -> Void) -> UINavigationController {
        let c = ComentarioTactil(titulo: titulo, texto: texto)
        c.alAcabar = alAcabar
        let nav = UINavigationController(rootViewController: c)
        nav.modalPresentationStyle = .formSheet
        nav.preferredContentSize = CGSize(width: 540, height: 340)
        nav.presentationController?.delegate = c
        return nav
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.systemBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelar))
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(hecho))
        campo.text = inicial
        campo.font = UIFont.preferredFont(forTextStyle: .body)
        campo.adjustsFontForContentSizeCategory = true
        campo.backgroundColor = UIColor.secondarySystemBackground
        campo.layer.cornerRadius = 10
        campo.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        campo.alwaysBounceVertical = true
        campo.accessibilityLabel = title
        view.addSubview(campo)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        campo.frame = view.safeAreaLayoutGuide.layoutFrame.insetBy(dx: 16, dy: 16)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        campo.becomeFirstResponder()
    }

    override var keyCommands: [UIKeyCommand]? {
        return [
            UIKeyCommand(title: "Hecho", action: #selector(hecho), input: "\r", modifierFlags: .command),
            UIKeyCommand(title: "Cancelar", action: #selector(cancelar), input: UIKeyCommand.inputEscape, modifierFlags: []),
        ]
    }

    @objc private func hecho() {
        acabar(campo.text ?? "")
    }

    @objc private func cancelar() {
        acabar(nil)
    }

    private func acabar(_ texto: String?) {
        guard !acabado else { return }
        acabado = true
        campo.resignFirstResponder()
        let alAcabar = self.alAcabar
        dismiss(animated: true) { alAcabar(texto) }
    }

    /// Bajada con el dedo: como «Cancelar»
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        guard !acabado else { return }
        acabado = true
        alAcabar(nil)
    }
}
