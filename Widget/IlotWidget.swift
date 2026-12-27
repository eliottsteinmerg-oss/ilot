import ActivityKit
import AlarmKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct IlotWidgetBundle: WidgetBundle {
    var body: some Widget {
        IlotLiveActivity()
        TimerLiveActivity()
    }
}

// MARK: - Le menu

struct IlotLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: IlotAttributes.self) { context in
            // Écran verrouillé
            VStack(spacing: 4) {
                HStack {
                    IslandTitle(attributes: context.attributes, state: context.state)
                    Spacer()
                    GroupButtons(attributes: context.attributes, state: context.state)
                }
                IslandContent(attributes: context.attributes, state: context.state)
            }
            .padding(14)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                // Le titre et les groupes encadrent la caméra.
                DynamicIslandExpandedRegion(.leading) {
                    IslandTitle(attributes: context.attributes, state: context.state)
                        .frame(height: 38)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    GroupButtons(attributes: context.attributes, state: context.state)
                        .frame(height: 38)
                        .offset(x: 8)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    IslandContent(attributes: context.attributes, state: context.state)
                }
            } compactLeading: {
                Image(systemName: "square.grid.2x2.fill")
            } compactTrailing: {
                EmptyView()
            } minimal: {
                Image(systemName: "square.grid.2x2.fill")
            }
            .contentMargins(.horizontal, 20, for: .expanded)
            .contentMargins(.top, 0, for: .expanded)
            .contentMargins(.bottom, 10, for: .expanded)
        }
    }
}

struct IslandTitle: View {
    let attributes: IlotAttributes
    let state: IlotAttributes.ContentState

    var body: some View {
        Text(state.picksMinutes ? "Minuteur" : attributes.menu.indices.contains(state.group) ? attributes.menu[state.group].title : "Îlot")
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

struct GroupButtons: View {
    let attributes: IlotAttributes
    let state: IlotAttributes.ContentState

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(attributes.menu.enumerated()), id: \.element.id) { index, group in
                // Pendant le choix de la durée, seul le groupe en cours reste : il ramène au menu.
                if state.picksMinutes ? index == state.group : index != state.group {
                    Button(intent: IslandGroupIntent(group: index)) {
                        Image(systemName: group.symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                            .frame(width: 44, height: 38)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Groupe \(group.title)")
                }
            }
        }
    }
}

struct IslandContent: View {
    let attributes: IlotAttributes
    let state: IlotAttributes.ContentState

    private var items: [IlotItem] {
        attributes.menu.indices.contains(state.group) ? attributes.menu[state.group].items : []
    }

    var body: some View {
        Group {
            if state.picksMinutes {
                Grid3(count: IlotMenu.minutes.count) { index in
                    let minutes = IlotMenu.minutes[index]
                    Button(intent: IslandMinutesIntent(minutes: minutes)) {
                        VStack(spacing: 0) {
                            Text("\(minutes)").font(.system(size: 24, weight: .semibold)).foregroundStyle(.white)
                            Text("min").font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(minutes) minutes")
                }
            } else if items.isEmpty {
                Text("Ajoute des fonctions dans l’app Îlot")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(maxWidth: .infinity, minHeight: 52)
            } else {
                Grid3(count: items.count) { index in cell(items[index]) }
            }
        }
        .id(state.picksMinutes ? -1 : state.group)
        // L'ancienne page part aussitôt : rien ne se chevauche.
        .transition(AnyTransition.asymmetric(insertion: AnyTransition(.blurReplace), removal: .identity))
    }

    @ViewBuilder
    private func cell(_ item: IlotItem) -> some View {
        let failing = state.failing == item.id
        let lit = item.kind == .torch && state.torchOn
        let tile = IlotTile(
            title: failing ? (item.kind == .timer ? "Autoriser" : "Réessayer") : lit ? "Allumée" : item.title,
            symbol: lit ? "flashlight.on.fill" : item.symbol,
            tint: lit ? .yellow : attributes.usesColor ? IlotMenu.color(item.color) : .white,
            titleTint: failing ? .orange : lit ? .yellow : .white.opacity(0.8)
        )
        .offset(x: failing ? CGFloat(state.nudge) * 4 : 0)
        .animation(.linear(duration: 0.07), value: state.nudge)

        if attributes.returnsChoice {
            Button(intent: IslandChooseIntent(name: item.title)) { tile }.buttonStyle(.plain)
        } else if !failing && (item.kind == .torch || item.kind == .timer) {
            Button(intent: IslandItemIntent(item: item.id)) { tile }.buttonStyle(.plain)
        } else {
            // Le lien passe par notre app, qui ouvre aussitôt la bonne.
            Link(destination: URL(string: "ilot://run/\(item.id)")!) { tile }
        }
    }
}

/// Trois colonnes, une ou deux rangées. Chaque case garde sa place.
struct Grid3<Cell: View>: View {
    let count: Int
    @ViewBuilder let cell: (Int) -> Cell

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<((count + 2) / 3), id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { column in
                        let index = row * 3 + column
                        if index < count {
                            cell(index)
                        } else {
                            Color.clear
                        }
                    }
                }
                .frame(height: 53)
            }
        }
    }
}

// MARK: - Le minuteur

struct TimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<IlotTimer>.self) { context in
            HStack {
                Label { Countdown(state: context.state).font(.system(size: 34, weight: .semibold)) } icon: {
                    Image(systemName: "timer").font(.system(size: 24, weight: .semibold))
                }
                Spacer()
                StopButton(state: context.state)
            }
            .foregroundStyle(.orange)
            .padding(18)
            .activityBackgroundTint(.black)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("Minuteur").font(.system(size: 16, weight: .semibold)).frame(height: 38)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Countdown(state: context.state)
                            .font(.system(size: 40, weight: .semibold))
                            .foregroundStyle(.orange)
                        Spacer()
                        StopButton(state: context.state)
                    }
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(.orange)
            } compactTrailing: {
                Countdown(state: context.state)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 48)
                    .foregroundStyle(.orange)
            } minimal: {
                Image(systemName: "timer").foregroundStyle(.orange)
            }
            .keylineTint(.orange)
        }
    }
}

struct Countdown: View {
    let state: AlarmPresentationState

    var body: some View {
        Group {
            if case .countdown(let countdown) = state.mode {
                Text(timerInterval: Date.now...max(Date.now, countdown.fireDate), countsDown: true)
            } else {
                Text("0:00")
            }
        }
        .monospacedDigit()
        .lineLimit(1)
    }
}

struct StopButton: View {
    let state: AlarmPresentationState

    var body: some View {
        Button(intent: StopTimerIntent(alarm: state.alarmID.uuidString)) {
            Image(systemName: "xmark")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.2), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Arrêter le minuteur")
    }
}
