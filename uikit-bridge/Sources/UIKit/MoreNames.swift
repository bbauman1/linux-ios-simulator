// Small names that Swift spells differently. Both routes, stock Swift and our own compiler, build this file.
import CoreGraphics
import Foundation

private func text(_ v: [CGFloat], _ open: String = "{", _ close: String = "}") -> String { open + v.map { v in v == v.rounded() && abs(v) < 1e15 ? String(Int(v)) : "\(v)" }.joined(separator: ", ") + close }
/// The numbers in the text, whatever is around them. All zeros if there are too few.
private func numbers(_ s: String, _ n: Int) -> [CGFloat] {
    let found = s.split { "{}[], \t\n".contains($0) }.prefix(n).map { Double($0) }
    return found.count == n && !found.contains(nil) ? found.map { CGFloat($0!) } : [CGFloat](repeating: 0, count: n)
}
extension NSCoder {
    public class func string(for point: CGPoint) -> String { text([point.x, point.y]) }
    public class func string(for vector: CGVector) -> String { text([vector.dx, vector.dy]) }
    public class func string(for size: CGSize) -> String { text([size.width, size.height]) }
    public class func string(for rect: CGRect) -> String { "{" + text([rect.origin.x, rect.origin.y]) + ", " + text([rect.size.width, rect.size.height]) + "}" }
    public class func string(for t: CGAffineTransform) -> String { text([t.a, t.b, t.c, t.d, t.tx, t.ty], "[", "]") }
    public class func string(for insets: UIEdgeInsets) -> String { text([insets.top, insets.left, insets.bottom, insets.right]) }
    public class func string(for insets: NSDirectionalEdgeInsets) -> String { text([insets.top, insets.leading, insets.bottom, insets.trailing]) }
    public class func string(for offset: UIOffset) -> String { text([offset.horizontal, offset.vertical]) }
    public class func cgPoint(for string: String) -> CGPoint { let v = numbers(string, 2); return CGPoint(x: v[0], y: v[1]) }
    public class func cgVector(for string: String) -> CGVector { let v = numbers(string, 2); return CGVector(dx: v[0], dy: v[1]) }
    public class func cgSize(for string: String) -> CGSize { let v = numbers(string, 2); return CGSize(width: v[0], height: v[1]) }
    public class func cgRect(for string: String) -> CGRect { let v = numbers(string, 4); return CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) }
    public class func cgAffineTransform(for string: String) -> CGAffineTransform { let v = numbers(string, 6); return CGAffineTransform(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5]) }
    public class func uiEdgeInsets(for string: String) -> UIEdgeInsets { let v = numbers(string, 4); return UIEdgeInsets(top: v[0], left: v[1], bottom: v[2], right: v[3]) }
    public class func nsDirectionalEdgeInsets(for string: String) -> NSDirectionalEdgeInsets { let v = numbers(string, 4); return NSDirectionalEdgeInsets(top: v[0], leading: v[1], bottom: v[2], trailing: v[3]) }
    public class func uiOffset(for string: String) -> UIOffset { let v = numbers(string, 2); return UIOffset(horizontal: v[0], vertical: v[1]) }
}
extension NSAttributedString.Key {
    public static let accessibilitySpeechPunctuation = NSAttributedString.Key("UIAccessibilitySpeechAttributePunctuation")
    public static let accessibilitySpeechLanguage = NSAttributedString.Key("UIAccessibilitySpeechAttributeLanguage")
    public static let accessibilitySpeechPitch = NSAttributedString.Key("UIAccessibilitySpeechAttributePitch")
    public static let accessibilitySpeechQueueAnnouncement = NSAttributedString.Key("UIAccessibilitySpeechAttributeQueueAnnouncement")
    public static let accessibilitySpeechIPANotation = NSAttributedString.Key("UIAccessibilitySpeechAttributeIPANotation")
    public static let accessibilitySpeechSpellOut = NSAttributedString.Key("UIAccessibilitySpeechAttributeSpellOut")
    public static let accessibilitySpeechAnnouncementPriority = NSAttributedString.Key("UIAccessibilitySpeechAttributeAnnouncementPriority")
    public static let accessibilityTextHeadingLevel = NSAttributedString.Key("UIAccessibilityTextAttributeHeadingLevel")
    public static let accessibilityTextCustom = NSAttributedString.Key("UIAccessibilityTextAttributeCustom")
    public static let accessibilityTextualContext = NSAttributedString.Key("UIAccessibilityTextAttributeContext")
}
extension NSAttributedString {
    public struct TextEffectStyle: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let letterpressStyle = TextEffectStyle("_UIKitNewLetterpressStyle")
    }
    /// Text on a coloured ground. The values are for `.textHighlightStyle` and `.textHighlightColorScheme`.
    public struct TextHighlightStyle: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let `default` = TextHighlightStyle("NSTextHighlightStyleDefault")
    }
    public struct TextHighlightColorScheme: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let `default` = TextHighlightColorScheme("NSTextHighlightColorSchemeDefault")
        public static let purple = TextHighlightColorScheme("NSTextHighlightColorSchemePurple")
        public static let pink = TextHighlightColorScheme("NSTextHighlightColorSchemePink")
        public static let orange = TextHighlightColorScheme("NSTextHighlightColorSchemeOrange")
        public static let mint = TextHighlightColorScheme("NSTextHighlightColorSchemeMint")
        public static let blue = TextHighlightColorScheme("NSTextHighlightColorSchemeBlue")
    }
}
extension UIConfigurationColorTransformer {
    public static let grayscale = UIConfigurationColorTransformer { color in
        UIColor { traits in
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
            return UIColor(white: 0.2126 * r + 0.7152 * g + 0.0722 * b, alpha: a)
        }
    }
    public static let preferredTint = UIConfigurationColorTransformer { _ in .tintColor }
    public static let monochromeTint = UIConfigurationColorTransformer { _ in .tintColor }
}
extension NSTextAttachment {
    /// The character that stands for an attachment in text
    public static var character: Int { 0xFFFC }
}

extension UIView.LayoutRegion {
    public class func safeArea() -> UIView.LayoutRegion { safeArea(cornerAdaptation: .none) }
    public class func margins() -> UIView.LayoutRegion { margins(cornerAdaptation: .none) }
    public class func readableContent() -> UIView.LayoutRegion { readableContent(cornerAdaptation: .none) }
    /// Where bars of the app's own go. The margins are a guess, not measured.
    public class func bar(onEdge edge: NSDirectionalRectEdge, extent: CGFloat) -> UIView.LayoutRegion { margins() }
    public class func bar(onEdge edge: NSDirectionalRectEdge) -> UIView.LayoutRegion { margins() }
}

/// What `@Invalidating` does to a view after a change.
public protocol UIViewInvalidating { @MainActor func invalidate(view: UIView) }
extension UIView {
    public enum Invalidations {
        public struct Display: UIViewInvalidating, Sendable { public init() {}; public func invalidate(view: UIView) { view.setNeedsDisplay() } }
        public struct Layout: UIViewInvalidating, Sendable { public init() {}; public func invalidate(view: UIView) { view.setNeedsLayout() } }
        public struct Constraints: UIViewInvalidating, Sendable { public init() {}; public func invalidate(view: UIView) { view.setNeedsUpdateConstraints() } }
        public struct IntrinsicContentSize: UIViewInvalidating, Sendable { public init() {}; public func invalidate(view: UIView) { view.invalidateIntrinsicContentSize() } }
        public struct Configuration: UIViewInvalidating, Sendable {
            public init() {}
            public func invalidate(view: UIView) {
                if let v = view as? UIButton { v.setNeedsUpdateConfiguration() } else if let v = view as? UITableViewCell { v.setNeedsUpdateConfiguration() }
                else if let v = view as? UICollectionViewCell { v.setNeedsUpdateConfiguration() } else if let v = view as? UITableViewHeaderFooterView { v.setNeedsUpdateConfiguration() }
            }
        }
        public struct Tuple<First: UIViewInvalidating, Second: UIViewInvalidating>: UIViewInvalidating {
            let first: First, second: Second
            public init(_ first: First, _ second: Second) { self.first = first; self.second = second }
            public func invalidate(view: UIView) { first.invalidate(view: view); second.invalidate(view: view) }
        }
    }
    /// A property of a view that asks for a new layout, a new drawing and so on when its value changes.
    @propertyWrapper public struct Invalidating<Value: Equatable, InvalidationType: UIViewInvalidating> {
        var value: Value
        let what: InvalidationType
        public init(wrappedValue: Value, _ invalidation: InvalidationType) { value = wrappedValue; what = invalidation }
        public init<A: UIViewInvalidating, B: UIViewInvalidating>(wrappedValue: Value, _ a: A, _ b: B) where InvalidationType == Invalidations.Tuple<A, B> { value = wrappedValue; what = .init(a, b) }
        public init<A: UIViewInvalidating, B: UIViewInvalidating, C: UIViewInvalidating>(wrappedValue: Value, _ a: A, _ b: B, _ c: C) where InvalidationType == Invalidations.Tuple<Invalidations.Tuple<A, B>, C> {
            value = wrappedValue; what = .init(.init(a, b), c)
        }
        @available(*, unavailable, message: "@Invalidating is only available on properties of views") public var wrappedValue: Value { get { fatalError() } set { fatalError() } }
        @MainActor public static subscript<Owner: UIView>(_enclosingInstance view: Owner, wrapped wrapped: ReferenceWritableKeyPath<Owner, Value>, storage storage: ReferenceWritableKeyPath<Owner, Self>) -> Value {
            get { view[keyPath: storage].value }
            set {
                guard view[keyPath: storage].value != newValue else { return }
                view[keyPath: storage].value = newValue
                view[keyPath: storage].what.invalidate(view: view)
            }
        }
    }
}
extension UIViewInvalidating where Self == UIView.Invalidations.Display { public static var display: Self { .init() } }
extension UIViewInvalidating where Self == UIView.Invalidations.Layout { public static var layout: Self { .init() } }
extension UIViewInvalidating where Self == UIView.Invalidations.Constraints { public static var constraints: Self { .init() } }
extension UIViewInvalidating where Self == UIView.Invalidations.IntrinsicContentSize { public static var intrinsicContentSize: Self { .init() } }
extension UIViewInvalidating where Self == UIView.Invalidations.Configuration { public static var configuration: Self { .init() } }
extension UIContentSizeCategory {
    /// The new category's place in the user info of `didChangeNotification`
    public static var newValueUserInfoKey: String { "UIContentSizeCategoryNewValueKey" }
}

extension UIStoryboard {
    /// The page's class follows from where it is used.
    @MainActor @preconcurrency public func instantiateViewController<Page: UIViewController>(identifier: String, creator: ((NSCoder) -> Page?)? = nil) -> Page {
        guard let creator else { return instantiateViewController(withIdentifier: identifier) as! Page }
        return _instantiateViewController(identifier: identifier) { creator($0) } as! Page
    }
    @MainActor @preconcurrency public func instantiateInitialViewController<Page: UIViewController>(creator: ((NSCoder) -> Page?)? = nil) -> Page? {
        guard let creator else { return instantiateInitialViewController().map { $0 as! Page } }
        return _instantiateInitialViewController { creator($0) }.map { $0 as! Page }
    }
}
// Apple's module lets apps count with these, as in `.required - 1`
extension UILayoutPriority {
  nonisolated public static func + (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue + b) }
  nonisolated public static func - (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue - b) }
  nonisolated public static func += (a: inout Self, b: Float) { a = a + b }
  nonisolated public static func -= (a: inout Self, b: Float) { a = a - b }
}
extension UISegmentedControl { nonisolated public static var noSegment: Int { -1 } }
@available(swift, obsoleted: 4.2, renamed: "UISegmentedControl.noSegment") public var UISegmentedControlNoSegment: Int { -1 }
// Objective-C may let go of its block a little after the call, which `withoutActuallyEscaping` alone takes for an error. So the block
// only knows where the closure is, and doesn't own it.
@MainActor private func _borrowed(_ work: () -> Void, _ body: ((() -> Void)?) -> Void) {
    struct Box { let work: () -> Void }
    withoutActuallyEscaping(work) { work in
        withUnsafePointer(to: Box(work: work)) { box in
            var over = false
            body { if !over { box.pointee.work() } }
            over = true
        }
    }
}
// The closure runs before the call returns, so one that may not escape will do, and closures needn't write `self.`.
extension UITableView {
    public func performBatchUpdates(_ updates: () -> Void, completion: ((Bool) -> Void)? = nil) {
        _borrowed(updates) { performBatchUpdates($0, completion: completion) }
    }
}
extension UICollectionView {
    public func performBatchUpdates(_ updates: () -> Void, completion: ((Bool) -> Void)? = nil) {
        _borrowed(updates) { performBatchUpdates($0, completion: completion) }
    }
}
extension UIAction {
    /// The menu item that scans text with the camera. Here it asks the responder, and there is no camera to answer.
    public static func captureTextFromCamera(responder: any UIResponder & UIKeyInput, identifier: UIAction.Identifier?) -> UIAction {
        UIAction(title: "Scan Text", image: UIImage(systemName: "text.viewfinder"), identifier: identifier) { [weak responder] in responder?.captureTextFromCamera($0) }
    }
}
// The longer initializers of menu items. The shorter ones have default arguments in the two routes' own files.
extension UIAction {
    public convenience init(title: String = "", subtitle: String?, image: UIImage? = nil, selectedImage: UIImage? = nil, identifier: UIAction.Identifier? = nil,
                            discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping UIAction.Handler) {
        self.init(title: title, image: image, identifier: identifier, discoverabilityTitle: discoverabilityTitle, attributes: attributes, state: state, handler: handler)
        self.subtitle = subtitle
        self.selectedImage = selectedImage
    }
}
extension UIMenu {
    public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, identifier: UIMenu.Identifier? = nil, options: UIMenu.Options = [],
                            preferredElementSize: UIMenu.ElementSize, children: [UIMenuElement] = []) {
        self.init(title: title, image: image, identifier: identifier, options: options, children: children)
        self.subtitle = subtitle
        self.preferredElementSize = preferredElementSize
    }
}
extension UITextDirection {
    public static func storage(_ direction: UITextStorageDirection) -> UITextDirection { UITextDirection(rawValue: direction.rawValue) }
    public static func layout(_ direction: UITextLayoutDirection) -> UITextDirection { UITextDirection(rawValue: direction.rawValue) }
}
extension UIFocusSystem {
    public class func focusSystem(for environment: any UIFocusEnvironment) -> UIFocusSystem? { UIFocusSystem(for: environment) }
}
extension UINavigationItem {
    public var attributedTitle: AttributedString? { get { _attributedTitle.map { AttributedString($0) } } set { _attributedTitle = newValue.map { NSAttributedString($0) } } }
    public var attributedSubtitle: AttributedString? { get { _attributedSubtitle.map { AttributedString($0) } } set { _attributedSubtitle = newValue.map { NSAttributedString($0) } } }
    public var largeAttributedSubtitle: AttributedString? { get { _largeAttributedSubtitle.map { AttributedString($0) } } set { _largeAttributedSubtitle = newValue.map { NSAttributedString($0) } } }
}
extension UIViewController.Transition.ZoomOptions {
    /// Nil means the top of the page.
    public var alignmentRectProvider: ((AlignmentRectContext) -> CGRect?)? {
        get { _alignmentRectProvider.map { f in { let r = f($0); return r.isNull ? nil : r } } }
        set { _alignmentRectProvider = newValue.map { f in { f($0) ?? .null } } }
    }
}
/// How a navigation bar gets out of the way while its page scrolls. iOS 27
public struct UIBarMinimization: Equatable, Sendable {
    public var minimizationBehavior = UIBarMinimizationBehavior.automatic, restorationBehavior = UIBarMinimizationRestorationBehavior.automatic
    public var safeAreaAdjustment = UIBarMinimizationSafeAreaAdjustment.automatic
    public init() {}
}
extension UINavigationItem {
    /// Kept: the bar stays as tall as it is.
    public var navigationBarMinimization: UIBarMinimization {
        get {
            let o = _navigationBarMinimization; var m = UIBarMinimization()
            (m.minimizationBehavior, m.restorationBehavior, m.safeAreaAdjustment) = (o.minimizationBehavior, o.restorationBehavior, o.safeAreaAdjustment)
            return m
        }
        set {
            let o = _UIBarMinimization()
            (o.minimizationBehavior, o.restorationBehavior, o.safeAreaAdjustment) = (newValue.minimizationBehavior, newValue.restorationBehavior, newValue.safeAreaAdjustment)
            _navigationBarMinimization = o
        }
    }
}
extension UIListContentConfiguration.ImageProperties {
    /// For `reservedLayoutSize`: as much room as the system's symbols take
    public static var standardDimension: CGFloat { -1 }
}
extension UICellAccessory {
    public enum AccessoryType: Hashable { case disclosureIndicator, outlineDisclosure, checkmark, delete, insert, reorder, multiselect, popUpMenu, label, detail, customView(UIView) }
    public var accessoryType: AccessoryType {
        switch object {
        case is _UICellAccessoryDisclosureIndicator: .disclosureIndicator
        case is _UICellAccessoryOutlineDisclosure: .outlineDisclosure
        case is _UICellAccessoryCheckmark: .checkmark
        case is _UICellAccessoryDelete: .delete
        case is _UICellAccessoryInsert: .insert
        case is _UICellAccessoryReorder: .reorder
        case is _UICellAccessoryMultiselect: .multiselect
        case is _UICellAccessoryDetail: .detail
        case let o as _UICellAccessoryCustomView: .customView(o.customView)
        default: .label
        }
    }
}
extension UICommand {
    public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, selectedImage: UIImage? = nil, action: Selector, propertyList: Any? = nil,
                            alternates: [UICommandAlternate] = [], discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off) {
        self.init(title: title, image: state == .on ? selectedImage ?? image : image, action: action, propertyList: propertyList)
        self.subtitle = subtitle; self.discoverabilityTitle = discoverabilityTitle; self.attributes = attributes; self.state = state
        simSetAlternates(alternates)
    }
}
extension UIKeyCommand {
    public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, selectedImage: UIImage? = nil, action: Selector, input: String, modifierFlags: UIKeyModifierFlags = [],
                            propertyList: Any? = nil, alternates: [UICommandAlternate] = [], discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off) {
        self.init(title: title, image: state == .on ? selectedImage ?? image : image, action: action, input: input, modifierFlags: modifierFlags, propertyList: propertyList)
        self.subtitle = subtitle; self.discoverabilityTitle = discoverabilityTitle; self.attributes = attributes; self.state = state
        simSetAlternates(alternates)
    }
}
extension UITextView {
    /// Always one range here; of several, the first is selected.
    public var selectedRanges: [NSRange] {
        get { _selectedRanges.map { $0.rangeValue } }
        set { _selectedRanges = newValue.map { NSValue(range: $0) } }
    }
}

extension UICornerConfiguration {
    // The corners that share the first radius, and the other two.
    public static func uniformTopRadius(_ radius: UICornerRadius, bottomLeftRadius: UICornerRadius? = nil, bottomRightRadius: UICornerRadius? = nil) -> UICornerConfiguration {
        .corners(topLeftRadius: radius, topRightRadius: radius, bottomLeftRadius: bottomLeftRadius, bottomRightRadius: bottomRightRadius)
    }
    public static func uniformBottomRadius(_ radius: UICornerRadius, topLeftRadius: UICornerRadius? = nil, topRightRadius: UICornerRadius? = nil) -> UICornerConfiguration {
        .corners(topLeftRadius: topLeftRadius, topRightRadius: topRightRadius, bottomLeftRadius: radius, bottomRightRadius: radius)
    }
    public static func uniformLeftRadius(_ radius: UICornerRadius, topRightRadius: UICornerRadius? = nil, bottomRightRadius: UICornerRadius? = nil) -> UICornerConfiguration {
        .corners(topLeftRadius: radius, topRightRadius: topRightRadius, bottomLeftRadius: radius, bottomRightRadius: bottomRightRadius)
    }
    public static func uniformRightRadius(_ radius: UICornerRadius, topLeftRadius: UICornerRadius? = nil, bottomLeftRadius: UICornerRadius? = nil) -> UICornerConfiguration {
        .corners(topLeftRadius: topLeftRadius, topRightRadius: radius, bottomLeftRadius: bottomLeftRadius, bottomRightRadius: radius)
    }
    // Apple's radius takes a number too.
    @_disfavoredOverload public static func uniformCorners(radius: CGFloat) -> UICornerConfiguration { uniformCorners(radius: .fixed(radius)) }
    public static func uniformEdges(topRadius: CGFloat, bottomRadius: CGFloat) -> UICornerConfiguration { uniformEdges(topRadius: .fixed(topRadius), bottomRadius: .fixed(bottomRadius)) }
    public static func uniformEdges(leftRadius: CGFloat, rightRadius: CGFloat) -> UICornerConfiguration { uniformEdges(leftRadius: .fixed(leftRadius), rightRadius: .fixed(rightRadius)) }
}

extension UITabBarController.Sidebar {
    public typealias Delegate = UITabBarControllerSidebarDelegate
    public typealias Animating = UITabBarControllerSidebarAnimating
    public enum ScrollTarget { case header, footer, tab(UITab) }
    @MainActor public func scroll(to target: ScrollTarget, animated: Bool) {
        switch target {
        case .header: _scrollToHeader(animated: animated)
        case .footer: _scrollToFooter(animated: animated)
        case .tab(let t): _scroll(toTab: t, animated: animated)
        }
    }
}
extension UITabSidebarItem {
    /// What a row of the sidebar is for.
    public enum Content { case tab(UITab), action(UIAction) }
    @MainActor public var content: Content { tab.map { .tab($0) } ?? .action(action!) }
}
extension UITabSidebarItem.Request {
    @MainActor public var content: UITabSidebarItem.Content { tab.map { .tab($0) } ?? .action(action!) }
}
#if !SIM_OBJC_RUNTIME
/// Saved as text, in the same form as `string(for:)`.
extension NSCoder {
    public func encode(_ value: UIEdgeInsets, forKey key: String) { encode(NSCoder.string(for: value) as NSString, forKey: key) }
    public func decodeUIEdgeInsets(forKey key: String) -> UIEdgeInsets { (decodeObject(of: NSString.self, forKey: key) as String?).map { NSCoder.uiEdgeInsets(for: $0) } ?? .zero }
    public func encode(_ value: UIOffset, forKey key: String) { encode(NSCoder.string(for: value) as NSString, forKey: key) }
    public func decodeUIOffset(forKey key: String) -> UIOffset { (decodeObject(of: NSString.self, forKey: key) as String?).map { NSCoder.uiOffset(for: $0) } ?? .zero }
    public func encode(_ value: NSDirectionalEdgeInsets, forKey key: String) { encode(NSCoder.string(for: value) as NSString, forKey: key) }
    public func decodeDirectionalEdgeInsets(forKey key: String) -> NSDirectionalEdgeInsets { (decodeObject(of: NSString.self, forKey: key) as String?).map { NSCoder.nsDirectionalEdgeInsets(for: $0) } ?? .zero }
    public func encode(_ value: CGAffineTransform, forKey key: String) { encode(NSCoder.string(for: value) as NSString, forKey: key) }
    public func decodeCGAffineTransform(forKey key: String) -> CGAffineTransform { (decodeObject(of: NSString.self, forKey: key) as String?).map { NSCoder.cgAffineTransform(for: $0) } ?? .identity }
    public func encode(_ value: CGVector, forKey key: String) { encode(NSCoder.string(for: value) as NSString, forKey: key) }
    public func decodeCGVector(forKey key: String) -> CGVector { (decodeObject(of: NSString.self, forKey: key) as String?).map { NSCoder.cgVector(for: $0) } ?? .zero }
}
#endif

extension UISheetPresentationController {
    /// Nil keeps the system's radius.
    public var preferredCornerRadius: CGFloat? {
        get { _cornerRadius == UISheetPresentationControllerAutomaticDimension ? nil : _cornerRadius }
        set { _cornerRadius = newValue ?? UISheetPresentationControllerAutomaticDimension }
    }
}

extension UIPopoverPresentationControllerSourceItem {
    /// Where the view, bar button or tab is in another view. Nil if it isn't on the screen.
    @MainActor public func frame(in view: UIView) -> CGRect? {
        let place = (self as? UIView)?._place(in: view) ?? (self as? UITab)?._place(in: view) ?? (self as? UIBarButtonItem)?._place(in: view) ?? .null
        return place.isNull ? nil : place
    }
}

/// Makes what is shared only when it is needed. A subclass answers `item`.
open class UIActivityItemProvider: Operation, UIActivityItemSource, @unchecked Sendable {
    public let placeholderItem: Any?
    public private(set) var activityType: UIActivity.ActivityType?
    public init(placeholderItem: Any) { self.placeholderItem = placeholderItem }
    open var item: Any { placeholderItem ?? "" }
    open override func main() {}
    @MainActor open func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any { placeholderItem ?? "" }
    @MainActor open func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        self.activityType = activityType
        return item
    }
}

/// Whether people chose the app for a kind of task in Settings. There is no such choice here, so the answer is always no.
extension UIApplication {
    public struct Category: Hashable, Sendable {
        private let name: String
        public static let webBrowser = Category(name: "webBrowser")
    }
    public struct CategoryDefaultError: CustomNSError {
        public enum Code: Int, Sendable { case rateLimited = 1 }
        public static let errorDomain = "UIApplicationCategoryDefaultErrorDomain"
        public static let statusLastProvidedDateErrorKey = "UIApplicationCategoryDefaultStatusLastProvidedDateErrorKey"
        public static let retryAvailableDateErrorKey = "UIApplicationCategoryDefaultRetryAvailabilityDateErrorKey"
        public let code: Code
        public var errorCode: Int { code.rawValue }
    }
    public func isDefault(_ category: Category) throws -> Bool { false }
}

/// The name of iOS 15.4, before it moved into UIApplication.
public var UIApplicationOpenNotificationSettingsURLString: String { UIApplication.openNotificationSettingsURLString }

// Initializers and the like that Apple adds for Swift
extension UIInterfaceOrientation {
    public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
    public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
}

extension UIDevice { public typealias BatteryState = UIDeviceBatteryState }

extension UIDeviceOrientation {
    public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
    public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
    public var isFlat: Bool { self == .faceUp || self == .faceDown }
    public var isValidInterfaceOrientation: Bool { isPortrait || isLandscape }
}

extension UISlider.TrackConfiguration {
    public convenience init(allowsTickValuesOnly: Bool = true, neutralValue: Float = 0, enabledRange: ClosedRange<Float> = -.infinity ... .infinity, ticks: [Tick]) {
        self.init(ticks: ticks)
        _set(allowsTickValuesOnly, neutralValue, enabledRange)
    }
    public convenience init(allowsTickValuesOnly: Bool = true, neutralValue: Float = 0, enabledRange: ClosedRange<Float> = -.infinity ... .infinity, numberOfTicks: Int) {
        self.init(numberOfTicks: numberOfTicks)
        _set(allowsTickValuesOnly, neutralValue, enabledRange)
    }
    private func _set(_ only: Bool, _ neutral: Float, _ range: ClosedRange<Float>) { allowsTickValuesOnly = only; neutralValue = neutral; enabledRange = range }
    public var enabledRange: ClosedRange<Float> {
        get { minimumEnabledValue ... maximumEnabledValue }
        set { minimumEnabledValue = newValue.lowerBound; maximumEnabledValue = newValue.upperBound }
    }
}

extension UISlider.TrackConfiguration.Tick { public convenience init(position: Float) { self.init(position: position, title: nil, image: nil) } }

extension UIGraphicsPDFRenderer {
    public func writePDF(to url: URL, @_implicitSelfCapture withActions actions: (UIGraphicsPDFRendererContext) -> Void) throws {
        try withoutActuallyEscaping(actions) { try pdfData(actions: $0).write(to: url, options: .atomic) }
    }
}

extension UIViewController.Transition {
    public static func zoom(sourceViewProvider: @escaping (ZoomSourceViewProviderContext) -> UIView?) -> UIViewController.Transition { zoom(options: nil, sourceViewProvider: sourceViewProvider) }
}

extension UIPointerRegion { public convenience init(rect: CGRect) { self.init(rect: rect, identifier: nil) } }
extension UIButton {
    public typealias PointerStyleProvider = (UIButton, UIPointerEffect, UIPointerShape) -> UIPointerStyle?
    /// Kept, but never asked: there is no pointer.
    public var pointerStyleProvider: PointerStyleProvider? {
        get { pointerStyles[ObjectIdentifier(self)].flatMap { $0.button === self ? $0.style : nil } }
        set { pointerStyles = pointerStyles.filter { $0.value.button != nil }; pointerStyles[ObjectIdentifier(self)] = newValue.map { PointerStyle(button: self, style: $0) } }
    }
}
@MainActor private var pointerStyles: [ObjectIdentifier: PointerStyle] = [:]
private struct PointerStyle { weak var button: UIButton?; var style: UIButton.PointerStyleProvider }

extension UIControl {
  /// With a target and its selector as a pair, as Apple's Swift interface has it.
  public func enumerateEventHandlers(_ iterator: (UIAction?, (Any?, Selector)?, UIControl.Event, inout Bool) -> Void) {
    enumerateEventHandlers { (action: UIAction?, target: Any?, selector: Selector?, event: UIControl.Event, stop: UnsafeMutablePointer<ObjCBool>) in
      var ends = false; iterator(action, selector.map { (target, $0) }, event, &ends); if ends { stop.pointee = true }
    }
  }
}

extension UIButton { public typealias ConfigurationUpdateHandler = (UIButton) -> Void }

extension UISceneSessionActivationRequest {
    public convenience init(role: UISceneSession.Role = .windowApplication, userActivity: NSUserActivity? = nil, options: UIScene.ActivationRequestOptions?) {
        self.init(role: role); self.userActivity = userActivity; self.options = options
    }
    public convenience init(role: UISceneSession.Role = .windowApplication, userActivity: NSUserActivity?) { self.init(role: role, userActivity: userActivity, options: nil) }
    public convenience init(session: UISceneSession, userActivity: NSUserActivity? = nil, options: UIScene.ActivationRequestOptions?) {
        self.init(session: session); self.userActivity = userActivity; self.options = options
    }
    public convenience init(session: UISceneSession, userActivity: NSUserActivity?) { self.init(session: session, userActivity: userActivity, options: nil) }
}
