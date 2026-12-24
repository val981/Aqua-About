import Cocoa

/// Vue de contenu principale reproduisant la fenêtre "À propos de ce Mac"
/// d'OS X Snow Leopard : logo Apple, nom du système, boutons et infos matériel.
final class AboutView: NSView {

    private let info: SystemInfo

    init(frame: NSRect, info: SystemInfo) {
        self.info = info
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Fond : gris clair uni comme la fenêtre d'origine de Snow Leopard
        // Couleur exacte : #ededed
        let backgroundColor = NSColor(calibratedWhite: 0.929, alpha: 1.0)
        backgroundColor.setFill()
        bounds.fill()

        // Ombre subtile en haut de la zone de contenu (sous la barre de titre)
        // pour donner de la profondeur, comme dans la capture d'écran
        let shadowGradient = NSGradient(
            starting: NSColor(calibratedWhite: 0.0, alpha: 0.08),
            ending: NSColor(calibratedWhite: 0.0, alpha: 0.0)
        )
        let shadowRect = NSRect(x: 0, y: bounds.height - 8, width: bounds.width, height: 8)
        shadowGradient?.draw(in: shadowRect, angle: -90)
    }

    // MARK: - Layout

    /// Ajoute toutes les sous-vues (logo, textes, boutons) avec une mise en page
    /// centrée, conservant les proportions de la fenêtre « À propos de ce Mac »
    /// d'OS X Snow Leopard, adaptées à la nouvelle hauteur de fenêtre.
    func setupContent() {
        let width = bounds.width
        let height = bounds.height

        // Marges verticales : on répartit le contenu de manière équilibrée.
        let topMargin: CGFloat = 28
        let bottomMargin: CGFloat = 20

        // -- Logo Apple -- (grand, en haut, comme la référence Snow Leopard)
        let logoHeight: CGFloat = 100
        let logoView = AppleLogoView(frame: NSRect(
            x: (width - 110) / 2,
            y: height - topMargin - logoHeight,
            width: 110,
            height: logoHeight
        ))
        addSubview(logoView)

        let belowLogo = height - topMargin - logoHeight

        // -- Nom du système (texte vectoriel, comme dans l'original Snow Leopard) --
        // Dans OS X 10.6, "Mac OS X" était rendu en texte avec la police système.
        // On reproduit ce rendu pour une fidélité maximale et une netteté parfaite.
        let wordmarkLabel = createLabel(
            text: "Mac OS X",
            font: .aqua(size: 30),
            color: .black
        )
        wordmarkLabel.frame = NSRect(x: 0, y: belowLogo - 32, width: width, height: 36)
        wordmarkLabel.alignment = .center
        addSubview(wordmarkLabel)

        // -- Version du système --
        let versionLabel = createLabel(
            text: Localization.string("version.label", info.macOSVersion),
            font: .aqua(size: 13),
            color: darkColor(0.35)
        )
        versionLabel.frame = NSRect(x: 0, y: belowLogo - 64, width: width, height: 18)
        versionLabel.alignment = .center
        addSubview(versionLabel)

        // -- Bouton "Mise à jour logicielle..." --
        let updateButton = createButton(title: Localization.string("button.software_update"), y: belowLogo - 100)
        updateButton.action = { [weak self] in
            self?.showSoftwareUpdate()
        }
        addSubview(updateButton)

        // -- Lignes d'informations (cinq lignes) --
        // « Stockage » et « Moniteurs » sont des ajouts par rapport à l'original.
        let unknown = Localization.string("value.unknown")

        var storage = unknown
        if let available = info.availableCapacity, let total = info.totalCapacity {
            storage = Localization.string(
                "storage.available_of_total",
                Localization.formatStorageSize(available),
                Localization.formatStorageSize(total)
            )
        }

        let rows: [(key: String, value: String)] = [
            ("label.processor", info.chip ?? unknown),
            ("label.memory", info.memoryBytes.map { Localization.formatMemorySize($0) } ?? unknown),
            ("label.storage", storage),
            ("label.displays", info.monitorName ?? unknown),
            ("label.startup_disk", info.startupDisk ?? unknown)
        ]

        let infoTop = belowLogo - 134
        for (index, row) in rows.enumerated() {
            addSubview(createInfoRow(
                label: Localization.string(row.key),
                value: row.value,
                y: infoTop - CGFloat(index) * 22
            ))
        }

        // -- Bouton "Plus d'infos..." --
        let moreInfoButton = createButton(title: Localization.string("button.more_info"), y: bottomMargin + 18)
        moreInfoButton.action = { [weak self] in
            self?.showMoreInfo()
        }
        addSubview(moreInfoButton)

        // -- Copyright (une ligne) --
        let copyright = createLabel(
            text: Localization.string("copyright"),
            font: .aqua(size: 9),
            color: darkColor(0.42)
        )
        copyright.frame = NSRect(x: 0, y: bottomMargin, width: width, height: 12)
        copyright.alignment = .center
        addSubview(copyright)
    }

    // MARK: - Helpers

    private func darkColor(_ white: CGFloat) -> NSColor {
        return NSColor(calibratedWhite: white, alpha: 1.0)
    }

    private func createLabel(text: String, font: NSFont, color: NSColor) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = font
        label.textColor = color
        return label
    }

    /// Crée un bouton « Aqua » centré, élargi si la traduction l'exige.
    private func createButton(title: String, y: CGFloat) -> AquaButton {
        let buttonWidth = AquaButton.fittingWidth(for: title, minimum: 170)
        let frame = NSRect(x: ((bounds.width - buttonWidth) / 2).rounded(), y: y, width: buttonWidth, height: 22)
        return AquaButton(frame: frame, title: title)
    }

    /// Crée une ligne d'information : libellé (gras) + valeur, en deux colonnes.
    private func createInfoRow(label: String, value: String, y: CGFloat) -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: y, width: bounds.width, height: 20))

        // Libellé (gras, aligné à droite dans sa colonne)
        let labelField = createLabel(text: label, font: .aqua(size: 11, bold: true), color: .black)
        labelField.frame = NSRect(x: 10, y: 0, width: 140, height: 20)
        labelField.alignment = .right
        container.addSubview(labelField)

        // Valeur (alignée à gauche) : tronquée proprement si elle est trop longue,
        // le texte complet restant visible au survol.
        let valueField = createLabel(text: value, font: .aqua(size: 11), color: .black)
        valueField.frame = NSRect(x: 156, y: 0, width: bounds.width - 166, height: 20)
        valueField.alignment = .left
        valueField.lineBreakMode = .byTruncatingTail
        valueField.allowsDefaultTighteningForTruncation = true
        valueField.toolTip = value
        container.addSubview(valueField)

        return container
    }

    // MARK: - Actions

    /// Ouvre le panneau "Mise à jour de logiciels" dans Réglages système.
    /// Le panneau lance automatiquement la recherche de mises à jour à l'ouverture.
    private func showSoftwareUpdate() {
        // Format : x-apple.systempreferences:<identifiant-du-panneau>
        if let url = URL(string: "x-apple.systempreferences:com.apple.Software-Update-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Ouvre l'app "Informations système" (l'équivalent moderne de "System Profiler").
    private func showMoreInfo() {
        let path = "/System/Applications/Utilities/System Information.app"
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }
}