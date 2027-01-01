import Combine
import UIKit

// Key-value observing of an app's own properties, in each way that apps write it.
class Model: NSObject {
    @objc dynamic var count = 0
    @objc dynamic var name: String? { didSet { log.append("didSet \(name ?? "nil")") } }
    @objc(size) dynamic var length: CGFloat = 1 { willSet { log.append("willSet \(newValue)") } }
    var log: [String] = []
    private var stored = 1
    @objc var manual: Int { get { stored } set { willChangeValue(for: \.manual); stored = newValue; didChangeValue(for: \.manual) } }
    @objc dynamic var next: Model?
}
final class Sub: Model {}
final class Old: NSObject {
    var seen: [String] = []; let model: Model
    init(_ model: Model) { self.model = model; super.init(); model.addObserver(self, forKeyPath: #keyPath(Model.count), options: [.new, .old], context: nil); model.addObserver(self, forKeyPath: "name", options: [.initial, .new], context: nil) }
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        seen.append("\(keyPath!) \(change?[.oldKey] as? Int ?? -1) \(change?[.newKey] as? Int ?? -1) \(change?[.newKey] as? String ?? "-")")
    }
    deinit { model.removeObserver(self, forKeyPath: "count"); model.removeObserver(self, forKeyPath: "name") }
}
final class Page: UIViewController { @objc dynamic var state = 0 }
/// The state of an operation in one property
final class Work: Operation, @unchecked Sendable {
    @objc private dynamic var state = 0
    override var isAsynchronous: Bool { true }
    override var isExecuting: Bool { state == 1 }
    override var isFinished: Bool { state == 2 }
    @objc private dynamic class func keyPathsForValuesAffectingIsFinished() -> Set<String> { ["state"] }
    override func start() { state = 1; DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) { self.state = 2 } }
}
extension UserDefaults { @objc dynamic var wantsSound: Bool { get { bool(forKey: "wantsSound") } set { set(newValue, forKey: "wantsSound") } } }

@main final class Delegate: UIResponder, UIApplicationDelegate {
    var failures = 0
    func check<T: Equatable>(_ a: T, _ b: T, line: Int = #line) { if a != b { failures += 1; print("line \(line): \(a) is not \(b)") } }
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let model = Model()
        nonisolated(unsafe) var got: [String] = []
        let a = model.observe(\.count, options: [.initial, .new, .old]) { m, c in got.append("\(c.oldValue ?? -1)>\(c.newValue ?? -1)=\(m.count)") }
        model.count = 4; model.count = 4; model.setValue(9, forKey: "count")
        check(got, ["-1>0=0", "0>4=4", "4>4=4", "4>9=9"]); got = []
        a.invalidate(); model.count = 5; check(got, [])

        let b = model.observe(\.name) { m, c in got.append("\(m.name ?? "nil") \(c.newValue == nil)") }
        model.name = "x"; model.name = nil
        check(got, ["x true", "nil true"]); check(model.log, ["didSet x", "didSet nil"]); got = []; b.invalidate(); model.log = []
        let c = model.observe(\.length, options: .old) { m, c in got.append("\(c.oldValue!)>\(m.length)") }
        model.length = 3; check(got, ["1.0>3.0"]); check(model.log, ["willSet 3.0"]); got = []; c.invalidate()
        let d = model.observe(\.manual, options: [.old, .new]) { _, c in got.append("\(c.oldValue ?? -1)>\(c.newValue!)") }
        model.manual = 7; check(got, ["1>7"]); got = []; d.invalidate()

        // A property of a property, also after the object in between changed
        let e = model.observe(\.next?.count, options: .new) { m, _ in got.append("\(m.next?.count ?? -1)") }
        let first = Sub(), second = Sub()
        model.next = first; first.count = 1; second.count = 8; model.next = second; first.count = 2; second.count = 3
        check(got, ["0", "1", "8", "3"]); got = []; e.invalidate()

        var old: Old? = Old(model)
        model.count = 6; model.name = "y"
        check(old!.seen, ["name -1 -1 -", "count 5 6 -", "name -1 -1 y"])
        old = nil; model.count = 7

        let sub = Sub()
        let f = sub.observe(\.count) { _, _ in got.append("sub") }, g = sub.publisher(for: \.count).sink { got.append("sink \($0)") }
        sub.count = 2; check(got.sorted(), ["sink 0", "sink 2", "sub"]); got = []; f.invalidate(); g.cancel()
        let page = Page(), h = page.observe(\.state, options: .new) { _, c in got.append("page \(c.newValue!)") }
        page.state = 3; check(got, ["page 3"]); got = []; h.invalidate()

        let i = UserDefaults.standard.observe(\.wantsSound, options: .new) { _, c in got.append("sound \(c.newValue!)") }
        UserDefaults.standard.wantsSound = true; UserDefaults.standard.set(1, forKey: "other")
        check(got, ["sound true"]); got = []; i.invalidate()

        let queue = OperationQueue(); queue.maxConcurrentOperationCount = 1
        let done = DispatchSemaphore(value: 0)
        queue.addOperation(Work()); queue.addOperation(Work()); queue.addOperation { done.signal() }
        check(done.wait(timeout: .now() + 5) == .success, true)
        // The watching ends with the object
        nonisolated(unsafe) weak var gone: Model?
        let j: NSKeyValueObservation = { let m = Model(); gone = m; return m.observe(\.count) { _, _ in } }()
        check(gone == nil, true); j.invalidate()
        print(failures == 0 ? "own-properties: all checks passed" : "own-properties: \(failures) checks failed"); exit(failures == 0 ? 0 : 1)
    }
}
