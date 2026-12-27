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

    var body: some View {
        ZStack {
            HomeView(message: $message)
            if covered { Color.black.ignoresSafeArea() }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            if !running { covered = false }
        }
        .onOpenURL { url in
            // ilot://run/<fonction>
            guard url.host() == "run" else { return }
            running = true
            covered = true
            Task {
                message = await Runner.run(url.lastPathComponent)
                if message == nil { try? await Task.sleep(for: .seconds(1)) }
                running = false
                covered = false
            }
        }
    }
}
