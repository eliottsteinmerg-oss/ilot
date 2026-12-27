import Foundation

/// Une app proposée, avec les adresses à essayer dans l'ordre.
struct KnownApp: Identifiable {
    let name: String
    let symbol: String
    let color: String
    var kind: IlotKind = .url
    var urls: [String] = []
    /// Nom plus court pour tenir sous l'icône.
    var label: String? = nil
    var id: String { name }
    var title: String { Lang.word(label ?? name) }

    var item: IlotItem {
        IlotItem(title: title, symbol: symbol, color: color, kind: kind, target: urls.first ?? Lang.word(name))
    }
}

extension IlotItem {
    /// Ce que reçoit le raccourci : le nom d'une app, ou une adresse à ouvrir.
    var answer: String { kind == .shortcut ? Runner.shortcutURL(self)?.absoluteString ?? "" : target }
}

enum Catalog {
    /// Lien iCloud du raccourci prêt à installer. nil tant qu'il n'existe pas.
    static let shortcutLink: URL? = nil

    private static let shortcutKinds: [IlotKind] = [.app, .torch, .phone, .messages, .facetime]

    /// L'app d'origine d'une case, même si son nom a été changé.
    static func known(_ item: IlotItem) -> KnownApp? {
        (apple + others).first { app in
            guard app.kind == item.kind else { return false }
            switch item.kind {
            case .url: return app.urls.first == item.target
            case .app: return Lang.variants(app.name).contains(item.target)
            case .shortcut: return false
            default: return true
            }
        }
    }

    /// Les noms à écrire dans les « Si » du raccourci : ceux que l'îlot renvoie vraiment.
    @MainActor static var needShortcut: [String] {
        let mine = MenuStore.shared.groups.flatMap(\.items)
        return apple.filter { shortcutKinds.contains($0.kind) }.map { app in
            mine.first { known($0)?.id == app.id }?.target ?? Lang.word(app.name)
        }
    }

    @MainActor static var torchName: String { MenuStore.shared.groups.flatMap(\.items).first { $0.kind == .torch }?.target ?? Lang.word("Lampe torche") }

    static let apple: [KnownApp] = [
        KnownApp(name: "Appareil photo", symbol: "camera.fill", color: "gray", kind: .app, label: "Caméra"),
        KnownApp(name: "Lampe torche", symbol: "flashlight.off.fill", color: "yellow", kind: .torch, label: "Flash"),
        KnownApp(name: "Minuteur", symbol: "timer", color: "orange", kind: .timer),
        KnownApp(name: "Notes", symbol: "note.text", color: "yellow", urls: ["mobilenotes://"]),
        KnownApp(name: "Calculette", symbol: "equal.square.fill", color: "orange", kind: .app),
        KnownApp(name: "Plans", symbol: "map.fill", color: "green", urls: ["maps://"]),
        KnownApp(name: "Téléphone", symbol: "phone.fill", color: "green", kind: .phone),
        KnownApp(name: "Messages", symbol: "message.fill", color: "green", kind: .messages),
        KnownApp(name: "FaceTime", symbol: "video.fill", color: "green", kind: .facetime),
        KnownApp(name: "Mail", symbol: "envelope.fill", color: "blue", urls: ["message://", "mailto:"]),
        KnownApp(name: "Musique", symbol: "music.note", color: "pink", urls: ["music://"]),
        KnownApp(name: "Photos", symbol: "photo.fill", color: "orange", urls: ["photos-redirect://"]),
        KnownApp(name: "Podcasts", symbol: "mic.fill", color: "purple", urls: ["podcasts://"]),
        KnownApp(name: "TV", symbol: "tv.fill", color: "gray", urls: ["videos://", "https://tv.apple.com"]),
        KnownApp(name: "Livres", symbol: "book.fill", color: "orange", urls: ["ibooks://"]),
        KnownApp(name: "Rappels", symbol: "checklist", color: "blue", urls: ["x-apple-reminderkit://"]),
        KnownApp(name: "Calendrier", symbol: "calendar", color: "red", urls: ["calshow://"]),
        KnownApp(name: "Contacts", symbol: "person.crop.circle.fill", color: "gray", urls: ["contacts://"]),
    ]

    static let others: [KnownApp] = [
        KnownApp(name: "YouTube", symbol: "play.rectangle.fill", color: "red", urls: ["youtube://", "https://www.youtube.com"]),
        KnownApp(name: "WhatsApp", symbol: "phone.bubble.fill", color: "green", urls: ["whatsapp://"]),
        KnownApp(name: "Instagram", symbol: "camera.circle.fill", color: "purple", urls: ["instagram://", "https://www.instagram.com"]),
        KnownApp(name: "Spotify", symbol: "music.note.list", color: "green", urls: ["spotify:", "https://open.spotify.com"]),
        KnownApp(name: "Discord", symbol: "bubble.left.and.bubble.right.fill", color: "indigo", urls: ["discord://", "https://discord.com/app"]),
        KnownApp(name: "Revolut", symbol: "creditcard.fill", color: "blue", urls: ["revolut://"]),
    ]

    private static func items(_ names: String...) -> [IlotItem] {
        names.compactMap { name in apple.first { $0.name == name }?.item }
    }

    static var defaults: [IlotGroup] {
        [
            IlotGroup(title: L("Essentiel"), symbol: "square.grid.2x2.fill", color: "blue",
                      items: items("Appareil photo", "Lampe torche", "Minuteur", "Notes", "Calculette")),
            IlotGroup(title: L("Contact"), symbol: "person.fill", color: "green", items: items("Téléphone", "Messages", "FaceTime")),
            IlotGroup(title: L("Médias"), symbol: "music.note", color: "pink", items: items("Musique", "Photos", "Podcasts", "Plans")),
        ]
    }
}
