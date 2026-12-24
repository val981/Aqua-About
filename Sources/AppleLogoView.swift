import Cocoa

/// Vue qui affiche le logo Apple « Aqua » argenté, tel qu'il apparaît dans
/// la fenêtre « À propos de cet ordinateur » d'OS X Snow Leopard (v10.6).
///
/// Le logo est chargé depuis les ressources du bundle (image PNG avec fond
/// transparent) et est mis à l'échelle pour s'adapter au cadre de la vue.
final class AppleLogoView: NSView {

    private var logoImage: NSImage?

    // MARK: - Initialisation

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        loadLogo()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        loadLogo()
    }

    /// Charge le logo Apple depuis les ressources du bundle.
    private func loadLogo() {
        if let path = Bundle.main.path(forResource: "apple_logo", ofType: "png"),
           let image = NSImage(contentsOfFile: path) {
            logoImage = image
        }
    }

    override var isFlipped: Bool { false }

    // MARK: - Affichage

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        guard let image = logoImage else { return }

        // Mise à l'échelle du logo pour qu'il conserve ses proportions
        // (l'image source est carrée : 540×540).
        let imageWidth = image.size.width
        let imageHeight = image.size.height
        guard imageWidth > 0, imageHeight > 0 else { return }

        let scale = min(bounds.width / imageWidth, bounds.height / imageHeight)
        let scaledWidth = imageWidth * scale
        let scaledHeight = imageHeight * scale

        let x = (bounds.width - scaledWidth) / 2
        let y = (bounds.height - scaledHeight) / 2

        let targetRect = NSRect(x: x, y: y, width: scaledWidth, height: scaledHeight)

        image.draw(in: targetRect,
                   from: .zero,
                   operation: .sourceOver,
                   fraction: 1.0,
                   respectFlipped: true,
                   hints: nil)
    }
}