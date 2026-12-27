import ActivityKit
import SwiftUI

@main
struct IlotApp: App {
    var body: some Scene {
        WindowGroup { HomeView() }
    }
}

struct HomeView: View {
    @State private var message: String?

    var body: some View {
        NavigationStack {
            List {
                Section("Essayer ici") {
                    Button("Test A : îlot en grand") { launch { _ = try await ShowIslandIntent().perform() } }
                    Button("Test B : îlot avec alerte") { launch { _ = try await ShowIslandAlertIntent().perform() } }
                    Button("Fermer l’îlot", role: .destructive) { launch { await Runner.closeIsland() } }
                }
                Section("Double tap au dos") {
                    Text("1. Dans Raccourcis, crée un raccourci et ajoute l’action « Test A : ouvrir l’îlot ».")
                    Text("2. Va dans Réglages > Accessibilité > Toucher > Toucher le dos de l’appareil > Toucher deux fois.")
                    Text("3. Choisis ton raccourci, reviens à l’écran d’accueil et tape deux fois au dos.")
                    Text("Refais pareil avec les tests B et C pour comparer.")
                }
                Section("État") {
                    LabeledContent("Activités en direct",
                                   value: ActivityAuthorizationInfo().areActivitiesEnabled ? "Autorisées" : "Désactivées")
                    if let message { Text(message).foregroundStyle(.red) }
                }
            }
            .navigationTitle("Îlot")
        }
        .onOpenURL { url in
            // ilot://run/<fonction>
            guard url.host() == "run" else { return }
            let id = url.lastPathComponent
            Task { message = await Runner.run(id) }
        }
    }

    private func launch(_ work: @escaping () async throws -> Void) {
        Task {
            do {
                try await work()
                message = nil
            } catch {
                message = "Erreur : \(error.localizedDescription) (\(error))"
            }
        }
    }
}
