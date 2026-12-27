import SwiftUI

@main
struct IlotApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @State private var message: String?
    /// Écran noir pendant qu'on passe d'une app à l'autre, pour ne pas montrer les réglages.
    @State private var covered = true
    @State private var running = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            HomeView(message: $message)
            if covered { Color.black.ignoresSafeArea() }
        }
        .task(id: scenePhase) {
            switch scenePhase {
            case .background:
                // iOS garde une image de l'app : autant qu'elle soit noire.
                covered = true
            case .active:
                try? await Task.sleep(for: .milliseconds(350))
                if !Task.isCancelled && !running { covered = false }
            default:
                break
            }
        }
        .onOpenURL { url in
            if url.host() == "error" {
                message = Runner.shortcutError(url)
                return
            }
            // ilot://run/<fonction>
            guard url.host() == "run" else { return }
            running = true
            covered = true
            Task {
                message = await Runner.run(url.lastPathComponent)
                running = false
                // Si ça a marché, l'app passe en arrière-plan et reste noire jusqu'au retour.
                if message != nil { covered = false }
            }
        }
    }
}
