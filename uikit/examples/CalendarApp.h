// test-apps/10-calendar-uikit in Objective-C. `page` is what -page gives there.
#pragma once
#import <UIKit/UIKit.h>

@interface CalendarPage : UIViewController <UICalendarSelectionMultiDateDelegate, UICalendarViewDelegate>
- (instancetype)initWithPage:(NSString *)page;
@property(nonatomic, readonly) UIDatePicker *picker;
@property(nonatomic, readonly) UILabel *status;
@end
static NSDateComponents *DayIn2025(NSInteger month, NSInteger day) {
  NSDateComponents *c = [NSDateComponents new];
  c.calendar = NSCalendar.currentCalendar;
  c.year = 2025; c.month = month; c.day = day; c.hour = 14; c.minute = 30;
  return c;
}
@implementation CalendarPage { NSString *_page; }
- (instancetype)initWithPage:(NSString *)p { if ((self = [super initWithNibName:nil bundle:nil])) _page = p; return self; }
static NSDate *DateIn2025(NSInteger month, NSInteger day) { return [NSCalendar.currentCalendar dateFromComponents:DayIn2025(month, day)]; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.systemBackgroundColor;
  _status = [UILabel new];
  _status.accessibilityIdentifier = @"status";
  _status.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:_status];
  [NSLayoutConstraint activateConstraints:@[
    [_status.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:80],
    [_status.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
  ]];
  if ([_page isEqual:@"multiple"]) [self addCalendar];
  else if ([_page isEqual:@"compact"]) [self addPicker:UIDatePickerStyleCompact mode:UIDatePickerModeDateAndTime];
  else if ([_page isEqual:@"wheels"]) [self addPicker:UIDatePickerStyleWheels mode:UIDatePickerModeDateAndTime];
  else [self addPicker:UIDatePickerStyleInline mode:UIDatePickerModeDate];
}
- (void)addPicker:(UIDatePickerStyle)style mode:(UIDatePickerMode)mode {
  _picker = [UIDatePicker new];
  _picker.datePickerMode = mode;
  _picker.preferredDatePickerStyle = style;
  _picker.minimumDate = DateIn2025(3, 5);
  _picker.maximumDate = DateIn2025(6, 20);
  _picker.date = DateIn2025(3, 18);
  _picker.accessibilityIdentifier = @"picker";
  __weak CalendarPage *weak = self;
  [_picker addAction:[UIAction actionWithHandler:^(UIAction *a) { [weak showPickedDate]; }] forControlEvents:UIControlEventValueChanged];
  [self place:_picker fills:style != UIDatePickerStyleCompact];
  [self showPickedDate];
}
- (void)showPickedDate {
  NSDateFormatter *f = [NSDateFormatter new];
  f.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US"];
  f.dateFormat = _picker.datePickerMode == UIDatePickerModeDate ? @"MMM d, y" : @"MMM d, y 'at' h:mm\u202fa";
  _status.text = [f stringFromDate:_picker.date];
}
- (void)addCalendar {
  UICalendarView *c = [UICalendarView new];
  c.calendar = NSCalendar.currentCalendar;
  c.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US"];
  c.availableDateRange = [[NSDateInterval alloc] initWithStartDate:DateIn2025(3, 5) endDate:DateIn2025(6, 20)];
  c.visibleDateComponents = DayIn2025(3, 1);
  c.delegate = self;
  c.accessibilityIdentifier = @"picker";
  UICalendarSelectionMultiDate *s = [[UICalendarSelectionMultiDate alloc] initWithDelegate:self];
  s.selectedDates = @[ DayIn2025(3, 11), DayIn2025(3, 12), DayIn2025(3, 20) ];
  c.selectionBehavior = s;
  [self place:c fills:YES];
  _status.text = @"3 dates";
}
- (void)place:(UIView *)v fills:(BOOL)fills {
  v.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:v];
  [NSLayoutConstraint activateConstraints:@[
    [v.topAnchor constraintEqualToAnchor:_status.bottomAnchor constant:24],
    [v.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
  ]];
  if (fills) [v.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16].active = YES;
}
- (void)count:(UICalendarSelectionMultiDate *)s { _status.text = [NSString stringWithFormat:@"%d dates", (int)s.selectedDates.count]; }
- (void)multiDateSelection:(UICalendarSelectionMultiDate *)s didSelectDate:(NSDateComponents *)d { [self count:s]; }
- (void)multiDateSelection:(UICalendarSelectionMultiDate *)s didDeselectDate:(NSDateComponents *)d { [self count:s]; }
- (UICalendarViewDecoration *)calendarView:(UICalendarView *)v decorationForDateComponents:(NSDateComponents *)d {
  return d.month == 3 && d.day == 26 ? [UICalendarViewDecoration decorationWithColor:UIColor.systemRedColor size:UICalendarViewDecorationSizeLarge] : nil;
}
@end
