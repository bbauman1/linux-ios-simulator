// UIAccessibility as Swift has it. Written with the functions in uikit/include/UIKit/UIAccessibility.h.
public enum UIAccessibility {
  public static var focusedElementUserInfoKey: String { "UIAccessibilityFocusedElementKey" }
  public static var unfocusedElementUserInfoKey: String { "UIAccessibilityUnfocusedElementKey" }
  public static var assistiveTechnologyUserInfoKey: String { "UIAccessibilityAssistiveTechnologyKey" }
    public typealias Notification = UIAccessibilityNotifications
    public typealias AssistiveTechnologyIdentifier = UIAccessibilityAssistiveTechnologyIdentifier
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
    public static var announcementStringValueUserInfoKey: String { "UIAccessibilityAnnouncementKeyStringValue" }
    public static var announcementWasSuccessfulUserInfoKey: String { "UIAccessibilityAnnouncementKeyWasSuccessful" }
}
