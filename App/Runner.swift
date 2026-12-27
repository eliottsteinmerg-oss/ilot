import ActivityKit
import UIKit

/// Ferme le menu puis lance la fonction choisie.
@MainActor
enum Runner {
    static func closeIsland() async {
        for activity in Activity<IlotAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// Renvoie un message si la fonction n'a pas pu s'ouvrir.
    static func run(_ id: String) async -> String? {
        await closeIsland()
        guard let item = IlotMenu.item(id), let url = URL(string: item.url) else {
            return "Fonction inconnue : \(id)"
        }
        let opened = await UIApplication.shared.open(url, options: [:])
        return opened ? nil : "Impossible d’ouvrir \(item.title). L’app est-elle installée ?"
    }
}
