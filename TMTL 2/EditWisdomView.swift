import SwiftUI

/// Fix a typo in your own live post.
struct EditWisdomView: View {
    let entry: WisdomEntry
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var errorMessage: String?
    @State private var isSaving = false
    @FocusState private var focused: Bool

    init(entry: WisdomEntry) {
        self.entry = entry
        _text = State(initialValue: entry.text)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button("Cancel") { dismiss() }.foregroundColor(.gray)
                Spacer()
                Text("Edit wisdom").font(.custom("Palatino", size: 20)).foregroundColor(.white)
                Spacer()
                Button("Save", action: save)
                    .bold()
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(isSaving || text.tidied.isEmpty || text.count > 1000)
            }
            .tint(.white)
            FilteredTextEditor(text: $text, focus: $focused)
                .frame(maxHeight: 260)
            Text(errorMessage ?? "\(text.count)/1000")
                .font(.caption)
                .foregroundColor(errorMessage == nil && text.count <= 1000 ? .gray : .red)
            Spacer()
        }
        .padding()
        .readableColumn()
        .background(Color.black.ignoresSafeArea())
        .onAppear { focused = true }
    }

    private func save() {
        isSaving = true
        FirestoreService.shared.editWisdom(entry.id, text: text) { error in
            isSaving = false
            if let error { errorMessage = "Couldn't save: \(error.localizedDescription)" } else { dismiss() }
        }
    }
}
