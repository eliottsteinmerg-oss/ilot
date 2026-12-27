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
            VStack(spacing: 8) {
                HStack {
                    IslandLeading(state: context.state)
                    Spacer()
                    IslandTrailing(attributes: context.attributes, state: context.state)
                }
                IslandRow(attributes: context.attributes, state: context.state)
            }
            .padding(14)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    IslandLeading(state: context.state)
                        .frame(height: 41, alignment: .bottom)
                        .padding(.leading, 30)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    IslandTrailing(attributes: context.attributes, state: context.state)
                        .frame(height: 28)
                        .frame(height: 41, alignment: .bottom)
                        .padding(.trailing, 32)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    IslandRow(attributes: context.attributes, state: context.state)
                        .padding(.horizontal, 18)
                        // iOS coupe tout ce qui est à moins de 13 points du bord.
                        .padding(.top, -5)
                        .padding(.bottom, 17)
                }
            } compactLeading: {
                Image(systemName: "square.grid.2x2.fill")
            } compactTrailing: {
                EmptyView()
            } minimal: {
                Image(systemName: "square.grid.2x2.fill")
            }
            .contentMargins(.all, 0, for: .expanded)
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
