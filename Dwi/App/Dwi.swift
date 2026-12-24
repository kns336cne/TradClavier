import SwiftUI

@main
struct DwiApp: App {
    var body: some Scene { WindowGroup { Home() } }
}

struct Home: View {
    @State private var from = Lang.fr
    @State private var to = Lang.ma
    @State private var input = ""
    @State private var output = ""
    @State private var key = ""
    @State private var error = ""
    @State private var busy = false
    @State private var copied = false
    @FocusState private var editing: Bool
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:18) {
                    HStack {
                        Image("Logo").resizable().frame(width:52,height:52).cornerRadius(14)
                        Text("Dwi").font(.largeTitle.bold())
                        Spacer()
                        NavigationLink("Expressions") {
                            List(Translator.pairs.indices,id:\.self) { i in
                                let pair = Translator.pairs[i]
                                VStack(alignment:.leading,spacing:6) {
                                    Text(pair.0).bold()
                                    Text(pair.1).foregroundStyle(.secondary)
                                }.textSelection(.enabled)
                            }.navigationTitle("Hors ligne")
                        }
                    }
                    NavigationLink { ReplyScreen(key:$key,language:$to) } label: { Label("Répondre à une conversation",systemImage:"bubble.left.and.bubble.right.fill").frame(maxWidth:.infinity) }.buttonStyle(.bordered)
                    VStack(spacing:16) {
                        Direction(from:$from,to:$to)
                        Divider()
                        TextField("Écris ton message…",text:$input,axis:.vertical)
                            .lineLimit(4...9).focused($editing).font(.title3)
                        HStack {
                            PasteButton(payloadType:String.self) { items in input = items.first ?? "" }
                            Spacer()
                            Button("Effacer") { input = "" }
                        }
                    }.padding().background(Color(uiColor:.secondarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:20))
                    Button {
                        editing = false
                        busy = true
                        error = ""
                        output = ""
                        copied = false
                        Task {
                            defer { busy = false }
                            do { output = try await Translator.run(input,from,to,key) }
                            catch { self.error = error.localizedDescription }
                        }
                    } label: {
                        Text(busy ? "Traduction…" : "Traduire").bold().frame(maxWidth:.infinity).padding(.vertical,8)
                    }.buttonStyle(.borderedProminent).disabled(input.isEmpty || busy)
                    if !error.isEmpty { Text(error).foregroundStyle(.red) }
                    if !output.isEmpty {
                        VStack(alignment:.leading,spacing:16) {
                            Text(output).font(.title3).textSelection(.enabled)
                            Button(copied ? "Copié ✓" : "Copier") {
                                UIPasteboard.general.string = output
                                copied = true
                            }.tint(.mint)
                        }.frame(maxWidth:.infinity,alignment:.leading).padding().foregroundColor(.white)
                            .background(Color(red:0.06,green:0.09,blue:0.68),in:RoundedRectangle(cornerRadius:20))
                    }
                    Text("31 expressions hors ligne. Avec une clé, les autres messages sont envoyés à OpenRouter et à son fournisseur lors de la traduction. Évite les données privées.").font(.footnote).foregroundStyle(.secondary)
                    SecureField("Clé OpenRouter pour cette session",text:$key)
                        .autocorrectionDisabled().textInputAutocapitalization(.never).textFieldStyle(.roundedBorder)
                    DisclosureGroup("Activer le clavier Dwi") {
                        Text("Réglages → Général → Clavier → Claviers → Ajouter un clavier → Dwi. Pour le mode en ligne, autorise l’accès complet puis colle ta clé dans le clavier avec 🔑. Tape ton message, traduis et vérifie avant insertion.").padding(.top,8)
                    }
                }.padding().disabled(busy)
            }.background(Color(uiColor:.systemGroupedBackground))
            .onChange(of:input) { _ in reset() }
            .onChange(of:from) { _ in reset() }
            .onChange(of:to) { _ in reset() }
        }
    }
    func reset() { output = ""; error = ""; copied = false }
}
