// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import UIKit
import Foundation
import FoundationAdditions

extension PDFView {
  public var shouldAntiAlias: Bool { get { _simKept(self, "shouldAntiAlias") ?? false } set { _simKeep(self, "shouldAntiAlias", newValue) } }
  public var greekingThreshold: CGFloat { get { _simKept(self, "greekingThreshold") ?? 0 } set { _simKeep(self, "greekingThreshold", newValue) } }
  public var allowsDragging: Bool { get { _simKept(self, "allowsDragging") ?? false } set { _simKeep(self, "allowsDragging", newValue) } }
  public var acceptsDraggedFiles: Bool { get { _simKept(self, "acceptsDraggedFiles") ?? false } set { _simKeep(self, "acceptsDraggedFiles", newValue) } }
  public var pageOverlayViewProvider: (any PDFPageOverlayViewProvider)? { get { _simKept(self, "pageOverlayViewProvider") ?? nil } set { _simKeep(self, "pageOverlayViewProvider", newValue) } }
}
extension PDFAreaOfInterest {
  public static let anyArea = PDFAreaOfInterest(rawValue: 1 << 9)
}
extension PDFThumbnailView {
  public var maximumNumberOfColumns: Int { get { _simKept(self, "maximumNumberOfColumns") ?? 0 } set { _simKeep(self, "maximumNumberOfColumns", newValue) } }
  public var allowsDragging: Bool { get { _simKept(self, "allowsDragging") ?? false } set { _simKeep(self, "allowsDragging", newValue) } }
  public var allowsMultipleSelection: Bool { get { _simKept(self, "allowsMultipleSelection") ?? false } set { _simKeep(self, "allowsMultipleSelection", newValue) } }
}
extension PDFDocument {
  public var allowsCommenting: Bool { get { _simKept(self, "allowsCommenting") ?? false } set { _simKeep(self, "allowsCommenting", newValue) } }
  public var allowsContentAccessibility: Bool { get { _simKept(self, "allowsContentAccessibility") ?? false } set { _simKeep(self, "allowsContentAccessibility", newValue) } }
  public var allowsDocumentAssembly: Bool { get { _simKept(self, "allowsDocumentAssembly") ?? false } set { _simKeep(self, "allowsDocumentAssembly", newValue) } }
  public var allowsDocumentChanges: Bool { get { _simKept(self, "allowsDocumentChanges") ?? false } set { _simKeep(self, "allowsDocumentChanges", newValue) } }
  public var allowsFormFieldEntry: Bool { get { _simKept(self, "allowsFormFieldEntry") ?? false } set { _simKeep(self, "allowsFormFieldEntry", newValue) } }
  public var pageClass: AnyClass { get { _simKept(self, "pageClass") ?? _missing() } set { _simKeep(self, "pageClass", newValue) } }
  public var accessPermissions: PDFAccessPermissions { get { _simKept(self, "accessPermissions") ?? .allowsCommenting } set { _simKeep(self, "accessPermissions", newValue) } }
}
extension PDFDocumentWriteOption {
  public static let accessPermissionsOption = PDFDocumentWriteOption(rawValue: "accessPermissionsOption")
}
extension PDFAnnotation {
  public var hasAppearanceStream: Bool { get { _simKept(self, "hasAppearanceStream") ?? false } set { _simKeep(self, "hasAppearanceStream", newValue) } }
  public var iconType: PDFTextAnnotationIconType { get { _simKept(self, "iconType") ?? .comment } set { _simKeep(self, "iconType", newValue) } }
  public var popup: PDFAnnotation? { get { _simKept(self, "popup") ?? nil } set { _simKeep(self, "popup", newValue) } }
  public var isOpen: Bool { get { _simKept(self, "isOpen") ?? false } set { _simKeep(self, "isOpen", newValue) } }
  public var widgetDefaultStringValue: String? { get { _simKept(self, "widgetDefaultStringValue") ?? nil } set { _simKeep(self, "widgetDefaultStringValue", newValue) } }
  public var backgroundColor: UIColor? { get { _simKept(self, "backgroundColor") ?? nil } set { _simKeep(self, "backgroundColor", newValue) } }
  public var isMultiline: Bool { get { _simKept(self, "isMultiline") ?? false } set { _simKeep(self, "isMultiline", newValue) } }
  public var isPasswordField: Bool { get { _simKept(self, "isPasswordField") ?? false } set { _simKeep(self, "isPasswordField", newValue) } }
  public var maximumLength: Int { get { _simKept(self, "maximumLength") ?? 0 } set { _simKeep(self, "maximumLength", newValue) } }
  public var hasComb: Bool { get { _simKept(self, "hasComb") ?? false } set { _simKeep(self, "hasComb", newValue) } }
  public var widgetControlType: PDFWidgetControlType { get { _simKept(self, "widgetControlType") ?? .unknownControl } set { _simKeep(self, "widgetControlType", newValue) } }
  public var buttonWidgetState: PDFWidgetCellState { get { _simKept(self, "buttonWidgetState") ?? .onState } set { _simKeep(self, "buttonWidgetState", newValue) } }
  public var buttonWidgetStateString: String { get { _simKept(self, "buttonWidgetStateString") ?? "" } set { _simKeep(self, "buttonWidgetStateString", newValue) } }
  public var allowsToggleToOff: Bool { get { _simKept(self, "allowsToggleToOff") ?? false } set { _simKeep(self, "allowsToggleToOff", newValue) } }
  public var radiosInUnison: Bool { get { _simKept(self, "radiosInUnison") ?? false } set { _simKeep(self, "radiosInUnison", newValue) } }
  public var choices: [String]? { get { _simKept(self, "choices") ?? nil } set { _simKeep(self, "choices", newValue) } }
  public var isListChoice: Bool { get { _simKept(self, "isListChoice") ?? false } set { _simKeep(self, "isListChoice", newValue) } }
  public var stampName: String? { get { _simKept(self, "stampName") ?? nil } set { _simKeep(self, "stampName", newValue) } }
  public var mouseUpAction: PDFAction? { get { _simKept(self, "mouseUpAction") ?? nil } set { _simKeep(self, "mouseUpAction", newValue) } }
  public var toolTip: String? { get { _simKept(self, "toolTip") ?? nil } set { _simKeep(self, "toolTip", newValue) } }
  public var isActivatableTextField: Bool { get { _simKept(self, "isActivatableTextField") ?? false } set { _simKeep(self, "isActivatableTextField", newValue) } }
}
extension PDFAnnotationKey {
  public static let parent = PDFAnnotationKey(rawValue: "parent")
  public static let appearanceState = PDFAnnotationKey(rawValue: "appearanceState")
  public static let borderStyle = PDFAnnotationKey(rawValue: "borderStyle")
  public static let defaultAppearance = PDFAnnotationKey(rawValue: "defaultAppearance")
  public static let highlightingMode = PDFAnnotationKey(rawValue: "highlightingMode")
  public static let iconName = PDFAnnotationKey(rawValue: "iconName")
  public static let quadding = PDFAnnotationKey(rawValue: "quadding")
  public static let lineEndingStyles = PDFAnnotationKey(rawValue: "lineEndingStyles")
  public static let popup = PDFAnnotationKey(rawValue: "popup")
  public static let open = PDFAnnotationKey(rawValue: "open")
  public static let widgetAppearanceDictionary = PDFAnnotationKey(rawValue: "widgetAppearanceDictionary")
  public static let widgetBackgroundColor = PDFAnnotationKey(rawValue: "widgetBackgroundColor")
  public static let widgetBorderColor = PDFAnnotationKey(rawValue: "widgetBorderColor")
  public static let widgetCaption = PDFAnnotationKey(rawValue: "widgetCaption")
  public static let widgetDefaultValue = PDFAnnotationKey(rawValue: "widgetDefaultValue")
  public static let widgetDownCaption = PDFAnnotationKey(rawValue: "widgetDownCaption")
  public static let widgetFieldFlags = PDFAnnotationKey(rawValue: "widgetFieldFlags")
  public static let widgetFieldType = PDFAnnotationKey(rawValue: "widgetFieldType")
  public static let widgetMaxLen = PDFAnnotationKey(rawValue: "widgetMaxLen")
  public static let widgetOptions = PDFAnnotationKey(rawValue: "widgetOptions")
  public static let widgetRolloverCaption = PDFAnnotationKey(rawValue: "widgetRolloverCaption")
  public static let widgetRotation = PDFAnnotationKey(rawValue: "widgetRotation")
  public static let widgetTextLabelUI = PDFAnnotationKey(rawValue: "widgetTextLabelUI")
  public static let widgetValue = PDFAnnotationKey(rawValue: "widgetValue")
  public static let additionalActions = PDFAnnotationKey(rawValue: "additionalActions")
}
extension PDFBorder {
  public var borderKeyValues: [AnyHashable : Any] { get { _simKept(self, "borderKeyValues") ?? [:] } set { _simKeep(self, "borderKeyValues", newValue) } }
}
