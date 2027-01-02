import SimObjC
// Initializers and methods that Apple adds for Swift, mostly for their default arguments.

extension UIAction {
    public convenience init(title: String = "", image: UIImage? = nil, identifier: UIAction.Identifier? = nil, discoverabilityTitle: String? = nil,
                            attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping UIAction.Handler) {
        self.init(title: title, image: image, identifier: identifier, handler: handler)
        if let discoverabilityTitle { self.discoverabilityTitle = discoverabilityTitle }
        if !attributes.isEmpty { self.attributes = attributes }
        if state != .off { self.state = state }
    }
}
extension UIBarButtonItem {
    public convenience init(systemItem: SystemItem, primaryAction: UIAction? = nil, menu: UIMenu? = nil) {
        self.init(barButtonSystemItem: systemItem, menu: menu)
        self.primaryAction = primaryAction
    }
    // Apple's has a menu that may be left out.
    public convenience init(title: String?, image: UIImage?, target: AnyObject?, action: Selector?) {
        self.init(title: title, image: image, target: target, action: action, menu: nil)
    }
    public convenience init(title: String? = nil, image: UIImage? = nil, primaryAction: UIAction? = nil, menu: UIMenu? = nil) {
        self.init(primaryAction: primaryAction, menu: menu)
        if let title { self.title = title }
        if let image { self.image = image }
    }
}
/// The data gets the file when the context ends.
public func UIGraphicsBeginPDFContextToData(_ data: NSMutableData, _ bounds: CGRect, _ documentInfo: [AnyHashable: Any]?) {
    let info = documentInfo.map { _dict($0, { _any($0.base)! }, { _any($0) ?? so_null() }) }
    so_begin_pdf(Unmanaged.passRetained(data).toOpaque(), { data, bytes, length in
        let target = Unmanaged<NSMutableData>.fromOpaque(data).takeRetainedValue()
        target.setData(bytes.map { Data(bytes: $0, count: length) } ?? Data())
    }, _c4(bounds), info)
}
extension UIImage {
    /// Drawn right away. `ciImage` is always nil, as for images that have a cgImage on iOS.
    public convenience init(ciImage: CIImage, scale: CGFloat = 1, orientation: UIImage.Orientation = .up) {
        let area = ciImage.extent.isInfinite ? CGRect(x: 0, y: 0, width: 1, height: 1) : ciImage.extent
        let empty = { UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }.cgImage! }
        self.init(cgImage: CIContext().createCGImage(ciImage, from: area) ?? empty(), scale: scale, orientation: orientation)
    }
    public var ciImage: CIImage? { nil }
    // UIKit has the forms without async.
    public func byPreparingForDisplay() async -> UIImage? { self }
    public func byPreparingThumbnail(ofSize size: CGSize) async -> UIImage? { preparingThumbnail(of: size) }
    public func pngData() -> Data? { UIImagePNGRepresentation(self) }
    public func jpegData(compressionQuality: CGFloat) -> Data? { UIImageJPEGRepresentation(self, compressionQuality) }
    public func heicData() -> Data? { UIImageHEICRepresentation(self) }
}
extension CIImage {
    public convenience init?(image: UIImage, options: [CIImageOption: Any]? = nil) {
        guard let picture = image.cgImage else { return nil }
        self.init(cgImage: picture, options: options)
    }
}
public typealias UIActionHandler = (UIAction) -> Void
extension UICalendarView.Decoration {
    public static func customView(_ provider: @escaping () -> UIView) -> UICalendarView.Decoration { .init(customViewProvider: provider) }
}
extension UISheetPresentationController.Detent {
    /// A height from the bottom of the safe area, or nil to leave this detent out.
    public static func custom(identifier: Identifier? = nil, resolver: @escaping (_ context: any UISheetPresentationControllerDetentResolutionContext) -> CGFloat?) -> UISheetPresentationController.Detent {
        customDetent(withIdentifier: identifier) { resolver($0) ?? UISheetPresentationControllerDetentInactive }
    }
}
extension UISheetPresentationController {
    public static var automaticDimension: CGFloat { UISheetPresentationControllerAutomaticDimension }
}

// UITableView.appearance() and the like. UIKit answers with a stand-in that records what is set on it.
extension UIAppearance where Self: _SIMObject {
    public static func appearance() -> Self { appearance(whenContainedInInstancesOf: []) }
    public static func appearance(whenContainedInInstancesOf containers: [any UIAppearanceContainer.Type]) -> Self {
        let c = _classes.objc(for: Self.self), s = so_sel("appearanceWhenContainedInInstancesOfClasses:")
        let list = _list(containers.compactMap { $0 as? AnyClass }) { _classes.objc(for: $0) }
        let proxy = unsafeBitCast(so_class_lookup(c, s), to: (@convention(c) (_P, _P, _P) -> _P?).self)(c, s, list)!
        guard let known = _classes.byClass[c], let view = _adopting(_Pending(type: known.type, object: proxy, isInitialized: true), { so_retain(proxy); return known.make() }) as? Self else { return _StandIn.find(proxy, Self.self) as! Self }
        return view
    }
}

/// The stand-in for an app's own class. It is an object of that class, whose Objective-C half is exchanged for the recorder once it is made.
/// So UIKit's properties are recorded, and the class's own ones stay with the object until a view takes them over.
final class _StandIn {
    nonisolated(unsafe) static var all: [_P: _StandIn] = [:]
    let object: _SIMObject, new: AnyObject, copies: [(AnyObject, AnyObject, AnyObject) -> Void]
    static func find(_ proxy: _P, _ type: AnyClass) -> AnyObject {
        if let known = all[proxy] { return known.object }
        if all.isEmpty {
            let took: @convention(c) (_P, _P) -> Void = { view, proxy in
                guard let s = _StandIn.all[proxy], let view = _wrap(view) else { return }
                for copy in s.copies { copy(s.object, s.new, view) }
            }
            unsafeBitCast(_symbol("SIMSetAppearanceLooks")!, to: (@convention(c) (@convention(c) (_P, _P) -> Void) -> Void).self)(took)
        }
        let s = _StandIn(_new(type) as! _SIMObject, _new(type), proxy)
        all[proxy] = s
        return s.object
    }
    init(_ object: _SIMObject, _ new: AnyObject, _ proxy: _P) {
        var chain: [AnyClass] = [], next: AnyClass? = type(of: object)
        while let c = next { chain.insert(c, at: 0); next = _getSuperclass(c) }
        copies = chain.flatMap { _classes.looks[ObjectIdentifier($0)] ?? [] }
        self.object = object; self.new = new
        // The first half stays, as layers and subviews may point to it. Stand-ins are never let go.
        so_retain(proxy)
        object._p = proxy; object._super = nil
    }
}

/// Classes have no values by name here. Apps ask those of macOS, which don't exist on iOS either.
public func _classAsObject(_ type: AnyClass?) -> NSObject? { nil }
/// Apple's text input protocol doesn't ask for `textInputView`, so code writes `input.textInputView?.`. The rewriter makes that `_optional(input.textInputView)?.`
public func _optional<T>(_ value: T) -> T? { value }
public func _optional<T>(_ value: T?) -> T? { value }
extension UndoManager {
    /// The method is found by name, so the app marks it @objc.
    /// Generic, so that a subclass can have the plain method, which the rewriter takes `override` off.
    public func registerUndo<Target>(withTarget target: Target, selector: Selector, object: Any?) {
        nonisolated(unsafe) let object = object
        registerUndo(withTarget: target as AnyObject) { _perform($0, selector, selector.description.hasSuffix(":") ? [object] : []) }
    }
}

/// In a layer's actions, NSNull stands for "no animation".
extension NSNull: @retroactive CAAction { public func run(forKey event: String, object anObject: Any, arguments dict: [AnyHashable: Any]?) {} }
extension UIViewController {
    public func setOverrideTraitCollection(_ collection: UITraitCollection?, forChild child: UIViewController) { setOverrideTraitCollection(collection, forChildViewController: child) }
}
extension UIPrintPageRenderer {
    /// For paperRect and printableRect, which every example that makes a PDF file sets this way.
    public func setValue(_ value: Any?, forKey key: String) {
        guard key == "paperRect" || key == "printableRect" else { fatalError("setValue(_:forKey:) of UIPrintPageRenderer knows only paperRect and printableRect, not \(key)") }
        if let r = value as? CGRect ?? (value as? NSValue)?.cgRectValue { simSetRect(r, forKey: key) }
    }
}

extension CIColor { public convenience init(color: UIColor) { self.init(cgColor: color.cgColor) } }
extension UIColor {
    public convenience init(ciColor: CIColor) { self.init(red: ciColor.red, green: ciColor.green, blue: ciColor.blue, alpha: ciColor.alpha) }
    public var ciColor: CIColor { CIColor(color: self) }
}

extension UIDocumentPickerViewController {
    public convenience init(forOpeningContentTypes types: [UTType], asCopy: Bool = false) { self.init(documentTypes: types.map(\.identifier), in: asCopy ? .import : .open) }
}
extension UIScene.ConnectionOptions {
    /// Nothing hands work over here.
    public var userActivities: Set<NSUserActivity> { [] }
}

extension Bundle {
    /// The objects at the top of a nib. Nil when the bundle has no such nib.
    public func loadNibNamed(_ name: String, owner: Any?, options: [UINib.OptionsKey: Any]? = nil) -> [Any]? {
        guard path(forResource: name, ofType: "nib") != nil else { return nil }
        nonisolated(unsafe) let owner = owner, options = options
        nonisolated(unsafe) var made: [Any] = []
        MainActor.assumeIsolated { made = UINib(nibName: name, bundle: self).instantiate(withOwner: owner, options: options) }
        return made
    }
}

/// Views, bar items and the like, which keep these properties themselves.
@MainActor private protocol _Described: AnyObject {
    var isAccessibilityElement: Bool { get set }
    var accessibilityLabel: String? { get set }
    var accessibilityValue: String? { get set }
    var accessibilityHint: String? { get set }
    var accessibilityTraits: UIAccessibilityTraits { get set }
}
extension UIResponder: _Described {}
extension UIBarItem: _Described {}
extension UINavigationItem: _Described {}
private struct _Unchecked<T>: @unchecked Sendable { let value: T }

// What an app's own objects say about themselves. Someone may hold a view as a plain NSObject: then the view is asked.
private final class _Descriptions: @unchecked Sendable {
    struct Entry { weak var object: AnyObject?; var values: [String: Any] = [:] }
    var table: [ObjectIdentifier: Entry] = [:]
    let lock = NSLock()
    static let all = _Descriptions()
    func get(_ o: AnyObject, _ key: String) -> Any? {
        lock.lock(); defer { lock.unlock() }
        guard let e = table[ObjectIdentifier(o)], e.object === o else { return nil }  // the address may belong to a newer object
        return e.values[key]
    }
    func set(_ o: AnyObject, _ key: String, _ value: Any?) {
        lock.lock(); defer { lock.unlock() }
        let id = ObjectIdentifier(o)
        if table[id]?.object !== o {
            if table.count > 256 { table = table.filter { $0.value.object != nil } }
            table[id] = Entry(object: o)
        }
        table[id]!.values[key] = value
    }
}
private func _own(_ o: NSObject) -> _Unchecked<any _Described>? { Thread.isMainThread ? (o as? any _Described).map { _Unchecked(value: $0) } : nil }
extension NSObjectProtocol where Self: NSObject {
    public var isAccessibilityElement: Bool {
        get { if let o = _own(self) { return MainActor.assumeIsolated { _Unchecked(value: o.value.isAccessibilityElement) }.value }; return _Descriptions.all.get(self, #function) as? Bool ?? false }
        set { if let o = _own(self) { let v = _Unchecked(value: newValue); MainActor.assumeIsolated { o.value.isAccessibilityElement = v.value } } else { _Descriptions.all.set(self, #function, newValue) } }
    }
    public var accessibilityLabel: String? {
        get { if let o = _own(self) { return MainActor.assumeIsolated { _Unchecked(value: o.value.accessibilityLabel) }.value }; return _Descriptions.all.get(self, #function) as? String }
        set { if let o = _own(self) { let v = _Unchecked(value: newValue); MainActor.assumeIsolated { o.value.accessibilityLabel = v.value } } else { _Descriptions.all.set(self, #function, newValue) } }
    }
    public var accessibilityValue: String? {
        get { if let o = _own(self) { return MainActor.assumeIsolated { _Unchecked(value: o.value.accessibilityValue) }.value }; return _Descriptions.all.get(self, #function) as? String }
        set { if let o = _own(self) { let v = _Unchecked(value: newValue); MainActor.assumeIsolated { o.value.accessibilityValue = v.value } } else { _Descriptions.all.set(self, #function, newValue) } }
    }
    public var accessibilityHint: String? {
        get { if let o = _own(self) { return MainActor.assumeIsolated { _Unchecked(value: o.value.accessibilityHint) }.value }; return _Descriptions.all.get(self, #function) as? String }
        set { if let o = _own(self) { let v = _Unchecked(value: newValue); MainActor.assumeIsolated { o.value.accessibilityHint = v.value } } else { _Descriptions.all.set(self, #function, newValue) } }
    }
    public var accessibilityTraits: UIAccessibilityTraits {
        get { if let o = _own(self) { return MainActor.assumeIsolated { _Unchecked(value: o.value.accessibilityTraits) }.value }; return _Descriptions.all.get(self, #function) as? UIAccessibilityTraits ?? .none }
        set { if let o = _own(self) { let v = _Unchecked(value: newValue); MainActor.assumeIsolated { o.value.accessibilityTraits = v.value } } else { _Descriptions.all.set(self, #function, newValue) } }
    }
}
extension UIApplication {
    @discardableResult public func open(_ url: URL, options: [OpenExternalURLOptionsKey: Any] = [:]) async -> Bool {
        await withCheckedContinuation { c in open(url, options: options) { c.resume(returning: $0) } }
    }
    public func setAlternateIconName(_ name: String?) async throws {
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in setAlternateIconName(name) { if let e = $0 { c.resume(throwing: e) } else { c.resume() } } }
    }
}
extension UIDocumentBrowserAction { public typealias Availability = UIDocumentBrowserActionAvailability }
extension UIDocumentBrowserViewController {
    public typealias ImportMode = UIDocumentBrowserImportMode
    public typealias BrowserUserInterfaceStyle = UIDocumentBrowserUserInterfaceStyle
    public var contentTypesForRecentDocuments: [UTType] {
        get { recentDocumentsContentTypes.compactMap { UTType($0) } }
        set { recentDocumentsContentTypes = newValue.map(\.identifier) }
    }
    public convenience init(forOpening types: [UTType]?) { self.init(forOpeningFilesWithContentTypes: types?.map(\.identifier)) }
    @discardableResult public func renameDocument(at url: URL, proposedName: String) async throws -> URL {
        try await withCheckedThrowingContinuation { c in renameDocument(at: url, proposedName: proposedName) { to, error in if let to { c.resume(returning: to) } else { c.resume(throwing: error ?? CocoaError(.fileWriteUnknown)) } } }
    }
}
extension UIGraphicsImageRenderer {
    public func runDrawingActions(_ drawingActions: (UIGraphicsImageRendererContext) -> Void, completionActions: ((UIGraphicsImageRendererContext) -> Void)? = nil) throws {
        image { drawingActions($0); completionActions?($0) }
    }
}
extension NSAttributedString.Key { public static let languageIdentifier = Self(rawValue: "NSLanguage") }
