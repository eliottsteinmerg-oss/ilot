import Foundation
import Observation

/// Le menu de l'utilisateur, enregistré sur l'iPhone.
@MainActor
@Observable
final class MenuStore {
    static let shared = MenuStore()
    private nonisolated static let key = "menu.v1"

    var categories: [IlotCategory] {
        didSet {
            if let data = try? JSONEncoder().encode(categories) {
                UserDefaults.standard.set(data, forKey: Self.key)
            }
        }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode([IlotCategory].self, from: data), !saved.isEmpty {
            categories = saved
        } else {
            categories = IlotMenu.defaults
            // Les identifiants doivent rester les mêmes d'un lancement à l'autre.
            if let data = try? JSONEncoder().encode(categories) {
                UserDefaults.standard.set(data, forKey: Self.key)
            }
        }
    }

    func item(_ id: String) -> IlotItem? {
        categories.flatMap(\.items).first { $0.id == id }
    }
}

struct KnownApp: Identifiable {
    let name: String
    let symbol: String
    let color: String
    let url: String
    var web: String? = nil
    var id: String { url }

    static let all: [KnownApp] = [
        KnownApp(name: "Messages", symbol: "message.fill", color: "green", url: "sms:"),
        KnownApp(name: "Music", symbol: "music.note", color: "pink", url: "music://"),
        KnownApp(name: "Maps", symbol: "map.fill", color: "teal", url: "maps://"),
        KnownApp(name: "Mail", symbol: "envelope.fill", color: "blue", url: "message://"),
        KnownApp(name: "Notes", symbol: "note.text", color: "yellow", url: "mobilenotes://"),
        KnownApp(name: "Calendar", symbol: "calendar", color: "red", url: "calshow://"),
        KnownApp(name: "Photos", symbol: "photo.fill", color: "orange", url: "photos-redirect://"),
        KnownApp(name: "Shortcuts", symbol: "square.stack.3d.up.fill", color: "indigo", url: "shortcuts://"),
        KnownApp(name: "Revolut", symbol: "creditcard.fill", color: "orange", url: "revolut://"),
        KnownApp(name: "YouTube", symbol: "play.rectangle.fill", color: "red", url: "youtube://", web: "https://www.youtube.com"),
        KnownApp(name: "Spotify", symbol: "music.note.list", color: "green", url: "spotify:", web: "https://open.spotify.com"),
        KnownApp(name: "WhatsApp", symbol: "phone.bubble.fill", color: "green", url: "whatsapp://"),
        KnownApp(name: "Instagram", symbol: "camera.fill", color: "purple", url: "instagram://", web: "https://www.instagram.com"),
        KnownApp(name: "Discord", symbol: "bubble.left.and.bubble.right.fill", color: "indigo", url: "discord://", web: "https://discord.com/app"),
    ]
}
