import ActivityKit
import AppIntents

/// Test A : l'îlot s'ouvre directement en grand (style « transient » d'Apple).
struct ShowIslandIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Test A : ouvrir l’îlot"
    static let description = IntentDescription("Ouvre le menu en grand dans la Dynamic Island.")

    func perform() async throws -> some IntentResult {
        await Runner.closeIsland()
        _ = try Activity.request(
            attributes: IlotAttributes(),
            content: ActivityContent(state: IlotAttributes.ContentState(category: nil), staleDate: nil),
            pushType: nil,
            style: .transient
        )
        return .result()
    }
}

/// Test B : l'îlot démarre en petit, puis une alerte le déplie.
struct ShowIslandAlertIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Test B : îlot avec alerte"
    static let description = IntentDescription("Ouvre le menu en petit puis le déplie avec une alerte.")

    func perform() async throws -> some IntentResult {
        await Runner.closeIsland()
        let content = ActivityContent(state: IlotAttributes.ContentState(category: nil), staleDate: nil)
        let activity = try Activity.request(attributes: IlotAttributes(), content: content, pushType: nil)
        try await Task.sleep(for: .milliseconds(500))
        await activity.update(
            content,
            alertConfiguration: AlertConfiguration(title: "Îlot", body: "Choisis une fonction", sound: .default)
        )
        return .result()
    }
}
