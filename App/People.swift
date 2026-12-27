import ContactsUI
import SwiftUI

/// Joindre quelqu'un marche sans raccourci : Apple autorise tel:, sms: et facetime: suivis d'un numéro.
enum Reach: String, CaseIterable, Identifiable {
    case call, message, facetime
    var id: String { rawValue }

    init?(_ kind: IlotKind) {
        switch kind {
        case .phone: self = .call
        case .messages: self = .message
        case .facetime: self = .facetime
        default: return nil
        }
    }

    var name: String { [L("Appeler"), L("Message"), L("FaceTime")][index] }
    var symbol: String { ["phone.fill", "message.fill", "video.fill"][index] }
    var question: String { [L("Qui veux-tu appeler ?"), L("À qui veux-tu écrire ?"), L("Qui veux-tu appeler en FaceTime ?")][index] }
    private var scheme: String { ["tel:", "sms:", "facetime:"][index] }
    private var index: Int { Self.allCases.firstIndex(of: self)! }

    func item(name: String, address: String) -> IlotItem? {
        let clean = address.contains("@") ? address : address.filter { $0.isASCII && ($0.isNumber || $0 == "+") }
        guard !clean.isEmpty else { return nil }
        return IlotItem(title: String(name.prefix(14)), symbol: symbol, color: "green", target: scheme + clean)
    }
}

/// La liste de contacts d'Apple. L'app ne reçoit que la personne choisie, sans accès au reste.
@MainActor
final class PersonPicker: NSObject, CNContactPickerDelegate {
    private static var current: PersonPicker?
    private let reach: Reach
    private let done: (IlotItem) -> Void

    private init(_ reach: Reach, done: @escaping (IlotItem) -> Void) {
        self.reach = reach
        self.done = done
    }

    static func show(_ reach: Reach, done: @escaping (IlotItem) -> Void) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard var top = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController else { return }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        let delegate = PersonPicker(reach, done: done)
        current = delegate
        let picker = CNContactPickerViewController()
        picker.delegate = delegate
        picker.displayedPropertyKeys = reach == .facetime
            ? [CNContactPhoneNumbersKey, CNContactEmailAddressesKey] : [CNContactPhoneNumbersKey]
        picker.predicateForEnablingContact = NSPredicate(format: reach == .facetime
            ? "phoneNumbers.@count > 0 OR emailAddresses.@count > 0" : "phoneNumbers.@count > 0")
        // Un seul numéro : pas besoin de demander lequel.
        picker.predicateForSelectionOfContact = NSPredicate(format: "phoneNumbers.@count == 1")
        top.present(picker, animated: true)
    }

    func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        finish(contact, contact.phoneNumbers.first?.value.stringValue)
    }

    func contactPicker(_ picker: CNContactPickerViewController, didSelect property: CNContactProperty) {
        finish(property.contact, (property.value as? CNPhoneNumber)?.stringValue ?? property.value as? String)
    }

    func contactPickerDidCancel(_ picker: CNContactPickerViewController) { Self.current = nil }

    private func finish(_ contact: CNContact, _ address: String?) {
        let name = [contact.givenName, contact.nickname, contact.familyName, contact.organizationName].first { !$0.isEmpty } ?? L("Contact")
        if let address, let item = reach.item(name: name, address: address) {
            // On attend que la liste soit refermée.
            let done = done
            Task { try? await Task.sleep(for: .milliseconds(500)); done(item) }
        }
        Self.current = nil
    }
}

/// Affiché quand on touche Téléphone, Messages ou FaceTime sans raccourci.
struct PersonSheet: View {
    let item: IlotItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            if let reach = Reach(item.kind) {
                VStack(spacing: 14) {
                    Image(systemName: reach.symbol)
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(.green)
                        .frame(width: 68, height: 68)
                        .background(Color.primary.opacity(0.08), in: Circle())
                    Text(reach.question).font(.title2.bold()).multilineTextAlignment(.center)
                    Text("Choisis une fois. Ensuite, un seul appui dans l’îlot suffira.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.center)
                    Spacer(minLength: 8)
                    Button {
                        PersonPicker.show(reach) { person in
                            withAnimation(.snappy) { MenuStore.shared.replace(item.id, with: person) }
                            dismiss()
                        }
                    } label: {
                        Text("Choisir une personne").font(.headline).frame(maxWidth: .infinity, minHeight: 32)
                    }
                    .buttonStyle(.glassProminent)
                    NavigationLink("Ouvrir plutôt l’app \(Catalog.known(item).map { Lang.word($0.name) } ?? item.target)") { ShortcutGuide() }
                        .frame(minHeight: 44)
                }
                .padding(24)
                .navigationTitle(item.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Fermer", systemImage: "xmark") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(.systemGroupedBackground))
    }
}
