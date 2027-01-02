#pragma once
// Menus that open when a view is held: UIInteraction, UIContextMenuInteraction and their previews.
#import <UIKit/UIMenu.h>
#import <UIKit/UIView.h>
NS_ASSUME_NONNULL_BEGIN
@class UIBezierPath, UIViewController, UIContextMenuInteraction, UIContextMenuConfiguration;
@interface UIPreviewParameters : NSObject <NSCopying>
- (instancetype)init;
- (instancetype)initWithTextLineRects:(NSArray<NSValue *> *)textLineRects;
@property(nullable, nonatomic, copy) UIBezierPath *visiblePath, *shadowPath;
@property(null_resettable, nonatomic, copy) UIColor *backgroundColor;
@end
@interface UIPreviewTarget : NSObject <NSCopying>
- (instancetype)initWithContainer:(UIView *)container center:(CGPoint)center;
- (instancetype)initWithContainer:(UIView *)container center:(CGPoint)center transform:(CGAffineTransform)transform;
@property(nonatomic, readonly) CGAffineTransform transform;
@property(nonatomic, readonly) UIView *container;
@property(nonatomic, readonly) CGPoint center;
@end
@interface UITargetedPreview : NSObject <NSCopying>
- (instancetype)initWithView:(UIView *)view parameters:(UIPreviewParameters *)parameters target:(UIPreviewTarget *)target;
/// The view must be in a window.
- (instancetype)initWithView:(UIView *)view parameters:(UIPreviewParameters *)parameters;
- (instancetype)initWithView:(UIView *)view;
- (UITargetedPreview *)retargetedPreviewWithTarget:(UIPreviewTarget *)newTarget;
@property(nonatomic, readonly) UIView *view;
@property(nonatomic, readonly) UIPreviewTarget *target;
@property(nonatomic, readonly, copy) UIPreviewParameters *parameters;
@property(nonatomic, readonly) CGSize size;
@end

typedef UIViewController *_Nullable (^UIContextMenuContentPreviewProvider)(void);
typedef UIMenu *_Nullable (^UIContextMenuActionProvider)(NSArray<UIMenuElement *> *suggestedActions);
@interface UIContextMenuConfiguration : NSObject
+ (instancetype)configurationWithIdentifier:(nullable id<NSCopying>)identifier previewProvider:(nullable UIContextMenuContentPreviewProvider)previewProvider actionProvider:(nullable UIContextMenuActionProvider)actionProvider;
@property(nonatomic, readonly) id<NSCopying> identifier;
/// With priority, a menu that opens above its view has its first item closest to it.
@property(nonatomic) UIContextMenuConfigurationElementOrder preferredMenuElementOrder;
@end

typedef NS_ENUM(NSInteger, UIContextMenuInteractionCommitStyle) { UIContextMenuInteractionCommitStyleDismiss, UIContextMenuInteractionCommitStylePop };
typedef NS_ENUM(NSInteger, UIContextMenuInteractionAppearance) { UIContextMenuInteractionAppearanceUnknown, UIContextMenuInteractionAppearanceRich, UIContextMenuInteractionAppearanceCompact };
@protocol UIContextMenuInteractionAnimating <NSObject>
@property(nullable, nonatomic, readonly) UIViewController *previewViewController;
- (void)addAnimations:(void (^)(void))animations;
- (void)addCompletion:(void (^)(void))completion;
@end
@protocol UIContextMenuInteractionCommitAnimating <UIContextMenuInteractionAnimating>
@property(nonatomic) UIContextMenuInteractionCommitStyle preferredCommitStyle;
@end
@protocol UIContextMenuInteractionDelegate <NSObject>
- (nullable UIContextMenuConfiguration *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configurationForMenuAtLocation:(CGPoint)location;
@optional
- (nullable UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configuration:(UIContextMenuConfiguration *)configuration highlightPreviewForItemWithIdentifier:(id<NSCopying>)identifier;
/// Never asked: the menu closes to where it came from.
- (nullable UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction configuration:(UIContextMenuConfiguration *)configuration dismissalPreviewForItemWithIdentifier:(id<NSCopying>)identifier;
- (nullable UITargetedPreview *)contextMenuInteraction:(UIContextMenuInteraction *)interaction previewForHighlightingMenuWithConfiguration:(UIContextMenuConfiguration *)configuration NS_SWIFT_NAME(contextMenuInteraction(_:previewForHighlightingMenuWithConfiguration:));
- (void)contextMenuInteraction:(UIContextMenuInteraction *)interaction willPerformPreviewActionForMenuWithConfiguration:(UIContextMenuConfiguration *)configuration animator:(id<UIContextMenuInteractionCommitAnimating>)animator;
- (void)contextMenuInteraction:(UIContextMenuInteraction *)interaction willDisplayMenuForConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator;
- (void)contextMenuInteraction:(UIContextMenuInteraction *)interaction willEndForConfiguration:(UIContextMenuConfiguration *)configuration animator:(nullable id<UIContextMenuInteractionAnimating>)animator;
@end
@interface UIContextMenuInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(id<UIContextMenuInteractionDelegate>)delegate;
@property(nullable, nonatomic, readonly, weak) id<UIContextMenuInteractionDelegate> delegate;
@property(nonatomic, readonly) UIContextMenuInteractionAppearance menuAppearance;
- (CGPoint)locationInView:(nullable UIView *)view;
- (void)updateVisibleMenuWithBlock:(UIMenu * (NS_NOESCAPE ^)(UIMenu *visibleMenu))block;
- (void)dismissMenu;
@end
NS_ASSUME_NONNULL_END
