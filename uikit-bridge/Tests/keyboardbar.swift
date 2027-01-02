import SwiftUI
import UIKit

// A UIKit field with a bar of its own above the keyboard, in a page with a SwiftUI toolbar for the keyboard: only one of them shows.
struct Field: UIViewRepresentable {
    let view: UITextField
    func makeUIView(context: Context) -> UITextField { view }
    func updateUIView(_ uiView: UITextField, context: Context) {}
}
@MainActor let plain = UITextField(), own = UITextField()
@MainActor var isShown = false
struct Content: View {
    var body: some View {
        NavigationStack {
            VStack { Field(view: plain).frame(height: 40); Field(view: own).frame(height: 40) }
                .toolbar { ToolbarItemGroup(placement: .keyboard) { Text("ours").onAppear { isShown = true }.onDisappear { isShown = false } } }
        }
        .onAppear { Task { await run() } }
    }
}
@MainActor func run() async {
    var failures = 0
    func check(_ name: String, _ ok: Bool) { if !ok { failures += 1; print("FAILED \(name): \(isShown)") } }
    func turn() async { try? await Task.sleep(nanoseconds: 900_000_000) }
    own.inputAccessoryView = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
    await turn(); check("nothing at first", !isShown)
    _ = plain.becomeFirstResponder(); await turn(); check("the page's bar", isShown)
    _ = own.becomeFirstResponder(); await turn(); check("the field's own bar", !isShown && own.isFirstResponder)
    _ = plain.becomeFirstResponder(); await turn(); check("the page's again", isShown)
    _ = plain.resignFirstResponder(); await turn(); check("none without a keyboard", !isShown)
    print(failures == 0 ? "keyboardbar: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
}
@main struct Test: App { var body: some Scene { WindowGroup { Content() } } }
