import Cocoa

/// Vue conteneur qui dessine uniquement le fond gris de la fenêtre.
///
/// Les bordures et ombres sont gérées par WindowFrameView (superposée au-dessus).
final class WindowContainerView: NSView {

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Fond : gris clair comme la zone de contenu de Snow Leopard (#ededed)
        let backgroundColor = NSColor(calibratedWhite: 0.929, alpha: 1.0)
        backgroundColor.setFill()
        bounds.fill()
    }
}