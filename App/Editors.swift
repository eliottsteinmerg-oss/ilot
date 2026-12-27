import SwiftUI

struct CategoryEditor: View {
    @Binding var category: IlotCategory

    var body: some View {
        List {
            Section("Fonctions") {
                ForEach($category.items) { $item in
                    NavigationLink {
                        ItemEditor(item: $item)
                    } label: {
                        RowLabel(title: item.title, symbol: item.symbol, color: item.color)
                    }
                }
                .onDelete { category.items.remove(atOffsets: $0) }
                .onMove { category.items.move(fromOffsets: $0, toOffset: $1) }
                if category.items.count < IlotMenu.maxItems {
                    Menu {
                        Button("Un raccourci", systemImage: "square.stack.3d.up.fill") {
                            category.items.append(IlotItem(title: "Raccourci", symbol: "bolt.fill", color: "blue", kind: .shortcut))
                        }
                        Section("Une app") {
                            ForEach(KnownApp.all) { app in
                                Button(app.name, systemImage: app.symbol) {
                                    category.items.append(IlotItem(title: app.name, symbol: app.symbol, color: app.color, target: app.url))
                                }
                            }
                        }
                    } label: {
                        Label("Ajouter une fonction", systemImage: "plus")
                    }
                }
            }
            LookEditor(title: $category.title, symbol: $category.symbol, color: $category.color)
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
    }
}

struct ItemEditor: View {
    @Binding var item: IlotItem
    @State private var message: String?

    var body: some View {
        List {
            Section {
                Picker("Type", selection: $item.kind) {
                    Text("App").tag(IlotKind.url)
                    Text("Raccourci").tag(IlotKind.shortcut)
                }
                .pickerStyle(.segmented)
                TextField(item.kind == .shortcut ? "Nom exact du raccourci" : "Adresse, par exemple music://",
                          text: $item.target)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button("Essayer") { Task { message = await Runner.run(item) } }
                    .disabled(item.target.isEmpty)
                if let message { Text(message).foregroundStyle(.red) }
            } header: {
                Text("Action")
            } footer: {
                Text(item.kind == .shortcut
                     ? "Écris le nom comme dans l’app Raccourcis, majuscules comprises."
                     : "Si une app n’a pas d’adresse, crée un raccourci « Ouvrir l’app » et choisis Raccourci.")
            }
            LookEditor(title: $item.title, symbol: $item.symbol, color: $item.color)
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LookEditor: View {
    @Binding var title: String
    @Binding var symbol: String
    @Binding var color: String

    private let symbols = [
        "square.grid.2x2.fill", "slider.horizontal.3", "plus", "star.fill", "heart.fill", "bolt.fill",
        "message.fill", "phone.fill", "envelope.fill", "music.note", "waveform", "headphones",
        "play.rectangle.fill", "tv.fill", "gamecontroller.fill", "camera.fill", "photo.fill", "map.fill",
        "car.fill", "bus.fill", "tram.fill", "house.fill", "briefcase.fill", "book.fill",
        "graduationcap.fill", "calendar", "note.text", "checklist", "clock.fill", "timer",
        "moon.fill", "sun.max.fill", "battery.25percent", "wifi", "personalhotspot", "arrow.clockwise",
        "flashlight.on.fill", "lock.fill", "creditcard.fill", "dollarsign", "cart.fill", "gearshape.fill",
    ]
    private let grid = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)

    var body: some View {
        Section("Nom") {
            TextField("Nom", text: $title)
                .onChange(of: title) { _, new in
                    if new.count > 16 { title = String(new.prefix(16)) }
                }
        }
        Section("Couleur") {
            LazyVGrid(columns: grid, spacing: 10) {
                ForEach(IlotMenu.colorNames, id: \.self) { name in
                    Button { color = name } label: {
                        Circle()
                            .fill(IlotMenu.color(name).gradient)
                            .frame(width: 36, height: 36)
                            .overlay { if name == color { Image(systemName: "checkmark").bold().foregroundStyle(.white) } }
                            .frame(minHeight: 44)
                    }
                    .accessibilityLabel(name)
                }
            }
            .buttonStyle(.plain)
        }
        Section("Icône") {
            LazyVGrid(columns: grid, spacing: 8) {
                ForEach(symbols, id: \.self) { name in
                    Button { symbol = name } label: {
                        Image(systemName: name)
                            .font(.system(size: 18, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(name == symbol ? .white : .primary)
                            .background(name == symbol ? IlotMenu.color(color) : Color.secondary.opacity(0.15),
                                        in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .accessibilityLabel(name)
                }
            }
            .buttonStyle(.plain)
        }
    }
}
