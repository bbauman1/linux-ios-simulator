#import "UIKitPrivate.h"

const UIAccessibilityNotifications UIAccessibilityScreenChangedNotification = 1000, UIAccessibilityLayoutChangedNotification = 1001,
    UIAccessibilityAnnouncementNotification = 1008, UIAccessibilityPageScrolledNotification = 1009;
UIAccessibilityAssistiveTechnologyIdentifier const UIAccessibilityNotificationVoiceOverIdentifier = @"UIAccessibilityNotificationVoiceOverIdentifier",
    UIAccessibilityNotificationSwitchControlIdentifier = @"UIAccessibilityNotificationSwitchControlIdentifier";
void UIAccessibilityPostNotification(UIAccessibilityNotifications n, id a) {}
id UIAccessibilityFocusedElement(UIAccessibilityAssistiveTechnologyIdentifier i) { return nil; }

BOOL UIAccessibilityIsVoiceOverRunning(void) { return NO; }
BOOL UIAccessibilityIsSwitchControlRunning(void) { return NO; }
BOOL UIAccessibilityIsAssistiveTouchRunning(void) { return NO; }
BOOL UIAccessibilityIsSpeakScreenEnabled(void) { return NO; }
BOOL UIAccessibilityIsSpeakSelectionEnabled(void) { return NO; }
BOOL UIAccessibilityIsReduceMotionEnabled(void) { return NO; }
BOOL UIAccessibilityIsReduceTransparencyEnabled(void) { return NO; }
BOOL UIAccessibilityIsBoldTextEnabled(void) { return NO; }
BOOL UIAccessibilityIsGrayscaleEnabled(void) { return NO; }
BOOL UIAccessibilityIsInvertColorsEnabled(void) { return NO; }
BOOL UIAccessibilityIsMonoAudioEnabled(void) { return NO; }
BOOL UIAccessibilityIsClosedCaptioningEnabled(void) { return NO; }
BOOL UIAccessibilityIsGuidedAccessEnabled(void) { return NO; }
BOOL UIAccessibilityIsShakeToUndoEnabled(void) { return YES; }
BOOL UIAccessibilityIsOnOffSwitchLabelsEnabled(void) { return NO; }
BOOL UIAccessibilityIsVideoAutoplayEnabled(void) { return YES; }
BOOL UIAccessibilityDarkerSystemColorsEnabled(void) { return NO; }
BOOL UIAccessibilityShouldDifferentiateWithoutColor(void) { return NO; }
BOOL UIAccessibilityPrefersCrossFadeTransitions(void) { return NO; }
BOOL UIAccessibilityButtonShapesEnabled(void) { return NO; }

#define NOTE(n) NSNotificationName const UIAccessibility##n##Notification = @"UIAccessibility" #n "Notification";
NOTE(VoiceOverStatusDidChange)
NOTE(SwitchControlStatusDidChange)
NOTE(AssistiveTouchStatusDidChange)
NOTE(SpeakScreenStatusDidChange)
NOTE(SpeakSelectionStatusDidChange)
NOTE(ReduceMotionStatusDidChange)
NOTE(ReduceTransparencyStatusDidChange)
NOTE(BoldTextStatusDidChange)
NOTE(GrayscaleStatusDidChange)
NOTE(InvertColorsStatusDidChange)
NOTE(MonoAudioStatusDidChange)
NOTE(ClosedCaptioningStatusDidChange)
NOTE(GuidedAccessStatusDidChange)
NOTE(ShakeToUndoDidChange)
NOTE(OnOffSwitchLabelsDidChange)
NOTE(VideoAutoplayStatusDidChange)
NOTE(DarkerSystemColorsStatusDidChange)
NOTE(ShouldDifferentiateWithoutColorDidChange)
NOTE(PrefersCrossFadeTransitionsStatusDidChange)
NOTE(ButtonShapesEnabledStatusDidChange)
NOTE(AnnouncementDidFinish)
NOTE(ElementFocused)
