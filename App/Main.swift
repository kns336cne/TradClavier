import SwiftUI
import Translation

@main
struct TradClavierApp: App {
    var body: some Scene { WindowGroup { Setup() } }
}

struct Setup: View {
    @State private var choice = Destination(id: "en", language: .init(identifier: "en"))
    @State private var config: TranslationSession.Configuration?
    @State private var status = ""
    var body: some View {
        NavigationStack {
            List {
                Section("1 · Depuis le français") {
                    LanguageMenu(choice: $choice)
                        .onChange(of: choice.id) { _, _ in config = nil; status = "" }
                    if let target = choice.language {
                    Button("Préparer les langues", systemImage: "arrow.down.circle") {
                        status = "Préparation…"
                        if config == nil {
                            config = .init(source: .init(identifier: "fr"), target: target)
                        } else { config?.invalidate() }
                    }
                    if !status.isEmpty { Text(status) }
                    } else {
                        Text("Darija marocaine · expressions disponibles hors ligne. Choisis une expression directement dans le clavier.")
                    }
                }
                Section("2 · Activer le clavier") {
                    Text("Réglages → Général → Clavier → Claviers → Ajouter un clavier → TradClavier")
                    Text("La traduction se fait sur ton iPhone. L’accès complet est inutile.").foregroundStyle(.secondary)
                }
                Section("3 · Dans Discord") {
                    Text("Ouvre un message vide. Maintiens 🌐 et choisis TradClavier. Tape ta réponse, touche « Insérer », puis relis et envoie dans Discord.")
                }
                if choice.language == nil {
                    Section("Expressions en darija") {
                        ForEach(Darija.phrases.keys.sorted(), id: \.self) { phrase in
                            VStack(alignment: .leading) {
                                Text(phrase)
                                Text(Darija.phrases[phrase] ?? "").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }.navigationTitle("TradClavier")
        }.translationTask(config) { session in
            do {
                try await session.prepareTranslation()
                let test = try await session.translate("Bonjour")
                status = "Prêt ! Bonjour → " + test.targetText
            } catch { status = "Vérifie ta connexion et réessaie. " + error.localizedDescription }
        }
    }
}
