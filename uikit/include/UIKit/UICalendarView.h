#pragma once
#import <UIKit/UIView.h>
#import <UIKit/UIImage.h>
NS_ASSUME_NONNULL_BEGIN
@class UICalendarView, UICalendarSelectionSingleDate, UICalendarSelectionMultiDate;

typedef NS_ENUM(NSInteger, UICalendarViewDecorationSize) { UICalendarViewDecorationSizeSmall, UICalendarViewDecorationSizeMedium, UICalendarViewDecorationSizeLarge };
@interface UICalendarViewDecoration : NSObject
- (instancetype)init;
+ (instancetype)decorationWithColor:(nullable UIColor *)color size:(UICalendarViewDecorationSize)size;
+ (instancetype)decorationWithImage:(nullable UIImage *)image;
+ (instancetype)decorationWithImage:(nullable UIImage *)image color:(nullable UIColor *)color size:(UICalendarViewDecorationSize)size;
- (instancetype)initWithImage:(nullable UIImage *)image color:(nullable UIColor *)color size:(UICalendarViewDecorationSize)size;
- (instancetype)initWithCustomViewProvider:(UIView * (^)(void))customViewProvider;
@end

@interface UICalendarSelection : NSObject
- (void)updateSelectableDates;
@end
@protocol UICalendarSelectionSingleDateDelegate <NSObject>
- (void)dateSelection:(UICalendarSelectionSingleDate *)selection didSelectDate:(nullable NSDateComponents *)dateComponents;
@optional
- (BOOL)dateSelection:(UICalendarSelectionSingleDate *)selection canSelectDate:(nullable NSDateComponents *)dateComponents;
@end
@interface UICalendarSelectionSingleDate : UICalendarSelection
- (instancetype)initWithDelegate:(nullable id<UICalendarSelectionSingleDateDelegate>)delegate;
@property(nullable, nonatomic, readonly, weak) id<UICalendarSelectionSingleDateDelegate> delegate;
@property(nullable, nonatomic, copy) NSDateComponents *selectedDate;
- (void)setSelectedDate:(nullable NSDateComponents *)selectedDate animated:(BOOL)animated;
@end
@protocol UICalendarSelectionMultiDateDelegate <NSObject>
- (void)multiDateSelection:(UICalendarSelectionMultiDate *)selection didSelectDate:(NSDateComponents *)dateComponents;
- (void)multiDateSelection:(UICalendarSelectionMultiDate *)selection didDeselectDate:(NSDateComponents *)dateComponents;
@optional
- (BOOL)multiDateSelection:(UICalendarSelectionMultiDate *)selection canSelectDate:(NSDateComponents *)dateComponents;
- (BOOL)multiDateSelection:(UICalendarSelectionMultiDate *)selection canDeselectDate:(NSDateComponents *)dateComponents;
@end
@interface UICalendarSelectionMultiDate : UICalendarSelection
- (instancetype)initWithDelegate:(nullable id<UICalendarSelectionMultiDateDelegate>)delegate;
@property(nullable, nonatomic, readonly, weak) id<UICalendarSelectionMultiDateDelegate> delegate;
@property(nonatomic, copy) NSArray<NSDateComponents *> *selectedDates;
- (void)setSelectedDates:(NSArray<NSDateComponents *> *)selectedDates animated:(BOOL)animated;
@end

@class UICalendarSelectionWeekOfYear;
@protocol UICalendarSelectionWeekOfYearDelegate <NSObject>
- (void)weekOfYearSelection:(UICalendarSelectionWeekOfYear *)selection didSelectWeekOfYear:(nullable NSDateComponents *)weekOfYearComponents;
@optional
- (BOOL)weekOfYearSelection:(UICalendarSelectionWeekOfYear *)selection canSelectWeekOfYear:(nullable NSDateComponents *)weekOfYearComponents;
@end
/// Whole weeks, as yearForWeekOfYear and weekOfYear. Each day of the week gets its own circle.
@interface UICalendarSelectionWeekOfYear : UICalendarSelection
- (instancetype)initWithDelegate:(nullable id<UICalendarSelectionWeekOfYearDelegate>)delegate;
@property(nullable, nonatomic, readonly, weak) id<UICalendarSelectionWeekOfYearDelegate> delegate;
@property(nullable, nonatomic, copy) NSDateComponents *selectedWeekOfYear;
- (void)setSelectedWeekOfYear:(nullable NSDateComponents *)selectedWeekOfYear animated:(BOOL)animated;
@end

@protocol UICalendarViewDelegate <NSObject>
@optional
- (nullable UICalendarViewDecoration *)calendarView:(UICalendarView *)calendarView decorationForDateComponents:(NSDateComponents *)dateComponents;
- (void)calendarView:(UICalendarView *)calendarView didChangeVisibleDateComponentsFrom:(NSDateComponents *)previousDateComponents;
@end
@interface UICalendarView : UIView
@property(nullable, nonatomic, weak) id<UICalendarViewDelegate> delegate;
@property(nullable, nonatomic, strong) UICalendarSelection *selectionBehavior;
@property(nonatomic, strong) NSLocale *locale;
@property(nonatomic, copy) NSCalendar *calendar;
@property(nullable, nonatomic, strong) NSTimeZone *timeZone;
@property(nonatomic, copy) NSDateComponents *visibleDateComponents;
@property(nonatomic) BOOL wantsDateDecorations;
@property(nonatomic) UIFontDescriptorSystemDesign fontDesign;
/// An NSDateInterval.
@property(nonatomic, copy) id availableDateRange;
- (void)setVisibleDateComponents:(NSDateComponents *)dateComponents animated:(BOOL)animated NS_SWIFT_NAME(setVisibleDateComponents(_:animated:));
- (void)reloadDecorationsForDateComponents:(NSArray<NSDateComponents *> *)dates animated:(BOOL)animated;
@end
NS_ASSUME_NONNULL_END
