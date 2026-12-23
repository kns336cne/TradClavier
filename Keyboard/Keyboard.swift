import UIKit
import SwiftUI
import Translation

final class KeyboardController: UIInputViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let child = UIHostingController(rootView: Keys(insert: { [weak self] in
            self?.textDocumentProxy.insertText($0)
        }, erase: { [weak self] in self?.textDocumentProxy.deleteBackward() },
        next: { [weak self] in self?.advanceToNextInputMode() }))
        addChild(child)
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
    let insert: (String) -> Void
    let erase: () -> Void
    let next: () -> Void
    @State private var draft = ""
    @State private var upper = false
    @State private var numbers = false
    @State private var busy = false
    @State private var failed = false
    @State private var choice = Destination(id: "en", language: .init(identifier: "en"))
    @State private var config: TranslationSession.Configuration?
    private var rows: [String] {
        numbers ? ["1234567890", "@#€$%&*-+/", "():;!?.,'=", "[]_«»£<>"] :
            ["azertyuiop", "qsdfghjklm", "wxcvbn'.,?", "éèàçùêâôîë"]
    }
    func key(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).lineLimit(1).minimumScaleFactor(0.65)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 6))
        }.buttonStyle(.plain)
    }
    var body: some View {
        VStack(spacing: 5) {
            Text(failed ? (choice.language == nil ? "Expression inconnue. Efface le texte puis ouvre Phrases." : "Prépare les langues dans TradClavier puis réessaie.") :
                    (draft.isEmpty ? "Écris ici en français…" : draft))
                .font(.subheadline).lineLimit(2).truncationMode(.head)
                .frame(maxWidth: .infinity, alignment: .leading).frame(height: 39)
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(Array(row), id: \.self) { letter in
                        key(String(upper ? Character(String(letter).uppercased()) : letter)) {
                            draft += upper ? String(letter).uppercased() : String(letter)
                            upper = false
                            failed = false
                        }
                    }
                }
            }
            HStack(spacing: 4) {
                key("🌐", action: next).frame(width: 40)
                key(numbers ? "ABC" : "123") { numbers.toggle() }.frame(width: 46)
                key(upper ? "⬆" : "⇧") { upper.toggle() }.frame(width: 40)
                key("espace") { draft += " " }
                key("⌫") {
                    failed = false
                    if draft.isEmpty { erase() } else { draft.removeLast() }
                }.frame(width: 52)
            }
            HStack {
                LanguageMenu(choice: $choice)
                    .onChange(of: choice.id) { _, _ in config = nil; failed = false }
                if choice.language == nil {
                    Menu("Phrases") {
                        ForEach(Darija.phrases.keys.sorted(), id: \.self) { phrase in
                            Button(phrase) { draft = phrase; failed = false }
                        }
                    }.disabled(!draft.isEmpty)
                }
                Button {
                guard let target = choice.language else {
                    if let output = Darija.translate(draft) {
                        insert(output)
                        draft = ""
                        failed = false
                    } else { failed = true }
                    return
                }
                busy = true
                failed = false
                if config == nil {
                    config = .init(source: .init(identifier: "fr"), target: target)
                } else { config?.invalidate() }
            } label: {
                Text(busy ? "Traduction…" : "Insérer").bold().frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).tint(.indigo)
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }.font(.subheadline)
        }.padding(5).background(Color(uiColor: .systemGroupedBackground))
        .disabled(busy)
        .onDisappear { draft = ""; busy = false; config = nil; failed = false }
        .translationTask(config) { session in
            guard busy else { return }
            defer { busy = false }
            do {
                let result = try await session.translate(draft)
                try Task.checkCancellation()
                insert(result.targetText)
                draft = ""
            } catch { failed = true }
        }
    }
}
