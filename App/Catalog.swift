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

    var item: IlotItem {
        IlotItem(title: label ?? name, symbol: symbol, color: color, kind: kind, target: urls.first ?? name)
    }
}

extension IlotItem {
    /// Ce que reçoit le raccourci : le nom d'une app, ou une adresse à ouvrir.
    var answer: String { kind == .shortcut ? Runner.shortcutURL(self)?.absoluteString ?? "" : target }
}

enum Catalog {
    /// Lien iCloud du raccourci prêt à installer. nil tant qu'il n'existe pas.
    static let shortcutLink: URL? = nil

    /// Les noms à écrire dans les « Si » du raccourci.
    static var needShortcut: [String] { apple.filter { $0.kind == .app || $0.kind == .torch }.map(\.name) }

    static let apple: [KnownApp] = [
        KnownApp(name: "Appareil photo", symbol: "camera.fill", color: "gray", kind: .app, label: "Caméra"),
        KnownApp(name: "Lampe torche", symbol: "flashlight.off.fill", color: "yellow", kind: .torch, label: "Lampe"),
        KnownApp(name: "Minuteur", symbol: "timer", color: "orange", kind: .timer),
        KnownApp(name: "Notes", symbol: "note.text", color: "yellow", urls: ["mobilenotes://"]),
        KnownApp(name: "Calculette", symbol: "equal.square.fill", color: "orange", kind: .app),
        KnownApp(name: "Plans", symbol: "map.fill", color: "green", urls: ["maps://"]),
        KnownApp(name: "Téléphone", symbol: "phone.fill", color: "green", kind: .app),
        KnownApp(name: "Messages", symbol: "message.fill", color: "green", kind: .app),
        KnownApp(name: "FaceTime", symbol: "video.fill", color: "green", kind: .app),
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

    static let symbols = [
        "star.fill", "heart.fill", "bolt.fill", "house.fill", "briefcase.fill", "graduationcap.fill",
        "message.fill", "phone.fill", "video.fill", "envelope.fill", "person.fill", "person.2.fill",
        "camera.fill", "photo.fill", "music.note", "headphones", "waveform", "mic.fill",
        "play.rectangle.fill", "tv.fill", "gamecontroller.fill", "book.fill", "note.text", "checklist",
        "calendar", "timer", "map.fill", "car.fill", "bus.fill", "tram.fill",
        "moon.fill", "sun.max.fill", "battery.25percent", "personalhotspot", "wifi", "lock.fill",
        "creditcard.fill", "dollarsign", "cart.fill", "equal.square.fill", "flashlight.off.fill", "square.stack.3d.up.fill",
    ]

    private static func items(_ names: String...) -> [IlotItem] {
        names.compactMap { name in apple.first { $0.name == name }?.item }
    }

    static var defaults: [IlotGroup] {
        [
            IlotGroup(title: "Essentiel", symbol: "square.grid.2x2.fill",
                      items: items("Appareil photo", "Lampe torche", "Minuteur", "Notes", "Calculette")),
            IlotGroup(title: "Contact", symbol: "person.fill", items: items("Téléphone", "Messages", "FaceTime")),
            IlotGroup(title: "Médias", symbol: "music.note", items: items("Musique", "Photos", "Podcasts", "Plans")),
        ]
    }
}
