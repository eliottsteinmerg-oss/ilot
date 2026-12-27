import ActivityKit
import AppIntents
import UIKit

extension Notification.Name {
    static let islandOpened = Notification.Name("islandOpened")
}

/// -1 si iOS ne donne pas le niveau.
@MainActor
private func batteryNow() -> (Int, Bool) {
    let device = UIDevice.current
    device.isBatteryMonitoringEnabled = true
    let level = device.batteryLevel
    return (level < 0 ? -1 : Int((level * 100).rounded()), device.batteryState == .charging || device.batteryState == .full)
}

@discardableResult
private func openIsland(returnsChoice: Bool) async throws -> Activity<IlotAttributes> {
    await closeIsland()
    let menu = await MenuStore.shared.groups
    let (battery, charging) = await batteryNow()
    let state = IlotAttributes.ContentState(battery: battery, charging: charging)
    let activity = try Activity.request(
        attributes: IlotAttributes(
            menu: menu,
            returnsChoice: returnsChoice,
            usesColor: UserDefaults.standard.object(forKey: "usesColor") as? Bool ?? true
        ),
        content: ActivityContent(state: state, staleDate: nil),
        pushType: nil,
        style: .transient   // ouvert en grand, fermé dès qu'on touche ailleurs
    )
    NotificationCenter.default.post(name: .islandOpened, object: nil)
    return activity
}

/// L'action principale. Le nom du type ne change pas : les raccourcis déjà créés continuent de marcher.
struct ShowIslandIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Ouvrir l’îlot"
    static let description = IntentDescription("Ouvre ton menu dans la Dynamic Island.")

    func perform() async throws -> some IntentResult {
        try await openIsland(returnsChoice: false)
        return .result()
    }
}

/// Le raccourci attend le choix et fait l'action lui-même, sans passer par l'app.
struct AskIslandIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Demander un choix dans l’îlot"
    static let description = IntentDescription("Ouvre le menu, puis renvoie l’app choisie, une adresse à ouvrir, ou un texte vide.")

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        await ChoiceBox.shared.set(nil)
        UserDefaults.standard.set(true, forKey: "usesShortcut")
        let activity = try await openIsland(returnsChoice: true)
        // iOS coupe une action au bout d'environ 30 secondes.
        for _ in 0..<100 {
            if let choice = await ChoiceBox.shared.get() { return .result(value: choice) }
            if activity.activityState == .dismissed || activity.activityState == .ended {
                // Le choix peut arriver juste après la fermeture.
                try await Task.sleep(for: .milliseconds(300))
                return .result(value: await ChoiceBox.shared.get() ?? "")
            }
            try await Task.sleep(for: .milliseconds(250))
        }
        await closeIsland()
        return .result(value: "")
    }
}

struct IlotShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: ShowIslandIntent(), phrases: ["Ouvrir \(.applicationName)", "Open \(.applicationName)"],
                    shortTitle: "Ouvrir l’îlot", systemImageName: "square.grid.2x2.fill")
    }
}
