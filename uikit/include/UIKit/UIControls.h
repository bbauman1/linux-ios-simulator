#pragma once
// UISwitch, UISlider, UIStepper, UISegmentedControl, UIProgressView, UIActivityIndicatorView
#import <UIKit/UIControl.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
@interface UISwitch : UIControl
@property(nonatomic, getter=isOn) BOOL on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@property(nullable, nonatomic, strong) UIColor *onTintColor, *thumbTintColor;
@property(nullable, nonatomic, copy) NSString *title;
@end
@interface UISlider : UIControl
@property(nonatomic) float value, minimumValue, maximumValue;
- (void)setValue:(float)value animated:(BOOL)animated;
@property(nonatomic, getter=isContinuous) BOOL continuous;
@property(nullable, nonatomic, strong) UIColor *minimumTrackTintColor, *maximumTrackTintColor, *thumbTintColor;
@property(nullable, nonatomic, strong) UIImage *minimumValueImage, *maximumValueImage;
@end
@interface UIStepper : UIControl
@property(nonatomic) double value, minimumValue, maximumValue, stepValue;
@property(nonatomic, getter=isContinuous) BOOL continuous;
@property(nonatomic) BOOL autorepeat, wraps;
@end
enum { UISegmentedControlNoSegment = -1 };
@interface UISegmentedControl : UIControl
- (instancetype)initWithItems:(nullable NSArray *)items;
- (instancetype)initWithFrame:(CGRect)frame actions:(NSArray<UIAction *> *)actions;
@property(nonatomic) NSInteger selectedSegmentIndex;
@property(nonatomic, readonly) NSUInteger numberOfSegments;
@property(nonatomic, getter=isMomentary) BOOL momentary;
@property(nonatomic) BOOL apportionsSegmentWidthsByContent;
@property(nullable, nonatomic, strong) UIColor *selectedSegmentTintColor;
- (void)insertSegmentWithTitle:(nullable NSString *)title atIndex:(NSUInteger)segment animated:(BOOL)animated;
- (void)insertSegmentWithImage:(nullable UIImage *)image atIndex:(NSUInteger)segment animated:(BOOL)animated;
- (void)removeSegmentAtIndex:(NSUInteger)segment animated:(BOOL)animated;
- (void)removeAllSegments;
- (void)setTitle:(nullable NSString *)title forSegmentAtIndex:(NSUInteger)segment;
- (nullable NSString *)titleForSegmentAtIndex:(NSUInteger)segment;
- (void)setEnabled:(BOOL)enabled forSegmentAtIndex:(NSUInteger)segment;
- (BOOL)isEnabledForSegmentAtIndex:(NSUInteger)segment;
@end
typedef NS_ENUM(NSInteger, UIProgressViewStyle) { UIProgressViewStyleDefault, UIProgressViewStyleBar };
@interface UIProgressView : UIView
- (instancetype)initWithProgressViewStyle:(UIProgressViewStyle)style;
@property(nonatomic) float progress;
- (void)setProgress:(float)progress animated:(BOOL)animated;
@property(nonatomic) UIProgressViewStyle progressViewStyle;
@property(nullable, nonatomic, strong) UIColor *progressTintColor, *trackTintColor;
@end
typedef NS_ENUM(NSInteger, UIActivityIndicatorViewStyle) { UIActivityIndicatorViewStyleMedium = 100, UIActivityIndicatorViewStyleLarge = 101 };
/// Draws the spokes; they do not turn yet.
@interface UIActivityIndicatorView : UIView
- (instancetype)initWithActivityIndicatorStyle:(UIActivityIndicatorViewStyle)style;
@property(nonatomic) UIActivityIndicatorViewStyle activityIndicatorViewStyle;
@property(nonatomic) BOOL hidesWhenStopped;
@property(null_resettable, nonatomic, strong) UIColor *color;
@property(nonatomic, readonly, getter=isAnimating) BOOL animating;
- (void)startAnimating;
- (void)stopAnimating;
@end

typedef NS_ENUM(NSInteger, UIDatePickerMode) { UIDatePickerModeTime, UIDatePickerModeDate, UIDatePickerModeDateAndTime, UIDatePickerModeCountDownTimer };
typedef NS_ENUM(NSInteger, UIDatePickerStyle) { UIDatePickerStyleAutomatic, UIDatePickerStyleWheels, UIDatePickerStyleCompact, UIDatePickerStyleInline };
/// Every style is shown as the compact one, and tapping it does not open the calendar yet.
@interface UIDatePicker : UIControl
@property(nonatomic) UIDatePickerMode datePickerMode;
@property(nonatomic) UIDatePickerStyle preferredDatePickerStyle;
@property(nonatomic, readonly) UIDatePickerStyle datePickerStyle;
@property(nullable, nonatomic, strong) NSLocale *locale;
@property(null_resettable, nonatomic, copy) NSCalendar *calendar;
@property(nullable, nonatomic, strong) NSTimeZone *timeZone;
@property(nonatomic, strong) NSDate *date;
@property(nullable, nonatomic, strong) NSDate *minimumDate, *maximumDate;
@property(nonatomic) NSInteger minuteInterval;
- (void)setDate:(NSDate *)date animated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
