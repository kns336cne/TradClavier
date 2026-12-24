import SwiftUI

final class KeyboardController: UIInputViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: Board(
            insert: { [weak self] in self?.textDocumentProxy.insertText($0) },
            next: { [weak self] in self?.advanceToNextInputMode() },
            access: { [weak self] in self?.hasFullAccess == true }
        ))
        addChild(host)
        let panel = host.view!
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)
        let height = view.heightAnchor.constraint(equalToConstant:340)
        height.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([height,panel.topAnchor.constraint(equalTo:view.topAnchor),
            panel.bottomAnchor.constraint(equalTo:view.bottomAnchor),panel.leadingAnchor.constraint(equalTo:view.leadingAnchor),
            panel.trailingAnchor.constraint(equalTo:view.trailingAnchor)])
        host.didMove(toParent:self)
    }
}

struct Board: View {
    let insert: (String) -> Void
    let next: () -> Void
    let access: () -> Bool
    @State private var from = Lang.fr
    @State private var to = Lang.ma
    @State private var draft = ""
    @State private var result = ""
    @State private var status = ""
    @State private var key = ""
    @State private var busy = false
    @State private var symbols = false
    @State private var replying = false
    @State private var settings = false
    var body: some View {
        VStack(spacing:5) {
            HStack {
                Button(action:next) { Image(systemName:"globe") }
                Direction(from:$from,to:$to).disabled(busy)
                Button("🔑") { settings.toggle() }.disabled(busy)
            }
            if !settings { Button(replying ? "Retour au brouillon" : "✨ Répondre") { replying.toggle() }.disabled(busy) }
            if replying && !settings {
                if access() {
                    ScrollView {
                        Conversation(context:$draft,key:$key,language:to,keyboard:true) { message in
                            insert(message); draft = ""; replying = false
                        }
                    }
                } else { Text("Active l’accès complet pour les réponses en ligne.") }
            } else if settings {
                Text("Hors dictionnaire, Traduire envoie le brouillon à OpenRouter et son fournisseur. Accès complet requis. Clé en mémoire seulement.").font(.footnote)
                Button(key.isEmpty ? "Coller ma clé OpenRouter" : "Oublier ma clé") {
                    if !key.isEmpty { key = ""; settings = false }
                    else if access(), let value = UIPasteboard.general.string, value.hasPrefix("sk-or-") {
                        key = value
                        settings = false
                    } else { status = "Vérifie l’accès complet et la clé copiée." }
                }
                Text(status)
                Button("Retour") { settings = false; status = "" }
            } else {
                ScrollView {
                    Text(!status.isEmpty ? status : !result.isEmpty ? result : draft.isEmpty ? "Écris ici avant d’insérer…" : draft)
                        .frame(maxWidth:.infinity,alignment:.leading)
                }.frame(minHeight:38).padding(5).background(Color.secondary.opacity(0.1)).cornerRadius(8)
                VStack(spacing:5) {
                    ForEach(symbols ? ["1234567890","éèàçùâêîôû","?!.,'-@:/"] : ["azertyuiop","qsdfghjklm","wxcvbn'?!"],id:\.self) { row in
                        HStack(spacing:4) {
                            ForEach(Array(row),id:\.self) { c in
                                Button { draft.append(c) } label: {
                                    Text(String(c)).frame(maxWidth:.infinity,maxHeight:.infinity)
                                        .background(Color(uiColor:.secondarySystemBackground)).cornerRadius(5)
                                }
                            }
                        }
                    }
                    HStack {
                        Button(symbols ? "ABC" : "123") { symbols.toggle() }
                        Button("Espace") { draft += " " }.frame(maxWidth:.infinity)
                        Button("⌫") { if !draft.isEmpty { draft.removeLast() } }
                        Button("Effacer") { draft = ""; reset() }
                    }.frame(height:30)
                    HStack {
                        Button("Coller") {
                            if access() { draft = UIPasteboard.general.string ?? "" }
                            else { status = "Accès complet requis pour coller." }
                        }
                        Button(busy ? "…" : "Traduire") {
                            busy = true
                            reset()
                            Task {
                                defer { busy = false }
                                do { result = try await Translator.run(draft,from,to,access() ? key : "") }
                                catch { status = error.localizedDescription }
                            }
                        }.buttonStyle(.borderedProminent).disabled(draft.isEmpty)
                        Button(result.isEmpty ? "Insérer texte" : "Insérer trad.") {
                            insert(result.isEmpty ? draft : result)
                            draft = ""
                            reset()
                        }.disabled(draft.isEmpty)
                    }.font(.subheadline)
                }.disabled(busy)
            }
        }.padding(6).onChange(of:draft) { _ in reset() }
        .onChange(of:from) { _ in reset() }.onChange(of:to) { _ in reset() }
    }
    func reset() { result = ""; status = "" }
}
