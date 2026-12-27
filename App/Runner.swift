import UIKit

/// Ferme le menu puis lance la fonction choisie.
@MainActor
enum Runner {
    /// Renvoie un message si la fonction n'a pas pu s'ouvrir.
    static func run(_ id: String) async -> String? {
        await closeIsland()
        guard let item = MenuStore.shared.item(id) else {
            return "Cette fonction n’existe plus. Rouvre l’îlot pour mettre le menu à jour."
        }
        return await run(item)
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
        parts.host = "run-shortcut"
        parts.queryItems = [URLQueryItem(name: "name", value: item.target)]
        return parts.url
    }
}
