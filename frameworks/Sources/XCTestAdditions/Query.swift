import Foundation
import CoreGraphics

/// The shortcuts that applications, elements and queries share, such as `buttons`.
public protocol XCUIElementTypeQueryProvider {
  var firstMatch: XCUIElement { get }
  func descendants(matching type: XCUIElement.ElementType) -> XCUIElementQuery
}
extension XCUIElementTypeQueryProvider {
  public var activityIndicators: XCUIElementQuery { descendants(matching: .activityIndicator) }
  public var alerts: XCUIElementQuery { descendants(matching: .alert) }
  public var browsers: XCUIElementQuery { descendants(matching: .browser) }
  public var buttons: XCUIElementQuery { descendants(matching: .button) }
  public var cells: XCUIElementQuery { descendants(matching: .cell) }
  public var checkBoxes: XCUIElementQuery { descendants(matching: .checkBox) }
  public var collectionViews: XCUIElementQuery { descendants(matching: .collectionView) }
  public var colorWells: XCUIElementQuery { descendants(matching: .colorWell) }
  public var comboBoxes: XCUIElementQuery { descendants(matching: .comboBox) }
  public var datePickers: XCUIElementQuery { descendants(matching: .datePicker) }
  public var decrementArrows: XCUIElementQuery { descendants(matching: .decrementArrow) }
  public var dialogs: XCUIElementQuery { descendants(matching: .dialog) }
  public var disclosureTriangles: XCUIElementQuery { descendants(matching: .disclosureTriangle) }
  public var disclosedChildRows: XCUIElementQuery { descendants(matching: .outlineRow) }
  public var dockItems: XCUIElementQuery { descendants(matching: .dockItem) }
  public var drawers: XCUIElementQuery { descendants(matching: .drawer) }
  public var grids: XCUIElementQuery { descendants(matching: .grid) }
  public var groups: XCUIElementQuery { descendants(matching: .group) }
  public var handles: XCUIElementQuery { descendants(matching: .handle) }
  public var helpTags: XCUIElementQuery { descendants(matching: .helpTag) }
  public var icons: XCUIElementQuery { descendants(matching: .icon) }
  public var images: XCUIElementQuery { descendants(matching: .image) }
  public var incrementArrows: XCUIElementQuery { descendants(matching: .incrementArrow) }
  public var keyboards: XCUIElementQuery { descendants(matching: .keyboard) }
  public var keys: XCUIElementQuery { descendants(matching: .key) }
  public var layoutAreas: XCUIElementQuery { descendants(matching: .layoutArea) }
  public var layoutItems: XCUIElementQuery { descendants(matching: .layoutItem) }
  public var levelIndicators: XCUIElementQuery { descendants(matching: .levelIndicator) }
  public var links: XCUIElementQuery { descendants(matching: .link) }
  public var maps: XCUIElementQuery { descendants(matching: .map) }
  public var mattes: XCUIElementQuery { descendants(matching: .matte) }
  public var menuBarItems: XCUIElementQuery { descendants(matching: .menuBarItem) }
  public var menuBars: XCUIElementQuery { descendants(matching: .menuBar) }
  public var menuButtons: XCUIElementQuery { descendants(matching: .menuButton) }
  public var menuItems: XCUIElementQuery { descendants(matching: .menuItem) }
  public var menus: XCUIElementQuery { descendants(matching: .menu) }
  public var navigationBars: XCUIElementQuery { descendants(matching: .navigationBar) }
  public var otherElements: XCUIElementQuery { descendants(matching: .other) }
  public var outlineRows: XCUIElementQuery { descendants(matching: .outlineRow) }
  public var outlines: XCUIElementQuery { descendants(matching: .outline) }
  public var pageIndicators: XCUIElementQuery { descendants(matching: .pageIndicator) }
  public var pickerWheels: XCUIElementQuery { descendants(matching: .pickerWheel) }
  public var pickers: XCUIElementQuery { descendants(matching: .picker) }
  public var popUpButtons: XCUIElementQuery { descendants(matching: .popUpButton) }
  public var popovers: XCUIElementQuery { descendants(matching: .popover) }
  public var progressIndicators: XCUIElementQuery { descendants(matching: .progressIndicator) }
  public var radioButtons: XCUIElementQuery { descendants(matching: .radioButton) }
  public var radioGroups: XCUIElementQuery { descendants(matching: .radioGroup) }
  public var ratingIndicators: XCUIElementQuery { descendants(matching: .ratingIndicator) }
  public var relevanceIndicators: XCUIElementQuery { descendants(matching: .relevanceIndicator) }
  public var rulerMarkers: XCUIElementQuery { descendants(matching: .rulerMarker) }
  public var rulers: XCUIElementQuery { descendants(matching: .ruler) }
  public var scrollBars: XCUIElementQuery { descendants(matching: .scrollBar) }
  public var scrollViews: XCUIElementQuery { descendants(matching: .scrollView) }
  public var searchFields: XCUIElementQuery { descendants(matching: .searchField) }
  public var secureTextFields: XCUIElementQuery { descendants(matching: .secureTextField) }
  public var segmentedControls: XCUIElementQuery { descendants(matching: .segmentedControl) }
  public var sheets: XCUIElementQuery { descendants(matching: .sheet) }
  public var sliders: XCUIElementQuery { descendants(matching: .slider) }
  public var splitGroups: XCUIElementQuery { descendants(matching: .splitGroup) }
  public var splitters: XCUIElementQuery { descendants(matching: .splitter) }
  public var staticTexts: XCUIElementQuery { descendants(matching: .staticText) }
  public var statusBars: XCUIElementQuery { descendants(matching: .statusBar) }
  public var statusItems: XCUIElementQuery { descendants(matching: .statusItem) }
  public var steppers: XCUIElementQuery { descendants(matching: .stepper) }
  public var switches: XCUIElementQuery { descendants(matching: .switch) }
  public var tabBars: XCUIElementQuery { descendants(matching: .tabBar) }
  public var tabGroups: XCUIElementQuery { descendants(matching: .tabGroup) }
  public var tableColumns: XCUIElementQuery { descendants(matching: .tableColumn) }
  public var tableRows: XCUIElementQuery { descendants(matching: .tableRow) }
  public var tables: XCUIElementQuery { descendants(matching: .table) }
  public var tabs: XCUIElementQuery { descendants(matching: .tab) }
  public var textFields: XCUIElementQuery { descendants(matching: .textField) }
  public var textViews: XCUIElementQuery { descendants(matching: .textView) }
  public var timelines: XCUIElementQuery { descendants(matching: .timeline) }
  public var toggles: XCUIElementQuery { descendants(matching: .toggle) }
  public var toolbarButtons: XCUIElementQuery { descendants(matching: .toolbarButton) }
  public var toolbars: XCUIElementQuery { descendants(matching: .toolbar) }
  public var touchBars: XCUIElementQuery { descendants(matching: .touchBar) }
  public var valueIndicators: XCUIElementQuery { descendants(matching: .valueIndicator) }
  public var webViews: XCUIElementQuery { descendants(matching: .webView) }
  public var windows: XCUIElementQuery { descendants(matching: .window) }
}

/// Finds elements. It looks again each time it is asked.
open class XCUIElementQuery: NSObject, XCUIElementTypeQueryProvider, _KeyValueGroup, @unchecked Sendable {
  let app: XCUIApplication, words: String, type: XCUIElementType
  /// The elements to look in, and what to keep of each.
  let find: @Sendable (Snapshot) -> [Snapshot]
  init(_ app: XCUIApplication, _ words: String, _ type: XCUIElementType, _ find: @escaping @Sendable (Snapshot) -> [Snapshot]) { self.app = app; self.words = words; self.type = type; self.find = find; super.init() }

  private func step(_ words: String, _ type: XCUIElementType? = nil, _ change: @escaping @Sendable ([Snapshot]) -> [Snapshot]) -> XCUIElementQuery {
    XCUIElementQuery(app, self.words + " -> " + words, type ?? self.type) { [find] in change(find($0)) }
  }
  private func only(_ words: String, _ test: @escaping @Sendable (Snapshot) -> Bool) -> XCUIElementQuery { step(words) { $0.filter(test) } }

  open var element: XCUIElement { XCUIElement(self, .only) }
  open var firstMatch: XCUIElement { XCUIElement(self, .first) }
  open func element(boundBy index: Int) -> XCUIElement { XCUIElement(self, .at(index)) }
  open func element(at index: Int) -> XCUIElement { element(boundBy: index) }
  open func element(matching predicate: NSPredicate) -> XCUIElement { matching(predicate).element }
  open func element(matching type: XCUIElement.ElementType, identifier: String?) -> XCUIElement { matching(type, identifier: identifier).element }
  open subscript(key: String) -> XCUIElement { matching(identifier: key).element }

  open var count: Int { app.look().map { find($0).count } ?? 0 }
  open var allElementsBoundByIndex: [XCUIElement] { (0..<count).map { element(boundBy: $0) } }
  open var allElementsBoundByAccessibilityElement: [XCUIElement] {
    (app.look().map(find) ?? []).enumerated().map { number, found in
      // Goes on meaning the same element when others come or go, as far as it can be told apart.
      let (type, name, label) = (found.elementType, found.identifier, found.label)
      guard !name.isEmpty || !label.isEmpty else { return element(boundBy: number) }
      let same = only("\(found.elementType.title) '\(name.isEmpty ? label : name)'") { $0.elementType == type && $0.identifier == name && $0.label == label }
      let before = (app.look().map(find) ?? []).prefix(number).filter { $0.elementType == type && $0.identifier == name && $0.label == label }.count
      return same.element(boundBy: before)
    }
  }
  public var _members: [Any] { app.look().map(find) ?? [] }
  open func value(forKey key: String) -> Any? { key == "count" ? count : _members.compactMap { ($0 as? Snapshot)?.value(forKey: key) } }

  static func ofType(_ type: XCUIElementType) -> @Sendable (Snapshot) -> Bool { { type == .any || $0.elementType == type } }
  open func descendants(matching type: XCUIElement.ElementType) -> XCUIElementQuery {
    step("Descendants matching type \(type.title)", type) { found in
      var seen = Set<ObjectIdentifier>()  // an element can be inside several of them
      return found.flatMap(\.descendants).filter { Self.ofType(type)($0) && seen.insert(ObjectIdentifier($0)).inserted }
    }
  }
  open func children(matching type: XCUIElement.ElementType) -> XCUIElementQuery {
    step("Children matching type \(type.title)", type) { $0.flatMap(\.parts).filter(Self.ofType(type)) }
  }
  open func matching(_ predicate: NSPredicate) -> XCUIElementQuery {
    nonisolated(unsafe) let predicate = predicate
    return only("Elements matching predicate '\(predicate.predicateFormat)'") { predicate.evaluate(with: $0) }
  }
  open func matching(_ type: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery {
    only("Elements matching type \(type.title)" + (identifier.map { " with identifier '\($0)'" } ?? "")) { one in Self.ofType(type)(one) && identifier.map(one.isNamed) != false }
  }
  open func matching(identifier: String) -> XCUIElementQuery { only("Elements matching identifier '\(identifier)'") { $0.isNamed(identifier) } }
  open func containing(_ predicate: NSPredicate) -> XCUIElementQuery {
    nonisolated(unsafe) let predicate = predicate
    return only("Elements containing elements matching predicate '\(predicate.predicateFormat)'") { $0.descendants.contains { predicate.evaluate(with: $0) } }
  }
  open func containing(_ type: XCUIElement.ElementType, identifier: String?) -> XCUIElementQuery {
    only("Elements containing \(type.title)" + (identifier.map { " with identifier '\($0)'" } ?? "")) { $0.descendants.contains { one in Self.ofType(type)(one) && identifier.map(one.isNamed) != false } }
  }

  open override var debugDescription: String {
    let found = app.look().map(find) ?? []
    return "Query: \(words)\nMatches: \(found.count)\n" + found.map { "  " + $0.line }.joined(separator: "\n")
  }
  open override var description: String { words }
}
