import AppIntents
import SwiftUI

/// Page affichée dans le panneau. L'app reste active tant qu'il est visible.
@MainActor
final class PanelState {
    static let shared = PanelState()
    var category: Int?
}

/// Test C : un panneau à nous, affiché par le système.
struct ShowPanelIntent: AppIntent {
    static let title: LocalizedStringResource = "Test C : ouvrir le panneau"
    static let description = IntentDescription("Ouvre le menu dans un panneau, hors de l’îlot.")

    @MainActor
    func perform() async throws -> some IntentResult & ShowsSnippetIntent {
        PanelState.shared.category = nil
        return .result(snippetIntent: PanelSnippetIntent())
    }
}

struct PanelSnippetIntent: SnippetIntent {
    static let title: LocalizedStringResource = "Panneau du menu"
    static let isDiscoverable = false

    @MainActor
    func perform() async throws -> some IntentResult & ShowsSnippetView {
        .result(view: PanelView(category: PanelState.shared.category))
    }
}

struct PanelNavigateIntent: AppIntent {
    static let title: LocalizedStringResource = "Changer de page du panneau"
    static let isDiscoverable = false

    @Parameter(title: "Catégorie") var category: Int

    init() {}
    init(category: Int) { self.category = category }

    @MainActor
    func perform() async throws -> some IntentResult {
        PanelState.shared.category = category < 0 ? nil : category
        return .result()
    }
}

struct PanelRunIntent: AppIntent {
    static let title: LocalizedStringResource = "Lancer une fonction"
    static let isDiscoverable = false
    static let openAppWhenRun = true

    @Parameter(title: "Fonction") var item: String

    init() {}
    init(item: String) { self.item = item }

    @MainActor
    func perform() async throws -> some IntentResult {
        _ = await Runner.run(item)
        return .result()
    }
}

struct PanelView: View {
    let category: Int?

    var body: some View {
        VStack(spacing: 14) {
            if let open = IlotMenu.category(category) {
                HStack {
                    Button(intent: PanelNavigateIntent(category: -1)) {
                        Image(systemName: "chevron.left")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    Spacer()
                    Text(open.title).font(.headline)
                }
                LazyVGrid(columns: ilotColumns, spacing: 14) {
                    ForEach(open.items) { item in
                        Button(intent: PanelRunIntent(item: item.id)) {
                            IlotTile(title: item.title, symbol: item.symbol, color: item.color, size: 48)
                        }
                    }
                }
            } else {
                LazyVGrid(columns: ilotColumns, spacing: 14) {
                    ForEach(IlotMenu.categories.indices, id: \.self) { index in
                        let item = IlotMenu.categories[index]
                        Button(intent: PanelNavigateIntent(category: index)) {
                            IlotTile(title: item.title, symbol: item.symbol, color: item.color, size: 48)
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .padding()
    }
}

/// Fait apparaître les 3 tests dans l'app Raccourcis.
struct IlotShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: ShowIslandIntent(), phrases: ["Ouvrir \(.applicationName)"],
                    shortTitle: "Test A : îlot", systemImageName: "square.grid.2x2.fill")
        AppShortcut(intent: ShowIslandAlertIntent(), phrases: ["Alerter avec \(.applicationName)"],
                    shortTitle: "Test B : alerte", systemImageName: "bell.fill")
        AppShortcut(intent: ShowPanelIntent(), phrases: ["Panneau de \(.applicationName)"],
                    shortTitle: "Test C : panneau", systemImageName: "rectangle.grid.2x2.fill")
    }
}
