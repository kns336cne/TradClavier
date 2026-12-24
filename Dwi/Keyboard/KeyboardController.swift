import SwiftUI

final class KeyboardController: UIInputViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: Board(
            insert: { [weak self] in self?.textDocumentProxy.insertText($0) },
            document: { [weak self] in self?.textDocumentProxy.documentIdentifier },
            erase: { [weak self] in self?.textDocumentProxy.deleteBackward() },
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
    let document: () -> UUID?
    let erase: () -> Void
    let next: () -> Void
    let access: () -> Bool
    @State private var from = Lang.fr
    @State private var to = Lang.ma
    @State private var draft = ""
    @State private var result = ""
    @State private var status = ""
    @State private var key = ""
    @State private var busy = false
    @State private var page = 0
    @State private var shift = false
    @State private var locked = false
    @State private var lastShift = Date.distantPast
    @State private var mode = 3
    @State private var automatic: Task<Void,Never>?
    @State private var pending = false
    @State private var version = UUID()
    @State private var settings = false
    @Environment(\.colorScheme) var scheme
    private let layouts = [
        ["azertyuiop","qsdfghjklm","wxcvbn'"],
        ["1234567890","-/:;()€&@“",".,?!'"],
        ["[]{}#%^*+=","_\\|~<>$£¥•",".,?!'"]
    ]
    private let accents = ["a":"àâäæ","e":"éèêë","i":"îï","o":"ôöœ","u":"ùûü","c":"ç","y":"ÿ","n":"ñ"]
    var body: some View {
        VStack(spacing:6) {
            HStack(spacing:9) {
                Picker("Mode",selection:$mode) {
                    Text("ABC").tag(0)
                    Text("Auto").tag(3)
                    Text("Traduire").tag(1)
                    Text("Répondre").tag(2)
                }.pickerStyle(.segmented).disabled(busy || settings)
                Button { settings.toggle() } label: { Image(systemName:settings ? "xmark.circle.fill" : "gearshape") }.disabled(busy)
            }.padding(.horizontal,5)
            if settings {
                ScrollView {
                    Text("Hors dictionnaire, Auto envoie automatiquement chaque phrase après une pause ou ponctuation. Traduire envoie le brouillon à OpenRouter et à son fournisseur. Accès complet requis. Clé en mémoire seulement.").padding()
                    Button(key.isEmpty ? "Coller ma clé OpenRouter" : "Oublier ma clé") {
                        if !key.isEmpty { key = ""; settings = false }
                        else if access(), let value = UIPasteboard.general.string, value.hasPrefix("sk-or-") {
                            key = value
                            settings = false
                            status = ""
                        } else { status = "Vérifie l’accès complet et la clé copiée." }
                    }
                    Text(status)
                }
                Button("Changer de clavier",action:next)
            } else {
                if mode == 1 || mode == 2 { Direction(from:$from,to:$to).disabled(busy).font(.subheadline) }
                if mode == 2 {
                    ScrollView {
                        if access() {
                            Conversation(context:$draft,key:$key,language:to,keyboard:true) { message in
                                insert(message)
                                draft = ""
                                mode = 0
                            }
                        } else { Text("Active l’accès complet pour les réponses en ligne.") }
                    }.padding(.horizontal,6)
                    Button("Changer de clavier",action:next)
                } else {
                    if mode == 3 { autoBar }
                    if mode == 1 { translation.disabled(busy) }
                    keys.disabled(busy)
                }
            }
        }.padding(.horizontal,4).padding(.vertical,6)
        .background(scheme == .dark ? Color(white:0.13) : Color(red:0.82,green:0.84,blue:0.87))
        .onChange(of:draft) { _ in
            reset()
            if mode == 3 { schedule() }
        }
        .onChange(of:mode) { _ in stopAuto(); reset() }
        .onChange(of:settings) { _ in stopAuto() }
        .onDisappear { stopAuto() }
        .onChange(of:from) { _ in reset() }.onChange(of:to) { _ in reset() }
    }

    var autoBar: some View {
        HStack {
            VStack(alignment:.leading,spacing:2) {
                Text(pending ? "FR → Darija · en cours…" : "FR → Darija · pause de 2 s")
                    .font(.caption2.bold())
                Text(!status.isEmpty ? status : draft.isEmpty ? "Écris ici · hors dictionnaire, envoi à l’IA si clé active" : draft)
                    .font(.footnote).lineLimit(2).truncationMode(.head)
            }.frame(maxWidth:.infinity,alignment:.leading)
            if !draft.isEmpty {
                Button { if pending { stopAuto() } else { schedule() } } label: {
                    Image(systemName:pending ? "pause.circle" : "arrow.clockwise.circle")
                }.accessibilityLabel(pending ? "Suspendre" : "Relancer")
                Button { stopAuto(); draft = "" } label: { Image(systemName:"xmark.circle.fill") }
                    .accessibilityLabel("Effacer")
            }
        }.padding(.horizontal,6).frame(height:52)
    }
    func stopAuto() {
        version = UUID()
        automatic?.cancel()
        automatic = nil
        pending = false
    }
    func schedule() {
        stopAuto()
        let id = version
        let text = draft.trimmingCharacters(in:.whitespacesAndNewlines)
        guard mode == 3, !settings, text.contains(where: { $0.isLetter || $0.isNumber }) else { return }
        let fast = text.last.map { ".!?…".contains($0) } == true || draft.hasSuffix("\n")
        guard let field = document() else { return }
        let token = access() ? key : ""
        pending = true
        status = ""
        automatic = Task { @MainActor in
            defer { if version == id { pending = false } }
            do {
                try await Task.sleep(nanoseconds:fast ? 500_000_000 : 2_000_000_000)
                guard field == document(), version == id, mode == 3, !settings else { return }
                let output = try await Translator.run(text,.fr,.ma,token)
                try Task.checkCancellation()
                guard field == document(), version == id, mode == 3, !settings,
                      draft.trimmingCharacters(in:.whitespacesAndNewlines) == text else { return }
                insert(output + " ")
                draft = ""
            } catch {
                if version == id && !Task.isCancelled { status = error.localizedDescription }
            }
        }
    }

    var translation: some View {
        HStack(spacing:8) {
            Button {
                if access() { draft = UIPasteboard.general.string ?? "" }
                else { status = "Accès complet requis pour coller." }
            } label: { Image(systemName:"doc.on.clipboard") }
            ScrollView {
                Text(!status.isEmpty ? status : !result.isEmpty ? result : draft.isEmpty ? "Brouillon…" : draft)
                    .frame(maxWidth:.infinity,alignment:.leading)
            }.frame(height:40)
            Button { draft = ""; reset() } label: { Image(systemName:"xmark.circle.fill") }
            Button(busy ? "…" : result.isEmpty ? "Traduire" : "Insérer") {
                if !result.isEmpty {
                    insert(result)
                    draft = ""
                    return
                }
                reset()
                busy = true
                Task {
                    defer { busy = false }
                    do { result = try await Translator.run(draft,from,to,access() ? key : "") }
                    catch { status = error.localizedDescription }
                }
            }.buttonStyle(.borderedProminent).disabled(draft.isEmpty)
        }.font(.footnote).padding(.horizontal,4)
    }

    var keys: some View {
        GeometryReader { area in
            let unit = (area.size.width - 45) / 10
            VStack(spacing:9) {
                ForEach(0..<3,id:\.self) { row in
                    HStack(spacing:5) {
                        if row == 2 {
                            if page == 0 {
                                Button {
                                    let now = Date()
                                    if locked { locked = false; shift = false }
                                    else if now.timeIntervalSince(lastShift) < 0.35 { locked = true; shift = true }
                                    else { shift.toggle() }
                                    lastShift = now
                                } label: { Image(systemName:locked ? "capslock.fill" : shift ? "shift.fill" : "shift") }
                                .buttonStyle(Cap(special:!shift)).frame(width:unit * 1.4)
                            } else {
                                Button(page == 1 ? "#+=" : "123") { page = 3 - page }
                                    .buttonStyle(Cap(special:true)).frame(width:unit * 1.6)
                            }
                            Spacer(minLength:0)
                        }
                        ForEach(Array(layouts[page][row]),id:\.self) { c in
                            letter(String(c)).frame(width:row == 2 && page != 0 ? unit * 1.2 : unit)
                        }
                        if row == 2 {
                            Spacer(minLength:0)
                            Button {
                                if mode == 0 { erase() }
                                else if !draft.isEmpty { draft.removeLast() }
                            } label: { Image(systemName:"delete.left") }
                            .buttonStyle(Cap(special:true)).frame(width:unit * 1.4)
                        }
                    }
                }
                HStack(spacing:5) {
                    Button(page == 0 ? "123" : "ABC") { page = page == 0 ? 1 : 0 }
                        .buttonStyle(Cap(special:true)).frame(width:unit * 1.5)
                    Button(action:next) { Image(systemName:"globe") }
                        .buttonStyle(Cap(special:true)).frame(width:unit * 1.35)
                    Button("espace") { type(" "); page = 0 }.buttonStyle(Cap())
                    Button { type("\n") } label: { Image(systemName:"return") }
                        .buttonStyle(Cap(special:true)).frame(width:unit * 2.3)
                }.font(.body)
            }
        }
    }

    @ViewBuilder func letter(_ value: String) -> some View {
        let title = shift ? value.uppercased() : value
        let keyView = Button(title) { type(title) }.font(.system(size:22)).buttonStyle(Cap())
        if let options = accents[value] {
            keyView.contextMenu {
                ForEach(Array(options),id:\.self) { c in
                    let variant = shift ? String(c).uppercased() : String(c)
                    Button(variant) { type(variant) }
                }
            }
        } else { keyView }
    }
    func type(_ value: String) {
        if mode == 0 { insert(value) } else { draft += value }
        if !locked { shift = false }
        lastShift = .distantPast
    }
    func reset() { result = ""; status = "" }
}

private struct Cap: ButtonStyle {
    var special = false
    @Environment(\.colorScheme) var scheme
    func makeBody(configuration: Configuration) -> some View {
        let normal = scheme == .dark ? Color(white:0.32) : Color.white
        let control = scheme == .dark ? Color(white:0.22) : Color(red:0.67,green:0.70,blue:0.75)
        return configuration.label.foregroundColor(.primary)
            .frame(maxWidth:.infinity,maxHeight:.infinity)
            .background((configuration.isPressed != special ? control : normal),in:RoundedRectangle(cornerRadius:6))
            .contentShape(Rectangle()).shadow(color:.black.opacity(0.24),radius:0.4,y:1)
    }
}
