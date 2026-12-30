#pragma once
#import <UIKit/UIControl.h>
#import <UIKit/UIButton.h>
#import <UIKit/UISystemServices.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSUInteger, UIPasteControlDisplayMode) { UIPasteControlDisplayModeIconAndLabel, UIPasteControlDisplayModeIconOnly, UIPasteControlDisplayModeLabelOnly };
@interface UIPasteControlConfiguration : NSObject
@property(nonatomic) UIPasteControlDisplayMode displayMode;
@property(nonatomic) UIButtonConfigurationCornerStyle cornerStyle;
@property(nonatomic) CGFloat cornerRadius;
@property(nullable, nonatomic, strong) UIColor *baseForegroundColor, *baseBackgroundColor;
@end
/// A Paste button. It is off while the pasteboard is empty, and hands the target a paste.
@interface UIPasteControl : UIControl
- (instancetype)initWithFrame:(CGRect)frame;
- (instancetype)initWithConfiguration:(UIPasteControlConfiguration *)configuration;
@property(nonatomic, readonly) UIPasteControlConfiguration *configuration;
/// Gets paste(_:). It is not asked for paste(itemProviders:).
@property(nullable, nonatomic, weak) UIResponder *target;
@end
NS_ASSUME_NONNULL_END
