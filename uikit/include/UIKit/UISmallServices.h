// Small things around an app: spring loading, what a view offers to share, screenshots and ad attribution.
#pragma once
#import <UIKit/UIDragInteraction.h>
#import <UIKit/UIActivityViewController.h>
#import <UIKit/UIButton.h>
#import <UIKit/UIScene.h>
NS_ASSUME_NONNULL_BEGIN

#pragma mark Spring loading
/// Opens something when a dragged item is held over it.
@protocol UISpringLoadedInteractionSupporting <NSObject>
@property(nonatomic, getter=isSpringLoaded) BOOL springLoaded;
@end
typedef NS_ENUM(NSInteger, UISpringLoadedInteractionEffectState) {
  UISpringLoadedInteractionEffectStateInactive, UISpringLoadedInteractionEffectStatePossible, UISpringLoadedInteractionEffectStateActivating, UISpringLoadedInteractionEffectStateActivated,
};
@class UISpringLoadedInteraction;
@protocol UISpringLoadedInteractionContext <NSObject>
@property(nonatomic, readonly) UISpringLoadedInteractionEffectState state;
@property(nullable, nonatomic, strong) UIView *targetView;
@property(nullable, nonatomic, strong) id targetItem;
- (CGPoint)locationInView:(nullable UIView *)view;
@end
@protocol UISpringLoadedInteractionBehavior <NSObject>
- (BOOL)shouldAllowInteraction:(UISpringLoadedInteraction *)interaction withContext:(id<UISpringLoadedInteractionContext>)context;
@optional
- (void)interactionDidFinish:(UISpringLoadedInteraction *)interaction;
@end
@protocol UISpringLoadedInteractionEffect <NSObject>
- (void)interaction:(UISpringLoadedInteraction *)interaction didChangeWithContext:(id<UISpringLoadedInteractionContext>)context;
@end
@interface UISpringLoadedInteraction : NSObject <UIInteraction>
- (instancetype)initWithInteractionBehavior:(nullable id<UISpringLoadedInteractionBehavior>)interactionBehavior interactionEffect:(nullable id<UISpringLoadedInteractionEffect>)interactionEffect activationHandler:(void (^)(UISpringLoadedInteraction *interaction, id<UISpringLoadedInteractionContext> context))handler;
- (instancetype)initWithActivationHandler:(void (^)(UISpringLoadedInteraction *interaction, id<UISpringLoadedInteractionContext> context))handler;
/// Without its own, it is allowed always.
@property(nullable, nonatomic, readonly, strong) id<UISpringLoadedInteractionBehavior> interactionBehavior;
/// Without its own, the view blinks.
@property(nullable, nonatomic, readonly, strong) id<UISpringLoadedInteractionEffect> interactionEffect;
@end
/// Pressed when an item is held over it.
@interface UIButton (UISpringLoading) <UISpringLoadedInteractionSupporting>
@end

#pragma mark Hinges
/// Devices that fold tell their hinge's angle, in radians. None of the devices here folds, so nothing makes one.
typedef NS_ENUM(NSInteger, UIHingeStatus) { UIHingeStatusClosed, UIHingeStatusPartiallyOpen, UIHingeStatusFullyOpen } NS_SWIFT_NAME(UIHinge.Status);
@interface UIHinge : NSObject <NSCopying>
@property(nonatomic, readonly) CGFloat angle;
@property(nonatomic, readonly) UIHingeStatus status;
@end
NS_SWIFT_NAME(UIHingeInteraction.Update)
@interface UIHingeInteractionUpdate : NSObject
@property(nullable, nonatomic, readonly) UIHinge *hinge;
@end
/// Its handler is never called, because no device here has a hinge.
@interface UIHingeInteraction : NSObject <UIInteraction>
- (instancetype)initWithUpdateHandler:(void (^)(UIHingeInteraction *interaction, UIHingeInteractionUpdate *update))updateHandler;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@end

#pragma mark Sharing
typedef NSString *UIActivityItemsConfigurationMetadataKey NS_TYPED_EXTENSIBLE_ENUM;
UIKIT_EXTERN UIActivityItemsConfigurationMetadataKey const UIActivityItemsConfigurationMetadataKeyTitle, UIActivityItemsConfigurationMetadataKeyMessageBody;
typedef NSString *UIActivityItemsConfigurationPreviewIntent NS_TYPED_EXTENSIBLE_ENUM;
UIKIT_EXTERN UIActivityItemsConfigurationPreviewIntent const UIActivityItemsConfigurationPreviewIntentFullSize, UIActivityItemsConfigurationPreviewIntentThumbnail;
typedef NSString *UIActivityItemsConfigurationInteraction NS_TYPED_EXTENSIBLE_ENUM;
UIKIT_EXTERN UIActivityItemsConfigurationInteraction const UIActivityItemsConfigurationInteractionShare, UIActivityItemsConfigurationInteractionCopy;

/// Which things a view or controller offers to share. The items are NSItemProviders or what they are made of.
@interface UIActivityItemsConfiguration : NSObject
- (instancetype)initWithSimItems:(NSArray *)items NS_SWIFT_NAME(init(simItems:));
@property(nonatomic, readonly) NSArray *simItems;
@property(nullable, nonatomic, strong) id localObject;
@property(nonatomic, copy) NSArray<UIActivityItemsConfigurationInteraction> *supportedInteractions;
@property(nullable, nonatomic, copy) id _Nullable (^metadataProvider)(UIActivityItemsConfigurationMetadataKey key);
@property(nullable, nonatomic, copy) NSArray<UIActivity *> *(^applicationActivitiesProvider)(void);
@end
@interface UIResponder (UIActivityItemsConfiguration)
/// Kept for the app's own use; nothing asks for it by itself.
@property(nullable, nonatomic, strong) UIActivityItemsConfiguration *activityItemsConfiguration;
@end
@interface UIActivityViewController (UIActivityItemsConfiguration)
- (instancetype)initWithActivityItemsConfiguration:(UIActivityItemsConfiguration *)activityItemsConfiguration;
@end

#pragma mark Screenshots
@class UIScreenshotService;
@protocol UIScreenshotServiceDelegate <NSObject>
@optional
- (void)screenshotService:(UIScreenshotService *)screenshotService generatePDFRepresentationWithCompletion:(void (^)(NSData *_Nullable PDFData, NSInteger indexOfCurrentPage, CGRect rectInCurrentPage))completionHandler;
@end
/// Would offer the whole page as a PDF file after a screenshot. There is no such button here, so the delegate is not asked.
@interface UIScreenshotService : NSObject
@property(nullable, nonatomic, weak) id<UIScreenshotServiceDelegate> delegate;
@property(nullable, nonatomic, readonly, weak) UIWindowScene *windowScene;
@end
@interface UIWindowScene (UIScreenshotService)
@property(nullable, nonatomic, readonly) UIScreenshotService *screenshotService;
@end

#pragma mark Ads
/// Which ad was tapped. Nothing is reported to anyone.
@interface UIEventAttribution : NSObject <NSCopying>
- (instancetype)initWithSourceIdentifier:(uint8_t)sourceIdentifier destinationURL:(NSURL *)destinationURL sourceDescription:(NSString *)sourceDescription purchaser:(NSString *)purchaser;
@property(nonatomic, readonly) uint8_t sourceIdentifier;
@property(nonatomic, readonly, copy) NSURL *destinationURL;
@property(nullable, nonatomic, readonly, copy) NSURL *reportEndpoint;
@property(nonatomic, readonly, copy) NSString *sourceDescription, *purchaser;
@end
@interface UIEventAttribution (SIMSwift)
- (instancetype)initWithSimSource:(NSInteger)source destinationURL:(NSURL *)destinationURL sourceDescription:(NSString *)sourceDescription purchaser:(NSString *)purchaser NS_SWIFT_NAME(init(simSource:destinationURL:sourceDescription:purchaser:));
@property(nonatomic, readonly) NSInteger simSource;
@end
/// Lies over an ad and lets touches through.
@interface UIEventAttributionView : UIView
@end

#pragma mark Screen
@interface UIScreenMode : NSObject
/// In pixels.
@property(nonatomic, readonly) CGSize size;
@property(nonatomic, readonly) CGFloat pixelAspectRatio;
@end
@interface UIScreen (UIScreenMode)
@property(nullable, nonatomic, strong) UIScreenMode *currentMode;
@property(nullable, nonatomic, readonly) UIScreenMode *preferredMode;
@property(nonatomic, readonly, copy) NSArray<UIScreenMode *> *availableModes;
@end
NS_ASSUME_NONNULL_END
