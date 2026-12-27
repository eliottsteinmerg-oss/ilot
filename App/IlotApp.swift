import SwiftUI
import UIKit

@main
struct IlotApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

extension Notification.Name {
    static let deviceShaken = Notification.Name("deviceShaken")
}

extension UIWindow {
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake { NotificationCenter.default.post(name: .deviceShaken, object: nil) }
        super.motionEnded(motion, with: event)
    }
}

struct RootView: View {
    @AppStorage("seenIntro") private var seenIntro = false
    /// Écran noir pendant qu'on passe d'une app à l'autre.
    @State private var covered = true
    @State private var running = false
    @Environment(\.scenePhase) private var scenePhase
    private let store = MenuStore.shared

    var body: some View {
        ZStack {
            if seenIntro {
                HomeView()
            } else {
                IntroView(start: 0) { seenIntro = true }
            }
            if covered { Color.black.ignoresSafeArea() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .deviceShaken)) { _ in
            // Respecte le réglage « Secouer pour annuler » de l'iPhone.
            guard seenIntro, UIAccessibility.isShakeToUndoEnabled else { return }
            withAnimation(.snappy) { store.undo() }
            Haptics.success()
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
                store.toast = Toast(text: Runner.shortcutError(url))
                return
            }
            // ilot://run/<fonction>
            guard url.host() == "run" else { return }
            running = true
            covered = true
            Task {
                let outcome = await Runner.run(url.lastPathComponent)
                running = false
                // Si une app s'est ouverte, la nôtre reste noire jusqu'au retour.
                if case .stayed(let text) = outcome {
                    store.toast = Toast(text: text)
                    covered = false
                }
            }
        }
    }
}
