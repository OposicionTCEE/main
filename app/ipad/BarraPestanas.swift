// La app del iPad (0.58, F6; main/VISOR.md §13) · La barra de arriba: el botón Documentos y las pestañas de los PDF abiertos.
//
// Como las pestañas de la Mesa en el Mac (mesa.js), pero nativas: un toque en una pestaña la pone a la vista; su ×, la cierra;
// Documentos enseña la lista de los PDF del iPad. Si hay muchas, las pestañas se desplazan a lo ancho. Desde la 0.59, a la
// derecha, la lupa: abre (o cierra) la barra de búsqueda del PDF a la vista (BuscadorTactil.swift); con la lista, apagada.
// Desde la 0.60, el nombre de la pestaña con marcas sin guardar acaba en « •» (MesaTactil.lista): se pone al día sin rehacerla.

import UIKit

/// Una pestaña de la barra: el nombre del PDF y su ×
final class FichaPestana: UIView {
    let n: Int
    private let titulo = UILabel()
    private let botonCerrar = UIButton(type: .system)
    var alElegir: (Int) -> Void = { _ in }
    var alCerrar: (Int) -> Void = { _ in }
    var activa = false {
        didSet { if activa != oldValue { ponerAspecto() } }
    }

    init(n: Int, texto: String) {
        self.n = n
        super.init(frame: .zero)
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        titulo.text = texto
        titulo.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        titulo.lineBreakMode = .byTruncatingMiddle
        addSubview(titulo)
        botonCerrar.setImage(UIImage(systemName: "xmark"), for: .normal)
        botonCerrar.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold), forImageIn: .normal)
        botonCerrar.tintColor = UIColor.secondaryLabel
        botonCerrar.accessibilityLabel = "Cerrar \(texto)"
        botonCerrar.addTarget(self, action: #selector(pulsarCerrar), for: .touchUpInside)
        addSubview(botonCerrar)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tocar)))
        ponerAspecto()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// 0.60: su texto, que cambia (« •» con marcas sin guardar)
    var texto: String {
        get { titulo.text ?? "" }
        set {
            guard titulo.text != newValue else { return }
            titulo.text = newValue
            setNeedsLayout()
        }
    }

    /// El ancho que pide: el del nombre, entre 120 y 240 puntos
    func anchoPreferido() -> CGFloat {
        let t = titulo.sizeThatFits(CGSize(width: 1000, height: 30)).width
        return min(240, max(120, ceil(t) + 12 + 32))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let b = bounds
        botonCerrar.frame = CGRect(x: b.width - 32, y: 0, width: 32, height: b.height)
        titulo.frame = CGRect(x: 12, y: 0, width: max(0, b.width - 12 - 32), height: b.height)
    }

    private func ponerAspecto() {
        backgroundColor = activa ? UIColor.systemBackground : UIColor.clear
        layer.borderWidth = activa ? 1 : 0
        layer.borderColor = UIColor.separator.cgColor
        titulo.textColor = activa ? UIColor.label : UIColor.secondaryLabel
    }

    @objc private func tocar() {
        alElegir(n)
    }

    @objc private func pulsarCerrar() {
        alCerrar(n)
    }
}

final class BarraPestanas: UIView {
    var alDocumentos: () -> Void = {}
    var alElegir: (Int) -> Void = { _ in }
    var alCerrar: (Int) -> Void = { _ in }
    /// 0.59: la lupa
    var alBuscar: () -> Void = {}
    /// 0.59: si se ve la barra de búsqueda (la lupa, resaltada)
    var buscando = false {
        didSet { if buscando != oldValue { ponerLupa() } }
    }
    /// Lo que no se puede tapar: la barra de estado, arriba, y los botones de la ventana de iPadOS 26, a la izquierda
    var margenes = UIEdgeInsets.zero {
        didSet { if margenes != oldValue { setNeedsLayout() } }
    }
    /// Alto de la barra sin la barra de estado
    static let alto: CGFloat = 50

    private let botonDocumentos = UIButton(type: .system)
    private let botonBuscar = UIButton(type: .system)        // 0.59
    private let carril = UIScrollView()
    private var fichas: [FichaPestana] = []
    private let raya = UIView()
    private var enLista = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.secondarySystemBackground
        botonDocumentos.addTarget(self, action: #selector(documentos), for: .touchUpInside)
        addSubview(botonDocumentos)
        botonBuscar.addTarget(self, action: #selector(buscar), for: .touchUpInside)
        botonBuscar.accessibilityLabel = "Buscar en este PDF"
        addSubview(botonBuscar)
        carril.showsHorizontalScrollIndicator = false
        carril.showsVerticalScrollIndicator = false
        addSubview(carril)
        raya.backgroundColor = UIColor.separator
        addSubview(raya)
        ponerBoton()
        ponerLupa()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// Las pestañas (en su orden), cuál se ve y si se ve la lista de documentos
    func poner(_ lista: [(n: Int, titulo: String)], activa: Int?, enLista: Bool) {
        self.enLista = enLista
        ponerBoton()
        botonBuscar.isEnabled = !enLista && activa != nil      // 0.59: solo con un PDF a la vista
        let antes = fichas.map { $0.n }
        let ahora = lista.map { $0.n }
        if antes != ahora {
            for f in fichas { f.removeFromSuperview() }
            var nuevas: [FichaPestana] = []
            for p in lista {
                let f = FichaPestana(n: p.n, texto: p.titulo)
                f.alElegir = { [weak self] n in self?.alElegir(n) }
                f.alCerrar = { [weak self] n in self?.alCerrar(n) }
                self.carril.addSubview(f)
                nuevas.append(f)
            }
            fichas = nuevas
        }
        for (f, p) in zip(fichas, lista) { f.texto = p.titulo }        // 0.60
        for f in fichas { f.activa = !enLista && f.n == activa }
        setNeedsLayout()
        layoutIfNeeded()
        if let f = fichas.first(where: { $0.activa }) {
            carril.scrollRectToVisible(f.frame.insetBy(dx: -8, dy: 0), animated: true)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let b = bounds
        let arriba = margenes.top
        let alto = max(0, b.height - arriba)
        let izquierda = max(8, margenes.left + 8)
        let tam = botonDocumentos.sizeThatFits(CGSize(width: 300, height: alto))
        botonDocumentos.frame = CGRect(x: izquierda, y: arriba + (alto - 36) / 2, width: ceil(tam.width), height: 36)
        let x0 = botonDocumentos.frame.maxX + 8
        let derecha = max(8, margenes.right + 8)
        // 0.59: la lupa, a la derecha del todo; las pestañas, entre Documentos y ella
        botonBuscar.frame = CGRect(x: b.width - derecha - 44, y: arriba + (alto - 36) / 2, width: 44, height: 36)
        carril.frame = CGRect(x: x0, y: arriba, width: max(0, botonBuscar.frame.minX - 8 - x0), height: alto)
        var x: CGFloat = 0
        for f in fichas {
            let w = f.anchoPreferido()
            f.frame = CGRect(x: x, y: (alto - 36) / 2, width: w, height: 36)
            x += w + 6
        }
        carril.contentSize = CGSize(width: max(0, x - 6), height: alto)
        let s = window?.windowScene?.screen.scale ?? 2
        raya.frame = CGRect(x: 0, y: b.height - 1 / s, width: b.width, height: 1 / s)
    }

    /// Documentos, resaltado mientras se ve la lista
    private func ponerBoton() {
        var c = enLista ? UIButton.Configuration.tinted() : UIButton.Configuration.plain()
        c.title = "Documentos"
        c.image = UIImage(systemName: "folder")
        c.imagePadding = 6
        c.cornerStyle = .medium
        botonDocumentos.configuration = c
    }

    /// 0.59: la lupa, resaltada mientras se ve la barra de búsqueda
    private func ponerLupa() {
        var c = buscando ? UIButton.Configuration.tinted() : UIButton.Configuration.plain()
        c.image = UIImage(systemName: "magnifyingglass")
        c.cornerStyle = .medium
        botonBuscar.configuration = c
    }

    @objc private func documentos() {
        alDocumentos()
    }

    @objc private func buscar() {
        alBuscar()
    }
}
