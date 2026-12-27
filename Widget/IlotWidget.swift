import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct IlotWidgetBundle: WidgetBundle {
    var body: some Widget { IlotLiveActivity() }
}

struct IlotLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: IlotAttributes.self) { context in
            // Écran verrouillé
            IslandGrid(category: context.state.category)
                .padding(14)
                .activityBackgroundTint(.black)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if context.state.category != nil {
                        Button(intent: IslandNavigateIntent(category: -1)) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .bold))
                                .frame(width: 40, height: 28)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let category = IlotMenu.category(context.state.category) {
                        Text(category.title)
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                            .frame(height: 28)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    IslandGrid(category: context.state.category)
                }
            } compactLeading: {
                Image(systemName: "square.grid.2x2.fill")
            } compactTrailing: {
                Text("Menu").font(.caption2)
            } minimal: {
                Image(systemName: "square.grid.2x2.fill")
            }
        }
    }
}

struct IslandGrid: View {
    let category: Int?

    var body: some View {
        LazyVGrid(columns: ilotColumns, spacing: 6) {
            if let open = IlotMenu.category(category) {
                ForEach(open.items) { item in
                    // Le lien passe par notre app, qui ouvre aussitôt la bonne.
                    Link(destination: URL(string: "ilot://run/\(item.id)")!) {
                        IlotTile(title: item.title, symbol: item.symbol, color: item.color)
                    }
                }
            } else {
                ForEach(IlotMenu.categories.indices, id: \.self) { index in
                    let item = IlotMenu.categories[index]
                    Button(intent: IslandNavigateIntent(category: index)) {
                        IlotTile(title: item.title, symbol: item.symbol, color: item.color)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .foregroundStyle(.white)
    }
}
