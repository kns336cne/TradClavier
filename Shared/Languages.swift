import SwiftUI
import Translation

struct Destination: Identifiable {
    let id: String
    let language: Locale.Language?
    static let latin = Destination(id: "ary-Latn", language: nil)
    var phrases: [String:String] {
        if id == "ary-Latn" { return Darija.latin }
        return Darija.extras[id] ?? Darija.phrases
    }
    var name: String {
        if id == "ary" { return "Darija · عربي" }
        if id == "ary-Latn" { return "Darija · 123" }
        if let title = Darija.names[id] { return title }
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
        list.append(.latin)
        for key in Darija.names.keys where !list.contains(where: { $0.language?.languageCode?.identifier == String(key.dropFirst(5)) }) {
            list.append(Destination(id: key, language: nil))
        }
        return list.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

struct LanguageMenu: View {
    @Binding var choice: Destination
    @State private var choices: [Destination] = []
    var body: some View {
        Menu {
            Button("Darija phonétique · 3, 7, 9") { choice = .latin }
            Section("Traduction libre") {
                ForEach(choices.filter { $0.language != nil }) { item in
                    Button(item.name) { choice = item }
                }
            }
            Section("Expressions hors ligne") {
                ForEach(choices.filter { $0.language == nil && $0.id != "ary-Latn" }) { item in
                    Button(item.name) { choice = item }
                }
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
    static let latin: [String:String] = ["Bonjour": "Salam 3likom",
        "Salut": "Salam",
        "Merci": "Chokran",
        "Merci beaucoup": "Chokran bzzaf",
        "De rien": "Bla jmil",
        "Bienvenue": "Mer7ba bik",
        "Oui": "Iyeh",
        "Non": "La",
        "Comment ça va": "Kidayr?",
        "Pas de souci": "Ma kayn ta mochkil",
        "D’accord": "Wakha",
        "Un instant": "Ghir chwia",
        "C’est disponible": "Kayn",
        "C’est en rupture de stock": "Sala stock",
        "Combien ça coûte": "Bch7al hada?",
        "Quel modèle voulez-vous": "Ach men modèle bghiti?",
        "Votre commande est prête": "Talabiya dyalek wajda",
        "Votre commande a été envoyée": "Siftna lik talabiya dyalek",
        "Merci pour votre commande": "Chokran 3la talabiya dyalek",
        "Je vérifie": "Ghadi nt2ekked",
        "Je vous réponds bientôt": "Ghadi njawbek 9rib",
        "À bientôt": "Ntl9aw 9rib",
        "Bonne journée": "Nharek mbrouk",
        "La livraison est gratuite": "Tawsil fabor",
        "Ça va": "Labas?",
        "Ça va bien": "Labas l7amdollah",
        "Et toi": "W nta?",
        "Bonsoir": "Msa lkhir",
        "Bonne nuit": "Tsbe7 3la khir",
        "À demain": "7tta lghdda",
        "À tout à l’heure": "Ntl9aw mn b3d",
        "Au revoir": "Bslama",
        "Comment tu vas": "Kidayr?",
        "Quoi de neuf": "Ach khbarek?",
        "Bien sûr": "Tab3an",
        "Exactement": "Bdebt",
        "Très bien": "Mezyan bzzaf",
        "Parfait": "Kolchi mezyan",
        "Ça marche": "Wakha",
        "Pas encore": "Mazal",
        "C’est bon": "Safi",
        "C’est fait": "Safi tsala",
        "Maintenant": "Daba",
        "Demain": "Ghdda",
        "Aujourd’hui": "Lyoum",
        "Plus tard": "Mn b3d",
        "Tout de suite": "Daba nit",
        "Attends": "Tsenna",
        "Attends un peu": "Tsenna chwia",
        "Deux minutes": "Jouj d9aye9",
        "Je suis là": "Ana hna",
        "Je reviens": "Ghadi nrje3",
        "Je suis désolé": "Sme7 lia",
        "Désolé": "Sme7 lia",
        "Excuse-moi": "Sme7 lia",
        "S’il te plaît": "3afak",
        "S’il vous plaît": "3afak",
        "Je ne sais pas": "Ma 3reftch",
        "Je comprends": "Fhemt",
        "Je n’ai pas compris": "Ma fhemtch",
        "Tu peux répéter": "T9der t3awed?",
        "Comment je peux t’aider": "Kifach n9der n3awnek?",
        "Tu as besoin de quoi": "Ach khassk?",
        "Tu veux quoi": "Ach bghiti?",
        "Quel est le problème": "Ach howa lmochkil?",
        "Ça fonctionne": "Kheddam",
        "Ça ne marche pas": "Ma kheddamch",
        "Essaie encore": "3awed jrreb",
        "Envoie-moi une photo": "Sift lia tswira",
        "Envoie-moi une capture": "Sift lia capture",
        "Envoie-moi le numéro de commande": "Sift lia ra9m talabiya",
        "Tu as reçu le message": "Wslek lmessage?",
        "Je t’ai envoyé un message": "Sift lik message",
        "Regarde tes messages": "Chouf les messages dyalek",
        "C’est combien": "Bch7al?",
        "C’est disponible aujourd’hui": "Kayn lyoum",
        "Ce n’est plus disponible": "Ma b9ach kayn",
        "Tu es où": "Fin nta?",
        "Quelle ville": "Ach men mdina?",
        "Tu veux combien": "Ch7al bghiti?",
        "Je vais voir": "Ghadi nchouf",
        "Je te réponds demain": "Ghadi njawbek ghdda",
        "Merci pour ta patience": "Chokran 3la sber dyalek"]
    static let names = ["pack-sw": "Swahili", "pack-tl": "Tagalog", "pack-ro": "Roumain", "pack-el": "Grec", "pack-cs": "Tchèque", "pack-hu": "Hongrois", "pack-fi": "Finnois", "pack-da": "Danois", "pack-nb": "Norvégien", "pack-bn": "Bengali", "pack-ur": "Ourdou", "pack-fa": "Persan"]
    static let extras: [String:[String:String]] = [
        "pack-sw": ["Bonjour": "Habari", "Merci": "Asante", "Oui": "Ndiyo", "Non": "Hapana", "Bienvenue": "Karibu", "Au revoir": "Kwaheri", "Un instant": "Subiri kidogo", "Pas de souci": "Hakuna shida"],
        "pack-tl": ["Bonjour": "Kumusta", "Merci": "Salamat", "Oui": "Oo", "Non": "Hindi", "Bienvenue": "Maligayang pagdating", "Au revoir": "Paalam", "Un instant": "Sandali lang", "Pas de souci": "Walang problema"],
        "pack-ro": ["Bonjour": "Bună ziua", "Merci": "Mulțumesc", "Oui": "Da", "Non": "Nu", "Bienvenue": "Bine ai venit", "Au revoir": "La revedere", "Un instant": "O clipă", "Pas de souci": "Nicio problemă"],
        "pack-el": ["Bonjour": "Γεια σας", "Merci": "Ευχαριστώ", "Oui": "Ναι", "Non": "Όχι", "Bienvenue": "Καλώς ήρθατε", "Au revoir": "Αντίο", "Un instant": "Μια στιγμή", "Pas de souci": "Κανένα πρόβλημα"],
        "pack-cs": ["Bonjour": "Dobrý den", "Merci": "Děkuji", "Oui": "Ano", "Non": "Ne", "Bienvenue": "Vítejte", "Au revoir": "Na shledanou", "Un instant": "Okamžik", "Pas de souci": "Žádný problém"],
        "pack-hu": ["Bonjour": "Jó napot", "Merci": "Köszönöm", "Oui": "Igen", "Non": "Nem", "Bienvenue": "Üdvözlöm", "Au revoir": "Viszontlátásra", "Un instant": "Egy pillanat", "Pas de souci": "Semmi gond"],
        "pack-fi": ["Bonjour": "Hei", "Merci": "Kiitos", "Oui": "Kyllä", "Non": "Ei", "Bienvenue": "Tervetuloa", "Au revoir": "Näkemiin", "Un instant": "Hetkinen", "Pas de souci": "Ei hätää"],
        "pack-da": ["Bonjour": "Hej", "Merci": "Tak", "Oui": "Ja", "Non": "Nej", "Bienvenue": "Velkommen", "Au revoir": "Farvel", "Un instant": "Et øjeblik", "Pas de souci": "Intet problem"],
        "pack-nb": ["Bonjour": "Hei", "Merci": "Takk", "Oui": "Ja", "Non": "Nei", "Bienvenue": "Velkommen", "Au revoir": "Ha det", "Un instant": "Et øyeblikk", "Pas de souci": "Ikke noe problem"],
        "pack-bn": ["Bonjour": "নমস্কার", "Merci": "ধন্যবাদ", "Oui": "হ্যাঁ", "Non": "না", "Bienvenue": "স্বাগতম", "Au revoir": "বিদায়", "Un instant": "এক মুহূর্ত", "Pas de souci": "কোনো সমস্যা নেই"],
        "pack-ur": ["Bonjour": "السلام علیکم", "Merci": "شکریہ", "Oui": "جی ہاں", "Non": "نہیں", "Bienvenue": "خوش آمدید", "Au revoir": "خدا حافظ", "Un instant": "ایک لمحہ", "Pas de souci": "کوئی مسئلہ نہیں"],
        "pack-fa": ["Bonjour": "سلام", "Merci": "ممنون", "Oui": "بله", "Non": "نه", "Bienvenue": "خوش آمدید", "Au revoir": "خداحافظ", "Un instant": "یک لحظه", "Pas de souci": "مشکلی نیست"],
    ]
    static func lookup(_ input: String, in phrases: [String:String]) -> String? {
        let key = normalized(input)
        return phrases.first { normalized($0.key) == key }?.value
    }
}
