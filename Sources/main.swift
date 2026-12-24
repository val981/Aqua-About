import Cocoa

// MARK: - Fenêtre

/// Une fenêtre sans bordure ne peut pas devenir active par défaut : sans cette
/// sous-classe, elle n'obtient jamais le focus clavier.
final class AboutWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - Application Delegate

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var systemInfo: SystemInfo!

    func applicationDidFinishLaunching(_ notification: Notification) {
        systemInfo = SystemInfo.current()
        setupMenu()
        setupWindow()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    /// Barre de menus minimale : ⌘Q (quitter), ⌘W (fermer), ⌘M (réduire).
    private func setupMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: Localization.string("menu.quit"),
                        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: Localization.string("menu.window"))
        windowMenu.addItem(withTitle: Localization.string("menu.close"),
                           action: #selector(NSWindow.close), keyEquivalent: "w")
        windowMenu.addItem(withTitle: Localization.string("menu.minimize"),
                           action: #selector(NSWindow.miniaturize(_:)), keyEquivalent: "m")
        windowItem.submenu = windowMenu
        mainMenu.addItem(windowItem)

        NSApp.mainMenu = mainMenu
    }

    func setupWindow() {
        // Fenêtre sans barre de titre système : on dessine nous-mêmes une barre
        // de titre « brossée » (TitleBarView) en haut, pour reproduire le look
        // d'OS X Snow Leopard.
        let targetWidth: CGFloat = 410
        let targetTotalHeight: CGFloat = 470
        let titleBarHeight: CGFloat = 28

        // La fenêtre est sans bord et non redimensionnable. `.miniaturizable`
        // est indispensable pour que le bouton jaune fonctionne.
        let contentRect = NSRect(x: 0, y: 0, width: targetWidth, height: targetTotalHeight)
        window = AboutWindow(
            contentRect: contentRect,
            styleMask: [.borderless, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = Localization.string("window.title")
        window.isReleasedWhenClosed = false

        // Conteneur : fond de la fenêtre, barre de titre en haut, contenu en dessous.
        let container = WindowContainerView(frame: contentRect)

        let titleBar = TitleBarView(title: window.title, window: window)
        titleBar.frame = NSRect(x: 0, y: targetTotalHeight - titleBarHeight, width: targetWidth, height: titleBarHeight)
        titleBar.autoresizingMask = [.width]
        container.addSubview(titleBar)

        let contentView = AboutView(frame: NSRect(x: 0, y: 0, width: targetWidth, height: targetTotalHeight - titleBarHeight), info: systemInfo)
        contentView.setupContent()
        container.addSubview(contentView)

        // Bordures ombrées : vue superposée dessinée par-dessus tout.
        let frameView = WindowFrameView(frame: container.bounds)
        frameView.autoresizingMask = [.width, .height]
        container.addSubview(frameView)

        window.contentView = container

        window.center()
        window.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Main

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()