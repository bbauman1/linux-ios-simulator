import SwiftUI

// What an app sets must be there after it was stopped and started again: at once, and also what it saves as it leaves the screen.
@main
struct SavingApp: App {
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup { SavingView() }
            .onChange(of: phase) { _, new in
                guard new == .background else { return }
                UserDefaults.standard.set(UserDefaults.standard.integer(forKey: "left") + 1, forKey: "left")
                try? "left".write(to: note, atomically: true, encoding: .utf8)
            }
    }
}

let note = URL.documentsDirectory.appending(path: "left.txt")

struct SavingView: View {
    @AppStorage("count") private var count = 0
    private let left = UserDefaults.standard.integer(forKey: "left")
    private let file = FileManager.default.fileExists(atPath: note.path) ? "yes" : "no"

    var body: some View {
        VStack(spacing: 24) {
            Text("count \(count), left \(left), file \(file)")
            Button("Add") { count += 1 }
        }
    }
}
