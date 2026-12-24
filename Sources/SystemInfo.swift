import Cocoa

/// Informations affichées dans la fenêtre, récupérées via les API natives
/// (sysctl, NSScreen, URLResourceValues) — aucun sous-processus.
///
/// Une valeur `nil` signifie « non détectée » : la vue affiche alors le texte
/// localisé « Inconnu ».
struct SystemInfo {

    /// Nom de la puce ou du processeur (ex. : « Apple M3 Pro »).
    var chip: String?
    /// Mémoire vive totale, en octets.
    var memoryBytes: Int64?
    /// Nom de l'écran principal, déjà localisé par macOS.
    var monitorName: String?
    /// Nom du volume de démarrage.
    var startupDisk: String?
    /// Capacité totale du volume de démarrage, en octets.
    var totalCapacity: Int64?
    /// Capacité disponible (espace purgeable inclus), en octets.
    var availableCapacity: Int64?
    /// Version de macOS (ex. : « 15.2 »).
    var macOSVersion = ""

    // MARK: - Collecte

    static func current() -> SystemInfo {
        var info = SystemInfo()
        info.collectHardware()
        info.collectDisplay()
        info.collectStartupVolume()
        info.collectMacOSVersion()
        return info
    }

    private mutating func collectHardware() {
        chip = sysctlString("machdep.cpu.brand_string")
        let physicalMemory = ProcessInfo.processInfo.physicalMemory
        if physicalMemory > 0 {
            memoryBytes = Int64(physicalMemory)
        }
    }

    private mutating func collectDisplay() {
        // `screens.first` est l'écran principal (celui de la barre de menus).
        monitorName = NSScreen.screens.first?.localizedName
    }

    private mutating func collectStartupVolume() {
        let url = URL(fileURLWithPath: "/")
        // Capacité « pour un usage important » : inclut l'espace purgeable,
        // comme les Réglages Système de macOS.
        let keys: Set<URLResourceKey> = [
            .volumeNameKey,
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey
        ]
        guard let values = try? url.resourceValues(forKeys: keys) else { return }
        startupDisk = values.volumeName
        totalCapacity = values.volumeTotalCapacity.map { Int64($0) }
        availableCapacity = values.volumeAvailableCapacityForImportantUsage
    }

    private mutating func collectMacOSVersion() {
        // Format « majeure.mineure » (comme « Version 10.6 » sous Snow Leopard),
        // avec la version corrective uniquement si elle est non nulle.
        let version = ProcessInfo.processInfo.operatingSystemVersion
        macOSVersion = "\(version.majorVersion).\(version.minorVersion)"
        if version.patchVersion > 0 {
            macOSVersion += ".\(version.patchVersion)"
        }
    }
}

// MARK: - Helper sysctl

/// Lit une valeur sysctl de type chaîne.
private func sysctlString(_ name: String) -> String? {
    var size = 0
    guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
    var bytes = [CChar](repeating: 0, count: size)
    guard sysctlbyname(name, &bytes, &size, nil, 0) == 0 else { return nil }
    return String(cString: bytes)
}
