import UIKit

/// Ferme le menu puis lance la fonction choisie.
@MainActor
enum Runner {
    /// Renvoie un message si la fonction n'a pas pu s'ouvrir.
    static func run(_ id: String) async -> String? {
        guard let item = MenuStore.shared.item(id) else {
            await closeIsland()
            return "Cette fonction n’existe plus. Rouvre l’îlot pour mettre le menu à jour."
        }
        // On ouvre d'abord, pour rester le moins longtemps possible sur l'écran noir.
        let message = await run(item)
        await closeIsland()
        return message
    }

    /// Message affiché quand Raccourcis signale une erreur.
    static func shortcutError(_ url: URL) -> String {
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        let detail = query?.first { $0.name == "errorMessage" }?.value ?? "erreur inconnue"
        let name = MenuStore.shared.item(url.lastPathComponent).map { "« \($0.target) »" } ?? ""
        return "Le raccourci \(name) n’a pas marché : \(detail) Vérifie qu’il existe et que son nom est écrit pareil dans Mon menu."
    }

    static func run(_ item: IlotItem) async -> String? {
        guard let url = url(for: item) else { return "L’adresse de \(item.title) n’est pas valable." }
        if await UIApplication.shared.open(url, options: [:]) { return nil }
        if let web = KnownApp.all.first(where: { $0.url == item.target })?.web, let page = URL(string: web),
           await UIApplication.shared.open(page, options: [:]) {
            return nil
        }
        return "Impossible d’ouvrir \(item.title). L’app est-elle installée ?"
    }

    private static func url(for item: IlotItem) -> URL? {
        guard !item.target.isEmpty else { return nil }
        guard item.kind == .shortcut else { return URL(string: item.target) }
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
