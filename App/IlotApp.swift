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
    /// Écran de passage pendant qu'on passe d'une app à l'autre.
    @State private var covered = true
    @State private var running = false
    @State private var opening: IlotItem?
    @State private var showsGuide = false
    @State private var asking: IlotItem?
    @State private var showsTorch = false
    @State private var torchLevel: Float = 1
    @Environment(\.scenePhase) private var scenePhase
    private let store = MenuStore.shared

    var body: some View {
        ZStack {
            if seenIntro {
                HomeView()
            } else {
                IntroView(start: 0) { seenIntro = true }
            }
            if covered { OpeningView(item: opening).transition(.identity) }
            if showsTorch { TorchView(level: torchLevel) { showsTorch = false }.id(torchLevel) }
        }
        .sheet(item: $asking) { PersonSheet(item: $0) }
        .sheet(isPresented: $showsGuide) { NavigationStack { ShortcutGuide() } }
        .onReceive(NotificationCenter.default.publisher(for: .deviceShaken)) { _ in
            // Respecte le réglage « Secouer pour annuler » de l'iPhone.
            guard seenIntro, UIAccessibility.isShakeToUndoEnabled else { return }
            withAnimation(.snappy) { store.undo() }
            Haptics.success()
        }
        .task(id: scenePhase) {
            switch scenePhase {
            case .background:
                // iOS garde une image de l'app : autant qu'elle soit vide.
                covered = true
                showsTorch = false
                opening = nil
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
            if url.host() == "helper-error" {
                Helper.installed = false
                covered = false
                showsGuide = true
                return
            }
            // ilot://torch/<intensité>
            if url.host() == "torch" {
                Task { await closeIsland() }
                covered = false
                let level = Float(url.lastPathComponent) ?? 100
                showsTorch = level > 0
                torchLevel = level / 100
                return
            }
            // ilot://run/<fonction>
            guard url.host() == "run" else { return }
            showsTorch = false
            running = true
            opening = store.item(url.lastPathComponent)
            covered = true
            Task {
                let outcome = await Runner.run(url.lastPathComponent)
                running = false
                // Si une app s'est ouverte, l'écran de passage reste jusqu'au retour.
                switch outcome {
                case .left: break
                case .stayed(let text):
                    store.toast = Toast(text: text)
                    covered = false
                case .torch:
                    showsTorch = true
                    covered = false
                case .person(let item):
                    covered = false
                    asking = item
                case .guide:
                    covered = false
                    showsGuide = true
                }
            }
        }
    }
}

/// Le temps du passage, l'app qui s'ouvre, comme un écran de lancement. Suit le mode clair ou sombre.
struct OpeningView: View {
    let item: IlotItem?
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color(.systemBackground)
            if let item {
                VStack(spacing: 18) {
                    let color = IlotMenu.color(item.color)
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(item.symbol.hasPrefix("emoji:") ? Color(.secondarySystemBackground).gradient
                              : item.color == "white" ? Color.black.gradient : color.gradient)
                        .frame(width: 112, height: 112)
                        .overlay {
                            IlotGlyph(symbol: item.symbol, size: 52)
                                .foregroundStyle(item.color == "yellow" ? .black.opacity(0.75) : .white)
                        }
                        .shadow(color: color.opacity(0.35), radius: 28, y: 12)
                    Text(item.title).font(.title2.weight(.semibold)).foregroundStyle(.primary)
                }
                .scaleEffect(grown || reduceMotion ? 1 : 0.86)
                .onAppear { withAnimation(.spring(duration: 0.45, bounce: 0.25)) { grown = true } }
            }
        }
        .ignoresSafeArea()
    }
}
