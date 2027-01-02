// UIDatePicker: a field that opens a calendar or wheels, a calendar in place, or wheels in place. Sizes are measured on iOS 18.0.
#import "UIKitPrivate.h"
#import "UIPickerPrivate.h"

static BOOL Now(void) { return SIMSystemVersion() >= 26; }

#pragma mark Wheels

@implementation SIMDateWheels { SIMWheelKind _kind; NSDate *_date, *_middle; NSMutableArray<NSNumber *> *_what; BOOL _twelve; NSArray *_months, *_halves; }
enum { WDate, WMonth, WDay, WYear, WHour, WMinute, WHalf };
- (instancetype)initWithKind:(SIMWheelKind)k dates:(SIMDates *)d {
  if ((self = [super initWithFrame:CGRectMake(0, 0, 320, 216)])) {
    _kind = k; _minuteInterval = 1; _date = NSDate.date;
    self.dates = d;
    self.dataSource = self; self.delegate = self;
  }
  return self;
}
- (void)setDates:(SIMDates *)d {
  _dates = d;
  _months = d.months; _halves = d.halves; _twelve = d.uses12Hours;
  _middle = [d date:NSDate.date year:-1 month:-1 day:-1 hour:12 minute:0];
  _what = [NSMutableArray new];
  if (_kind == SIMWheelsDateAndTime) [_what addObject:@(WDate)];
  if (_kind == SIMWheelsDate || _kind == SIMWheelsMonth) {
    // In the order in which the language writes them.
    NSString *f = [NSDateFormatter dateFormatFromTemplate:@"yMMMMd" options:0 locale:d.locale] ?: @"MMMM d, y";
    for (NSUInteger i = 0; i < f.length; i++) {
      unichar c = [f characterAtIndex:i];
      NSNumber *w = c == 'M' || c == 'L' ? @(WMonth) : c == 'd' ? @(WDay) : c == 'y' ? @(WYear) : nil;
      if (w && ![_what containsObject:w] && !(_kind == SIMWheelsMonth && w.intValue == WDay)) [_what addObject:w];
    }
  }
  if (_kind == SIMWheelsTime || _kind == SIMWheelsDateAndTime || _kind == SIMWheelsCountDown) {
    [_what addObject:@(WHour)]; [_what addObject:@(WMinute)];
    if (_kind == SIMWheelsCountDown) _twelve = NO;
    if (_twelve) [_what addObject:@(WHalf)];
  }
  [self reloadAllComponents];
}
- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)p { return _what.count; }
- (NSInteger)pickerView:(UIPickerView *)p numberOfRowsInComponent:(NSInteger)c { int w = _what[c].intValue; return w == WHalf ? 2 : 10000; }
static NSInteger Base(NSInteger n) { return 5000 - 5000 % n; }  // looping columns start in the middle
- (NSInteger)hours { return _twelve ? 12 : 24; }
- (NSInteger)rowFor:(int)w {
  NSDateComponents *p = [_dates parts:_date];
  switch (w) {
    case WDate: return 5000 + (NSInteger)round([[_dates date:_date year:-1 month:-1 day:-1 hour:12 minute:0] timeIntervalSinceDate:_middle] / 86400);
    case WMonth: return Base(_months.count) + p.month - 1;
    case WDay: return Base(31) + p.day - 1;
    case WYear: return p.year - 1;
    case WHour: return Base(self.hours) + (_twelve ? (p.hour + 11) % 12 : p.hour);
    case WMinute: return Base(60 / _minuteInterval) + p.minute / _minuteInterval;
    default: return p.hour >= 12;
  }
}
- (void)show:(NSDate *)d animated:(BOOL)a {
  _date = d;
  for (NSUInteger i = 0; i < _what.count; i++) {
    NSInteger to = [self rowFor:_what[i].intValue], now = [self selectedRowInComponent:i];
    NSInteger loop = _what[i].intValue == WMonth ? (NSInteger)_months.count : _what[i].intValue == WDay ? 31 : _what[i].intValue == WHour ? self.hours : _what[i].intValue == WMinute ? 60 / _minuteInterval : 0;
    if (loop && a && now > 1000 && now < 9000) {  // the short way round
      NSInteger by = ((to - now) % loop + loop) % loop;
      to = now + (by > loop / 2 ? by - loop : by);
    }
    if (to != now) [self selectRow:to inComponent:i animated:a];
  }
}
- (CGFloat)pickerView:(UIPickerView *)p widthForComponent:(NSInteger)c {
  BOOL alone = _kind == SIMWheelsTime || _kind == SIMWheelsCountDown;
  switch (_what[c].intValue) { case WDate: return 135; case WMonth: return 133; case WDay: return 45; case WYear: return 75; case WHour: return alone ? 55 : 45; case WMinute: return 50; default: return alone ? 65 : 51; }
}
- (SIMPickerStyle)simStyleForComponent:(NSInteger)c {
  switch (_what[c].intValue) {
    case WDate: return (SIMPickerStyle){NSTextAlignmentRight, 10.5};
    case WMonth: return (SIMPickerStyle){NSTextAlignmentLeft, 0};
    case WDay: return (SIMPickerStyle){NSTextAlignmentRight, 0};
    case WHour: return (SIMPickerStyle){NSTextAlignmentRight, _kind == SIMWheelsTime || _kind == SIMWheelsCountDown ? 26 : 16};
    default: return (SIMPickerStyle){NSTextAlignmentCenter, 0};
  }
}
- (NSDate *)dayAt:(NSInteger)row { return [_dates add:row - 5000 unit:NSCalendarUnitDay to:_middle]; }
- (NSString *)pickerView:(UIPickerView *)p titleForRow:(NSInteger)r forComponent:(NSInteger)c {
  switch (_what[c].intValue) {
    case WDate: return [[_dates string:[self dayAt:r] template:@"EEEMMMd"] stringByReplacingOccurrencesOfString:@"," withString:@""];
    case WMonth: return _months[r % _months.count];
    case WDay: return [NSString stringWithFormat:@"%d", (int)(r % 31 + 1)];
    case WYear: return [NSString stringWithFormat:@"%d", (int)r + 1];
    case WHour: return _twelve ? [NSString stringWithFormat:@"%d", (int)(r % 12 + 1)] : [NSString stringWithFormat:_kind == SIMWheelsCountDown ? @"%d" : @"%02d", (int)(r % 24)];
    case WMinute: return [NSString stringWithFormat:_kind == SIMWheelsCountDown ? @"%d" : @"%02d", (int)(r % (60 / _minuteInterval) * _minuteInterval)];
    default: return _halves[r];
  }
}
// Hours and minutes have digits of one width, days don't.
- (UIView *)simViewForRow:(NSInteger)r component:(NSInteger)c old:(UIView *)old {
  UILabel *l = (UILabel *)[super simViewForRow:r component:c old:old];
  if (_what[c].intValue == WHour || _what[c].intValue == WMinute) l.font = [UIFont monospacedDigitSystemFontOfSize:23.5 weight:UIFontWeightRegular];
  return l;
}
// Rows outside the limits are fainter.
- (CGFloat)simFaintnessOfRow:(NSInteger)r component:(NSInteger)c {
  int w = _what[c].intValue;
  if ((!_minimum && !_maximum) || (w != WDate && w != WMonth && w != WYear && w != WDay)) return 0.36;
  NSDate *from, *to;
  if (w == WDate) { from = [_dates date:[self dayAt:r] year:-1 month:-1 day:-1 hour:0 minute:0]; to = [_dates add:1 unit:NSCalendarUnitDay to:from]; }
  else {
    from = [_dates date:_date year:w == WYear ? r + 1 : -1 month:w == WMonth ? (NSInteger)(r % _months.count) + 1 : -1 day:w == WDay ? r % 31 + 1 : -1 hour:0 minute:0];
    if (w == WDay) to = [_dates add:1 unit:NSCalendarUnitDay to:from];
    else { from = [_dates monthOf:from]; to = [_dates add:1 unit:NSCalendarUnitMonth to:from]; }
  }
  BOOL in = !(_maximum && [from compare:_maximum] == NSOrderedDescending) && !(_minimum && [to compare:_minimum] != NSOrderedDescending);
  return in ? 0.36 : 0.12;
}
- (void)pickerView:(UIPickerView *)p didSelectRow:(NSInteger)r inComponent:(NSInteger)c {
  NSDateComponents *now = [_dates parts:_date];
  NSDate *d = _date;
  switch (_what[c].intValue) {
    case WDate: { NSDateComponents *t = [_dates parts:[self dayAt:r]]; d = [_dates date:d year:t.year month:t.month day:t.day hour:-1 minute:-1]; break; }
    case WMonth: d = [_dates date:d year:-1 month:r % _months.count + 1 day:-1 hour:-1 minute:-1]; break;
    case WDay: d = [_dates date:d year:-1 month:-1 day:r % 31 + 1 hour:-1 minute:-1]; break;
    case WYear: d = [_dates date:d year:r + 1 month:-1 day:-1 hour:-1 minute:-1]; break;
    case WHour: d = [_dates date:d year:-1 month:-1 day:-1 hour:_twelve ? (r + 1) % 12 + (now.hour >= 12 ? 12 : 0) : r % 24 minute:-1]; break;
    case WMinute: d = [_dates date:d year:-1 month:-1 day:-1 hour:-1 minute:r % (60 / _minuteInterval) * _minuteInterval]; break;
    default: d = [_dates date:d year:-1 month:-1 day:-1 hour:now.hour % 12 + r * 12 minute:-1];
  }
  if (_minimum && [d compare:_minimum] == NSOrderedAscending) d = _minimum;
  if (_maximum && [d compare:_maximum] == NSOrderedDescending) d = _maximum;
  [self show:d animated:YES];
  if (_changed) _changed(d);
}
- (CGFloat)simBandInset { return _kind == SIMWheelsMonth ? 0 : 9; }
@end

#pragma mark Pop-up

@interface _UIDatePickerOverlay : UIView
@property(nonatomic) UIView *panel;
@property(nonatomic) UIView *face;  // what fades: glass can't
@property(nonatomic) CGPoint from;  // in the panel, where it grows from
@property(nonatomic, copy) void (^closed)(void);
@end
// Everything outside the panel.
@interface _UIDatePickerDismiss : UIControl
@end
@implementation _UIDatePickerDismiss
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return @"dismiss popup"; }
- (NSString *)accessibilityIdentifier { return @"PopoverDismissRegion"; }
@end
@implementation _UIDatePickerOverlay { _UIDatePickerDismiss *_rest; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _rest = [[_UIDatePickerDismiss alloc] initWithFrame:self.bounds];
    _rest.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_rest addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_rest];
  }
  return self;
}
- (NSArray *)simAccessibilityChildren { return _panel ? @[ _panel, _rest ] : @[ _rest ]; }
- (CGAffineTransform)small {
  CGSize s = _panel.bounds.size;
  CGFloat k = 0.2, dx = (_from.x - s.width / 2) * (1 - k), dy = (_from.y - s.height / 2) * (1 - k);
  return CGAffineTransformScale(CGAffineTransformMakeTranslation(dx, dy), k, k);
}
- (void)open {
  _panel.transform = self.small;
  UIView *fades = _face ?: _panel;
  fades.alpha = 0;
  [self layoutIfNeeded];
  [UIView animateWithSpringDuration:0.35 bounce:0.15 initialSpringVelocity:0 delay:0 options:0 animations:^{ self->_panel.transform = CGAffineTransformIdentity; fades.alpha = 1; } completion:nil];
}
- (void)close {
  if (!self.userInteractionEnabled) return;
  self.userInteractionEnabled = NO;
  if (_closed) _closed();
  [UIView animateWithDuration:0.25 animations:^{ self->_panel.transform = self.small; (self->_face ?: self->_panel).alpha = 0; } completion:^(BOOL f) { [self removeFromSuperview]; }];
}
@end

#pragma mark Picker

@interface _UIDatePickerField : UIControl
@property(nonatomic) UILabel *label;
@property(nonatomic) BOOL open;
@end
@implementation _UIDatePickerField
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _label = [UILabel new];
    _label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    [self addSubview:_label];
    self.backgroundColor = UIColor.tertiarySystemFillColor;
    self.layer.cornerRadius = Now() ? 103.0 / 6 : 8;
  }
  return self;
}
- (void)simUpdate { _label.textColor = !self.enabled ? UIColor.tertiaryLabelColor : _open ? self.tintColor : UIColor.labelColor; }
- (void)simStateChanged { [super simStateChanged]; [self simUpdate]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self simUpdate]; }
- (CGFloat)line { return _label.intrinsicContentSize.height; }
- (CGFloat)wanted { return _label.intrinsicContentSize.width + 24; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize t = _label.intrinsicContentSize, b = self.bounds.size;
  CGFloat k = UIScreen.mainScreen.scale;
  _label.frame = CGRectMake(12, round((b.height - t.height) / 2 * k) / k, b.width - 24, t.height);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return _label.text; }
- (NSArray *)simAccessibilityChildren { return @[]; }
@end
// What stands for the compact style in the accessibility tree.
@interface _UIDatePickerCompact : UIView
@property(nonatomic) _UIDatePickerField *day, *time;
@property(nonatomic, copy) NSString * (^value)(void);
@end
@implementation _UIDatePickerCompact
- (NSString *)simAccessibilityRole { return _day.open || _time.open ? @"group" : @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return _time.hidden ? @"Date Picker" : _day.hidden ? @"Time Picker" : @"Date and Time Picker"; }
- (NSString *)accessibilityValue { return _value(); }
- (NSArray *)simAccessibilityChildren { return @[ _day, _time ]; }
@end

@implementation UIDatePicker { _UIDatePickerCompact *_compact; SIMMonthView *_month; SIMDateWheels *_wheels; SIMDates *_dates; UILabel *_timeName; __weak _UIDatePickerOverlay *_overlay; __weak SIMDateWheels *_openWheels; __weak SIMMonthView *_openMonth; }
@synthesize calendar = _calendar;
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _datePickerMode = UIDatePickerModeDateAndTime;
    _minuteInterval = 1;
    _roundsToMinuteInterval = YES;
    _countDownDuration = 60;
    _date = [NSDate date];
    [self setContentHuggingPriority:UILayoutPriorityDefaultLow - 1 forAxis:UILayoutConstraintAxisHorizontal];  // labels beside it hug first
    [self simBuild];
  }
  return self;
}
- (UIDatePickerStyle)datePickerStyle {
  if (_datePickerMode == UIDatePickerModeCountDownTimer || _datePickerMode == UIDatePickerModeYearAndMonth) return UIDatePickerStyleWheels;
  return _preferredDatePickerStyle == UIDatePickerStyleAutomatic ? UIDatePickerStyleCompact : _preferredDatePickerStyle;
}
- (NSCalendar *)calendar { return _calendar ?: NSCalendar.currentCalendar; }
- (void)simBuild {
  [_overlay close];
  for (UIView *v in @[ _compact ?: (id)NSNull.null, _month ?: (id)NSNull.null, _wheels ?: (id)NSNull.null, _timeName ?: (id)NSNull.null ]) if ((id)v != NSNull.null) [v removeFromSuperview];
  _compact = nil; _month = nil; _wheels = nil; _timeName = nil;
  _dates = [[SIMDates alloc] initWithCalendar:_calendar locale:_locale timeZone:_timeZone];
  UIDatePickerStyle s = self.datePickerStyle;
  BOOL day = _datePickerMode == UIDatePickerModeDate || _datePickerMode == UIDatePickerModeDateAndTime, time = _datePickerMode == UIDatePickerModeTime || _datePickerMode == UIDatePickerModeDateAndTime;
  if (s == UIDatePickerStyleWheels || (s == UIDatePickerStyleInline && !day)) {
    _wheels = [self simWheels:_datePickerMode == UIDatePickerModeCountDownTimer ? SIMWheelsCountDown : _datePickerMode == UIDatePickerModeYearAndMonth ? SIMWheelsMonth : day && time ? SIMWheelsDateAndTime : day ? SIMWheelsDate : SIMWheelsTime];
    [self addSubview:_wheels];
  } else {
    if (s == UIDatePickerStyleInline) { _month = [self simMonth]; _month.bottomInset = 8; [self addSubview:_month]; }
    if (s == UIDatePickerStyleCompact || time) {
      _compact = [_UIDatePickerCompact new];
      _compact.day = [_UIDatePickerField new]; _compact.time = [_UIDatePickerField new];
      _compact.day.hidden = !day || s == UIDatePickerStyleInline; _compact.time.hidden = !time;
      __weak UIDatePicker *weak = self;
      _compact.value = ^{ return [weak simSpoken]; };
      [_compact.day addTarget:self action:@selector(simOpenDay) forControlEvents:UIControlEventTouchUpInside];
      [_compact.time addTarget:self action:@selector(simOpenTime) forControlEvents:UIControlEventTouchUpInside];
      [_compact addSubview:_compact.day]; [_compact addSubview:_compact.time];
      [self addSubview:_compact];
      if (s == UIDatePickerStyleInline) { _timeName = [UILabel new]; _timeName.text = @"Time"; [self addSubview:_timeName]; }
    }
  }
  [self simUpdate];
}
- (SIMDateWheels *)simWheels:(SIMWheelKind)k {
  SIMDateWheels *w = [[SIMDateWheels alloc] initWithKind:k dates:_dates];
  w.minuteInterval = _minuteInterval;
  if (k != SIMWheelsCountDown) { w.minimum = _minimumDate; w.maximum = _maximumDate; }
  __weak UIDatePicker *weak = self;
  w.changed = ^(NSDate *d) { [weak simPicked:d]; };
  return w;
}
- (SIMMonthView *)simMonth {
  SIMMonthView *m = [[SIMMonthView alloc] initWithDates:_dates month:_date];
  m.first = _minimumDate; m.last = _maximumDate;
  __weak UIDatePicker *weak = self;
  SIMDates *dates = _dates;
  m.isSelected = ^BOOL(NSDate *d) {
    NSDate *now = weak.date;
    return now && [d compare:now] != NSOrderedDescending && [now compare:[dates add:1 unit:NSCalendarUnitDay to:d]] == NSOrderedAscending;
  };
  m.tapped = ^(NSDate *d) {
    UIDatePicker *me = weak;
    if (!me) return;
    NSDateComponents *p = [dates parts:d];
    [me simPicked:[dates date:me.date year:p.year month:p.month day:p.day hour:-1 minute:-1]];
  };
  [m refresh];
  return m;
}
- (NSDate *)simClamp:(NSDate *)d {
  if (_datePickerMode == UIDatePickerModeCountDownTimer) return d;
  if (_minimumDate && [d compare:_minimumDate] == NSOrderedAscending) d = _minimumDate;
  if (_maximumDate && [d compare:_maximumDate] == NSOrderedDescending) d = _maximumDate;
  return d;
}
- (void)simPicked:(NSDate *)d {
  if (_datePickerMode == UIDatePickerModeCountDownTimer) { NSDateComponents *p = [_dates parts:d]; _countDownDuration = MAX(1, p.hour * 60 + p.minute) * 60; }
  _date = [self simClamp:d];
  [self simUpdate];
  [_openMonth refresh];
  [_openWheels show:_date animated:YES];
  [self simValueChanged];
}
- (NSString *)simSpoken {
  NSString *t = [_dates string:_date dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle];
  NSString *d = [_dates string:_date dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterNoStyle];
  return _datePickerMode == UIDatePickerModeTime ? t : _datePickerMode == UIDatePickerModeDate ? d : [NSString stringWithFormat:@"%@, %@", t, d];
}
- (void)simUpdate {
  _compact.day.label.text = [_dates string:_date dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterNoStyle];
  _compact.time.label.text = [_dates string:_date dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle];
  for (_UIDatePickerField *f in @[ _compact.day ?: (id)@[], _compact.time ?: (id)@[] ]) if ([f isKindOfClass:[UIView class]]) { f.enabled = self.enabled; [f simUpdate]; [f setNeedsLayout]; }
  [_month refresh];
  [_wheels show:_date animated:self.window != nil];
  [self invalidateIntrinsicContentSize];
  [self setNeedsLayout];
}
- (void)setEnabled:(BOOL)e { [super setEnabled:e]; [self simUpdate]; }
- (void)setDate:(NSDate *)d { [self setDate:d animated:NO]; }
- (void)setDate:(NSDate *)d animated:(BOOL)a {
  _date = [self simClamp:d];
  if (_month) [_month showMonth:_date animated:a];
  [_wheels show:_date animated:a];
  [self simUpdate];
}
- (void)setCountDownDuration:(NSTimeInterval)s {
  _countDownDuration = MAX(60, MIN(86340, floor(s / 60) * 60));
  if (_datePickerMode != UIDatePickerModeCountDownTimer) return;
  int m = (int)(_countDownDuration / 60);
  _date = [_dates date:_date year:-1 month:-1 day:-1 hour:m / 60 minute:m % 60];
  [self simUpdate];
}
- (void)setTimeZone:(NSTimeZone *)z { _timeZone = z; [self simBuild]; }
- (void)setLocale:(NSLocale *)l { _locale = l; [self simBuild]; }
- (void)setCalendar:(NSCalendar *)c { _calendar = [c copy]; [self simBuild]; }
- (void)setDatePickerMode:(UIDatePickerMode)m { _datePickerMode = m; [self simBuild]; if (m == UIDatePickerModeCountDownTimer) self.countDownDuration = _countDownDuration; }
- (void)setPreferredDatePickerStyle:(UIDatePickerStyle)s {
  BOOL wheels = s == UIDatePickerStyleWheels, had = _preferredDatePickerStyle == UIDatePickerStyleWheels;
  _preferredDatePickerStyle = s;
  if (wheels != had) {  // measured on iOS 18.0 and 27.2: wheels keep their size
    [self setContentHuggingPriority:wheels ? UILayoutPriorityDefaultHigh : UILayoutPriorityDefaultLow - 1 forAxis:UILayoutConstraintAxisHorizontal];
    [self setContentHuggingPriority:wheels ? UILayoutPriorityDefaultHigh : UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisVertical];
  }
  [self simBuild];
}
- (void)setMinimumDate:(NSDate *)d { _minimumDate = d; _date = [self simClamp:_date]; [self simBuild]; }
- (void)setMaximumDate:(NSDate *)d { _maximumDate = d; _date = [self simClamp:_date]; [self simBuild]; }
- (void)setMinuteInterval:(NSInteger)m { _minuteInterval = m > 0 && 60 % m == 0 ? m : 1; [self simBuild]; }

#pragma mark Size
- (CGFloat)simCompactWidth {
  BOOL d = !_compact.day.hidden, t = !_compact.time.hidden;
  return (d ? _compact.day.wanted : 0) + (t ? _compact.time.wanted : 0) + (d && t ? 4 : 0);
}
- (CGSize)simSize:(CGFloat)field width:(CGFloat)w {
  if (_wheels) return CGSizeMake(320, 216);
  if (_month) return CGSizeMake(320, SIMMonthHeight(w) + (_compact ? 52 : 0));
  // It grows with its text.
  CGFloat line = MAX(_compact.day.hidden ? 0 : _compact.day.line, _compact.time.hidden ? 0 : _compact.time.line);
  return CGSizeMake(self.simCompactWidth, field + (line > 21 ? line - 61.0 / 3 : 0));
}
// Apple's says it has none when it is compact, and still takes this size in a layout.
- (CGSize)intrinsicContentSize { return _compact && !_month && !_wheels ? CGSizeMake(UIViewNoIntrinsicMetric, UIViewNoIntrinsicMetric) : self.simLayoutIntrinsicSize; }
- (CGSize)simLayoutIntrinsicSize { return [self simSize:_compact.day.hidden || _compact.time.hidden ? 103.0 / 3 : 36 width:self.bounds.size.width]; }  // both heights are measured
- (CGSize)sizeThatFits:(CGSize)s { return [self simSize:103.0 / 3 width:s.width]; }
- (void)setBounds:(CGRect)b { BOOL wider = b.size.width != self.bounds.size.width; [super setBounds:b]; if (wider && _month) [self invalidateIntrinsicContentSize]; }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUIDatePicker]; }]; }
- (void)simPlaceUIDatePicker {
  [super layoutSubviews];
  CGRect b = self.bounds;
  _wheels.frame = b;
  if (_month) {
    _month.frame = SIMMonthFrame(CGRectMake(0, 0, b.size.width, _compact ? b.size.height - 52 : b.size.height));
    CGFloat w = self.simCompactWidth;
    _compact.frame = CGRectMake(b.size.width - 16 - w, b.size.height - 44, w, 36);
    _timeName.frame = CGRectMake(16, b.size.height - 44, 100, 36);
  } else {
    CGFloat w = MIN(b.size.width, self.simCompactWidth);
    _compact.frame = CGRectMake(b.size.width - w, 0, w, b.size.height);  // against the trailing edge
  }
  // In a picker that an app makes taller, the fields keep their height and stand in the middle.
  CGFloat d = _compact.day.hidden ? 0 : _compact.day.wanted, room = _compact.bounds.size.height, h = _month ? room : MIN(room, self.simLayoutIntrinsicSize.height), y = (room - h) / 2;
  _compact.day.frame = CGRectMake(0, y, d, h);
  _compact.time.frame = CGRectMake(d > 0 ? d + 4 : 0, y, _compact.time.wanted, h);
  if (_compact.day && _compact.time) [_compact simMirrorParts:@[ _compact.day, _compact.time ]];
}

#pragma mark Opening
- (void)didMoveToWindow {
  [super didMoveToWindow];
  if (!self.window) { [_overlay close]; [_overlay removeFromSuperview]; }
}
- (void)simOpenDay { [self simOpen:_compact.day size:CGSizeMake(320, 332) month:YES]; }
- (void)simOpenTime { [self simOpen:_compact.time size:CGSizeMake(232, 204) month:NO]; }
- (void)simOpen:(_UIDatePickerField *)field size:(CGSize)size month:(BOOL)month {
  UIWindow *w = self.window;
  if (!w) return;
  _UIDatePickerOverlay *o = [[_UIDatePickerOverlay alloc] initWithFrame:w.bounds];
  o.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  o.tintColor = self.tintColor;
  CGRect at = [_compact convertRect:CGRectMake(0, field.frame.origin.y, _compact.bounds.size.width, field.frame.size.height) toView:w];
  UIEdgeInsets safe = w.safeAreaInsets;
  CGFloat x = MAX(16, MIN(w.bounds.size.width - 16 - size.width, self.simRTL ? CGRectGetMaxX(at) - size.width : at.origin.x)), y = CGRectGetMaxY(at) - 12;
  if (y + size.height > w.bounds.size.height - safe.bottom - 8 && at.origin.y + 12 - size.height > safe.top) y = at.origin.y + 12 - size.height;
  UIView *p = [[UIView alloc] initWithFrame:(CGRect){{x, y}, size}], *face = [[UIView alloc] initWithFrame:(CGRect){CGPointZero, size}];
  if (Now()) {
    SIMGlassView *g = [[SIMGlassView alloc] initWithKind:SR_GLASS_FROSTED];
    g.frame = p.bounds; g.radius = 28.5;
    [p addSubview:g];
    o.face = face;
  } else { p.layer.shadowOpacity = 0.165; p.layer.shadowRadius = 56; p.layer.shadowOffset = CGSizeZero; }
  if (!Now()) face.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) {
    return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithRed:31 / 255.0 green:31 / 255.0 blue:31 / 255.0 alpha:1] : [UIColor colorWithRed:245 / 255.0 green:246 / 255.0 blue:245 / 255.0 alpha:1]; }];
  face.layer.cornerRadius = Now() ? 28.5 : 13; face.layer.cornerCurve = kCACornerCurveContinuous;
  face.clipsToBounds = YES;
  [p addSubview:face]; [o addSubview:p];
  if (month) {
    SIMMonthView *m = [self simMonth];
    m.sideInset = 31.0 / 3; m.bottomInset = 16;
    m.frame = face.bounds;
    [m refresh];  // its colors depend on the inset
    [face addSubview:m];
    _openMonth = m;
  } else {
    SIMDateWheels *t = [self simWheels:SIMWheelsTime];
    t.frame = CGRectMake(7, 16, 218, 172);
    [t show:_date animated:NO];
    if (Now()) [t simPutOnGlass];
    [face addSubview:t];
    _openWheels = t;
  }
  o.panel = p;
  CGRect f = [field convertRect:field.bounds toView:w];
  o.from = CGPointMake(CGRectGetMidX(f) - x, CGRectGetMidY(f) - y);
  field.open = YES; [field simUpdate];
  o.closed = ^{ field.open = NO; [field simUpdate]; };
  [w addSubview:o];
  _overlay = o;
  [o open];
}
@end
