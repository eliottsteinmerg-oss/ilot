import SwiftUI

/// Une fonction touchée : trois choix, pas plus.
struct ItemSheet: View {
    let id: String
    let close: () -> Void
    private let store = MenuStore.shared

    var body: some View {
        NavigationStack {
            if let item = store.item(id) {
                List {
                    if item.kind == .shortcut { ShortcutName(item: item) }
                    Section {
                        NavigationLink {
                            AppPicker(title: "Remplacer \(item.title)") { new in
                                withAnimation(.snappy) { store.replace(id, with: new) }
                                close()
                            }
                        } label: {
                            Label("Mettre autre chose", systemImage: "arrow.triangle.2.circlepath")
                        }
                        NavigationLink {
                            LookEditor(item: item)
                        } label: {
                            Label("Nom et icône", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            close()
                            withAnimation(.snappy) { store.remove(id) }
                        } label: {
                            Label("Retirer", systemImage: "minus.circle").foregroundStyle(.red)
                        }
                    }
                }
                .navigationTitle(item.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Fermer", systemImage: "xmark", action: close) }
            }
        }
    }
}

/// Le nom exact du raccourci à lancer.
struct ShortcutName: View {
    let item: IlotItem
    @State private var name = ""
    @State private var message: String?

    var body: some View {
        Section {
            TextField("Nom exact du raccourci", text: $name)
                .autocorrectionDisabled()
                .onSubmit(save)
            Button("Essayer") {
                save()
                Task {
                    guard let item = MenuStore.shared.item(item.id) else { return }
                    if case .stayed(let text) = await Runner.run(item) { message = text }
                }
            }
            .disabled(name.isEmpty)
            if let message { Text(message).foregroundStyle(.red) }
        } header: {
            Text("Raccourci")
        } footer: {
            Text("Écris-le comme dans l’app Raccourcis, majuscules comprises.")
        }
        .onAppear { name = item.target }
        .onDisappear(perform: save)
    }

    private func save() {
        guard var new = MenuStore.shared.item(item.id), new.target != name else { return }
        // Tant que la case n'a pas son propre nom, elle prend celui du raccourci.
        if new.title == "Raccourci" || new.title == String(new.target.prefix(14)) { new.title = String(name.prefix(14)) }
        if new.title.isEmpty { new.title = "Raccourci" }
        new.target = name
        MenuStore.shared.update(new)
    }
}

struct LookEditor: View {
    @State var item: IlotItem
    @AppStorage("usesColor") private var usesColor = false
    private let grid = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)

    var body: some View {
        List {
            Section("Nom") {
                TextField("Nom", text: $item.title)
                    .onChange(of: item.title) { _, new in
                        if new.count > 14 { item.title = String(new.prefix(14)) }
                    }
            }
            Section("Icône") {
                LazyVGrid(columns: grid, spacing: 8) {
                    ForEach(Catalog.symbols, id: \.self) { name in
                        Button { item.symbol = name; Haptics.select() } label: {
                            Image(systemName: name)
                                .font(.system(size: 18, weight: .semibold))
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .foregroundStyle(name == item.symbol ? .white : .primary)
                                .background(name == item.symbol ? Color.blue : Color.secondary.opacity(0.14),
                                            in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(name)
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .navigationTitle("Nom et icône")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            // Un seul retour en arrière pour toute la modification.
            if item.title.trimmingCharacters(in: .whitespaces).isEmpty { item.title = "Sans nom" }
            withAnimation(.snappy) { MenuStore.shared.update(item) }
        }
    }
}

/// La grille d'apps. Celles déjà dans l'îlot n'y sont pas.
struct AppPicker: View {
    let title: String
    let pick: (IlotItem) -> Void
    private let grid = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    private func free(_ apps: [KnownApp]) -> [KnownApp] {
        let used = Set(MenuStore.shared.groups.flatMap(\.items).map { $0.kind.rawValue + $0.target })
        return apps.filter { !used.contains($0.item.kind.rawValue + $0.item.target) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: grid, spacing: 10) {
                    ForEach(free(Catalog.apple)) { cell($0.item) }
                    cell(IlotItem(title: "Raccourci", symbol: "square.stack.3d.up.fill", color: "indigo", kind: .shortcut),
                         name: "Un raccourci")
                }
                let others = free(Catalog.others)
                if !others.isEmpty {
                    Text("Autres apps").font(.headline).padding(.top, 8)
                    LazyVGrid(columns: grid, spacing: 10) { ForEach(others) { cell($0.item) } }
                }
            }
            .padding(16)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func cell(_ item: IlotItem, name: String? = nil) -> some View {
        Button { pick(item) } label: {
            VStack(spacing: 6) {
                Image(systemName: item.symbol).font(.system(size: 24, weight: .medium)).frame(height: 30)
                Text(name ?? item.title).font(.footnote.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 78)
            .background(Color.secondary.opacity(0.13), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct SettingsSheet: View {
    let showIntro: () -> Void
    @AppStorage("usesColor") private var usesColor = false
    @AppStorage("haptics") private var haptics = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(action: showIntro) {
                        LabeledContent("Ouvrir l’îlot", value: Gesture.current.name)
                    }
                    .foregroundStyle(.primary)
                    NavigationLink { ShortcutGuide() } label: {
                        LabeledContent("Sans écran noir", value: UserDefaults.standard.bool(forKey: "usesShortcut") ? "Installé" : "À installer")
                    }
                    Toggle("Icônes en couleur", isOn: $usesColor)
                    Toggle("Vibrations", isOn: $haptics)
                }
                Section {
                    Button("Remettre le menu de départ") {
                        dismiss()
                        withAnimation(.snappy) { MenuStore.shared.reset() }
                    }
                } footer: {
                    Text("Tu peux secouer l’iPhone pour annuler.")
                }
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Fermer", systemImage: "xmark") { dismiss() } }
        }
    }
}

/// Le raccourci qui ouvre tout sans passer par Îlot.
struct ShortcutGuide: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var copied: String?
    /// Vrai dès que le raccourci a interrogé l'îlot une première fois.
    @AppStorage("usesShortcut") private var installed = false

    var body: some View {
        List {
            Section {
                Text("Avec ce raccourci, les apps s’ouvrent directement, sans écran noir. C’est aussi le seul moyen d’ouvrir les apps ci-dessous.")
            }
            if installed {
                Section {
                    Label("Ton raccourci marche", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    Text(Gesture.current == .backTap
                         ? "Si l’îlot affiche encore « Raccourci » sous une app, ton geste lance l’ancien raccourci. Choisis le nouveau dans Réglages > Accessibilité > Toucher > Toucher le dos de l’appareil."
                         : "Si l’îlot affiche encore « Raccourci » sous une app, ton geste lance l’ancien raccourci. Choisis le nouveau dans Réglages > Bouton Action.")
                }
            }
            if let link = Catalog.shortcutLink {
                Section {
                    Button(installed ? "Installer à nouveau" : "Installer le raccourci") { openURL(link) }
                } footer: {
                    Text("Raccourcis s’ouvre. Touche Ajouter, puis choisis ce raccourci pour ton geste.")
                }
            }
            Section("Dans Raccourcis") {
                step(1, "Crée un raccourci et ajoute « Demander un choix dans l’îlot ».")
                step(2, "Ajoute « Si » (If) : si le résultat est « Appareil photo », alors « Ouvrir l’app » (Open App) > Appareil photo.")
                step(3, "Refais un « Si » pour chaque nom de la liste. Pour la lampe, utilise « Régler la lampe torche » (Set Flashlight) sur Basculer.")
                step(4, "Termine par un « Si » : si le résultat contient « :// », alors « Ouvrir les URL » (Open URLs) avec le résultat.")
                step(5, "Choisis ce raccourci pour ton geste.")
            }
            Section {
                ForEach(Catalog.needShortcut, id: \.self) { name in
                    Button {
                        UIPasteboard.general.string = name
                        copied = name
                        Haptics.select()
                    } label: {
                        LabeledContent(name) {
                            Image(systemName: copied == name ? "checkmark" : "doc.on.doc").foregroundStyle(.blue)
                        }
                    }
                    .foregroundStyle(.primary)
                }
            } header: {
                Text("Noms à copier")
            } footer: {
                Text("Touche un nom pour le copier, puis colle-le dans le « Si ».")
            }
            Button("Ouvrir Raccourcis") { if let url = URL(string: "shortcuts://") { openURL(url) } }
        }
        .navigationTitle("Sans écran noir")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("Fermer", systemImage: "xmark") { dismiss() } }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number).").fontWeight(.semibold).monospacedDigit()
            Text(text)
        }
    }
}
