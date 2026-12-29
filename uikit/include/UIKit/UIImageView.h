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
@end
NS_ASSUME_NONNULL_END
