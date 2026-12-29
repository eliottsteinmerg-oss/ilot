import AlarmKit
import UIKit

/// Lance une fonction depuis l'app, quand l'îlot ne peut pas le faire seul.
@MainActor
enum Runner {
    enum Outcome {
        case left              // une autre app s'est ouverte
        case stayed(String)    // on reste dans Îlot, avec ce message
        case torch             // la lampe reste allumée tant qu'Îlot est à l'écran
        case person(IlotItem)  // il faut choisir qui joindre
        case guide             // il faut le raccourci : on explique comment le créer
    }

    static func run(_ id: String) async -> Outcome {
        guard let item = MenuStore.shared.item(id) else {
            await closeIsland()
            return .stayed(L("Cette fonction n’existe plus. Rouvre l’îlot."))
        }
        // On ouvre d'abord, pour rester le moins longtemps possible sur l'écran noir.
        let outcome = await run(item)
        await closeIsland()
        return outcome
    }

    static func run(_ item: IlotItem) async -> Outcome {
        // iOS nous interdit d'ouvrir ces apps ; le raccourci « Ilot », lui, en a le droit.
        if Helper.opens(item), Helper.installed, let url = Helper.url(item) {
            return await UIApplication.shared.open(url, options: [:]) ? .left : .guide
        }
        switch item.kind {
        case .app:
            return .guide
        case .torch:
            return .torch
        case .phone, .messages, .facetime:
            return .person(item)
        case .timer:
            let state = try? await AlarmManager.shared.requestAuthorization()
            return .stayed(state == .authorized
                ? L("Minuteur prêt. Rouvre l’îlot pour choisir la durée.")
                : L("Autorise les alarmes dans Réglages > Apps > Îlot."))
        case .shortcut:
            guard !item.target.isEmpty, let url = shortcutURL(item) else {
                return .stayed(L("Écris le nom du raccourci \(item.title)."))
            }
            if await UIApplication.shared.open(url, options: [:]) { return .left }
        case .url:
            let known = (Catalog.apple + Catalog.others).first { $0.urls.first == item.target }
            for address in known?.urls ?? [item.target] {
                if let url = URL(string: address), await UIApplication.shared.open(url, options: [:]) { return .left }
            }
        }
        return .stayed(item.target.hasPrefix("tel:") || item.target.hasPrefix("facetime:") || item.target.hasPrefix("sms:")
            ? L("Impossible de joindre \(item.title).") : L("\(item.title) n’est pas installé."))
    }

    /// Message affiché quand Raccourcis signale une erreur.
    static func shortcutError(_ url: URL) -> String {
        guard let item = MenuStore.shared.item(url.lastPathComponent) else { return L("Le raccourci n’a pas marché.") }
        return L("Le raccourci « \(item.target) » n’a pas marché. Vérifie son nom.")
    }

    nonisolated static func shortcutURL(_ item: IlotItem) -> URL? {
        var parts = URLComponents()
        parts.scheme = "shortcuts"
        parts.host = "x-callback-url"
        parts.path = "/run-shortcut"
        parts.queryItems = [
            URLQueryItem(name: "name", value: item.target),
            URLQueryItem(name: "x-error", value: "ilot://error/\(item.id)"),
        ]
        return parts.url
    }
}

/// Le raccourci « Ilot », à ajouter une seule fois.
enum Helper {
    static let name = "Ilot"
    static let key = "helperInstalled"
    /// iOS ne permet pas de le vérifier : l'utilisateur le confirme, et une erreur l'efface.
    static var installed: Bool {
        get { UserDefaults.standard.bool(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func opens(_ item: IlotItem) -> Bool { [.app, .phone, .messages, .facetime].contains(item.kind) }

    static func url(_ item: IlotItem) -> URL? {
        var parts = URLComponents()
        parts.scheme = "shortcuts"
        parts.host = "x-callback-url"
        parts.path = "/run-shortcut"
        parts.queryItems = [
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "input", value: "text"),
            URLQueryItem(name: "text", value: item.target),
            URLQueryItem(name: "x-error", value: "ilot://helper-error"),
        ]
        return parts.url
    }
}
