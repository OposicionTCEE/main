// La app del iPad (0.60.1, F6; main/VISOR.md §13) · La paleta de la Mesa: las herramientas (Seleccionar, Comentario,
// Resaltador y Texto) y, debajo, deshacer y rehacer.
//
// Como PaletaMesa en el Mac (TCEE.swift: TarjetaMesa, BotonMesa y AsaPaleta), con UIKit: una tarjeta del papel de la Mesa con
// su filo y su sombra; arriba, el asa para moverla (se recuerda dónde se dejó, en partes del sitio que hay, para que siga en su
// lado al girar el iPad); un botón por herramienta, la elegida con el color de acento y el icono en blanco; en el Resaltador,
// el icono de su modo, una rayita de su color y el triángulo de su menú: pulsado otra vez (o manteniéndolo pulsado), los
// colores en fila y los modos, como en el Mac. Debajo, solo en el iPad (en el Mac, ⌘Z y el menú Edición), deshacer y rehacer,
// apagados si no hay nada que deshacer o rehacer. Los botones miden 40 puntos (en el Mac, 32): el dedo necesita más. Qué hace
// cada botón lo decide MesaTactil.
// Desde la 0.61, el Lápiz (escribir a mano con el Apple Pencil), debajo del Texto: como el Resaltador, con una rayita de su
// color y su menú (los colores de la tinta, en fila, y los grosores); y la paleta se puede llevar junto a la punta del Pencil
// (al apretar el Pencil Pro: `llevar`).

import UIKit

/// Los colores de la Mesa (EstiloMesa en TCEE.swift), claros y oscuros
enum EstiloTactil {
    static func dinamico(_ claro: String, _ oscuro: String) -> UIColor {
        return UIColor { t in MarcasTactil.color(t.userInterfaceStyle == .dark ? oscuro : claro) }
    }
    static let papel = dinamico("#FBFBFA", "#19191B")
    static let tinta = dinamico("#1D1E20", "#ECECEA")
    static let gris = dinamico("#6C6F75", "#9C9FA5")
    static let linea = dinamico("#E6E6E3", "#2B2B2E")
    static let realce = dinamico("#F0F0ED", "#242427")
    /// Lo que tardan las transiciones (como EstiloMesa.rapido)
    static let rapido: TimeInterval = 0.12
}

/// Un botón de la paleta, como BotonMesa: redondeado; la herramienta elegida, con el color de acento y el icono en blanco; al
/// apretarlo, el gris de la Mesa; con `barra`, una rayita de color abajo en el medio (el color del Resaltador) y, con
/// `triangulo`, el triángulo de la esquina de abajo a la derecha (tiene menú)
final class BotonPaletaTactil: UIButton {
    var elegido = false { didSet { if elegido != oldValue { pintar() } } }
    var barra: UIColor? { didSet { pintar() } }
    var triangulo = false { didSet { if triangulo != oldValue { pintar() } } }
    private let raya = UIView()
    private let marcaMenu = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 8
        raya.isUserInteractionEnabled = false
        raya.layer.cornerRadius = 1.25
        raya.isHidden = true
        addSubview(raya)
        marcaMenu.isHidden = true
        layer.addSublayer(marcaMenu)
        _ = registerForTraitChanges([UITraitUserInterfaceStyle.self], action: #selector(pintarDeNuevo))
        pintar()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    /// El icono (un símbolo de SF Symbols, de 17 puntos y trazo fino, como los de 15 del Mac)
    func ponerSimbolo(_ nombre: String) {
        let c = UIImage.SymbolConfiguration(pointSize: 17, weight: .light)
        setImage(UIImage(systemName: nombre, withConfiguration: c), for: .normal)
    }

    override var isHighlighted: Bool { didSet { pintar() } }
    override var isEnabled: Bool { didSet { pintar() } }

    override func layoutSubviews() {
        super.layoutSubviews()
        raya.frame = CGRect(x: bounds.midX - 7, y: bounds.maxY - 5, width: 14, height: 2.5)
        let t = UIBezierPath()
        t.move(to: CGPoint(x: bounds.maxX - 3, y: bounds.maxY - 9))
        t.addLine(to: CGPoint(x: bounds.maxX - 3, y: bounds.maxY - 3))
        t.addLine(to: CGPoint(x: bounds.maxX - 9, y: bounds.maxY - 3))
        t.close()
        marcaMenu.path = t.cgPath
    }

    @objc private func pintarDeNuevo() {
        pintar()
    }

    /// Como BotonMesa.pintar: el fondo (acento si es la elegida; si no, el gris al apretar) y el color del icono
    private func pintar() {
        let fondo: UIColor? = elegido ? tintColorDeLaApp : (isHighlighted ? EstiloTactil.linea : nil)
        backgroundColor = fondo
        let icono: UIColor = elegido ? .white : (isEnabled ? EstiloTactil.tinta : EstiloTactil.gris.withAlphaComponent(0.45))
        imageView?.tintColor = icono
        tintColor = icono
        raya.backgroundColor = barra
        raya.isHidden = barra == nil
        marcaMenu.isHidden = !triangulo
        marcaMenu.fillColor = (elegido ? UIColor.white : EstiloTactil.gris).resolvedColor(with: traitCollection).cgColor
    }

    /// El color de acento del iPad (el azul del sistema si la app no tiene otro), el de la herramienta elegida
    private var tintColorDeLaApp: UIColor { UIColor.systemBlue }
}

/// El asa de la paleta: una rayita redondeada en el medio (AsaPaleta en el Mac); arrastrándola se mueve la paleta
final class AsaPaletaTactil: UIView {
    private let rayita = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        rayita.isUserInteractionEnabled = false
        rayita.layer.cornerRadius = 1.5
        rayita.backgroundColor = EstiloTactil.gris
        addSubview(rayita)
        accessibilityLabel = "Mover la paleta"
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        rayita.frame = CGRect(x: bounds.midX - 10, y: bounds.midY - 1.5, width: 20, height: 3)
    }
}

/// La paleta: el asa, las herramientas y deshacer y rehacer, en una tarjeta. Cuenta a MesaTactil lo que se pulsa; MesaTactil
/// le dice qué herramienta, modo y color hay (`poner`) y si hay algo que deshacer o rehacer (`ponerHistorial`)
final class PaletaTactil: UIView {
    /// Un botón de herramienta pulsado (seleccionar, comentario, resaltador o texto)
    var alPulsar: (String) -> Void = { _ in }
    /// Un modo o un color elegido en el menú del Resaltador (el modo y el color que quedan)
    var alResaltador: (String, String) -> Void = { _, _ in }
    /// 0.61: un color o un grosor elegido en el menú del Lápiz (el color y el grosor que quedan)
    var alLapiz: (String, String) -> Void = { _, _ in }
    var alDeshacer: () -> Void = {}
    var alRehacer: () -> Void = {}
    /// Se ha dejado en otro sitio (su origen, en las medidas de la vista que la contiene)
    var alSoltar: (CGPoint) -> Void = { _ in }

    /// Lo que mide cada botón, lo que va de uno a otro, el margen de los lados y lo alto del asa
    static let lado: CGFloat = 40
    static let hueco: CGFloat = 4
    static let margen: CGFloat = 6
    static let altoAsa: CGFloat = 20
    /// Lo que mide entera
    static var tamano: CGSize {
        let botones = CGFloat(HerramientasTactil.orden.count + 2)
        let alto = altoAsa + botones * (lado + hueco) + 9 + margen - hueco
        return CGSize(width: lado + 2 * margen, height: alto)
    }

    private let asa = AsaPaletaTactil(frame: .zero)
    private var botones: [String: BotonPaletaTactil] = [:]
    private let separador = UIView()
    private let deshacer = BotonPaletaTactil(frame: .zero)
    private let rehacer = BotonPaletaTactil(frame: .zero)
    private var herramienta = "seleccionar"
    private var modo = "resaltar"
    private var color = "amarillo"
    private var colorLapiz = "negro"
    private var grosorLapiz = "medio"
    private var origen = CGPoint.zero
    /// Si se está arrastrando por el asa (entonces la vista que la contiene no la coloca)
    private(set) var arrastrando = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = EstiloTactil.papel
        layer.cornerRadius = 11
        layer.borderWidth = 1
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.16
        layer.shadowRadius = 10
        layer.shadowOffset = CGSize(width: 0, height: 4)
        addSubview(asa)
        let arrastre = UIPanGestureRecognizer(target: self, action: #selector(arrastrada(_:)))
        asa.addGestureRecognizer(arrastre)
        for id in HerramientasTactil.orden {
            let b = BotonPaletaTactil(frame: .zero)
            b.ponerSimbolo(HerramientasTactil.simbolos[id] ?? "questionmark")
            b.accessibilityLabel = HerramientasTactil.titulos[id] ?? id
            b.addAction(UIAction { [weak self] _ in self?.alPulsar(id) }, for: .touchUpInside)
            addSubview(b)
            botones[id] = b
        }
        separador.backgroundColor = EstiloTactil.linea
        separador.isUserInteractionEnabled = false
        addSubview(separador)
        deshacer.ponerSimbolo("arrow.uturn.backward")
        deshacer.addAction(UIAction { [weak self] _ in self?.alDeshacer() }, for: .touchUpInside)
        rehacer.ponerSimbolo("arrow.uturn.forward")
        rehacer.addAction(UIAction { [weak self] _ in self?.alRehacer() }, for: .touchUpInside)
        addSubview(deshacer)
        addSubview(rehacer)
        ponerHistorial(deshacer: nil, rehacer: nil)
        _ = registerForTraitChanges([UITraitUserInterfaceStyle.self], action: #selector(colorear))
        colorear()
        pintar()
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let m = PaletaTactil.margen
        let l = PaletaTactil.lado
        asa.frame = CGRect(x: 0, y: 0, width: bounds.width, height: PaletaTactil.altoAsa)
        var y = PaletaTactil.altoAsa
        for id in HerramientasTactil.orden {
            botones[id]?.frame = CGRect(x: m, y: y, width: l, height: l)
            y += l + PaletaTactil.hueco
        }
        separador.frame = CGRect(x: m + 4, y: y + 2, width: l - 8, height: 1)
        y += 9
        deshacer.frame = CGRect(x: m, y: y, width: l, height: l)
        y += l + PaletaTactil.hueco
        rehacer.frame = CGRect(x: m, y: y, width: l, height: l)
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 11).cgPath
    }

    @objc private func colorear() {
        layer.borderColor = EstiloTactil.linea.resolvedColor(with: traitCollection).cgColor
    }

    /// La herramienta, el modo y el color del Resaltador de ahora (MesaTactil, como PaletaMesa.marcar)
    func poner(herramienta h: String, modo m: String, color c: String) {
        herramienta = h
        modo = m
        color = c
        pintar()
    }

    /// 0.61: el color y el grosor del Lápiz de ahora
    func ponerLapiz(color c: String, grosor g: String) {
        colorLapiz = c
        grosorLapiz = g
        pintar()
    }

    /// 0.61: llevarla junto a un punto (la punta del Pencil al apretarlo; en las medidas de la vista que la contiene), a su
    /// derecha o, si no cabe, a su izquierda, a la altura del punto; sin punto, se queda donde está y da un saltito para que
    /// se vea. `listo`, su origen nuevo (para recordarlo)
    func llevar(junto p: CGPoint?, listo: @escaping (CGPoint) -> Void) {
        guard let arriba = superview, !isHidden, !arrastrando else { return }
        let tam = bounds.size
        guard let p = p else {
            UIView.animate(withDuration: EstiloTactil.rapido, animations: { self.transform = CGAffineTransform(scaleX: 1.06, y: 1.06) },
                           completion: { _ in UIView.animate(withDuration: EstiloTactil.rapido) { self.transform = .identity } })
            return
        }
        let caja = PaletaTactil.sitio(en: arriba)
        let separacion: CGFloat = 28
        var x = p.x + separacion
        if x + tam.width > caja.maxX { x = p.x - separacion - tam.width }
        let o = PaletaTactil.dentro(CGPoint(x: x, y: p.y - tam.height / 2), tamano: tam, de: caja)
        UIView.animate(withDuration: 0.2, delay: 0, options: [.curveEaseOut, .beginFromCurrentState], animations: {
            self.center = CGPoint(x: o.x + tam.width / 2, y: o.y + tam.height / 2)
        }, completion: { _ in listo(o) })
    }

    /// Lo que se desharía y lo que se reharía (el nombre del paso; nil: nada)
    func ponerHistorial(deshacer d: String?, rehacer r: String?) {
        deshacer.isEnabled = d != nil
        rehacer.isEnabled = r != nil
        deshacer.accessibilityLabel = d.map { $0.isEmpty ? "Deshacer" : "Deshacer \($0)" } ?? "Deshacer"
        rehacer.accessibilityLabel = r.map { $0.isEmpty ? "Rehacer" : "Rehacer \($0)" } ?? "Rehacer"
    }

    /// Como PaletaMesa.pintar: la elegida, y en el Resaltador, el icono de su modo, la rayita de su color (tachar, siempre
    /// rojo) y su menú, que se abre al pulsarlo otra vez (y siempre, al mantenerlo pulsado). Desde la 0.61, el Lápiz, igual
    private func pintar() {
        for (id, b) in botones { b.elegido = id == herramienta }
        if let l = botones["lapiz"] {
            l.barra = MarcasTactil.color(LapizTactil.hex(color: colorLapiz))
            l.triangulo = true
            l.menu = menuLapiz()
            l.showsMenuAsPrimaryAction = herramienta == "lapiz"
            let nombreColor = LapizTactil.colores.first { $0.id == colorLapiz }?.titulo ?? colorLapiz
            let nombreGrosor = LapizTactil.grosores.first { $0.id == grosorLapiz }?.titulo ?? grosorLapiz
            l.accessibilityLabel = "Lápiz: \(nombreColor), \(nombreGrosor.lowercased())"
        }
        guard let r = botones["resaltador"] else { return }
        r.ponerSimbolo(HerramientasTactil.simbolos[modo] ?? "highlighter")
        let hex = modo == "tachar" ? ColorMarca.hexDe(tipo: "tachado", color: "rojo")
                                   : ColorMarca.hexDe(tipo: "resaltado", color: color)
        r.barra = MarcasTactil.color(hex)
        r.triangulo = true
        r.menu = menuResaltador()
        r.showsMenuAsPrimaryAction = herramienta == "resaltador"
        r.accessibilityLabel = "Resaltador: \(HerramientasTactil.titulosModo[modo] ?? modo), \(MarcasTactil.nombresColor[color] ?? color)"
    }

    /// El menú del Resaltador (BotonesMesa.menuResaltador): los colores, en fila, y los modos, con el de ahora marcado
    private func menuResaltador() -> UIMenu {
        let colores: [UIMenuElement] = ColorMarca.pincel.map { c in
            let hex = ColorMarca.hexDe(tipo: "resaltado", color: c)
            let imagen = UIImage(systemName: "circle.fill")?.withTintColor(MarcasTactil.color(hex), renderingMode: .alwaysOriginal)
            return UIAction(title: MarcasTactil.nombresColor[c] ?? c, image: imagen, state: c == color ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.alResaltador(self.modo, c)
            }
        }
        let modos: [UIMenuElement] = HerramientasTactil.modos.map { m in
            let imagen = UIImage(systemName: HerramientasTactil.simbolos[m] ?? "highlighter")
            return UIAction(title: HerramientasTactil.titulosModo[m] ?? m, image: imagen, state: m == modo ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.alResaltador(m, self.color)
            }
        }
        let fila = UIMenu(title: "", options: .displayInline, preferredElementSize: .small, children: colores)
        let lista = UIMenu(title: "", options: .displayInline, children: modos)
        return UIMenu(title: "Resaltador", children: [fila, lista])
    }

    /// 0.61: el menú del Lápiz: los colores de la tinta, en fila, y los grosores, con los de ahora marcados
    private func menuLapiz() -> UIMenu {
        let colores: [UIMenuElement] = LapizTactil.colores.map { c in
            let imagen = UIImage(systemName: "circle.fill")?.withTintColor(MarcasTactil.color(c.hex), renderingMode: .alwaysOriginal)
            return UIAction(title: c.titulo, image: imagen, state: c.id == colorLapiz ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.alLapiz(c.id, self.grosorLapiz)
            }
        }
        let grosores: [UIMenuElement] = LapizTactil.grosores.map { g in
            let peso: UIImage.SymbolWeight = g.id == "fino" ? .ultraLight : (g.id == "medio" ? .regular : .heavy)
            let imagen = UIImage(systemName: "scribble", withConfiguration: UIImage.SymbolConfiguration(weight: peso))
            let titulo = "\(g.titulo) (\(String(format: "%.1f", Double(g.puntos)).replacingOccurrences(of: ".", with: ",")) pt)"
            return UIAction(title: titulo, image: imagen, state: g.id == grosorLapiz ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.alLapiz(self.colorLapiz, g.id)
            }
        }
        let fila = UIMenu(title: "", options: .displayInline, preferredElementSize: .small, children: colores)
        let lista = UIMenu(title: "", options: .displayInline, children: grosores)
        return UIMenu(title: "Lápiz", children: [fila, lista])
    }

    // MARK: - Moverla por el asa (como PaletaMesa: mientras, se «levanta»)

    /// Por su centro (mientras se arrastra va algo agrandada, y con una transformación el marco no vale)
    @objc private func arrastrada(_ g: UIPanGestureRecognizer) {
        guard let arriba = superview else { return }
        let tam = bounds.size
        switch g.state {
        case .began:
            origen = center
            arrastrando = true
            levantar(true)
        case .changed:
            let d = g.translation(in: arriba)
            let o = PaletaTactil.dentro(CGPoint(x: origen.x + d.x - tam.width / 2, y: origen.y + d.y - tam.height / 2),
                                        tamano: tam, de: PaletaTactil.sitio(en: arriba))
            center = CGPoint(x: o.x + tam.width / 2, y: o.y + tam.height / 2)
        case .ended, .cancelled, .failed:
            arrastrando = false
            levantar(false)
            alSoltar(CGPoint(x: center.x - tam.width / 2, y: center.y - tam.height / 2))
        default:
            break
        }
    }

    private func levantar(_ si: Bool) {
        UIView.animate(withDuration: EstiloTactil.rapido) {
            self.layer.shadowOpacity = si ? 0.26 : 0.16
            self.transform = si ? CGAffineTransform(scaleX: 1.03, y: 1.03) : .identity
        }
    }

    /// Dónde puede ir en una vista: dentro de lo seguro, con 8 puntos de margen, y sin bajar hasta la fila de abajo (el número
    /// de la página, «Volver a la página N» y los avisos)
    static func sitio(en v: UIView) -> CGRect {
        let s = v.safeAreaInsets
        return CGRect(x: s.left + 8, y: s.top + 8, width: max(0, v.bounds.width - s.left - s.right - 16),
                      height: max(0, v.bounds.height - s.top - s.bottom - 8 - 64))
    }

    /// Un origen dentro de `caja` (si cabe)
    static func dentro(_ o: CGPoint, tamano: CGSize, de caja: CGRect) -> CGPoint {
        let x = min(max(caja.minX, o.x), max(caja.minX, caja.maxX - tamano.width))
        let y = min(max(caja.minY, o.y), max(caja.minY, caja.maxY - tamano.height))
        return CGPoint(x: x, y: y)
    }
}
