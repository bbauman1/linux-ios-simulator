import SwiftUI
import UIKit
import Foundation

// A hardware keyboard in an app that has SwiftUI and UIKit: keyboardShortcut, onKeyPress, and what a UIKit field keeps.
private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
private let string = host("so_string", (@convention(c) (UnsafePointer<CChar>, Int) -> UnsafeMutableRawPointer).self)
private let sendKey = host("SIMHostKey", (@convention(c) (UnsafeMutableRawPointer) -> Void).self)
@MainActor let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
struct Field: UIViewRepresentable {
    func makeUIView(context: Context) -> UITextField { field }
    func updateUIView(_ uiView: UITextField, context: Context) {}
}
@MainActor var heard: [String] = [], set: (Int?) -> Void = { _ in }, show: (Bool) -> Void = { _ in }
struct Content: View {
    @FocusState private var focus: Int?
    @State private var text = ""
    @State private var isOpen = false
    var body: some View {
        VStack {
            Field().frame(height: 40)
            TextField("Name", text: $text).focused($focus, equals: 1).onSubmit { heard.append("submit \(text)") }
            Color.red.frame(height: 40).focusable().focused($focus, equals: 2).onKeyPress(.downArrow) { heard.append("down"); return .handled }
        }
        .background {
            Group {
                Button("") { heard.append("r") }.keyboardShortcut("r", modifiers: .command)
                Button("") { heard.append("up") }.keyboardShortcut(.upArrow, modifiers: [.command, .shift])
                Button("") { heard.append("plain") }.keyboardShortcut("p", modifiers: [])
            }.frame(width: 0, height: 0).opacity(0.001)
        }
        .sheet(isPresented: $isOpen) { Button("Done") { heard.append("done") }.keyboardShortcut(.defaultAction) }
        .onAppear { set = { focus = $0 }; show = { isOpen = $0 }; Task { await run() } }
    }
}
@MainActor func run() async {
    var failures = 0
    func turn() async { try? await Task.sleep(nanoseconds: 200_000_000) }
    func press(_ keys: String..., expect: [String], _ name: String) async {
        heard = []
        for key in keys { sendKey(string(key, key.utf8.count)) }
        await turn()
        if heard != expect { failures += 1; print("FAILED \(name): \(heard)") }
    }
    await turn()
    await press("command+r", "command+shift+up", "p", "command+x", expect: ["r", "up", "plain"], "shortcuts")
    set(1); await turn()
    await press("p", "a", "command+r", "return", expect: ["r", "submit Pa"], "typing in SwiftUI")
    set(2); await turn()
    await press("down", "up", "command+r", expect: ["down", "r"], "onKeyPress")
    set(nil); _ = field.becomeFirstResponder(); await turn()
    await press("p", "command+r", expect: ["r"], "typing in UIKit")
    if field.text != "P" { failures += 1; print("FAILED field: \(field.text ?? "")") }
    _ = field.resignFirstResponder(); show(true)
    for _ in 0..<5 { await turn() }
    await press("return", expect: ["done"], "the button of a sheet")
    print(failures == 0 ? "shortcuts: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
}
@main struct Test: App { var body: some Scene { WindowGroup { Content() } } }
