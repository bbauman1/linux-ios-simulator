#pragma once
// The settings that apps ask about. An element's own labels and traits are in UIView.h.
#import <UIKit/UIView.h>
#import <UIKit/UIImage.h>
#import <UIKit/UIBezierPath.h>
NS_ASSUME_NONNULL_BEGIN
typedef NSString *UIAccessibilityTextualContext NS_TYPED_ENUM;
UIKIT_EXTERN UIAccessibilityTextualContext const UIAccessibilityTextualContextWordProcessing, UIAccessibilityTextualContextNarrative,
    UIAccessibilityTextualContextMessaging, UIAccessibilityTextualContextSpreadsheet, UIAccessibilityTextualContextFileSystem,
    UIAccessibilityTextualContextSourceCode, UIAccessibilityTextualContextConsole;
typedef uint32_t UIAccessibilityNotifications NS_TYPED_ENUM;
UIKIT_EXTERN const UIAccessibilityNotifications UIAccessibilityScreenChangedNotification, UIAccessibilityLayoutChangedNotification,
    UIAccessibilityAnnouncementNotification, UIAccessibilityPageScrolledNotification;
typedef NSString *UIAccessibilityAssistiveTechnologyIdentifier NS_TYPED_ENUM;
UIKIT_EXTERN UIAccessibilityAssistiveTechnologyIdentifier const UIAccessibilityNotificationVoiceOverIdentifier, UIAccessibilityNotificationSwitchControlIdentifier;
/// No assistive technology runs here, so nobody is told and nothing has its focus.
UIKIT_EXTERN void UIAccessibilityPostNotification(UIAccessibilityNotifications notification, id _Nullable argument);
UIKIT_EXTERN id _Nullable UIAccessibilityFocusedElement(UIAccessibilityAssistiveTechnologyIdentifier _Nullable assistiveTechnologyIdentifier);
/// These settings have the values of a new device and never change, so their notifications are never posted.
UIKIT_EXTERN BOOL UIAccessibilityIsVoiceOverRunning(void);
UIKIT_EXTERN BOOL UIAccessibilityIsSwitchControlRunning(void);
UIKIT_EXTERN BOOL UIAccessibilityIsAssistiveTouchRunning(void);
UIKIT_EXTERN BOOL UIAccessibilityIsSpeakScreenEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsSpeakSelectionEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsReduceMotionEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsReduceTransparencyEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsBoldTextEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsGrayscaleEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsInvertColorsEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsMonoAudioEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsClosedCaptioningEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsGuidedAccessEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsShakeToUndoEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsOnOffSwitchLabelsEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityIsVideoAutoplayEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityDarkerSystemColorsEnabled(void);
UIKIT_EXTERN BOOL UIAccessibilityShouldDifferentiateWithoutColor(void);
UIKIT_EXTERN BOOL UIAccessibilityPrefersCrossFadeTransitions(void);
UIKIT_EXTERN BOOL UIAccessibilityButtonShapesEnabled(void);
UIKIT_EXTERN NSNotificationName const UIAccessibilityVoiceOverStatusDidChangeNotification,
    UIAccessibilitySwitchControlStatusDidChangeNotification,
    UIAccessibilityAssistiveTouchStatusDidChangeNotification,
    UIAccessibilitySpeakScreenStatusDidChangeNotification,
    UIAccessibilitySpeakSelectionStatusDidChangeNotification,
    UIAccessibilityReduceMotionStatusDidChangeNotification,
    UIAccessibilityReduceTransparencyStatusDidChangeNotification,
    UIAccessibilityBoldTextStatusDidChangeNotification,
    UIAccessibilityGrayscaleStatusDidChangeNotification,
    UIAccessibilityInvertColorsStatusDidChangeNotification,
    UIAccessibilityMonoAudioStatusDidChangeNotification,
    UIAccessibilityClosedCaptioningStatusDidChangeNotification,
    UIAccessibilityGuidedAccessStatusDidChangeNotification,
    UIAccessibilityShakeToUndoDidChangeNotification,
    UIAccessibilityOnOffSwitchLabelsDidChangeNotification,
    UIAccessibilityVideoAutoplayStatusDidChangeNotification,
    UIAccessibilityDarkerSystemColorsStatusDidChangeNotification,
    UIAccessibilityShouldDifferentiateWithoutColorDidChangeNotification,
    UIAccessibilityPrefersCrossFadeTransitionsStatusDidChangeNotification,
    UIAccessibilityButtonShapesEnabledStatusDidChangeNotification,
    UIAccessibilityAnnouncementDidFinishNotification, UIAccessibilityElementFocusedNotification;
/// What the notifications above carry.
UIKIT_EXTERN NSString *const UIAccessibilityFocusedElementKey;
UIKIT_EXTERN NSString *const UIAccessibilityUnfocusedElementKey;
UIKIT_EXTERN NSString *const UIAccessibilityAssistiveTechnologyKey;
UIKIT_EXTERN NSString *const UIAccessibilityAnnouncementKeyStringValue;
UIKIT_EXTERN NSString *const UIAccessibilityAnnouncementKeyWasSuccessful;


typedef NS_ENUM(NSInteger, UIAccessibilityNavigationStyle) { UIAccessibilityNavigationStyleAutomatic, UIAccessibilityNavigationStyleSeparate, UIAccessibilityNavigationStyleCombined };
typedef NS_ENUM(NSInteger, UIAccessibilityScrollDirection) {
  UIAccessibilityScrollDirectionRight = 1, UIAccessibilityScrollDirectionLeft, UIAccessibilityScrollDirectionUp, UIAccessibilityScrollDirectionDown, UIAccessibilityScrollDirectionNext, UIAccessibilityScrollDirectionPrevious,
};
typedef NS_ENUM(NSInteger, UIAccessibilityContainerType) { UIAccessibilityContainerTypeNone, UIAccessibilityContainerTypeDataTable, UIAccessibilityContainerTypeList, UIAccessibilityContainerTypeLandmark, UIAccessibilityContainerTypeSemanticGroup };
@class UIAccessibilityCustomAction;
typedef BOOL (^UIAccessibilityCustomActionHandler)(UIAccessibilityCustomAction *customAction);
UIKIT_EXTERN NSString *const UIAccessibilityCustomActionCategoryEdit;
@interface UIAccessibilityCustomAction : NSObject
- (instancetype)initWithName:(NSString *)name target:(nullable id)target selector:(SEL)selector;
- (instancetype)initWithName:(NSString *)name actionHandler:(nullable UIAccessibilityCustomActionHandler)actionHandler;
- (instancetype)initWithName:(NSString *)name image:(nullable UIImage *)image target:(nullable id)target selector:(SEL)selector;
- (instancetype)initWithName:(NSString *)name image:(nullable UIImage *)image actionHandler:(nullable UIAccessibilityCustomActionHandler)actionHandler;
- (instancetype)initWithAttributedName:(NSAttributedString *)attributedName target:(nullable id)target selector:(SEL)selector;
- (instancetype)initWithAttributedName:(NSAttributedString *)attributedName actionHandler:(nullable UIAccessibilityCustomActionHandler)actionHandler;
- (instancetype)initWithAttributedName:(NSAttributedString *)attributedName image:(nullable UIImage *)image target:(nullable id)target selector:(SEL)selector;
- (instancetype)initWithAttributedName:(NSAttributedString *)attributedName image:(nullable UIImage *)image actionHandler:(nullable UIAccessibilityCustomActionHandler)actionHandler;
/// Kept.
@property(nullable, nonatomic, copy) NSString *category;
@property(nonatomic, copy) NSString *name;
@property(nonatomic, copy) NSAttributedString *attributedName;
@property(nullable, nonatomic, strong) UIImage *image;
@property(nullable, nonatomic, weak) id target;
@property(nonatomic) SEL selector;
@property(nullable, nonatomic, copy) UIAccessibilityCustomActionHandler actionHandler;
@end

/// Kept for VoiceOver, which doesn't exist here, and for apps that read them back.
@interface NSObject (UIAccessibilityDetails)
@property(nullable, nonatomic, copy) NSAttributedString *accessibilityAttributedLabel, *accessibilityAttributedValue, *accessibilityAttributedHint;
/// In screen coordinates. Views answer with their own frame unless one is set.
@property(nonatomic) CGRect accessibilityFrame;
@property(nullable, nonatomic, copy) UIBezierPath *accessibilityPath;
/// The middle of the frame unless one is set.
@property(nonatomic) CGPoint accessibilityActivationPoint;
@property(nullable, nonatomic, copy) NSString *accessibilityLanguage;
@property(nullable, nonatomic, copy) UIAccessibilityTextualContext accessibilityTextualContext;
@property(nonatomic) BOOL accessibilityElementsHidden, shouldGroupAccessibilityChildren, accessibilityIgnoresInvertColors, accessibilityRespondsToUserInteraction;
@property(nonatomic) UIAccessibilityNavigationStyle accessibilityNavigationStyle;
@property(nonatomic) UIAccessibilityContainerType accessibilityContainerType;
@property(nullable, nonatomic, copy) NSArray<UIAccessibilityCustomAction *> *accessibilityCustomActions;
@property(nullable, nonatomic, copy) NSArray<NSString *> *accessibilityUserInputLabels;
@property(nullable, nonatomic, copy) NSArray *accessibilityHeaderElements;
@property(nullable, nonatomic, copy) NSArray *accessibilityElements;
- (NSInteger)accessibilityElementCount;
- (nullable id)accessibilityElementAtIndex:(NSInteger)index;
- (NSInteger)indexOfAccessibilityElement:(id)element;
- (BOOL)accessibilityActivate;
- (void)accessibilityIncrement;
- (void)accessibilityDecrement;
- (BOOL)accessibilityScroll:(UIAccessibilityScrollDirection)direction;
/// Asked of elements with UIAccessibilityTraitSupportsZoom. The point is in the screen's coordinates.
- (BOOL)accessibilityZoomInAtPoint:(CGPoint)point NS_SWIFT_NAME(accessibilityZoomIn(at:));
- (BOOL)accessibilityZoomOutAtPoint:(CGPoint)point NS_SWIFT_NAME(accessibilityZoomOut(at:));
- (BOOL)accessibilityPerformEscape;
- (BOOL)accessibilityPerformMagicTap;
- (void)accessibilityElementDidBecomeFocused;
- (void)accessibilityElementDidLoseFocus;
- (BOOL)accessibilityElementIsFocused;
@end
typedef NS_ENUM(NSInteger, UIAccessibilityCustomRotorDirection) { UIAccessibilityCustomRotorDirectionPrevious, UIAccessibilityCustomRotorDirectionNext };
typedef NS_ENUM(NSInteger, UIAccessibilityCustomSystemRotorType) {
  UIAccessibilityCustomRotorTypeNone NS_SWIFT_NAME(none), UIAccessibilityCustomRotorTypeLink NS_SWIFT_NAME(link), UIAccessibilityCustomRotorTypeVisitedLink NS_SWIFT_NAME(visitedLink), UIAccessibilityCustomRotorTypeHeading NS_SWIFT_NAME(heading),
  UIAccessibilityCustomRotorTypeHeadingLevel1 NS_SWIFT_NAME(headingLevel1), UIAccessibilityCustomRotorTypeHeadingLevel2 NS_SWIFT_NAME(headingLevel2), UIAccessibilityCustomRotorTypeHeadingLevel3 NS_SWIFT_NAME(headingLevel3), UIAccessibilityCustomRotorTypeHeadingLevel4 NS_SWIFT_NAME(headingLevel4),
  UIAccessibilityCustomRotorTypeHeadingLevel5 NS_SWIFT_NAME(headingLevel5), UIAccessibilityCustomRotorTypeHeadingLevel6 NS_SWIFT_NAME(headingLevel6), UIAccessibilityCustomRotorTypeBoldText NS_SWIFT_NAME(boldText), UIAccessibilityCustomRotorTypeItalicText NS_SWIFT_NAME(italicText),
  UIAccessibilityCustomRotorTypeUnderlineText NS_SWIFT_NAME(underlineText), UIAccessibilityCustomRotorTypeMisspelledWord NS_SWIFT_NAME(misspelledWord), UIAccessibilityCustomRotorTypeImage NS_SWIFT_NAME(image), UIAccessibilityCustomRotorTypeTextField NS_SWIFT_NAME(textField),
  UIAccessibilityCustomRotorTypeTable NS_SWIFT_NAME(table), UIAccessibilityCustomRotorTypeList NS_SWIFT_NAME(list), UIAccessibilityCustomRotorTypeLandmark NS_SWIFT_NAME(landmark),
};
@class UITextRange;
@interface UIAccessibilityCustomRotorItemResult : NSObject
- (instancetype)initWithTargetElement:(id<NSObject>)targetElement targetRange:(nullable UITextRange *)targetRange;
@property(nullable, nonatomic, weak) id<NSObject> targetElement;
@property(nullable, nonatomic, strong) UITextRange *targetRange;
@end
@interface UIAccessibilityCustomRotorSearchPredicate : NSObject
@property(nonatomic, strong) UIAccessibilityCustomRotorItemResult *currentItem;
@property(nonatomic) UIAccessibilityCustomRotorDirection searchDirection;
@end
typedef UIAccessibilityCustomRotorItemResult *_Nullable (^UIAccessibilityCustomRotorSearch)(UIAccessibilityCustomRotorSearchPredicate *predicate);
@interface UIAccessibilityCustomRotor : NSObject
- (instancetype)initWithName:(NSString *)name itemSearchBlock:(UIAccessibilityCustomRotorSearch)itemSearchBlock;
- (instancetype)initWithAttributedName:(NSAttributedString *)attributedName itemSearchBlock:(UIAccessibilityCustomRotorSearch)itemSearchBlock;
- (instancetype)initWithSystemType:(UIAccessibilityCustomSystemRotorType)type itemSearchBlock:(UIAccessibilityCustomRotorSearch)itemSearchBlock;
@property(nonatomic, copy) NSString *name;
@property(nonatomic, copy) NSAttributedString *attributedName;
@property(nonatomic, copy) UIAccessibilityCustomRotorSearch itemSearchBlock;
@property(nonatomic, readonly) UIAccessibilityCustomSystemRotorType systemRotorType;
@end
@interface NSObject (UIAccessibilityCustomRotor)
@property(nullable, nonatomic, copy) NSArray<UIAccessibilityCustomRotor *> *accessibilityCustomRotors;
@end
@interface UIAccessibilityElement : UIResponder
- (instancetype)initWithAccessibilityContainer:(id)container;
@property(nullable, nonatomic, weak) id accessibilityContainer;
@property(nonatomic) CGRect accessibilityFrameInContainerSpace;
@end
UIKIT_EXTERN CGRect UIAccessibilityConvertFrameToScreenCoordinates(CGRect rect, UIView *view);
UIKIT_EXTERN UIBezierPath *UIAccessibilityConvertPathToScreenCoordinates(UIBezierPath *path, UIView *view);
/// Tables that an app draws itself. Nothing reads them yet.
@protocol UIAccessibilityContainerDataTableCell <NSObject>
- (NSRange)accessibilityRowRange;
- (NSRange)accessibilityColumnRange;
@end
@protocol UIAccessibilityContainerDataTable <NSObject>
- (nullable id<UIAccessibilityContainerDataTableCell>)accessibilityDataTableCellElementForRow:(NSUInteger)row column:(NSUInteger)column;
- (NSUInteger)accessibilityRowCount;
- (NSUInteger)accessibilityColumnCount;
@optional
- (nullable NSArray<id<UIAccessibilityContainerDataTableCell>> *)accessibilityHeaderElementsForRow:(NSUInteger)row;
- (nullable NSArray<id<UIAccessibilityContainerDataTableCell>> *)accessibilityHeaderElementsForColumn:(NSUInteger)column;
@end
NS_ASSUME_NONNULL_END
