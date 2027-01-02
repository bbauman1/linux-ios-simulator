#pragma once
// UISwitch, UISlider, UIStepper, UISegmentedControl, UIProgressView, UIActivityIndicatorView
#import <UIKit/UIControl.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UISwitchStyle) { UISwitchStyleAutomatic, UISwitchStyleCheckbox, UISwitchStyleSliding };
@interface UISwitch : UIControl
/// A switch always slides on a phone.
@property(nonatomic, readonly) UISwitchStyle style;
@property(nonatomic) UISwitchStyle preferredStyle;
@property(nonatomic, getter=isOn) BOOL on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@property(nullable, nonatomic, strong) UIColor *onTintColor, *thumbTintColor;
@property(nullable, nonatomic, copy) NSString *title;
/// Kept, but never shown, as on iOS 7 and later.
@property(nullable, nonatomic, strong) UIImage *onImage, *offImage;
@end
/// A mark on a slider's track. Its position is from 0 to 1.
@interface UISliderTick : NSObject <NSCopying>
+ (instancetype)tickWithPosition:(float)position title:(nullable NSString *)title image:(nullable UIImage *)image;
@property(nonatomic, readonly) float position;
@property(nullable, nonatomic, copy) NSString *title;
@property(nullable, nonatomic, strong) UIImage *image;
@end
/// Marks on a slider's track, where its color starts, and which values can be reached.
@interface UISliderTrackConfiguration : NSObject <NSCopying>
+ (instancetype)configurationWithTicks:(NSArray<UISliderTick *> *)ticks;
+ (instancetype)configurationWithNumberOfTicks:(NSInteger)ticks;
@property(nonatomic) BOOL allowsTickValuesOnly;
@property(nonatomic) float neutralValue, minimumEnabledValue, maximumEnabledValue;
@property(nonatomic, readonly, copy) NSArray<UISliderTick *> *ticks;
@end
typedef NS_ENUM(NSInteger, UISliderStyle) { UISliderStyleDefault, UISliderStyleThumbless };
@interface UISlider : UIControl
@property(nullable, nonatomic, copy) UISliderTrackConfiguration *trackConfiguration;
@property(nonatomic) UISliderStyle sliderStyle;
/// As for buttons: the Mac style is only for apps on a Mac.
@property(nonatomic) UIBehavioralStyle preferredBehavioralStyle;
@property(nonatomic, readonly) UIBehavioralStyle behavioralStyle;
@property(nonatomic) float value, minimumValue, maximumValue;
- (void)setValue:(float)value animated:(BOOL)animated;
@property(nonatomic, getter=isContinuous) BOOL continuous;
@property(nullable, nonatomic, strong) UIColor *minimumTrackTintColor, *maximumTrackTintColor, *thumbTintColor;
@property(nullable, nonatomic, strong) UIImage *minimumValueImage, *maximumValueImage;
- (void)setThumbImage:(nullable UIImage *)image forState:(UIControlState)state;
- (void)setMinimumTrackImage:(nullable UIImage *)image forState:(UIControlState)state;
- (void)setMaximumTrackImage:(nullable UIImage *)image forState:(UIControlState)state;
- (nullable UIImage *)thumbImageForState:(UIControlState)state;
- (nullable UIImage *)minimumTrackImageForState:(UIControlState)state;
- (nullable UIImage *)maximumTrackImageForState:(UIControlState)state;
@property(nullable, nonatomic, readonly) UIImage *currentThumbImage, *currentMinimumTrackImage, *currentMaximumTrackImage;
/// For subclasses to override.
- (CGRect)minimumValueImageRectForBounds:(CGRect)bounds;
- (CGRect)maximumValueImageRectForBounds:(CGRect)bounds;
- (CGRect)trackRectForBounds:(CGRect)bounds;
- (CGRect)thumbRectForBounds:(CGRect)bounds trackRect:(CGRect)rect value:(float)value;
@end
@interface UIStepper : UIControl
@property(nonatomic) double value, minimumValue, maximumValue, stepValue;
@property(nonatomic, getter=isContinuous) BOOL continuous;
@property(nonatomic) BOOL autorepeat, wraps;
/// The pictures of the two sides.
- (void)setIncrementImage:(nullable UIImage *)image forState:(UIControlState)state;
- (nullable UIImage *)incrementImageForState:(UIControlState)state;
- (void)setDecrementImage:(nullable UIImage *)image forState:(UIControlState)state;
- (nullable UIImage *)decrementImageForState:(UIControlState)state;
/// Stretched behind both sides, in place of the gray.
- (void)setBackgroundImage:(nullable UIImage *)image forState:(UIControlState)state;
- (nullable UIImage *)backgroundImageForState:(UIControlState)state;
/// In place of the line between the sides. Only the one for the normal states of both is shown.
- (void)setDividerImage:(nullable UIImage *)image forLeftSegmentState:(UIControlState)leftState rightSegmentState:(UIControlState)rightState;
- (nullable UIImage *)dividerImageForLeftSegmentState:(UIControlState)leftState rightSegmentState:(UIControlState)rightState;
@end
enum { UISegmentedControlNoSegment = -1 };
typedef NS_ENUM(NSInteger, UISegmentedControlSegment) { UISegmentedControlSegmentAny, UISegmentedControlSegmentLeft, UISegmentedControlSegmentCenter, UISegmentedControlSegmentRight, UISegmentedControlSegmentAlone };
@interface UISegmentedControl : UIControl
- (instancetype)initWithItems:(nullable NSArray *)items;
/// Moves what a segment shows.
- (void)setContentOffset:(CGSize)offset forSegmentAtIndex:(NSUInteger)segment;
- (CGSize)contentOffsetForSegmentAtIndex:(NSUInteger)segment;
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
- (void)setImage:(nullable UIImage *)image forSegmentAtIndex:(NSUInteger)segment;
- (nullable UIImage *)imageForSegmentAtIndex:(NSUInteger)segment;
/// 0, as at first, shares the room that is left.
- (void)setWidth:(CGFloat)width forSegmentAtIndex:(NSUInteger)segment;
- (CGFloat)widthForSegmentAtIndex:(NSUInteger)segment;
- (void)insertSegmentWithAction:(UIAction *)action atIndex:(NSUInteger)segment animated:(BOOL)animated;
- (void)setAction:(UIAction *)action forSegmentAtIndex:(NSUInteger)segment;
- (nullable UIAction *)actionForSegmentAtIndex:(NSUInteger)segment;
- (NSInteger)segmentIndexForActionIdentifier:(NSString *)actionIdentifier;
/// The font and the foreground colour are used.
- (void)setTitleTextAttributes:(nullable NSDictionary<NSAttributedStringKey, id> *)attributes forState:(UIControlState)state;
- (nullable NSDictionary<NSAttributedStringKey, id> *)titleTextAttributesForState:(UIControlState)state;
/// Behind the whole control for the normal state, and behind the chosen segment for the selected one.
- (void)setBackgroundImage:(nullable UIImage *)image forState:(UIControlState)state barMetrics:(UIBarMetrics)metrics;
- (nullable UIImage *)backgroundImageForState:(UIControlState)state barMetrics:(UIBarMetrics)metrics;
/// Kept, but the lines between segments stay as they are, unless the image is empty.
/// Moves what is in the segments of this kind.
- (void)setContentPositionAdjustment:(UIOffset)adjustment forSegmentType:(UISegmentedControlSegment)leftCenterRightOrAlone barMetrics:(UIBarMetrics)barMetrics;
- (UIOffset)contentPositionAdjustmentForSegmentType:(UISegmentedControlSegment)leftCenterRightOrAlone barMetrics:(UIBarMetrics)barMetrics;
- (nullable UIImage *)dividerImageForLeftSegmentState:(UIControlState)leftState rightSegmentState:(UIControlState)rightState barMetrics:(UIBarMetrics)barMetrics;
- (void)setDividerImage:(nullable UIImage *)image forLeftSegmentState:(UIControlState)left rightSegmentState:(UIControlState)right barMetrics:(UIBarMetrics)metrics;
@end
typedef NS_ENUM(NSInteger, UIProgressViewStyle) { UIProgressViewStyleDefault, UIProgressViewStyleBar };
@interface UIProgressView : UIView
- (instancetype)initWithProgressViewStyle:(UIProgressViewStyle)style;
@property(nonatomic) float progress;
- (void)setProgress:(float)progress animated:(BOOL)animated;
@property(nonatomic) UIProgressViewStyle progressViewStyle;
@property(nullable, nonatomic, strong) UIColor *progressTintColor, *trackTintColor;
/// The bar follows it.
@property(nullable, nonatomic, strong) NSProgress *observedProgress;
/// Drawn in place of the colors, as wide as the part they stand for.
@property(nullable, nonatomic, strong) UIImage *progressImage, *trackImage;
@end
typedef NS_ENUM(NSInteger, UIActivityIndicatorViewStyle) { UIActivityIndicatorViewStyleMedium = 100, UIActivityIndicatorViewStyleLarge = 101,
  UIActivityIndicatorViewStyleWhiteLarge = 0, UIActivityIndicatorViewStyleWhite, UIActivityIndicatorViewStyleGray };  // the older ones
@interface UIActivityIndicatorView : UIView
- (instancetype)initWithActivityIndicatorStyle:(UIActivityIndicatorViewStyle)style;
- (instancetype)initWithCoder:(NSCoder *)coder;  // never nil, unlike other views
@property(nonatomic) UIActivityIndicatorViewStyle activityIndicatorViewStyle NS_SWIFT_NAME(style);
@property(nonatomic) BOOL hidesWhenStopped;
@property(null_resettable, nonatomic, strong) UIColor *color;
@property(nonatomic, readonly, getter=isAnimating) BOOL animating;
- (void)startAnimating;
- (void)stopAnimating;
@end

typedef NS_ENUM(NSInteger, UIDatePickerMode) { UIDatePickerModeTime, UIDatePickerModeDate, UIDatePickerModeDateAndTime, UIDatePickerModeCountDownTimer, UIDatePickerModeYearAndMonth };
typedef NS_ENUM(NSInteger, UIDatePickerStyle) { UIDatePickerStyleAutomatic, UIDatePickerStyleWheels, UIDatePickerStyleCompact, UIDatePickerStyleInline };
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
/// Whether dates between two steps are rounded to one. The wheels here only stop at steps either way.
@property(nonatomic) BOOL roundsToMinuteInterval;
@property(nonatomic) NSTimeInterval countDownDuration;
- (void)setDate:(NSDate *)date animated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
