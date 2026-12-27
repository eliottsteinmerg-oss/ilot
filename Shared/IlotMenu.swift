import SwiftUI

/// Ce que fait une fonction du menu.
enum IlotKind: String, Codable, Hashable {
    case url        // ouvre une app par son adresse
    case shortcut   // lance un raccourci par son nom exact
    case app        // app d'Apple que seul un raccourci peut ouvrir
    case phone, messages, facetime   // une personne à choisir, ou l'app entière avec un raccourci
    case torch      // même chose pour la lampe : iOS l'éteint si l'app est en arrière-plan
    case timer      // choisit une durée sans quitter l'îlot
}

struct IlotItem: Codable, Hashable, Identifiable {
    var id = String(UUID().uuidString.prefix(6))
    var title: String
    var symbol: String
    var color: String
    var kind: IlotKind = .url
    var target: String = ""
}

struct IlotGroup: Codable, Hashable, Identifiable {
    var id = String(UUID().uuidString.prefix(6))
    var title: String
    var symbol: String
    var color: String?
    var items: [IlotItem]
}

enum IlotMenu {
    /// Une seule rangée : cinq cases, toujours à la même place.
    static let maxItems = 5
    static let minutes = [1, 5, 10, 15, 30]

    static let colorNames = ["red", "orange", "yellow", "green", "teal", "blue", "indigo", "purple", "pink", "gray", "white"]

    /// nil pour blanc : le symbole prend alors la couleur du texte, clair ou sombre.
    static func tint(_ name: String?) -> Color? {
        guard let name, name != "white" else { return nil }
        return color(name)
    }

    static func color(_ name: String) -> Color {
        switch name {
        case "blue": .blue
        case "teal": .teal
        case "green": .green
        case "yellow": .yellow
        case "orange": .orange
        case "red": .red
        case "pink": .pink
        case "purple": .purple
        case "indigo": .indigo
        case "white": .white
        default: .gray
        }
    }
}
