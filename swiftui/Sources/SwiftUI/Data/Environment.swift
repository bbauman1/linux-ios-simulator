import Foundation

public protocol EnvironmentKey {
    associatedtype Value
    static var defaultValue: Value { get }
}

private final class EnvironmentID: @unchecked Sendable {
    static let shared = EnvironmentID()
    private let lock = NSLock()
    private var last = 0
    func next() -> Int { lock.withLock { last += 1; return last } }
}

public struct EnvironmentValues: CustomStringConvertible {
    private var values: [ObjectIdentifier: Any] = [:]
    /// Two environments with the same id hold the same values.
    private(set) var id = 0

    public init() {}

    public subscript<K: EnvironmentKey>(key: K.Type) -> K.Value {
        get {
            guard let value = values[ObjectIdentifier(key)] else { return K.defaultValue }
            return value as! K.Value
        }
        set {
            if let old = values[ObjectIdentifier(key)], valuesMatch(old as! K.Value, newValue) { return }
            values[ObjectIdentifier(key)] = newValue
            id = EnvironmentID.shared.next()
        }
    }
    func object<T: AnyObject>(_ type: T.Type) -> T? { values[ObjectIdentifier(type)] as? T }
    mutating func setObject<T: AnyObject>(_ object: T?) {
        guard self.object(T.self) !== object else { return }
        values[ObjectIdentifier(T.self)] = object
        id = EnvironmentID.shared.next()
    }
    public subscript<T: Observable & AnyObject>(type: T.Type) -> T? {
        get { object(type) }
        set { setObject(newValue) }
    }
    func holdsSame(as other: EnvironmentValues) -> Bool {
        guard id != other.id else { return true }
        return values.count == other.values.count && values.allSatisfy { key, value in
            func matches<T>(_ value: T) -> Bool { (other.values[key] as? T).map { valuesMatch(value, $0) } ?? false }
            return _openExistential(value, do: matches)
        }
    }
    /// What parts of a page that are shown elsewhere, such as the buttons in the bar, take from the page: the app's own objects and values,
    /// and some of SwiftUI's, as measured on iOS 18.0 and 27.2. The tint goes with each toolbar item.
    var handedOn: EnvironmentValues {
        var copy = self
        copy.values = values.filter { HandedKeys.contains($0.key) }
        if copy.values.count != values.count { copy.id = EnvironmentID.shared.next() }
        return copy
    }
    mutating func take(_ handed: EnvironmentValues) {
        guard !handed.values.isEmpty else { return }
        values.merge(handed.values) { $1 }
        id = EnvironmentID.shared.next()
    }
    public var description: String { "EnvironmentValues(\(values.count) values)" }
}

@propertyWrapper
public struct Environment<Value>: DynamicProperty {
    private let read: (EnvironmentValues) -> Value
    private var value: Value?
    /// Set when the value comes from state, as for `isSearching`: each body then reads it again, so that it updates with the state.
    private var live: EnvironmentValues?
    private let source: AnyHashable
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) {
        read = { $0[keyPath: keyPath] }
        source = keyPath
    }
    public init(_ type: Value.Type) where Value: AnyObject & Observable {
        read = {
            guard let object = $0.object(type) else {
                fatalError("No Observable object of type \(type) found. A View.environment(_:) for \(type) may be missing as an ancestor of this view.")
            }
            return object
        }
        source = ObjectIdentifier(type)
    }
    public init<T: AnyObject & Observable>(_ type: T.Type) where Value == T? {
        read = { $0.object(type) }
        source = ObjectIdentifier(type)
    }
    public var wrappedValue: Value { live.map(read) ?? value ?? read(EnvironmentValues()) }
}
// Its closures only read through key paths and types.
extension Environment: @unchecked Sendable where Value: Sendable {}
extension Environment: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) {
        let reads = StateLocationBase.reads, current = read(env)
        value = current
        live = StateLocationBase.reads == reads ? nil : env
        let read = read
        slot.environmentIsCurrent = { valuesMatch(read($0), current) }
    }
}
extension Environment: ViewValueComparable {
    static var isFilledIn: Bool { true }
    func isSameViewValue(as other: Any) -> Bool { (other as? Environment<Value>)?.source == source }
}

public enum ColorScheme: CaseIterable, Hashable, Sendable { case light, dark }
public enum ColorSchemeContrast: CaseIterable, Hashable, Sendable { case standard, increased }
public enum LayoutDirection: CaseIterable, Hashable, Sendable { case leftToRight, rightToLeft }
public enum UserInterfaceSizeClass: Hashable, Sendable { case compact, regular }
public enum ScenePhase: Comparable, Hashable, Sendable { case background, inactive, active }
public enum DynamicTypeSize: Int, CaseIterable, Comparable, Hashable, Sendable {
    case xSmall, small, medium, large, xLarge, xxLarge, xxxLarge
    case accessibility1, accessibility2, accessibility3, accessibility4, accessibility5
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
    public var isAccessibilitySize: Bool { self >= .accessibility1 }
}

public struct OpenURLAction {
    public struct Result {
        let handled: Bool
        /// What the system opens instead of the link itself.
        var other: URL?
        public static let handled = Result(handled: true)
        public static let discarded = Result(handled: true, wasDropped: true)
        public static let systemAction = Result(handled: false)
        public static func systemAction(_ url: URL) -> Result { Result(handled: false, other: url) }
        /// There is no browser to show inside the app, so the link leads out of it either way.
        public static func systemAction(prefersInApp: Bool) -> Result { systemAction }
        public static func systemAction(_ url: URL, prefersInApp: Bool) -> Result { systemAction(url) }
        var wasDropped = false
        init(handled: Bool, other: URL? = nil, wasDropped: Bool = false) { (self.handled, self.other, self.wasDropped) = (handled, other, wasDropped) }
    }
    /// Leaves the app for a link. There is no other app here, so it says where the link leads. Hosts can put their own way in.
    @_spi(Host) nonisolated(unsafe) public static var system: (URL) -> Bool = { url in
        if ViewHost.opensLinks(like: url) {  // a link to the app itself
            Task { @MainActor in _ = ViewHost.open(url) }
            return true
        }
        FileHandle.standardError.write(Data("[SwiftUI] The app opens \(url.absoluteString)\n".utf8))
        return true
    }
    /// There is no browser to show inside the app, so the link leads out of it either way.
    @MainActor public func callAsFunction(_ url: URL, prefersInApp: Bool) { callAsFunction(url) }
    let handler: (URL) -> Result
    public init(handler: @escaping (URL) -> Result) { self.handler = handler }
    public func callAsFunction(_ url: URL) { callAsFunction(url) { _ in } }
    public func callAsFunction(_ url: URL, completion: @escaping (_ accepted: Bool) -> Void) {
        let result = handler(url)
        completion(result.handled ? !result.wasDropped : Self.system(result.other ?? url))
    }
}
public struct DismissAction {
    let action: @MainActor () -> Void
    var latest: LatestAction?
    @MainActor public func callAsFunction() { action() }
}
/// An action that is made anew with every update, for environment values that should stay the same meanwhile.
final class LatestAction {
    @MainActor var action: @MainActor () -> Void = {}
    nonisolated init() {}
    @MainActor func dismissal(_ action: @escaping @MainActor () -> Void) -> DismissAction {
        self.action = action
        return DismissAction(action: { self.action() }, latest: self)
    }
}
/// Puts an action in the environment that stays the same there while the view that gives it runs again and gives a new one.
struct SteadyAction<Action, Value>: ViewModifier {
    @MainActor final class Latest {
        var action: Action?
        var value: Value?
        nonisolated init() {}
    }
    let keyPath: WritableKeyPath<EnvironmentValues, Value?>, action: Action
    /// Makes the value for the environment, which asks for the newest action whenever it is used.
    let make: @MainActor (_ newest: @escaping @MainActor () -> Action) -> Value
    /// How the value joins the one from further out. Without it, it takes its place.
    var add: (@MainActor (inout Value?, Value) -> Void)?
    @State private var latest = Latest()
    @State private var newest = Latest()
    func body(content: Content) -> some View {
        newest.action = action
        if latest.value == nil { latest.value = make { [newest] in newest.action! } }
        return content.changeEnvironment(keyPath, by: ObjectIdentifier(latest)) { [value = latest.value, add] in if let add, let value { add(&$0, value) } else { $0 = value } }
    }
}
extension DismissAction: ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool { latest != nil && (other as? Self)?.latest === latest }
}

/// Which values `handedOn` has. Keys are found by their type, whose name says which module it is from.
enum HandedKeys {
    nonisolated(unsafe) private static var known: [ObjectIdentifier: Bool] = [Keys.Enabled.self, Keys.CurrentLocale.self, Keys.CurrentCalendar.self, Keys.CurrentTimeZone.self, Keys.OpenURL.self, Keys.Dismiss.self, EditModeKey.self, Keys.CurrentFont.self, Keys.LineLimit.self]
        .reduce(into: [:]) { $0[ObjectIdentifier($1 as Any.Type)] = true }
    private static let lock = NSLock()
    static func contains(_ key: ObjectIdentifier) -> Bool {
        lock.withLock {
            if let known = known[key] { return known }
            let name = String(reflecting: unsafeBitCast(key, to: Any.Type.self)), isOurs = name.hasPrefix("SwiftUI.") || name.hasPrefix("SwiftUIHosting.")
            known[key] = !isOurs
            return !isOurs
        }
    }
}
extension View {
    /// For a part of a page that is shown somewhere else.
    nonisolated func taking(_ handed: EnvironmentValues) -> some View { transformEnvironment(\.self) { $0.take(handed) } }
}
/// Gives the parts of a page that are shown elsewhere to `place`, with what the page sees.
struct HandingOn: ViewModifier {
    let part: AnyView, place: @Sendable (inout BarContent, AnyView) -> Void
    @Environment(\.handedOn) private var handed
    func body(content: Content) -> some View { content.transformPreference(BarKey.self) { [part, place, handed] in place(&$0, AnyView(part.taking(handed))) } }
}

/// Key types for the built-in environment values.
private enum Keys {
    struct Scheme: EnvironmentKey { static var defaultValue: ColorScheme { .light } }
    struct Contrast: EnvironmentKey { static var defaultValue: ColorSchemeContrast { .standard } }
    struct Direction: EnvironmentKey { static var defaultValue: LayoutDirection { .leftToRight } }
    struct Horizontal: EnvironmentKey { static var defaultValue: UserInterfaceSizeClass? { .compact } }
    struct Vertical: EnvironmentKey { static var defaultValue: UserInterfaceSizeClass? { .regular } }
    struct Phase: EnvironmentKey { static var defaultValue: ScenePhase { .active } }
    struct TypeSize: EnvironmentKey { static var defaultValue: DynamicTypeSize { .large } }
    struct Scale: EnvironmentKey { static var defaultValue: CGFloat { 3 } }
    struct Enabled: EnvironmentKey { static var defaultValue: Bool { true } }
    struct CurrentFont: EnvironmentKey { static var defaultValue: Font? { nil } }
    struct LineLimit: EnvironmentKey { static var defaultValue: Int? { nil } }
    struct LineSpacing: EnvironmentKey { static var defaultValue: CGFloat { 0 } }
    struct ScaleFactor: EnvironmentKey { static var defaultValue: CGFloat { 1 } }
    struct MultilineAlignment: EnvironmentKey { static var defaultValue: TextAlignment { .leading } }
    struct Truncation: EnvironmentKey { static var defaultValue: Text.TruncationMode { .tail } }
    struct CurrentLocale: EnvironmentKey { static var defaultValue: Locale { Locale(identifier: "en_US") } }
    struct CurrentCalendar: EnvironmentKey { static var defaultValue: Calendar { .current } }
    struct CurrentTimeZone: EnvironmentKey { static var defaultValue: TimeZone { .current } }
    struct OpenURL: EnvironmentKey { static var defaultValue: OpenURLAction { OpenURLAction { _ in .systemAction } } }
    struct Dismiss: EnvironmentKey { static var defaultValue: DismissAction { DismissAction {} } }
    struct Presented: EnvironmentKey { static var defaultValue: Bool { false } }
    struct RowHeight: EnvironmentKey { static var defaultValue: CGFloat { 44 } }
    struct StackAxis: EnvironmentKey { static var defaultValue: Axis? { nil } }
    struct Foreground: EnvironmentKey { static var defaultValue: AnyShapeStyle? { nil } }
    struct Tint: EnvironmentKey { static var defaultValue: AnyShapeStyle? { nil } }
    enum Accent: EnvironmentKey { static var defaultValue: Color? { nil } }
}

extension EnvironmentValues {
    public var colorScheme: ColorScheme { get { self[Keys.Scheme.self] } set { self[Keys.Scheme.self] = newValue } }
    public var colorSchemeContrast: ColorSchemeContrast { _accessibilitySettings.contains(.increaseContrast) ? .increased : self[Keys.Contrast.self] }
    public var layoutDirection: LayoutDirection { get { self[Keys.Direction.self] } set { self[Keys.Direction.self] = newValue } }
    public var horizontalSizeClass: UserInterfaceSizeClass? { get { self[Keys.Horizontal.self] } set { self[Keys.Horizontal.self] = newValue } }
    public var verticalSizeClass: UserInterfaceSizeClass? { get { self[Keys.Vertical.self] } set { self[Keys.Vertical.self] = newValue } }
    public var scenePhase: ScenePhase { get { self[Keys.Phase.self] } set { self[Keys.Phase.self] = newValue } }
    /// Whether the app is in front and its controls look active.
    public var appearsActive: Bool { get { self[AppearsActiveKey.self] ?? (scenePhase == .active) } set { self[AppearsActiveKey.self] = newValue } }
    public var dynamicTypeSize: DynamicTypeSize { get { self[Keys.TypeSize.self] } set { self[Keys.TypeSize.self] = newValue } }
    public var displayScale: CGFloat { get { self[Keys.Scale.self] } set { self[Keys.Scale.self] = newValue } }
    public var pixelLength: CGFloat { 1 / displayScale }
    public var isEnabled: Bool { get { self[Keys.Enabled.self] } set { self[Keys.Enabled.self] = newValue } }
    public var font: Font? { get { self[Keys.CurrentFont.self] } set { self[Keys.CurrentFont.self] = newValue?.over(font) } }
    public var lineLimit: Int? { get { self[Keys.LineLimit.self] } set { self[Keys.LineLimit.self] = newValue } }
    public var lineSpacing: CGFloat { get { self[Keys.LineSpacing.self] } set { self[Keys.LineSpacing.self] = newValue } }
    public var minimumScaleFactor: CGFloat { get { self[Keys.ScaleFactor.self] } set { self[Keys.ScaleFactor.self] = newValue } }
    public var multilineTextAlignment: TextAlignment { get { self[Keys.MultilineAlignment.self] } set { self[Keys.MultilineAlignment.self] = newValue } }
    public var truncationMode: Text.TruncationMode { get { self[Keys.Truncation.self] } set { self[Keys.Truncation.self] = newValue } }
    public var locale: Locale { get { self[Keys.CurrentLocale.self] } set { self[Keys.CurrentLocale.self] = newValue } }
    public var calendar: Calendar { get { self[Keys.CurrentCalendar.self] } set { self[Keys.CurrentCalendar.self] = newValue } }
    public var timeZone: TimeZone { get { self[Keys.CurrentTimeZone.self] } set { self[Keys.CurrentTimeZone.self] = newValue } }
    public var openURL: OpenURLAction { get { self[Keys.OpenURL.self] } set { self[Keys.OpenURL.self] = newValue } }
    public internal(set) var dismiss: DismissAction { get { self[Keys.Dismiss.self] } set { self[Keys.Dismiss.self] = newValue } }
    public internal(set) var isPresented: Bool { get { self[Keys.Presented.self] } set { self[Keys.Presented.self] = newValue } }
    /// For a page that UIKit presents or pushes: `dismiss` takes it away.
    public mutating func _useDismiss(isPresented: Bool, _ action: @escaping @MainActor () -> Void) { self.isPresented = isPresented; dismiss = DismissAction(action: action) }
    public var defaultMinListRowHeight: CGFloat { get { self[Keys.RowHeight.self] } set { self[Keys.RowHeight.self] = newValue } }
    /// The axis of the nearest stack, which Spacer and Divider follow.
    var stackAxis: Axis? { get { self[Keys.StackAxis.self] } set { self[Keys.StackAxis.self] = newValue } }
    var foregroundStyle: AnyShapeStyle? {
        get { self[Keys.Foreground.self] }
        // `.secondary` means a level of the style that was there.
        set { self[Keys.Foreground.self] = (newValue?.style as? HierarchicalShapeStyle).flatMap { self[Keys.Foreground.self]?.level($0.level) } ?? newValue }
    }
    /// What the app itself set around a control.
    var appForeground: AnyShapeStyle? { foregroundStyle.flatMap { $0.isContainers ? nil : $0 } }
    var tint: AnyShapeStyle? { get { self[Keys.Tint.self] } set { self[Keys.Tint.self] = newValue } }
    /// The color of `accentColor`, which `tint` does not change.
    var accent: Color? { get { self[Keys.Accent.self] } set { self[Keys.Accent.self] = newValue } }
}

// MARK: - Modifiers that change the environment

/// What a modifier changes in the environment. Not an AnyHashable: to make one, Swift looks through every library for each new kind of value
/// that a path leads to, a millisecond each in a large app.
enum EnvironmentKeyName {
    case path(AnyKeyPath), object(ObjectIdentifier)
    static func == (a: Self, b: Self) -> Bool {
        switch (a, b) {
        case (.path(let a), .path(let b)): a === b || a == b
        case (.object(let a), .object(let b)): a == b
        default: false
        }
    }
}
struct EnvironmentChange {
    let key: EnvironmentKeyName
    let value: Any
    /// Whether this modifier writes the same thing as an earlier one with this key and value.
    let isSame: (Any) -> Bool
    let apply: (inout EnvironmentValues) -> Void
    /// Whether two environments agree on what this modifier writes, for one that only knows after it has written.
    let agrees: ((EnvironmentValues, EnvironmentValues) -> Bool)?
}
/// The value tells more than the closures that were made with it.
extension EnvironmentChange: ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool { (other as? Self).map { agrees == nil && $0.agrees == nil && key == $0.key && isSame($0.value) } ?? false }
    func isSameHeldValue(as other: Any, for purpose: Purpose) -> Bool { isSameViewValue(as: other) && (other as? Self).map { valuesMatch(value, $0.value, for: purpose) } == true }
}
struct EnvironmentModifierView<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, change: EnvironmentChange
    nonisolated init(content: Content, key: EnvironmentKeyName, value: Any, isSame: @escaping (Any) -> Bool, apply: @escaping (inout EnvironmentValues) -> Void, agrees: ((EnvironmentValues, EnvironmentValues) -> Bool)? = nil) {
        (self.content, change) = (content, EnvironmentChange(key: key, value: value, isSame: isSame, apply: apply, agrees: agrees))
    }
    func makeNode(_ context: NodeContext) -> Node { EnvironmentNode<Content>(context) }
}
final class EnvironmentNode<Content: View>: Node {
    private var child: Node?
    private var derived: EnvironmentValues?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        child = reconcile(child, apart { take(view, env) }, derived!)
    }
    private func take(_ view: any View, _ env: EnvironmentValues) -> any View {
        let old = self.view
        let oldID = self.env.id
        super.update(view, env)
        let (content, new): (any View, EnvironmentChange) = look(view, as: EnvironmentModifierView<Content>.self) { ($0.pointee.content, $0.pointee.change) }
        // Keep the derived environment, and so its id, while nothing it depends on changed.
        let (hasSameKey, isSame): (Bool, Bool) = old.map { look($0, as: EnvironmentModifierView<Content>.self) { old in
            guard old.pointee.change.key == new.key else { return (false, false) }
            return (true, new.isSame(old.pointee.change.value))
        } } ?? (false, false)
        if derived == nil || env.id != oldID || !isSame {
            var next = env
            new.apply(&next)
            if let derived, env.id == oldID, hasSameKey, new.agrees?(derived, next) == true { return content }
            derived = next
        }
        return content
    }
}

extension View {
    nonisolated public func environment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, _ value: V) -> some View {
        EnvironmentModifierView(content: self, key: .path(keyPath), value: value,
                                isSame: { ($0 as? V).map { valuesMatch($0, value) } ?? false },
                                apply: { $0[keyPath: keyPath] = value })
    }
    nonisolated public func environment<T: AnyObject & Observable>(_ object: T?) -> some View { environmentReference(object) }
    nonisolated public func environmentObject<T: ObservableObject>(_ object: T) -> some View { environmentReference(object) }
    nonisolated private func environmentReference<T: AnyObject>(_ object: T?) -> some View {
        EnvironmentModifierView(content: self, key: .object(ObjectIdentifier(T.self)), value: object as Any,
                                isSame: { ($0 as? T) === object }, apply: { $0.setObject(object) })
    }
    nonisolated public func transformEnvironment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, transform: @escaping (inout V) -> Void) -> some View {
        EnvironmentModifierView(content: self, key: .path(keyPath), value: 0, isSame: { _ in false },
                                apply: { transform(&$0[keyPath: keyPath]) }, agrees: { a, b in
                                    let (a, b) = (a[keyPath: keyPath], b[keyPath: keyPath])
                                    if let a = a as? EnvironmentValues, let b = b as? EnvironmentValues { return a.holdsSame(as: b) }
                                    return valuesMatch(a, b)
                                })
    }
    /// For a change that depends on nothing but `value` and what was there. While both stay the same, nothing inside updates.
    /// Styles need this, because what they become in the environment are closures, which can't be compared.
    nonisolated func changeEnvironment<V, W>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, by value: W, transform: @escaping (inout V) -> Void) -> some View {
        EnvironmentModifierView(content: self, key: .path(keyPath), value: value, isSame: { ($0 as? W).map { valuesMatch($0, value) } ?? false },
                                apply: { transform(&$0[keyPath: keyPath]) })
    }
    nonisolated public func font(_ font: Font?) -> some View { environment(\.font, font) }
    nonisolated public func lineLimit(_ number: Int?) -> some View { environment(\.lineLimit, number).environment(\.minimumLines, 1) }
    nonisolated public func lineLimit(_ limit: Int, reservesSpace: Bool) -> some View { environment(\.lineLimit, limit).environment(\.minimumLines, reservesSpace ? limit : 1) }
    nonisolated public func lineLimit(_ limit: ClosedRange<Int>) -> some View { environment(\.lineLimit, limit.upperBound).environment(\.minimumLines, limit.lowerBound) }
    nonisolated public func lineLimit(_ limit: PartialRangeFrom<Int>) -> some View { environment(\.lineLimit, nil).environment(\.minimumLines, limit.lowerBound) }
    nonisolated public func lineLimit(_ limit: PartialRangeThrough<Int>) -> some View { environment(\.lineLimit, limit.upperBound).environment(\.minimumLines, 1) }
    nonisolated public func lineSpacing(_ spacing: CGFloat) -> some View { environment(\.lineSpacing, spacing) }
    nonisolated public func minimumScaleFactor(_ factor: CGFloat) -> some View { environment(\.minimumScaleFactor, factor) }
    nonisolated public func multilineTextAlignment(_ alignment: TextAlignment) -> some View { environment(\.multilineTextAlignment, alignment) }
    nonisolated public func truncationMode(_ mode: Text.TruncationMode) -> some View { environment(\.truncationMode, mode) }
    nonisolated public func disabled(_ disabled: Bool) -> some View { changeEnvironment(\.isEnabled, by: disabled) { $0 = $0 && !disabled } }
    nonisolated public func foregroundStyle<S: ShapeStyle>(_ style: S) -> some View { environment(\.foregroundStyle, AnyShapeStyle(style)) }
    nonisolated func containerForeground<S: ShapeStyle>(_ style: S) -> some View { var style = AnyShapeStyle(style); style.isContainers = true; return environment(\.foregroundStyle, style) }
    nonisolated public func foregroundColor(_ color: Color?) -> some View { environment(\.foregroundStyle, color.map { AnyShapeStyle($0) }) }
    nonisolated public func tint<S: ShapeStyle>(_ tint: S) -> some View { environment(\.prominentTint, nil).environment(\.tint, AnyShapeStyle(tint)) }
    nonisolated public func tint(_ tint: Color?) -> some View { environment(\.prominentTint, nil).environment(\.tint, tint.map { AnyShapeStyle($0) }) }
    nonisolated public func colorScheme(_ colorScheme: ColorScheme) -> some View { environment(\.colorScheme, colorScheme) }
    nonisolated public func accentColor(_ color: Color?) -> some View { environment(\.tint, color.map { var style = AnyShapeStyle($0); style.isAccent = true; return style }).environment(\.accent, color) }
    nonisolated public func dynamicTypeSize(_ size: DynamicTypeSize) -> some View { environment(\.dynamicTypeSize, size) }
    /// Keeps the text size within a range.
    nonisolated public func dynamicTypeSize<T: RangeExpression>(_ range: T) -> some View where T.Bound == DynamicTypeSize {
        transformEnvironment(\.dynamicTypeSize) { size in
            guard !range.contains(size) else { return }
            size = DynamicTypeSize.allCases.filter { range.contains($0) }.min { abs($0.rawValue - size.rawValue) < abs($1.rawValue - size.rawValue) } ?? size
        }
    }
    /// The first style is for everything. The others are what `.secondary` and `.tertiary` mean inside, and color the layers of symbols.
    nonisolated public func foregroundStyle<A: ShapeStyle, B: ShapeStyle>(_ primary: A, _ secondary: B) -> some View { foregroundStyle(LeveledStyles(styles: [AnyShapeStyle(primary), AnyShapeStyle(secondary)])) }
    nonisolated public func foregroundStyle<A: ShapeStyle, B: ShapeStyle, C: ShapeStyle>(_ primary: A, _ secondary: B, _ tertiary: C) -> some View { foregroundStyle(LeveledStyles(styles: [AnyShapeStyle(primary), AnyShapeStyle(secondary), AnyShapeStyle(tertiary)])) }
}

// Lets `@Environment(\.self)` detect changes.
extension EnvironmentValues: ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool { (other as? EnvironmentValues)?.id == id }
}
private struct AppearsActiveKey: EnvironmentKey { static var defaultValue: Bool? { nil } }
