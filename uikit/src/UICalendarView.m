// A month at a time. All sizes are measured on iOS 18.0.
#import "UIKitPrivate.h"
#import "UIPickerPrivate.h"

@implementation SIMDates { NSMutableDictionary<NSString *, NSDateFormatter *> *_formatters; }
- (instancetype)initWithCalendar:(NSCalendar *)c locale:(NSLocale *)l timeZone:(NSTimeZone *)z {
  if ((self = [super init])) {
    _calendar = [c ?: NSCalendar.currentCalendar copy];
    _locale = l ?: _calendar.locale ?: NSLocale.currentLocale;
    if (!_locale.localeIdentifier.length || [_locale.localeIdentifier hasPrefix:@"C"] || [_locale.localeIdentifier hasPrefix:@"en_US_POSIX"]) _locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US"];
    if (z) _calendar.timeZone = z;
    _formatters = [NSMutableDictionary new];
  }
  return self;
}
- (NSDateFormatter *)fresh {
  NSDateFormatter *f = [NSDateFormatter new];
  f.calendar = _calendar; f.locale = _locale; f.timeZone = _calendar.timeZone;
  return f;
}
- (NSString *)string:(NSDate *)d template:(NSString *)t {
  NSDateFormatter *f = _formatters[t];
  if (!f) {
    f = _formatters[t] = [self fresh];
    f.dateFormat = [NSDateFormatter dateFormatFromTemplate:t options:0 locale:_locale] ?: t;
  }
  return [f stringFromDate:d];
}
- (NSString *)string:(NSDate *)d dateStyle:(NSDateFormatterStyle)a timeStyle:(NSDateFormatterStyle)b {
  NSString *key = [NSString stringWithFormat:@"%d/%d", (int)a, (int)b];
  NSDateFormatter *f = _formatters[key];
  if (!f) { f = _formatters[key] = [self fresh]; f.dateStyle = a; f.timeStyle = b; }
  return [f stringFromDate:d];
}
static const NSCalendarUnit kAll = NSCalendarUnitEra | NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond;
- (NSDateComponents *)parts:(NSDate *)d { return [_calendar components:kAll fromDate:d]; }
- (NSDate *)dateFrom:(NSDateComponents *)c { return [_calendar dateFromComponents:c]; }
- (NSDate *)monthOf:(NSDate *)d {
  NSDateComponents *c = [_calendar components:NSCalendarUnitEra | NSCalendarUnitYear | NSCalendarUnitMonth fromDate:d];
  c.day = 1;
  return [_calendar dateFromComponents:c];
}
- (NSInteger)daysInMonth:(NSDate *)d {
  NSDate *m = [self monthOf:d];  // the time zone can change in between
  return (NSInteger)round([[self add:1 unit:NSCalendarUnitMonth to:m] timeIntervalSinceDate:m] / 86400);
}
- (NSDate *)add:(NSInteger)n unit:(NSCalendarUnit)u to:(NSDate *)d {
  NSDateComponents *c = [NSDateComponents new];
  if (u == NSCalendarUnitDay) c.day = n; else if (u == NSCalendarUnitMonth) c.month = n; else c.year = n;
  return [_calendar dateByAddingComponents:c toDate:d options:0];
}
- (NSDate *)date:(NSDate *)d year:(NSInteger)y month:(NSInteger)m day:(NSInteger)day hour:(NSInteger)h minute:(NSInteger)min {
  NSDateComponents *c = [self parts:d];
  if (y >= 0) c.year = y;
  if (m >= 0) c.month = m;
  if (h >= 0) c.hour = h;
  if (min >= 0) c.minute = min;
  NSInteger want = day >= 0 ? day : c.day;
  c.day = 1;
  c.day = MIN(want, [self daysInMonth:[_calendar dateFromComponents:c]]);
  return [_calendar dateFromComponents:c];
}
- (BOOL)uses12Hours { NSString *f = [NSDateFormatter dateFormatFromTemplate:@"j" options:0 locale:_locale]; return !f || [f rangeOfString:@"a"].length > 0; }
- (NSArray *)months { return [self fresh].standaloneMonthSymbols; }
- (NSArray *)halves { NSDateFormatter *f = [self fresh]; return @[ f.AMSymbol ?: @"AM", f.PMSymbol ?: @"PM" ]; }
- (NSArray *)weekdays {
  NSArray *names = [self fresh].shortStandaloneWeekdaySymbols;
  NSMutableArray *a = [NSMutableArray new];
  for (NSUInteger i = 0; i < names.count; i++) [a addObject:[names[(i + _calendar.firstWeekday - 1) % names.count] uppercaseString]];
  return a;
}
@end

static BOOL Now(void) { return SIMSystemVersion() >= 26; }
// The label color at two strengths, for text on glass.
static UIColor *Faint(CGFloat light, CGFloat dark) {
  return [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { BOOL d = t.userInterfaceStyle == UIUserInterfaceStyleDark; return [UIColor colorWithWhite:d alpha:d ? dark : light]; }];
}

static UIFont *Designed(CGFloat size, UIFontWeight w, UIFontDescriptorSystemDesign d) {
  UIFont *f = [UIFont systemFontOfSize:size weight:w];
  UIFontDescriptor *x = d ? [f.fontDescriptor fontDescriptorWithDesign:d] : nil;
  return x ? [UIFont fontWithDescriptor:x size:size] : f;
}

#pragma mark Days

@interface _UICalendarDay : UIControl
@property(nonatomic) NSDate *date;
@property(nonatomic) UILabel *number;
@property(nonatomic) UIView *circle, *mark;
@property(nonatomic) BOOL decorated, chosen, today, onGlass;
@property(nonatomic) NSString *said;
@property(nonatomic) UIFontDescriptorSystemDesign design;
@end
@implementation _UICalendarDay
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _circle = [UIView new];
    _circle.userInteractionEnabled = NO;
    _number = [UILabel new];
    [self addSubview:_circle]; [self addSubview:_number];
  }
  return self;
}
- (void)simUpdate {
  UIColor *tint = self.tintColor;
  _number.font = Designed(20, _chosen ? UIFontWeightSemibold : UIFontWeightRegular, _design);
  BOOL solid = Now() && _chosen && !_today;  // a circle in the label color
  _number.textColor = !self.enabled ? (_onGlass ? Faint(0.25, 0.17) : UIColor.quaternaryLabelColor) : solid ? [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? UIColor.blackColor : UIColor.whiteColor; }] : _chosen && _today ? UIColor.whiteColor : _chosen || _today ? tint : UIColor.labelColor;
  _circle.hidden = !_chosen;
  _circle.backgroundColor = solid ? UIColor.labelColor : _today ? tint : [tint colorWithAlphaComponent:0.12];
  [self setNeedsLayout];
}
- (void)tintColorDidChange { [super tintColorDidChange]; [self simUpdate]; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGSize b = self.bounds.size, s = [_number sizeThatFits:CGSizeMake(200, 200)];
  CGFloat side = MIN(_decorated ? 44 : b.height, 44), y = _decorated ? 10.5 : (b.height - 24) / 2;
  _number.bounds = CGRectMake(0, 0, s.width, 24);
  _number.center = CGPointMake(b.width / 2, y + 12);
  _circle.bounds = CGRectMake(0, 0, side, side);
  _circle.center = _number.center;
  _circle.layer.cornerRadius = side / 2;
  _mark.center = CGPointMake(b.width / 2, 53.67);
}
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return _said; }
- (NSString *)accessibilityValue { return _mark.accessibilityValue; }
- (NSArray *)simAccessibilityChildren { return @[ _number ]; }
@end

@interface _UICalendarHeaderButton : UIControl  // the month's name, or an arrow
@property(nonatomic) UILabel *title;
@property(nonatomic) UIImageView *arrow;
@property(nonatomic) NSString *said, *ident;
@property(nonatomic) BOOL open, plain;  // plain: an arrow in the label color
@end
@implementation _UICalendarHeaderButton
- (void)simUpdate {
  UIColor *tint = !self.enabled ? UIColor.tertiaryLabelColor : _plain ? UIColor.labelColor : self.tintColor;
  _arrow.tintColor = tint;
  _title.textColor = _open ? tint : UIColor.labelColor;
  self.alpha = self.highlighted ? 0.3 : 1;
}
- (void)simStateChanged { [super simStateChanged]; [self simUpdate]; }
- (void)tintColorDidChange { [super tintColorDidChange]; [self simUpdate]; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return _said; }
- (NSString *)accessibilityIdentifier { return _ident; }
- (NSString *)accessibilityValue { return _title.text; }
- (NSArray *)simAccessibilityChildren { return _title ? @[ _title ] : @[]; }
@end
@interface _UICalendarHeader : UIView
@property(nonatomic) _UICalendarHeaderButton *name, *back, *forward;
@end
@implementation _UICalendarHeader
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityLabel { return @"Month"; }
- (NSString *)accessibilityValue { return _name.title.text; }
- (NSArray *)simAccessibilityChildren { return @[ _back, _forward, _name ]; }
@end

#pragma mark Month

// Measured on iOS 18.0 and 27.2: 361 points wide is 353.33 high, 362 is 354 and 370 is 359.67. On an iPad with iOS 18.0 it gets no wider than 391, in the middle of the view, and is 375.5 high.
static const CGFloat kWidest = 391;
CGFloat SIMMonthHeight(CGFloat width) {
  if (width < 320 || width > 10000) width = 361;
  if (width >= kWidest) return 375.5;
  return round((1060.0 / 3 + (width - 361) * 0.704) * 3) / 3;
}

@interface _UICalendarPart : UIView
@property(nonatomic, copy) NSArray * (^parts)(void);
@end
CGRect SIMMonthFrame(CGRect b) { CGFloat w = MIN(b.size.width, kWidest); return CGRectMake(SIMCeilToPixel(b.origin.x + (b.size.width - w) / 2), b.origin.y, w, b.size.height); }
@implementation _UICalendarPart
- (NSArray *)simAccessibilityChildren { return _parts ? _parts() : @[]; }
@end

@implementation SIMMonthView {
  _UICalendarHeader *_header; UIView *_names, *_window, *_page; NSMutableArray<_UICalendarDay *> *_days; NSInteger _lead, _weeks; SIMDateWheels *_wheels;
}
static _UICalendarHeaderButton *Arrow(SIMMonthView *to, NSString *symbol, NSString *said, NSString *ident, SEL action) {
  _UICalendarHeaderButton *b = [_UICalendarHeaderButton new];
  b.arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
  b.arrow.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightBold];
  b.arrow.contentMode = UIViewContentModeCenter;
  b.said = said; b.ident = ident;
  [b addSubview:b.arrow];
  [b addTarget:to action:action forControlEvents:UIControlEventTouchUpInside];
  return b;
}
- (instancetype)initWithDates:(SIMDates *)dates month:(NSDate *)month {
  if ((self = [super initWithFrame:CGRectZero])) {
    _dates = dates;
    _month = [dates monthOf:month];
    _bottomInset = 16;
    _header = [_UICalendarHeader new];
    _header.back = Arrow(self, @"chevron.backward", @"Previous Month", @"DatePicker.PreviousMonth", @selector(simBack));
    _header.forward = Arrow(self, @"chevron.forward", @"Next Month", @"DatePicker.NextMonth", @selector(simForward));
    _UICalendarHeaderButton *n = _header.name = [_UICalendarHeaderButton new];
    n.title = [UILabel new];
    n.title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    n.arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.forward"]];
    n.arrow.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightHeavy];
    n.arrow.contentMode = UIViewContentModeCenter;
    [n addSubview:n.title]; [n addSubview:n.arrow];
    [n addTarget:self action:@selector(simToggle) forControlEvents:UIControlEventTouchUpInside];
    for (UIView *v in @[ n, _header.back, _header.forward ]) [_header addSubview:v];
    _names = [_UICalendarPart new];
    _UICalendarPart *shows = [_UICalendarPart new];
    __weak SIMMonthView *weak = self;
    shows.parts = ^NSArray * { SIMMonthView *me = weak; return me && me->_days ? [me->_days copy] : @[]; };
    _window = shows;
    _window.clipsToBounds = YES;
    for (UIView *v in @[ _header, _names, _window ]) [self addSubview:v];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(simPan:)];
    [_window addGestureRecognizer:pan];
  }
  return self;
}
- (void)simPan:(UIPanGestureRecognizer *)p {
  if (p.state != UIGestureRecognizerStateEnded) return;
  CGPoint t = [p translationInView:self], v = [p velocityInView:self];
  if (fabs(t.x) < fabs(t.y) || (fabs(t.x) < self.bounds.size.width / 2 && fabs(v.x) < 300)) return;
  [self simStep:t.x < 0 ? 1 : -1];
}
- (NSDate *)simMonthAt:(NSInteger)n {
  NSDate *m = [_dates add:n unit:NSCalendarUnitMonth to:_month];
  if (_last && [m compare:_last] == NSOrderedDescending) return nil;
  if (_first && [[_dates add:1 unit:NSCalendarUnitMonth to:m] compare:_first] != NSOrderedDescending) return nil;
  return m;
}
- (void)simStep:(NSInteger)n { NSDate *m = [self simMonthAt:n]; if (m) [self showMonth:m animated:YES]; }
- (void)simBack { [self simStep:-1]; }
- (void)simForward { [self simStep:1]; }
- (void)simToggle {
  _UICalendarHeaderButton *n = _header.name;
  n.open = !n.open;
  if (n.open) {
    _wheels = [[SIMDateWheels alloc] initWithKind:SIMWheelsMonth dates:_dates];
    _wheels.minimum = _first; _wheels.maximum = _last;
    [_wheels show:_month animated:NO];
    __weak SIMMonthView *weak = self;
    _wheels.changed = ^(NSDate *d) {
      SIMMonthView *me = weak;
      NSDate *lo = me.first ? [me.dates monthOf:me.first] : nil, *hi = me.last ? [me.dates monthOf:me.last] : nil, *m = [me.dates monthOf:d];
      if (lo && [m compare:lo] == NSOrderedAscending) m = lo;
      if (hi && [m compare:hi] == NSOrderedDescending) m = hi;
      [me showMonth:m animated:NO];
      [me->_wheels show:m animated:YES];
    };
    _wheels.alpha = 0;
    [self addSubview:_wheels];
    [UIView performWithoutAnimation:^{ [self setNeedsLayout]; [self layoutIfNeeded]; }];
  }
  SIMDateWheels *w = _wheels;
  [UIView animateWithDuration:0.25 animations:^{
    BOOL open = n.open;
    w.alpha = open;
    self->_names.alpha = self->_window.alpha = self->_header.back.alpha = self->_header.forward.alpha = !open;
    n.arrow.transform = open ? CGAffineTransformMakeRotation(M_PI_2) : CGAffineTransformIdentity;
    [n simUpdate];
  } completion:^(BOOL f) { if (!n.open) [w removeFromSuperview]; }];
  n.said = n.open ? @"Hide year picker" : @"Show year picker";
  n.ident = n.open ? @"DatePicker.Hide" : @"DatePicker.Show";
  if (!n.open) _wheels = nil;
}
- (void)setDates:(SIMDates *)d { NSDate *m = _month; _dates = d; _month = [d monthOf:m]; [self refresh]; }
- (void)setMonth:(NSDate *)m { [self showMonth:m animated:NO]; }
- (void)setFirst:(NSDate *)d { _first = d; [self refresh]; }
- (void)setLast:(NSDate *)d { _last = d; [self refresh]; }
- (void)showMonth:(NSDate *)m animated:(BOOL)a {
  m = [_dates monthOf:m];
  NSDate *from = _month;
  if ([m isEqual:from]) return;
  _month = m;
  UIView *old = _page;
  _page = nil;
  if (!a || !self.window || !old) { [old removeFromSuperview]; [self refresh]; }
  else {
    CGFloat w = _window.bounds.size.width, side = [self simTrailing:[m compare:from] == NSOrderedDescending ? w : -w];
    [self refresh];
    [UIView performWithoutAnimation:^{ [self layoutIfNeeded]; self->_page.transform = CGAffineTransformMakeTranslation(side, 0); }];
    UIView *page = _page;
    old.userInteractionEnabled = NO;
    [UIView animateWithDuration:0.5 delay:0 usingSpringWithDamping:1 initialSpringVelocity:0 options:0 animations:^{
      old.transform = CGAffineTransformMakeTranslation(-side, 0);
      page.transform = CGAffineTransformIdentity;
    } completion:^(BOOL f) { [old removeFromSuperview]; }];
  }
  if (_monthChanged) _monthChanged(from);
}
- (void)setDesign:(UIFontDescriptorSystemDesign)d { _design = [d copy]; _header.name.title.font = Designed(17, UIFontWeightSemibold, d); [_header setNeedsLayout]; [self refresh]; }
static BOOL After(NSDate *a, NSDate *b) { return a && b && [a compare:b] == NSOrderedDescending; }
- (void)refresh {
  NSArray *names = _dates.weekdays;
  if (_names.subviews.count != names.count) {
    for (UIView *v in _names.subviews) [v removeFromSuperview];
    for (NSUInteger i = 0; i < names.count; i++) {
      UILabel *l = [UILabel new];
      l.textAlignment = NSTextAlignmentCenter;
      l.isAccessibilityElement = NO;
      [_names addSubview:l];
    }
  }
  BOOL onGlass = Now() && _sideInset > 0;  // in the pop-up
  for (NSUInteger i = 0; i < names.count; i++) {
    UILabel *l = _names.subviews[i];
    l.text = names[i];
    l.font = Designed(13, UIFontWeightSemibold, _design);
    l.textColor = !Now() ? UIColor.tertiaryLabelColor : onGlass ? Faint(0.4, 0.345) : UIColor.secondaryLabelColor;
  }
  _header.back.plain = _header.forward.plain = onGlass;
  _header.name.title.text = [_dates string:_month template:@"yMMMM"];
  if (!_header.name.said) { _header.name.said = @"Show year picker"; _header.name.ident = @"DatePicker.Show"; }
  _header.back.enabled = [self simMonthAt:-1] != nil;
  _header.forward.enabled = [self simMonthAt:1] != nil;
  for (_UICalendarHeaderButton *b in @[ _header.name, _header.back, _header.forward ]) [b simUpdate];
  NSCalendar *c = _dates.calendar;
  _lead = ([c components:NSCalendarUnitWeekday fromDate:_month].weekday - (NSInteger)c.firstWeekday + 7) % 7;
  NSInteger count = [_dates daysInMonth:_month];
  _weeks = (_lead + count + 6) / 7;
  if (!_page) { _page = [UIView new]; _days = [NSMutableArray new]; [_window addSubview:_page]; }
  while (_days.count > (NSUInteger)count) { [_days.lastObject removeFromSuperview]; [_days removeLastObject]; }
  while (_days.count < (NSUInteger)count) {
    _UICalendarDay *d = [_UICalendarDay new];
    [d addTarget:self action:@selector(simTapDay:) forControlEvents:UIControlEventTouchUpInside];
    [_days addObject:d]; [_page addSubview:d];
  }
  NSDate *today = [_dates monthOf:NSDate.date];
  NSInteger todayNumber = [today isEqual:_month] ? [_dates parts:NSDate.date].day : 0;
  for (NSInteger i = 0; i < count; i++) {
    _UICalendarDay *d = _days[i];
    NSDate *day = [_dates add:i unit:NSCalendarUnitDay to:_month], *next = [_dates add:i + 1 unit:NSCalendarUnitDay to:_month];
    d.date = day;
    d.decorated = _decorated;
    d.onGlass = onGlass;
    d.enabled = !After(day, _last) && !(_first && !After(next, _first)) && (!_canSelect || _canSelect(day));
    d.chosen = _isSelected && _isSelected(day);
    d.today = i + 1 == todayNumber;
    d.number.text = [_dates string:day template:@"d"];
    d.said = [_dates string:day template:@"EEEEMMMMd"];
    [d.mark removeFromSuperview];
    UICalendarViewDecoration *mark = _decorated && _decoration ? _decoration(day) : nil;
    d.mark = [mark simView];
    if (d.mark) [d addSubview:d.mark];
    [d simUpdate];
  }
  [self setNeedsLayout];
}
- (void)simTapDay:(_UICalendarDay *)d { if (_tapped) _tapped(d.date); }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceSIMMonthView]; }]; }
- (void)simPlaceSIMMonthView {
  [super layoutSubviews];
  if (!_page) [self refresh];
  CGRect b = self.bounds;
  CGFloat w = b.size.width, x = _sideInset > 0 ? 16 : 8;
  _header.frame = CGRectInset(CGRectMake(0, 16, w, 113.0 / 3), _decorated && w >= kWidest ? -8 : 0, 0);
  _UICalendarHeaderButton *n = _header.name;
  CGSize s = [n.title sizeThatFits:CGSizeMake(1000, 100)], a = [n.arrow sizeThatFits:CGSizeMake(100, 100)];
  n.frame = CGRectMake(x, 0, s.width + 67.0 / 3, 113.0 / 3);
  n.title.frame = CGRectMake(4, 4, s.width, 89.0 / 3);
  n.arrow.bounds = CGRectMake(0, 0, a.width + 2, a.height + 2);
  n.arrow.center = CGPointMake(s.width + 9 + a.width / 2, 113.0 / 6);
  CGFloat right = w + (_sideInset > 0 ? -2 : 6), aw = 130.0 / 3;
  _header.back.frame = CGRectMake(right - 2 * aw, 0, aw, 113.0 / 3);
  _header.forward.frame = CGRectMake(right - aw, 0, aw, 113.0 / 3);
  for (_UICalendarHeaderButton *k in @[ _header.back, _header.forward ]) k.arrow.frame = CGRectOffset(k.bounds, k == _header.back ? (Now() ? -7.0 / 6 : -1) : Now() ? 7.0 / 6 : 2.0 / 3, 0);
  [_header simMirrorParts:@[ n, _header.back, _header.forward ]];
  for (_UICalendarHeaderButton *k in @[ n, _header.back, _header.forward ]) [k simMirrorParts:@[ k.arrow ]];
  [n simMirrorParts:@[ n.title ]];
  CGFloat top = 16 + 113.0 / 3 + 16;
  // On iOS 27 only the days sit on whole pixels, not the names above them.
  CGFloat exact = (w - 2 * _sideInset) / 7, column = floor(exact * 3 + 0.01) / 3, name = Now() ? exact : column;
  _names.frame = CGRectMake(0, top, w, 47.0 / 3);
  for (NSUInteger i = 0; i < _names.subviews.count; i++) _names.subviews[i].frame = CGRectMake(_sideInset + i * name, 0, name, 47.0 / 3);
  [_names simMirrorParts:_names.subviews];
  top += 47.0 / 3;
  CGFloat height = b.size.height - top - _bottomInset, row = floor((height - 7.0 / 3) / _weeks * 3 + 0.01) / 3;
  _window.frame = CGRectMake(0, top, w, height);
  _page.bounds = _window.bounds; _page.center = CGPointMake(w / 2, height / 2);
  for (NSInteger i = 0; i < (NSInteger)_days.count; i++) {
    NSInteger at = i + _lead;
    _days[i].frame = CGRectMake(_sideInset + (at % 7) * column, 1 + (at / 7) * row, column, row);
  }
  [_page simMirrorParts:_days];
  _wheels.frame = CGRectMake(8, _sideInset > 0 ? 91.5 : 91.5 + (b.size.height - 1060.0 / 3) / 2, w - 16, 216);
}
@end

#pragma mark UICalendarView

@implementation UICalendarViewDecoration { UIImage *_image; UIColor *_color; UICalendarViewDecorationSize _size; UIView * (^_provider)(void); }
- (instancetype)init { return [self initWithImage:nil color:nil size:UICalendarViewDecorationSizeMedium]; }
+ (instancetype)decorationWithColor:(UIColor *)c size:(UICalendarViewDecorationSize)s { return [[self alloc] initWithImage:nil color:c size:s]; }
+ (instancetype)decorationWithImage:(UIImage *)i { return [[self alloc] initWithImage:i color:nil size:UICalendarViewDecorationSizeMedium]; }
+ (instancetype)decorationWithImage:(UIImage *)i color:(UIColor *)c size:(UICalendarViewDecorationSize)s { return [[self alloc] initWithImage:i color:c size:s]; }
- (instancetype)initWithImage:(UIImage *)i color:(UIColor *)c size:(UICalendarViewDecorationSize)s {
  if ((self = [super init])) { _image = i; _color = c; _size = s; }
  return self;
}
- (instancetype)initWithCustomViewProvider:(UIView * (^)(void))p { if ((self = [super init])) _provider = [p copy]; return self; }
// Only the large dot is measured.
- (UIView *)simView {
  if (_provider) { UIView *v = _provider(); v.userInteractionEnabled = NO; if (CGRectIsEmpty(v.bounds)) v.bounds = (CGRect){CGPointZero, [v sizeThatFits:CGSizeMake(50, 20)]}; return v; }
  CGFloat side = _size == UICalendarViewDecorationSizeLarge ? 32.0 / 3 : _size == UICalendarViewDecorationSizeMedium ? 8 : 5;
  UIColor *c = _color ?: UIColor.systemFillColor;
  if (!_image) {
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, side, side)];
    v.userInteractionEnabled = NO;
    v.backgroundColor = c;
    v.layer.cornerRadius = side / 2;
    v.accessibilityValue = @"circlebadge.fill";
    return v;
  }
  UIImageView *v = [[UIImageView alloc] initWithImage:_image];
  v.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:_size == UICalendarViewDecorationSizeLarge ? 15 : _size == UICalendarViewDecorationSizeMedium ? 12 : 9 weight:UIImageSymbolWeightRegular];
  v.tintColor = c;
  v.contentMode = UIViewContentModeScaleAspectFit;
  CGSize s = [v sizeThatFits:CGSizeMake(40, 20)];
  v.bounds = CGRectMake(0, 0, MIN(s.width, 40), MIN(s.height, 18));
  return v;
}
@end

@interface UICalendarSelection ()
@property(nonatomic, copy) void (^simChanged)(void);
@end
@implementation UICalendarSelection
- (void)updateSelectableDates { if (_simChanged) _simChanged(); }
@end
@implementation UICalendarSelectionSingleDate
- (instancetype)initWithDelegate:(id<UICalendarSelectionSingleDateDelegate>)d { if ((self = [super init])) _delegate = d; return self; }
- (void)setSelectedDate:(NSDateComponents *)d { _selectedDate = [d copy]; [self updateSelectableDates]; }
- (void)setSelectedDate:(NSDateComponents *)d animated:(BOOL)a { self.selectedDate = d; }
@end
@implementation UICalendarSelectionMultiDate
- (instancetype)initWithDelegate:(id<UICalendarSelectionMultiDateDelegate>)d { if ((self = [super init])) { _delegate = d; _selectedDates = @[]; } return self; }
- (void)setSelectedDates:(NSArray *)d { _selectedDates = [d copy]; [self updateSelectableDates]; }
- (void)setSelectedDates:(NSArray *)d animated:(BOOL)a { self.selectedDates = d; }
@end

@implementation UICalendarSelectionWeekOfYear
- (instancetype)initWithDelegate:(id<UICalendarSelectionWeekOfYearDelegate>)d { if ((self = [super init])) _delegate = d; return self; }
- (void)setSelectedWeekOfYear:(NSDateComponents *)d { _selectedWeekOfYear = [d copy]; [self updateSelectableDates]; }
- (void)setSelectedWeekOfYear:(NSDateComponents *)d animated:(BOOL)a { self.selectedWeekOfYear = d; }
@end

@implementation UICalendarView { SIMMonthView *_view; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _wantsDateDecorations = YES;
    _view = [[SIMMonthView alloc] initWithDates:[[SIMDates alloc] initWithCalendar:nil locale:nil timeZone:nil] month:NSDate.date];
    _view.decorated = YES;
    [self addSubview:_view];
    __weak UICalendarView *weak = self;
    _view.isSelected = ^BOOL(NSDate *d) { return [weak simFind:d] != nil; };
    _view.canSelect = ^BOOL(NSDate *d) { return [weak simCan:d]; };
    _view.tapped = ^(NSDate *d) { [weak simTap:d]; };
    _view.decoration = ^UICalendarViewDecoration *(NSDate *d) {
      UICalendarView *me = weak;
      return [me.delegate respondsToSelector:@selector(calendarView:decorationForDateComponents:)] ? [me.delegate calendarView:me decorationForDateComponents:[me simParts:d]] : nil;
    };
    _view.monthChanged = ^(NSDate *from) {
      UICalendarView *me = weak;
      if ([me.delegate respondsToSelector:@selector(calendarView:didChangeVisibleDateComponentsFrom:)]) [me.delegate calendarView:me didChangeVisibleDateComponentsFrom:[me simParts:from]];
    };
  }
  return self;
}
- (NSDateComponents *)simParts:(NSDate *)d {
  NSCalendar *c = _view.dates.calendar;
  NSDateComponents *p = [c components:NSCalendarUnitEra | NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:d];
  p.calendar = c;
  return p;
}
static NSArray<NSDateComponents *> *Selected(UICalendarSelection *s) {
  if ([s isKindOfClass:[UICalendarSelectionMultiDate class]]) return ((UICalendarSelectionMultiDate *)s).selectedDates;
  if ([s isKindOfClass:[UICalendarSelectionSingleDate class]]) { id d = ((UICalendarSelectionSingleDate *)s).selectedDate; return d ? @[ d ] : @[]; }
  return @[];
}
- (NSDateComponents *)simWeek:(NSDate *)d {
  NSCalendar *c = _view.dates.calendar;
  NSDateComponents *p = [c components:NSCalendarUnitYearForWeekOfYear | NSCalendarUnitWeekOfYear fromDate:d];
  p.calendar = c;
  return p;
}
- (NSDateComponents *)simFind:(NSDate *)d {
  if ([_selectionBehavior isKindOfClass:[UICalendarSelectionWeekOfYear class]]) {
    NSDateComponents *w = ((UICalendarSelectionWeekOfYear *)_selectionBehavior).selectedWeekOfYear, *p = w ? [self simWeek:d] : nil;
    return w && w.weekOfYear == p.weekOfYear && w.yearForWeekOfYear == p.yearForWeekOfYear ? w : nil;
  }
  NSArray *all = Selected(_selectionBehavior);
  if (!all.count) return nil;
  NSDateComponents *p = [self simParts:d];
  for (NSDateComponents *c in all) if (c.day == p.day && c.month == p.month && c.year == p.year) return c;
  return nil;
}
- (BOOL)simCan:(NSDate *)d {
  id s = _selectionBehavior;
  if ([s isKindOfClass:[UICalendarSelectionSingleDate class]]) {
    id<UICalendarSelectionSingleDateDelegate> g = [s delegate];
    return ![g respondsToSelector:@selector(dateSelection:canSelectDate:)] || [g dateSelection:s canSelectDate:[self simParts:d]];
  }
  if ([s isKindOfClass:[UICalendarSelectionMultiDate class]]) {
    id<UICalendarSelectionMultiDateDelegate> g = [s delegate];
    return ![g respondsToSelector:@selector(multiDateSelection:canSelectDate:)] || [g multiDateSelection:s canSelectDate:[self simParts:d]];
  }
  if ([s isKindOfClass:[UICalendarSelectionWeekOfYear class]]) {
    id<UICalendarSelectionWeekOfYearDelegate> g = [s delegate];
    return ![g respondsToSelector:@selector(weekOfYearSelection:canSelectWeekOfYear:)] || [g weekOfYearSelection:s canSelectWeekOfYear:[self simWeek:d]];
  }
  return YES;
}
- (void)simTap:(NSDate *)d {
  id s = _selectionBehavior;
  NSDateComponents *p = [self simParts:d], *old = [self simFind:d];
  if ([s isKindOfClass:[UICalendarSelectionSingleDate class]]) {
    if (old) return;
    ((UICalendarSelectionSingleDate *)s).selectedDate = p;
    [((UICalendarSelectionSingleDate *)s).delegate dateSelection:s didSelectDate:p];
  } else if ([s isKindOfClass:[UICalendarSelectionWeekOfYear class]]) {
    if (old) return;
    p = [self simWeek:d];
    ((UICalendarSelectionWeekOfYear *)s).selectedWeekOfYear = p;
    [((UICalendarSelectionWeekOfYear *)s).delegate weekOfYearSelection:s didSelectWeekOfYear:p];
  } else if ([s isKindOfClass:[UICalendarSelectionMultiDate class]]) {
    UICalendarSelectionMultiDate *m = s;
    id<UICalendarSelectionMultiDateDelegate> g = m.delegate;
    if (old && [g respondsToSelector:@selector(multiDateSelection:canDeselectDate:)] && ![g multiDateSelection:m canDeselectDate:old]) return;
    NSMutableArray *all = [m.selectedDates mutableCopy];
    if (old) [all removeObjectIdenticalTo:old]; else [all addObject:p];
    // As in iOS, a date still counts as selected while its removal is told.
    if (old) [g multiDateSelection:m didDeselectDate:old];
    m.selectedDates = all;
    if (!old) [g multiDateSelection:m didSelectDate:p];
  }
}
- (void)setDelegate:(id<UICalendarViewDelegate>)d { _delegate = d; [_view refresh]; }
- (void)setSelectionBehavior:(UICalendarSelection *)s {
  _selectionBehavior.simChanged = nil;
  _selectionBehavior = s;
  __weak SIMMonthView *v = _view;
  s.simChanged = ^{ [v refresh]; };
  [_view refresh];
}
- (void)simDatesChanged { _view.dates = [[SIMDates alloc] initWithCalendar:_calendar locale:_locale timeZone:_timeZone]; }
- (void)setCalendar:(NSCalendar *)c { _calendar = [c copy]; [self simDatesChanged]; }
- (void)setLocale:(NSLocale *)l { _locale = l; [self simDatesChanged]; }
- (void)setTimeZone:(NSTimeZone *)z { _timeZone = z; [self simDatesChanged]; }
- (void)setWantsDateDecorations:(BOOL)w { _wantsDateDecorations = _view.decorated = w; [_view refresh]; [self invalidateIntrinsicContentSize]; }
- (NSDateComponents *)visibleDateComponents { return [self simParts:_view.month]; }
- (UIFontDescriptorSystemDesign)fontDesign { return _view.design ?: UIFontDescriptorSystemDesignDefault; }
- (void)setFontDesign:(UIFontDescriptorSystemDesign)d { _view.design = d; }
- (void)setVisibleDateComponents:(NSDateComponents *)c { [self setVisibleDateComponents:c animated:NO]; }
- (void)setVisibleDateComponents:(NSDateComponents *)c animated:(BOOL)a {
  NSDateComponents *p = [NSDateComponents new];
  p.year = c.year; p.month = c.month; p.day = 1;
  void (^told)(NSDate *) = _view.monthChanged;
  _view.monthChanged = nil;
  [_view showMonth:[_view.dates dateFrom:p] animated:a];
  _view.monthChanged = told;
}
- (void)setAvailableDateRange:(id)r {
  _availableDateRange = [r copy];
  _view.first = [r valueForKey:@"startDate"]; _view.last = [r valueForKey:@"endDate"];
}
- (void)reloadDecorationsForDateComponents:(NSArray *)d animated:(BOOL)a { [_view refresh]; }
- (CGSize)simSize:(CGFloat)w { return CGSizeMake(320, SIMMonthHeight(w) + (!_wantsDateDecorations ? 0 : w >= kWidest && w <= 10000 ? 123 : 374.0 / 3)); }
- (CGSize)intrinsicContentSize { return [self simSize:self.bounds.size.width]; }
- (CGSize)sizeThatFits:(CGSize)s { return [self simSize:s.width]; }
- (void)setBounds:(CGRect)b { BOOL wider = b.size.width != self.bounds.size.width; [super setBounds:b]; if (wider) [self invalidateIntrinsicContentSize]; }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUICalendarView]; }]; }
- (void)simPlaceUICalendarView { [super layoutSubviews]; _view.frame = SIMMonthFrame(self.bounds); }
@end
