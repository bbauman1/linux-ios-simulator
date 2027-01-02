// What an app puts on the car's screen, and in which order.
import Foundation
import UIKit

public typealias CPSelectionHandler = (any CPSelectableListItem, @escaping () -> Void) -> Void

@MainActor enum CarChange {
  /// The screen listens here; several changes at once draw it once.
  static var listener: (() -> Void)?
  private static var isWaiting = false
  static func note() {
    guard listener != nil, !isWaiting else { return }
    isWaiting = true; DispatchQueue.main.async { isWaiting = false; listener?() }
  }
}

@preconcurrency @MainActor open class CPTemplate: NSObject, @unchecked Sendable {
  open var tabTitle: String? { didSet { CarChange.note() } }
  open var tabImage: UIImage? { didSet { CarChange.note() } }
  open var tabSystemItem: UITabBarItem.SystemItem = .favorites
  open var showsTabBadge = false { didSet { CarChange.note() } }
  open var userInfo: Any?
  /// Every template can hold the buttons; only those that provide them say so.
  fileprivate var back: CPBarButton?, leading: [CPBarButton] = [], trailing: [CPBarButton] = []
}
@preconcurrency @MainActor public protocol CPBarButtonProviding: NSObjectProtocol {
  var backButton: CPBarButton? { get set }
  var leadingNavigationBarButtons: [CPBarButton] { get set }
  var trailingNavigationBarButtons: [CPBarButton] { get set }
}
extension CPBarButtonProviding where Self: CPTemplate {
  public var backButton: CPBarButton? { get { back } set { back = newValue; CarChange.note() } }
  /// Two at most, like iOS.
  public var leadingNavigationBarButtons: [CPBarButton] { get { leading } set { leading = Array(newValue.prefix(2)); CarChange.note() } }
  public var trailingNavigationBarButtons: [CPBarButton] { get { trailing } set { trailing = Array(newValue.prefix(2)); CarChange.note() } }
}

// MARK: Buttons

@preconcurrency @MainActor open class CPButton: NSObject, @unchecked Sendable {
  open var image: UIImage? { didSet { CarChange.note() } }
  open var title: String? { didSet { CarChange.note() } }
  open var isEnabled = true { didSet { CarChange.note() } }
  var press: ((CPButton) -> Void)?
  public convenience init(image: UIImage, handler: ((CPButton) -> Void)? = nil) { self.init(); self.image = image; press = handler }
}
@preconcurrency @MainActor open class CPBarButton: NSObject, @unchecked Sendable {
  open var image: UIImage? { didSet { CarChange.note() } }
  open var title: String? { didSet { CarChange.note() } }
  open var isEnabled = true { didSet { CarChange.note() } }
  open var buttonStyle: CPBarButtonStyle = .none
  open internal(set) var buttonType: Kind = .text
  var press: ((CPBarButton) -> Void)?
  public enum Kind: UInt, Sendable { case text, image }
  public convenience init(image: UIImage, handler: CPBarButtonHandler? = nil) { self.init(); self.image = image; buttonType = .image; press = handler }
  public convenience init(title: String, handler: CPBarButtonHandler? = nil) { self.init(); self.title = title; press = handler }
  public convenience init(type: Kind, handler: CPBarButtonHandler? = nil) { self.init(); buttonType = type; press = handler }
}
@preconcurrency @MainActor open class CPTextButton: NSObject, @unchecked Sendable {
  open var title = "" { didSet { CarChange.note() } }
  open var textStyle: CPTextButtonStyle = .normal
  var press: ((CPTextButton) -> Void)?
  public convenience init(title: String, textStyle: CPTextButtonStyle, handler: ((CPTextButton) -> Void)? = nil) { self.init(); self.title = title; self.textStyle = textStyle; press = handler }
}
@preconcurrency @MainActor open class CPGridButton: NSObject, @unchecked Sendable {
  open private(set) var image = UIImage(), titleVariants: [String] = []
  open var isEnabled = true { didSet { CarChange.note() } }
  open var messageConfiguration: CPMessageGridItemConfiguration?
  var press: ((CPGridButton) -> Void)?
  public convenience init(titleVariants: [String], image: UIImage, handler: ((CPGridButton) -> Void)? = nil) { self.init(); self.titleVariants = titleVariants; self.image = image; press = handler }
  public convenience init(titleVariants: [String], image: UIImage, messageConfiguration: CPMessageGridItemConfiguration?, handler: ((CPGridButton) -> Void)? = nil) { self.init(titleVariants: titleVariants, image: image, handler: handler); self.messageConfiguration = messageConfiguration }
  open func updateImage(_ image: UIImage) { self.image = image; CarChange.note() }
  open func updateTitleVariants(_ titles: [String]) { titleVariants = titles; CarChange.note() }
}
@preconcurrency @MainActor open class CPAlertAction: NSObject, @unchecked Sendable {
  open private(set) var title = "", style: Style = .default, color: UIColor?, handler: CPAlertActionHandler = { _ in }
  public convenience init(title: String, style: Style, handler: @escaping CPAlertActionHandler) { self.init(); self.title = title; self.style = style; self.handler = handler }
  public convenience init(title: String, color: UIColor, handler: @escaping CPAlertActionHandler) { self.init(); self.title = title; self.color = color; self.handler = handler }
}

// MARK: Lists

@preconcurrency @MainActor public protocol CPSelectableListItem: CPListTemplateItem { var handler: CPSelectionHandler? { get set } }

@preconcurrency @MainActor open class CPListItem: NSObject, @unchecked Sendable {
  nonisolated public static var maximumImageSize: CGSize { CGSize(width: 44, height: 44) }
  open private(set) var text: String?, detailText: String?, image: UIImage?, accessoryImage: UIImage?
  open var userInfo: Any?, handler: CPSelectionHandler?
  open var isEnabled = true { didSet { CarChange.note() } }
  open var accessoryType: CPListItemAccessoryType = .none { didSet { CarChange.note() } }
  open var isPlaying = false { didSet { CarChange.note() } }
  /// From 0 to 1.
  open var playbackProgress: CGFloat = 0 { didSet { let ok = min(max(playbackProgress, 0), 1); if ok != playbackProgress { playbackProgress = ok }; CarChange.note() } }
  open var playingIndicatorLocation: CPListItemPlayingIndicatorLocation = .leading { didSet { CarChange.note() } }
  open var isExplicitContent = false { didSet { CarChange.note() } }
  open var showsExplicitLabel: Bool { get { isExplicitContent } set { isExplicitContent = newValue } }
  open var showsDisclosureIndicator: Bool { accessoryType == .disclosureIndicator }
  public override init() {}
  public convenience init(text: String?, detailText: String?) { self.init(text: text, detailText: detailText, image: nil) }
  public convenience init(text: String?, detailText: String?, image: UIImage?) { self.init(text: text, detailText: detailText, image: image, accessoryImage: nil, accessoryType: .none) }
  public convenience init(text: String?, detailText: String?, image: UIImage?, accessoryImage: UIImage?, accessoryType: CPListItemAccessoryType) { self.init(); self.text = text; self.detailText = detailText; self.image = image; self.accessoryImage = accessoryImage; self.accessoryType = accessoryType }
  public convenience init(text: String?, detailText: String?, image: UIImage?, showsDisclosureIndicator: Bool) { self.init(text: text, detailText: detailText, image: image, accessoryImage: nil, accessoryType: showsDisclosureIndicator ? .disclosureIndicator : .none) }
  open func setText(_ text: String) { self.text = text; CarChange.note() }
  open func setDetailText(_ text: String?) { detailText = text; CarChange.note() }
  open func setImage(_ image: UIImage?) { self.image = image; CarChange.note() }
  open func setAccessoryImage(_ image: UIImage?) { accessoryImage = image; CarChange.note() }
}
open class CPListImageRowItemGridElement: CPListImageRowItemElement { public convenience init(image: UIImage) { self.init(); self.image = image } }
@preconcurrency @MainActor open class CPListImageRowItem: NSObject, @unchecked Sendable {
  nonisolated public static var maximumImageSize: CGSize { CGSize(width: 44, height: 44) }
  open var text: String? { didSet { CarChange.note() } }
  open var elements: [CPListImageRowItemElement] = [] { didSet { CarChange.note() } }
  open var allowsMultipleLines = false, userInfo: Any?
  open var isEnabled = true { didSet { CarChange.note() } }
  open var listImageRowHandler: ((CPListImageRowItem, Int, @escaping () -> Void) -> Void)?, handler: CPSelectionHandler?
  open private(set) var gridImages: [UIImage] = []
  open var imageTitles: [String] = [] { didSet { CarChange.note() } }
  private convenience init(_ text: String?, _ elements: [CPListImageRowItemElement], _ lines: Bool) { self.init(); self.text = text; self.elements = elements; allowsMultipleLines = lines }
  public convenience init(text: String?, elements: [CPListImageRowItemRowElement], allowsMultipleLines: Bool) { self.init(text, elements, allowsMultipleLines) }
  public convenience init(text: String?, cardElements: [CPListImageRowItemCardElement], allowsMultipleLines: Bool) { self.init(text, cardElements, allowsMultipleLines) }
  public convenience init(text: String?, condensedElements: [CPListImageRowItemCondensedElement], allowsMultipleLines: Bool) { self.init(text, condensedElements, allowsMultipleLines) }
  public convenience init(text: String?, gridElements: [CPListImageRowItemGridElement], allowsMultipleLines: Bool) { self.init(text, gridElements, allowsMultipleLines) }
  public convenience init(text: String?, imageGridElements: [CPListImageRowItemImageGridElement], allowsMultipleLines: Bool) { self.init(text, imageGridElements, allowsMultipleLines) }
  public convenience init(text: String?, images: [UIImage]) { self.init(); self.text = text; gridImages = images }
  public convenience init(text: String?, images: [UIImage], imageTitles: [String]) { self.init(text: text, images: images); self.imageTitles = imageTitles }
  open func update(_ images: [UIImage]) { gridImages = images; CarChange.note() }
}
@preconcurrency @MainActor open class CPListSection: NSObject, @unchecked Sendable {
  open private(set) var items: [any CPListTemplateItem] = [], header: String?, headerSubtitle: String?, headerButton: CPButton?, sectionIndexTitle: String?
  open var headerImage: UIImage?
  public convenience init(items: [any CPListTemplateItem]) { self.init(items: items, header: nil, sectionIndexTitle: nil) }
  public convenience init(items: [any CPListTemplateItem], header: String?, sectionIndexTitle: String?) { self.init(); self.items = items; self.header = header; self.sectionIndexTitle = sectionIndexTitle }
  public convenience init(items: [any CPListTemplateItem], header: String, headerSubtitle: String?, headerImage: UIImage?, headerButton: CPButton?, sectionIndexTitle: String?) {
    self.init(items: items, header: header, sectionIndexTitle: sectionIndexTitle); self.headerSubtitle = headerSubtitle; self.headerImage = headerImage; self.headerButton = headerButton
  }
  /// NSNotFound for an item of another section.
  open func index(of item: any CPListTemplateItem) -> Int { items.firstIndex { $0 === item } ?? NSNotFound }
  open func item(at index: Int) -> any CPListTemplateItem { items[index] }
}
@preconcurrency @MainActor open class CPListTemplate: CPTemplate, @unchecked Sendable {
  /// Cars allow fewer while they move; the most that iOS gives an app is this.
  nonisolated public static var maximumSectionCount: Int { 500 }
  nonisolated public static var maximumItemCount: Int { 500 }
  nonisolated public static var maximumGridButtonImageSize: CGSize { CGSize(width: 40, height: 40) }
  nonisolated public static var maximumHeaderGridButtonCount: Int { 4 }
  open private(set) var sections: [CPListSection] = [], title: String?
  open var sectionCount: Int { sections.count }
  open var itemCount: Int { sections.reduce(0) { $0 + $1.items.count } }
  open var listHeader: CPListTemplateDetailsHeader?, headerGridButtons: [CPGridButton]?, assistantCellConfiguration: CPAssistantCellConfiguration?
  open var showsSpinnerWhileEmpty = false { didSet { CarChange.note() } }
  open var emptyViewTitleVariants: [String] = [] { didSet { CarChange.note() } }
  open var emptyViewSubtitleVariants: [String] = [] { didSet { CarChange.note() } }
  open weak var delegate: (any CPListTemplateDelegate)?
  public convenience init(title: String?, sections: [CPListSection]) { self.init(); self.title = title; self.sections = sections }
  public convenience init(title: String?, sections: [CPListSection], assistantCellConfiguration: CPAssistantCellConfiguration?) { self.init(title: title, sections: sections); self.assistantCellConfiguration = assistantCellConfiguration }
  public convenience init(title: String?, listHeader: CPListTemplateDetailsHeader?, sections: [CPListSection], assistantCellConfiguration: CPAssistantCellConfiguration?) { self.init(title: title, sections: sections, assistantCellConfiguration: assistantCellConfiguration); self.listHeader = listHeader }
  public convenience init(title: String?, sections: [CPListSection], assistantCellConfiguration: CPAssistantCellConfiguration?, headerGridButtons: [CPGridButton]?) { self.init(title: title, sections: sections, assistantCellConfiguration: assistantCellConfiguration); self.headerGridButtons = headerGridButtons }
  open func updateSections(_ sections: [CPListSection]) { self.sections = sections; CarChange.note() }
  open func indexPath(for item: any CPListTemplateItem) -> IndexPath? {
    for (i, section) in sections.enumerated() { let at = section.index(of: item); if at != NSNotFound { return IndexPath(item: at, section: i) } }
    return nil
  }
}

// MARK: Tabs, and what is playing

@preconcurrency @MainActor open class CPTabBarTemplate: CPTemplate, @unchecked Sendable {
  nonisolated public static var maximumTabCount: Int { 5 }
  open weak var delegate: (any CPTabBarTemplateDelegate)?
  open private(set) var templates: [CPTemplate] = []
  open private(set) var selectedTemplate: CPTemplate?
  public convenience init(templates: [CPTemplate]) { self.init(); updateTemplates(templates) }
  open func updateTemplates(_ templates: [CPTemplate]) {
    self.templates = Array(templates.prefix(Self.maximumTabCount))
    if !self.templates.contains(where: { $0 === selectedTemplate }) { selectedTemplate = self.templates.first }
    CarChange.note()
  }
  open func select(_ template: CPTemplate) { if templates.contains(where: { $0 === template }) { selectedTemplate = template; CarChange.note() } }
  open func selectTemplate(at index: Int) { if templates.indices.contains(index) { select(templates[index]) } }
  /// A tap by the driver, which the delegate hears of.
  func tap(_ template: CPTemplate) { select(template); delegate?.tabBarTemplate(self, didSelect: template) }
}
@preconcurrency @MainActor open class CPNowPlayingButton: NSObject, @unchecked Sendable {
  open var isEnabled = true { didSet { CarChange.note() } }
  open var isSelected = false { didSet { CarChange.note() } }
  var press: ((CPNowPlayingButton) -> Void)?
  public override init() {}
  public init(handler: ((CPNowPlayingButton) -> Void)? = nil) { press = handler }
}
open class CPNowPlayingImageButton: CPNowPlayingButton {
  open private(set) var image: UIImage?
  public convenience init(image: UIImage, handler: ((CPNowPlayingButton) -> Void)? = nil) { self.init(handler: handler); self.image = image }
}
@preconcurrency @MainActor open class CPNowPlayingTemplate: CPTemplate, @unchecked Sendable {
  public static let shared = CPNowPlayingTemplate()
  open var nowPlayingMode: CPNowPlayingMode? = .default
  open var isUpNextButtonEnabled = false { didSet { CarChange.note() } }
  open var upNextTitle = "Up Next" { didSet { CarChange.note() } }
  open var isAlbumArtistButtonEnabled = false { didSet { CarChange.note() } }
  open var allowsMiniPlayer = true
  /// Five at most.
  open private(set) var nowPlayingButtons: [CPNowPlayingButton] = []
  private(set) var observers: [any CPNowPlayingTemplateObserver] = []
  open func updateNowPlayingButtons(_ buttons: [CPNowPlayingButton]) { nowPlayingButtons = Array(buttons.prefix(5)); CarChange.note() }
  open func add(_ observer: any CPNowPlayingTemplateObserver) { remove(observer); observers.append(observer) }
  open func remove(_ observer: any CPNowPlayingTemplateObserver) { observers.removeAll { ($0 as AnyObject) === (observer as AnyObject) } }
}

// MARK: The stack

@preconcurrency @MainActor open class CPTemplateApplicationScene: UIScene, @unchecked Sendable {
  public let interfaceController = CPInterfaceController()
  open internal(set) lazy var carWindow = CPWindow()
  open var contentStyle: UIUserInterfaceStyle { interfaceController.carTraitCollection.userInterfaceStyle }
}
@preconcurrency @MainActor open class CPSessionConfiguration: NSObject, @unchecked Sendable {
  open weak var delegate: (any CPSessionConfigurationDelegate)?
  /// A parked car: nothing is limited.
  open var limitedUserInterfaces: CPLimitableUserInterface { [] }
  open var contentStyle: CPContentStyle { .dark }
  public convenience init(delegate: any CPSessionConfigurationDelegate) { self.init(); self.delegate = delegate }
}
/// The templates that are open. Without a car the stack works all the same, and nothing is drawn.
@preconcurrency @MainActor open class CPInterfaceController: NSObject, @unchecked Sendable {
  open weak var delegate: (any CPInterfaceControllerDelegate)?
  open var prefersDarkUserInterfaceStyle = false
  open var carTraitCollection: UITraitCollection { UITraitCollection(traitsFrom: [UITraitCollection(userInterfaceIdiom: .carPlay), UITraitCollection(displayScale: 2), UITraitCollection(userInterfaceStyle: .dark)]) }
  open private(set) var templates: [CPTemplate] = [], presentedTemplate: CPTemplate?
  open var rootTemplate: CPTemplate { templates.first ?? none }
  open var topTemplate: CPTemplate? { templates.last }
  private(set) var overlay: CPTemplate?
  private let none = CPTemplate()

  /// Tabs count as open together with the tab that is chosen.
  private func seen(_ template: CPTemplate?) -> [CPTemplate] { template.map { [$0] + ((($0 as? CPTabBarTemplate)?.selectedTemplate).map { [$0] } ?? []) } ?? [] }
  private func change(_ animated: Bool, _ body: () -> Void) {
    let was = seen(presentedTemplate ?? topTemplate)
    let old = (presentedTemplate, topTemplate); body()
    let now = seen(presentedTemplate ?? topTemplate)
    guard old.0 !== presentedTemplate || old.1 !== topTemplate else { return }
    let gone = was.filter { a in !now.contains { $0 === a } }, new = now.filter { a in !was.contains { $0 === a } }
    for t in gone { delegate?.templateWillDisappear(t, animated: animated) }
    for t in new { delegate?.templateWillAppear(t, animated: animated) }
    CarChange.note()
    DispatchQueue.main.async { [self] in
      for t in gone { delegate?.templateDidDisappear(t, animated: animated) }
      for t in new { delegate?.templateDidAppear(t, animated: animated) }
    }
  }
  private typealias Done = ((Bool, (any Error)?) -> Void)?
  private func finish(_ done: Done, _ problem: String? = nil) {
    guard let done else { if let problem { print("CarPlay: \(problem)") }; return }
    let error = problem.map { NSError(domain: "CPErrorDomain", code: 1, userInfo: [NSLocalizedDescriptionKey: $0]) }
    DispatchQueue.main.async { done(error == nil, error) }
  }
  private func isModal(_ t: CPTemplate) -> Bool { t is CPAlertTemplate || t is CPActionSheetTemplate || t is CPVoiceControlTemplate }

  open func setRootTemplate(_ template: CPTemplate, animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) {
    if isModal(template) { return finish(completion, "This kind of template can only be presented.") }
    change(animated) { templates = [template]; presentedTemplate = nil }; finish(completion)
  }
  open func pushTemplate(_ template: CPTemplate, animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) {
    if templates.isEmpty { return finish(completion, "There is no root template to push onto.") }
    if isModal(template) || template is CPTabBarTemplate { return finish(completion, "This kind of template can't be pushed.") }
    if templates.contains(where: { $0 === template }) { return finish(completion, "This template is open already.") }
    if templates.count >= 5 { return finish(completion, "No more than five templates can be open.") }
    change(animated) { templates.append(template) }; finish(completion)
  }
  open func popTemplate(animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) {
    guard templates.count > 1 else { return finish(completion, "The root template stays.") }
    change(animated) { templates.removeLast() }; finish(completion)
  }
  open func popToRootTemplate(animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) { change(animated) { templates = Array(templates.prefix(1)) }; finish(completion) }
  open func pop(to template: CPTemplate, animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) {
    guard let at = templates.firstIndex(where: { $0 === template }) else { return finish(completion, "This template isn't open.") }
    change(animated) { templates = Array(templates[...at]) }; finish(completion)
  }
  open func presentTemplate(_ template: CPTemplate, animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) {
    guard isModal(template) else { return finish(completion, "Only alerts, action sheets and voice control can be presented.") }
    if presentedTemplate != nil { return finish(completion, "Another template is presented.") }
    change(animated) { presentedTemplate = template }; finish(completion)
  }
  open func dismissTemplate(animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) {
    guard presentedTemplate != nil else { return finish(completion, "No template is presented.") }
    change(animated) { presentedTemplate = nil }; finish(completion)
  }
  open func showOverlayTemplate(_ template: CPTemplate, animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) { overlay = template; CarChange.note(); finish(completion) }
  open func hideOverlayTemplate(animated: Bool, completion: ((Bool, (any Error)?) -> Void)? = nil) { overlay = nil; CarChange.note(); finish(completion) }

  private func waiting(_ start: (@escaping (Bool, (any Error)?) -> Void) -> Void) async throws -> Bool {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in start { ok, error in if let error { done.resume(throwing: error) } else { done.resume(returning: ok) } } }
  }
  @discardableResult open func setRootTemplate(_ template: CPTemplate, animated: Bool) async throws -> Bool { try await waiting { setRootTemplate(template, animated: animated, completion: $0) } }
  @discardableResult open func pushTemplate(_ template: CPTemplate, animated: Bool) async throws -> Bool { try await waiting { pushTemplate(template, animated: animated, completion: $0) } }
  @discardableResult open func popTemplate(animated: Bool) async throws -> Bool { try await waiting { popTemplate(animated: animated, completion: $0) } }
  @discardableResult open func popToRootTemplate(animated: Bool) async throws -> Bool { try await waiting { popToRootTemplate(animated: animated, completion: $0) } }
  @discardableResult open func pop(to template: CPTemplate, animated: Bool) async throws -> Bool { try await waiting { pop(to: template, animated: animated, completion: $0) } }
  @discardableResult open func presentTemplate(_ template: CPTemplate, animated: Bool) async throws -> Bool { try await waiting { presentTemplate(template, animated: animated, completion: $0) } }
  @discardableResult open func dismissTemplate(animated: Bool) async throws -> Bool { try await waiting { dismissTemplate(animated: animated, completion: $0) } }
}
