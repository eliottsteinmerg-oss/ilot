import SwiftUI

struct HomeView: View {
    enum Sheet: Identifiable {
        case add(Int), item(String), group(String), settings, intro
        var id: String {
            switch self {
            case .add(let group): "add\(group)"
            case .item(let id): id
            case .group(let id): "group\(id)"
            case .settings: "settings"
            case .intro: "intro"
            }
        }
    }

    @Bindable private var store = MenuStore.shared
    @State private var sheet: Sheet?
    @AppStorage("usesColor") private var usesColor = true
    @State private var showsGuide = false
    #if DEBUG_SHOTS
    @State private var showsViews = false
    @State private var showsOpening = false
    @State private var showsPerson = false
    #endif

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Touche une case pour la changer.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                        .padding(.top, -6)
                    ForEach(Array(store.groups.enumerated()), id: \.element.id) { index, group in
                        GroupCard(group: group, usesColor: usesColor,
                                  open: { sheet = .item($0) }, add: { sheet = .add(index) },
                                  rename: { sheet = .group(group.id) })
                    }
                    Button { tryIsland() } label: {
                        Text("Essayer mon îlot").font(.headline).frame(maxWidth: .infinity, minHeight: 30)
                    }
                    .buttonStyle(.glassProminent)
                    .buttonBorderShape(.capsule)
                    .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 90)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Îlot")
            .toolbar {
                Button("Réglages", systemImage: "slider.horizontal.3") { sheet = .settings }
            }
        }
        .overlay(alignment: .bottom) { ToastView() }
        .sheet(item: $sheet) { current in
            switch current {
            case .add(let group):
                NavigationStack {
                    AppPicker(title: L("Ajouter dans \(store.groups[group].title)")) { item in
                        withAnimation(.snappy) { store.add(item, to: group) }
                        // Un raccourci a besoin de son nom.
                        sheet = item.kind == .shortcut ? .item(item.id) : nil
                    }
                }
                .presentationDetents([.medium, .large])
                    // Le noir des groupes brouille le verre : fond plein.
                    .presentationBackground(Color(.systemGroupedBackground))
            case .item(let id):
                ItemSheet(id: id) { sheet = nil }
                    .presentationDetents([.medium, .large])
                    // Le noir des groupes brouille le verre : fond plein.
                    .presentationBackground(Color(.systemGroupedBackground))
            case .group(let id):
                if let group = store.groups.first(where: { $0.id == id }) {
                    GroupSheet(group: group)
                        .presentationDetents([.large])
                        .presentationBackground(Color(.systemGroupedBackground))
                }
            case .settings:
                SettingsSheet { sheet = .intro }
                    .presentationDetents([.medium, .large])
                    // Le noir des groupes brouille le verre : fond plein.
                    .presentationBackground(Color(.systemGroupedBackground))
            case .intro:
                IntroView(start: 1) { sheet = nil }
            }
        }
        .sheet(isPresented: $showsGuide) { NavigationStack { ShortcutGuide() } }
        .onChange(of: store.groups) { Haptics.tap() }
        #if DEBUG_SHOTS
        .fullScreenCover(isPresented: $showsViews) { IslandGallery() }
        .sheet(isPresented: $showsPerson) { PersonSheet(item: store.groups[1].items[0]) }
        .overlay { if showsOpening { OpeningView(item: store.groups[2].items[0]) } }
        .task {
            switch UserDefaults.standard.string(forKey: "shot") {
            case "add": sheet = .add(1)
            case "item": sheet = .item(store.groups[0].items[4].id)
            case "island":
                try? await Task.sleep(for: .seconds(2))
                tryIsland()
            case "settings": sheet = .settings
            case "guide": showsGuide = true
            case "views": showsViews = true
            case "look": sheet = .group(store.groups[0].id)
            case "opening": showsOpening = true
            case "person": showsPerson = true
            case "removed": store.remove(store.groups[0].items[4].id)
            default: break
            }
        }
        #endif
    }

    private func tryIsland() {
        Task {
            do {
                _ = try await ShowIslandIntent().perform()
            } catch {
                store.toast = Toast(text: L("L’îlot ne s’ouvre pas. Vérifie Réglages > Apps > Îlot > Activités en direct."))
            }
        }
    }
}

/// Un groupe, dans une carte comme celles des Réglages d'iOS.
struct GroupCard: View {
    let group: IlotGroup
    let usesColor: Bool
    let open: (String) -> Void
    let add: () -> Void
    var rename: () -> Void = {}

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 5)

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button(action: rename) {
                HStack(spacing: 7) {
                    IlotGlyph(symbol: group.symbol, size: 14)
                        .foregroundStyle(usesColor ? IlotMenu.tint(group.color) ?? .primary : .primary)
                    Text(group.title).font(.system(size: 16, weight: .semibold))
                    Image(systemName: "pencil").font(.system(size: 12, weight: .semibold)).foregroundStyle(.tertiary)
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .contentShape(Rectangle())
            }
            .buttonStyle(TileStyle())
            .accessibilityLabel("Modifier le groupe \(group.title)")
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(group.items) { item in
                    Button { open(item.id) } label: {
                        IlotTile(title: item.title, symbol: item.symbol,
                                 tint: usesColor ? IlotMenu.tint(item.color) : nil, ink: .primary)
                            .frame(height: 66)
                    }
                    .buttonStyle(TileStyle())
                    .draggable(item.id)
                    .dropDestination(for: String.self) { ids, _ in
                        guard let id = ids.first else { return false }
                        withAnimation(.snappy) { MenuStore.shared.swap(id, with: item.id) }
                        return true
                    }
                    .transition(.scale.combined(with: .opacity))
                }
                if group.items.count < IlotMenu.maxItems {
                    Button(action: add) {
                        IlotTile(title: L("Ajouter"), symbol: "plus", tint: .accentColor, ink: .primary)
                            .frame(height: 66)
                    }
                    .buttonStyle(TileStyle())
                    .accessibilityLabel("Ajouter dans \(group.title)")
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 13)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

struct TileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.primary.opacity(configuration.isPressed ? 0.08 : 0), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

#if DEBUG_SHOTS
/// Les pages de l'îlot à taille réelle, avec la zone que iOS coupe.
struct IslandGallery: View {
    private let attributes = IlotAttributes(menu: Catalog.defaults, returnsChoice: true, usesColor: true)

    var body: some View {
        VStack(spacing: 12) {
            island(.init(battery: 82))
            ForEach(0..<3) { island(.init(group: $0, battery: 82)) }
            island(.init(group: 0, battery: 82, picksMinutes: true))
            island(.init(group: 0, battery: 82, picksLight: true, light: 75))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.teal)
    }

    private func island(_ state: IlotAttributes.ContentState) -> some View {
        VStack(spacing: 4) {
            HStack {
                IslandLeading(state: state).padding(.leading, 34)
                Spacer()
                IslandTrailing(attributes: attributes, state: state).padding(.trailing, 32)
            }
            .frame(height: 40)
            IslandRow(attributes: attributes, state: state).padding(.horizontal, 18)
            Spacer(minLength: 0)
        }
        .frame(width: 371, height: 119)
        .clipShape(RoundedRectangle(cornerRadius: 31, style: .continuous).inset(by: 13))
        .background(.black, in: RoundedRectangle(cornerRadius: 44, style: .continuous))
        .overlay(alignment: .top) { Capsule().strokeBorder(.white.opacity(0.2)).frame(width: 126, height: 37) }
    }
}
#endif

struct ToastView: View {
    @Bindable private var store = MenuStore.shared

    var body: some View {
        ZStack {
            if let toast = store.toast {
                HStack {
                    Text(toast.text).fontWeight(.medium)
                    Spacer(minLength: 12)
                    if toast.canUndo {
                        Button("Annuler") { withAnimation(.snappy) { store.undo() } }
                            .fontWeight(.semibold)
                            .frame(minHeight: 44)
                    }
                }
                .font(.subheadline)
                .padding(.horizontal, 20)
                .padding(.vertical, toast.canUndo ? 4 : 14)
                .glassEffect(.regular, in: .rect(cornerRadius: 28))
                .padding(.horizontal, 16)
                .offset(y: 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: store.toast)
        .task(id: store.toast) {
            guard let toast = store.toast else { return }
            try? await Task.sleep(for: .seconds(toast.canUndo ? 5 : 3.5))
            if !Task.isCancelled { store.toast = nil }
        }
    }
}
