import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct IlotWidgetBundle: WidgetBundle {
    var body: some Widget { IlotLiveActivity() }
}

/// Style : du noir, des symboles blancs, aucun cadre. Rien ne souligne la caméra.
struct IlotLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: IlotAttributes.self) { context in
            // Écran verrouillé
            GlyphRow(attributes: context.attributes, category: context.state.category)
                .padding(18)
                .activityBackgroundTint(.black)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if context.state.category != nil {
                        Button(intent: IslandNavigateIntent(category: -1)) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.5))
                                .frame(width: 44, height: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .offset(y: 8)   // à la hauteur du titre
                        .accessibilityLabel("Retour")
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    // Cette zone est sous la caméra, comme le titre d'un morceau dans Musique.
                    if let open = context.attributes.category(context.state.category) {
                        Text(open.title.trimmingCharacters(in: CharacterSet(charactersIn: "….")))
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    GlyphRow(attributes: context.attributes, category: context.state.category)
                }
            } compactLeading: {
                Image(systemName: "square.grid.2x2.fill")
            } compactTrailing: {
                EmptyView()
            } minimal: {
                Image(systemName: "square.grid.2x2.fill")
            }
            .contentMargins([.leading, .trailing], 22, for: .expanded)
        }
    }
}

/// Une seule rangée de symboles, comme les commandes de lecture de Musique.
struct GlyphRow: View {
    let attributes: IlotAttributes
    let category: Int?

    var body: some View {
        HStack(spacing: 0) {
            if let open = attributes.category(category) {
                ForEach(open.items) { item in
                    let glyph = Glyph(title: item.title, symbol: item.symbol, color: item.color,
                                      count: open.items.count, attributes: attributes)
                    if attributes.returnsChoice {
                        Button(intent: IslandChooseIntent(name: item.title)) { glyph }
                            .buttonStyle(.plain)
                    } else {
                        // Le lien passe par notre app, qui ouvre aussitôt la bonne.
                        Link(destination: URL(string: "ilot://run/\(item.id)")!) { glyph }
                    }
                }
            } else {
                ForEach(Array(attributes.menu.enumerated()), id: \.element.id) { index, item in
                    Button(intent: IslandNavigateIntent(category: index)) {
                        Glyph(title: item.title, symbol: item.symbol, color: item.color,
                              count: attributes.menu.count, attributes: attributes)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .id(category ?? -1)
        // L'ancienne page part aussitôt, sinon elle passe sur le titre.
        .transition(AnyTransition.asymmetric(insertion: AnyTransition(.blurReplace), removal: .identity))
    }
}

struct Glyph: View {
    let title: String
    let symbol: String
    let color: String
    let count: Int
    let attributes: IlotAttributes

    /// Moins il y a de fonctions, plus les symboles sont grands.
    private var size: CGFloat { count <= 3 ? 30 : (count == 4 ? 28 : 24) }

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: symbol)
                // Une taille de police garde l'équilibre prévu par Apple entre les symboles.
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(attributes.usesColor ? IlotMenu.color(color) : .white)
                .frame(height: size * 1.2)
            if attributes.showsNames {
                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 52)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }
}
