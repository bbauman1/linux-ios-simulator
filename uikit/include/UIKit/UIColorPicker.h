#pragma once
#import <UIKit/UIControl.h>
#import <UIKit/UIViewController.h>
NS_ASSUME_NONNULL_BEGIN
@class UIColorPickerViewController;
@protocol UIColorPickerViewControllerDelegate <NSObject>
@optional
- (void)colorPickerViewController:(UIColorPickerViewController *)viewController didSelectColor:(UIColor *)color continuously:(BOOL)continuously;
- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController;
@end
/// A grid of colors and, unless turned off, a slider for the opacity. Apple's spectrum, sliders and saved colors are missing.
@interface UIColorPickerViewController : UIViewController
@property(nullable, nonatomic, weak) id<UIColorPickerViewControllerDelegate> delegate;
@property(nonatomic, strong) UIColor *selectedColor;
@property(nonatomic) BOOL supportsAlpha;
@end
/// A round button in a color, which opens the color picker. Sends UIControlEventValueChanged.
@interface UIColorWell : UIControl
@property(nullable, nonatomic, copy) NSString *title;
@property(nonatomic) BOOL supportsAlpha;
@property(nullable, nonatomic, strong) UIColor *selectedColor;
@end
NS_ASSUME_NONNULL_END
