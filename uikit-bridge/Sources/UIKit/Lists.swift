import SimObjC
// Content configurations, cell registrations and diffable data sources, which are Swift structs and generic types for apps.

/// A struct that stands for an Objective-C object.
public protocol _SIMValue { var _pointer: _P { get } }
let _values: [_P: (_P) -> Any] = Dictionary(uniqueKeysWithValues: _generatedValues().compactMap { v in so_class(v.0).map { ($0, v.1) } })

// MARK: Content configurations

public protocol UIConfigurationState { var traitCollection: UITraitCollection { get } }
extension UICellConfigurationState: UIConfigurationState {}
extension UIContentUnavailableConfigurationState: UIConfigurationState {}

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
    }()
}
func _content(_ c: any UIContentConfiguration) -> _P {
    if let v = c as? any _SIMValue { return v._pointer }
    _ = _ContentBox.prepared
    return so_autorelease(so_retain(_ContentBox(c)._o))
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
        public let strikethroughStyle: StrikethroughStyleAttribute
        public let baselineOffset: BaselineOffsetAttribute
        public let paragraphStyle: ParagraphStyleAttribute
        public let foundation: FoundationAttributes
        public enum FontAttribute: AttributedStringKey { public typealias Value = UIFont; public static let name = NSAttributedString.Key.font.rawValue }
        public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.foregroundColor.rawValue }
        public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = UIColor; public static let name = NSAttributedString.Key.backgroundColor.rawValue }
        public enum KernAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.kern.rawValue }
        public enum UnderlineStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = NSAttributedString.Key.underlineStyle.rawValue }
        public enum StrikethroughStyleAttribute: AttributedStringKey { public typealias Value = NSUnderlineStyle; public static let name = NSAttributedString.Key.strikethroughStyle.rawValue }
        public enum BaselineOffsetAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = NSAttributedString.Key.baselineOffset.rawValue }
        public enum ParagraphStyleAttribute: AttributedStringKey { public typealias Value = NSParagraphStyle; public static let name = NSAttributedString.Key.paragraphStyle.rawValue }
    }
}
extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.UIKitAttributes, T>) -> T { self[T.self] }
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
    d[.strikethroughStyle] = c[_U.StrikethroughStyleAttribute.self]?.rawValue
    d[.baselineOffset] = c[_U.BaselineOffsetAttribute.self]
    d[.paragraphStyle] = c[_U.ParagraphStyleAttribute.self]
    d[_link] = c[AttributeScopes.FoundationAttributes.LinkAttribute.self]
    return d
}
func _container(_ d: [NSAttributedString.Key: Any]) -> AttributeContainer {
    var c = AttributeContainer()
    func number(_ k: NSAttributedString.Key) -> CGFloat? { (d[k] as? CGFloat) ?? (d[k] as? Double).map { CGFloat($0) } ?? (d[k] as? Int).map { CGFloat($0) } }
    func style(_ k: NSAttributedString.Key) -> NSUnderlineStyle? { (d[k] as? NSUnderlineStyle) ?? number(k).map { NSUnderlineStyle(rawValue: Int($0)) } }
    c[_U.FontAttribute.self] = d[.font] as? UIFont
    c[_U.ForegroundColorAttribute.self] = d[.foregroundColor] as? UIColor
    c[_U.BackgroundColorAttribute.self] = d[.backgroundColor] as? UIColor
    c[_U.KernAttribute.self] = number(.kern)
    c[_U.UnderlineStyleAttribute.self] = style(.underlineStyle)
    c[_U.StrikethroughStyleAttribute.self] = style(.strikethroughStyle)
    c[_U.BaselineOffsetAttribute.self] = number(.baselineOffset)
    c[_U.ParagraphStyleAttribute.self] = d[.paragraphStyle] as? NSParagraphStyle
    c[AttributeScopes.FoundationAttributes.LinkAttribute.self] = d[_link] as? URL
    return c
}
// Swift's Foundation for Linux doesn't have these two.
extension NSAttributedString {
    public convenience init(_ s: AttributedString) {
        let out = NSMutableAttributedString(string: "")
        for run in s.runs { out.append(NSAttributedString(string: String(s[run.range].characters), attributes: _dictionary(run.attributes))) }
        self.init(attributedString: out)
    }
}
extension AttributedString {
    public init(_ s: NSAttributedString) {
        self.init()
        s.enumerateAttributes(in: NSRange(location: 0, length: s.length)) { a, r, _ in
            append(AttributedString((s.string as NSString).substring(with: r), attributes: _container(a)))
        }
    }
}

// MARK: Accessories

public struct UICellAccessory {
    let object: _UICellAccessory
    init(_ o: _UICellAccessory, _ tint: UIColor?) { object = o; if let tint { o.tintColor = tint } }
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
    public static func disclosureIndicator(displayed: DisplayedState = .always, options: DisclosureIndicatorOptions = .init()) -> UICellAccessory { .init(_UICellAccessoryDisclosureIndicator(), options.tintColor) }
    public static func checkmark(displayed: DisplayedState = .always, options: CheckmarkOptions = .init()) -> UICellAccessory { .init(_UICellAccessoryCheckmark(), options.tintColor) }
    public static func label(text: String, displayed: DisplayedState = .always, options: LabelOptions = .init()) -> UICellAccessory {
        let l = _UICellAccessoryLabel(text: text)
        if let f = options.font { l.font = f }
        return .init(l, options.tintColor)
    }
    public static func customView(configuration: CustomViewConfiguration) -> UICellAccessory { .init(_UICellAccessoryCustomView(customView: configuration.customView), configuration.tintColor) }
}

// MARK: Registrations

extension UICollectionView {
    @MainActor public struct CellRegistration<Cell: UICollectionViewCell, Item> {
        public typealias Handler = (_ cell: Cell, _ indexPath: IndexPath, _ itemIdentifier: Item) -> Void
        let id = "registration " + UUID().uuidString, nib: UINib?, handler: Handler
        public init(handler: @escaping Handler) { nib = nil; self.handler = handler }
        public init(cellNib: UINib, handler: @escaping Handler) { nib = cellNib; self.handler = handler }
    }
    @MainActor public struct SupplementaryRegistration<Supplementary: UICollectionReusableView> {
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
    public init(collectionView: UICollectionView, cellProvider: @escaping CellProvider) {
        _begin(); super.init()
        let items = differ.items
        let provider: (UICollectionView, IndexPath, NSNumber) -> UICollectionViewCell? = { cellProvider($0, $1, items.value($2)) }
        if _end() { _construct(self, _sel_initCollection) { o, f in _makeDataSource(f, o, _sel_initCollection, collectionView, _providerBlock(provider)) } }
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
    init(_ c: SOF3) { minimum = c.a; maximum = c.b; preferred = c.c }
    public static let `default` = CAFrameRateRange(minimum: 0, maximum: 0)
}
func _c(_ r: CAFrameRateRange) -> SOF3 { SOF3(a: r.minimum, b: r.maximum, c: r.preferred) }
func _ns(_ r: RunLoop) -> _P { so_main_run_loop() }
func _runLoop(_ p: _P) -> RunLoop { .main }
