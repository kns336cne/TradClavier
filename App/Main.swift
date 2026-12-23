import SwiftUI
import Translation

@main
struct TradClavierApp: App {
    var body: some Scene { WindowGroup { Home() } }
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
                    Text("Avec le clavier Apple, écris puis sélectionne ton texte. Passe à TradClavier avec le globe, choisis la langue, puis touche Traduire la sélection. Vérifie le résultat avant de toucher Insérer. Si la sélection disparaît, utilise le brouillon du clavier.")
                    Text("Ouvre un message vide. Maintiens 🌐 et choisis TradClavier. Tape ta réponse, choisis la langue, puis touche Insérer. Relis et envoie dans Discord.")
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

struct Home: View {
    @State private var choice = Destination(id: "en", language: .init(identifier: "en"))
    @State private var input = ""
    @State private var result = ""
    @State private var message = ""
    @State private var copied = false
    @State private var request: UUID?
    @FocusState private var editing: Bool
    @AppStorage("savedReplies") private var data = Data()
    private var saved: [String] {
        (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }
    private func save(_ items: [String]) {
        if let encoded = try? JSONEncoder().encode(items) { data = encoded }
    }
    private func clearResult() {
        request = nil
        copied = false
        result = ""
        message = ""
    }
    private func translate() {
        editing = false
        clearResult()
        if choice.language == nil {
            result = Darija.lookup(input, in: choice.phrases) ?? ""
            if result.isEmpty { message = "Choisis une expression dans la liste ci-dessous." }
        } else {
            request = UUID()
        }
    }
    private var editor: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("Français").fontWeight(.medium)
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                LanguageMenu(choice: $choice)
                Spacer()
            }.font(.subheadline)
            TextField("Écris ta réponse…", text: $input, axis: .vertical)
                .font(.title3).lineLimit(4...9).focused($editing)
                .textInputAutocapitalization(.sentences).autocorrectionDisabled(false)
            HStack {
                Button { input = "" } label: { Image(systemName: "trash") }
                    .accessibilityLabel("Effacer")
                Spacer()
                Button {
                    if saved.contains(input) { save(saved.filter { $0 != input }) }
                    else { save([input] + saved) }
                } label: {
                    Image(systemName: saved.contains(input) ? "bookmark.fill" : "bookmark")
                }.accessibilityLabel("Favori")
                Button("Traduire", systemImage: "translate") { translate() }
                    .buttonStyle(.borderedProminent).controlSize(.large)
            }.disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }.padding(18).background(Color(uiColor: .secondarySystemGroupedBackground),
                                 in: RoundedRectangle(cornerRadius: 22))
    }
    private var translated: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(choice.name).font(.subheadline.bold()).foregroundStyle(.secondary)
            Text(result).textSelection(.enabled).font(.title3)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Button(copied ? "Copié" : "Copier", systemImage: copied ? "checkmark" : "doc.on.doc") {
                    UIPasteboard.general.string = result
                    copied = true
                }.buttonStyle(.borderedProminent)
                ShareLink(item: result).buttonStyle(.bordered)
            }
        }.padding(18).background(Color.indigo.opacity(0.10), in: RoundedRectangle(cornerRadius: 22))
    }
    private var compose: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    editor
                    if request != nil { ProgressView("Traduction…") }
                    if !message.isEmpty { Text(message).font(.callout) }
                    if !result.isEmpty { translated }
                    if choice.language == nil {
                        Text("Expressions").font(.headline)
                        ForEach(choice.phrases.keys.sorted(), id: \.self) { source in
                            Button(source) { input = source; editing = false }
                        }
                    } else if input.isEmpty {
                        Text("Réponses rapides").font(.headline)
                        ForEach(["Bonjour, comment puis-je vous aider ?", "Je vérifie votre commande.", "Merci pour votre patience !"], id: \.self) { phrase in
                            Button(phrase) { input = phrase }
                        }
                    }
                }.padding()
            }.scrollDismissesKeyboard(.interactively)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("TradClavier")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if editing { Button("OK") { editing = false } }
                }
            }
        }
        .onChange(of: input) { _, _ in clearResult() }
        .onChange(of: choice.id) { _, _ in clearResult() }
        .background {
            if let id = request, let target = choice.language {
                let text = input
                Color.clear
                    .translationTask(source: Destination.french, target: target) { session in
                        do {
                            let response = try await session.translate(text)
                            guard request == id else { return }
                            result = response.targetText
                        } catch {
                            guard request == id else { return }
                            message = error.localizedDescription
                        }
                        request = nil
                    }.id(id)
            }
        }
    }
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            compose.tabItem { Label("Traduire", systemImage: "translate") }.tag(0)
            NavigationStack {
                List {
                    ForEach(saved, id: \.self) { phrase in
                        Button(phrase) { input = phrase; tab = 0 }
                    }.onDelete { offsets in
                        var list = saved
                        list.remove(atOffsets: offsets)
                        save(list)
                    }
                }.overlay {
                    if saved.isEmpty {
                        ContentUnavailableView("Aucune réponse enregistrée", systemImage: "bookmark",
                            description: Text("Touche le marque-page dans Traduire pour conserver une réponse sur cet iPhone."))
                    }
                }.navigationTitle("Favoris")
            }.tabItem { Label("Favoris", systemImage: "bookmark") }.tag(1)
            Setup().tabItem { Label("Clavier", systemImage: "keyboard") }.tag(2)
        }.tint(.indigo)
    }
}
