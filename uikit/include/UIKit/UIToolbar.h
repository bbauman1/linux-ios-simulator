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
@property(nullable, nonatomic, weak) id<UIToolbarDelegate> delegate;
@end
NS_ASSUME_NONNULL_END
