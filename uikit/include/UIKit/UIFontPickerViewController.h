#pragma once
#import <UIKit/UIViewController.h>
#import <UIKit/UIFont.h>
NS_ASSUME_NONNULL_BEGIN
@class UIFontPickerViewController;
@interface UIFontPickerViewControllerConfiguration : NSObject <NSCopying>
/// Lists the styles of a family too, in place of the family alone.
@property(nonatomic) BOOL includeFaces;
@property(nonatomic) BOOL displayUsingSystemFont;
/// Shows only fonts with all of these. Zero shows every font.
@property(nonatomic) UIFontDescriptorSymbolicTraits filteredTraits;
@end
@protocol UIFontPickerViewControllerDelegate <NSObject>
@optional
- (void)fontPickerViewControllerDidCancel:(UIFontPickerViewController *)viewController;
- (void)fontPickerViewControllerDidPickFont:(UIFontPickerViewController *)viewController;
@end
/// Lists the fonts that this machine has, which are not the ones of an iPhone.
@interface UIFontPickerViewController : UIViewController
- (instancetype)initWithConfiguration:(UIFontPickerViewControllerConfiguration *)configuration;
@property(nonatomic, readonly, copy) UIFontPickerViewControllerConfiguration *configuration;
@property(nullable, nonatomic, weak) id<UIFontPickerViewControllerDelegate> delegate;
@property(nullable, nonatomic, strong) UIFontDescriptor *selectedFontDescriptor;
@end
NS_ASSUME_NONNULL_END
