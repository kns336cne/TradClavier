import SwiftUI
import Translation

@main
struct TradClavierApp: App {
    var body: some Scene { WindowGroup { Setup() } }
}

struct Setup: View {
    @State private var choice = Destination(id: "en", language: .init(identifier: "en"))
    @State private var config: TranslationSession.Configuration?
    @State private var sample = ""
    @State private var status = ""
    var body: some View {
        NavigationStack {
            List {
                Section("1 · Depuis le français") {
                    LanguageMenu(choice: $choice)
                        .onChange(of: choice.id) { _, _ in config = nil; status = "" }
                    if let target = choice.language {
                    TextField("Texte à traduire (facultatif)", text: $sample, axis: .vertical)
                    Button(sample.isEmpty ? "Préparer les langues" : "Traduire", systemImage: "arrow.down.circle") {
                        status = "Préparation…"
                        if config == nil {
                            config = .init(source: .init(identifier: "fr"), target: target)
                        } else { config?.invalidate() }
                    }
                    if !status.isEmpty { Text(status).textSelection(.enabled) }
                    } else {
                        Text("\(choice.phrases.count) expressions hors ligne. Choisis une expression directement dans le clavier.")
                    }
                }
                Section("Darija phonétique") {
                    Text("Choisis Darija · 123 pour écrire en lettres latines. Par exemple, « Bonjour » donne « Salam 3likom ». Le bouton de discussion ouvre les réponses rapides.")
                }
                Section("2 · Activer le clavier") {
                    Text("Réglages → Général → Clavier → Claviers → Ajouter un clavier → TradClavier")
                    Text("La traduction se fait sur ton iPhone. L’accès complet est inutile.").foregroundStyle(.secondary)
                }
                Section("3 · Dans Discord") {
                    Text("Ouvre un message vide. Maintiens 🌐 et choisis TradClavier. Tape ta réponse, choisis la langue, puis touche la flèche bleue. Relis et envoie dans Discord.")
                }
                if choice.language == nil {
                    Section("Expressions · \(choice.name)") {
                        ForEach(choice.phrases.keys.sorted(), id: \.self) { phrase in
                            VStack(alignment: .leading) {
                                Text(phrase)
                                Text(choice.phrases[phrase] ?? "").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }.navigationTitle("TradClavier")
        }.translationTask(config) { session in
            do {
                try await session.prepareTranslation()
                let source = sample.isEmpty ? "Bonjour" : sample
                let test = try await session.translate(source)
                status = sample.isEmpty ? "Prêt ! Bonjour → " + test.targetText : test.targetText
            } catch { status = "Traduction impossible. " + error.localizedDescription }
        }
    }
}
