import SwiftUI
import UserNotifications

struct AddWisdomView: View {
    // Developer override for testing wipe-day
    @AppStorage("devWipeDayOverride") private var devWipeDayOverride = false
    // For immediate deep-link on save:
    @Environment(\.openURL) private var openURL
    
    // MARK: – State
    @State private var wisdomText: String = ""
    @State private var errorMessage: String = ""
    @State private var showErrorAlert: Bool = false
    @FocusState private var editorFocused: Bool
    @StateObject private var dictation = Dictation()
    @ObservedObject private var compose = Compose.shared
    
    // ← NEW: track whether a save request is in flight
    @State private var isSaving: Bool = false
    
    private let maxChars = 1000
    
    /// Disable on the 1st of each month (MT)
    private var isWipeDay: Bool {
#if DEBUG
        if devWipeDayOverride { return true }
#endif
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "America/Denver")!
        return cal.component(.day, from: Date()) == 1
    }
    /// Posting is unlimited; the composer is always available.
    private var canSubmit: Bool { true }
    
    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            VStack(spacing: 20) {
#if DEBUG
                Button {
                    devWipeDayOverride.toggle()
                } label: {
                    Text(devWipeDayOverride ? "🚨 WIPE-DAY ON" : "wipe-day off")
                        .font(.caption2)
                        .foregroundColor(.yellow)
                }
#endif
                modeBadge
                contentArea
            }
            .padding()
            .readableColumn()
        }
        .onReceive(compose.$pending) { if $0 { startWriting() } }
        .onTapGesture { editorFocused = false }
        .alert(isPresented: $showErrorAlert) {
            Alert(
                title: Text("Error"),
                message: Text(errorMessage),
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    private var modeBadge: some View {
#if DEBUG
        Text("🛠️ DEBUG MODE")
            .font(.caption)
            .foregroundColor(.yellow)
#else
        EmptyView()
#endif
    }
    
    @ViewBuilder
    private var contentArea: some View {
        if isWipeDay {
            Text("Submissions are closed—check back tomorrow.\n\nToday is for remembering")
                .font(.custom("Palatino", size: 20))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
            
        } else {
            editorFormView
        }
    }
    
    
    private var editorFormView: some View {
        VStack(spacing: 16) {
            FilteredTextEditor(text: $wisdomText, focus: $editorFocused)
                .frame(height: 200)
                .padding(.horizontal)
            
            HStack(spacing: 20) {
                Button {
                    editorFocused = false
                    dictation.toggle(current: wisdomText, onText: { wisdomText = $0 }) {
                        errorMessage = $0
                        showErrorAlert = true
                    }
                } label: {
                    Image(systemName: dictation.isListening ? "mic.fill" : "mic")
                        .font(.title3)
                        .foregroundColor(dictation.isListening ? .red : .white)
                }
                .accessibilityLabel(dictation.isListening ? "Stop dictation" : "Dictate")
                QuoteScanButton { append($0) }
                Spacer()
                Text(wisdomText.count > maxChars ? "Cut \(wisdomText.count - maxChars) characters" : "\(wisdomText.count)/\(maxChars)")
                    .foregroundColor(wisdomText.count > maxChars ? .red : wisdomText.count > maxChars - 100 ? .yellow : .gray)
                    .font(.caption)
                    .monospacedDigit()
            }
            .padding(.horizontal)
            
            Button {
                attemptSaveWisdom()
            } label: {
                if isSaving {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .frame(width: 24, height: 24)
                } else {
                    Text("Save Wisdom")
                }
            }
            .disabled(
                !canSubmit
                || isWipeDay
                || wisdomText.tidied.isEmpty
                || wisdomText.count > maxChars
                || isSaving    // ← Prevent taps while already saving
            )
            .keyboardShortcut(.return, modifiers: .command)
            .foregroundColor(.white)
            .padding(.horizontal, 30)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white, lineWidth: 2)
            )
            
            Text("Entries expire at the end of the month; choose wisely.")
                .font(.custom("Palatino", size: 14))
                .foregroundColor(.yellow)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
    
    /// The tab switch has to land before the keyboard can come up.
    private func startWriting() {
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            editorFocused = true
            compose.pending = false
        }
    }

    private func append(_ text: String) {
        wisdomText = wisdomText.isEmpty ? text : wisdomText + "\n" + text
    }
    
    private func attemptSaveWisdom() {
        // ← Prevent double-fire
        guard !isSaving else { return }
        isSaving = true
        
        let dbExpiry = firstOfNextMonth()
        FirestoreService.shared.addWisdom(wisdomText, expiresAt: dbExpiry) { docID, error in
            DispatchQueue.main.async {
                // ← Clear saving flag immediately upon callback
                isSaving = false
                
                if let err = error {
                    errorMessage = "Failed to save wisdom: \(err.localizedDescription)"
                    showErrorAlert = true
                } else if let id = docID {
                    // ① tell the app we just posted new wisdom
                    NotificationCenter.default.post(
                        name: .didPostWisdom,
                        object: nil,
                        userInfo: ["postId": id]
                    )
                    // ② now deep-link into Repo as before
                    if let url = URL(string: "tmtl2://repository/\(id)") {
                        openURL(url)
                    }
                    wisdomText = ""
                }
                
                
            }
            
        }
    }
    
    private func firstOfNextMonth() -> Date {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "America/Denver")!
        var comps = cal.dateComponents([.year, .month], from: Date())
        if comps.month == 12 { comps.year! += 1; comps.month = 1 }
        else { comps.month! += 1 }
        comps.day = 1; comps.hour = 0; comps.minute = 0; comps.second = 0
        return cal.date(from: comps)!
    }
    
    
    
    
    struct AddWisdomView_Previews: PreviewProvider {
        static var previews: some View {
            AddWisdomView()
        }
    }
}
