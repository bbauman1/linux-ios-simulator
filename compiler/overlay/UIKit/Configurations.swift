// Configurations and cell accessories. Apps see structs; UIKit has classes. A struct copies its object before the first change.

/// Holds the object of one or more equal structs.
public final class _Shared<Object: NSObject> {
  let object: Object
  init(_ o: Object) { object = o }
}
/// A struct over an Objective-C object. The object's own properties are reached through key paths.
@dynamicMemberLookup
public protocol _ObjectValue: _ObjectiveCBridgeable, Hashable where _ObjectiveCType: NSObject {
  var _shared: _Shared<_ObjectiveCType> { get set }
  init(_shared: _Shared<_ObjectiveCType>)
}
extension _ObjectValue {
  init(_ o: _ObjectiveCType) { self.init(_shared: _Shared(o.copy() as! _ObjectiveCType)) }
  var _object: _ObjectiveCType { _shared.object }
  /// The object, for changing it.
  mutating func _own() -> _ObjectiveCType {
    if !isKnownUniquelyReferenced(&_shared) { _shared = _Shared(_shared.object.copy() as! _ObjectiveCType) }
    return _shared.object
  }
  public subscript<T>(dynamicMember path: ReferenceWritableKeyPath<_ObjectiveCType, T>) -> T {
    get { _object[keyPath: path] }
    set { _own()[keyPath: path] = newValue }
  }
  public func _bridgeToObjectiveC() -> _ObjectiveCType { _object.copy() as! _ObjectiveCType }
  public static func _forceBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?) { result = Self(source) }
  public static func _conditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?) -> Bool { result = Self(source); return true }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType?) -> Self { Self(source!) }
  public static func == (a: Self, b: Self) -> Bool { a._object === b._object || a._object.isEqual(b._object) }
  public func hash(into h: inout Hasher) { h.combine(_object.hash) }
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
private typealias Attributes = [NSAttributedString.Key: Any]
private func attributes(_ t: UIConfigurationTextAttributesTransformer?) -> ((Attributes) -> Attributes)? {
  t.map { t in { _dictionary(t.transform(_container($0))) } }
}
private func transformer(_ f: ((Attributes) -> Attributes)?) -> UIConfigurationTextAttributesTransformer? {
  f.map { f in .init { _container(f(_dictionary($0))) } }
}

// MARK: Buttons

public struct _UIButtonConfigurationValue: _ObjectValue {
  public typealias _ObjectiveCType = _UIButtonConfiguration
  public var _shared: _Shared<_UIButtonConfiguration>
  public init(_shared: _Shared<_UIButtonConfiguration>) { self._shared = _shared }
  public typealias Size = UIButtonConfigurationSize
  public typealias CornerStyle = UIButtonConfigurationCornerStyle
  public typealias TitleAlignment = UIButtonConfigurationTitleAlignment
  public typealias Indicator = UIButton.ConfigurationIndicator

  public static func plain() -> Self { Self(_ObjectiveCType.plain()) }
  public static func tinted() -> Self { Self(_ObjectiveCType.tinted()) }
  public static func gray() -> Self { Self(_ObjectiveCType.gray()) }
  public static func filled() -> Self { Self(_ObjectiveCType.filled()) }
  public static func borderless() -> Self { Self(_ObjectiveCType.borderless()) }
  public static func bordered() -> Self { Self(_ObjectiveCType.bordered()) }
  public static func borderedTinted() -> Self { Self(_ObjectiveCType.borderedTinted()) }
  public static func borderedProminent() -> Self { Self(_ObjectiveCType.borderedProminent()) }
  public static func glass() -> Self { Self(_ObjectiveCType.glass()) }
  public static func prominentGlass() -> Self { Self(_ObjectiveCType.prominentGlass()) }
  public static func clearGlass() -> Self { Self(_ObjectiveCType.clearGlass()) }
  public static func prominentClearGlass() -> Self { Self(_ObjectiveCType.prominentClearGlass()) }

  // Written out, because a key path isn't looked up where an extension of an app leaves out "self."
  public var background: UIBackgroundConfiguration { get { _object.background } set { _own().background = newValue } }
  public var cornerStyle: CornerStyle { get { _object.cornerStyle } set { _own().cornerStyle = newValue } }
  public var buttonSize: Size { get { _object.buttonSize } set { _own().buttonSize = newValue } }
  public var baseForegroundColor: UIColor? { get { _object.baseForegroundColor } set { _own().baseForegroundColor = newValue } }
  public var baseBackgroundColor: UIColor? { get { _object.baseBackgroundColor } set { _own().baseBackgroundColor = newValue } }
  public var image: UIImage? { get { _object.image } set { _own().image = newValue } }
  public var preferredSymbolConfigurationForImage: UIImage.SymbolConfiguration? { get { _object.preferredSymbolConfigurationForImage } set { _own().preferredSymbolConfigurationForImage = newValue } }
  public var showsActivityIndicator: Bool { get { _object.showsActivityIndicator } set { _own().showsActivityIndicator = newValue } }
  public var title: String? { get { _object.title } set { _own().title = newValue } }
  public var subtitle: String? { get { _object.subtitle } set { _own().subtitle = newValue } }
  public var contentInsets: NSDirectionalEdgeInsets { get { _object.contentInsets } set { _own().contentInsets = newValue } }
  public var imagePlacement: NSDirectionalRectEdge { get { _object.imagePlacement } set { _own().imagePlacement = newValue } }
  public var imagePadding: CGFloat { get { _object.imagePadding } set { _own().imagePadding = newValue } }
  public var titlePadding: CGFloat { get { _object.titlePadding } set { _own().titlePadding = newValue } }
  public var titleAlignment: TitleAlignment { get { _object.titleAlignment } set { _own().titleAlignment = newValue } }
  public var titleLineBreakMode: NSLineBreakMode { get { _object.titleLineBreakMode } set { _own().titleLineBreakMode = newValue } }
  public var subtitleLineBreakMode: NSLineBreakMode { get { _object.subtitleLineBreakMode } set { _own().subtitleLineBreakMode = newValue } }
  public var automaticallyUpdateForSelection: Bool { get { _object.automaticallyUpdateForSelection } set { _own().automaticallyUpdateForSelection = newValue } }
  public var indicator: Indicator { get { _object.indicator } set { _own().indicator = newValue } }
  /// The look for the state of a button. Ours takes the state into account while drawing.
  public func updated(for button: UIButton) -> Self { self }
  public mutating func setDefaultContentInsets() { _own().setDefaultContentInsets() }
  public var attributedTitle: AttributedString? {
    get { _object.attributedTitle.map { AttributedString($0) } } set { _own().attributedTitle = newValue.map { NSAttributedString($0) } }
  }
  public var attributedSubtitle: AttributedString? {
    get { _object.attributedSubtitle.map { AttributedString($0) } } set { _own().attributedSubtitle = newValue.map { NSAttributedString($0) } }
  }
  public var titleTextAttributesTransformer: UIConfigurationTextAttributesTransformer? {
    get { transformer(_object.titleTextAttributesTransformer) } set { _own().titleTextAttributesTransformer = attributes(newValue) }
  }
  public var subtitleTextAttributesTransformer: UIConfigurationTextAttributesTransformer? {
    get { transformer(_object.subtitleTextAttributesTransformer) } set { _own().subtitleTextAttributesTransformer = attributes(newValue) }
  }
  public var imageColorTransformer: UIConfigurationColorTransformer? {
    get { _object.imageColorTransformer.map { .init($0) } } set { _own().imageColorTransformer = newValue?.transform }
  }
}
extension UIButton { public typealias Configuration = _UIButtonConfigurationValue }

// MARK: Cells

public protocol UIConfigurationState { var traitCollection: UITraitCollection { get } }
public struct UICellConfigurationState: _ObjectValue, UIConfigurationState {
  public typealias _ObjectiveCType = _UICellConfigurationState
  public var _shared: _Shared<_UICellConfigurationState>
  public init(_shared: _Shared<_UICellConfigurationState>) { self._shared = _shared }
  public init(traitCollection: UITraitCollection) { self.init(_ObjectiveCType(traitCollection: traitCollection)) }
  public var traitCollection: UITraitCollection { _object.traitCollection }
  public typealias DragState = UICellConfigurationDragState
  public typealias DropState = UICellConfigurationDropState
  /// The app's own states.
  public subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? {
    get { (_object.customState(forKey: key) as? OwnState)?.value } set { _own().setCustomState(newValue.map(OwnState.init), forKey: key) }
  }
}
public struct UIViewConfigurationState: _ObjectValue, UIConfigurationState {
  public typealias _ObjectiveCType = _UIViewConfigurationState
  public var _shared: _Shared<_UIViewConfigurationState>
  public init(_shared: _Shared<_UIViewConfigurationState>) { self._shared = _shared }
  public init(traitCollection: UITraitCollection) { self.init(_ObjectiveCType(traitCollection: traitCollection)) }
  public var traitCollection: UITraitCollection { _object.traitCollection }
  public subscript(key: UIConfigurationStateCustomKey) -> AnyHashable? {
    get { (_object.customState(forKey: key) as? OwnState)?.value } set { _own().setCustomState(newValue.map(OwnState.init), forKey: key) }
  }
}
private final class OwnState: NSObject {
  let value: AnyHashable
  init(_ v: AnyHashable) { value = v }
}
public struct UIBackgroundConfiguration: _ObjectValue {
  public typealias _ObjectiveCType = _UIBackgroundConfiguration
  public var _shared: _Shared<_UIBackgroundConfiguration>
  public init(_shared: _Shared<_UIBackgroundConfiguration>) { self._shared = _shared }
  public static func clear() -> Self { Self(_ObjectiveCType.clear()) }
  public static func listPlainCell() -> Self { Self(_ObjectiveCType.listPlainCell()) }
  public static func listGroupedCell() -> Self { Self(_ObjectiveCType.listGroupedCell()) }
  public static func listSidebarCell() -> Self { Self(_ObjectiveCType.listSidebarCell()) }
  public static func listAccompaniedSidebarCell() -> Self { Self(_ObjectiveCType.listAccompaniedSidebarCell()) }
  public static func listSidebarHeader() -> Self { Self(_ObjectiveCType.listSidebarHeader()) }
  public static func listCell() -> Self { Self(_ObjectiveCType.listCell()) }
  public static func listHeader() -> Self { Self(_ObjectiveCType.listHeader()) }
  public static func listFooter() -> Self { Self(_ObjectiveCType.listFooter()) }
  public static func listPlainHeaderFooter() -> Self { Self(_ObjectiveCType.listPlainHeaderFooter()) }
  public static func listGroupedHeaderFooter() -> Self { Self(_ObjectiveCType.listGroupedHeaderFooter()) }
  // Written out, because a key path isn't looked up where an extension of an app leaves out "self."
  public var customView: UIView? { get { _object.customView } set { _own().customView = newValue } }
  public var image: UIImage? { get { _object.image } set { _own().image = newValue } }
  public var imageContentMode: UIView.ContentMode { get { _object.imageContentMode } set { _own().imageContentMode = newValue } }
  public var cornerRadius: CGFloat { get { _object.cornerRadius } set { _own().cornerRadius = newValue } }
  public var backgroundInsets: NSDirectionalEdgeInsets { get { _object.backgroundInsets } set { _own().backgroundInsets = newValue } }
  public var edgesAddingLayoutMarginsToBackgroundInsets: NSDirectionalRectEdge { get { _object.edgesAddingLayoutMarginsToBackgroundInsets } set { _own().edgesAddingLayoutMarginsToBackgroundInsets = newValue } }
  public var backgroundColor: UIColor? { get { _object.backgroundColor } set { _own().backgroundColor = newValue } }
  public var strokeColor: UIColor? { get { _object.strokeColor } set { _own().strokeColor = newValue } }
  public var strokeWidth: CGFloat { get { _object.strokeWidth } set { _own().strokeWidth = newValue } }
  public var strokeOutset: CGFloat { get { _object.strokeOutset } set { _own().strokeOutset = newValue } }
  public var visualEffect: UIVisualEffect? { get { _object.visualEffect } set { _own().visualEffect = newValue } }
  /// None is seen until it has an opacity.
  public var shadowProperties: UIListContentConfiguration.Part<UIShadowProperties> {
    get { .init(object: _object.shadowProperties) }
    set {
      let from = newValue.object, to = _own().shadowProperties
      to.color = from.color; to.opacity = from.opacity; to.radius = from.radius; to.offset = from.offset; to.path = from.path
    }
  }
  public func resolvedBackgroundColor(for tintColor: UIColor) -> UIColor { _object.resolvedBackgroundColor(for: tintColor) }
  public func resolvedStrokeColor(for tintColor: UIColor) -> UIColor { _object.resolvedStrokeColor(for: tintColor) }
  public func updated(for state: any UIConfigurationState) -> Self {
    let on = (state as? UICellConfigurationState).map { $0.isSelected || $0.isHighlighted } ?? (state as? UIViewConfigurationState).map { $0.isSelected || $0.isHighlighted }
    return Self(_object.simUpdated(whenOn: on ?? false) as _ObjectiveCType)
  }
  public var backgroundColorTransformer: UIConfigurationColorTransformer? {
    get { _object.backgroundColorTransformer.map { .init($0) } } set { _own().backgroundColorTransformer = newValue?.transform }
  }
  public var strokeColorTransformer: UIConfigurationColorTransformer? {
    get { _object.strokeColorTransformer.map { .init($0) } } set { _own().strokeColorTransformer = newValue?.transform }
  }
}
public struct UICollectionLayoutListConfiguration: _ObjectValue {
  public typealias _ObjectiveCType = _UICollectionLayoutListConfiguration
  public var _shared: _Shared<_UICollectionLayoutListConfiguration>
  public init(_shared: _Shared<_UICollectionLayoutListConfiguration>) { self._shared = _shared }
  public typealias Appearance = _ObjectiveCType.Appearance
  public typealias HeaderMode = _ObjectiveCType.HeaderMode
  public typealias FooterMode = _ObjectiveCType.FooterMode
  public init(appearance: Appearance) { self.init(_ObjectiveCType(appearance: appearance)) }
}

public protocol UIContentConfiguration {
  func makeContentView() -> any UIView & UIContentView
  func updated(for state: any UIConfigurationState) -> Self
}
public protocol UIContentView: NSObjectProtocol { var configuration: any UIContentConfiguration { get set } }

public struct UIListContentConfiguration: _ObjectValue, UIContentConfiguration {
  public typealias _ObjectiveCType = _UIListContentConfiguration
  public var _shared: _Shared<_UIListContentConfiguration>
  public init(_shared: _Shared<_UIListContentConfiguration>) { self._shared = _shared }
  public static func cell() -> Self { Self(_ObjectiveCType.cell()) }
  public static func subtitleCell() -> Self { Self(_ObjectiveCType.subtitleCell()) }
  public static func valueCell() -> Self { Self(_ObjectiveCType.valueCell()) }
  public static func plainHeader() -> Self { Self(_ObjectiveCType.plainHeader()) }
  public static func groupedHeader() -> Self { Self(_ObjectiveCType.groupedHeader()) }
  public static func groupedFooter() -> Self { Self(_ObjectiveCType.groupedFooter()) }
  public static func sidebarCell() -> Self { Self(_ObjectiveCType.sidebarCell()) }
  public static func sidebarSubtitleCell() -> Self { Self(_ObjectiveCType.sidebarSubtitleCell()) }
  public static func accompaniedSidebarCell() -> Self { Self(_ObjectiveCType.accompaniedSidebarCell()) }
  public static func accompaniedSidebarSubtitleCell() -> Self { Self(_ObjectiveCType.accompaniedSidebarSubtitleCell()) }
  public static func sidebarHeader() -> Self { Self(_ObjectiveCType.sidebarHeader()) }
  public static func header() -> Self { Self(_ObjectiveCType.header()) }
  public static func footer() -> Self { Self(_ObjectiveCType.footer()) }
  public static func plainFooter() -> Self { Self(_ObjectiveCType.plainFooter()) }
  public static func prominentInsetGroupedHeader() -> Self { Self(_ObjectiveCType.prominentInsetGroupedHeader()) }
  public static func extraProminentInsetGroupedHeader() -> Self { Self(_ObjectiveCType.extraProminentInsetGroupedHeader()) }

  /// Part of a configuration, read from its object and written back to it.
  @dynamicMemberLookup
  public struct Part<Object: NSObject> {
    var object: Object
    public subscript<T>(dynamicMember path: ReferenceWritableKeyPath<Object, T>) -> T {
      get { object[keyPath: path] }
      set { object = object.copy() as! Object; object[keyPath: path] = newValue }
    }
  }
  public typealias TextProperties = Part<_UIListContentTextProperties>
  public typealias ImageProperties = Part<_UIListContentImageProperties>
  private static func copy(_ from: _UIListContentTextProperties, to: _UIListContentTextProperties) {
    to.font = from.font; to.color = from.color; to.numberOfLines = from.numberOfLines; to.alignment = from.alignment; to.lineBreakMode = from.lineBreakMode; to.transform = from.transform
    to.adjustsFontSizeToFitWidth = from.adjustsFontSizeToFitWidth; to.adjustsFontForContentSizeCategory = from.adjustsFontForContentSizeCategory
    to.allowsDefaultTighteningForTruncation = from.allowsDefaultTighteningForTruncation; to.minimumScaleFactor = from.minimumScaleFactor
  }
  public var textProperties: TextProperties { get { Part(object: _object.textProperties) } set { Self.copy(newValue.object, to: _own().textProperties) } }
  public var secondaryTextProperties: TextProperties {
    get { Part(object: _object.secondaryTextProperties) } set { Self.copy(newValue.object, to: _own().secondaryTextProperties) }
  }
  public var imageProperties: ImageProperties {
    get { Part(object: _object.imageProperties) }
    set {
      let to = _own().imageProperties, from = newValue.object
      to.preferredSymbolConfiguration = from.preferredSymbolConfiguration; to.tintColor = from.tintColor
      to.cornerRadius = from.cornerRadius; to.maximumSize = from.maximumSize
    }
  }
  public func makeContentView() -> any UIView & UIContentView { UIListContentView(configuration: self) }
  public func updated(for state: any UIConfigurationState) -> Self { self }
}
extension UIListContentView: UIContentView {
  public var configuration: any UIContentConfiguration {
    get { UIKit.value(self, "configuration") } set { perform(NSSelectorFromString("setConfiguration:"), with: object(newValue)) }
  }
}

/// Carries an app's own content configuration through Objective-C.
final class ContentBox: NSObject, _UIContentConfiguration {
  let value: any UIContentConfiguration
  init(_ v: any UIContentConfiguration) { value = v }
  func copy(with zone: NSZone? = nil) -> Any { self }  // it never changes
  /// Cells ask for the look in their new state.
  @objc(updatedConfigurationForState:) func updated(forState state: AnyObject) -> AnyObject {
    if let s = state as? _UICellConfigurationState { return object(value.updated(for: UICellConfigurationState(s))) }
    if let s = state as? _UIViewConfigurationState { return object(value.updated(for: UIViewConfigurationState(s))) }
    return self
  }
  func makeContentView() -> UIView & _UIContentView {
    let view = value.makeContentView()
    // UIKit changes the configuration through Objective-C, which can't see the app's property.
    let get: @convention(block) (AnyObject) -> AnyObject = { object(($0 as! any UIContentView).configuration) }
    let set: @convention(block) (AnyObject, AnyObject) -> Void = { ($0 as! any UIContentView).configuration = unbox($1) }
    class_addMethod(type(of: view), NSSelectorFromString("configuration"), imp_implementationWithBlock(get), "@@:")
    class_addMethod(type(of: view), NSSelectorFromString("setConfiguration:"), imp_implementationWithBlock(set), "v@:@")
    return unsafeBitCast(view as UIView, to: (UIView & _UIContentView).self)
  }
}
private func object(_ c: any UIContentConfiguration) -> _UIContentConfiguration & NSObject {
  if let list = c as? UIListContentConfiguration { return list._bridgeToObjectiveC() }
  return ContentBox(c)
}
private func unbox(_ o: AnyObject) -> any UIContentConfiguration {
  if let box = o as? ContentBox { return box.value }
  return UIListContentConfiguration(o as! _UIListContentConfiguration)
}
private func value(_ view: UIView, _ name: String) -> any UIContentConfiguration { unbox(view.perform(NSSelectorFromString(name))!.takeUnretainedValue()) }

extension UICollectionViewCell {
  public var contentConfiguration: (any UIContentConfiguration)? { get { __contentConfiguration.map(unbox) } set { __contentConfiguration = newValue.map(object) } }
}
extension UITabSidebarItem {
  public var contentConfiguration: (any UIContentConfiguration)? { get { __contentConfiguration.map(unbox) } set { __contentConfiguration = newValue.map(object) } }
}
extension UITabBarController.Sidebar {
  public var headerContentConfiguration: (any UIContentConfiguration)? { get { __headerContentConfiguration.map(unbox) } set { __headerContentConfiguration = newValue.map(object) } }
  public var footerContentConfiguration: (any UIContentConfiguration)? { get { __footerContentConfiguration.map(unbox) } set { __footerContentConfiguration = newValue.map(object) } }
}
extension UITableViewCell {
  public var contentConfiguration: (any UIContentConfiguration)? { get { __contentConfiguration.map(unbox) } set { __contentConfiguration = newValue.map(object) } }
}
extension UITableViewHeaderFooterView {
  public var contentConfiguration: (any UIContentConfiguration)? { get { __contentConfiguration.map(unbox) } set { __contentConfiguration = newValue.map(object) } }
}

// MARK: Accessories

public struct UICellAccessory: _ObjectiveCBridgeable {
  let object: _UICellAccessory
  init(_ o: _UICellAccessory) { object = o }
  init(_ o: _UICellAccessory, _ tint: UIColor?, _ displayed: DisplayedState = .always, hidden: Bool? = nil) {
    object = o
    if let tint { o.tintColor = tint }
    o.displayedState = displayed == .always ? .always : displayed == .whenEditing ? .whenEditing : .whenNotEditing
    if let hidden { o.isHidden = hidden }
  }
  public func _bridgeToObjectiveC() -> _UICellAccessory { object }
  public static func _forceBridgeFromObjectiveC(_ source: _UICellAccessory, result: inout UICellAccessory?) { result = .init(source) }
  public static func _conditionallyBridgeFromObjectiveC(_ source: _UICellAccessory, result: inout UICellAccessory?) -> Bool { result = .init(source); return true }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: _UICellAccessory?) -> UICellAccessory { .init(source!) }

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
extension UIContentUnavailableConfigurationState: UIConfigurationState {}
extension UIContentUnavailableConfiguration {
  public func updated(for state: any UIConfigurationState) -> Self { (state as? UIContentUnavailableConfigurationState).map { updatedConfiguration(for: $0) } ?? self }
}

// A key path reaches properties only, so the methods of the parts are written out.
extension UIListContentConfiguration.Part where Object == _UIListContentTextProperties {
  public func resolvedColor() -> UIColor { object.resolvedColor() }
}
extension UIListContentConfiguration.Part where Object == _UIListContentImageProperties {
  public func resolvedTintColor(for tintColor: UIColor) -> UIColor { object.resolvedTintColor(for: tintColor) }
}
