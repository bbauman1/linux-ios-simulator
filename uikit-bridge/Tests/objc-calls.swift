import CoreData
import UIKit
import WebKit

// Methods with @objc that Objective-C can call in Swift apps, and that the table at the end of a file has to call without Objective-C.
struct Offer { var name: String }
@objcMembers final class Screen: NSObject, Codable {
    var last = ""
    @objc(updateWithName:) func update(with name: String) { last = "name \(name)" }
    @objc(updateWithFlag:) func update(with flag: Bool) { last = "flag \(flag)" }
    @nonobjc func update(with offer: Offer) { last = "offer \(offer.name)" }
    func save(_ name: String) throws { if name.isEmpty { throw CancellationError() }; last = "saved \(name)" }
    @available(*, unavailable) func gone() {}
    @available(*, unavailable, renamed: "save") func track(_ name: String) {}
}
@available(*, unavailable, renamed: "Screen") final class OldScreen: NSObject, Sendable {}
@available(*, unavailable) extension Screen { @objc func alsoGone() {} }
@objc protocol Answering { @objc optional func answer(_ text: String) }
final class Answers: NSObject, Answering { @objc func answer(_ text: String) {} }
final class Silent: NSObject, Answering {}
final class Record: NSManagedObject {
    @NSManaged var id: String
    init?(context: NSManagedObjectContext, id: String) {
        guard let entity = NSEntityDescription.entity(forEntityName: "Record", in: context) else { return nil }
        super.init(entity: entity, insertInto: context); self.id = id
    }
    @objc override private init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) { super.init(entity: entity, insertInto: context) }
    @available(*, unavailable) init() { fatalError() }
    @available(*, unavailable) convenience init(context: NSManagedObjectContext) { fatalError() }
}
/// Takes the place of Core Data's own, which is a convenience initializer on iOS.
final class Entry: NSManagedObject {
    var made = "entity"
    init(context: NSManagedObjectContext) { super.init(entity: NSEntityDescription.entity(forEntityName: "Entry", in: context)!, insertInto: context); made = "context" }
    override init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) { super.init(entity: entity, insertInto: context) }
}
/// Its extension for another system must not leave anything in the class.
class Editor: UITextView {}
#if NEVER
extension Editor { override var readablePasteboardTypes: [NSPasteboard.PasteboardType] { super.readablePasteboardTypes } }
#endif
#if !NEVER
extension Editor { override var canBecomeFirstResponder: Bool { false } }
#endif
struct Page<Content> {
    private struct Part { var line: Line? }
    private final class Line { var text = "" }
    // As in GRDBQuery: a method without a word about access takes the private type
    private enum Source { case all, one(Content) }
    @MainActor private class Tracker { nonisolated init() {}; func update(_ source: Source) -> Int { if case .all = source { 1 } else { 0 } } }
    @MainActor func parts() -> Int { [Part(line: Line())].count * Tracker().update(.all) }
}
struct Lines {
    private struct Item<T> { var value: T }
    private typealias Line = [Item<Int>]
    func count() -> Int { let line: Line = [Item(value: 1)]; return line.count }
}
extension NSObject {
    func watchAll(_ observer: NSObject) {
        var count: UInt32 = 0
        guard let all = class_copyPropertyList(object_getClass(self), &count) else { return }
        for i in 0..<Int(count) { addObserver(observer, forKeyPath: String(cString: property_getName(all[i])), options: [], context: nil) }
    }
}
func opacity(of thing: AnyObject) -> Float? { thing.value(forKey: "opacity") as? Float }
func made(_ type: AnyClass) -> NSObject? { guard let type = type as? NSObject.Type else { return nil }; return type.init() }

@MainActor var failures = 0
@MainActor func check(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("FAILED: \(what)") } }
// UIKit's notifications reach Swift from the start of an app on.
final class Delegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        var seen: [String] = []
        for (name, n) in [("visible", UIWindow.didBecomeVisibleNotification), ("hidden", UIWindow.didBecomeHiddenNotification), ("key", UIWindow.didBecomeKeyNotification), ("no key", UIWindow.didResignKeyNotification)] {
            _ = NotificationCenter.default.addObserver(forName: n, object: nil, queue: nil) { _ in seen.append(name) }
        }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), button = UIButton(frame: CGRect(x: 10, y: 10, width: 20, height: 20)), other = UIWindow(frame: window.frame)
        window.addSubview(button); button.setTitle("Go", for: .normal)
        window.makeKeyAndVisible(); other.makeKeyAndVisible(); other.isHidden = true
        check(seen == ["visible", "key", "visible", "no key", "key", "no key", "key", "hidden"], "\(seen)")
        let found = window.accessibilityHitTest(CGPoint(x: 15, y: 15), event: nil) as? NSObject
        check(found === button && window.accessibilityHitTest(CGPoint(x: 80, y: 80), event: nil) == nil, "the element at a point: \(found as Any)")
        let store = WKWebsiteDataStore(forIdentifier: UUID()), settings = WKPreferences()
        settings.inactiveSchedulingPolicy = .throttle
        check(store.isPersistent && store.identifier != nil && settings.inactiveSchedulingPolicy == .throttle, "a web data store with a name")
        print(failures == 0 ? "objc-calls: all passed" : "objc-calls: \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
}

@main struct Main {
    @MainActor static func main() {
        let screen = Screen()
        screen.perform(Selector(("updateWithName:")), with: "a"); check(screen.last == "name a", screen.last)
        screen.perform(Selector(("updateWithFlag:")), with: true); check(screen.last == "flag true", screen.last)
        screen.perform(#selector(Screen.save(_:)), with: "b", with: nil); check(screen.last == "saved b", "a method that throws: \(screen.last)")
        screen.perform(#selector(Screen.save(_:)), with: "", with: nil); check(screen.last == "saved b", "a method that threw: \(screen.last)")
        check((Answers() as NSObjectProtocol).responds(to: #selector(Answering.answer(_:))), "a method known by a protocol")
        check(!(Silent() as NSObjectProtocol).responds(to: #selector(Answering.answer(_:))), "an optional method that isn't there")
        let entity = NSEntityDescription(), id = NSAttributeDescription(), model = NSManagedObjectModel()
        entity.name = "Record"; entity.managedObjectClassName = NSStringFromClass(Record.self); id.name = "id"; id.attributeType = .stringAttributeType
        entity.properties = [id]
        let second = NSEntityDescription(); second.name = "Entry"; second.managedObjectClassName = NSStringFromClass(Entry.self); model.entities = [entity, second]
        let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        check(Record(context: context, id: "x")?.id == "x", "a managed object with initializers of its own")
        check(Entry(context: context).made == "context", "a managed object that takes only the context")
        check(Page<Int>().parts() == 1 && Lines().count() == 1, "private types in a generic one")
        let layer = CALayer(); layer.opacity = 0.5
        check(opacity(of: layer) == 0.5, "a value of an unknown object")
        check(made(NSObject.self) != nil, "an object of an unknown class")
        let kind: AnyClass = Screen.self
        check(kind.isSubclass(of: NSObject.self) && kind.isSubclass(of: Screen.self) && !NSObject.isSubclass(of: Screen.self), "classes and their superclasses")
        check(!(Editor() as UIView).canBecomeFirstResponder, "an override in an extension with a condition")
        UIView().watchAll(screen)
        let number = NSNumber(value: 0.25)
        check(unsafeBitCast(Unmanaged.passUnretained(number).toOpaque(), to: AnyObject.self).floatValue == 0.25, "a number known only by its address")
        let error: any Error = CocoaError(.fileNoSuchFile)
        check(String(format: "%@ %d", error as CVarArg, 3 as CVarArg).hasSuffix(" 3"), "an error in a text")

        let block: @convention(block) (Int) -> [NSNumber]? = { [NSNumber(value: $0)] }
        check(block(3)?.first == 3, "a block with Swift's types")
        if let months = DateFormatter().shortMonthSymbols { check(months.count == 12, "names that may be missing on Apple's") }
        let secondary = UITapGestureRecognizer(); check(secondary.buttonMaskRequired == .primary, "a tap's button")

        UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Delegate.self))
    }
}
