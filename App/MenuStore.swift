import Foundation
import Observation

struct Toast: Equatable {
    var text: String
    var canUndo = false
}

/// Le menu de l'utilisateur, enregistré sur l'iPhone, avec de quoi revenir en arrière.
@MainActor
@Observable
final class MenuStore {
    static let shared = MenuStore()
    private static let key = "menu.v2"

    private(set) var groups: [IlotGroup]
    var toast: Toast?
    private var history: [[IlotGroup]] = []

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode([IlotGroup].self, from: data), !saved.isEmpty {
            // La 0.5 croyait pouvoir ouvrir ces apps par une adresse.
            let old = ["camera://": "Appareil photo", "calc://": "Calculette", "mobilephone://": "Téléphone",
                       "messages://": "Messages", "facetime://": "FaceTime"]
            groups = saved.map { group in
                var group = group
                group.items = group.items.map { item in
                    var item = item
                    if let name = old[item.target] { item.kind = .app; item.target = name }
                    // Avant la 0.9, ces trois apps ne marchaient qu'avec le raccourci.
                    if item.kind == .app, let kind = ["Téléphone": IlotKind.phone, "Messages": .messages, "FaceTime": .facetime][item.target] {
                        item.kind = kind
                    }
                    if item.kind == .torch, !Lang.variants("Lampe torche").contains(item.target) { item.target = "Lampe torche" }
                    return item
                }
                return group
            }
            for (index, color) in ["blue", "green", "pink"].enumerated() where groups.indices.contains(index) && groups[index].color == nil {
                groups[index].color = color
            }
            // Les noms d'origine suivent la langue de l'iPhone. Ceux que l'utilisateur a changés restent.
            for g in groups.indices {
                for word in ["Essentiel", "Contact", "Médias"] where Lang.variants(word).contains(groups[g].title) {
                    groups[g].title = Lang.word(word)
                }
                for i in groups[g].items.indices {
                    guard let known = Catalog.known(groups[g].items[i]) else { continue }
                    let names = Lang.variants(known.label ?? known.name).union(Lang.variants(known.name)).union(["Lampe", "Lamp"])
                    if names.contains(groups[g].items[i].title) { groups[g].items[i].title = known.title }
                }
            }
            // Un groupe compte cinq cases : la sixième part dans un autre groupe.
            for index in groups.indices {
                while groups[index].items.count > IlotMenu.maxItems {
                    let extra = groups[index].items.removeLast()
                    if let room = groups.lastIndex(where: { $0.items.count < IlotMenu.maxItems }) { groups[room].items.append(extra) }
                }
            }
            save()
        } else {
            groups = Catalog.defaults
            save()   // les identifiants doivent rester les mêmes d'un lancement à l'autre
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(groups) { UserDefaults.standard.set(data, forKey: Self.key) }
    }

    func item(_ id: String) -> IlotItem? { groups.flatMap(\.items).first { $0.id == id } }

    private func place(_ id: String) -> (Int, Int)? {
        for (g, group) in groups.enumerated() {
            if let i = group.items.firstIndex(where: { $0.id == id }) { return (g, i) }
        }
        return nil
    }

    private func change(_ message: String?, _ edit: (inout [IlotGroup]) -> Void) {
        let before = groups
        edit(&groups)
        guard groups != before else { return }
        history.append(before)
        save()
        if let message { toast = Toast(text: message, canUndo: true) }
    }

    func add(_ item: IlotItem, to group: Int) {
        guard groups.indices.contains(group), groups[group].items.count < IlotMenu.maxItems else { return }
        change(L("\(item.title) est dans ton îlot")) { $0[group].items.append(item) }
    }

    func replace(_ id: String, with item: IlotItem) {
        guard let (g, i) = place(id) else { return }
        change(L("\(item.title) est dans ton îlot")) { $0[g].items[i] = item }
    }

    func update(_ item: IlotItem) {
        guard let (g, i) = place(item.id) else { return }
        change(nil) { $0[g].items[i] = item }
    }

    func update(_ group: IlotGroup) {
        guard let index = groups.firstIndex(where: { $0.id == group.id }) else { return }
        change(nil) {
            $0[index].title = group.title
            $0[index].symbol = group.symbol
            $0[index].color = group.color
        }
    }

    func remove(_ id: String) {
        guard let (g, i) = place(id) else { return }
        change(L("\(groups[g].items[i].title) est retiré")) { $0[g].items.remove(at: i) }
    }

    /// Échange deux fonctions : les autres gardent leur case.
    func swap(_ id: String, with other: String) {
        guard id != other, let (g1, i1) = place(id), let (g2, i2) = place(other) else { return }
        change(L("Fonctions échangées")) {
            let first = $0[g1].items[i1]
            $0[g1].items[i1] = $0[g2].items[i2]
            $0[g2].items[i2] = first
        }
    }

    func reset() { change(L("Menu de départ remis")) { $0 = Catalog.defaults } }

    func undo() {
        guard let previous = history.popLast() else {
            toast = Toast(text: L("Rien à annuler"))
            return
        }
        groups = previous
        save()
        toast = Toast(text: L("C’est annulé"))
    }
}
