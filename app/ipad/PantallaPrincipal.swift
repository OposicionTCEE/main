// La app del iPad (0.58, F6; main/VISOR.md §13) · La pantalla: la barra de arriba y, debajo, la lista de documentos o la
// lectura de la pestaña a la vista.
//
// Coloca las vistas a mano (sin Auto Layout): la barra, debajo de la barra de estado y apartada de los botones de la ventana
// de iPadOS 26 (layoutGuide(for: .safeArea(cornerAdaptation: .horizontal))); la lista y la lectura, el resto. Con un teclado
// (en el simulador, el del Mac): ⌘+, ⌘− y ⌘0, el zoom; ⌘W cierra la pestaña; ⌘O, la lista de documentos.

import UIKit

final class PantallaPrincipal: UIViewController {
    private let barra = BarraPestanas(frame: .zero)
    private let lista = ListaPDF(frame: .zero)
    private let lectura = VistaLecturaTactil(frame: .zero)
    private var mesa: MesaTactil?
    /// iPadOS 26: lo que queda libre de los botones de la ventana, a lo ancho
    private var guiaEsquinas: UILayoutGuide?
    private var mostrandoLista = true

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.systemBackground
        lectura.isHidden = true
        view.addSubview(lectura)
        view.addSubview(lista)
        view.addSubview(barra)
        let m = MesaTactil(vista: lectura)
        m.alCambiar = { [weak self] in self?.ponerBarra() }
        m.alAvisar = { [weak self] titulo, texto in self?.avisar(titulo, texto) }
        mesa = m
        lista.alElegir = { [weak self] url in self?.abrir(url) }
        barra.alDocumentos = { [weak self] in self?.verLista() }
        barra.alElegir = { [weak self] n in self?.verPestana(n) }
        barra.alCerrar = { [weak self] n in self?.cerrarPestana(n) }
        if #available(iOS 26.0, *) {
            guiaEsquinas = view.layoutGuide(for: .safeArea(cornerAdaptation: .horizontal))
        }
        NotificationCenter.default.addObserver(self, selector: #selector(volverAlFrente(_:)),
                                               name: UIScene.willEnterForegroundNotification, object: nil)
        lista.recargar(abiertos: m.rutasAbiertas)
        ponerBarra()
        RegistroTactil.anotar("lista: \(lista.cuenta) PDF en Documentos")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let b = view.bounds
        let seguro = view.safeAreaInsets
        var izquierda = seguro.left
        if let g = guiaEsquinas {
            let f = g.layoutFrame
            if f.width > 0 { izquierda = max(izquierda, f.minX) }
        }
        let arriba = seguro.top
        barra.margenes = UIEdgeInsets(top: arriba, left: izquierda, bottom: 0, right: seguro.right)
        let altoBarra = arriba + BarraPestanas.alto
        barra.frame = CGRect(x: 0, y: 0, width: b.width, height: altoBarra)
        let resto = CGRect(x: 0, y: altoBarra, width: b.width, height: max(0, b.height - altoBarra))
        lista.frame = resto
        lectura.frame = resto
    }

    override var canBecomeFirstResponder: Bool { true }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }

    override var keyCommands: [UIKeyCommand]? {
        return [
            UIKeyCommand(title: "Acercar", action: #selector(acercar), input: "+", modifierFlags: .command),
            UIKeyCommand(title: "Alejar", action: #selector(alejar), input: "-", modifierFlags: .command),
            UIKeyCommand(title: "Ajustar al ancho", action: #selector(ajustar), input: "0", modifierFlags: .command),
            UIKeyCommand(title: "Cerrar la pestaña", action: #selector(cerrarActual), input: "w", modifierFlags: .command),
            UIKeyCommand(title: "Documentos", action: #selector(documentos), input: "o", modifierFlags: .command),
        ]
    }

    // MARK: - Lista, pestañas y lectura

    private func abrir(_ url: URL) {
        mesa?.abrir(url) { [weak self] n in
            guard let self = self, let n = n else { return }
            self.verPestana(n)
        }
    }

    private func verPestana(_ n: Int) {
        mostrandoLista = false
        lista.isHidden = true
        mesa?.mostrar(n)
        ponerBarra()
    }

    private func verLista() {
        mostrandoLista = true
        mesa?.ocultarLectura()
        lista.recargar(abiertos: mesa?.rutasAbiertas ?? [])
        lista.isHidden = false
        ponerBarra()
    }

    private func cerrarPestana(_ n: Int) {
        guard let m = mesa else { return }
        let eraActual = m.actual == n
        let vecina = m.vecina(de: n)
        m.cerrar(n)
        if eraActual && !mostrandoLista {
            if let v = vecina {
                verPestana(v)
            } else {
                verLista()
            }
        } else {
            if mostrandoLista { lista.recargar(abiertos: m.rutasAbiertas) }
            ponerBarra()
        }
    }

    private func ponerBarra() {
        guard let m = mesa else { return }
        barra.poner(m.lista, activa: mostrandoLista ? nil : m.actual, enLista: mostrandoLista)
    }

    private func avisar(_ titulo: String, _ texto: String) {
        let a = UIAlertController(title: titulo, message: texto, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Vale", style: .default))
        present(a, animated: true)
    }

    @objc private func volverAlFrente(_ aviso: Notification) {
        if mostrandoLista { lista.recargar(abiertos: mesa?.rutasAbiertas ?? []) }
    }

    // MARK: - Teclado

    @objc private func acercar() {
        mesa?.zoom("mas")
    }

    @objc private func alejar() {
        mesa?.zoom("menos")
    }

    @objc private func ajustar() {
        mesa?.zoom("ajustar")
    }

    @objc private func cerrarActual() {
        guard !mostrandoLista, let n = mesa?.actual else { return }
        cerrarPestana(n)
    }

    @objc private func documentos() {
        verLista()
    }
}
