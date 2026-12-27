import Foundation

/// Un texte dans la langue de l'iPhone. Les clés sont en français.
func L(_ key: String.LocalizationValue) -> String { String(localized: key) }

enum Lang {
    /// Le même mot dans toutes les langues de l'app, pour retraduire un nom enregistré.
    static func variants(_ key: String) -> Set<String> {
        var all: Set<String> = [key]
        for language in Bundle.main.localizations {
            if let path = Bundle.main.path(forResource: language, ofType: "lproj"), let bundle = Bundle(path: path) {
                all.insert(bundle.localizedString(forKey: key, value: key, table: nil))
            }
        }
        return all
    }

    static func word(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: key, table: nil) }
}
