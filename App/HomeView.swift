import SwiftUI

struct HomeView: View {
    enum Sheet: Identifiable {
        case add(Int), item(String), settings, intro
        var id: String {
            switch self {
            case .add(let group): "add\(group)"
            case .item(let id): id
            case .settings: "settings"
            case .intro: "intro"
            }
        }
    }

    @Bindable private var store = MenuStore.shared
    @State private var sheet: Sheet?
    @State private var showsGuide = false
    @AppStorage("usesColor") private var usesColor = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Touche une case pour la changer.")
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                        .padding(.bottom, 4)
                    ForEach(Array(store.groups.enumerated()), id: \.element.id) { index, group in
                        GroupCard(group: group, usesColor: usesColor,
                                  open: { sheet = .item($0) }, add: { sheet = .add(index) })
                    }
                    Button { tryIsland() } label: {
                        Text("Essayer mon îlot").font(.headline).frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(.borderedProminent)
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
                    AppPicker(title: "Ajouter dans \(store.groups[group].title)") { item in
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
        .task {
            switch UserDefaults.standard.string(forKey: "shot") {
            case "add": sheet = .add(1)
            case "item": sheet = .item(store.groups[0].items[5].id)
            case "island":
                try? await Task.sleep(for: .seconds(2))
                tryIsland()
            case "settings": sheet = .settings
            case "guide": showsGuide = true
            case "removed": store.remove(store.groups[0].items[5].id)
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
                store.toast = Toast(text: "L’îlot ne s’ouvre pas. Vérifie Réglages > Apps > Îlot > Activités en direct.")
            }
        }
    }
}

/// Un groupe, noir comme dans l'îlot.
struct GroupCard: View {
    let group: IlotGroup
    let usesColor: Bool
    let open: (String) -> Void
    let add: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(group.title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.leading, 12)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(group.items) { item in
                    Button { open(item.id) } label: {
                        IlotTile(title: item.title, symbol: item.symbol,
                                 tint: usesColor ? IlotMenu.color(item.color) : .white)
                            .frame(height: 53)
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
                        IlotTile(title: "Ajouter", symbol: "plus.circle.fill",
                                 tint: .blue, titleTint: Color(red: 0.45, green: 0.72, blue: 1))
                            .frame(height: 53)
                    }
                    .buttonStyle(TileStyle())
                    .accessibilityLabel("Ajouter dans \(group.title)")
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 13)
        .background(.black, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
        // En mode sombre, le noir se perdrait dans le fond.
        .overlay { RoundedRectangle(cornerRadius: 34, style: .continuous).strokeBorder(.white.opacity(0.12)) }
    }
}

struct TileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(.white.opacity(configuration.isPressed ? 0.16 : 0), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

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
