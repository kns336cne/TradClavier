import SwiftUI
import UniformTypeIdentifiers

final class ShareController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let provider = (extensionContext?.inputItems.first as? NSExtensionItem)?.attachments?.first
        let host = UIHostingController(rootView: ShareScreen(provider:provider) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems:nil)
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent:self)
    }
}
struct ShareScreen: View {
    let provider: NSItemProvider?
    let close: () -> Void
    @State private var context = ""
    @State private var key = ""
    @State private var status = "Lecture locale…"
    @State private var language = Lang.ma
    var body: some View {
        VStack {
            HStack { Text("Dwi").font(.title.bold()); Spacer(); Button("Fermer",action:close) }
            ScrollView {
                Text(status)
                Picker("Langue",selection:$language) {
                    ForEach(Lang.allCases,id:\.self) { Text($0.rawValue).tag($0) }
                }
                Conversation(context:$context,key:$key,language:language,keyboard:false) { UIPasteboard.general.string = $0 }
            }
        }.padding().onAppear {
            guard let provider = provider else { status = "Image manquante."; return }
            provider.loadDataRepresentation(forTypeIdentifier:UTType.image.identifier) { data,_ in
                Task { @MainActor in
                    guard let data = data else { status = "Image inaccessible."; return }
                    do { context = try await Scan.read(data); status = "" }
                    catch { status = error.localizedDescription }
                }
            }
        }
    }
}
