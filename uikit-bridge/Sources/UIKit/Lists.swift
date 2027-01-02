import SimObjC
// Content configurations, cell registrations and diffable data sources, which are Swift structs and generic types for apps.

/// A struct that stands for an Objective-C object.
public protocol _SIMValue { var _pointer: _P { get } }
let _values: [_P: (_P) -> Any] = Dictionary(uniqueKeysWithValues: _generatedValues().compactMap { v in so_class(v.0).map { ($0, v.1) } })

// MARK: Content configurations

public protocol UIConfigurationState { var traitCollection: UITraitCollection { get } }
extension UICellConfigurationState: UIConfigurationState {
    public typealias DragState = UICellConfigurationDragState
    public typealias DropState = UICellConfigurationDropState
    /// The app's own states. Objective-C keeps a number for each value.
    public subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? {
        get { _TraitValues.value(_ref.customState(forKey: key)) }
        set { _own(); _ref.setCustomState(newValue.map { _TraitValues.number($0) }, forKey: key) }
    }
}
extension UIViewConfigurationState: UIConfigurationState {
    public subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? {
        get { _TraitValues.value(_ref.customState(forKey: key)) }
        set { _own(); _ref.setCustomState(newValue.map { _TraitValues.number($0) }, forKey: key) }
    }
}
extension UIContentUnavailableConfigurationState: UIConfigurationState {}
extension UIBackgroundConfiguration {
    public func updated(for state: any UIConfigurationState) -> Self {
        let on = (state as? UICellConfigurationState).map { $0.isSelected || $0.isHighlighted } ?? (state as? UIViewConfigurationState).map { $0.isSelected || $0.isHighlighted }
        return _ref.simUpdated(whenOn: on ?? false)
    }
    public var backgroundColorTransformer: UIConfigurationColorTransformer? {
        get { _ref.backgroundColorTransformer.map { .init($0) } } set { _own(); _ref.backgroundColorTransformer = newValue?.transform }
    }
    public var strokeColorTransformer: UIConfigurationColorTransformer? {
        get { _ref.strokeColorTransformer.map { .init($0) } } set { _own(); _ref.strokeColorTransformer = newValue?.transform }
    }
}

public protocol UIContentConfiguration {
    @MainActor func makeContentView() -> any UIView & UIContentView
    func updated(for state: any UIConfigurationState) -> Self
}
extension UIListContentConfiguration { public func updated(for state: any UIConfigurationState) -> Self { self } }
extension UIContentUnavailableConfiguration {
    public func updated(for state: any UIConfigurationState) -> Self { (state as? UIContentUnavailableConfigurationState).map { updatedConfiguration(for: $0) } ?? self }
}

/// Carries an app's own content configuration through Objective-C.
final class _ContentBox: _SIMObject, _UIContentConfiguration, @unchecked Sendable {
    let value: any UIContentConfiguration
    init(_ v: any UIContentConfiguration) { value = v; super.init() }
    @MainActor func makeContentView() -> any UIView & UIContentView { value.makeContentView() }
    static let prepared: Void = {  // it never changes, so a copy is the same object
        let copy: @convention(c) (_P, _P, _P?) -> _P? = { o, _, _ in so_retain(o) }
        so_add_method(_classes.objc(for: _ContentBox.self), so_sel("copyWithZone:"), unsafeBitCast(copy, to: _P.self), "@@:^v", nil)
        // Cells ask for the look in their new state.
        let update: @convention(c) (_P, _P, _P?) -> _P? = { o, _, s in
            guard let s, let box = _w(_ContentBox.self, o), let state = _values[so_object_class(s)]?(s) as? any UIConfigurationState else { return so_autorelease(so_retain(o)) }
            return so_autorelease(so_retain(_content(box.value.updated(for: state))))
        }
        so_add_method(_classes.objc(for: _ContentBox.self), so_sel("updatedConfigurationForState:"), unsafeBitCast(update, to: _P.self), "@@:@", nil)
    }()
}
func _content(_ c: any UIContentConfiguration) -> _P {
    if let v = c as? any _SIMValue { return v._pointer }
    _ = _ContentBox.prepared
    let box = _ContentBox(c)
    return withExtendedLifetime(box) { so_autorelease(so_retain(box._o)) }  // nothing else keeps the box until here
}
func _contentValue(_ p: _P) -> any UIContentConfiguration {
    if let make = _values[so_object_class(p)] { return make(p) as! any UIContentConfiguration }
    return _w(_ContentBox.self, p)!.value
}

public struct UIConfigurationTextAttributesTransformer {
    public let transform: (AttributeContainer) -> AttributeContainer
    public init(_ transform: @escaping (AttributeContainer) -> AttributeContainer) { self.transform = transform }
    public func callAsFunction(_ input: AttributeContainer) -> AttributeContainer { transform(input) }
}
public struct UIConfigurationColorTransformer {
    public let transform: (UIColor) -> UIColor
    public init(_ transform: @escaping (UIColor) -> UIColor) { self.transform = transform }
    public func callAsFunction(_ input: UIColor) -> UIColor { transform(input) }
}
private func _attributes(_ t: UIConfigurationTextAttributesTransformer?) -> (([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any])? {
    t.map { t in { _dictionary(t.transform(_container($0))) } }
}
private func _transformer(_ f: (([NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any])?) -> UIConfigurationTextAttributesTransformer? {
    f.map { f in .init { _container(f(_dictionary($0))) } }
}
extension UIButton.Configuration {
    public typealias Size = UIButtonConfigurationSize
    public typealias CornerStyle = UIButtonConfigurationCornerStyle
    public typealias TitleAlignment = UIButtonConfigurationTitleAlignment
    public var attributedTitle: AttributedString? {
        get { _ref.attributedTitle.map { AttributedString($0) } } set { _own(); _ref.attributedTitle = newValue.map { NSAttributedString($0) } }
    }
    public var attributedSubtitle: AttributedString? {
        get { _ref.attributedSubtitle.map { AttributedString($0) } } set { _own(); _ref.attributedSubtitle = newValue.map { NSAttributedString($0) } }
    }
    public var titleTextAttributesTransformer: UIConfigurationTextAttributesTransformer? {
        get { _transformer(_ref.titleTextAttributesTransformer) } set { _own(); _ref.titleTextAttributesTransformer = _attributes(newValue) }
    }
    public var subtitleTextAttributesTransformer: UIConfigurationTextAttributesTransformer? {
        get { _transformer(_ref.subtitleTextAttributesTransformer) } set { _own(); _ref.subtitleTextAttributesTransformer = _attributes(newValue) }
    }
    public var imageColorTransformer: UIConfigurationColorTransformer? {
        get { _ref.imageColorTransformer.map { .init($0) } } set { _own(); _ref.imageColorTransformer = newValue?.transform }
    }
}

// MARK: Attributed strings

extension AttributeScopes {
    public var uiKit: UIKitAttributes.Type { UIKitAttributes.self }
    public struct UIKitAttributes: AttributeScope {
        public let font: FontAttribute
        public let foregroundColor: ForegroundColorAttribute
        public let backgroundColor: BackgroundColorAttribute
        public let kern: KernAttribute
        public let underlineStyle: UnderlineStyleAttribute
        public let underlineColor: UnderlineColorAttribute
        public let strikethroughColor: StrikethroughColorAttribute
        public let strikethroughStyle: StrikethroughStyleAttribute
        public let baselineOffset: BaselineOffsetAttribute
        public let paragraphStyle: ParagraphStyleAttribute
        public let tracking: TrackingAttribute
        public let ligature: LigatureAttribute
        public let strokeColor: StrokeColorAttribute
        public let strokeWidth: StrokeWidthAttribute
        public let obliqueness: ObliquenessAttribute
        public let expansion: ExpansionAttribute
        public let shadow: ShadowAttribute
        public let attachment: AttachmentAttribute
        public let foundation: FoundationAttributes
        public enum TrackingAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.tracking.rawValue }
        public enum LigatureAttribute: AttributedStringKey { public typealias Value = Int; public static let name = NSAttributedString.Key.ligature.rawValue }
        public enum StrokeColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.strokeColor.rawValue }
        public enum StrokeWidthAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.strokeWidth.rawValue }
        public enum ObliquenessAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.obliqueness.rawValue }
        public enum ExpansionAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.expansion.rawValue }
        public enum ShadowAttribute: AttributedStringKey { public typealias Value = NSShadow; public static let name = NSAttributedString.Key.shadow.rawValue }
        public enum AttachmentAttribute: AttributedStringKey { public typealias Value = NSTextAttachment; public static let name = NSAttributedString.Key.attachment.rawValue }
        public enum FontAttribute: AttributedStringKey { public typealias Value = UIFont; public static let name = NSAttributedString.Key.font.rawValue }
        public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.foregroundColor.rawValue }
        public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.backgroundColor.rawValue }
        public enum KernAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.kern.rawValue }
        public enum UnderlineStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = NSAttributedString.Key.underlineStyle.rawValue }
        public enum UnderlineColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.underlineColor.rawValue }
        public enum StrikethroughColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.strikethroughColor.rawValue }
        public enum StrikethroughStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = NSAttributedString.Key.strikethroughStyle.rawValue }
        public enum BaselineOffsetAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.baselineOffset.rawValue }
        public enum ParagraphStyleAttribute: AttributedStringKey { public typealias Value = NSParagraphStyle; public static let name = NSAttributedString.Key.paragraphStyle.rawValue }
    }
}
extension AttributeDynamicLookup {
    // SwiftUI has attributes of the same names, which win where both are visible
    @_disfavoredOverload public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.UIKitAttributes, T>) -> T { self[T.self] }
}
private typealias _U = AttributeScopes.UIKitAttributes
private let _link = NSAttributedString.Key(rawValue: "NSLink")
func _dictionary(_ c: AttributeContainer) -> [NSAttributedString.Key: Any] {
    var d: [NSAttributedString.Key: Any] = [:]
    d[.font] = c[_U.FontAttribute.self]
    d[.foregroundColor] = c[_U.ForegroundColorAttribute.self]
    d[.backgroundColor] = c[_U.BackgroundColorAttribute.self]
    d[.kern] = c[_U.KernAttribute.self]
    d[.underlineStyle] = c[_U.UnderlineStyleAttribute.self]?.rawValue
    d[.underlineColor] = c[_U.UnderlineColorAttribute.self]
    d[.strikethroughColor] = c[_U.StrikethroughColorAttribute.self]
    d[.strikethroughStyle] = c[_U.StrikethroughStyleAttribute.self]?.rawValue
    d[.baselineOffset] = c[_U.BaselineOffsetAttribute.self]
    d[.paragraphStyle] = c[_U.ParagraphStyleAttribute.self]
    d[.tracking] = c[_U.TrackingAttribute.self]
    d[.ligature] = c[_U.LigatureAttribute.self]
    d[.strokeColor] = c[_U.StrokeColorAttribute.self]
    d[.strokeWidth] = c[_U.StrokeWidthAttribute.self]
    d[.obliqueness] = c[_U.ObliquenessAttribute.self]
    d[.expansion] = c[_U.ExpansionAttribute.self]
    d[.shadow] = c[_U.ShadowAttribute.self]
    d[.attachment] = c[_U.AttachmentAttribute.self]
    d[_link] = c[AttributeScopes.FoundationAttributes.LinkAttribute.self]
    return d
}
extension Dictionary where Key == NSAttributedString.Key, Value == Any {
    public init(_ attributes: AttributeContainer) { self = _dictionary(attributes) }
    /// Every attribute that UIKit knows, whichever scope is named
    public init<S: AttributeScope>(_ attributes: AttributeContainer, including scope: KeyPath<AttributeScopes, S.Type>) throws { self = _dictionary(attributes) }
    public init<S: AttributeScope>(_ attributes: AttributeContainer, including scope: S.Type) throws { self = _dictionary(attributes) }
}
extension AttributeContainer { public init(_ attributes: [NSAttributedString.Key: Any]) { self = _container(attributes) } }
func _container(_ d: [NSAttributedString.Key: Any]) -> AttributeContainer {
    var c = AttributeContainer()
    func number(_ k: NSAttributedString.Key) -> CGFloat? { (d[k] as? CGFloat) ?? (d[k] as? Double).map { CGFloat($0) } ?? (d[k] as? Int).map { CGFloat($0) } }
    func style(_ k: NSAttributedString.Key) -> NSUnderlineStyle? { (d[k] as? NSUnderlineStyle) ?? number(k).map { NSUnderlineStyle(rawValue: Int($0)) } }
    c[_U.FontAttribute.self] = d[.font] as? UIFont
    c[_U.ForegroundColorAttribute.self] = d[.foregroundColor] as? UIColor
    c[_U.BackgroundColorAttribute.self] = d[.backgroundColor] as? UIColor
    c[_U.KernAttribute.self] = number(.kern)
    c[_U.UnderlineStyleAttribute.self] = style(.underlineStyle)
    c[_U.UnderlineColorAttribute.self] = d[.underlineColor] as? UIColor
    c[_U.StrikethroughColorAttribute.self] = d[.strikethroughColor] as? UIColor
    c[_U.StrikethroughStyleAttribute.self] = style(.strikethroughStyle)
    c[_U.BaselineOffsetAttribute.self] = number(.baselineOffset)
    c[_U.ParagraphStyleAttribute.self] = d[.paragraphStyle] as? NSParagraphStyle
    c[_U.TrackingAttribute.self] = number(.tracking)
    c[_U.LigatureAttribute.self] = number(.ligature).map { Int($0) }
    c[_U.StrokeColorAttribute.self] = d[.strokeColor] as? UIColor
    c[_U.StrokeWidthAttribute.self] = number(.strokeWidth)
    c[_U.ObliquenessAttribute.self] = number(.obliqueness)
    c[_U.ExpansionAttribute.self] = number(.expansion)
    c[_U.ShadowAttribute.self] = d[.shadow] as? NSShadow
    c[_U.AttachmentAttribute.self] = d[.attachment] as? NSTextAttachment
    c[AttributeScopes.FoundationAttributes.LinkAttribute.self] = d[_link] as? URL
    return c
}
// FoundationAdditions has the initializers that turn one kind of attributed string into the other. It asks for these by name.
@_cdecl("tapsim_attributes_to_objc") public func _attributesToObjC(_ container: UnsafeRawPointer, _ result: UnsafeMutableRawPointer) {
    result.assumingMemoryBound(to: [NSAttributedString.Key: Any].self).pointee = _dictionary(container.assumingMemoryBound(to: AttributeContainer.self).pointee)
}
@_cdecl("tapsim_attributes_from_objc") public func _attributesFromObjC(_ attributes: UnsafeRawPointer, _ result: UnsafeMutableRawPointer) {
    result.assumingMemoryBound(to: AttributeContainer.self).pointee = _container(attributes.assumingMemoryBound(to: [NSAttributedString.Key: Any].self).pointee)
}

// MARK: Accessories

public struct UICellAccessory {
    let object: _UICellAccessory
    init(_ o: _UICellAccessory, _ tint: UIColor?, _ displayed: DisplayedState = .always, hidden: Bool? = nil) {
        object = o
        if let tint { o.tintColor = tint }
        o.displayedState = displayed == .always ? .always : displayed == .whenEditing ? .whenEditing : .whenNotEditing
        if let hidden { o.isHidden = hidden }
    }
    init(_p p: _P) { object = _w(_UICellAccessory.self, p)! }
    var _pointer: _P { object._o }

    public enum DisplayedState: Hashable, Sendable { case always, whenEditing, whenNotEditing }
    public enum Placement { case leading(displayed: DisplayedState = .always), trailing(displayed: DisplayedState = .always) }
    public enum LayoutDimension: Hashable, Sendable { case actual, standard, custom(CGFloat) }
    public struct DisclosureIndicatorOptions {
        public var isHidden: Bool?, reservedLayoutWidth: LayoutDimension?, tintColor: UIColor?
        public init(isHidden: Bool? = nil, reservedLayoutWidth: LayoutDimension? = nil, tintColor: UIColor? = nil) { self.isHidden = isHidden; self.reservedLayoutWidth = reservedLayoutWidth; self.tintColor = tintColor }
    }
    public typealias CheckmarkOptions = DisclosureIndicatorOptions
    public typealias DetailOptions = DisclosureIndicatorOptions
    public struct DeleteOptions {
        public var isHidden: Bool?, reservedLayoutWidth: LayoutDimension?, tintColor: UIColor?, backgroundColor: UIColor?
        public init(isHidden: Bool? = nil, reservedLayoutWidth: LayoutDimension? = nil, tintColor: UIColor? = nil, backgroundColor: UIColor? = nil) {
            self.isHidden = isHidden; self.reservedLayoutWidth = reservedLayoutWidth; self.tintColor = tintColor; self.backgroundColor = backgroundColor
        }
    }
    public typealias InsertOptions = DeleteOptions
    public typealias MultiselectOptions = DeleteOptions
    public struct ReorderOptions {
        public var isHidden: Bool?, reservedLayoutWidth: LayoutDimension?, tintColor: UIColor?, showsVerticalSeparator: Bool?
        public init(isHidden: Bool? = nil, reservedLayoutWidth: LayoutDimension? = nil, tintColor: UIColor? = nil, showsVerticalSeparator: Bool? = nil) {
            self.isHidden = isHidden; self.reservedLayoutWidth = reservedLayoutWidth; self.tintColor = tintColor; self.showsVerticalSeparator = showsVerticalSeparator
        }
    }
    public struct OutlineDisclosureOptions {
        public enum Style: Hashable, Sendable { case automatic, header, cell }
        public var style: Style, isHidden: Bool?, reservedLayoutWidth: LayoutDimension?, tintColor: UIColor?
        public init(style: Style = .automatic, isHidden: Bool? = nil, reservedLayoutWidth: LayoutDimension? = nil, tintColor: UIColor? = nil) {
            self.style = style; self.isHidden = isHidden; self.reservedLayoutWidth = reservedLayoutWidth; self.tintColor = tintColor
        }
    }
    public typealias ActionHandler = () -> Void
    public struct LabelOptions {
        public var isHidden: Bool?, reservedLayoutWidth: LayoutDimension?, tintColor: UIColor?, font: UIFont?, adjustsFontForContentSizeCategory: Bool?
        public init(isHidden: Bool? = nil, reservedLayoutWidth: LayoutDimension? = nil, tintColor: UIColor? = nil, font: UIFont? = nil, adjustsFontForContentSizeCategory: Bool? = nil) {
            self.isHidden = isHidden; self.reservedLayoutWidth = reservedLayoutWidth; self.tintColor = tintColor; self.font = font; self.adjustsFontForContentSizeCategory = adjustsFontForContentSizeCategory
        }
    }
    public struct CustomViewConfiguration {
        public var customView: UIView, placement: Placement, isHidden: Bool?, reservedLayoutWidth: LayoutDimension?, tintColor: UIColor?, maintainsFixedSize: Bool?
        public init(customView: UIView, placement: Placement, isHidden: Bool? = nil, reservedLayoutWidth: LayoutDimension? = nil, tintColor: UIColor? = nil, maintainsFixedSize: Bool? = nil) {
            self.customView = customView; self.placement = placement; self.isHidden = isHidden; self.reservedLayoutWidth = reservedLayoutWidth; self.tintColor = tintColor; self.maintainsFixedSize = maintainsFixedSize
        }
    }
    public static func disclosureIndicator(displayed: DisplayedState = .always, options: DisclosureIndicatorOptions = .init()) -> UICellAccessory { .init(_UICellAccessoryDisclosureIndicator(), options.tintColor, displayed, hidden: options.isHidden) }
    public static func checkmark(displayed: DisplayedState = .always, options: CheckmarkOptions = .init()) -> UICellAccessory { .init(_UICellAccessoryCheckmark(), options.tintColor, displayed, hidden: options.isHidden) }
    public static func label(text: String, displayed: DisplayedState = .always, options: LabelOptions = .init()) -> UICellAccessory {
        let l = _UICellAccessoryLabel(text: text)
        if let f = options.font { l.font = f }
        return .init(l, options.tintColor, displayed, hidden: options.isHidden)
    }
    public static func customView(configuration: CustomViewConfiguration) -> UICellAccessory {
        let o = _UICellAccessoryCustomView(customView: configuration.customView)
        switch configuration.placement {
        case .leading(let displayed): o.placement = .leading; return .init(o, configuration.tintColor, displayed, hidden: configuration.isHidden)
        case .trailing(let displayed): return .init(o, configuration.tintColor, displayed, hidden: configuration.isHidden)
        }
    }
    /// Opens the row's trailing swipe actions unless there is an action handler.
    public static func delete(displayed: DisplayedState = .whenEditing, options: DeleteOptions = .init(), actionHandler: ActionHandler? = nil) -> UICellAccessory {
        let o = _UICellAccessoryDelete(); o.actionHandler = actionHandler
        return .init(o, options.tintColor ?? options.backgroundColor, displayed, hidden: options.isHidden)
    }
    public static func insert(displayed: DisplayedState = .whenEditing, options: InsertOptions = .init(), actionHandler: ActionHandler? = nil) -> UICellAccessory {
        let o = _UICellAccessoryInsert(); o.actionHandler = actionHandler
        return .init(o, options.tintColor ?? options.backgroundColor, displayed, hidden: options.isHidden)
    }
    public static func reorder(displayed: DisplayedState = .whenEditing, options: ReorderOptions = .init()) -> UICellAccessory {
        let o = _UICellAccessoryReorder()
        if let s = options.showsVerticalSeparator { o.showsVerticalSeparator = s }
        return .init(o, options.tintColor, displayed, hidden: options.isHidden)
    }
    public static func multiselect(displayed: DisplayedState = .whenEditing, options: MultiselectOptions = .init()) -> UICellAccessory {
        .init(_UICellAccessoryMultiselect(), options.tintColor ?? options.backgroundColor, displayed, hidden: options.isHidden)
    }
    public static func detail(displayed: DisplayedState = .always, options: DetailOptions = .init(), actionHandler: ActionHandler? = nil) -> UICellAccessory {
        let o = _UICellAccessoryDetail(); o.actionHandler = actionHandler
        return .init(o, options.tintColor, displayed, hidden: options.isHidden)
    }
    public static func outlineDisclosure(displayed: DisplayedState = .always, options: OutlineDisclosureOptions = .init(), actionHandler: ActionHandler? = nil) -> UICellAccessory {
        let o = _UICellAccessoryOutlineDisclosure(); o.actionHandler = actionHandler
        o.style = options.style == .header ? .header : options.style == .cell ? .cell : .automatic
        return .init(o, options.tintColor, displayed, hidden: options.isHidden)
    }
}

// MARK: Registrations

extension UICollectionView {
    @preconcurrency @MainActor public struct CellRegistration<Cell: UICollectionViewCell, Item> {
        public typealias Handler = (_ cell: Cell, _ indexPath: IndexPath, _ itemIdentifier: Item) -> Void
        let id = "registration " + UUID().uuidString, nib: UINib?, handler: Handler
        public init(handler: @escaping Handler) { nib = nil; self.handler = handler }
        public init(cellNib: UINib, handler: @escaping Handler) { nib = cellNib; self.handler = handler }
    }
    @preconcurrency @MainActor public struct SupplementaryRegistration<Supplementary: UICollectionReusableView> {
        public typealias Handler = (_ supplementaryView: Supplementary, _ elementKind: String, _ indexPath: IndexPath) -> Void
        let id = "registration " + UUID().uuidString, kind: String, nib: UINib?, handler: Handler
        public init(elementKind: String, handler: @escaping Handler) { kind = elementKind; nib = nil; self.handler = handler }
        public init(supplementaryNib: UINib, elementKind: String, handler: @escaping Handler) { kind = elementKind; nib = supplementaryNib; self.handler = handler }
    }
    public func dequeueConfiguredReusableCell<Cell: UICollectionViewCell, Item>(using r: CellRegistration<Cell, Item>, for indexPath: IndexPath, item: Item?) -> Cell {
        if let nib = r.nib { register(nib, forCellWithReuseIdentifier: r.id) } else { register(Cell.self, forCellWithReuseIdentifier: r.id) }
        let cell = dequeueReusableCell(withReuseIdentifier: r.id, for: indexPath) as! Cell
        if let item { r.handler(cell, indexPath, item) }
        return cell
    }
    public func dequeueConfiguredReusableSupplementary<View: UICollectionReusableView>(using r: SupplementaryRegistration<View>, for indexPath: IndexPath) -> View {
        if let nib = r.nib { register(nib, forSupplementaryViewOfKind: r.kind, withReuseIdentifier: r.id) }
        else { register(View.self, forSupplementaryViewOfKind: r.kind, withReuseIdentifier: r.id) }
        let view = dequeueReusableSupplementaryView(ofKind: r.kind, withReuseIdentifier: r.id, for: indexPath) as! View
        r.handler(view, r.kind, indexPath)
        return view
    }
}

// MARK: Diffable data

public struct NSDiffableDataSourceSnapshot<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
    typealias S = SectionIdentifierType
    typealias I = ItemIdentifierType
    var sections: [(id: S, items: [I])] = []
    public private(set) var reloadedSectionIdentifiers: [SectionIdentifierType] = []
    public private(set) var reloadedItemIdentifiers: [ItemIdentifierType] = []
    public private(set) var reconfiguredItemIdentifiers: [ItemIdentifierType] = []
    public init() {}

    public var numberOfItems: Int { sections.reduce(0) { $0 + $1.items.count } }
    public var numberOfSections: Int { sections.count }
    public var sectionIdentifiers: [SectionIdentifierType] { sections.map(\.id) }
    public var itemIdentifiers: [ItemIdentifierType] { sections.flatMap(\.items) }
    public func numberOfItems(inSection s: SectionIdentifierType) -> Int { sections[place(s)].items.count }
    public func itemIdentifiers(inSection s: SectionIdentifierType) -> [ItemIdentifierType] { sections[place(s)].items }
    public func sectionIdentifier(containingItem i: ItemIdentifierType) -> SectionIdentifierType? { find(i).map { sections[$0.0].id } }
    public func indexOfItem(_ i: ItemIdentifierType) -> Int? { itemIdentifiers.firstIndex(of: i) }
    public func indexOfSection(_ s: SectionIdentifierType) -> Int? { sections.firstIndex { $0.id == s } }

    public mutating func appendItems(_ items: [ItemIdentifierType], toSection s: SectionIdentifierType? = nil) {
        precondition(!sections.isEmpty, "There are currently no sections in the data source. Please add a section first.")
        sections[s.map(place) ?? sections.count - 1].items += items
    }
    public mutating func insertItems(_ items: [ItemIdentifierType], beforeItem i: ItemIdentifierType) { let (s, n) = spot(i); sections[s].items.insert(contentsOf: items, at: n) }
    public mutating func insertItems(_ items: [ItemIdentifierType], afterItem i: ItemIdentifierType) { let (s, n) = spot(i); sections[s].items.insert(contentsOf: items, at: n + 1) }
    public mutating func deleteItems(_ items: [ItemIdentifierType]) { let gone = Set(items); for s in sections.indices { sections[s].items.removeAll { gone.contains($0) } } }
    public mutating func deleteAllItems() { sections = [] }
    public mutating func moveItem(_ i: ItemIdentifierType, beforeItem other: ItemIdentifierType) { precondition(i != other); deleteItems([i]); insertItems([i], beforeItem: other) }
    public mutating func moveItem(_ i: ItemIdentifierType, afterItem other: ItemIdentifierType) { precondition(i != other); deleteItems([i]); insertItems([i], afterItem: other) }
    public mutating func reloadItems(_ items: [ItemIdentifierType]) { reloadedItemIdentifiers += items }
    public mutating func reconfigureItems(_ items: [ItemIdentifierType]) { reconfiguredItemIdentifiers += items }

    public mutating func appendSections(_ ids: [SectionIdentifierType]) { sections += ids.map { ($0, []) } }
    public mutating func insertSections(_ ids: [SectionIdentifierType], beforeSection s: SectionIdentifierType) { sections.insert(contentsOf: ids.map { ($0, []) }, at: place(s)) }
    public mutating func insertSections(_ ids: [SectionIdentifierType], afterSection s: SectionIdentifierType) { sections.insert(contentsOf: ids.map { ($0, []) }, at: place(s) + 1) }
    public mutating func deleteSections(_ ids: [SectionIdentifierType]) { let gone = Set(ids); sections.removeAll { gone.contains($0.id) } }
    public mutating func moveSection(_ s: SectionIdentifierType, beforeSection other: SectionIdentifierType) { let x = sections.remove(at: place(s)); sections.insert(x, at: place(other)) }
    public mutating func moveSection(_ s: SectionIdentifierType, afterSection other: SectionIdentifierType) { let x = sections.remove(at: place(s)); sections.insert(x, at: place(other) + 1) }
    public mutating func reloadSections(_ ids: [SectionIdentifierType]) { reloadedSectionIdentifiers += ids }

    private func place(_ s: S) -> Int { guard let n = indexOfSection(s) else { fatalError("Invalid section identifier for snapshot: \(s)") }; return n }
    private func find(_ i: I) -> (Int, Int)? { for (s, x) in sections.enumerated() { if let n = x.items.firstIndex(of: i) { return (s, n) } }; return nil }
    private func spot(_ i: I) -> (Int, Int) { guard let p = find(i) else { fatalError("Invalid item identifier specified: \(i)") }; return p }
    func path(_ i: I) -> IndexPath? { find(i).map { IndexPath(item: $0.1, section: $0.0) } }
    func item(_ p: IndexPath) -> I? { sections.indices.contains(p.section) && sections[p.section].items.indices.contains(p.item) ? sections[p.section].items[p.item] : nil }
    /// Without the marks for one update.
    var settled: Self { var s = self; s.reloadedSectionIdentifiers = []; s.reloadedItemIdentifiers = []; s.reconfiguredItemIdentifiers = []; return s }
}

/// The items of one section as a tree, for lists whose rows open and close.
public struct NSDiffableDataSourceSectionSnapshot<ItemIdentifierType: Hashable> {
    typealias I = ItemIdentifierType
    public private(set) var rootItems: [ItemIdentifierType] = []
    private var below: [I: [I]] = [:], above: [I: I] = [:], known: Set<I> = [], open: Set<I> = []
    public init() {}

    public var items: [ItemIdentifierType] { walk(rootItems) { _ in true } }
    public var visibleItems: [ItemIdentifierType] { walk(rootItems, open.contains) }
    public var expandedItems: [ItemIdentifierType] { items.filter(open.contains) }
    public func contains(_ item: ItemIdentifierType) -> Bool { known.contains(item) }
    public func isExpanded(_ item: ItemIdentifierType) -> Bool { open.contains(need(item)) }
    public func isVisible(_ item: ItemIdentifierType) -> Bool { var i = need(item); while let p = above[i] { if !open.contains(p) { return false }; i = p }; return true }
    public func level(of item: ItemIdentifierType) -> Int { var i = need(item), n = 0; while let p = above[i] { n += 1; i = p }; return n }
    public func index(of item: ItemIdentifierType) -> Int? { items.firstIndex(of: item) }
    public func parent(of child: ItemIdentifierType) -> ItemIdentifierType? { above[need(child)] }
    public func snapshot(of parent: ItemIdentifierType, includingParent: Bool = false) -> NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> {
        var s = Self()
        s.graft(self, includingParent ? [need(parent)] : below[need(parent)] ?? [], to: nil, at: 0)
        return s
    }
    public func visualDescription() -> String {
        items.map { String(repeating: "  ", count: level(of: $0)) + (below[$0, default: []].isEmpty ? "*" : open.contains($0) ? "-" : "+") + " \($0)\n" }.joined()
    }

    public mutating func append(_ items: [ItemIdentifierType], to parent: ItemIdentifierType? = nil) {
        if let parent { _ = need(parent) }
        put(items, to: parent, at: children(parent).count)
    }
    public mutating func insert(_ items: [ItemIdentifierType], before item: ItemIdentifierType) { let (p, n) = spot(item); put(items, to: p, at: n) }
    public mutating func insert(_ items: [ItemIdentifierType], after item: ItemIdentifierType) { let (p, n) = spot(item); put(items, to: p, at: n + 1) }
    public mutating func insert(_ snapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, before item: ItemIdentifierType) { let (p, n) = spot(item); graft(snapshot, snapshot.rootItems, to: p, at: n) }
    @discardableResult
    public mutating func insert(_ snapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, after item: ItemIdentifierType) -> ItemIdentifierType {
        let (p, n) = spot(item)
        graft(snapshot, snapshot.rootItems, to: p, at: n + 1)
        return snapshot.rootItems.last ?? item
    }
    public mutating func replace(childrenOf parent: ItemIdentifierType, using snapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>) {
        for c in children(need(parent)) { drop(c) }
        below[parent] = nil
        graft(snapshot, snapshot.rootItems, to: parent, at: 0)
    }
    public mutating func delete(_ items: [ItemIdentifierType]) {
        for i in items where known.contains(i) {  // it may have gone with its parent
            let (p, n) = spot(i)
            if let p { below[p]!.remove(at: n) } else { rootItems.remove(at: n) }
            drop(i)
        }
    }
    public mutating func deleteAll() { self = Self() }
    public mutating func expand(_ items: [ItemIdentifierType]) { for i in items { open.insert(need(i)) } }
    public mutating func collapse(_ items: [ItemIdentifierType]) { for i in items { open.remove(need(i)) } }

    private func need(_ i: I) -> I { precondition(known.contains(i), "Item \(i) is not in the section snapshot"); return i }
    private func children(_ p: I?) -> [I] { p.map { below[$0] ?? [] } ?? rootItems }
    private func spot(_ i: I) -> (I?, Int) { let p = above[need(i)]; return (p, children(p).firstIndex(of: i)!) }
    private func walk(_ from: [I], _ into: (I) -> Bool) -> [I] { from.flatMap { i in [i] + (into(i) ? walk(below[i] ?? [], into) : []) } }
    private mutating func put(_ new: [I], to parent: I?, at n: Int) {
        for i in new {
            precondition(known.insert(i).inserted, "Item identifiers must be unique: \(i) is already in the section snapshot")
            above[i] = parent
        }
        if let parent { below[parent, default: []].insert(contentsOf: new, at: n) } else { rootItems.insert(contentsOf: new, at: n) }
    }
    private mutating func graft(_ s: Self, _ branches: [I], to parent: I?, at n: Int) {
        put(branches, to: parent, at: n)
        for b in branches {
            if s.open.contains(b) { open.insert(b) }
            if let c = s.below[b], !c.isEmpty { graft(s, c, to: b, at: 0) }
        }
    }
    private mutating func drop(_ i: I) { for c in below[i] ?? [] { drop(c) }; below[i] = nil; above[i] = nil; known.remove(i); open.remove(i) }
}
/// What the user changed by dragging an item.
public struct NSDiffableDataSourceTransaction<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
    public let initialSnapshot, finalSnapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>
    public let difference: CollectionDifference<ItemIdentifierType>
    public let sectionTransactions: [NSDiffableDataSourceSectionTransaction<SectionIdentifierType, ItemIdentifierType>]
}
public struct NSDiffableDataSourceSectionTransaction<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
    public let sectionIdentifier: SectionIdentifierType
    public let initialSnapshot, finalSnapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>
    public let difference: CollectionDifference<ItemIdentifierType>
}

/// Objective-C sees a number in place of each section and item. Equal values get the same number.
final class _Numbers<Value: Hashable> {
    private var numbers: [Value: Int] = [:], values: [Int: Value] = [:], last = 0
    func number(_ v: Value) -> NSNumber {
        let n = numbers[v] ?? { last += 1; numbers[v] = last; return last }()
        values[n] = v  // the newest of several equal values
        return NSNumber(value: n)
    }
    func value(_ n: NSNumber) -> Value { values[n.intValue]! }
    func keep(_ used: Set<Value>) { for (v, n) in numbers where !used.contains(v) { numbers[v] = nil; values[n] = nil } }
}
@MainActor final class _Differ<S: Hashable, I: Hashable> {
    var current = NSDiffableDataSourceSnapshot<S, I>()
    let sections = _Numbers<S>(), items = _Numbers<I>()
    func objc(_ s: NSDiffableDataSourceSnapshot<S, I>) -> _NSDiffableDataSourceSnapshot {
        items.keep(Set(current.itemIdentifiers).union(s.itemIdentifiers)); sections.keep(Set(current.sectionIdentifiers).union(s.sectionIdentifiers))
        let o = _NSDiffableDataSourceSnapshot()
        for x in s.sections {
            let n = sections.number(x.id)
            o.appendSections(withIdentifiers: [n])
            if !x.items.isEmpty { o.appendItems(withIdentifiers: x.items.map(items.number), intoSectionWithIdentifier: n) }
        }
        if !s.reloadedSectionIdentifiers.isEmpty { o.reloadSections(withIdentifiers: s.reloadedSectionIdentifiers.map(sections.number)) }
        if !s.reloadedItemIdentifiers.isEmpty { o.reloadItems(withIdentifiers: s.reloadedItemIdentifiers.map(items.number)) }
        if !s.reconfiguredItemIdentifiers.isEmpty { o.reconfigureItems(withIdentifiers: s.reconfiguredItemIdentifiers.map(items.number)) }
        current = s.settled
        return o
    }
}

private func _providerBlock<View, Cell: _SIMObject>(_ f: @escaping (View, IndexPath, NSNumber) -> Cell?) -> _P? {
    typealias F = (_P?, _P?, _P?) -> _P?
    let g: F = { v, p, n in _returned(f(_w(View.self, v)!, _indexPath(p!), _number(n!))) }
    return _block(g, unsafeBitCast({ b, v, p, n in _closure(b!, F.self)(v, p, n) } as @convention(c) (_P?, _P?, _P?, _P?) -> _P?, to: _P.self))
}
private func _makeDataSource(_ f: _P, _ o: _P, _ sel: Int, _ view: _SIMObject, _ block: _P?) -> _P? {
    unsafeBitCast(f, to: (@convention(c) (_P, _P, _P?, _P?) -> _P?).self)(o, _S[sel]!, view._o, block)
}
private func _applySnapshot(_ o: _SIMObject, _ s: _NSDiffableDataSourceSnapshot, animatingDifferences: Bool, completion: (() -> Void)?) {
    let block = completion.map { c in _block(c, unsafeBitCast({ b in _closure(b!, (() -> Void).self)() } as @convention(c) (_P?) -> Void, to: _P.self)) }
    unsafeBitCast(_imp(o, _sel_apply), to: (@convention(c) (_P, _P, _P?, UInt8, _P?) -> Void).self)(o._o, _S[_sel_apply]!, s._o, animatingDifferences ? 1 : 0, block)
}
private func _reloadSnapshot(_ o: _SIMObject, _ s: _NSDiffableDataSourceSnapshot) {
    unsafeBitCast(_imp(o, _sel_applyReload), to: (@convention(c) (_P, _P, _P?) -> Void).self)(o._o, _S[_sel_applyReload]!, s._o)
}

@preconcurrency @MainActor
open class UICollectionViewDiffableDataSource<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>: _UICollectionViewDiffableDataSource, @unchecked Sendable {
    public typealias CellProvider = (_ collectionView: UICollectionView, _ indexPath: IndexPath, _ itemIdentifier: ItemIdentifierType) -> UICollectionViewCell?
    public typealias SupplementaryViewProvider = (_ collectionView: UICollectionView, _ elementKind: String, _ indexPath: IndexPath) -> UICollectionReusableView?
    let differ = _Differ<SectionIdentifierType, ItemIdentifierType>()
    private var trees: [SectionIdentifierType: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>] = [:]  // of the sections that have one

    public struct ReorderingHandlers {
        /// Items can't be moved without it.
        public var canReorderItem: ((ItemIdentifierType) -> Bool)?
        public var willReorder: ((NSDiffableDataSourceTransaction<SectionIdentifierType, ItemIdentifierType>) -> Void)?
        public var didReorder: ((NSDiffableDataSourceTransaction<SectionIdentifierType, ItemIdentifierType>) -> Void)?
        public init() {}
    }
    public struct SectionSnapshotHandlers<ItemType: Hashable> {
        public var shouldExpandItem: ((ItemType) -> Bool)?
        public var willExpandItem: ((ItemType) -> Void)?
        public var shouldCollapseItem: ((ItemType) -> Bool)?
        public var willCollapseItem: ((ItemType) -> Void)?
        public var snapshotForExpandingParent: ((ItemType, NSDiffableDataSourceSectionSnapshot<ItemType>) -> NSDiffableDataSourceSectionSnapshot<ItemType>)?
        public init() {}
    }
    open var reorderingHandlers = ReorderingHandlers()
    open var sectionSnapshotHandlers = SectionSnapshotHandlers<ItemIdentifierType>()
    public init(collectionView: UICollectionView, cellProvider: @escaping CellProvider) {
        _begin(); super.init()
        let items = differ.items
        let provider: (UICollectionView, IndexPath, NSNumber) -> UICollectionViewCell? = { cellProvider($0, $1, items.value($2)) }
        if _end() { _construct(self, _sel_initCollection) { o, f in _makeDataSource(f, o, _sel_initCollection, collectionView, _providerBlock(provider)) } }
        simToggle = { [weak self] p in self?.toggle(p) }
        simBranch = { [weak self] p in
            guard let self, let i = self.differ.current.item(p), let t = self.trees[self.differ.current.sections[p.section].id] else { return -1 }
            return t.level(of: i) * 2 + (t.isExpanded(i) ? 1 : 0)
        }
    }
    open func snapshot() -> NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> { differ.current }
    open func apply(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
        prune(snapshot)
        _applySnapshot(self, differ.objc(snapshot), animatingDifferences: animatingDifferences, completion: completion)
    }
    open func applySnapshotUsingReloadData(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, completion: (() -> Void)? = nil) {
        prune(snapshot)
        _reloadSnapshot(self, differ.objc(snapshot)); completion?()
    }

    open func apply(_ snapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, to section: SectionIdentifierType, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
        var all = differ.current
        if all.indexOfSection(section) == nil { all.appendSections([section]) }
        all.deleteItems(all.itemIdentifiers(inSection: section))
        all.appendItems(snapshot.visibleItems, toSection: section)
        trees[section] = snapshot
        apply(all, animatingDifferences: animatingDifferences, completion: completion)
    }
    open func snapshot(for section: SectionIdentifierType) -> NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> {
        if let t = trees[section] { return t }
        var t = NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>()
        if differ.current.indexOfSection(section) != nil { t.append(differ.current.itemIdentifiers(inSection: section)) }
        return t
    }
    // A tree is forgotten once a plain snapshot gives its section other items.
    private func prune(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>) {
        for (id, t) in trees where s.indexOfSection(id).map({ s.sections[$0].items != t.visibleItems }) ?? true { trees[id] = nil }
    }
    private func toggle(_ p: IndexPath) {
        guard let i = differ.current.item(p), let section = sectionIdentifier(for: p.section), var t = trees[section], t.contains(i) else { return }
        let h = sectionSnapshotHandlers
        if t.isExpanded(i) {
            guard h.shouldCollapseItem?(i) ?? true else { return }
            h.willCollapseItem?(i)
            t.collapse([i])
        } else {
            guard h.shouldExpandItem?(i) ?? true else { return }
            h.willExpandItem?(i)
            if let more = h.snapshotForExpandingParent { t.replace(childrenOf: i, using: more(i, t.snapshot(of: i))) }
            t.expand([i])
        }
        apply(t, to: section)
    }

    open override func collectionView(_ collectionView: UICollectionView, canMoveItemAt indexPath: IndexPath) -> Bool {
        differ.current.item(indexPath).flatMap { reorderingHandlers.canReorderItem?($0) } ?? false
    }
    open override func collectionView(_ collectionView: UICollectionView, moveItemAt from: IndexPath, to: IndexPath) {
        let old = differ.current
        guard let item = old.item(from), let a = sectionIdentifier(for: from.section), let b = sectionIdentifier(for: to.section) else { return }
        var new = old
        new.deleteItems([item])
        let next = new.item(to), last = new.itemIdentifiers(inSection: b).last
        if let next { new.insertItems([item], beforeItem: next) } else { new.appendItems([item], toSection: b) }
        let was = snapshot(for: a), was2 = snapshot(for: b), branch = was.snapshot(of: item, includingParent: true)
        var ta = was
        ta.delete([item])
        var tb = a == b ? ta : was2
        // Under the last item of its own folder it stays in there.
        let above = to.item > 0 ? new.itemIdentifiers(inSection: b)[to.item - 1] : nil
        if a == b, let above, let folder = was.parent(of: item), tb.parent(of: above) == folder { tb.insert(branch, after: above) }
        else if let next { tb.insert(branch, before: next) } else if let last { tb.insert(branch, after: last) } else { tb = branch }
        if a == b { ta = tb }
        func part(_ id: SectionIdentifierType, _ x: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, _ y: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>) -> NSDiffableDataSourceSectionTransaction<SectionIdentifierType, ItemIdentifierType> {
            .init(sectionIdentifier: id, initialSnapshot: x, finalSnapshot: y, difference: y.items.difference(from: x.items))
        }
        let t = NSDiffableDataSourceTransaction(initialSnapshot: old, finalSnapshot: new, difference: new.itemIdentifiers.difference(from: old.itemIdentifiers),
                                                sectionTransactions: a == b ? [part(a, was, ta)] : [part(a, was, ta), part(b, was2, tb)])
        reorderingHandlers.willReorder?(t)
        super.collectionView(collectionView, moveItemAt: from, to: to)
        differ.current = new
        if trees[a] != nil { trees[a] = ta }
        if trees[b] != nil { trees[b] = tb }
        // An open folder takes along what is in it.
        if trees[b] != nil, tb.visibleItems != new.itemIdentifiers(inSection: b) {
            DispatchQueue.main.async { [self] in
                guard differ.current.itemIdentifiers == new.itemIdentifiers else { return }
                if a != b, trees[a] != nil { apply(ta, to: a) }
                apply(a == b ? ta : tb, to: b)
            }
        }
        // Once the collection view has caught up, so that the app may apply another snapshot.
        if let done = reorderingHandlers.didReorder { DispatchQueue.main.async { done(t) } }
    }

    open func itemIdentifier(for indexPath: IndexPath) -> ItemIdentifierType? { differ.current.item(indexPath) }
    open func indexPath(for itemIdentifier: ItemIdentifierType) -> IndexPath? { differ.current.path(itemIdentifier) }
    open func sectionIdentifier(for index: Int) -> SectionIdentifierType? { differ.current.sections.indices.contains(index) ? differ.current.sections[index].id : nil }
    open func index(for sectionIdentifier: SectionIdentifierType) -> Int? { differ.current.indexOfSection(sectionIdentifier) }
}

@preconcurrency @MainActor
open class UITableViewDiffableDataSource<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>: _UITableViewDiffableDataSource, @unchecked Sendable {
    public typealias CellProvider = (_ tableView: UITableView, _ indexPath: IndexPath, _ itemIdentifier: ItemIdentifierType) -> UITableViewCell?
    let differ = _Differ<SectionIdentifierType, ItemIdentifierType>()
    public init(tableView: UITableView, cellProvider: @escaping CellProvider) {
        _begin(); super.init()
        let items = differ.items
        let provider: (UITableView, IndexPath, NSNumber) -> UITableViewCell? = { cellProvider($0, $1, items.value($2)) }
        if _end() { _construct(self, _sel_initTable) { o, f in _makeDataSource(f, o, _sel_initTable, tableView, _providerBlock(provider)) } }
    }
    open func snapshot() -> NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> { differ.current }
    open func apply(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
        _applySnapshot(self, differ.objc(snapshot), animatingDifferences: animatingDifferences, completion: completion)
    }
    open func applySnapshotUsingReloadData(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, completion: (() -> Void)? = nil) {
        _reloadSnapshot(self, differ.objc(snapshot)); completion?()
    }
    open func itemIdentifier(for indexPath: IndexPath) -> ItemIdentifierType? { differ.current.item(indexPath) }
    open func indexPath(for itemIdentifier: ItemIdentifierType) -> IndexPath? { differ.current.path(itemIdentifier) }
    open func sectionIdentifier(for index: Int) -> SectionIdentifierType? { differ.current.sections.indices.contains(index) ? differ.current.sections[index].id : nil }
    open func index(for sectionIdentifier: SectionIdentifierType) -> Int? { differ.current.indexOfSection(sectionIdentifier) }
}

// MARK: Display links

public struct CAFrameRateRange: Hashable, Sendable {
    public var minimum, maximum, preferred: Float
    public init(minimum: Float, maximum: Float, preferred: Float? = nil) { self.minimum = minimum; self.maximum = maximum; self.preferred = preferred ?? 0 }
    /// The name that Swift gives the field of the C structure
    public init(minimum: Float, maximum: Float, __preferred: Float) { self.init(minimum: minimum, maximum: maximum, preferred: __preferred) }
    init(_ c: SOF3) { minimum = c.a; maximum = c.b; preferred = c.c }
    public static let `default` = CAFrameRateRange(minimum: 0, maximum: 0)
}
func _c(_ r: CAFrameRateRange) -> SOF3 { SOF3(a: r.minimum, b: r.maximum, c: r.preferred) }
func _ns(_ r: RunLoop) -> _P { so_main_run_loop() }
func _runLoop(_ p: _P) -> RunLoop { .main }

// MARK: Batch updates

