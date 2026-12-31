// UIAccessibility as Swift has it. Written with the functions in uikit/include/UIKit/UIAccessibility.h.
public enum UIAccessibility {
    public typealias Notification = UIAccessibilityNotifications
    public typealias AssistiveTechnologyIdentifier = UIAccessibilityAssistiveTechnologyIdentifier
    public static var focusedElementUserInfoKey: String { "UIAccessibilityFocusedElementKey" }
    public static var unfocusedElementUserInfoKey: String { "UIAccessibilityUnfocusedElementKey" }
    public static var assistiveTechnologyUserInfoKey: String { "UIAccessibilityAssistiveTechnologyKey" }
    public static func post(notification: Notification, argument: Any?) { UIAccessibilityPostNotification(notification, argument) }
    public static func focusedElement(using technology: AssistiveTechnologyIdentifier?) -> Any? { UIAccessibilityFocusedElement(technology) }
    public static func convertToScreenCoordinates(_ rect: CGRect, in view: UIView) -> CGRect { UIAccessibilityConvertFrameToScreenCoordinates(rect, view) }
    public static func convertToScreenCoordinates(_ path: UIBezierPath, in view: UIView) -> UIBezierPath { UIAccessibilityConvertPathToScreenCoordinates(path, view) }
    public static var isVoiceOverRunning: Bool { UIAccessibilityIsVoiceOverRunning() }
    public static var isSwitchControlRunning: Bool { UIAccessibilityIsSwitchControlRunning() }
    public static var isAssistiveTouchRunning: Bool { UIAccessibilityIsAssistiveTouchRunning() }
    public static var isSpeakScreenEnabled: Bool { UIAccessibilityIsSpeakScreenEnabled() }
    public static var isSpeakSelectionEnabled: Bool { UIAccessibilityIsSpeakSelectionEnabled() }
    public static var isReduceMotionEnabled: Bool { UIAccessibilityIsReduceMotionEnabled() }
    public static var isReduceTransparencyEnabled: Bool { UIAccessibilityIsReduceTransparencyEnabled() }
    public static var isBoldTextEnabled: Bool { UIAccessibilityIsBoldTextEnabled() }
    public static var isGrayscaleEnabled: Bool { UIAccessibilityIsGrayscaleEnabled() }
    public static var isInvertColorsEnabled: Bool { UIAccessibilityIsInvertColorsEnabled() }
    public static var isMonoAudioEnabled: Bool { UIAccessibilityIsMonoAudioEnabled() }
    public static var isClosedCaptioningEnabled: Bool { UIAccessibilityIsClosedCaptioningEnabled() }
    public static var isGuidedAccessEnabled: Bool { UIAccessibilityIsGuidedAccessEnabled() }
    public static var isShakeToUndoEnabled: Bool { UIAccessibilityIsShakeToUndoEnabled() }
    public static var isOnOffSwitchLabelsEnabled: Bool { UIAccessibilityIsOnOffSwitchLabelsEnabled() }
    public static var isVideoAutoplayEnabled: Bool { UIAccessibilityIsVideoAutoplayEnabled() }
    public static var isDarkerSystemColorsEnabled: Bool { UIAccessibilityDarkerSystemColorsEnabled() }
    public static var shouldDifferentiateWithoutColor: Bool { UIAccessibilityShouldDifferentiateWithoutColor() }
    public static var prefersCrossFadeTransitions: Bool { UIAccessibilityPrefersCrossFadeTransitions() }
    public static var buttonShapesEnabled: Bool { UIAccessibilityButtonShapesEnabled() }
    public static var voiceOverStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityVoiceOverStatusDidChangeNotification") }
    public static var switchControlStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilitySwitchControlStatusDidChangeNotification") }
    public static var assistiveTouchStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityAssistiveTouchStatusDidChangeNotification") }
    public static var speakScreenStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilitySpeakScreenStatusDidChangeNotification") }
    public static var speakSelectionStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilitySpeakSelectionStatusDidChangeNotification") }
    public static var reduceMotionStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityReduceMotionStatusDidChangeNotification") }
    public static var reduceTransparencyStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityReduceTransparencyStatusDidChangeNotification") }
    public static var boldTextStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityBoldTextStatusDidChangeNotification") }
    public static var grayscaleStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityGrayscaleStatusDidChangeNotification") }
    public static var invertColorsStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityInvertColorsStatusDidChangeNotification") }
    public static var monoAudioStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityMonoAudioStatusDidChangeNotification") }
    public static var closedCaptioningStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityClosedCaptioningStatusDidChangeNotification") }
    public static var guidedAccessStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityGuidedAccessStatusDidChangeNotification") }
    public static var shakeToUndoDidChangeNotification: NSNotification.Name { .init("UIAccessibilityShakeToUndoDidChangeNotification") }
    public static var onOffSwitchLabelsDidChangeNotification: NSNotification.Name { .init("UIAccessibilityOnOffSwitchLabelsDidChangeNotification") }
    public static var videoAutoplayStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityVideoAutoplayStatusDidChangeNotification") }
    public static var darkerSystemColorsStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityDarkerSystemColorsStatusDidChangeNotification") }
    public static var shouldDifferentiateWithoutColorDidChangeNotification: NSNotification.Name { .init("UIAccessibilityShouldDifferentiateWithoutColorDidChangeNotification") }
    public static var prefersCrossFadeTransitionsStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityPrefersCrossFadeTransitionsStatusDidChangeNotification") }
    public static var buttonShapesEnabledStatusDidChangeNotification: NSNotification.Name { .init("UIAccessibilityButtonShapesEnabledStatusDidChangeNotification") }
    public static var announcementDidFinishNotification: NSNotification.Name { .init("UIAccessibilityAnnouncementDidFinishNotification") }
    public static var elementFocusedNotification: NSNotification.Name { .init("UIAccessibilityElementFocusedNotification") }
}

/// Every object can have a label and the like. Views, bar items and accessibility elements have their own members, which win over these.
public protocol _SIMAccessible: AnyObject {}
extension NSObject: _SIMAccessible {}
@MainActor private final class PlainAccessibility {
    var isElement = false, label: String?, hint: String?, value: String?, identifier: String?, traits = UIAccessibilityTraits.none, frame = CGRect.zero, elements: [Any]?
    static let objects = NSMapTable<AnyObject, AnyObject>.weakToStrongObjects()
    static func of(_ object: AnyObject) -> PlainAccessibility {
        if let known = objects.object(forKey: object) as? PlainAccessibility { return known }
        let new = PlainAccessibility()
        objects.setObject(new, forKey: object)
        return new
    }
}
extension UIView {
    /// The innermost element at a point of the screen. SwiftUI's pages have one for each of their parts.
    public func accessibilityHitTest(_ point: CGPoint, event: UIEvent?) -> Any? {
        if isHidden || alpha < 0.01 || accessibilityElementsHidden { return nil }
        func has(_ element: Any) -> Bool { (element as? NSObject)?.accessibilityFrame.contains(point) == true }
        if let own = accessibilityElements { return own.first { has($0) } }
        for view in subviews.reversed() { if let found = view.accessibilityHitTest(point, event: event) { return found } }
        return isAccessibilityElement && has(self) ? self : nil
    }
}
@MainActor extension _SIMAccessible {
    private func read<T>(_ responder: (UIResponder) -> T, _ item: (UIBarItem) -> T, _ plain: (PlainAccessibility) -> T) -> T {
        if let r = self as? UIResponder { responder(r) } else if let i = self as? UIBarItem { item(i) } else { plain(PlainAccessibility.of(self)) }
    }
    /// Views, controls and accessibility elements do something here; other objects have nothing to do.
    @preconcurrency @MainActor @discardableResult public func accessibilityActivate() -> Bool { (self as? UIResponder)?.accessibilityActivate() ?? false }
    @preconcurrency @MainActor public func accessibilityIncrement() { (self as? UIResponder)?.accessibilityIncrement() }
    @preconcurrency @MainActor public func accessibilityDecrement() { (self as? UIResponder)?.accessibilityDecrement() }
    @preconcurrency @MainActor public var isAccessibilityElement: Bool {
        get { read(\.isAccessibilityElement, \.isAccessibilityElement, \.isElement) }
        set { read({ $0.isAccessibilityElement = newValue }, { $0.isAccessibilityElement = newValue }, { $0.isElement = newValue }) }
    }
    @preconcurrency @MainActor public var accessibilityLabel: String? {
        get { read(\.accessibilityLabel, \.accessibilityLabel, \.label) }
        set { read({ $0.accessibilityLabel = newValue }, { $0.accessibilityLabel = newValue }, { $0.label = newValue }) }
    }
    @preconcurrency @MainActor public var accessibilityHint: String? {
        get { read(\.accessibilityHint, \.accessibilityHint, \.hint) }
        set { read({ $0.accessibilityHint = newValue }, { $0.accessibilityHint = newValue }, { $0.hint = newValue }) }
    }
    @preconcurrency @MainActor public var accessibilityValue: String? {
        get { read(\.accessibilityValue, \.accessibilityValue, \.value) }
        set { read({ $0.accessibilityValue = newValue }, { $0.accessibilityValue = newValue }, { $0.value = newValue }) }
    }
    @preconcurrency @MainActor public var accessibilityIdentifier: String? {
        get { read(\.accessibilityIdentifier, \.accessibilityIdentifier, \.identifier) }
        set { read({ $0.accessibilityIdentifier = newValue }, { $0.accessibilityIdentifier = newValue }, { $0.identifier = newValue }) }
    }
    @preconcurrency @MainActor public var accessibilityTraits: UIAccessibilityTraits {
        get { read(\.accessibilityTraits, \.accessibilityTraits, \.traits) }
        set { read({ $0.accessibilityTraits = newValue }, { $0.accessibilityTraits = newValue }, { $0.traits = newValue }) }
    }
    @preconcurrency @MainActor public var accessibilityFrame: CGRect {
        get { read(\.accessibilityFrame, \.accessibilityFrame, \.frame) }
        set { read({ $0.accessibilityFrame = newValue }, { $0.accessibilityFrame = newValue }, { $0.frame = newValue }) }
    }
    @preconcurrency @MainActor public var accessibilityElements: [Any]? {
        get { read(\.accessibilityElements, \.accessibilityElements, \.elements) }
        set { read({ $0.accessibilityElements = newValue }, { $0.accessibilityElements = newValue }, { $0.elements = newValue }) }
    }
}
