// La app del iPad (0.58, F6; main/VISOR.md §13) · La pantalla: la barra de arriba y, debajo, la lista de documentos o la
// lectura de la pestaña a la vista.
//
// Coloca las vistas a mano (sin Auto Layout): la barra, debajo de la barra de estado y apartada de los botones de la ventana
// de iPadOS 26 (layoutGuide(for: .safeArea(cornerAdaptation: .horizontal))); la lista y la lectura, el resto. Con un teclado
// (en el simulador, el del Mac): ⌘+, ⌘− y ⌘0, el zoom; ⌘W cierra la pestaña; ⌘O, la lista de documentos.
// Desde la 0.59: debajo de la barra, la de búsqueda cuando se abre (la lupa o ⌘F), y la lectura, debajo de ella. Copiar (⌘C)
// y buscar (⌘F, ⌘G y ⇧⌘G) van por las órdenes de edición del sistema (copy, find, findNext y findPrevious de
// UIResponderStandardEditActions), las del menú de iPadOS: así no chocan con sus atajos; ⌘[ y ⌘], volver y adelante tras un
// enlace; Esc quita lo seleccionado o cierra la búsqueda. Y la pregunta antes de abrir una web en Safari.
// Desde la 0.60: ⌘S guarda las marcas de la pestaña a la vista; al cerrar una pestaña, antes se guardan las suyas (si no se
// puede, se pregunta si cerrarla sin guardar); al pasar la app al fondo, las de todas, con el tiempo que da iPadOS para
// acabar (beginBackgroundTask); y la ventanita del comentario de una marca (ComentarioTactil).
// Desde la 0.60.1: el historial de deshacer de la pestaña a la vista para iPadOS (undoManager: ⌘Z, ⇧⌘Z, el menú Edición y los
// gestos de tres dedos; con una ventanita encima, uno aparte para lo que se escribe en ella) y Esc suelta la herramienta de
// la paleta si no hay nada seleccionado.
// Desde la 0.61.1: la carpeta de iCloud de la lista (ICloudTactil.swift) se elige con el selector de carpetas de iPadOS
// (UIDocumentPickerViewController) y sus PDF se abren con MesaTactil.abrirICloud (mientras se traen, la rueda en su fila).

import UIKit
import UniformTypeIdentifiers

final class PantallaPrincipal: UIViewController {
    private let barra = BarraPestanas(frame: .zero)
    private let lista = ListaPDF(frame: .zero)
    private let lectura = VistaLecturaTactil(frame: .zero)
    private var mesa: MesaTactil?
    /// 0.59: la barra de búsqueda, si se ve, la búsqueda que espera a que se deje de escribir y lo último buscado
    private let buscador = BarraBusquedaTactil(frame: .zero)
    private var buscando = false
    private var pedidoBuscar: DispatchWorkItem?
    private var ultimoBuscado = ""
    /// 0.59: lo que se espera tras la última tecla para buscar solo
    static let esperaBuscar: TimeInterval = 0.35
    /// iPadOS 26: lo que queda libre de los botones de la ventana, a lo ancho
    private var guiaEsquinas: UILayoutGuide?
    private var mostrandoLista = true

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.systemBackground
        lectura.isHidden = true
        view.addSubview(lectura)
        view.addSubview(lista)
        buscador.isHidden = true
        view.addSubview(buscador)
        view.addSubview(barra)
        let m = MesaTactil(vista: lectura)
        m.alCambiar = { [weak self] in self?.ponerBarra() }
        m.alAvisar = { [weak self] titulo, texto in self?.avisar(titulo, texto) }
        m.alPreguntarWeb = { [weak self] url, direccion, hecho in self?.preguntarWeb(url, direccion, hecho) }
        m.alPedirComentario = { [weak self] titulo, texto, hecho in self?.pedirComentario(titulo, texto, hecho) }     // 0.60
        m.alSoltarTeclado = { [weak self] in self?.recuperarTeclado() }                                            // 0.60.1
        m.alLlevadoICloud = { [weak self] in                                                                    // 0.61.1
            guard let self = self, self.mostrandoLista else { return }
            self.lista.recargar(abiertos: self.mesa?.rutasAbiertas ?? [])
        }
        mesa = m
        lista.alElegir = { [weak self] url in self?.abrir(url) }
        lista.alElegirICloud = { [weak self] d in self?.abrirICloud(d) }          // 0.61.1
        lista.alElegirCarpeta = { [weak self] in self?.elegirCarpetaICloud() }
        lista.alOlvidarCarpeta = { [weak self] in self?.olvidarCarpetaICloud() }
        barra.alDocumentos = { [weak self] in self?.verLista() }
        barra.alElegir = { [weak self] n in self?.verPestana(n) }
        barra.alCerrar = { [weak self] n in self?.cerrarPestana(n) }
        barra.alBuscar = { [weak self] in self?.lupa() }
        buscador.alCambiar = { [weak self] texto in self?.programarBusqueda(texto) }
        buscador.alIntro = { [weak self] texto in self?.intro(texto) }
        buscador.alPaso = { [weak self] paso in self?.pasoHallado(paso) }
        buscador.alCerrar = { [weak self] in self?.cerrarBusqueda() }
        if #available(iOS 26.0, *) {
            guiaEsquinas = view.layoutGuide(for: .safeArea(cornerAdaptation: .horizontal))
        }
        NotificationCenter.default.addObserver(self, selector: #selector(volverAlFrente(_:)),
                                               name: UIScene.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(alFondo(_:)),
                                               name: UIScene.didEnterBackgroundNotification, object: nil)     // 0.60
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
        // 0.59: con la barra de búsqueda, la lectura empieza debajo de ella
        var alto: CGFloat = 0
        if buscando && !mostrandoLista {
            alto = BarraBusquedaTactil.alto
            buscador.margenes = UIEdgeInsets(top: 0, left: seguro.left, bottom: 0, right: seguro.right)
            buscador.frame = CGRect(x: 0, y: altoBarra, width: b.width, height: alto)
        }
        lectura.frame = CGRect(x: 0, y: altoBarra + alto, width: b.width, height: max(0, b.height - altoBarra - alto))
    }

    override var canBecomeFirstResponder: Bool { true }

    /// 0.60.1: deshacer y rehacer. iPadOS busca el historial (UndoManager) por la cadena de respuesta: con él pone ⌘Z y ⇧⌘Z,
    /// Deshacer y Rehacer en el menú Edición (con el nombre del paso) y los gestos de tres dedos. El de la pestaña a la vista
    /// (o, escribiendo en un cuadro de texto, el de lo escrito: MesaTactil.deshacerActual); con una ventanita encima (el
    /// comentario de una marca), uno aparte, solo para lo que se escribe en ella; en la lista de documentos, ninguno
    private let deshacerAparte = UndoManager()
    override var undoManager: UndoManager? {
        if presentedViewController != nil { return deshacerAparte }
        if mostrandoLista { return nil }
        return mesa?.deshacerActual
    }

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
            // 0.60: las marcas se guardan solas al dejar el documento; ⌘S, ya
            UIKeyCommand(title: "Guardar las marcas", action: #selector(guardarMarcas), input: "s", modifierFlags: .command),
            UIKeyCommand(title: "Documentos", action: #selector(documentos), input: "o", modifierFlags: .command),
            // 0.59: tras seguir un enlace, volver y adelante (como en Safari y, con ⌃⌘← y ⌃⌘→, como en la Mesa del Mac); Esc,
            // fuera lo seleccionado o la búsqueda
            UIKeyCommand(title: "Volver", action: #selector(volverAtras), input: "[", modifierFlags: .command),
            UIKeyCommand(title: "Adelante", action: #selector(irAdelante), input: "]", modifierFlags: .command),
            UIKeyCommand(title: "Volver (como en el Mac)", action: #selector(volverAtras), input: UIKeyCommand.inputLeftArrow,
                         modifierFlags: [.control, .command]),
            UIKeyCommand(title: "Adelante (como en el Mac)", action: #selector(irAdelante), input: UIKeyCommand.inputRightArrow,
                         modifierFlags: [.control, .command]),
            UIKeyCommand(title: "Quitar la selección o la búsqueda", action: #selector(pulsarEsc), input: UIKeyCommand.inputEscape,
                         modifierFlags: []),
        ]
    }

    // MARK: - 0.59: copiar y buscar, con las órdenes de edición del sistema (las del menú de iPadOS y sus atajos)

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(UIResponderStandardEditActions.copy(_:)) {
            return mesa?.haySeleccion ?? false
        }
        if action == #selector(UIResponderStandardEditActions.find(_:)) {
            return hayPestanaALaVista
        }
        if action == #selector(UIResponderStandardEditActions.findNext(_:)) ||
            action == #selector(UIResponderStandardEditActions.findPrevious(_:)) {
            return hayPestanaALaVista
        }
        return super.canPerformAction(action, withSender: sender)
    }

    /// ⌘C (y Edición › Copiar): lo seleccionado del PDF, al portapapeles
    override func copy(_ sender: Any?) {
        mesa?.copiar()
    }

    /// ⌘F (y Edición › Buscar): la barra de búsqueda, con el campo listo para escribir
    override func find(_ sender: Any?) {
        abrirBusqueda()
    }

    /// ⌘G: el hallazgo siguiente (sin la barra abierta, la abre)
    override func findNext(_ sender: Any?) {
        if buscando { pasoHallado(1) } else { abrirBusqueda() }
    }

    /// ⇧⌘G: el anterior
    override func findPrevious(_ sender: Any?) {
        if buscando { pasoHallado(-1) } else { abrirBusqueda() }
    }

    /// Si se ve la lectura de una pestaña (no la lista)
    private var hayPestanaALaVista: Bool {
        return !mostrandoLista && mesa?.actual != nil
    }

    // MARK: - Lista, pestañas y lectura

    private func abrir(_ url: URL) {
        mesa?.abrir(url) { [weak self] n in
            guard let self = self, let n = n else { return }
            self.verPestana(n)
        }
    }

    /// 0.61.1: un PDF de la carpeta de iCloud: la rueda en su fila mientras se trae; después, su pestaña
    private func abrirICloud(_ d: DocumentoICloud) {
        lista.ponerTrayendo(d.url, true)
        mesa?.abrirICloud(d) { [weak self] n in
            guard let self = self else { return }
            self.lista.ponerTrayendo(d.url, false)
            guard let n = n else { return }
            self.verPestana(n)
        }
    }

    /// 0.61.1: el selector de carpetas de iPadOS (Archivos), para la carpeta de iCloud de la lista
    private func elegirCarpetaICloud() {
        guard presentedViewController == nil else { return }
        let p = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.folder], asCopy: false)
        p.delegate = self
        p.allowsMultipleSelection = false
        if let c = ICloudTactil.carpeta() { p.directoryURL = c }
        present(p, animated: true)
    }

    /// 0.61.1: olvidar la carpeta de iCloud (sus PDF, en iCloud, no cambian)
    private func olvidarCarpetaICloud() {
        ICloudTactil.olvidar()
        RegistroTactil.anotar("icloud: carpeta olvidada")
        lista.recargar(abiertos: mesa?.rutasAbiertas ?? [])
    }

    private func verPestana(_ n: Int) {
        let otra = mostrandoLista || mesa?.actual != n
        mostrandoLista = false
        lista.isHidden = true
        mesa?.mostrar(n)
        ponerBarra()
        // 0.59: con la barra de búsqueda abierta, lo mismo en la pestaña nueva (lo hallado no pasa de una a otra)
        if buscando && otra {
            view.setNeedsLayout()
            buscarAhora(buscador.texto)
        }
    }

    private func verLista() {
        mostrandoLista = true
        if buscando { cerrarBusqueda() }     // 0.59: se busca en un PDF a la vista
        mesa?.ocultarLectura()
        lista.recargar(abiertos: mesa?.rutasAbiertas ?? [])
        lista.isHidden = false
        ponerBarra()
    }

    /// Cierra una pestaña; antes, desde la 0.60, se guardan sus marcas (como Acrobat al cerrar un documento). Si no se puede,
    /// se pregunta: cerrarla sin guardarlas o dejarla abierta
    private func cerrarPestana(_ n: Int) {
        guard let m = mesa else { return }
        m.guardarAntesDeCerrar(n) { [weak self] r in
            guard let self = self, let m = self.mesa, m.existe(n) else { return }
            switch r {
            case .hecho, .nada:
                self.cerrarYa(n)
            case .fallo(let texto):
                self.preguntarCerrar(n, texto)
            }
        }
    }

    /// 0.60: no se han podido guardar las marcas de la pestaña que se cierra: ¿cerrarla sin guardarlas?
    private func preguntarCerrar(_ n: Int, _ texto: String) {
        let titulo = mesa?.titulo(n) ?? "este documento"
        let a = UIAlertController(title: "No se han podido guardar las marcas de «\(titulo)»",
                                  message: texto + "\n\nSi la cierras, se pierden las marcas que no se han guardado.",
                                  preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Dejarla abierta", style: .cancel) { [weak self] _ in self?.recuperarTeclado() })
        a.addAction(UIAlertAction(title: "Cerrar sin guardar", style: .destructive) { [weak self] _ in
            if self?.mesa?.existe(n) == true { self?.cerrarYa(n) }
            self?.recuperarTeclado()
        })
        present(a, animated: true)
    }

    private func cerrarYa(_ n: Int) {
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
        barra.buscando = buscando
    }

    private func avisar(_ titulo: String, _ texto: String) {
        let a = UIAlertController(title: titulo, message: texto, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Vale", style: .default) { [weak self] _ in self?.recuperarTeclado() })
        present(a, animated: true)
    }

    /// 0.60: la ventanita del comentario de una marca (ComentarioTactil); `hecho`, con el texto nuevo o nil
    private func pedirComentario(_ titulo: String, _ texto: String, _ hecho: @escaping (String?) -> Void) {
        guard presentedViewController == nil else {
            hecho(nil)
            return
        }
        deshacerAparte.removeAllActions()       // 0.60.1
        let hoja = ComentarioTactil.hoja(titulo: titulo, texto: texto) { [weak self] nuevo in
            self?.deshacerAparte.removeAllActions()
            hecho(nuevo)
            self?.recuperarTeclado()
        }
        present(hoja, animated: true)
    }

    /// 0.60: la app pasa al fondo: las marcas sin guardar de todas las pestañas, al PDF, con el rato que da iPadOS para
    /// acabar (si se acaba antes, lo que falte sigue sin guardar en su pestaña)
    @objc private func alFondo(_ aviso: Notification) {
        guard let m = mesa, m.hayCambios else { return }
        var tarea = UIBackgroundTaskIdentifier.invalid
        let acabar = {
            guard tarea != .invalid else { return }
            UIApplication.shared.endBackgroundTask(tarea)
            tarea = .invalid
        }
        tarea = UIApplication.shared.beginBackgroundTask(withName: "Guardar las marcas") {
            RegistroTactil.anotar("app: al fondo, sin tiempo para acabar de guardar las marcas")
            acabar()
        }
        m.guardarTodas(motivo: "al pasar al fondo") { acabar() }
    }

    /// 0.59: un enlace a una web: antes de abrirla en Safari, preguntar (nada se abre solo); `hecho`, si se abrió
    private func preguntarWeb(_ url: URL, _ direccion: String, _ hecho: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: "¿Abrir esta página web?",
                                  message: "El enlace lleva fuera del PDF, a:\n\n\(direccion)\n\nSe abrirá en Safari.",
                                  preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { [weak self] _ in
            hecho(false)
            self?.recuperarTeclado()
        })
        a.addAction(UIAlertAction(title: "Abrir en Safari", style: .default) { [weak self] _ in
            UIApplication.shared.open(url, options: [:], completionHandler: { abierta in hecho(abierta) })
            self?.recuperarTeclado()
        })
        present(a, animated: true)
    }

    /// 0.59: tras un aviso o al cerrar la búsqueda, los atajos de teclado otra vez aquí (si no se está escribiendo en el campo
    /// de búsqueda), ya cerrado el aviso
    private func recuperarTeclado() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, !self.buscador.campo.isFirstResponder else { return }
            _ = self.becomeFirstResponder()
        }
    }

    // MARK: - 0.59: la barra de búsqueda

    /// La lupa: abre la barra de búsqueda o, si ya se ve, la cierra
    private func lupa() {
        if buscando { cerrarBusqueda() } else { abrirBusqueda() }
    }

    /// Abre la barra de búsqueda (si se ve un PDF), con el campo listo para escribir; si ya había algo escrito, se busca
    private func abrirBusqueda() {
        guard hayPestanaALaVista else { return }
        if !buscando {
            buscando = true
            buscador.isHidden = false
            view.setNeedsLayout()
            view.layoutIfNeeded()
            ponerBarra()
            if !buscador.texto.isEmpty { buscarAhora(buscador.texto) }
        }
        buscador.enfocar()
    }

    /// Cierra la barra de búsqueda: fuera lo hallado y el teclado
    private func cerrarBusqueda() {
        pedidoBuscar?.cancel()
        pedidoBuscar = nil
        let estaba = buscando
        buscando = false
        buscador.isHidden = true
        buscador.campo.resignFirstResponder()
        mesa?.dejarBusqueda()
        ultimoBuscado = ""
        buscador.ponerCuenta("", hayHallazgos: false)
        if estaba {
            view.setNeedsLayout()
            ponerBarra()
        }
        recuperarTeclado()
    }

    /// Al escribir: se busca al dejar de escribir un momento (`esperaBuscar`)
    private func programarBusqueda(_ texto: String) {
        pedidoBuscar?.cancel()
        let trabajo = DispatchWorkItem { [weak self] in self?.buscarAhora(texto) }
        pedidoBuscar = trabajo
        DispatchQueue.main.asyncAfter(deadline: .now() + PantallaPrincipal.esperaBuscar, execute: trabajo)
    }

    /// Intro: si es lo mismo que lo último buscado y hay algo, el siguiente; si no, buscar ya
    private func intro(_ texto: String) {
        if texto == ultimoBuscado && (mesa?.hayHallazgos ?? false) {
            pasoHallado(1)
        } else {
            buscarAhora(texto)
        }
    }

    /// Busca ya en la pestaña a la vista (MesaTactil.buscar) y, al acabar, cuántos hay y cuál se ve
    private func buscarAhora(_ texto: String) {
        pedidoBuscar?.cancel()
        pedidoBuscar = nil
        guard buscando, let m = mesa else { return }
        ultimoBuscado = texto
        let hay = !texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        buscador.ponerCuenta(hay ? "Buscando…" : "", hayHallazgos: false)
        m.buscar(texto) { [weak self] n, i in
            guard let self = self, self.buscando, self.ultimoBuscado == texto else { return }
            self.buscador.ponerCuenta(TextoTactil.cuentaHallazgos(n, actual: i, conConsulta: hay), hayHallazgos: n > 0)
        }
    }

    /// El hallazgo siguiente (+1) o el anterior (−1)
    private func pasoHallado(_ paso: Int) {
        guard let r = mesa?.siguienteHallado(paso) else { return }
        buscador.ponerCuenta(TextoTactil.cuentaHallazgos(r.n, actual: r.i, conConsulta: true), hayHallazgos: r.n > 0)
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
        guard !mostrandoLista, presentedViewController == nil, let n = mesa?.actual else { return }
        cerrarPestana(n)
    }

    @objc private func documentos() {
        guard presentedViewController == nil else { return }
        verLista()
    }

    /// 0.60: ⌘S
    @objc private func guardarMarcas() {
        guard !mostrandoLista, presentedViewController == nil else { return }
        mesa?.guardarActual()
    }

    /// 0.59: ⌘[ y ⌘] (o ⌃⌘← y ⌃⌘→), tras seguir un enlace
    @objc private func volverAtras() {
        guard !mostrandoLista else { return }
        mesa?.volver(como: "el teclado")
    }

    @objc private func irAdelante() {
        guard !mostrandoLista else { return }
        mesa?.adelante(como: "el teclado")
    }

    /// 0.59: Esc: cierra la búsqueda o, si no la hay, quita lo seleccionado. Desde la 0.60.1, si no había nada seleccionado,
    /// suelta la herramienta de la paleta (vuelve a Seleccionar, como en el Mac)
    @objc private func pulsarEsc() {
        if buscando {
            cerrarBusqueda()
        } else {
            mesa?.soltarConEsc()
        }
    }
}

/// 0.61.1: lo que contesta el selector de carpetas
extension PantallaPrincipal: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let u = urls.first else { return }
        if ICloudTactil.elegir(u) {
            lista.recargar(abiertos: mesa?.rutasAbiertas ?? [])
            recuperarTeclado()
        } else {
            // en la vuelta siguiente: el selector aún se está cerrando y el aviso no saldría
            DispatchQueue.main.async { [weak self] in
                self?.avisar("No se ha podido usar esa carpeta",
                             "iPadOS no ha dado permiso para volver a entrar en ella. Prueba con otra.")
            }
        }
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        recuperarTeclado()
    }
}
