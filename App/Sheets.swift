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
                    if let reach = Reach(item.kind) {
                        Section {
                            Button {
                                PersonPicker.show(reach) { person in
                                    withAnimation(.snappy) { store.replace(id, with: person) }
                                    close()
                                }
                            } label: {
                                Label("Choisir une personne", systemImage: "person.crop.circle.badge.plus")
                            }
                        } footer: {
                            Text("Un appui dans l’îlot la joindra directement.")
                        }
                    }
                    Section {
                        NavigationLink {
                            AppPicker(title: L("Remplacer \(item.title)")) { new in
                                withAnimation(.snappy) { store.replace(id, with: new) }
                                close()
                            }
                        } label: {
                            Label("Mettre autre chose", systemImage: "arrow.triangle.2.circlepath")
                        }
                        NavigationLink {
                            LookEditor(item: item)
                        } label: {
                            Label("Nom, icône et couleur", systemImage: "paintbrush.fill")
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
        if new.title == L("Raccourci") || new.title == String(new.target.prefix(14)) { new.title = String(name.prefix(14)) }
        if new.title.isEmpty { new.title = L("Raccourci") }
        new.target = name
        MenuStore.shared.update(new)
    }
}

/// Le nom, l'icône et la couleur d'une fonction.
struct LookEditor: View {
    @State var item: IlotItem

    var body: some View {
        IconEditor(title: $item.title, symbol: $item.symbol, color: $item.color)
            .onDisappear {
                // Un seul retour en arrière pour toute la modification.
                if item.title.trimmingCharacters(in: .whitespaces).isEmpty { item.title = L("Sans nom") }
                withAnimation(.snappy) { MenuStore.shared.update(item) }
            }
    }
}

/// Le nom et l'icône d'un groupe.
struct GroupSheet: View {
    @State var group: IlotGroup
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            IconEditor(title: $group.title, symbol: $group.symbol,
                       color: Binding { group.color ?? "white" } set: { group.color = $0 })
                .toolbar { Button("Fermer", systemImage: "xmark") { dismiss() } }
        }
        .onDisappear {
            if group.title.trimmingCharacters(in: .whitespaces).isEmpty { group.title = L("Groupe") }
            withAnimation(.snappy) { MenuStore.shared.update(group) }
        }
    }
}

/// Choix libre : tous les symboles, un emoji, une couleur. L'aperçu suit.
struct IconEditor: View {
    @Binding var title: String
    @Binding var symbol: String
    @Binding var color: String

    @AppStorage("usesColor") private var usesColor = true
    @State private var emojiMode = false
    @State private var emoji = ""
    @State private var search = ""
    private let grid = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)

    var body: some View {
        List {
            Section {
                HStack {
                    Spacer()
                    IlotTile(title: title.isEmpty ? " " : title, symbol: symbol, tint: tint)
                        .frame(width: 92, height: 84)
                        .background(.black, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    Spacer()
                }
                .listRowBackground(Color.clear)
                TextField("Nom", text: $title)
                    .onChange(of: title) { _, new in
                        if new.count > 14 { title = String(new.prefix(14)) }
                    }
            }
            if !emojiMode {
                Section {
                    LazyVGrid(columns: grid, spacing: 10) {
                        ForEach(IlotMenu.colorNames, id: \.self) { name in
                            Button { color = name; Haptics.select() } label: {
                                Circle()
                                    .fill(IlotMenu.color(name))
                                    .strokeBorder(.secondary.opacity(0.3))
                                    .frame(width: 34, height: 34)
                                    .overlay {
                                        if name == color {
                                            Image(systemName: "checkmark").font(.footnote.bold())
                                                .foregroundStyle(name == "white" || name == "yellow" ? .black : .white)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(name)
                        }
                    }
                } header: {
                    Text("Couleur")
                } footer: {
                    if !usesColor { Text("Les couleurs sont coupées dans Réglages > Icônes en couleur.") }
                }
            }
            Section {
                Picker("Type d’icône", selection: $emojiMode) {
                    Text("Symboles").tag(false)
                    Text("Emoji").tag(true)
                }
                .pickerStyle(.segmented)
                if emojiMode {
                    TextField("Tape un emoji", text: $emoji)
                        .font(.system(size: 34))
                        .multilineTextAlignment(.center)
                        .onChange(of: emoji) { _, new in
                            // On ne garde que le dernier emoji tapé.
                            guard let last = new.last else { return }
                            guard last.isEmoji else { emoji = String(new.dropLast()); return }
                            if new.count > 1 { emoji = String(last) }
                            symbol = "emoji:\(last)"
                        }
                } else {
                    TextField("Chercher : bus, café, lune…", text: $search)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
            } header: {
                Text("Icône")
            }
            if !emojiMode {
                let themes = SymbolLibrary.search(search)
                if themes.isEmpty { Text("Aucun symbole trouvé. Essaie un autre mot, ou un emoji.").foregroundStyle(.secondary) }
                ForEach(themes) { theme in
                    Section(theme.name) {
                        LazyVGrid(columns: grid, spacing: 8) {
                            ForEach(theme.symbols, id: \.self) { name in
                                Button { symbol = name; Haptics.select() } label: {
                                    Image(systemName: name)
                                        .font(.system(size: 18, weight: .semibold))
                                        .frame(maxWidth: .infinity, minHeight: 46)
                                        .foregroundStyle(name == symbol ? .white : .primary)
                                        .background(name == symbol ? Color.blue : Color.secondary.opacity(0.14),
                                                    in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(name)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
        .navigationTitle("Nom et icône")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if symbol.hasPrefix("emoji:") {
                emojiMode = true
                emoji = String(symbol.dropFirst(6))
            }
        }
    }

    private var tint: Color? { usesColor ? IlotMenu.tint(color) : nil }
}

private extension Character {
    var isEmoji: Bool {
        guard let first = unicodeScalars.first else { return false }
        // Les chiffres comptent comme emoji pour Unicode, sauf s'ils sont combinés.
        return first.properties.isEmojiPresentation || (first.properties.isEmoji && unicodeScalars.count > 1)
    }
}

/// La grille d'apps. Celles déjà dans l'îlot n'y sont pas.
struct AppPicker: View {
    let title: String
    let pick: (IlotItem) -> Void
    private let grid = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    private func free(_ apps: [KnownApp]) -> [KnownApp] {
        let used = Set(MenuStore.shared.groups.flatMap(\.items).compactMap { Catalog.known($0)?.id })
        return apps.filter { !used.contains($0.id) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Une personne").font(.headline)
                HStack(spacing: 10) {
                    ForEach(Reach.allCases) { reach in
                        cell(IlotItem(title: reach.name, symbol: reach.symbol, color: "green")) {
                            PersonPicker.show(reach, done: pick)
                        }
                    }
                }
                Text("Apps d’Apple").font(.headline).padding(.top, 8)
                LazyVGrid(columns: grid, spacing: 10) {
                    ForEach(free(Catalog.apple)) { cell($0.item) }
                    cell(IlotItem(title: L("Raccourci"), symbol: "square.stack.3d.up.fill", color: "indigo", kind: .shortcut),
                         name: L("Un raccourci"))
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

    private func cell(_ item: IlotItem, name: String? = nil, action: (() -> Void)? = nil) -> some View {
        Button { if let action { action() } else { pick(item) } } label: {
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
    @AppStorage("haptics") private var haptics = true
    @AppStorage("usesColor") private var usesColor = true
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
                        LabeledContent("Ouverture directe", value: UserDefaults.standard.bool(forKey: "usesShortcut") ? L("Installé") : L("À installer"))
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
                Text("Avec ce raccourci, les apps s’ouvrent directement, sans passer par Îlot, et la lampe s’allume sur place. C’est aussi le seul moyen d’ouvrir les apps ci-dessous.")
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
                step(2, "Ajoute « Si » : si le résultat est « \(Catalog.needShortcut[0]) », alors « Ouvrir l’app » et choisis cette app.")
                step(3, "Refais un « Si » pour chaque nom de la liste.")
                step(4, "Pour le flash : si le résultat contient « \(Catalog.torchName) », alors « Obtenir les nombres de l’entrée », puis « Régler la lampe torche » avec ce nombre comme intensité. Ajoute un « Si » avec « \(Catalog.torchName) 0 » pour l’éteindre.")
                step(5, "Termine par un « Si » : si le résultat contient « : », alors « Ouvrir les URL » avec le résultat.")
                step(6, "Choisis ce raccourci pour ton geste.")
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
        .navigationTitle("Ouverture directe")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("Fermer", systemImage: "xmark") { dismiss() } }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number).").fontWeight(.semibold).monospacedDigit()
            Text(text)
        }
    }
}
