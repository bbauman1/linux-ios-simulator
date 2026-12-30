#pragma once
#import <UIKit/UIActivityViewController.h>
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
typedef NSString *UIAccessibilityTextualContext NS_TYPED_ENUM;
UIKIT_EXTERN UIAccessibilityTextualContext const UIAccessibilityTextualContextWordProcessing, UIAccessibilityTextualContextNarrative,
    UIAccessibilityTextualContextMessaging, UIAccessibilityTextualContextSpreadsheet, UIAccessibilityTextualContextFileSystem,
    UIAccessibilityTextualContextSourceCode, UIAccessibilityTextualContextConsole;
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

#pragma mark Colours of configurations
/// Gray, the tint colour in place of any colour, and a colour as it is for a configuration that is not selected.
UIKIT_EXTERN UIConfigurationColorTransformer const UIConfigurationColorTransformerGrayscale NS_REFINED_FOR_SWIFT;
UIKIT_EXTERN UIConfigurationColorTransformer const UIConfigurationColorTransformerPreferredTint NS_REFINED_FOR_SWIFT;
UIKIT_EXTERN UIConfigurationColorTransformer const UIConfigurationColorTransformerMonochromeTint NS_REFINED_FOR_SWIFT;
typedef void (^UICollectionViewCellConfigurationUpdateHandler)(__kindof UICollectionViewCell *cell, UICellConfigurationState *state);
typedef void (^UITableViewCellConfigurationUpdateHandler)(__kindof UITableViewCell *cell, UICellConfigurationState *state);

#pragma mark Videos
/// Copies the file into the app's own Photos folder, as UIImageWriteToSavedPhotosAlbum does with pictures.
UIKIT_EXTERN BOOL UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(NSString *videoPath);
UIKIT_EXTERN void UISaveVideoAtPathToSavedPhotosAlbum(NSString *videoPath, id _Nullable completionTarget, SEL _Nullable completionSelector, void *_Nullable contextInfo);
NS_ASSUME_NONNULL_END
