import UIKit
import SwiftUI
import Translation

final class KeyboardController: UIInputViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let child = UIHostingController(rootView: Keys(selection: { [weak self] in self?.textDocumentProxy.selectedText }, insert: { [weak self] in
            self?.textDocumentProxy.insertText($0)
        }, erase: { [weak self] in self?.textDocumentProxy.deleteBackward() },
        next: { [weak self] in self?.advanceToNextInputMode() }))
        addChild(child)
        child.view.backgroundColor = .clear
        child.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(child.view)
        let height = view.heightAnchor.constraint(equalToConstant: 302)
        height.priority = .defaultHigh
        NSLayoutConstraint.activate([height,
            child.view.topAnchor.constraint(equalTo: view.topAnchor),
            child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)])
        child.didMove(toParent: self)
    }
}

struct Keys: View {
    let selection: () -> String?
    let insert: (String) -> Void
    let erase: () -> Void
    let next: () -> Void
    @Environment(\.colorScheme) private var theme
    @State private var choice = Destination(id: "en", language: .init(identifier: "en"))
    @State private var draft = ""
    @State private var output = ""
    @State private var notice = ""
    @State private var upper = true
    @State private var checker = UITextChecker()
    @State private var undo: String?
    @State private var original: String?
    @State private var candidates: [String] = []
    @State private var correction = true
    @State private var lastSpace: Date = .distantPast
    @State private var page = 0
    @State private var pending = false
    @State private var revision = UUID()
    @State private var ready: UUID?
    private var dark: Bool { theme == .dark }
    private var face: Color { dark ? Color(white: 0.39) : .white }
    private var special: Color { dark ? Color(white: 0.24) : Color(white: 0.71) }
    private let accents = ["a":"àâäæ", "e":"éèêë", "c":"ç", "i":"îï", "o":"ôöœ", "u":"ùûü", "y":"ÿ", "n":"ñ"]
    private var rows: [String] {
        switch page {
        case 1: return ["1234567890", "-/:;()€&@“", ".,?!'’"]
        case 2: return ["[]{}#%^*+=", "_\\|~<>$£¥•", ".,?!'\""]
        default: return ["azertyuiop", "qsdfghjklm", "wxcvbn'"]
        }
    }

    private func refresh() {
        revision = UUID()
        ready = nil
        pending = false
        output = ""
        notice = ""
        guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if choice.language == nil {
            output = Darija.lookup(draft, in: choice.phrases) ?? ""
            if output.isEmpty { notice = "Voir les expressions →" }
        }
    }
    private var word: String {
        let token = draft.split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? ""
        guard draft.last?.isLetter == true, token.allSatisfy({ $0.isLetter }) else { return "" }
        return token
    }
    private func suggestions(_ value: String, complete: Bool) -> [String] {
        guard value.count >= 2, value.count <= 30, value != value.uppercased() else { return [] }
        let range = NSRange(value.startIndex..<value.endIndex, in: value)
        let lang = "fr_FR"
        let bad = checker.rangeOfMisspelledWord(in: value, range: range, startingAt: 0,
                                                wrap: false, language: lang)
        var options: [String] = []
        if bad.location == 0 && bad.length == range.length {
            options = checker.guesses(forWordRange: range, in: value, language: lang) ?? []
        }
        if complete && options.count < 3 {
            options += checker.completions(forPartialWordRange: range, in: value, language: lang) ?? []
        }
        var result: [String] = []
        for option in options where option != value && !result.contains(option) {
            result.append(option)
            if result.count == 3 { break }
        }
        return result
    }
    private func type(_ text: String) {
        undo = nil
        let now = Date()
        if text == " ", draft.hasSuffix(" "), now.timeIntervalSince(lastSpace) < 0.38,
           draft.dropLast().last?.isLetter == true {
            draft.removeLast()
            draft += ". "
            upper = true
            lastSpace = .distantPast
        } else {
            if correction && [" ", ".", ",", "!", "?"].contains(text) {
                let w = word
                if w.count >= 4, let fix = suggestions(w, complete: false).first,
                   w.lowercased().difference(from: fix.lowercased()).count <= 2 {
                    undo = draft
                    draft = String(draft.dropLast(w.count)) + fix
                }
            }
            draft += upper ? text.uppercased() : text
            upper = text == " " && draft.dropLast().last.map { ".!?".contains($0) } == true
            lastSpace = text == " " ? now : .distantPast
        }
        refresh()
    }
    private func backspace() {
        if let prior = undo { draft = prior; undo = nil }
        else if draft.isEmpty { return }
        else { draft.removeLast() }
        upper = draft.isEmpty
        if draft.isEmpty { original = nil }
        refresh()
    }
    private func reset() {
        draft = ""
        original = nil
        undo = nil
        upper = true
        page = 0
        refresh()
    }
    private func commit() {
        guard !output.isEmpty else { return }
        if let original, selection() != original {
            pending = false
            notice = "Sélection modifiée · resélectionne ton texte"
            output = ""
            ready = nil
            revision = UUID()
            return
        }
        insert(output)
        reset()
    }

    private func key(_ label: String, icon: Bool = false, color: Color? = nil,
                     size: CGFloat = 23, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if icon { Image(systemName: label) }
                else { Text(label).lineLimit(1).minimumScaleFactor(0.7) }
            }
            .font(.system(size: size))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }.buttonStyle(KeyStyle(fill: color ?? face))
    }
    private func letters(_ row: String) -> some View {
        ForEach(Array(row), id: \.self) { ch in
            let s = String(ch)
            let button = key(upper ? s.uppercased() : s) { type(s) }
            if let variants = accents[s] {
                button.contextMenu {
                    ForEach(Array(variants), id: \.self) { v in
                        Button(upper ? String(v).uppercased() : String(v)) { type(String(v)) }
                    }
                }
            } else { button }
        }
    }
    private var phrases: some View {
        Menu {
            let prefix = Darija.normalized(draft)
            let matches = choice.phrases.keys.filter { Darija.normalized($0).hasPrefix(prefix) }.sorted()
            ForEach(matches.isEmpty ? choice.phrases.keys.sorted() : matches, id: \.self) { phrase in
                Button(phrase) { undo = nil; draft = phrase; upper = false; refresh() }
            }
        } label: {
            Image(systemName: "text.bubble").frame(width: 36, height: 40)
        }.accessibilityLabel("Expressions")
    }
    private var bar: some View {
        HStack(spacing: 7) {
            LanguageMenu(choice: $choice)
                .font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: 118)
                .onChange(of: choice.id) { _, _ in refresh() }
            Divider().frame(height: 27)
            VStack(alignment: .leading, spacing: 2) {
                Text(draft.isEmpty ? "Écris en français" : draft)
                    .font(.system(size: 15)).lineLimit(1).truncationMode(.head)
                Text(!output.isEmpty ? output : !notice.isEmpty ? notice :
                     draft.isEmpty ? (choice.language == nil ? "Expressions rapides" : "Traduction automatique") : "Traduction…")
                    .font(.system(size: 12, weight: .medium)).lineLimit(2)
                    .foregroundStyle(output.isEmpty ? Color.secondary : Color.accentColor)
            }.frame(maxWidth: .infinity, alignment: .leading)
            if choice.language == nil { phrases }
            else if !notice.isEmpty {
                Button { refresh() } label: { Image(systemName: "arrow.clockwise") }
            }
        }.padding(.horizontal, 7).frame(height: 51)
    }
    private var strip: some View {
        HStack(spacing: 0) {
            Menu {
                Button("Effacer dans le message") { erase() }.disabled(!draft.isEmpty)
                Toggle("Correction française", isOn: $correction)
                Button("Insérer le français") {
                    if original == nil || selection() == original {
                        insert(draft)
                        reset()
                    }
                }.disabled(draft.isEmpty)
                Button("Effacer le brouillon", role: .destructive) { reset() }
            } label: { Image(systemName: "ellipsis.circle").frame(width: 40, height: 36) }
            if draft.isEmpty {
                Button("Traduire la sélection") {
                    guard let text = selection(), !text.isEmpty else {
                        notice = "Sélectionne le texte dans Discord"
                        return
                    }
                    original = text
                    draft = text
                    upper = false
                    refresh()
                }.frame(maxWidth: .infinity)
                Button("EN") { choice = Destination(id: "en", language: .init(identifier: "en")) }
                    .frame(width: 44)
                Button("Darija") { choice = .latin }.frame(width: 62)
            } else {
                if undo != nil {
                    Button("Annuler") { backspace() }.padding(.horizontal, 6)
                }
                if candidates.isEmpty {
                    Text(original == nil ? "Insérer dans le message" : "Remplacer la sélection")
                        .foregroundStyle(.secondary).frame(maxWidth: .infinity)
                } else {
                    ForEach(candidates, id: \.self) { item in
                        Divider().frame(height: 17)
                        Button(item) {
                            undo = draft
                            draft = String(draft.dropLast(word.count)) + item + " "
                            upper = false
                            refresh()
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }.font(.system(size: 14, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
            .frame(height: 36)
            .task(id: draft) {
                candidates = []
                let current = word
                guard !current.isEmpty else { return }
                try? await Task.sleep(for: .milliseconds(65))
                if !Task.isCancelled && current == word {
                    candidates = suggestions(current, complete: true)
                }
            }
    }
    private var bottom: some View {
        HStack(spacing: 0) {
            key(page == 0 ? "123" : "ABC", color: special, size: 17) {
                page = page == 0 ? 1 : 0
                upper = false
            }.frame(width: 54)
            key("globe", icon: true, color: special, size: 20, action: next).frame(width: 44)
            key("espace", size: 16) { type(" "); page = 0 }
            key(".", size: 23) { type(".") }.frame(width: 35)
            key(pending ? "…" : "Insérer",
                color: output.isEmpty && (draft.isEmpty || !notice.isEmpty) ? special : .blue,
                size: 15) {
                if !output.isEmpty { commit() }
                else if !draft.isEmpty && notice.isEmpty && choice.language != nil {
                    pending = true
                }
            }.foregroundStyle(.white).frame(width: 76).accessibilityLabel("Insérer la traduction")
        }
    }
    var body: some View {
        VStack(spacing: 0) {
            bar
            strip
            HStack(spacing: 0) { letters(rows[0]) }
            HStack(spacing: 0) { letters(rows[1]) }
            HStack(spacing: 0) {
                key(page == 0 ? (upper ? "shift.fill" : "shift") : (page == 1 ? "#+=" : "123"),
                    icon: page == 0, color: special, size: 18) {
                    if page == 0 { upper.toggle() } else { page = page == 1 ? 2 : 1 }
                }.frame(width: 49)
                letters(rows[2])
                key("delete.left", icon: true, color: special, size: 20, action: backspace)
                    .buttonRepeatBehavior(.enabled).frame(width: 49)
            }
            bottom
        }.padding(.horizontal, 1).padding(.bottom, 3)
        .background(dark ? Color(white: 0.15) : Color(red: 0.82, green: 0.84, blue: 0.87))
        .task(id: revision) { await prepare(revision) }
        .background {
            if let token = ready, let target = choice.language {
                let input = draft
                Color.clear.frame(width: 1, height: 1)
                    .translationTask(source: Destination.french, target: target) { session in
                        do {
                            let result = try await session.translate(input)
                            guard token == revision, !Task.isCancelled else { return }
                            output = result.targetText
                            if pending { commit() }
                        } catch {
                            guard token == revision, !Task.isCancelled else { return }
                            notice = "Erreur " + String((error as NSError).code) + " · Réessaie dans l’app"
                            pending = false
                        }
                    }.id(token)
            }
        }
        .onDisappear { reset() }
    }
    @MainActor private func prepare(_ token: UUID) async {
        guard notice.isEmpty, let target = choice.language,
              !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        try? await Task.sleep(for: .milliseconds(260))
        guard token == revision, !Task.isCancelled else { return }
        let status = await LanguageAvailability().status(from: Destination.french, to: target)
        guard token == revision, !Task.isCancelled else { return }
        if status == .installed { ready = token }
        else {
            pending = false
            notice = status == .supported ? "À télécharger dans TradClavier" : "Paire indisponible sur cet iPhone"
        }
    }
}

private struct KeyStyle: ButtonStyle {
    let fill: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color.gray : fill,
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(0.23), radius: 0, y: 1)
            .padding(.horizontal, 2.6).padding(.vertical, 5)
            .contentShape(Rectangle())
    }
}
