// Wheels. Each column is a scroll view whose rows sit on a drum seen from the front; its size and spacing are measured on iOS 18.0.
#import "UIKitPrivate.h"
#import "UIPickerPrivate.h"

static BOOL Now(void) { return SIMSystemVersion() >= 26; }

@interface _UIPickerColumn : UIScrollView <UIScrollViewDelegate>
@property(nonatomic) CGFloat rowHeight;
@property(nonatomic) NSInteger rows, chosen;
@property(nonatomic, copy) UIView * (^make)(NSInteger row, UIView *old);
@property(nonatomic, copy) CGFloat (^faint)(NSInteger row);
@property(nonatomic, copy) void (^picked)(NSInteger row);
@property(nonatomic) NSTextAlignment align;
@property(nonatomic) CGFloat inset;
@end
@interface UIPickerView (SIMComponents)
- (NSInteger)simComponentOf:(UIView *)column;
@end
@implementation _UIPickerColumn { NSInteger _wanted; NSMutableDictionary<NSNumber *, UIView *> *_shown; NSMutableArray<UIView *> *_spare; BOOL _placed; NSInteger _told; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _shown = [NSMutableDictionary new]; _spare = [NSMutableArray new];
    _align = NSTextAlignmentCenter;
    self.showsVerticalScrollIndicator = NO;
    self.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.decelerationRate = UIScrollViewDecelerationRateNormal;  // measured on iOS 18.0 and 27.2
    self.alwaysBounceVertical = YES;
    self.delegate = self;
    [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(simTap:)]];
  }
  return self;
}
- (CGFloat)simGap { return (self.bounds.size.height - _rowHeight) / 2; }
- (void)setBounds:(CGRect)b { [super setBounds:b]; [self setNeedsLayout]; }
- (void)reload {
  for (UIView *v in _shown.allValues) [v removeFromSuperview];
  [_shown removeAllObjects]; [_spare removeAllObjects];
  _chosen = MAX(0, MIN(_rows - 1, _wanted));
  _placed = NO;
  [self setNeedsLayout];
}
- (void)choose:(NSInteger)row animated:(BOOL)a {
  _wanted = row;  // perhaps one of the rows that come later
  _chosen = _told = MAX(0, MIN(_rows - 1, row));
  if (!_placed) return;
  [self setContentOffset:CGPointMake(0, _chosen * _rowHeight - self.simGap) animated:a];
}
- (void)layoutSubviews {
  CGFloat gap = self.simGap;
  if (!_placed || self.contentInset.top != gap) {
    _placed = YES;
    self.contentSize = CGSizeMake(self.bounds.size.width, _rows * _rowHeight);
    self.contentInset = UIEdgeInsetsMake(gap, 0, gap, 0);
    self.contentOffset = CGPointMake(0, _chosen * _rowHeight - gap);
  }
  [super layoutSubviews];
  double at = (self.contentOffset.y + gap) / _rowHeight, middle = CGRectGetMidY(self.bounds);
  NSInteger from = MAX(0, (NSInteger)ceil(at - 5 * 32 / _rowHeight)), to = MIN(_rows - 1, (NSInteger)floor(at + 5 * 32 / _rowHeight));
  for (NSNumber *n in _shown.allKeys) if (n.integerValue < from || n.integerValue > to) { [_spare addObject:_shown[n]]; [_shown[n] removeFromSuperview]; [_shown removeObjectForKey:n]; }
  [UIView performWithoutAnimation:^{
    for (NSInteger i = from; i <= to; i++) {
      UIView *v = self->_shown[@(i)];
      if (!v) {
        UIView *old = self->_spare.lastObject;
        if (old) [self->_spare removeLastObject];
        v = self.make(i, old);
        self->_shown[@(i)] = v;
        [self addSubview:v];
      }
      BOOL chosen = fabs(i - at) < 0.5;
      BOOL text = [v isKindOfClass:[UILabel class]];
      CGFloat w = self.bounds.size.width, k = text && !chosen ? 0.9 : 1;
      CGSize s = text ? [v sizeThatFits:CGSizeMake(10000, 10000)] : CGSizeMake(w, self->_rowHeight);
      if (text) s.width = MIN(s.width, w);
      CGFloat x = self->_align == NSTextAlignmentRight ? w - self->_inset - 28 + (28 - s.width / 2) * k : self->_align == NSTextAlignmentLeft ? self->_inset + s.width * k / 2 : w / 2;
      // The eye is in front of the middle of the whole picker.
      CGFloat eye = self.superview.bounds.size.width / 2 - self.frame.origin.x;
      v.layer.transform = CATransform3DIdentity;
      v.bounds = (CGRect){CGPointZero, s};
      v.center = CGPointMake(x, middle);
      SrWheelRow drum;
      v.hidden = !sr_wheel_row(i - at, self->_rowHeight, self.bounds.size.height, x - eye, k, &drum);
      if (v.hidden) continue;
      CATransform3D turned;
      memcpy(&turned, &drum.transform, sizeof turned);
      v.layer.transform = turned;
      v.alpha = chosen ? (Now() ? 1 : 0.79) : (self->_faint ? self->_faint(i) : 0.36) * drum.opacity;
    }
  }];
}
- (void)scrollViewWillEndDragging:(UIScrollView *)s withVelocity:(CGPoint)v targetContentOffset:(inout CGPoint *)to {
  double row = MAX(0, MIN(_rows - 1, round((to->y + self.simGap) / _rowHeight)));
  to->y = row * _rowHeight - self.simGap;
}
- (CGFloat)simStiffWithin { return _rowHeight; }
- (void)simStopped {
  _wanted = _chosen = MAX(0, MIN(_rows - 1, (NSInteger)round((self.contentOffset.y + self.simGap) / _rowHeight)));
  if (_chosen == _told) return;
  _told = _chosen;
  if (_picked) _picked(_chosen);
}
- (void)scrollViewDidEndDragging:(UIScrollView *)s willDecelerate:(BOOL)d { if (!d) [self simStopped]; }
- (void)scrollViewDidEndDecelerating:(UIScrollView *)s { [self simStopped]; }
- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)s { [self simStopped]; }
- (void)simTap:(UITapGestureRecognizer *)t {
  double off = sr_wheel_rows_at([t locationInView:self].y - CGRectGetMidY(self.bounds), _rowHeight, self.bounds.size.height);
  if (!isfinite(off)) return;
  NSInteger row = _chosen + (NSInteger)round(off);
  if (row < 0 || row >= _rows || row == _chosen) return;
  [self setContentOffset:CGPointMake(0, row * _rowHeight - self.simGap) animated:YES];
}
- (UIView *)rowView:(NSInteger)r { return _shown[@(r)]; }
- (NSString *)simAccessibilityRole { return @"slider"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)accessibilityValue { return [NSString stringWithFormat:@"%ld", (long)_chosen]; }
- (NSString *)simSaid:(BOOL)hint {
  UIPickerView *p = (id)self.superview;
  while (p && ![p isKindOfClass:[UIPickerView class]]) p = (id)p.superview;
  NSInteger i = p ? [p simComponentOf:self] : NSNotFound;
  id<UIPickerViewAccessibilityDelegate> d = (id)p.delegate;
  if (i == NSNotFound) return nil;
  if (hint) return [d respondsToSelector:@selector(pickerView:accessibilityHintForComponent:)] ? [d pickerView:p accessibilityHintForComponent:i] : nil;
  return [d respondsToSelector:@selector(pickerView:accessibilityLabelForComponent:)] ? [d pickerView:p accessibilityLabelForComponent:i] : nil;
}
- (NSString *)accessibilityLabel { return super.accessibilityLabel ?: [self simSaid:NO]; }
- (NSString *)accessibilityHint { return super.accessibilityHint ?: [self simSaid:YES]; }
- (NSString *)simTestDetails {  // a test asks for the row's words
  UIView *v = _shown[@(_chosen)];
  NSString *words = [v isKindOfClass:[UILabel class]] ? ((UILabel *)v).text : v.accessibilityLabel;
  return words ? [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:@{@"value" : words} options:0 error:NULL] encoding:NSUTF8StringEncoding] : nil;
}
- (NSArray *)simAccessibilityChildren { return @[]; }
- (CGRect)simAccessibilityRect { return CGRectInset(self.bounds, 0, -37.5); }  // the drum reaches past what shows of it
@end

@implementation UIPickerView { UIView *_band; NSMutableArray<_UIPickerColumn *> *_columns; BOOL _loaded; }
- (instancetype)initWithFrame:(CGRect)f {
  if (f.size.width == 0 && f.size.height == 0) f.size = CGSizeMake(320, 216);
  if ((self = [super initWithFrame:f])) [self simSetUp];
  return self;
}
- (instancetype)initWithCoder:(NSCoder *)c { if ((self = [super initWithCoder:c])) [self simSetUp]; return self; }
- (NSInteger)simComponentOf:(UIView *)column { return (NSInteger)[_columns indexOfObjectIdenticalTo:column]; }
- (void)simSetUp {
  _columns = [NSMutableArray new];
  self.clipsToBounds = YES;
  _band = [UIView new];
  _band.userInteractionEnabled = NO;
  _band.layer.cornerRadius = 8;
  _band.layer.cornerCurve = Now() ? kCACornerCurveCircular : kCACornerCurveContinuous;
  _band.backgroundColor = UIColor.quaternarySystemFillColor;
  [self addSubview:_band];
}
- (void)setDataSource:(id<UIPickerViewDataSource>)d { _dataSource = d; _loaded = NO; [self setNeedsLayout]; }
- (void)setDelegate:(id<UIPickerViewDelegate>)d { _delegate = d; _loaded = NO; [self setNeedsLayout]; }
- (SIMPickerStyle)simStyleForComponent:(NSInteger)c { return (SIMPickerStyle){NSTextAlignmentCenter, 0}; }
- (CGFloat)simFaintnessOfRow:(NSInteger)r component:(NSInteger)c { return 0.36; }
- (CGFloat)simBandInset { return 9; }
- (void)simPutOnGlass {
  _band.backgroundColor = [UIColor colorWithDynamicProvider:^(UITraitCollection *t) { return t.userInterfaceStyle == UIUserInterfaceStyleDark ? [UIColor colorWithWhite:1 alpha:0.085] : [UIColor colorWithWhite:0 alpha:0.08]; }];
}
- (UIView *)simViewForRow:(NSInteger)r component:(NSInteger)c old:(UIView *)old {
  id<UIPickerViewDelegate> d = _delegate;
  if ([d respondsToSelector:@selector(pickerView:viewForRow:forComponent:reusingView:)]) return [d pickerView:self viewForRow:r forComponent:c reusingView:old];
  UILabel *l = [old isKindOfClass:[UILabel class]] ? (UILabel *)old : [UILabel new];
  l.font = [UIFont systemFontOfSize:23.5];
  l.textColor = UIColor.labelColor;
  NSAttributedString *rich = [d respondsToSelector:@selector(pickerView:attributedTitleForRow:forComponent:)] ? [d pickerView:self attributedTitleForRow:r forComponent:c] : nil;
  if (rich) l.attributedText = rich;
  else l.text = [d respondsToSelector:@selector(pickerView:titleForRow:forComponent:)] ? [d pickerView:self titleForRow:r forComponent:c] : @"?";
  return l;
}
- (void)simLoad {
  if (_loaded) return;
  _loaded = YES;
  id<UIPickerViewDataSource> s = _dataSource;
  NSInteger n = s ? [s numberOfComponentsInPickerView:self] : 0;
  while (_columns.count > (NSUInteger)n) { [_columns.lastObject removeFromSuperview]; [_columns removeLastObject]; }
  __weak UIPickerView *weak = self;
  while (_columns.count < (NSUInteger)n) {
    _UIPickerColumn *c = [_UIPickerColumn new];
    NSInteger i = _columns.count;
    c.make = ^(NSInteger r, UIView *old) { return [weak simViewForRow:r component:i old:old]; };
    c.faint = ^(NSInteger r) { return weak ? [weak simFaintnessOfRow:r component:i] : 0.36; };
    c.picked = ^(NSInteger r) {
      UIPickerView *me = weak;
      if ([me.delegate respondsToSelector:@selector(pickerView:didSelectRow:inComponent:)]) [me.delegate pickerView:me didSelectRow:r inComponent:i];
    };
    [_columns addObject:c];
    [self addSubview:c];
  }
  for (NSInteger i = 0; i < n; i++) [self simReload:i];
}
/// Apps select a row before they have all their rows, and count on the picker asking again when it is shown (IQDropDownTextField).
- (void)didMoveToWindow {
  [super didMoveToWindow];
  if (self.window) { _loaded = NO; [self setNeedsLayout]; }
}
- (void)simReload:(NSInteger)i {
  _UIPickerColumn *c = _columns[i];
  c.rows = [_dataSource pickerView:self numberOfRowsInComponent:i];
  c.rowHeight = [_delegate respondsToSelector:@selector(pickerView:rowHeightForComponent:)] ? [_delegate pickerView:self rowHeightForComponent:i] : 32;
  SIMPickerStyle s = [self simStyleForComponent:i];
  c.align = s.align; c.inset = s.inset;
  [c reload];
}
- (void)layoutSubviews {
  [super layoutSubviews];
  [self simLoad];
  CGRect b = self.bounds;
  NSInteger n = _columns.count;
  CGFloat width[MAX(1, n)], total = 5 * (n - 1);
  BOOL asked = [_delegate respondsToSelector:@selector(pickerView:widthForComponent:)];
  for (NSInteger i = 0; i < n; i++) total += width[i] = asked ? [_delegate pickerView:self widthForComponent:i] : floor((b.size.width - 18 - 5 * (n - 1)) / n);
  CGFloat x = ceil((b.size.width - total) / 2), tallest = 32;
  for (NSInteger i = 0; i < n; i++) { _columns[i].frame = CGRectMake(x, 0, width[i], b.size.height); x += width[i] + 5; tallest = MAX(tallest, _columns[i].rowHeight); }
  _band.frame = CGRectMake(self.simBandInset, (b.size.height - tallest - 2) / 2, b.size.width - 2 * self.simBandInset, tallest + 2);
  if (Now()) { _band.layer.cornerRadius = _band.bounds.size.height / 2; if (self.subviews.lastObject != _band) [self bringSubviewToFront:_band]; }  // a capsule over the text
}
- (CGSize)intrinsicContentSize { return CGSizeMake(320, 216); }
- (CGSize)sizeThatFits:(CGSize)s { return self.intrinsicContentSize; }
- (NSInteger)numberOfComponents { [self simLoad]; return _columns.count; }
/// Apps also choose rows before the picker has its data source. Nothing happens then.
- (BOOL)simHas:(NSInteger)c { return c >= 0 && c < (NSInteger)_columns.count; }
- (NSInteger)numberOfRowsInComponent:(NSInteger)c { [self simLoad]; return [self simHas:c] ? _columns[c].rows : 0; }
- (CGSize)rowSizeForComponent:(NSInteger)c { [self layoutIfNeeded]; return CGSizeMake(_columns[c].bounds.size.width, _columns[c].rowHeight); }
- (UIView *)viewForRow:(NSInteger)r forComponent:(NSInteger)c { [self simLoad]; return [_columns[c] rowView:r]; }
- (void)reloadAllComponents { _loaded = NO; [self simLoad]; [self setNeedsLayout]; }
- (void)reloadComponent:(NSInteger)c { [self simLoad]; if ([self simHas:c]) [self simReload:c]; [self setNeedsLayout]; }
- (void)selectRow:(NSInteger)r inComponent:(NSInteger)c animated:(BOOL)a { [self simLoad]; if ([self simHas:c]) [_columns[c] choose:r animated:a]; }
- (NSInteger)selectedRowInComponent:(NSInteger)c { [self simLoad]; return [self simHas:c] && _columns[c].rows ? _columns[c].chosen : -1; }
@end
