import SwiftUI
import UIKit

// `focused` around UIKit's text views and fields: SwiftUI gives and takes the keyboard, and hears when the person does.
struct Editor: UIViewRepresentable {
    let view: UITextView
    func makeUIView(context: Context) -> UITextView { view }
    func updateUIView(_ uiView: UITextView, context: Context) {}
}
final class FieldPage: UIViewController { let field = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 40)); override func viewDidLoad() { super.viewDidLoad(); view.addSubview(field) } }
struct Field: UIViewControllerRepresentable {
    let page: FieldPage
    func makeUIViewController(context: Context) -> FieldPage { page }
    func updateUIViewController(_ uiViewController: FieldPage, context: Context) {}
}
@MainActor let text = UITextView(), page = FieldPage()
@MainActor var set: (Int?) -> Void = { _ in }, now: () -> Int? = { nil }
struct Content: View {
    @FocusState private var focus: Int?
    var body: some View {
        VStack {
            Editor(view: text).frame(height: 100).focused($focus, equals: 1)
            Field(page: page).frame(height: 40).focused($focus, equals: 2)
            Color.red.frame(height: 40).focusable().focused($focus, equals: 3).onKeyPress("a") { .handled }
            TextField("Dark", text: .constant("")).focused($focus, equals: 4).environment(\.colorScheme, .dark)
            TextField("Light", text: .constant("")).focused($focus, equals: 5)
        }
        .onAppear { focus = 1; set = { focus = $0 }; now = { focus }; Task { await run() } }
    }
}
@MainActor func run() async {
    var failures = 0, isUp = false, said: [AnyHashable: Any]?
    for (name, up) in [(UIResponder.keyboardWillShowNotification, true), (UIResponder.keyboardWillHideNotification, false)] {
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { isUp = up; said = $0.userInfo }
    }
    func check(_ name: String, _ ok: Bool) { if !ok { failures += 1; print("FAILED \(name): \(now() as Any) \(text.isFirstResponder) \(page.field.isFirstResponder)") } }
    func turn() async { try? await Task.sleep(nanoseconds: 200_000_000) }
    await turn(); check("focused as it appears", text.isFirstResponder && now() == 1)
    // As apps read them: the numbers can be cast to any number type.
    let curve = said?[UIResponder.keyboardAnimationCurveUserInfoKey], length = said?[UIResponder.keyboardAnimationDurationUserInfoKey]
    check("the keyboard's numbers", curve as? UInt == 7 && curve as? Int == 7 && curve as? NSNumber == 7 && length is TimeInterval && length as? CGFloat != nil && said?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool == true)
    text.insertText("typed"); check("typing", text.text == "typed")
    set(2); await turn(); check("moves on", page.field.isFirstResponder && !text.isFirstResponder && now() == 2)
    set(nil); await turn(); check("gives it up", !page.field.isFirstResponder && !text.isFirstResponder && now() == nil)
    _ = page.field.becomeFirstResponder(); await turn(); check("hears of a tap", now() == 2 && page.field.isFirstResponder)
    _ = text.becomeFirstResponder(); await turn(); check("and of the next one", now() == 1 && text.isFirstResponder)
    _ = text.resignFirstResponder(); await turn(); check("and of the end", now() == nil && !text.isFirstResponder)
    set(1); await turn(); check("again", text.isFirstResponder && now() == 1)
    check("with a keyboard", isUp)
    set(3); await turn(); check("a view that takes only keys", now() == 3 && !text.isFirstResponder && !isUp)
    set(2); await turn(); check("and back to a field", page.field.isFirstResponder && isUp)
    func keyboard(_ v: UIView) -> Bool? { v.isFirstResponder ? (v as? any _SIMTypedText)?._keyboardWanted.isDark : v.subviews.lazy.compactMap(keyboard).first }
    set(4); await turn(); check("a dark keyboard for a dark field", keyboard(text.window!) == true)
    set(5); await turn(); check("and a light one again", keyboard(text.window!) == false)
    // The search key is off while a search field is empty.
    final class Query: ObservableObject { @Published var text = "" }
    struct Search: View {
        @ObservedObject var query: Query
        var body: some View { NavigationStack { Text("Page").searchable(text: $query.text, isPresented: .constant(true)) } }
    }
    let query = Query(), window = text.window!, old = window.rootViewController
    func typed(_ v: UIView) -> UIView? { v.isFirstResponder ? v : v.subviews.lazy.compactMap(typed).first }
    window.rootViewController = UIHostingController(rootView: Search(query: query)); await turn(); await turn()
    let wanted = typed(window).flatMap { $0 as? any _SIMTypedText }
    check("a search field wants text first", wanted?._keyboardWanted.needsText == true && (wanted as? any UIKeyInput)?.hasText == false)
    (wanted as? any UIKeyInput)?.insertText("a"); await turn()
    check("and has it then", query.text.lowercased() == "a" && (wanted as? any UIKeyInput)?.hasText == true)
    window.rootViewController = old
    print(failures == 0 ? "focus: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
}
@main struct Test: App { var body: some Scene { WindowGroup { Content() } } }
