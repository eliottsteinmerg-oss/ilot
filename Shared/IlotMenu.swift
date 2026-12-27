import SwiftUI

/// Ce que fait une fonction du menu.
enum IlotKind: String, Codable, Hashable {
    case url        // ouvre une app par son adresse
    case shortcut   // lance un raccourci par son nom exact
    case app        // app d'Apple que seul un raccourci peut ouvrir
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
    var items: [IlotItem]
}

enum IlotMenu {
    static let maxItems = 6
    static let minutes = [1, 3, 5, 10, 15, 30]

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
        default: .gray
        }
    }
}

/// Le symbole et son nom, identiques dans l'îlot et dans l'app.
struct IlotTile: View {
    let title: String
    let symbol: String
    var tint: Color = .white
    var titleTint: Color = .white.opacity(0.8)

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(tint)
                .frame(height: 27)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(titleTint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }
}
