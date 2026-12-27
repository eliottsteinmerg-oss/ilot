import ActivityKit
import AlarmKit
import AppIntents
import Foundation

struct IlotAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// -1 = accueil, sinon le groupe ouvert.
        var group = -1
        /// L'heure et la batterie au moment de l'ouverture.
        var opened = Date.now
        var battery = -1
        var charging = false
        /// true : on choisit la durée du minuteur.
        var picksMinutes = false
        /// true : on règle le flash, de 0 à 100.
        var picksLight = false
        var light = 0
        /// Fonction refusée par iOS, et petit décalage pour la faire trembler.
        var failing: String?
        var nudge = 0
    }

    /// Le menu voyage avec l'activité (4 Ko maximum) : pas besoin de dossier partagé.
    var menu: [IlotGroup]
    /// true : le choix est renvoyé au raccourci au lieu d'être lancé par l'app.
    var returnsChoice: Bool
    var usesColor: Bool

    init(menu: [IlotGroup], returnsChoice: Bool, usesColor: Bool) {
        self.menu = menu.map { group in
            var light = group
            light.items = group.items.prefix(IlotMenu.maxItems).map { item in
                var copy = item
                copy.target = ""   // inutile à l'affichage
                return copy
            }
            return light
        }
        self.returnsChoice = returnsChoice
        self.usesColor = usesColor
    }
}

/// Rien à transmettre au minuteur, mais AlarmKit demande un type.
nonisolated struct IlotTimer: AlarmMetadata {}

func updateIsland(_ change: (inout IlotAttributes.ContentState) -> Void) async {
    for activity in Activity<IlotAttributes>.activities {
        var state = activity.content.state
        change(&state)
        await activity.update(ActivityContent(state: state, staleDate: nil))
    }
}

func closeIsland() async {
    for activity in Activity<IlotAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
    }
}

/// Garde le choix le temps que le raccourci le récupère.
actor ChoiceBox {
    static let shared = ChoiceBox()
    private var value: String?
    func set(_ new: String?) { value = new }
    func get() -> String? { value }
}

// Ces actions sont compilées dans l'app et dans l'îlot, mais iOS les exécute dans l'app.

/// Ouvre un groupe, ou revient en arrière.
struct IslandGroupIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Changer de groupe"
    static let isDiscoverable = false
    @Parameter(title: "Groupe") var group: Int

    init() {}
    init(group: Int) { self.group = group }

    func perform() async throws -> some IntentResult {
        #if ILOT_APP
        Haptics.islandLight()
        #endif
        await updateIsland {
            $0.group = group
            $0.picksMinutes = false
            $0.picksLight = false
            $0.failing = nil
        }
        return .result()
    }
}

/// Le minuteur se règle dans l'îlot. Les autres fonctions passées ici demandent le raccourci.
struct IslandItemIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Utiliser une fonction"
    static let isDiscoverable = false
    @Parameter(title: "Fonction") var item: String

    init() {}
    init(item: String) { self.item = item }

    func perform() async throws -> some IntentResult {
        #if ILOT_APP
        await IslandActions.use(item)
        #endif
        return .result()
    }
}

struct IslandMinutesIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Lancer un minuteur"
    static let isDiscoverable = false
    @Parameter(title: "Minutes") var minutes: Int

    init() {}
    init(minutes: Int) { self.minutes = minutes }

    func perform() async throws -> some IntentResult {
        #if ILOT_APP
        await IslandActions.startTimer(minutes)
        #endif
        return .result()
    }
}

/// L'intensité part vers le raccourci, le seul à pouvoir garder la lampe allumée.
struct IslandLightIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Régler le flash"
    static let isDiscoverable = false
    @Parameter(title: "Intensité") var level: Int

    init() {}
    init(level: Int) { self.level = level }

    func perform() async throws -> some IntentResult {
        #if ILOT_APP
        Haptics.islandFirm()
        await updateIsland { $0.light = level }
        try? await Task.sleep(for: .milliseconds(280))   // le temps de voir le curseur bouger
        await ChoiceBox.shared.set("\(Catalog.torchName) \(level)")
        await closeIsland()
        #endif
        return .result()
    }
}

struct StopTimerIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Arrêter le minuteur"
    static let isDiscoverable = false
    @Parameter(title: "Minuteur") var alarm: String

    init() {}
    init(alarm: String) { self.alarm = alarm }

    func perform() async throws -> some IntentResult {
        #if ILOT_APP
        if let id = UUID(uuidString: alarm) { try? AlarmManager.shared.cancel(id: id) }
        #endif
        return .result()
    }
}

/// Choix d'une fonction quand un raccourci attend la réponse.
struct IslandChooseIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Choisir une fonction"
    static let isDiscoverable = false
    @Parameter(title: "Fonction") var item: String

    init() {}
    init(item: String) { self.item = item }

    func perform() async throws -> some IntentResult {
        #if ILOT_APP
        Haptics.islandFirm()
        await ChoiceBox.shared.set(MenuStore.shared.item(item)?.answer ?? "")
        await closeIsland()
        #endif
        return .result()
    }
}
