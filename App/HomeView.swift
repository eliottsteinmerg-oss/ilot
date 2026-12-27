import ActivityKit
import SwiftUI

struct HomeView: View {
    @Binding var message: String?
    @Bindable private var store = MenuStore.shared
    @State private var askReset = false
    @AppStorage("showsNames") private var showsNames = false
    @AppStorage("usesColor") private var usesColor = false

    var body: some View {
        NavigationStack {
            List {
                if let message {
                    Section { Text(message).foregroundStyle(.red) }
                }
                Section {
                    Button("Ouvrir l’îlot", systemImage: "square.grid.2x2.fill") { open() }
                    if !ActivityAuthorizationInfo().areActivitiesEnabled {
                        Text("Autorise les activités en direct dans Réglages > Apps > Îlot.").foregroundStyle(.red)
                    }
                }
                Section("Mon menu") {
                    ForEach($store.categories) { $category in
                        NavigationLink {
                            CategoryEditor(category: $category)
                        } label: {
                            RowLabel(title: category.title, symbol: category.symbol, color: category.color,
                                     detail: "\(category.items.count) sur \(IlotMenu.maxItems)")
                        }
                    }
                }
                Section("Style de l’îlot") {
                    Toggle("Afficher les noms", isOn: $showsNames)
                    Toggle("Icônes en couleur", isOn: $usesColor)
                }
                Section("Double tap au dos") {
                    Text("1. Dans Raccourcis, crée un raccourci avec l’action « Ouvrir l’îlot ».")
                    Text("2. Réglages > Accessibilité > Toucher > Toucher le dos de l’appareil > Toucher deux fois.")
                    Text("3. Choisis ton raccourci.")
                }
                Section {
                    Button("Remettre le menu de départ", role: .destructive) { askReset = true }
                }
            }
            .navigationTitle("Îlot")
            .confirmationDialog("Tes modifications seront perdues.", isPresented: $askReset, titleVisibility: .visible) {
                Button("Remettre le menu de départ", role: .destructive) { store.categories = IlotMenu.defaults }
            }
        }
    }

    private func open() {
        Task {
            do {
                _ = try await ShowIslandIntent().perform()
                message = nil
            } catch {
                message = "Erreur : \(error.localizedDescription) (\(error))"
            }
        }
    }
}

struct RowLabel: View {
    let title: String
    let symbol: String
    let color: String
    var detail = ""

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(IlotMenu.color(color).gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            Text(title)
            Spacer()
            Text(detail).foregroundStyle(.secondary)
        }
    }
}
