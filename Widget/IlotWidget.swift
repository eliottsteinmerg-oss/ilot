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
            IslandGrid(attributes: context.attributes, category: context.state.category)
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
                    if let category = context.attributes.category(context.state.category) {
                        Text(category.title)
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                            .frame(height: 28)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    IslandGrid(attributes: context.attributes, category: context.state.category)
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
    let attributes: IlotAttributes
    let category: Int?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        if let open = attributes.category(category) {
            // Deux rangées doivent tenir dans les 160 points de l'îlot.
            let size: CGFloat = open.items.count > 3 ? 30 : 40
            LazyVGrid(columns: columns, spacing: 3) {
                ForEach(open.items) { item in
                    let tile = IlotTile(title: item.title, symbol: item.symbol, color: item.color, size: size)
                    if attributes.returnsChoice {
                        Button(intent: IslandChooseIntent(name: item.title)) { tile }
                            .buttonStyle(.plain)
                    } else {
                        // Le lien passe par notre app, qui ouvre aussitôt la bonne.
                        Link(destination: URL(string: "ilot://run/\(item.id)")!) { tile }
                    }
                }
            }
            .foregroundStyle(.white)
        } else {
            LazyVGrid(columns: columns, spacing: 3) {
                ForEach(Array(attributes.menu.enumerated()), id: \.element.id) { index, item in
                    Button(intent: IslandNavigateIntent(category: index)) {
                        IlotTile(title: item.title, symbol: item.symbol, color: item.color)
                    }
                    .buttonStyle(.plain)
                }
            }
            .foregroundStyle(.white)
        }
    }
}
