#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIOrientation.h>
#import <UIKit/UINavigationController.h>
NS_ASSUME_NONNULL_BEGIN
@protocol UIToolbarDelegate <NSObject>
@end
@interface UIToolbar : UIView
@property(nonatomic) UIBarStyle barStyle;
@property(nullable, nonatomic, copy) NSArray<UIBarButtonItem *> *items;
- (void)setItems:(nullable NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated;
@property(nonatomic, getter=isTranslucent) BOOL translucent;
@property(nullable, nonatomic, strong) UIColor *barTintColor;
/// One picture for all positions and metrics. An empty one shows nothing.
- (void)setBackgroundImage:(nullable UIImage *)backgroundImage forToolbarPosition:(UIBarPosition)topOrBottom barMetrics:(UIBarMetrics)barMetrics;
- (nullable UIImage *)backgroundImageForToolbarPosition:(UIBarPosition)topOrBottom barMetrics:(UIBarMetrics)barMetrics;
- (void)setShadowImage:(nullable UIImage *)shadowImage forToolbarPosition:(UIBarPosition)topOrBottom;
- (nullable UIImage *)shadowImageForToolbarPosition:(UIBarPosition)topOrBottom;
@property(nullable, nonatomic, weak) id<UIToolbarDelegate> delegate;
@end
NS_ASSUME_NONNULL_END
