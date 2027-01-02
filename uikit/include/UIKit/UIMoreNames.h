#pragma once
#import <UIKit/UIActivityViewController.h>
#import <UIKit/UIFocus.h>
#import <UIKit/UIGeometry.h>
#import <UIKit/UIOrientation.h>
#import <UIKit/UISearchController.h>
#import <UIKit/UITrait.h>
NS_ASSUME_NONNULL_BEGIN
// Geometry as text and back. Text that can't be read gives zeros.
UIKIT_EXTERN NSString *NSStringFromCGVector(CGVector v);
UIKIT_EXTERN NSString *NSStringFromCGAffineTransform(CGAffineTransform t);
UIKIT_EXTERN NSString *NSStringFromDirectionalEdgeInsets(NSDirectionalEdgeInsets i);
UIKIT_EXTERN NSString *NSStringFromUIOffset(UIOffset o);
UIKIT_EXTERN CGPoint CGPointFromString(NSString *s);
UIKIT_EXTERN CGVector CGVectorFromString(NSString *s);
UIKIT_EXTERN CGSize CGSizeFromString(NSString *s);
UIKIT_EXTERN CGRect CGRectFromString(NSString *s);
UIKIT_EXTERN CGAffineTransform CGAffineTransformFromString(NSString *s);
UIKIT_EXTERN UIEdgeInsets UIEdgeInsetsFromString(NSString *s);
UIKIT_EXTERN NSDirectionalEdgeInsets NSDirectionalEdgeInsetsFromString(NSString *s);
UIKIT_EXTERN UIOffset UIOffsetFromString(NSString *s);
static inline BOOL NSDirectionalEdgeInsetsEqualToDirectionalEdgeInsets(NSDirectionalEdgeInsets a, NSDirectionalEdgeInsets b) {
  return a.top == b.top && a.leading == b.leading && a.bottom == b.bottom && a.trailing == b.trailing;
}
// Rectangles in the current context.
UIKIT_EXTERN void UIRectFillUsingBlendMode(CGRect rect, CGBlendMode blendMode);
UIKIT_EXTERN void UIRectFrame(CGRect rect);
UIKIT_EXTERN void UIRectFrameUsingBlendMode(CGRect rect, CGBlendMode blendMode);
UIKIT_EXTERN void UIRectClip(CGRect rect);
static inline BOOL UIDeviceOrientationIsValidInterfaceOrientation(UIDeviceOrientation o) { return o >= UIDeviceOrientationPortrait && o <= UIDeviceOrientationLandscapeRight; }
/// Makes what is shared only when it is needed. A subclass answers `item`.
@interface UIActivityItemProvider : NSOperation <UIActivityItemSource>
- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithPlaceholderItem:(id)placeholderItem NS_DESIGNATED_INITIALIZER;
@property(nullable, nonatomic, readonly, strong) id placeholderItem;
@property(nullable, nonatomic, readonly, copy) UIActivityType activityType;
@property(nonatomic, readonly) id item;
@end
/// Shows a search controller inside another page.
@interface UISearchContainerViewController : UIViewController
- (instancetype)initWithSearchController:(UISearchController *)searchController;
@property(nonatomic, readonly, strong) UISearchController *searchController;
@end
@interface UITraitUserInterfaceIdiom : NSObject <UITraitDefinition>
@end
@interface UITraitDisplayGamut : NSObject <UITraitDefinition>
@end
/// Opens where the app's notifications are set, which is the same place as its other settings here.
UIKIT_EXTERN NSString *const UIApplicationOpenNotificationSettingsURLString;

#pragma mark Speaking
// Attributes of spoken text. Nothing speaks here, so they are only kept.
UIKIT_EXTERN NSAttributedStringKey const UIAccessibilitySpeechAttributePunctuation, UIAccessibilitySpeechAttributeLanguage,
    UIAccessibilitySpeechAttributePitch, UIAccessibilitySpeechAttributeQueueAnnouncement, UIAccessibilitySpeechAttributeIPANotation,
    UIAccessibilitySpeechAttributeSpellOut, UIAccessibilitySpeechAttributeAnnouncementPriority;
UIKIT_EXTERN NSAttributedStringKey const UIAccessibilityTextAttributeHeadingLevel, UIAccessibilityTextAttributeCustom, UIAccessibilityTextAttributeContext;
typedef NSString *UIAccessibilityPriority NS_TYPED_ENUM;
UIKIT_EXTERN UIAccessibilityPriority const UIAccessibilityPriorityHigh, UIAccessibilityPriorityDefault, UIAccessibilityPriorityLow;
@protocol UIAccessibilityReadingContent
- (NSInteger)accessibilityLineNumberForPoint:(CGPoint)point;
- (nullable NSString *)accessibilityContentForLineNumber:(NSInteger)lineNumber;
- (CGRect)accessibilityFrameForLineNumber:(NSInteger)lineNumber;
- (nullable NSString *)accessibilityPageContent;
@end

#pragma mark Text attributes
typedef NSString *NSTextEffectStyle NS_TYPED_ENUM;
UIKIT_EXTERN NSTextEffectStyle const NSTextEffectLetterpressStyle;
typedef NS_ENUM(NSInteger, NSWritingDirectionFormatType) { NSWritingDirectionEmbedding = 0 << 1, NSWritingDirectionOverride = 1 << 1 };

/// Marked text. The scheme chooses the colour, the app's tint without one. The looks are from memory of iOS.
typedef NSString *NSTextHighlightStyle NS_TYPED_ENUM;
UIKIT_EXTERN NSTextHighlightStyle const NSTextHighlightStyleDefault;
typedef NSString *NSTextHighlightColorScheme NS_TYPED_ENUM;
UIKIT_EXTERN NSTextHighlightColorScheme const NSTextHighlightColorSchemeDefault, NSTextHighlightColorSchemePurple, NSTextHighlightColorSchemePink,
    NSTextHighlightColorSchemeOrange, NSTextHighlightColorSchemeMint, NSTextHighlightColorSchemeBlue;
UIKIT_EXTERN NSAttributedStringKey const NSTextHighlightStyleAttributeName;
UIKIT_EXTERN NSAttributedStringKey const NSTextHighlightColorSchemeAttributeName;
typedef NSString *NSDataAssetName;
typedef NSDictionary<NSAttributedStringKey, id> *_Nonnull (^UITextAttributesConversionHandler)(NSDictionary<NSAttributedStringKey, id> *_Nonnull);

#pragma mark Search fields
@class NSItemProvider;
@protocol UISearchTextFieldDelegate <UITextFieldDelegate>
@optional
- (NSItemProvider *)searchTextField:(UISearchTextField *)searchTextField itemProviderForCopyingToken:(UISearchToken *)token NS_SWIFT_NAME(searchTextField(_:itemProviderForCopying:));
- (void)searchTextField:(UISearchTextField *)searchTextField didSelectSuggestion:(id<UISearchSuggestion>)suggestion;
@end

#pragma mark Traits
typedef void (^UITraitMutations)(id<UIMutableTraits> mutableTraits) NS_SWIFT_UNAVAILABLE("Swift closures take an inout value");
typedef NS_ENUM(NSInteger, UIUserInterfaceActiveAppearance) { UIUserInterfaceActiveAppearanceUnspecified = -1, UIUserInterfaceActiveAppearanceInactive, UIUserInterfaceActiveAppearanceActive };
typedef NS_ENUM(NSInteger, UISceneCaptureState) { UISceneCaptureStateUnspecified = -1, UISceneCaptureStateInactive, UISceneCaptureStateActive };
@interface UITraitCollection (UIMoreTraits)
/// Always active, and never captured.
@property(nonatomic, readonly) UIUserInterfaceActiveAppearance activeAppearance;
@property(nonatomic, readonly) UISceneCaptureState sceneCaptureState;
@end
@interface UITraitForceTouchCapability : NSObject <UITraitDefinition>
@end
@interface UITraitActiveAppearance : NSObject <UITraitDefinition>
@end
@interface UITraitSceneCaptureState : NSObject <UITraitDefinition>
@end

#pragma mark Focus
/// On a phone without a keyboard nothing has focus, so none of these are asked.
@protocol UIFocusItem <UIFocusEnvironment>
@property(nonatomic, readonly) BOOL canBecomeFocused;
@property(nonatomic, readonly) CGRect frame;
@optional
@property(nonatomic, readonly) BOOL isTransparentFocusItem;
@end
@interface UITableViewFocusUpdateContext : UIFocusUpdateContext
@property(nonatomic, strong, readonly, nullable) NSIndexPath *previouslyFocusedIndexPath, *nextFocusedIndexPath;
@end
@interface UICollectionViewFocusUpdateContext : UIFocusUpdateContext
@property(nonatomic, strong, readonly, nullable) NSIndexPath *previouslyFocusedIndexPath, *nextFocusedIndexPath;
@end

@interface UIView (UIAccessibilityIdentification) <UIAccessibilityIdentification>
@end
@interface UIBarItem (UIAccessibilityIdentification) <UIAccessibilityIdentification>
@end
@interface UITab (UIAccessibilityIdentification) <UIAccessibilityIdentification>
@end
@interface UIAlertAction (UIAccessibilityIdentification) <UIAccessibilityIdentification>
@end
@interface UIMenuElement (UIAccessibilityIdentification) <UIAccessibilityIdentification>
@end
@interface UIAccessibilityElement (UIAccessibilityIdentification) <UIAccessibilityIdentification>
@end
@interface UIImage (UIAccessibilityIdentification) <UIAccessibilityIdentification>
@end

#pragma mark Pressing harder
@class UIPreviewInteraction;
@protocol UIPreviewInteractionDelegate <NSObject>
- (void)previewInteraction:(UIPreviewInteraction *)previewInteraction didUpdatePreviewTransition:(CGFloat)transitionProgress ended:(BOOL)ended;
- (void)previewInteractionDidCancel:(UIPreviewInteraction *)previewInteraction;
@optional
- (BOOL)previewInteractionShouldBegin:(UIPreviewInteraction *)previewInteraction;
- (void)previewInteraction:(UIPreviewInteraction *)previewInteraction didUpdateCommitTransition:(CGFloat)transitionProgress ended:(BOOL)ended;
@end
/// Needs a screen that feels pressure, which no phone since 2019 has. Its delegate hears nothing.
@interface UIPreviewInteraction : NSObject
- (instancetype)initWithView:(UIView *)view;
@property(nonatomic, readonly, weak) UIView *view;
@property(nonatomic, weak, nullable) id<UIPreviewInteractionDelegate> delegate;
- (CGPoint)locationInCoordinateSpace:(nullable id<UICoordinateSpace>)coordinateSpace;
- (void)cancelInteraction;
@end

#pragma mark Large text
/// Pictures that grow with the text once it has one of the accessibility sizes.
@protocol UIAccessibilityContentSizeCategoryImageAdjusting <NSObject>
@property(nonatomic) BOOL adjustsImageSizeForAccessibilityContentSizeCategory;
@end
@interface UIImageView (UIAccessibilityContentSizeCategoryImageAdjusting) <UIAccessibilityContentSizeCategoryImageAdjusting>
@property(nonatomic) BOOL adjustsImageSizeForAccessibilityContentSizeCategory;
@end
@interface UIButton (UIAccessibilityContentSizeCategoryImageAdjusting) <UIAccessibilityContentSizeCategoryImageAdjusting>
@property(nonatomic) BOOL adjustsImageSizeForAccessibilityContentSizeCategory;
@end

#pragma mark Colours of configurations
/// Gray, the tint colour in place of any colour, and a colour as it is for a configuration that is not selected.
UIKIT_EXTERN UIConfigurationColorTransformer const UIConfigurationColorTransformerGrayscale NS_REFINED_FOR_SWIFT;
UIKIT_EXTERN UIConfigurationColorTransformer const UIConfigurationColorTransformerPreferredTint NS_REFINED_FOR_SWIFT;
UIKIT_EXTERN UIConfigurationColorTransformer const UIConfigurationColorTransformerMonochromeTint NS_REFINED_FOR_SWIFT;
typedef void (^UICollectionViewCellConfigurationUpdateHandler)(__kindof UICollectionViewCell *cell, UICellConfigurationState *state);
typedef void (^UITableViewHeaderFooterViewConfigurationUpdateHandler)(__kindof UITableViewHeaderFooterView *headerFooterView, UIViewConfigurationState *state);
typedef void (^UITableViewCellConfigurationUpdateHandler)(__kindof UITableViewCell *cell, UICellConfigurationState *state);

#pragma mark Videos
/// Copies the file into the app's own Photos folder, as UIImageWriteToSavedPhotosAlbum does with pictures.
UIKIT_EXTERN BOOL UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(NSString *videoPath);
UIKIT_EXTERN void UISaveVideoAtPathToSavedPhotosAlbum(NSString *videoPath, id _Nullable completionTarget, SEL _Nullable completionSelector, void *_Nullable contextInfo);

#pragma mark The accessory of a tab bar
/// Where the accessory is: above the tab bar (regular), or inside it while the bar is small (inline). Its views read it from their traits.
typedef NS_ENUM(NSInteger, UITabAccessoryEnvironment) { UITabAccessoryEnvironmentUnspecified, UITabAccessoryEnvironmentNone, UITabAccessoryEnvironmentRegular, UITabAccessoryEnvironmentInline } NS_SWIFT_NAME(UITabAccessory.Environment);
@interface UITraitCollection (UITabAccessory)
@property(nonatomic, readonly) UITabAccessoryEnvironment tabAccessoryEnvironment;
@end
@interface UITraitTabAccessoryEnvironment : NSObject <UITraitDefinition>
@end

#pragma mark Vertical bars
// iPhone Duo puts the bars at the side of the screen when it is open. No device here does, so there is no edge, and the wishes have no effect.
typedef NS_ENUM(NSInteger, UIVerticalBarEdge) { UIVerticalBarEdgeUnspecified, UIVerticalBarEdgeLeading, UIVerticalBarEdgeTrailing };
typedef NS_ENUM(NSInteger, UIVerticalBarBehavior) { UIVerticalBarBehaviorAutomatic, UIVerticalBarBehaviorDisabled };
typedef NS_ENUM(NSInteger, UIBarButtonItemAxisBehavior) { UIBarButtonItemAxisBehaviorAutomatic, UIBarButtonItemAxisBehaviorHorizontalOnly, UIBarButtonItemAxisBehaviorVerticalPreferred } NS_SWIFT_NAME(UIBarButtonItem.AxisBehavior);
@interface UITraitCollection (UIVerticalBar)
@property(nonatomic, readonly) UIVerticalBarEdge verticalBarEdge;
@end
@interface UITraitVerticalBarEdge : NSObject <UITraitDefinition>
@end
@interface UIViewController (UIVerticalBar)
@property(nonatomic, readonly) UIVerticalBarBehavior preferredVerticalBarBehavior;
- (void)setNeedsUpdateOfVerticalBarBehavior;
- (void)setNeedsUpdateOfVerticalBarConfiguration;
@property(nonatomic, readonly, nullable) UIViewController *childViewControllerForPreferredVerticalBarBehavior NS_SWIFT_NAME(childForPreferredVerticalBarBehavior);
@end
typedef NS_ENUM(NSInteger, UIBarButtonItemVisibilityPriority) { UIBarButtonItemVisibilityPriorityAutomatic, UIBarButtonItemVisibilityPriorityLow, UIBarButtonItemVisibilityPriorityHigh } NS_SWIFT_NAME(UIBarButtonItem.VisibilityPriority);
@interface UIBarButtonItem (UIVerticalBar)
@property(nonatomic) UIBarButtonItemAxisBehavior axisBehavior;
/// Kept: a new symbol is there at once.
@property(nonatomic, getter=isSymbolAnimationEnabled) BOOL symbolAnimationEnabled;
/// Which items go into the overflow menu first. Kept for the app: our bars have no such menu.
@property(nonatomic) UIBarButtonItemVisibilityPriority visibilityPriority;
@end
typedef NS_ENUM(NSInteger, UIBarContainerBehavior) { UIBarContainerBehaviorAutomatic, UIBarContainerBehaviorLocal };
@interface UINavigationController (UIBarContainerBehavior)
/// Kept for the app. Every navigation controller here draws a bar of its own, which is what `local` asks for.
@property(nonatomic) UIBarContainerBehavior barContainerBehavior;
@end

#pragma mark Bars that shrink while scrolling
/// New in iOS 27. Kept: navigation bars never shrink here.
typedef NS_ENUM(NSInteger, UIBarMinimizationBehavior) { UIBarMinimizationBehaviorAutomatic, UIBarMinimizationBehaviorNever, UIBarMinimizationBehaviorOnScrollDown, UIBarMinimizationBehaviorOnScrollUp };
@interface UIBarMinimization : NSObject <NSCopying>
@property(nonatomic) UIBarMinimizationBehavior minimizationBehavior;
@end
@interface UINavigationItem (UIBarMinimization)
@property(null_resettable, nonatomic, copy) UIBarMinimization *navigationBarMinimization;
@end

#pragma mark Parts of a view to lay out in
typedef NS_ENUM(NSInteger, UIViewLayoutRegionAdaptivityAxis) { UIViewLayoutRegionAdaptivityAxisNone, UIViewLayoutRegionAdaptivityAxisHorizontal, UIViewLayoutRegionAdaptivityAxisVertical } NS_SWIFT_NAME(UIViewLayoutRegion.AdaptivityAxis);
/// The safe area, the margins or the readable width. A phone has no window buttons in its corners, so staying clear of corners changes nothing.
@interface UIViewLayoutRegion : NSObject <NSCopying>
+ (instancetype)safeAreaLayoutRegionWithCornerAdaptation:(UIViewLayoutRegionAdaptivityAxis)adaptivityAxis NS_SWIFT_NAME(safeArea(cornerAdaptation:));
+ (instancetype)marginsLayoutRegionWithCornerAdaptation:(UIViewLayoutRegionAdaptivityAxis)adaptivityAxis NS_SWIFT_NAME(margins(cornerAdaptation:));
+ (instancetype)readableContentLayoutRegionWithCornerAdaptation:(UIViewLayoutRegionAdaptivityAxis)adaptivityAxis NS_SWIFT_NAME(readableContent(cornerAdaptation:));
/// Where a bar of the app's own goes: along one edge, inside the safe area. At a side whose safe area has room for the bar, it stands in the middle of that room. Not measured.
+ (instancetype)layoutRegionForBarOnEdge:(UIRectEdge)edge extent:(CGFloat)extent NS_SWIFT_NAME(bar(onEdge:extent:));
+ (instancetype)layoutRegionForBarOnEdge:(UIRectEdge)edge NS_SWIFT_NAME(bar(onEdge:));
+ (instancetype)layoutRegionForBarOnDirectionalEdge:(NSDirectionalRectEdge)edge extent:(CGFloat)extent NS_SWIFT_NAME(bar(onDirectionalEdge:extent:));
+ (instancetype)layoutRegionForBarOnDirectionalEdge:(NSDirectionalRectEdge)edge NS_SWIFT_NAME(bar(onDirectionalEdge:));
@end
@interface UIView (UIViewLayoutRegion)
- (UILayoutGuide *)layoutGuideForLayoutRegion:(UIViewLayoutRegion *)layoutRegion;
- (UIEdgeInsets)edgeInsetsForLayoutRegion:(UIViewLayoutRegion *)layoutRegion;
- (NSDirectionalEdgeInsets)directionalEdgeInsetsForLayoutRegion:(UIViewLayoutRegion *)layoutRegion;
@end

#pragma mark What text comes from
@interface UITextInputContext : NSObject
/// nil while nothing takes text.
+ (nullable instancetype)currentInputContext NS_SWIFT_NAME(current());
/// A Mac's keyboard types here, but as on a phone without one, the keys on the screen are shown.
@property(nonatomic, getter=isPencilInputExpected) BOOL pencilInputExpected;
@property(nonatomic, getter=isDictationInputExpected) BOOL dictationInputExpected;
@property(nonatomic, getter=isHardwareKeyboardInputExpected) BOOL hardwareKeyboardInputExpected;
@end

#pragma mark Notification settings before UserNotifications
typedef NS_OPTIONS(NSUInteger, UIRemoteNotificationType) {
  UIRemoteNotificationTypeNone = 0, UIRemoteNotificationTypeBadge = 1 << 0, UIRemoteNotificationTypeSound = 1 << 1, UIRemoteNotificationTypeAlert = 1 << 2, UIRemoteNotificationTypeNewsstandContentAvailability = 1 << 3,
};
typedef NS_OPTIONS(NSUInteger, UIUserNotificationType) { UIUserNotificationTypeNone = 0, UIUserNotificationTypeBadge = 1 << 0, UIUserNotificationTypeSound = 1 << 1, UIUserNotificationTypeAlert = 1 << 2 };
typedef NS_ENUM(NSUInteger, UIUserNotificationActivationMode) { UIUserNotificationActivationModeForeground, UIUserNotificationActivationModeBackground };
typedef NS_ENUM(NSUInteger, UIUserNotificationActionContext) { UIUserNotificationActionContextDefault, UIUserNotificationActionContextMinimal };
@interface UIUserNotificationAction : NSObject <NSCopying, NSMutableCopying>
@property(nullable, nonatomic, copy, readonly) NSString *identifier, *title;
@property(nonatomic, readonly) UIUserNotificationActivationMode activationMode;
@property(nonatomic, readonly, getter=isAuthenticationRequired) BOOL authenticationRequired;
@property(nonatomic, readonly, getter=isDestructive) BOOL destructive;
@end
@interface UIMutableUserNotificationAction : UIUserNotificationAction
@property(nullable, nonatomic, copy) NSString *identifier, *title;
@property(nonatomic) UIUserNotificationActivationMode activationMode;
@property(nonatomic, getter=isAuthenticationRequired) BOOL authenticationRequired;
@property(nonatomic, getter=isDestructive) BOOL destructive;
@end
@interface UIUserNotificationCategory : NSObject <NSCopying, NSMutableCopying>
@property(nullable, nonatomic, copy, readonly) NSString *identifier;
- (nullable NSArray<UIUserNotificationAction *> *)actionsForContext:(UIUserNotificationActionContext)context;
@end
@interface UIMutableUserNotificationCategory : UIUserNotificationCategory
@property(nullable, nonatomic, copy) NSString *identifier;
- (void)setActions:(nullable NSArray<UIUserNotificationAction *> *)actions forContext:(UIUserNotificationActionContext)context;
@end
@interface UIUserNotificationSettings : NSObject
+ (instancetype)settingsForTypes:(UIUserNotificationType)types categories:(nullable NSSet<UIUserNotificationCategory *> *)categories;
@property(nonatomic, readonly) UIUserNotificationType types;
@property(nullable, nonatomic, copy, readonly) NSSet<UIUserNotificationCategory *> *categories;
@end
@interface UIApplication (UIUserNotificationSettings)
/// Granted without a question; the app delegate hears of it in application:didRegisterUserNotificationSettings:.
- (void)registerUserNotificationSettings:(UIUserNotificationSettings *)notificationSettings;
/// Before iOS 8. Only the plain method is left that does something.
- (void)registerForRemoteNotificationTypes:(UIRemoteNotificationType)types;
@property(nullable, nonatomic, readonly) UIUserNotificationSettings *currentUserNotificationSettings;
@end

#pragma mark Old action sheets
@class UIActionSheet;
typedef NS_ENUM(NSInteger, UIActionSheetStyle) { UIActionSheetStyleAutomatic = -1, UIActionSheetStyleDefault = 0, UIActionSheetStyleBlackTranslucent = 1, UIActionSheetStyleBlackOpaque = 2 };
@protocol UIActionSheetDelegate <NSObject>
@optional
- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex;
- (void)actionSheetCancel:(UIActionSheet *)actionSheet;
- (void)willPresentActionSheet:(UIActionSheet *)actionSheet;
- (void)didPresentActionSheet:(UIActionSheet *)actionSheet;
- (void)actionSheet:(UIActionSheet *)actionSheet willDismissWithButtonIndex:(NSInteger)buttonIndex;
- (void)actionSheet:(UIActionSheet *)actionSheet didDismissWithButtonIndex:(NSInteger)buttonIndex;
@end
/// From before UIAlertController, which shows it.
@interface UIActionSheet : UIView
- (instancetype)initWithTitle:(nullable NSString *)title delegate:(nullable id<UIActionSheetDelegate>)delegate cancelButtonTitle:(nullable NSString *)cancelButtonTitle destructiveButtonTitle:(nullable NSString *)destructiveButtonTitle otherButtonTitles:(nullable NSString *)otherButtonTitles, ... NS_REQUIRES_NIL_TERMINATION;
@property(nullable, nonatomic, weak) id<UIActionSheetDelegate> delegate;
@property(nonatomic, copy) NSString *title;
@property(nonatomic) UIActionSheetStyle actionSheetStyle;
- (NSInteger)addButtonWithTitle:(nullable NSString *)title;
- (nullable NSString *)buttonTitleAtIndex:(NSInteger)buttonIndex;
@property(nonatomic, readonly) NSInteger numberOfButtons;
/// -1 when there is none.
@property(nonatomic) NSInteger cancelButtonIndex, destructiveButtonIndex;
@property(nonatomic, readonly) NSInteger firstOtherButtonIndex;
@property(nonatomic, readonly, getter=isVisible) BOOL visible;
- (void)showInView:(UIView *)view;
- (void)showFromRect:(CGRect)rect inView:(UIView *)view animated:(BOOL)animated;
- (void)showFromToolbar:(UIToolbar *)toolbar NS_SWIFT_NAME(show(from:));
- (void)showFromTabBar:(UITabBar *)tabBar NS_SWIFT_NAME(show(from:));
- (void)showFromBarButtonItem:(UIBarButtonItem *)item animated:(BOOL)animated NS_SWIFT_NAME(show(from:animated:));
- (void)dismissWithClickedButtonIndex:(NSInteger)buttonIndex animated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
