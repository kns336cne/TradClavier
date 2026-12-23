import SwiftUI
import Translation

struct Destination: Identifiable {
    let id: String
    let language: Locale.Language?
    var name: String {
        if id == "ary" { return "Darija marocaine" }
        if language?.languageCode?.identifier == "ar" { return "Arabe littéraire" }
        let locale = Locale(identifier: "fr")
        let label = locale.localizedString(forIdentifier: id) ?? id
        return label.prefix(1).uppercased() + label.dropFirst()
    }
    static let french = Locale.Language(identifier: "fr")
    static func choices() async -> [Destination] {
        let service = LanguageAvailability()
        var list = [Destination(id: "ary", language: nil)]
        for lang in await service.supportedLanguages {
            guard let code = lang.languageCode?.identifier, code != "fr",
                  await service.status(from: french, to: lang) != .unsupported else { continue }
            let key = lang.minimalIdentifier
            if code == "ary" { list[0] = Destination(id: "ary", language: lang) }
            else if !list.contains(where: { $0.id == key }) {
                list.append(Destination(id: key, language: lang))
            }
        }
        return list.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

struct LanguageMenu: View {
    @Binding var choice: Destination
    @State private var choices: [Destination] = []
    var body: some View {
        Menu {
            ForEach(choices) { item in
                Button(item.name) { choice = item }
            }
        } label: {
            HStack { Text(choice.name).lineLimit(1); Image(systemName: "chevron.down") }
        }.task {
            choices = await Destination.choices()
            if let exact = choices.first(where: { $0.id == choice.id }) { choice = exact }
        }
    }
}

enum Darija {
    static let phrases = [
        "Bonjour": "السلام عليكم", "Salut": "سلام", "Merci": "شكرا",
        "Merci beaucoup": "شكرا بزاف", "De rien": "بلا جميل",
        "Bienvenue": "مرحبا بيك", "Oui": "إيه", "Non": "لا",
        "Comment ça va": "كيداير؟", "Pas de souci": "ما كاين حتى مشكل",
        "D’accord": "واخا", "Un instant": "غير شوية",
        "C’est disponible": "كاين", "C’est en rupture de stock": "سالَا الستوك",
        "Combien ça coûte": "بشحال هادا؟", "Quel modèle voulez-vous": "آش من موديل بغيتي؟",
        "Votre commande est prête": "الطلبية ديالك واجدة",
        "Votre commande a été envoyée": "صيفطنا ليك الطلبية ديالك",
        "Merci pour votre commande": "شكرا على الطلبية ديالك",
        "Je vérifie": "غادي نتأكد", "Je vous réponds bientôt": "غادي نجاوبك قريب",
        "À bientôt": "نتلاقاو قريب", "Bonne journée": "نهارك مبروك",
        "La livraison est gratuite": "التوصيل فابور"
    ]
    static func normalized(_ s: String) -> String {
        s.replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "fr"))
    }
    static func translate(_ s: String) -> String? {
        phrases.first { normalized($0.key) == normalized(s) }?.value
    }
}
