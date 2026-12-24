import Cocoa

/// Vue superposée qui dessine les bordures ombrées de la fenêtre.
///
/// Cette vue est ajoutée en dernier pour être dessinée par-dessus la barre de titre
/// et le contenu. Elle laisse passer les événements souris (`hitTest` renvoie nil).
final class WindowFrameView: NSView {

    /// Épaisseur de l'ombrage interne, en points.
    private let innerShadowWidth: CGFloat = 5
    /// Opacité maximale de l'ombrage interne, au bord de la fenêtre.
    private let innerShadowOpacity: CGFloat = 0.35

    // MARK: - Transparence aux événements

    /// La vue décorative n'intercepte jamais la souris : les événements
    /// sont transmis aux vues situées en dessous (barre de titre, contenu).
    override func hitTest(_ point: NSPoint) -> NSView? {
        return nil
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // -- Ombre interne : quatre bandes en dégradé (sombre → transparent) --
        let dark = NSColor(calibratedWhite: 0.0, alpha: innerShadowOpacity)
        let clear = NSColor(calibratedWhite: 0.0, alpha: 0.0)
        let w = innerShadowWidth

        // Bande supérieure : sombre tout en haut, s'estompant vers le bas.
        NSGradient(starting: dark, ending: clear)?
            .draw(in: NSRect(x: 0, y: bounds.height - w, width: bounds.width, height: w),
                  angle: -90)

        // Bande inférieure : sombre tout en bas, s'estompant vers le haut.
        NSGradient(starting: dark, ending: clear)?
            .draw(in: NSRect(x: 0, y: 0, width: bounds.width, height: w),
                  angle: 90)

        // Bande gauche : sombre au bord gauche, s'estompant vers la droite.
        NSGradient(starting: dark, ending: clear)?
            .draw(in: NSRect(x: 0, y: 0, width: w, height: bounds.height),
                  angle: 0)

        // Bande droite : sombre au bord droit, s'estompant vers la gauche.
        NSGradient(starting: dark, ending: clear)?
            .draw(in: NSRect(x: bounds.width - w, y: 0, width: w, height: bounds.height),
                  angle: 180)

        // -- Fine ligne foncée sur le pourtour de la fenêtre --
        NSColor(calibratedWhite: 0.42, alpha: 1.0).setStroke()
        let borderPath = NSBezierPath(
            rect: NSRect(x: 0.5, y: 0.5, width: bounds.width - 1, height: bounds.height - 1)
        )
        borderPath.lineWidth = 1
        borderPath.stroke()
    }
}