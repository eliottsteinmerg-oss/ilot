import SwiftUI

/// Ce que fait une fonction du menu.
enum IlotKind: String, Codable, Hashable, CaseIterable {
    case url        // ouvre une app par son adresse
    case shortcut   // lance un raccourci par son nom exact
}

struct IlotItem: Codable, Hashable, Identifiable {
    var id = String(UUID().uuidString.prefix(6))
    var title: String
    var symbol: String
    var color: String
    var kind: IlotKind = .url
    var target: String = ""
}

struct IlotCategory: Codable, Hashable, Identifiable {
    var id = String(UUID().uuidString.prefix(6))
    var title: String
    var symbol: String
    var color: String
    var items: [IlotItem]
}

enum IlotMenu {
    static let maxItems = 6

    static let defaults: [IlotCategory] = [
        IlotCategory(title: "Open app…", symbol: "square.grid.2x2.fill", color: "blue", items: [
            IlotItem(title: "Messages", symbol: "message.fill", color: "green", target: "sms:"),
            IlotItem(title: "Music", symbol: "music.note", color: "pink", target: "music://"),
            IlotItem(title: "Maps", symbol: "map.fill", color: "teal", target: "maps://"),
            IlotItem(title: "Revolut", symbol: "creditcard.fill", color: "orange", target: "revolut://"),
        ]),
        IlotCategory(title: "Utility…", symbol: "slider.horizontal.3", color: "orange", items: [
            IlotItem(title: "Do Not Disturb", symbol: "moon.fill", color: "purple", kind: .shortcut, target: "Do Not Disturb"),
            IlotItem(title: "Low Power", symbol: "battery.25percent", color: "yellow", kind: .shortcut, target: "Low Power Mode"),
            IlotItem(title: "Hotspot", symbol: "personalhotspot", color: "green", kind: .shortcut, target: "Personal Hotspot"),
            IlotItem(title: "Reboot", symbol: "arrow.clockwise", color: "red", kind: .shortcut, target: "Reboot"),
        ]),
        IlotCategory(title: "Other…", symbol: "plus", color: "gray", items: [
            IlotItem(title: "YouTube", symbol: "play.rectangle.fill", color: "red", target: "youtube://"),
            IlotItem(title: "Recognize", symbol: "waveform", color: "indigo", kind: .shortcut, target: "Recognize Music"),
            IlotItem(title: "Log Expense", symbol: "dollarsign", color: "green", kind: .shortcut, target: "Log Expense"),
        ]),
    ]

    static let colorNames = ["blue", "teal", "green", "yellow", "orange", "red", "pink", "purple", "indigo", "brown", "gray"]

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
        case "brown": .brown
        default: .gray
        }
    }
}
