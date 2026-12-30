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
@end
NS_ASSUME_NONNULL_END
