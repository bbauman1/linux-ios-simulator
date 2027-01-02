// Private. Wheels and calendars as parts of UIDatePicker.
#pragma once
#import <UIKit/UIKit.h>
typedef struct { NSTextAlignment align; CGFloat inset; } SIMPickerStyle;
@interface UIPickerView (SIMPrivate)
- (SIMPickerStyle)simStyleForComponent:(NSInteger)component;
- (CGFloat)simBandInset;
- (UIView *)simViewForRow:(NSInteger)row component:(NSInteger)component old:(UIView *)old;
- (CGFloat)simFaintnessOfRow:(NSInteger)row component:(NSInteger)component;
@end

/// Dates in a calendar, language and time zone.
@interface SIMDates : NSObject
@property(nonatomic) NSCalendar *calendar;
@property(nonatomic) NSLocale *locale;
- (instancetype)initWithCalendar:(NSCalendar *)c locale:(NSLocale *)l timeZone:(NSTimeZone *)z;
- (NSString *)string:(NSDate *)d template:(NSString *)t;
- (NSString *)string:(NSDate *)d dateStyle:(NSDateFormatterStyle)a timeStyle:(NSDateFormatterStyle)b;
- (NSDateComponents *)parts:(NSDate *)d;
- (NSDate *)dateFrom:(NSDateComponents *)c;
/// The first moment of the month.
- (NSDate *)monthOf:(NSDate *)d;
- (NSInteger)daysInMonth:(NSDate *)d;
- (NSDate *)add:(NSInteger)n unit:(NSCalendarUnit)u to:(NSDate *)d;
/// Same time of day in another place in the calendar; negative numbers keep what there is. A day that the month lacks becomes its last.
- (NSDate *)date:(NSDate *)d year:(NSInteger)y month:(NSInteger)m day:(NSInteger)day hour:(NSInteger)h minute:(NSInteger)min;
@property(nonatomic, readonly) BOOL uses12Hours;
@property(nonatomic, readonly) NSArray<NSString *> *months, *weekdays, *halves;
@end

@interface UIPickerView (SIMGlass)
/// The band over the chosen row gets its color for glass.
- (void)simPutOnGlass;
@end

typedef NS_ENUM(int, SIMWheelKind) { SIMWheelsTime, SIMWheelsDate, SIMWheelsDateAndTime, SIMWheelsMonth, SIMWheelsCountDown };
@interface SIMDateWheels : UIPickerView <UIPickerViewDataSource, UIPickerViewDelegate>
- (instancetype)initWithKind:(SIMWheelKind)kind dates:(SIMDates *)dates;
@property(nonatomic) SIMDates *dates;
@property(nonatomic) NSDate *minimum, *maximum;
@property(nonatomic) NSInteger minuteInterval;
- (void)show:(NSDate *)date animated:(BOOL)animated;
@property(nonatomic, copy) void (^changed)(NSDate *date);
@end

/// How high a month in the page is.
extern CGFloat SIMMonthHeight(CGFloat width);
extern CGRect SIMMonthFrame(CGRect bounds);  // in the middle of a wide view
/// A month of days with its header. UICalendarView and UIDatePicker hold one.
@interface SIMMonthView : UIView
- (instancetype)initWithDates:(SIMDates *)dates month:(NSDate *)month;
@property(nonatomic) SIMDates *dates;
@property(nonatomic) NSDate *month, *first, *last;  // first and last: the limits, or nil
@property(nonatomic) CGFloat sideInset, bottomInset;
@property(nonatomic) BOOL decorated;
@property(nonatomic, copy) UIFontDescriptorSystemDesign design;  // nil for the usual one
@property(nonatomic, copy) BOOL (^isSelected)(NSDate *day);
@property(nonatomic, copy) BOOL (^canSelect)(NSDate *day);
@property(nonatomic, copy) void (^tapped)(NSDate *day);
@property(nonatomic, copy) UICalendarViewDecoration * (^decoration)(NSDate *day);
@property(nonatomic, copy) void (^monthChanged)(NSDate *from);
- (void)showMonth:(NSDate *)month animated:(BOOL)animated;
- (void)refresh;
@end
@interface UICalendarViewDecoration ()
- (UIView *)simView;
@end
