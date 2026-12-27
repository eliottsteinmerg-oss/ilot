import SwiftUI

/// Le geste qui ouvre l'îlot, selon l'iPhone.
enum Gesture {
    case backTap, actionButton

    var name: String { self == .backTap ? L("Double tap au dos") : L("Bouton Action") }

    static let current: Gesture = {
        var system = utsname()
        uname(&system)
        let model = withUnsafeBytes(of: &system.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
        // iPhone16,1 est le 15 Pro, le premier avec le bouton Action.
        let number = Int(model.replacingOccurrences(of: "iPhone", with: "").split(separator: ",").first ?? "") ?? 0
        return number >= 16 ? .actionButton : .backTap
    }()

    var steps: [String] {
        switch self {
        case .backTap:
            [L("Dans Raccourcis, crée un raccourci avec l’action « Ouvrir l’îlot »."),
             L("Va dans Réglages > Accessibilité > Toucher > Toucher le dos de l’appareil."),
             L("Choisis « Toucher deux fois », puis ton raccourci.")]
        case .actionButton:
            [L("Va dans Réglages > Bouton Action."),
             L("Fais glisser jusqu’à Raccourci."),
             L("Choisis Îlot, puis « Ouvrir l’îlot ».")]
        }
    }
}

struct IntroView: View {
    let start: Int
    let done: () -> Void
    @State private var step = 0
    @State private var opened = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            art
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .background(
                    LinearGradient(colors: [.orange, .pink, .purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .opacity(0.85)
                )
                .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
                .padding(.bottom, 28)

            switch step {
            case 0:
                heading("Tout, d’un geste.", "Tes apps et tes raccourcis au même endroit, depuis n’importe quel écran.")
            case 1:
                heading(Gesture.current == .backTap ? "Tape deux fois au dos" : "Le bouton Action", nil)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(Gesture.current.steps.enumerated()), id: \.offset) { index, text in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(index + 1).").fontWeight(.semibold).monospacedDigit()
                            Text(text)
                        }
                    }
                }
                .foregroundStyle(.secondary)
            default:
                heading(opened ? "C’est prêt." : "À toi d’essayer.",
                        opened ? "Ça marche depuis n’importe quelle app. Touche à côté pour fermer."
                        : Gesture.current == .backTap ? "Tape deux fois au dos de ton iPhone." : "Appuie longtemps sur le bouton Action.")
            }
            Spacer(minLength: 16)
            if step == 2 && !opened {
                Button("Ouvrir sans le geste") { Task { _ = try? await ShowIslandIntent().perform() } }
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            Button {
                if step == 2 { done() } else { withAnimation(.snappy) { step += 1 } }
            } label: {
                Text(step == 0 ? "Continuer" : step == 1 ? "C’est réglé" : opened ? "Commencer" : "Plus tard")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 38)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal, 22)
        .padding(.top, 24)
        .padding(.bottom, 14)
        .background(Color(.systemBackground))
        .onAppear { step = start }
        .onReceive(NotificationCenter.default.publisher(for: .islandOpened).receive(on: RunLoop.main)) { _ in
            guard step == 2 else { return }
            withAnimation(.snappy) { opened = true }
            Haptics.success()
        }
    }

    private func heading(_ title: LocalizedStringKey, _ text: LocalizedStringKey?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.largeTitle.bold())
            if let text { Text(text).foregroundStyle(.secondary) }
        }
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var art: some View {
        switch step {
        case 0:
            GroupCard(group: Catalog.defaults[0], usesColor: true, open: { _ in }, add: {})
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .padding(.horizontal, 14)
        case 1:
            Image(systemName: Gesture.current == .backTap ? "iphone.gen3.radiowaves.left.and.right" : "iphone.gen3")
                .font(.system(size: 130, weight: .thin))
                .foregroundStyle(.white)
                .symbolEffect(.pulse)
        default:
            Image(systemName: opened ? "checkmark.circle.fill" : "hand.tap.fill")
                .font(.system(size: 110, weight: .regular))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
        }
    }
}
