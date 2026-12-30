#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
@interface UIImageView : UIView
- (instancetype)initWithImage:(nullable UIImage *)image;
- (instancetype)initWithImage:(nullable UIImage *)image highlightedImage:(nullable UIImage *)highlighted;
@property(nullable, nonatomic, strong) UIImage *image, *highlightedImage;
@property(nullable, nonatomic, strong) UIImageSymbolConfiguration *preferredSymbolConfiguration;
@property(nonatomic, getter=isHighlighted) BOOL highlighted;
/// Kept, but the screen here has the standard range.
@property(nonatomic) UIImageDynamicRange preferredImageDynamicRange;
@property(nonatomic, readonly) UIImageDynamicRange imageDynamicRange;
@property(nullable, nonatomic, copy) NSArray<UIImage *> *animationImages, *highlightedAnimationImages;
/// 0 for 30 pictures a second.
@property(nonatomic) NSTimeInterval animationDuration;
/// 0 for no end.
@property(nonatomic) NSInteger animationRepeatCount;
- (void)startAnimating;
- (void)stopAnimating;
@property(nonatomic, readonly, getter=isAnimating) BOOL animating;
/// For addSymbolEffect and the like, which Swift's side of UIKit declares. The numbers are those of SimSymbolEffect in symbols/:
/// direction, scope, angle, speed, count, delay, plain, cumulative, reverses, hides inactive parts.
- (void)simAddSymbolEffect:(NSInteger)kind numbers:(NSArray<NSNumber *> *)numbers animated:(BOOL)animated completion:(void (^_Nullable)(BOOL finished))completion;
/// Any kind for a negative one.
- (void)simRemoveSymbolEffect:(NSInteger)kind animated:(BOOL)animated completion:(void (^_Nullable)(BOOL finished))completion;
/// Styles are those of SimSymbolReplaceStyle. Keeping what both have in common is `magic`.
- (void)simReplaceSymbolWith:(UIImage *)image style:(NSInteger)style magic:(BOOL)magic speed:(double)speed completion:(void (^_Nullable)(BOOL finished))completion;
@end
NS_ASSUME_NONNULL_END
