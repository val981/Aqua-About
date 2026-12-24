import Cocoa

/// Bouton au style "Aqua" d'OS X Snow Leopard :
/// rectangle arrondi, dégradé gris clair, fine bordure, texte centré.
final class AquaButton: NSView {

    private let title: String
    private var isPressed = false
    var action: (() -> Void)?

    private static let titleFontSize: CGFloat = 12

    init(frame: NSRect, title: String) {
        self.title = title
        super.init(frame: frame)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(title)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Largeur nécessaire pour afficher le titre avec ses marges, sans le rogner.
    static func fittingWidth(for title: String, minimum: CGFloat) -> CGFloat {
        let size = (title as NSString).size(withAttributes: [.font: NSFont.aqua(size: titleFontSize)])
        return max(minimum, ceil(size.width) + 24)
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let radius: CGFloat = 5
        let path = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)

        // Dégradé vertical : plus clair en haut, légèrement plus foncé en bas
        let topColor: NSColor
        let bottomColor: NSColor

        if isPressed {
            // Effet "enfoncé" : dégradé inversé
            topColor = NSColor(calibratedWhite: 0.82, alpha: 1.0)
            bottomColor = NSColor(calibratedWhite: 0.92, alpha: 1.0)
        } else {
            topColor = NSColor(calibratedWhite: 0.97, alpha: 1.0)
            bottomColor = NSColor(calibratedWhite: 0.88, alpha: 1.0)
        }

        let gradient = NSGradient(starting: topColor, ending: bottomColor)
        gradient?.draw(in: path, angle: -90)

        // Fine bordure plus foncée
        NSColor(calibratedWhite: 0.55, alpha: 1.0).setStroke()
        path.lineWidth = 1
        path.stroke()

        // Reflet brillant en haut (style "Aqua")
        let shinePath = NSBezierPath(roundedRect: NSRect(
            x: bounds.minX + 1,
            y: bounds.maxY - bounds.height * 0.45,
            width: bounds.width - 2,
            height: bounds.height * 0.4
        ), xRadius: radius - 1, yRadius: radius - 1)
        NSColor.white.withAlphaComponent(0.4).setFill()
        shinePath.fill()

        // Texte centré
        let textAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.aqua(size: AquaButton.titleFontSize),
            .foregroundColor: NSColor(calibratedWhite: 0.1, alpha: 1.0)
        ]
        let attributedString = NSAttributedString(string: title, attributes: textAttributes)
        let textSize = attributedString.size()
        let textRect = NSRect(
            x: (bounds.width - textSize.width) / 2,
            y: (bounds.height - textSize.height) / 2,
            width: textSize.width,
            height: textSize.height
        )
        attributedString.draw(in: textRect)
    }

    // MARK: - Mouse handling

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }

    override func mouseDown(with event: NSEvent) {
        setPressed(true)
    }

    override func mouseDragged(with event: NSEvent) {
        // Le bouton se relève quand la souris en sort, et se réenfonce au retour.
        setPressed(bounds.contains(convert(event.locationInWindow, from: nil)))
    }

    override func mouseUp(with event: NSEvent) {
        setPressed(false)
        if bounds.contains(convert(event.locationInWindow, from: nil)) {
            action?()
        }
    }

    private func setPressed(_ pressed: Bool) {
        guard pressed != isPressed else { return }
        isPressed = pressed
        needsDisplay = true
    }

    override func accessibilityPerformPress() -> Bool {
        action?()
        return true
    }
}
