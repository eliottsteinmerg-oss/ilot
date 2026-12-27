import AppIntents
import SwiftUI

/// Un symbole d'Apple, ou un emoji enregistré sous la forme « emoji:🎧 ».
struct IlotGlyph: View {
    let symbol: String
    let size: CGFloat

    var body: some View {
        if symbol.hasPrefix("emoji:") {
            Text(symbol.dropFirst(6)).font(.system(size: size))
        } else {
            Image(systemName: symbol).font(.system(size: size, weight: .medium))
        }
    }
}

/// Le symbole et son nom, identiques dans l'îlot et dans l'app.
struct IlotTile: View {
    let title: String
    let symbol: String
    var tint: Color = .white

    var body: some View {
        VStack(spacing: 3) {
            IlotGlyph(symbol: symbol, size: 24)
                .foregroundStyle(tint)
                .frame(height: 30)
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 1)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

// MARK: - De chaque côté de la caméra

struct IslandLeading: View {
    let state: IlotAttributes.ContentState

    var body: some View {
        if state.group < 0 {
            // L'îlot cache la barre d'état : on remet l'heure à sa place.
            Text(state.opened, style: .time)
                .font(.system(size: 16, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
        } else {
            Button(intent: IslandGroupIntent(group: state.picksMinutes ? state.group : -1)) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 40, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Retour")
        }
    }
}

struct IslandTrailing: View {
    let attributes: IlotAttributes
    let state: IlotAttributes.ContentState

    private var title: String {
        if let failing = state.failing {
            let kind = attributes.menu.flatMap(\.items).first { $0.id == failing }?.kind
            return kind == .timer ? "Autoriser" : "Raccourci"
        }
        if state.picksMinutes { return "Minuteur" }
        return attributes.menu.indices.contains(state.group) ? attributes.menu[state.group].title : ""
    }

    private var batterySymbol: String {
        if state.charging { return "battery.100percent.bolt" }
        switch state.battery {
        case ..<13: return "battery.0percent"
        case ..<38: return "battery.25percent"
        case ..<63: return "battery.50percent"
        case ..<88: return "battery.75percent"
        default: return "battery.100percent"
        }
    }

    var body: some View {
        if state.group >= 0 {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(state.failing == nil ? .white : .orange)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        } else if state.battery >= 0 {
            HStack(spacing: 5) {
                Text("\(state.battery) %").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                Image(systemName: batterySymbol)
                    .font(.system(size: 17))
                    .foregroundStyle(state.charging ? .green : state.battery <= 20 ? .red : .white)
            }
            .lineLimit(1)
        }
    }
}

// MARK: - La rangée

struct IslandRow: View {
    let attributes: IlotAttributes
    let state: IlotAttributes.ContentState

    var body: some View {
        Group {
            if state.picksMinutes {
                minutes
            } else if attributes.menu.indices.contains(state.group) {
                items(attributes.menu[state.group].items)
            } else {
                groups
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .id(state.picksMinutes ? 100 : state.group)
        // L'ancienne page part aussitôt : rien ne se chevauche.
        .transition(AnyTransition.asymmetric(insertion: AnyTransition(.blurReplace), removal: .identity))
    }

    private var groups: some View {
        HStack(spacing: 10) {
            ForEach(Array(attributes.menu.enumerated()), id: \.element.id) { index, group in
                Button(intent: IslandGroupIntent(group: index)) {
                    HStack(spacing: 6) {
                        IlotGlyph(symbol: group.symbol, size: 16)
                        Text(group.title).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var minutes: some View {
        HStack(spacing: 0) {
            ForEach(IlotMenu.minutes, id: \.self) { value in
                Button(intent: IslandMinutesIntent(minutes: value)) {
                    VStack(spacing: 0) {
                        Text("\(value)").font(.system(size: 25, weight: .semibold)).foregroundStyle(.white).frame(height: 30)
                        Text("min").font(.system(size: 11.5, weight: .medium)).foregroundStyle(.white.opacity(0.85))
                    }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(value) minutes")
            }
        }
    }

    @ViewBuilder
    private func items(_ items: [IlotItem]) -> some View {
        if items.isEmpty {
            Text("Ajoute des fonctions dans l’app Îlot")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
        } else {
            HStack(spacing: 0) {
                ForEach(items) { item in cell(item) }
            }
        }
    }

    @ViewBuilder
    private func cell(_ item: IlotItem) -> some View {
        let failing = state.failing == item.id
        let tile = IlotTile(title: item.title, symbol: item.symbol,
                            tint: attributes.usesColor ? IlotMenu.color(item.color) : .white)
            .offset(x: failing ? CGFloat(state.nudge) * 4 : 0)
            .animation(.linear(duration: 0.07), value: state.nudge)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.title)

        if attributes.returnsChoice && item.kind != .timer {
            Button(intent: IslandChooseIntent(item: item.id)) { tile }.buttonStyle(.plain)
        } else if !failing && [.app, .torch, .timer].contains(item.kind) {
            Button(intent: IslandItemIntent(item: item.id)) { tile }.buttonStyle(.plain)
        } else {
            // Le lien passe par notre app, qui ouvre aussitôt la bonne.
            Link(destination: URL(string: "ilot://run/\(item.id)")!) { tile }
        }
    }
}
