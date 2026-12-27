import UIKit

/// Les symboles proposés, par thème. Ceux que l'iPhone ne connaît pas sont écartés.
enum SymbolLibrary {
    struct Theme: Identifiable {
        let name: String
        let words: String   // pour la recherche en français
        let symbols: [String]
        var id: String { name }
    }

    static let themes: [Theme] = [
        Theme(name: L("Essentiels"), words: "favori etoile coeur eclair maison cadenas alarme",
              symbols: names("star.fill heart.fill bolt.fill house.fill bell.fill flag.fill bookmark.fill tag.fill pin.fill lock.fill key.fill eye.fill hand.thumbsup.fill sparkles crown.fill gift.fill magnifyingglass gearshape.fill slider.horizontal.3 square.grid.2x2.fill square.stack.3d.up.fill plus xmark checkmark.circle.fill questionmark.circle.fill info.circle.fill trash.fill folder.fill paperclip link")),
        Theme(name: L("Communiquer"), words: "message telephone appel mail contact ami personne famille",
              symbols: names("message.fill phone.fill video.fill envelope.fill person.fill person.2.fill person.3.fill person.crop.circle.fill bubble.left.and.bubble.right.fill phone.bubble.fill quote.bubble.fill at paperplane.fill megaphone.fill hand.wave.fill figure.2.and.child.holdinghands antenna.radiowaves.left.and.right")),
        Theme(name: L("Musique et vidéo"), words: "son musique video film tele jeu manette casque micro radio podcast",
              symbols: names("music.note music.note.list headphones airpodspro hifispeaker.fill mic.fill waveform radio.fill guitars.fill pianokeys play.fill pause.fill play.rectangle.fill film.fill tv.fill popcorn.fill gamecontroller.fill dice.fill puzzlepiece.fill book.fill newspaper.fill")),
        Theme(name: L("Photo et création"), words: "photo camera image dessin pinceau crayon couleur",
              symbols: names("camera.fill camera.circle.fill photo.fill photo.on.rectangle.angled paintbrush.fill paintpalette.fill pencil scribble.variable wand.and.stars scissors cube.fill hammer.fill wrench.and.screwdriver.fill")),
        Theme(name: L("Travail et école"), words: "travail ecole cours note calcul calendrier ordinateur code liste",
              symbols: names("briefcase.fill graduationcap.fill backpack.fill books.vertical.fill note.text doc.text.fill list.bullet checklist calendar clock.fill timer alarm.fill equal.square.fill percent function chart.bar.fill chart.pie.fill laptopcomputer desktopcomputer keyboard.fill printer.fill terminal.fill curlybraces globe")),
        Theme(name: L("Déplacements"), words: "bus voiture train tram avion velo carte plan trajet essence",
              symbols: names("map.fill location.fill mappin.and.ellipse signpost.right.fill bus.fill tram.fill train.side.front.car car.fill bicycle scooter airplane ferry.fill figure.walk fuelpump.fill parkingsign.circle.fill suitcase.fill globe.europe.africa.fill")),
        Theme(name: L("iPhone"), words: "lampe batterie wifi bluetooth reglage lune soleil partage",
              symbols: names("flashlight.off.fill flashlight.on.fill battery.100percent battery.25percent bolt.batteryblock.fill wifi personalhotspot airplane.circle.fill moon.fill sun.max.fill circle.lefthalf.filled speaker.wave.2.fill speaker.slash.fill iphone applewatch appletvremote.gen4.fill qrcode faceid power arrow.clockwise square.and.arrow.up.fill icloud.fill")),
        Theme(name: L("Quotidien"), words: "argent courses cafe manger sport sante animal meteo maison achat",
              symbols: names("creditcard.fill dollarsign eurosign banknote.fill cart.fill bag.fill cup.and.saucer.fill fork.knife birthday.cake.fill wineglass.fill dumbbell.fill figure.run soccerball basketball.fill heart.text.square.fill pills.fill cross.case.fill bed.double.fill shower.fill lightbulb.fill sofa.fill washer.fill pawprint.fill dog.fill cat.fill leaf.fill tree.fill flame.fill drop.fill cloud.fill cloud.rain.fill snowflake umbrella.fill")),
    ].map { Theme(name: $0.name, words: $0.words, symbols: $0.symbols.filter(exists)) }

    private static func names(_ text: String) -> [String] { text.split(separator: " ").map(String.init) }
    static func exists(_ name: String) -> Bool { UIImage(systemName: name) != nil }

    /// Cherche dans les mots français et dans les noms d'Apple, en anglais.
    static func search(_ text: String) -> [Theme] {
        let query = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return themes }
        var found = themes.compactMap { theme -> Theme? in
            let title = theme.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            if theme.words.contains(query) || title.contains(query) { return theme }
            let symbols = theme.symbols.filter { $0.contains(query) }
            return symbols.isEmpty ? nil : Theme(name: theme.name, words: "", symbols: symbols)
        }
        // Le nom exact d'un symbole d'Apple marche aussi, même hors de cette liste.
        if exists(query), !found.contains(where: { $0.symbols.contains(query) }) {
            found.insert(Theme(name: L("Nom exact"), words: "", symbols: [query]), at: 0)
        }
        return found
    }
}
