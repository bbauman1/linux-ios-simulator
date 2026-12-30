import Foundation
import CoreGraphics

public enum XCUIElementType: UInt, Sendable, CaseIterable {
  case any = 0, other, application, group, window, sheet, drawer, alert, dialog, button, radioButton, radioGroup, checkBox, disclosureTriangle, popUpButton, comboBox, menuButton,
    toolbarButton, popover, keyboard, key, navigationBar, tabBar, tabGroup, toolbar, statusBar, table, tableRow, tableColumn, outline, outlineRow, browser, collectionView, slider,
    pageIndicator, progressIndicator, activityIndicator, segmentedControl, picker, pickerWheel, `switch`, toggle, link, image, icon, searchField, scrollView, scrollBar, staticText,
    textField, secureTextField, datePicker, textView, menu, menuItem, menuBar, menuBarItem, map, webView, incrementArrow, decrementArrow, timeline, ratingIndicator, valueIndicator,
    splitGroup, splitter, relevanceIndicator, colorWell, helpTag, matte, dockItem, ruler, rulerMarker, grid, levelIndicator, cell, layoutArea, layoutItem, handle, stepper, tab,
    touchBar, statusItem

  /// Whether an element with one of the project's roles is of this type. See viewer/PROTOCOL.md.
  init(type: String?, role: String, value: String?, parent: XCUIElementType?) {
    if let type, let known = Self.byName[type] { self = known; return }
    switch role {
    case "application": self = .application
    case "group": self = .other
    case "heading": self = .staticText  // a title is a text with a trait
    case "checkBox", "switch": self = .switch
    case "radioButton", "popUpButton", "incrementor": self = .button
    case "tabGroup": self = .segmentedControl
    case "progressIndicator": self = value == nil ? .activityIndicator : .progressIndicator
    case "scrollIndicator": self = .other
    default: self = Self.byName[role] ?? .other
    }
  }
  private static let byName: [String: XCUIElementType] = Dictionary(uniqueKeysWithValues: allCases.filter { $0 != .any }.map { ("\($0)", $0) })
  /// As in "Button" and "NavigationBar"
  var title: String { let name = "\(self)"; return name.prefix(1).uppercased() + name.dropFirst() }
}

public enum XCUIUserInterfaceSizeClass: Int, Sendable { case unspecified, compact, regular }

/// What an element is like.
public protocol XCUIElementAttributes {
  var identifier: String { get }
  var frame: CGRect { get }
  var value: Any? { get }
  var title: String { get }
  var label: String { get }
  var elementType: XCUIElement.ElementType { get }
  var isEnabled: Bool { get }
  var horizontalSizeClass: XCUIElement.SizeClass { get }
  var verticalSizeClass: XCUIElement.SizeClass { get }
  var placeholderValue: String? { get }
  var isSelected: Bool { get }
  var hasFocus: Bool { get }
}
public protocol XCUIElementSnapshot: XCUIElementAttributes {
  var children: [any XCUIElementSnapshot] { get }
  var dictionaryRepresentation: [XCUIElement.AttributeName: Any] { get }
}

/// One element of the screen at one moment.
final class Snapshot: NSObject, XCUIElementSnapshot, _KeyValueReadable, @unchecked Sendable {
  let elementType: XCUIElementType, label: String, identifier: String, text: String?, placeholderValue: String?, frame: CGRect
  let isEnabled: Bool, isSelected: Bool, hasFocus: Bool, isReachable: Bool, isSystem: Bool, activationPoint: CGPoint?
  private(set) var parts: [Snapshot] = []
  private(set) weak var parent: Snapshot?

  init(_ json: [String: Any], parent: Snapshot? = nil) {
    func string(_ key: String) -> String? { (json[key] as? String) ?? (json[key] as? NSNumber).map { "\($0)" } }
    self.parent = parent
    let role = string("role") ?? "group", value = string("value")
    elementType = XCUIElementType(type: string("type"), role: role, value: value, parent: parent?.elementType)
    (label, identifier, text, placeholderValue) = (string("label") ?? "", string("identifier") ?? "", value ?? (elementType == .activityIndicator ? "1" : nil), string("placeholder"))
    let f = (json["frame"] as? [NSNumber] ?? []).map(\.doubleValue)
    frame = f.count == 4 ? CGRect(x: f[0], y: f[1], width: f[2], height: f[3]) : .zero
    isEnabled = json["enabled"] as? Bool ?? true
    isSelected = json["selected"] as? Bool ?? (role == "radioButton" && value == "1")
    hasFocus = json["focused"] as? Bool ?? false
    isReachable = json["hittable"] as? Bool ?? true
    isSystem = json["system"] as? Bool ?? parent?.isSystem ?? false
    let p = (json["activationPoint"] as? [NSNumber] ?? []).map(\.doubleValue)
    activationPoint = p.count == 2 ? CGPoint(x: p[0], y: p[1]) : nil
    super.init()
    var inside = json["children"] as? [[String: Any]] ?? []
    if elementType == .alert || elementType == .sheet { inside = Self.alertParts(inside) }
    parts = inside.map { Snapshot($0, parent: self) }
  }

  /// Apple's alerts have two scroll views, for the words and for the buttons. Recorded tests go through them: `alerts["A"].scrollViews.otherElements.buttons["B"]`.
  private static func alertParts(_ children: [[String: Any]]) -> [[String: Any]] {
    var words: [[String: Any]] = [], buttons: [[String: Any]] = []
    func sort(_ all: [[String: Any]]) {
      for one in all {
        let role = one["role"] as? String, kids = one["children"] as? [[String: Any]] ?? []
        if role == "button" { buttons.append(one) } else if role == "group", !kids.isEmpty { sort(kids) } else if role != "group" { words.append(one) }
      }
    }
    sort(children)
    return [words, buttons].compactMap { list in
      let frames = list.compactMap { ($0["frame"] as? [NSNumber])?.map(\.doubleValue) }.filter { $0.count == 4 }.map { CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) }
      guard let first = frames.first else { return nil }
      let area = frames.reduce(first) { $0.union($1) }, frame = [area.minX, area.minY, area.width, area.height].map { NSNumber(value: Double($0)) }
      return ["role": "group", "type": "scrollView", "frame": frame, "children": [["role": "group", "frame": frame, "children": list] as [String: Any]]]
    }
  }

  var title: String { "" }
  var value: Any? {
    // A radio button's 1 is Apple's selected trait. A test sees the trait.
    if elementType == .button, text == "0" || text == "1" { return "" }
    return text ?? (elementType == .textField || elementType == .searchField || elementType == .secureTextField ? placeholderValue ?? "" : "")
  }
  var horizontalSizeClass: XCUIUserInterfaceSizeClass { let s = root.frame; return min(s.width, s.height) >= 700 || s.width > max(s.height, 900) ? .regular : .compact }
  var verticalSizeClass: XCUIUserInterfaceSizeClass { let s = root.frame; return s.width > s.height && s.height < 700 ? .compact : .regular }
  var children: [any XCUIElementSnapshot] { parts }
  var root: Snapshot { var top = self; while let next = top.parent { top = next }; return top }
  var ancestors: [Snapshot] { var all: [Snapshot] = [], next = parent; while let one = next { all.append(one); next = one.parent }; return all }

  /// All that is inside, in reading order.
  var descendants: [Snapshot] { var all: [Snapshot] = []; collect(into: &all); return all }
  private func collect(into all: inout [Snapshot]) { for part in parts { all.append(part); part.collect(into: &all) } }

  /// The part that is on screen, and not scrolled out of view.
  var visibleFrame: CGRect? {
    var seen = frame
    for one in ancestors where [.scrollView, .table, .collectionView, .textView, .webView, .application].contains(one.elementType) { seen = seen.intersection(one.frame) }
    return seen.isNull || seen.width <= 0 || seen.height <= 0 ? nil : seen
  }
  var isHittable: Bool { isReachable && visibleFrame != nil }
  /// Where a finger goes.
  var tapPoint: CGPoint {
    let seen = visibleFrame ?? frame
    if let activationPoint, seen.contains(activationPoint) { return activationPoint }
    return CGPoint(x: seen.midX, y: seen.midY)
  }

  func isNamed(_ name: String) -> Bool { identifier == name || label == name || placeholderValue == name || (text == name && elementType != .button) }

  func value(forKey key: String) -> Any? {
    switch key {
    case "exists": true
    case "label": label
    case "identifier": identifier
    case "value": value
    case "title": title
    case "placeholderValue": placeholderValue
    case "elementType", "type": Int(elementType.rawValue)
    case "isEnabled", "enabled": isEnabled
    case "isSelected", "selected": isSelected
    case "hasFocus", "hasKeyboardFocus": hasFocus
    case "isHittable", "hittable": isHittable
    case "frame": frame
    case "children": parts
    default: nil
    }
  }
  var dictionaryRepresentation: [XCUIElement.AttributeName: Any] {
    var all: [XCUIElement.AttributeName: Any] = [.elementType: elementType.rawValue, .label: label, .identifier: identifier, .title: title, .enabled: isEnabled, .selected: isSelected, .hasFocus: hasFocus,
      .frame: ["X": frame.minX, "Y": frame.minY, "Width": frame.width, "Height": frame.height], .children: parts.map(\.dictionaryRepresentation)]
    all[.value] = value; all[.placeholderValue] = placeholderValue
    return all
  }

  /// One line, as in Xcode's own descriptions.
  var line: String {
    func number(_ v: CGFloat) -> String { String(format: "%.1f", Double(v)) }
    var text = "\(elementType.title), {{\(number(frame.minX)), \(number(frame.minY))}, {\(number(frame.width)), \(number(frame.height))}}"
    if !identifier.isEmpty { text += ", identifier: '\(identifier)'" }
    if !label.isEmpty { text += ", label: '\(label)'" }
    if let placeholderValue { text += ", placeholderValue: '\(placeholderValue)'" }
    if let value = value as? String, !value.isEmpty, value != placeholderValue { text += ", value: \(value)" }
    if hasFocus { text += ", Keyboard Focused" }
    if isSelected { text += ", Selected" }
    if !isEnabled { text += ", Disabled" }
    return text
  }
  func outline(_ depth: Int = 0) -> String { ([String(repeating: "  ", count: depth) + line] + parts.map { $0.outline(depth + 1) }).joined(separator: "\n") }
  override var debugDescription: String { outline() }
}
