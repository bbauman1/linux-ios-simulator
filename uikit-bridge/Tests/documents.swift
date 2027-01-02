// Undo, documents and key presses from Swift.
import Foundation
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
private let string = host("so_string", (@convention(c) (UnsafePointer<CChar>, Int) -> UnsafeMutableRawPointer).self)
private let sendKey = host("SIMHostKey", (@convention(c) (UnsafeMutableRawPointer) -> Void).self), sendText = host("SIMHostType", (@convention(c) (UnsafeMutableRawPointer) -> Void).self)
func key(_ k: String) { sendKey(string(k, k.utf8.count)) }
func type(_ t: String) { sendText(string(t, t.utf8.count)) }

final class Editor: UIView {
    let inner = UITextView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
    override init(frame: CGRect) { super.init(frame: frame); addSubview(inner) }
    required init?(coder: NSCoder) { nil }
    override var undoManager: UndoManager? { inner.undoManager }
}
final class Note: UIDocument {
    var text = ""
    struct Bad: Error {}
    override func contents(forType typeName: String) throws -> Any { if text == "bad" { throw Bad() }; return Data(text.utf8) }
    override func load(fromContents contents: Any, ofType typeName: String?) throws { text = String(decoding: contents as! Data, as: UTF8.self) }
    override func handleError(_ error: Error, userInteractionPermitted: Bool) { errors += 1 }
    var errors = 0
    func change(_ to: String) {
        let old = text
        undoManager.registerUndo(withTarget: self) { $0.change(old) }
        text = to
    }
}
final class Page: UIViewController {
    var keys: [String] = [], commands = 0
    let own = UndoManager(), field = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 40))
    var useOwn = false
    override var undoManager: UndoManager? { useOwn ? own : super.undoManager }
    override func viewDidLoad() { view.addSubview(field) }
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for p in presses { if let k = p.key { keys.append("\(k.keyCode.rawValue) \(k.charactersIgnoringModifiers) \(k.modifierFlags.contains(.shift))") } }
        super.pressesBegan(presses, with: event)
    }
    override var keyCommands: [UIKeyCommand]? { [UIKeyCommand(input: "s", modifierFlags: .command, action: #selector(save))] }
    @objc func save() { commands += 1 }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    let page = Page()
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = page
        window!.makeKeyAndVisible()
        Task { await run() }
        return true
    }
    func run() async {
        var bad: [String] = []
        func check(_ ok: Bool, _ what: String) { if !ok { bad.append(what) } }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("note-\(UUID()).txt")
        let note = Note(fileURL: url)
        check(note.documentState == .closed && note.fileType == "public.plain-text", "new")
        note.text = "one"
        check(await note.save(to: url, for: .forCreating), "create")
        check(note.documentState == .normal && (try? String(contentsOf: url, encoding: .utf8)) == "one", "created")
        note.change("two")
        try? await Task.sleep(nanoseconds: 100_000_000)
        check(note.hasUnsavedChanges, "changed")
        check(await note.autosave(), "autosave")
        check(!note.hasUnsavedChanges && (try? String(contentsOf: url, encoding: .utf8)) == "two", "autosaved")
        note.undoManager.undo()
        check(note.text == "one" && note.hasUnsavedChanges, "undone")
        check(await note.close(), "close")
        check(note.documentState.contains(.closed), "closed")
        let again = Note(fileURL: url)
        check(await again.open(), "open")
        check(again.text == "one" && again.fileModificationDate != nil && !again.hasUnsavedChanges, "opened")
        again.text = "bad"; again.updateChangeCount(.done)
        check(!(await again.autosave()) && again.errors == 1 && again.documentState.contains(.savingError), "error")
        let missing = Note(fileURL: url.appendingPathExtension("no"))
        check(!(await missing.open()) && missing.errors == 1, "missing")

        // Text fields use the window's undo manager
        page.field.becomeFirstResponder()
        type("Hello")
        check(page.field.text == "Hello" && page.field.undoManager === window!.undoManager && window!.undoManager!.canUndo, "typed")
        key("cmd+z"); check(page.field.text == "", "undo typing")
        key("cmd+shift+z"); check(page.field.text == "Hello", "redo typing \(page.field.text ?? "")")
        page.useOwn = true
        type("x"); key("cmd+z"); check(page.own.canRedo && page.field.text == "Hello", "own manager")
        page.field.resignFirstResponder()
        page.keys = []
        key("shift+a"); key("escape"); key("cmd+s")
        check(page.keys == ["4 a true", "41 \(UIKeyCommand.inputEscape) false"] && page.commands == 1, "keys \(page.keys) \(page.commands)")
        let editor = Editor(frame: CGRect(x: 0, y: 0, width: 100, height: 100)); window!.addSubview(editor)
        check(editor.undoManager != nil && editor.undoManager === editor.inner.undoManager && editor.undoManager !== window!.undoManager, "a view that asks the text view inside it")
        check(editor.inner.becomeFirstResponder(), "editor"); type("Ab"); check(editor.undoManager!.canUndo, "typed in it"); editor.undoManager!.undo(); check(editor.inner.text == "", "undone: \(editor.inner.text!)")
        nonisolated(unsafe) var redo: [Bool] = []
        let button = NotificationCenter.default.addObserver(forName: .NSUndoManagerCheckpoint, object: editor.undoManager, queue: nil) { note in redo.append((note.object as! UndoManager).canRedo) }
        try? await Task.sleep(nanoseconds: 50_000_000); check(redo.last == true, "an app's redo button hears of it after the undo \(redo)")
        NotificationCenter.default.removeObserver(button)
        editor.removeFromSuperview()
        let slider = UISlider()
        slider.trackConfiguration = .init(allowsTickValuesOnly: true, neutralValue: 0.5, enabledRange: 0...0.6, ticks: [.init(position: 0, title: "Low", image: nil), .init(position: 0.5), .init(position: 1)])
        slider.value = 1
        check(slider.trackConfiguration!.enabledRange == 0...0.6 && slider.trackConfiguration!.ticks.count == 3, "ticks")
        let item = UIBarButtonItem(title: "Mail", style: .plain, target: nil, action: nil)
        item.badge = .count(3); check(item.badge?.stringValue == "3", "badge")
        item.badge = .indicator(); check(item.badge != nil && item.badge?.stringValue == nil, "indicator")
        print(bad.isEmpty ? "documents: all passed" : "documents: FAILED \(bad)")
        exit(bad.isEmpty ? 0 : 1)
    }
}
