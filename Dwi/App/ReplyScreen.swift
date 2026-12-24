import PhotosUI
import SwiftUI

struct ReplyScreen: View {
    @Binding var key: String
    @Binding var language: Lang
    @State private var context = ""
    @State private var photo: PhotosPickerItem?
    @State private var note = ""
    var body: some View {
        ScrollView {
            VStack(spacing:16) {
                HStack {
                    PhotosPicker(selection:$photo,matching:.images) { Label("Scanner",systemImage:"photo") }
                    Spacer()
                    PasteButton(payloadType:String.self) { context = $0.first ?? "" }
                }
                Text(note).font(.footnote)
                Picker("Répondre en",selection:$language) {
                    ForEach(Lang.allCases,id:\.self) { Text($0.rawValue).tag($0) }
                }
                Conversation(context:$context,key:$key,language:language,keyboard:false) { UIPasteboard.general.string = $0 }
            }.padding()
        }.navigationTitle("Répondre").task(id:photo) {
            guard let item = photo else { return }
            note = "Lecture sur l’iPhone…"
            do {
                guard let data = try await item.loadTransferable(type:Data.self) else { throw DwiError("Image inaccessible.") }
                let value = try await Scan.read(data)
                try Task.checkCancellation()
                context = value
                note = ""
            } catch { if !Task.isCancelled { note = error.localizedDescription } }
        }
    }
}
