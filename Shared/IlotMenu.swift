import SwiftUI

/// Une fonction du menu : un nom, une icône et l'adresse à ouvrir.
struct IlotItem: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let color: Color
    let url: String

    /// Lance un raccourci de l'app Raccourcis par son nom exact.
    static func shortcut(_ id: String, _ title: String, _ symbol: String, _ color: Color,
                         named name: String) -> IlotItem {
        var parts = URLComponents()
        parts.scheme = "shortcuts"
        parts.host = "run-shortcut"
        parts.queryItems = [URLQueryItem(name: "name", value: name)]
        return IlotItem(id: id, title: title, symbol: symbol, color: color,
                        url: parts.url?.absoluteString ?? "shortcuts://")
    }
}

struct IlotCategory {
    let title: String
    let symbol: String
    let color: Color
    let items: [IlotItem]
}

/// Le contenu du menu. Pour l'instant il se modifie ici : 6 fonctions maximum par catégorie.
enum IlotMenu {
    static let categories: [IlotCategory] = [
        IlotCategory(title: "Open app…", symbol: "square.grid.2x2.fill", color: .blue, items: [
            IlotItem(id: "messages", title: "Messages", symbol: "message.fill", color: .green, url: "sms:"),
            IlotItem(id: "music", title: "Music", symbol: "music.note", color: .pink, url: "music://"),
            IlotItem(id: "maps", title: "Maps", symbol: "map.fill", color: .teal, url: "maps://"),
            IlotItem(id: "revolut", title: "Revolut", symbol: "creditcard.fill", color: .orange, url: "revolut://"),
        ]),
        IlotCategory(title: "Utility…", symbol: "slider.horizontal.3", color: .orange, items: [
            .shortcut("dnd", "Do Not Disturb", "moon.fill", .purple, named: "Do Not Disturb"),
            .shortcut("power", "Low Power", "battery.25percent", .yellow, named: "Low Power Mode"),
            .shortcut("hotspot", "Hotspot", "personalhotspot", .green, named: "Personal Hotspot"),
            .shortcut("reboot", "Reboot", "arrow.clockwise", .red, named: "Reboot"),
        ]),
        IlotCategory(title: "Other…", symbol: "plus", color: .gray, items: [
            IlotItem(id: "youtube", title: "YouTube", symbol: "play.rectangle.fill", color: .red, url: "youtube://"),
            .shortcut("recognize", "Recognize", "waveform", .indigo, named: "Recognize Music"),
            .shortcut("expense", "Log Expense", "dollarsign", .green, named: "Log Expense"),
        ]),
    ]

    static func item(_ id: String) -> IlotItem? {
        categories.flatMap(\.items).first { $0.id == id }
    }

    static func category(_ index: Int?) -> IlotCategory? {
        guard let index, categories.indices.contains(index) else { return nil }
        return categories[index]
    }
}
