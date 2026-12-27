import ActivityKit
import AppIntents

struct IlotAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// nil = les 3 catégories, sinon la catégorie ouverte.
        var category: Int?
    }

    /// Le menu voyage avec l'activité (4 Ko maximum) : pas besoin de dossier partagé.
    var menu: [IlotCategory]
    /// true : le choix est renvoyé au raccourci au lieu d'être ouvert par l'app.
    var returnsChoice: Bool
    var showsNames: Bool
    var usesColor: Bool

    init(menu: [IlotCategory], returnsChoice: Bool, showsNames: Bool, usesColor: Bool) {
        self.menu = menu.map { category in
            var light = category
            light.items = category.items.prefix(IlotMenu.maxItems).map { item in
                var copy = item
                copy.target = ""   // inutile à l'affichage
                return copy
            }
            return light
        }
        self.returnsChoice = returnsChoice
        self.showsNames = showsNames
        self.usesColor = usesColor
    }

    func category(_ index: Int?) -> IlotCategory? {
        guard let index, menu.indices.contains(index) else { return nil }
        return menu[index]
    }
}

func closeIsland() async {
    for activity in Activity<IlotAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
    }
}

/// Change de page dans l'îlot, sans ouvrir l'app. -1 = retour aux catégories.
struct IslandNavigateIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Changer de page"
    static let isDiscoverable = false

    @Parameter(title: "Catégorie") var category: Int

    init() {}
    init(category: Int) { self.category = category }

    func perform() async throws -> some IntentResult {
        let state = IlotAttributes.ContentState(category: category < 0 ? nil : category)
        for activity in Activity<IlotAttributes>.activities {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
        return .result()
    }
}

/// Garde le choix le temps que le raccourci le récupère.
actor ChoiceBox {
    static let shared = ChoiceBox()
    private var value: String?
    func set(_ new: String?) { value = new }
    func get() -> String? { value }
}

/// Choix d'une fonction quand le raccourci attend la réponse.
struct IslandChooseIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Choisir une fonction"
    static let isDiscoverable = false

    @Parameter(title: "Nom") var name: String

    init() {}
    init(name: String) { self.name = name }

    func perform() async throws -> some IntentResult {
        await ChoiceBox.shared.set(name)
        await closeIsland()
        return .result()
    }
}
