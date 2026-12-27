import ActivityKit
import AppIntents

struct IlotAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// nil = les 3 catégories, sinon la catégorie ouverte.
        var category: Int?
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
