import AppIntents
import SwiftUI

/// Les couleurs suivent la place, pas la fonction : la case rouge est toujours la première.
enum Palette {
    static let items: [Color] = [
        Color(red: 1, green: 0.23, blue: 0.24), Color(red: 1, green: 0.52, blue: 0.13), Color(red: 1, green: 0.84, blue: 0.29),
        Color(red: 0.36, green: 0.8, blue: 0.38), Color(red: 0.1, green: 0.42, blue: 0.95),
    ]
    static let groups = [items[0], items[2], items[4]]

    static func item(_ index: Int) -> Color { items[index % items.count] }
    static func group(_ index: Int) -> Color { groups[index % groups.count] }
    /// Le blanc ne se lit pas sur le jaune.
    static func ink(on color: Color) -> Color { color == items[2] ? .black.opacity(0.8) : .white }
}

/// Une case de couleur avec son symbole.
struct IlotTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 48

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(color)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(Palette.ink(on: color))
            }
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
                let color = Palette.group(index)
                Button(intent: IslandGroupIntent(group: index)) {
                    HStack(spacing: 6) {
                        Image(systemName: group.symbol).font(.system(size: 16, weight: .semibold))
                        Text(group.title).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(Palette.ink(on: color))
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(color, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var minutes: some View {
        HStack(spacing: 0) {
            ForEach(IlotMenu.minutes, id: \.self) { value in
                Button(intent: IslandMinutesIntent(minutes: value)) {
                    RoundedRectangle(cornerRadius: 14.4, style: .continuous)
                        .fill(Palette.items[1])
                        .frame(width: 48, height: 48)
                        .overlay {
                            VStack(spacing: -2) {
                                Text("\(value)").font(.system(size: 20, weight: .bold))
                                Text("min").font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(.white)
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
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in cell(item, index) }
            }
        }
    }

    @ViewBuilder
    private func cell(_ item: IlotItem, _ index: Int) -> some View {
        let failing = state.failing == item.id
        let tile = IlotTile(symbol: item.symbol, color: Palette.item(index))
            .offset(x: failing ? CGFloat(state.nudge) * 4 : 0)
            .animation(.linear(duration: 0.07), value: state.nudge)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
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
