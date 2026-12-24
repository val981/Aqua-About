import Foundation

/// Gestion de la localisation : détecte la langue de l'OS, charge les
/// traductions depuis le dossier `.lproj` correspondant, et fournit un
/// formatage des nombres et des unités adapté à la langue.
///
/// Le mécanisme est celui d'OS X : chaque langue dispose d'un dossier
/// `Resources/<code>.lproj/Localizable.strings`. La langue est détectée
/// automatiquement à partir des préférences de l'utilisateur.
enum Localization {

    // MARK: - Langues supportées

    /// Codes des langues supportées (noms des dossiers `.lproj`).
    /// La priorité suit l'ordre des préférences de l'utilisateur, pas cette liste.
    static let supportedLanguages: [String] = [
        "fr", "en", "es", "it", "de", "zh-Hans", "zh-Hant"
    ]

    /// Langue de repli (langue source du projet).
    static let fallbackLanguage = "fr"

    // MARK: - Détection de la langue

    /// Langue courante, détectée depuis les préférences de l'OS.
    /// Retourne le premier code de langue supporté parmi les préférences
    /// de l'utilisateur, ou la langue de repli si aucune ne correspond.
    static let currentLanguage: String = detectLanguage()

    /// Détermine la langue à partir des préférences de l'OS.
    private static func detectLanguage() -> String {
        let preferred = Locale.preferredLanguages

        // Pour chaque langue préférée de l'OS, on extrait le code "pur"
        // (sans région) et on vérifie s'il est supporté.
        for identifier in preferred {
            if let code = normalizedCode(from: identifier),
               supportedLanguages.contains(code) {
                return code
            }
        }

        return fallbackLanguage
    }

    /// Extrait le code de langue d'un identifiant de locale.
    /// Gère les codes à composante d'écriture : `zh-Hans-CN` → `zh-Hans`,
    /// `zh-Hant-TW` → `zh-Hant`. Pour les autres, `fr-FR` → `fr`.
    private static func normalizedCode(from identifier: String) -> String? {
        let parts = identifier.split(separator: "-").map(String.init)
        guard let language = parts.first else { return nil }

        // Le chinois se distingue par l'écriture (simplifié/traditionnel),
        // et non par la région : on extrait donc le composant d'écriture.
        if language.lowercased() == "zh" {
            if parts.count >= 2 {
                let script = parts[1].lowercased()
                if script == "hans" { return "zh-Hans" }
                if script == "hant" { return "zh-Hant" }
            }
            // Sans composant d'écriture explicite, on se fie à la région,
            // puis on retombe sur le chinois simplifié (majoritaire).
            if parts.count >= 2 {
                let region = parts[1].lowercased()
                if region == "tw" || region == "hk" || region == "mo" {
                    return "zh-Hant"
                }
            }
            return "zh-Hans"
        }

        return language
    }

    // MARK: - Chargement des traductions

    /// Dictionnaire de traductions de la langue courante.
    private static let translations: [String: String] = {
        guard let path = Bundle.main.path(forResource: currentLanguage, ofType: "lproj"),
              let languageBundle = Bundle(path: path),
              let url = languageBundle.path(forResource: "Localizable", ofType: "strings"),
              let dict = NSDictionary(contentsOfFile: url) as? [String: String] else {
            return [:]
        }
        return dict
    }()

    // MARK: - API de traduction

    /// Retourne la traduction d'une clé pour la langue courante.
    /// Si la clé est absente, retourne la clé elle-même (comportement
    /// standard d'`NSLocalizedString`).
    static func string(_ key: String) -> String {
        return translations[key] ?? key
    }

    /// Retourne la traduction d'une clé avec des arguments de formatage.
    static func string(_ key: String, _ arguments: CVarArg...) -> String {
        let format = string(key)
        return String(format: format, locale: locale, arguments: arguments)
    }

    // MARK: - Formatage des nombres et des unités

    /// Locale courante, utilisée pour le formatage des nombres
    /// (séparateur décimal, etc.).
    static var locale: Locale {
        return Locale(identifier: currentLanguage)
    }

    /// Formate un nombre avec le séparateur décimal de la langue courante.
    static func formatNumber(_ value: Double, fractionDigits: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = fractionDigits
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    /// Formate une taille en octets pour la mémoire : utilise l'unité binaire
    /// (GiB), comme fait macOS dans le panneau « À propos de ce Mac ».
    static func formatMemorySize(_ bytes: Int64) -> String {
        let gb = Double(bytes) / 1_073_741_824.0  // 2^30
        if gb >= 1.0 {
            return "\(formatNumber(gb, fractionDigits: 0)) \(string("unit.gigabyte"))"
        }
        let mb = Double(bytes) / 1_048_576.0
        return "\(formatNumber(mb, fractionDigits: 0)) \(string("unit.megabyte"))"
    }

    /// Formate une taille en octets pour le stockage : utilise l'unité décimale
    /// (GB), comme font les Réglages Système de macOS, avec le formatage
    /// localisé (ex. : « 151,81 Go » en français, « 151.81 GB » en anglais).
    static func formatStorageSize(_ bytes: Int64) -> String {
        let gb = Double(bytes) / 1_000_000_000.0  // 10^9
        if gb >= 1.0 {
            return "\(formatNumber(gb, fractionDigits: 2)) \(string("unit.gigabyte"))"
        }
        let mb = Double(bytes) / 1_000_000.0
        return "\(formatNumber(mb, fractionDigits: 2)) \(string("unit.megabyte"))"
    }
}