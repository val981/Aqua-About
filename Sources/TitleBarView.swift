import Cocoa

/// Barre de titre personnalisée au style « brossé » d'OS X Snow Leopard.
///
/// Reproduit l'apparence de la fenêtre « À propos de ce Mac » :
/// dégradé gris métallique vertical, trois boutons ronds colorés
/// (fermer/rouge, réduire/jaune, zoom désactivé/gris) à gauche, titre
/// centré en Lucida Grande. Gère les clics sur les boutons ainsi que le
/// déplacement de la fenêtre par glissement.
final class TitleBarView: NSView {

    private let _title: String
    private weak var _window: NSWindow?

    /// Bouton sur lequel le clic a commencé (nil si aucun).
    private var _armedButton: Int? = nil
    /// Bouton actuellement dessiné enfoncé (nil si aucun).
    private var _pressedButton: Int? = nil

    /// Dernière position de la souris en coordonnées écran (pour déplacer la fenêtre).
    private var _lastMouseLocation: NSPoint = .zero
    private var _isDraggingWindow = false

    // MARK: - Animation de la croix du bouton de fermeture

    /// Progression du fondu d'apparition de la croix (0 = masquée, 1 = visible).
    private var _closeSymbolProgress: CGFloat = 0.0
    /// Cible visée par l'animation (0 = croix cachée, 1 = croix visible).
    private var _closeSymbolTarget: CGFloat = 0.0
    /// Minuteur qui fait avancer le fondu image par image.
    private var _hoverTimer: Timer?
    /// Zone de suivi de la souris pour détecter le survol des boutons.
    private var _trackingArea: NSTrackingArea?

    init(title: String, window: NSWindow) {
        self._title = title
        self._window = window
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Géométrie des boutons

    /// Diamètre des boutons ronds.
    private let buttonDiameter: CGFloat = 12
    /// Marge gauche avant le premier bouton.
    private let buttonsStartX: CGFloat = 9
    /// Espacement entre deux boutons.
    private let buttonsSpacing: CGFloat = 5

    /// Couleurs de base des boutons « feux de circulation » d'époque.
    /// (teintes légèrement plus soutenues que le plat moderne, avec dégradé)
    private func buttonBaseColor(_ index: Int) -> NSColor {
        switch index {
        case 0: return NSColor(calibratedRed: 0.93, green: 0.26, blue: 0.22, alpha: 1.0)   // rouge
        case 1: return NSColor(calibratedRed: 0.98, green: 0.74, blue: 0.14, alpha: 1.0)   // jaune
        default: return NSColor(calibratedRed: 0.13, green: 0.77, blue: 0.22, alpha: 1.0)  // vert
        }
    }

    /// Le zoom est désactivé, comme dans « À propos de ce Mac » : la fenêtre
    /// n'est pas redimensionnable.
    private let zoomButtonIndex = 2

    /// Renvoie le cadre (en coordonnées de la vue) du bouton d'index donné.
    private func buttonRect(at index: Int) -> NSRect {
        let x = buttonsStartX + CGFloat(index) * (buttonDiameter + buttonsSpacing)
        let centerY = bounds.height / 2
        return NSRect(
            x: x,
            y: centerY - buttonDiameter / 2,
            width: buttonDiameter,
            height: buttonDiameter
        )
    }

    /// Renvoie l'index du bouton sous le point donné, ou nil.
    private func buttonIndex(at point: NSPoint) -> Int? {
        for i in 0..<3 {
            if buttonRect(at: i).contains(point) {
                return i
            }
        }
        return nil
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Dégradé de la barre de titre, fidèle à Snow Leopard :
        // #f4f4f4 (haut) → #d9d9d9 (bas)
        let gradient = NSGradient(
            starting: NSColor(calibratedWhite: 0.957, alpha: 1.0),  // #f4f4f4
            ending: NSColor(calibratedWhite: 0.851, alpha: 1.0)     // #d9d9d9
        )
        gradient?.draw(in: bounds, angle: -90)

        // Fin reflet clair tout en haut (ligne de brillance)
        NSColor.white.withAlphaComponent(0.7).setStroke()
        let topHighlight = NSBezierPath()
        topHighlight.move(to: NSPoint(x: 0, y: bounds.height - 0.5))
        topHighlight.line(to: NSPoint(x: bounds.width, y: bounds.height - 0.5))
        topHighlight.lineWidth = 1
        topHighlight.stroke()

        // Ligne de séparation en bas : #999999 (comme dans la capture d'écran)
        NSColor(calibratedWhite: 0.6, alpha: 1.0).setStroke()
        let bottomLine = NSBezierPath()
        bottomLine.move(to: NSPoint(x: 0, y: 0.5))
        bottomLine.line(to: NSPoint(x: bounds.width, y: 0.5))
        bottomLine.lineWidth = 1
        bottomLine.stroke()

        // Boutons ronds colorés à gauche.
        drawButtons()

        // Titre centré, en Lucida Grande.
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.aqua(size: 13),
            .foregroundColor: NSColor(calibratedWhite: 0.1, alpha: 1.0)
        ]
        let titleString = NSAttributedString(string: _title, attributes: titleAttributes)
        let titleSize = titleString.size()
        let titleRect = NSRect(
            x: (bounds.width - titleSize.width) / 2,
            y: (bounds.height - titleSize.height) / 2,
            width: titleSize.width,
            height: titleSize.height
        )
        titleString.draw(in: titleRect)
    }

    /// Dessine les trois boutons ronds « feux de circulation » avec un léger
    /// effet 3D (dégradé + reflet), inversé quand le bouton est enfoncé.
    private func drawButtons() {
        for i in 0..<3 {
            let rect = buttonRect(at: i)
            let path = NSBezierPath(ovalIn: rect)
            let isPressed = (_pressedButton == i)
            let base = i == zoomButtonIndex
                ? NSColor(calibratedWhite: 0.76, alpha: 1.0)
                : buttonBaseColor(i)

            // Dégradé du bouton : teinte de base plus claire en haut,
            // plus foncée en bas (inversée quand le bouton est enfoncé).
            let lighter = base.blended(withFraction: 0.35, of: .white) ?? base
            let darker = base.blended(withFraction: 0.25, of: .black) ?? base

            let topColor = isPressed ? darker : lighter
            let bottomColor = isPressed ? lighter : darker

            let buttonGradient = NSGradient(starting: topColor, ending: bottomColor)
            buttonGradient?.draw(in: path, angle: -90)

            // Fine bordure plus foncée.
            NSColor(calibratedWhite: 0.35, alpha: 1.0).setStroke()
            path.lineWidth = 1
            path.stroke()

            // Reflet brillant en haut du bouton.
            let shineRect = NSRect(
                x: rect.minX + 1,
                y: rect.minY + rect.height * 0.5,
                width: rect.width - 2,
                height: rect.height * 0.42
            )
            let shinePath = NSBezierPath(ovalIn: shineRect)
            NSColor.white.withAlphaComponent(0.45).setFill()
            shinePath.fill()

            // Croix « × » du bouton de fermeture : elle apparaît en fondu
            // quand la souris survole le bouton (comme sur macOS).
            if i == 0 && _closeSymbolProgress > 0 {
                drawCloseSymbol(alpha: _closeSymbolProgress, in: rect)
            }
        }
    }

    /// Dessine la petite croix « × » centrée dans le bouton de fermeture.
    /// Le trait est fin et foncé, comme le symbole du bouton rouge de macOS.
    private func drawCloseSymbol(alpha: CGFloat, in rect: NSRect) {
        // Demi-longueur des bras de la croix (adaptée au diamètre du bouton).
        let arm: CGFloat = rect.width * 0.29
        let center = NSPoint(x: rect.midX, y: rect.midY)

        let path = NSBezierPath()
        path.move(to: NSPoint(x: center.x - arm, y: center.y - arm))
        path.line(to: NSPoint(x: center.x + arm, y: center.y + arm))
        path.move(to: NSPoint(x: center.x - arm, y: center.y + arm))
        path.line(to: NSPoint(x: center.x + arm, y: center.y - arm))
        path.lineWidth = 1.15
        path.lineCapStyle = .round

        NSColor(calibratedWhite: 0.12, alpha: alpha).setStroke()
        path.stroke()
    }

    // MARK: - Suivi de la souris (détection du survol)

    /// Configure la zone de suivi pour recevoir les événements de souris.
    private func setupTrackingArea() {
        if let area = _trackingArea {
            removeTrackingArea(area)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        _trackingArea = area
    }

    /// La zone de suivi est configurée quand la vue est ajoutée à une fenêtre.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        setupTrackingArea()
    }

    /// Met à jour la zone de suivi pour recevoir les événements de souris
    /// (déplacement, entrée, sortie) même quand l'app n'est pas active.
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        setupTrackingArea()
    }

    override func mouseMoved(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        updateHoverTarget(at: location)
    }

    override func mouseEntered(with event: NSEvent) {
        updateHoverTarget(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseExited(with event: NSEvent) {
        updateHoverTarget(at: .zero)
    }

    /// Ajuste la cible du fondu de la croix selon la position de la souris :
    /// la croix n'apparaît que lorsque le curseur est sur le bouton rouge.
    private func updateHoverTarget(at location: NSPoint) {
        // Marge d'1 point pour que le survol soit naturel.
        let closeRect = buttonRect(at: 0).insetBy(dx: -1, dy: -1)
        let newTarget: CGFloat = closeRect.contains(location) ? 1.0 : 0.0
        guard newTarget != _closeSymbolTarget else { return }
        _closeSymbolTarget = newTarget
        startHoverAnimation()
    }

    // MARK: - Animation du fondu

    /// Démarre (ou reprend) le minuteur qui fait avancer le fondu.
    private func startHoverAnimation() {
        guard _hoverTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.advanceHoverAnimation()
        }
        RunLoop.main.add(timer, forMode: .common)
        _hoverTimer = timer
    }

    /// Avance la progression du fondu d'un pas (accélération douce),
    /// puis redemande un redraw de la barre de titre.
    private func advanceHoverAnimation() {
        let diff = _closeSymbolTarget - _closeSymbolProgress
        if abs(diff) < 0.01 {
            // Arrivé à destination : on termine et on arrête le minuteur.
            _closeSymbolProgress = _closeSymbolTarget
            _hoverTimer?.invalidate()
            _hoverTimer = nil
        } else {
            // Ease-out : on parcourt 25 % du chemin restant à chaque image.
            _closeSymbolProgress += diff * 0.25
        }
        needsDisplay = true
    }

    // MARK: - Mouse handling

    /// Les boutons et le glissement répondent dès le premier clic, même quand
    /// l'application est à l'arrière-plan.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }

    override func mouseDown(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        if let index = buttonIndex(at: location) {
            guard index != zoomButtonIndex else { return }
            _armedButton = index
            _pressedButton = index
            needsDisplay = true
        } else {
            // Départ d'un glissement de fenêtre.
            _isDraggingWindow = true
            _lastMouseLocation = NSEvent.mouseLocation
        }
    }

    override func mouseDragged(with event: NSEvent) {
        // Seul le bouton sur lequel le clic a commencé peut s'enfoncer.
        if let armed = _armedButton {
            let location = convert(event.locationInWindow, from: nil)
            let pressed: Int? = buttonIndex(at: location) == armed ? armed : nil
            if pressed != _pressedButton {
                _pressedButton = pressed
                needsDisplay = true
            }
        }

        // Déplacement de la fenêtre en suivant la souris.
        if _isDraggingWindow, let window = _window {
            let currentMouseLocation = NSEvent.mouseLocation
            var origin = window.frame.origin
            origin.x += currentMouseLocation.x - _lastMouseLocation.x
            origin.y += currentMouseLocation.y - _lastMouseLocation.y
            _lastMouseLocation = currentMouseLocation
            window.setFrameOrigin(origin)
        }
    }

    override func mouseUp(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        let armed = _armedButton
        _armedButton = nil
        _pressedButton = nil
        _isDraggingWindow = false
        needsDisplay = true

        // Le clic n'est déclenché que si le relâchement se fait sur le même bouton.
        if let armed = armed, buttonIndex(at: location) == armed {
            performAction(armed)
        }
    }

    /// Exécute l'action associée au bouton (fermer, réduire).
    private func performAction(_ index: Int) {
        guard let window = _window else { return }
        switch index {
        case 0:
            window.close()
        case 1:
            window.miniaturize(nil)
        default:
            break
        }
    }
}
