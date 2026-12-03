import SwiftUI

/// A pending "start writing" request (widget, menu, deep link), held until the composer takes it.
@MainActor
final class Compose: ObservableObject {
    static let shared = Compose()
    @Published var pending = false

    func open() {
        pending = true
        NotificationCenter.default.post(name: .switchToAddWisdomTab, object: nil)
    }
}
