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

/// Un symbole dans un cercle discret, avec son nom. `ink` vaut blanc dans l'îlot, et la couleur du texte dans l'app.
struct IlotTile: View {
    let title: String
    let symbol: String
    /// nil : même couleur que le texte.
    var tint: Color?
    var ink: Color = .white

    var body: some View {
        VStack(spacing: 3) {
            Circle()
                .fill(ink.opacity(0.13))
                .frame(width: 40, height: 40)
                .overlay { IlotGlyph(symbol: symbol, size: 18).foregroundStyle(tint ?? ink) }
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ink.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 3)
                .frame(height: 14)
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
            Button(intent: IslandGroupIntent(group: state.picksMinutes || state.picksLight ? state.group : -1)) {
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
            return kind == .timer ? L("Autoriser") : L("Raccourci")
        }
        if state.picksMinutes { return L("Minuteur") }
        if state.picksLight { return L("Flash") }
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
            } else if state.picksLight {
                LightRow(level: state.light, returnsChoice: attributes.returnsChoice)
            } else if attributes.menu.indices.contains(state.group) {
                items(attributes.menu[state.group].items)
            } else {
                groups
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 57)
        .id(state.picksMinutes ? 100 : state.picksLight ? 101 : state.group)
        // L'ancienne page part aussitôt : rien ne se chevauche.
        .transition(AnyTransition.asymmetric(insertion: AnyTransition(.blurReplace), removal: .identity))
    }

    private var groups: some View {
        HStack(spacing: 10) {
            ForEach(Array(attributes.menu.enumerated()), id: \.element.id) { index, group in
                Button(intent: IslandGroupIntent(group: index)) {
                    HStack(spacing: 6) {
                        IlotGlyph(symbol: group.symbol, size: 16)
                            .foregroundStyle(attributes.usesColor ? IlotMenu.tint(group.color) ?? .white : .white)
                        Text(group.title).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    // Coins concentriques : 44 (l'îlot) moins 18 de marge.
                    .background(.white.opacity(0.13), in: RoundedRectangle(cornerRadius: 25, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var minutes: some View {
        HStack(spacing: 0) {
            ForEach(IlotMenu.minutes, id: \.self) { value in
                Button(intent: IslandMinutesIntent(minutes: value)) {
                    VStack(spacing: 3) {
                        Circle()
                            .fill(.white.opacity(0.13))
                            .frame(width: 40, height: 40)
                            .overlay { Text("\(value)").font(.system(size: 18, weight: .semibold)).foregroundStyle(attributes.usesColor ? .orange : .white) }
                        Text("min").font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.85)).frame(height: 14)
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
                            tint: attributes.usesColor ? IlotMenu.tint(item.color) : nil)
            .offset(x: failing ? CGFloat(state.nudge) * 4 : 0)
            .animation(.linear(duration: 0.07), value: state.nudge)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.title)

        if attributes.returnsChoice && item.kind != .timer && item.kind != .torch {
            Button(intent: IslandChooseIntent(item: item.id)) { tile }.buttonStyle(.plain)
        } else if !failing && [.app, .timer, .torch].contains(item.kind) {
            Button(intent: IslandItemIntent(item: item.id)) { tile }.buttonStyle(.plain)
        } else {
            // Le lien passe par notre app, qui ouvre aussitôt la bonne.
            Link(destination: URL(string: "ilot://run/\(item.id)")!) { tile }
        }
    }
}

/// L'intensité du flash. iOS n'accepte pas de glisser dans l'îlot : on touche l'endroit voulu.
struct LightRow: View {
    let level: Int
    let returnsChoice: Bool

    var body: some View {
        GeometryReader { space in
            let thumb = CGSize(width: 42, height: 27)
            let x = (space.size.width - thumb.width) * CGFloat(level) / 100
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.2)).frame(height: 7)
                Capsule().fill(.yellow).frame(width: x + thumb.width / 2, height: 7).opacity(level > 0 ? 1 : 0)
                Capsule().fill(.white).frame(width: thumb.width, height: thumb.height).offset(x: x)
                HStack(spacing: 0) {
                    ForEach([0, 25, 50, 75, 100], id: \.self) { value in
                        zone(value)
                            .accessibilityLabel(value == 0 ? Text("Éteint") : Text("\(value) % de lumière"))
                    }
                }
            }
            .frame(maxHeight: .infinity)
            .animation(.snappy, value: level)
        }
        .padding(.horizontal, 6)
    }

    @ViewBuilder
    private func zone(_ value: Int) -> some View {
        // Presque transparent, sinon iOS ignore l'appui.
        let area = Color.white.opacity(0.001).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
        if returnsChoice {
            Button(intent: IslandLightIntent(level: value)) { area }.buttonStyle(.plain)
        } else {
            // Sans raccourci, seule notre app à l'écran peut garder la lampe allumée.
            Link(destination: URL(string: "ilot://torch/\(value)")!) { area }
        }
    }
}
