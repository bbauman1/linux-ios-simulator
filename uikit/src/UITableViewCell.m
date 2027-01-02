#import "UIKitPrivate.h"
#import "SIMNib.h"
#import "SIMSwipe.h"

// Fills the content view with whatever the configuration makes, reusing it when it can.
UIView<UIContentView> *SIMInstallContent(UIView<UIContentView> *old, id<UIContentConfiguration> c, UIView *into) {
  if (c && old && [(id)old.configuration isKindOfClass:[(id)c class]]) { old.configuration = c; return old; }
  [old removeFromSuperview];
  UIView<UIContentView> *v = [c makeContentView];
  if (!v) return nil;
  v.frame = into.bounds;
  v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [into insertSubview:v atIndex:0];
  return v;
}
CGFloat SIMFitHeight(UIView *v, CGFloat w) {
  if ([v isKindOfClass:[UIListContentView class]]) return [v sizeThatFits:CGSizeMake(w, 0)].height;
  return [v systemLayoutSizeFittingSize:CGSizeMake(w, 0) withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
}

static BOOL Now(void) { return SIMSystemVersion() >= 26; }
static CGFloat Margin(void) { return Now() ? 16 : 20; }  // of the text; separators and accessories always use 20
// Extra space above and below a grouped header's text at the accessibility sizes: measured at the second one, scaled for the rest.
static UIEdgeInsets HeaderExtra(UIFont *f) {
  if (!SIMAccessibilitySizes()) return UIEdgeInsetsZero;
  CGFloat k = Now() ? (f.pointSize - 17) / 16 : (f.pointSize - 13) / 14;
  return Now() ? UIEdgeInsetsMake(21 * k, 0, 4.67 * k, 0) : UIEdgeInsetsMake(24.75 * k, 0, 4.35 * k, 0);
}
static CGFloat SeparatorRoom(void) { return Now() || SIMAccessibilitySizes() ? 1 : 1 / UIScreen.mainScreen.scale; }

// What a cell draws behind its content.
@interface UISystemBackgroundView : UIView
@end
@implementation UISystemBackgroundView
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    UIView *v = [[UIView alloc] initWithFrame:self.bounds];
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:v];
  }
  return self;
}
@end
@interface _UITableViewCellAccessory : UIImageView
@end
@implementation _UITableViewCellAccessory
- (NSString *)simAccessibilityRole { return @"button"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
@end
static NSString *SIMNamed(NSString *does, UITableViewCell *c) { NSString *t = SIMFirstText(c.contentView); return t.length ? [NSString stringWithFormat:@"%@ %@", does, t] : does; }
@interface UITableViewCellEditControl : UIControl
@end
@implementation UITableViewCellEditControl
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)simAccessibilityRole { return @"button"; }
- (NSString *)accessibilityLabel {
  UITableViewCell *c = (id)self.superview;
  if (c.simPicks) return c.selected ? @"Selected" : @"Not selected";
  return SIMNamed(c.simEditStyle == UITableViewCellEditingStyleInsert ? @"Insert" : @"Remove", c);
}
@end
// The three lines at the end of a row that can be moved.
@interface UITableViewCellReorderControl : UIView
@property(nonatomic, copy) void (^moved)(UITouch *touch);
@end
@implementation UITableViewCellReorderControl
- (NSString *)accessibilityLabel { return SIMNamed(@"Reorder", (id)self.superview); }
- (CGRect)simAccessibilityRect { return CGRectMake(7.5, 0, 27, self.bounds.size.height); }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, YES); }
- (NSString *)simAccessibilityRole { return @"button"; }
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { _moved([t anyObject]); }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e { _moved([t anyObject]); }
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e { _moved([t anyObject]); }
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { _moved([t anyObject]); }
@end
static const CGFloat kEditIndent = 40, kReorder = 42;  // the indent, and where the controls are, measured on iOS 18
static UIFont *HeaderFont(void) { return [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline].pointSize weight:UIFontWeightSemibold]; }
@interface UITableViewCellContentView : UIView
@end
@implementation UITableViewCellContentView
@end
@interface _UITableViewCellSeparatorView : UIView
@end
@implementation _UITableViewCellSeparatorView
@end

// New text moves the cell's other labels.
@interface UITableViewLabel : UILabel
@end
@implementation UITableViewLabel
- (void)invalidateIntrinsicContentSize {
  [super invalidateIntrinsicContentSize];
  UIView *v = self.superview;
  while (v && ![v isKindOfClass:[UITableViewCell class]]) v = v.superview;
  [v setNeedsLayout];
}
@end

@implementation UITableViewCell { BOOL _wrapped, _stale; UIView *_plate;
  UITableViewCellStyle _style;
  UILabel *_text, *_detail; UIImageView *_image;
  UIView<UIContentView> *_content;
  _UITableViewCellSeparatorView *_separator, *_topSeparator;
  UISystemBackgroundView *_system;
  UIView *_accessory, *_defaultSelected;
  UISwipeActionPullView *_pull;
  BOOL _hasInset;
  UITableViewCellEditControl *_control; UIImageView *_controlImage; UITableViewCellReorderControl *_grip;
}
- (void)setSimReuse:(NSString *)i { _reuseIdentifier = [i copy]; }
- (NSString *)simReuse { return _reuseIdentifier; }
- (instancetype)initWithCoder:(NSCoder *)coder {
  SEL s = @selector(initWithStyle:reuseIdentifier:);
  self = ((id(*)(id, SEL, UITableViewCellStyle, id))SIMSystemMethod(self, s))(self, s, [SIMNibCreationValue(coder, @"style") integerValue], [coder decodeObjectForKey:@"reuseIdentifier"]);
  if (self) SIMNibDecode(coder, self);
  return self;
}
- (instancetype)initWithFrame:(CGRect)f { return [self initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil]; }
- (instancetype)initWithStyle:(UITableViewCellStyle)s reuseIdentifier:(NSString *)i {
  if ((self = [super initWithFrame:CGRectMake(0, 0, 320, 44)])) {
    _style = s;
    _stale = _automaticallyUpdatesContentConfiguration = _automaticallyUpdatesBackgroundConfiguration = YES;
    _reuseIdentifier = [i copy];
    _selectionStyle = UITableViewCellSelectionStyleDefault;
    _shouldIndentWhileEditing = _showsReorderControl = YES;
    _indentationWidth = 10;
    _contentView = [[UITableViewCellContentView alloc] initWithFrame:self.bounds];
    CGFloat v = Now() ? 15 : 11;
    _simTextMargin = Margin();
    _contentView.layoutMargins = UIEdgeInsetsMake(v, _simTextMargin, v, _simTextMargin);
    _system = [[UISystemBackgroundView alloc] initWithFrame:self.bounds];
    _system.userInteractionEnabled = NO;
    [self addSubview:_contentView];  // alone until the first layout, as in iOS: libraries move all subviews of a new cell
    _separator = [_UITableViewCellSeparatorView new];
    _topSeparator = [_UITableViewCellSeparatorView new];
    _topSeparator.hidden = YES;
    self.clipsToBounds = YES;
    self.backgroundColor = UIColor.systemBackgroundColor;
  }
  return self;
}
- (void)prepareForReuse { self.simSwipe = 0; self.simActions = nil; [self setHighlighted:NO animated:NO]; [self setSelected:NO animated:NO]; if (_editing) [self setEditing:NO animated:NO]; _stale = YES; }

#pragma mark Editing
- (UITableViewCellEditingStyle)editingStyle { return _simEditStyle; }
- (void)setEditing:(BOOL)e { [self setEditing:e animated:NO]; }
// The table has the animation; what is new here fades in along with it.
- (void)setEditing:(BOOL)e animated:(BOOL)a {
  if (e != _editing) [self setNeedsUpdateConfiguration];
  UITableViewCellStateMask was = self.simState;
  _editing = e;
  [self simStateFrom:was];
  BOOL control = e && (_simPicks || _simEditStyle != UITableViewCellEditingStyleNone), grip = e && _simMoves && _showsReorderControl;
  __weak UITableViewCell *me = self;
  if (control && !_control) {
    _control = [[UITableViewCellEditControl alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];
    _controlImage = [UIImageView new];
    [_control addSubview:_controlImage];
    [_control addTarget:self action:@selector(simEditTapped) forControlEvents:UIControlEventTouchUpInside];
    _control.alpha = 0;
    [UIView performWithoutAnimation:^{ [self addSubview:self->_control]; [self simPlaceEditing:-kEditIndent]; }];
  }
  if (grip && !_grip) {
    _grip = [[UITableViewCellReorderControl alloc] initWithFrame:CGRectMake(0, 0, kReorder, 44)];
    UIImageView *i = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"line.3.horizontal"]];
    i.tintColor = UIColor.tertiaryLabelColor;
    i.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:20];
    [i sizeToFit];
    [_grip addSubview:i];
    _grip.moved = ^(UITouch *t) { UITableViewCell *c = me; [c.simTable simDrag:c by:t]; };
    _grip.alpha = 0;
    [UIView performWithoutAnimation:^{ [self addSubview:self->_grip]; [self simPlaceEditing:0]; }];
  }
  [self simShowControl];
  _control.alpha = control;
  _grip.alpha = grip;
  _control.userInteractionEnabled = control && !_simPicks;
  _grip.userInteractionEnabled = grip;
  [self simMakeAccessory];
  [self.layer setNeedsLayout];
}
- (void)simShowControl {
  if (!_control) return;
  BOOL insert = _simEditStyle == UITableViewCellEditingStyleInsert;
  UIImageSymbolConfiguration *c = [UIImageSymbolConfiguration configurationWithPointSize:22];
  _controlImage.image = [UIImage systemImageNamed:_simPicks ? (_selected ? @"checkmark.circle.fill" : @"circle") : insert ? @"plus.circle.fill" : @"minus.circle.fill"];
  _controlImage.preferredSymbolConfiguration = c;
  _controlImage.tintColor = _simPicks ? (_selected ? nil : UIColor.tertiaryLabelColor) : insert ? UIColor.systemGreenColor : UIColor.systemRedColor;
  [_controlImage sizeToFit];
}
- (void)simEditTapped { [self.simTable simEditTapped:self]; }
- (CGFloat)simIndent { return _editing && _shouldIndentWhileEditing && !_simStaysPut && (_simPicks || _simEditStyle != UITableViewCellEditingStyleNone) ? kEditIndent : 0; }
- (CGFloat)simGripWidth { return _editing && _simMoves && _showsReorderControl ? kReorder : 0; }
- (void)simPlaceEditing:(CGFloat)dx {
  CGFloat h = self.bounds.size.height, w = self.bounds.size.width - _simEdges.left - _simEdges.right;
  _control.frame = CGRectMake(dx + 10, 0, 44, h);
  _controlImage.center = CGPointMake(22, h / 2);
  _grip.frame = CGRectMake(w - kReorder / 2 - 33.5 + dx, 0, kReorder, h);
  _grip.subviews.firstObject.center = CGPointMake(kReorder / 2, h / 2);
}
- (void)setEditingAccessoryType:(UITableViewCellAccessoryType)t { _editingAccessoryType = t; [self simMakeAccessory]; }
- (void)setEditingAccessoryView:(UIView *)v { _editingAccessoryView = v; [self simMakeAccessory]; }

#pragma mark Content
- (UILabel *)textLabel {
  if (!_text) {
    _text = [UITableViewLabel new];
    _text.adjustsFontForContentSizeCategory = YES;
    _text.font = [UIFont preferredFontForTextStyle:_style == UITableViewCellStyleValue2 ? UIFontTextStyleFootnote : UIFontTextStyleBody];
    if (_style == UITableViewCellStyleValue2) _text.textColor = self.tintColor;
    [_contentView addSubview:_text];
    [self.layer setNeedsLayout];
  }
  return _text;
}
- (UILabel *)detailTextLabel {
  if (_style == UITableViewCellStyleDefault) return nil;
  if (!_detail) {
    _detail = [UITableViewLabel new];
    _detail.adjustsFontForContentSizeCategory = YES;
    _detail.font = [UIFont preferredFontForTextStyle:_style == UITableViewCellStyleSubtitle ? UIFontTextStyleCaption1 : _style == UITableViewCellStyleValue2 ? UIFontTextStyleFootnote : UIFontTextStyleBody];
    _detail.textColor = _style == UITableViewCellStyleValue1 ? UIColor.secondaryLabelColor : UIColor.labelColor;
    [_contentView addSubview:_detail];
    [self.layer setNeedsLayout];
  }
  return _detail;
}
- (UIImageView *)imageView {
  if (!_image) { _image = [UIImageView new]; [_contentView addSubview:_image]; [self.layer setNeedsLayout]; }
  return _image;
}
- (UIListContentConfiguration *)defaultContentConfiguration {
  UIListContentConfiguration *c = [self simUsualConfiguration];
  if (SIMIsPad()) { NSDirectionalEdgeInsets m = c.directionalLayoutMargins; m.leading = m.trailing = _simTextMargin; c.directionalLayoutMargins = m; }
  return c;
}
- (UIListContentConfiguration *)simUsualConfiguration {
  switch (_style) {
    case UITableViewCellStyleSubtitle: {
      // Measured: looser than a subtitle configuration that an app makes itself.
      UIListContentConfiguration *c = [UIListContentConfiguration cellConfiguration];
      c.secondaryTextProperties.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption1];
      c.secondaryTextProperties.color = UIColor.labelColor;
      return c;
    }
    case UITableViewCellStyleValue1: case UITableViewCellStyleValue2: return [UIListContentConfiguration valueCellConfiguration];
    default: return [UIListContentConfiguration cellConfiguration];
  }
}
- (id<UIContentConfiguration>)contentConfiguration { return _content.configuration; }
- (void)setContentConfiguration:(id<UIContentConfiguration>)c {
  if (_automaticallyUpdatesContentConfiguration) c = SIMUpdatedContent(c, self.configurationState);
  _content = SIMInstallContent(_content, c, _contentView);
  [_text removeFromSuperview]; [_detail removeFromSuperview]; [_image removeFromSuperview];
  _text = _detail = nil; _image = nil;
  [self.layer setNeedsLayout];
}
- (void)setAccessoryType:(UITableViewCellAccessoryType)t {
  if (t == _accessoryType) return;
  _accessoryType = t;
  [self simMakeAccessory];
}
- (void)setAccessoryView:(UIView *)v { _accessoryView = v; [self simMakeAccessory]; }
- (void)simMakeAccessory {
  [_accessory removeFromSuperview];
  UITableViewCellAccessoryType type = _editing ? _editingAccessoryType : _accessoryType;
  _accessory = _editing ? _editingAccessoryView : _accessoryView;
  BOOL detail = type == UITableViewCellAccessoryDetailButton || type == UITableViewCellAccessoryDetailDisclosureButton;
  if (!_accessory && type != UITableViewCellAccessoryNone) {
    NSString *n = detail ? @"info.circle" : type == UITableViewCellAccessoryCheckmark ? @"checkmark" : @"chevron.forward";
    UIImageView *v = [[_UITableViewCellAccessory alloc] initWithImage:[UIImage systemImageNamed:n]];
    v.accessibilityLabel = [n hasPrefix:@"chevron"] ? @"chevron" : n;
    v.preferredSymbolConfiguration = detail ? [UIImageSymbolConfiguration configurationWithPointSize:22]
        : [UIImageSymbolConfiguration configurationWithPointSize:type == UITableViewCellAccessoryCheckmark ? 17 : 14 weight:UIImageSymbolWeightSemibold];
    if (type == UITableViewCellAccessoryDisclosureIndicator) v.tintColor = UIColor.tertiaryLabelColor;
    [v sizeToFit];
    if (type == UITableViewCellAccessoryDisclosureIndicator) v.bounds = CGRectMake(0, 0, 31.0 / 3, 14);
    if (detail) {
      UIControl *c = [[UIControl alloc] initWithFrame:v.bounds];
      [c addSubview:v];
      [c addTarget:self action:@selector(simDetail) forControlEvents:UIControlEventTouchUpInside];
      c.isAccessibilityElement = YES;
      c.accessibilityLabel = @"More Info";
      _accessory = c;
    } else _accessory = v;
  }
  if (_accessory) { if (CGSizeEqualToSize(_accessory.bounds.size, CGSizeZero)) [_accessory sizeToFit]; [self addSubview:_accessory]; }
  [self.layer setNeedsLayout];
}
- (void)simDetail { [self.simTable simAccessoryTapped:self]; }

#pragma mark Layout
- (void)setSimTextMargin:(CGFloat)m {
  if (m == _simTextMargin) return;
  _simTextMargin = m;
  UIEdgeInsets i = _contentView.simOwnMargins;
  i.left = i.right = m;
  _contentView.layoutMargins = i;
  [self.layer setNeedsLayout];
}
- (void)setSimEdges:(UIEdgeInsets)e { if (UIEdgeInsetsEqualToEdgeInsets(e, _simEdges)) return; _simEdges = e; [self.layer setNeedsLayout]; }
- (void)setSimEndRoom:(CGFloat)r { if (r == _simEndRoom) return; _simEndRoom = r; [self.layer setNeedsLayout]; }
- (void)setIndentationLevel:(NSInteger)l { if (l == _indentationLevel) return; _indentationLevel = l; [self.layer setNeedsLayout]; }
- (void)setIndentationWidth:(CGFloat)w { _indentationWidth = w; [self.layer setNeedsLayout]; }
- (CGFloat)simContentWidth:(CGFloat)w { CGFloat g = [self simGripWidth]; w -= [self simIndent] + g + _simEndRoom + (_content ? _indentationLevel * _indentationWidth : 0); return _accessory ? w - (g > 0 ? 8 : 20) - _accessory.bounds.size.width : g > 0 ? w - 8 : w; }
// Measured on iOS 18.0 at the second accessibility size, where it is 20.67 points above and below; the other sizes are scaled from it.
- (CGFloat)simLargeMargin { return _text.font.pointSize * 62 / 99; }
- (void)simWrap {
  if (_wrapped || !SIMAccessibilitySizes()) return;
  _wrapped = YES;
  if (_text.numberOfLines == 1) _text.numberOfLines = 0;
  if (_detail.numberOfLines == 1) _detail.numberOfLines = 0;
}
- (CGFloat)simOwnHeight:(CGFloat)w {
  if (!_contentView.constraints.count) return 0;
  for (UIView *v in _contentView.subviews)
    if (v != _text && v != _detail && v != _image && !v.translatesAutoresizingMaskIntoConstraints) return SIMFitHeight(_contentView, w);
  return 0;
}
// A row asks the cell, which may have its own answer to either of these. Constraints count more than sizeThatFits:.
- (CGFloat)simHeightForWidth:(CGFloat)w {
  CGFloat h = [self systemLayoutSizeFittingSize:CGSizeMake(w, 0) withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
  return h > 0 && isfinite(h) ? SIMCeilToPixel(h) : [self simFittingHeight:w];
}
- (CGSize)systemLayoutSizeFittingSize:(CGSize)s { return [self systemLayoutSizeFittingSize:s withHorizontalFittingPriority:UILayoutPriorityFittingSizeLevel verticalFittingPriority:UILayoutPriorityFittingSizeLevel]; }
- (CGSize)systemLayoutSizeFittingSize:(CGSize)s withHorizontalFittingPriority:(UILayoutPriority)x verticalFittingPriority:(UILayoutPriority)y {
  CGFloat w = s.width > 0 ? s.width : self.bounds.size.width;
  if (_content || _contentView.constraints.count) return CGSizeMake(w, [self simFittingHeight:w]);
  if (!self.window && self.bounds.size.width != w) {  // such answers often look at the width of the content
    CGRect b = self.bounds, c = self.contentView.frame;
    b.size.width = w; self.bounds = b;
    c.size.width = [self simContentWidth:w]; self.contentView.frame = c;
  }
  return CGSizeMake(w, [self sizeThatFits:CGSizeMake(w, 0)].height);
}
- (CGSize)sizeThatFits:(CGSize)s {
  CGFloat w = s.width > 0 && isfinite(s.width) ? s.width : self.bounds.size.width;
  return CGSizeMake(w, [self simFittingHeight:w]);
}
- (CGFloat)simFittingHeight:(CGFloat)w {
  [self simUpdateConfiguration];
  [self simWrap];
  CGFloat least = Now() ? 52 : 44, cw = [self simContentWidth:w], h = 0;
  if (_content) h = SIMFitHeight(_content, cw);
  else if (_text || _detail || _image) {
    CGFloat picture = _image ? _image.intrinsicContentSize.width : 0;
    CGSize room = CGSizeMake(MAX(1, cw - 2 * _simTextMargin - _indentationLevel * _indentationWidth - (picture > 0 ? picture + 16 : 0)), 0);
    CGFloat t = [_text sizeThatFits:room].height, d = [_detail sizeThatFits:room].height;
    if (SIMAccessibilitySizes()) return MAX(least, round(t + d + 2 * [self simLargeMargin]));  // whole points on every screen, with the separator inside
    else h = (_style == UITableViewCellStyleSubtitle && d > 0 ? t + d + 3 : MAX(t, d)) + 22;
    // An app's own views, held by constraints beside these labels, count too. They decide alone where the labels are empty.
    CGFloat own = [self simOwnHeight:cw];
    if (own > 0 && t <= 0 && d <= 0 && !_image) { h = own; least = 0; }
    else h = MAX(h, own);
  } else if (_contentView.subviews.count) { h = SIMFitHeight(_contentView, cw); if (h > 0) least = 0; }  // an app's own views decide alone
  // Cells laid out the old way have room for the separator inside their 44 points.
  if (!_content && (_text || _detail || _image)) least -= SeparatorRoom();
  return SIMCeilToPixel(MAX(least, h) + (self.simTable.separatorStyle == UITableViewCellSeparatorStyleNone ? 0 : SeparatorRoom()));
}
- (void)setSeparatorInset:(UIEdgeInsets)i { _separatorInset = i; _hasInset = YES; [self.layer setNeedsLayout]; }
- (void)setSimTopSeparator:(BOOL)t { _topSeparator.hidden = !t; }
- (BOOL)simTopSeparator { return !_topSeparator.hidden; }
- (void)setSimSeparatorHidden:(BOOL)h { _simSeparatorHidden = h; _separator.hidden = h; }
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUITableViewCell]; }]; }
- (void)simAddOwnViews {
  if (_system.superview) return;
  NSUInteger at = 0;
  for (UIView *v in self.subviews) { if (v != _backgroundView && v != _pull && v != _plate) break; at++; }
  [self insertSubview:_system atIndex:at];
  [self addSubview:_topSeparator];
  [self addSubview:_separator];
}
- (void)simPlaceUITableViewCell {
  [self simAddOwnViews];
  [self simUpdateConfiguration];
  [super layoutSubviews];
  CGRect b = self.bounds;
  SIMPlaceBackground(_plate, _backgroundConfiguration, CGRectOffset(b, -_simSwipe, 0));
  CGFloat w = b.size.width, h = b.size.height, dx = -_simSwipe, k = UIScreen.mainScreen.scale;
#define PX(v) (round((v) * k) / k)
  _backgroundView.frame = CGRectOffset(b, dx, 0);
  UIView *sel = self.simSelectedView ?: _defaultSelected;
  sel.frame = CGRectOffset(b, dx, 0);
  _system.frame = CGRectOffset(b, dx, 0);
  // The backgrounds and the end of the line reach the edges, everything else stays clear of them.
  w -= _simEdges.left + _simEdges.right; dx += _simEdges.left;
  CGFloat cw = [self simContentWidth:w];
  CGFloat level = _indentationLevel * _indentationWidth, ind = [self simIndent] + (_content ? level : 0), grip = [self simGripWidth];
  _contentView.frame = CGRectMake(dx + ind, 0, cw, Now() || _separator.hidden ? h : h - SeparatorRoom());
  CGSize a = _accessory.bounds.size;
  _accessory.frame = CGRectMake(PX(w - _simEndRoom - (grip > 0 ? grip + 8 : SIMIsPad() ? _simTextMargin : 20) - a.width + dx), PX((h - a.height) / 2), a.width, a.height);
  CGFloat left = _simTextMargin, m = left;
  if ([_content isKindOfClass:[UIListContentView class]]) left = ((UIListContentView *)_content).simTextLeading;
  if (!_content && (_text || _detail || _image)) {
    CGSize i = _image ? _image.intrinsicContentSize : CGSizeZero, t = _text ? _text.intrinsicContentSize : CGSizeZero, d = _detail ? _detail.intrinsicContentSize : CGSizeZero;
    left += level;
    if (i.height > h && h > 0) i = CGSizeMake(PX(i.width * h / i.height), h);  // a larger picture shrinks to the row
    if (i.width > 0) { _image.frame = CGRectMake(left, PX((h - i.height) / 2), i.width, i.height); left += i.width + 16; }
    CGFloat room = MAX(0, cw - left - m);
    if (SIMAccessibilitySizes()) {  // one under the other, over as many lines as they need
      t = [_text sizeThatFits:CGSizeMake(room, 0)]; d = _detail ? [_detail sizeThatFits:CGSizeMake(room, 0)] : CGSizeZero;
      CGFloat y = ceil((h - t.height - d.height) / 2);
      _text.frame = CGRectMake(left, y, MIN(room, t.width), t.height);
      _detail.frame = CGRectMake(left, y + t.height, MIN(room, d.width), d.height);
    } else if (_style == UITableViewCellStyleSubtitle) {
      if (_text.numberOfLines != 1) t = [_text sizeThatFits:CGSizeMake(room, 0)];
      if (_detail && _detail.numberOfLines != 1) d = [_detail sizeThatFits:CGSizeMake(room, 0)];
      CGFloat block = t.height + (d.height > 0 ? d.height + 3 : 0), y = PX((h - block) / 2);
      _text.frame = CGRectMake(left, y, MIN(room, t.width), t.height);
      _detail.frame = CGRectMake(left, y + t.height + 3, MIN(room, d.width), d.height);
    } else {
      d.width = MIN(d.width, room);
      CGFloat tr = d.width > 0 ? MAX(0, room - d.width - 8) : room;
      if (_text.numberOfLines != 1) t = [_text sizeThatFits:CGSizeMake(tr, 0)];
      _text.frame = _style == UITableViewCellStyleDefault ? CGRectMake(left, 0, tr, h) : CGRectMake(left, PX((h - t.height) / 2), MIN(tr, t.width), t.height);
      _detail.frame = CGRectMake(cw - m - d.width, PX((h - d.height) / 2), d.width, d.height);
    }
  }
  if (self.simRTL && !_content) {
    NSMutableArray *parts = [NSMutableArray new];
    if (_image.superview == _contentView) [parts addObject:_image];
    if (_text) [parts addObject:_text];
    if (_detail) [parts addObject:_detail];
    [_contentView simMirrorParts:parts];
  }
  if (left == m) left = SIMIsPad() ? _simTextMargin : 20;
  left += ind;
  if (_control || _grip) [self simPlaceEditing:dx + (_editing ? 0 : -kEditIndent)];
  NSValue *every = _hasInset ? nil : self.simTable.simSeparatorInset;  // the table's, for cells without their own
  UIEdgeInsets own = every ? every.UIEdgeInsetsValue : _separatorInset;
  BOOL has = _hasInset || every;
  CGFloat l = has ? own.left : left, r = has ? own.right : Now() ? _simTextMargin : 0;
  _separator.backgroundColor = self.simTable.separatorColor ?: UIColor.separatorColor;
  _separator.frame = CGRectMake(l + dx, h - SeparatorRoom(), MAX(0, w - _simEndRoom - l - r + (r > 0 ? 0 : _simEdges.right)), SeparatorRoom());
  _topSeparator.backgroundColor = _separator.backgroundColor;
  CGFloat start = _hasInset ? l : 20, end = _hasInset ? r : 0;
  _topSeparator.frame = CGRectMake(start + dx, 0, MAX(0, w - start - end + (end > 0 ? 0 : _simEdges.right)), SeparatorRoom());
  [_pull simPlaceIn:b swipe:_simSwipe];
#undef PX
}

#pragma mark State
- (UICellConfigurationState *)configurationState {
  UICellConfigurationState *s = [[UICellConfigurationState alloc] initWithTraitCollection:self.traitCollection];
  s.selected = _selected; s.highlighted = _highlighted; s.editing = _editing; s.swiped = _simSwipe != 0; s.disabled = !self.userInteractionEnabled;
  return s;
}
- (void)setConfigurationUpdateHandler:(void (^)(__kindof UITableViewCell *, UICellConfigurationState *))h { _configurationUpdateHandler = [h copy]; [self setNeedsUpdateConfiguration]; }
- (void)setNeedsUpdateConfiguration { _stale = YES; [self.layer setNeedsLayout]; }
- (void)simUpdateConfiguration {
  if (!_stale) return;
  _stale = NO;
  __weak typeof(self) weak = self;
  SIMTrackModelAlways(self, @selector(updateConfigurationUsingState:), ^{ [self updateConfigurationUsingState:self.configurationState]; }, ^{ [weak setNeedsUpdateConfiguration]; });
}
- (void)updateConfigurationUsingState:(UICellConfigurationState *)s {
  if (_content && _automaticallyUpdatesContentConfiguration) { id was = _content.configuration, now = SIMUpdatedContent(was, s); if (now != was) self.contentConfiguration = now; }
  if (_backgroundConfiguration && _automaticallyUpdatesBackgroundConfiguration) self.backgroundConfiguration = _backgroundConfiguration;
  if (_configurationUpdateHandler) _configurationUpdateHandler(self, s);
}
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration {
  return self.simTable.style == UITableViewStylePlain ? [UIBackgroundConfiguration listPlainCellConfiguration] : [UIBackgroundConfiguration listGroupedCellConfiguration];
}
- (void)setBackgroundConfiguration:(UIBackgroundConfiguration *)c {
  if (c && !_backgroundConfiguration) { self.backgroundColor = nil; self.backgroundView = nil; self.selectedBackgroundView = nil; }
  if (c && _automaticallyUpdatesBackgroundConfiguration) {
    UICellConfigurationState *s = self.configurationState;
    if (_selectionStyle == UITableViewCellSelectionStyleNone) s.selected = s.highlighted = NO;
    c = [c updatedConfigurationForState:s];
  }
  _backgroundConfiguration = [c copy];
  _plate = SIMInstallBackground(_plate, _backgroundConfiguration, self);
  _system.hidden = _plate != nil;
  [self simShowSelection:NO];
  [self.layer setNeedsLayout];
}

#pragma mark Selection
- (void)setBackgroundView:(UIView *)v { [_backgroundView removeFromSuperview]; _backgroundView = v; if (v) [self insertSubview:v atIndex:0]; [self.layer setNeedsLayout]; }
// Picking several rows can have a look of its own.
- (UIView *)simSelectedView { return self.simPicks && _editing && _multipleSelectionBackgroundView ? _multipleSelectionBackgroundView : _selectedBackgroundView; }
- (void)setMultipleSelectionBackgroundView:(UIView *)v { [_multipleSelectionBackgroundView removeFromSuperview]; _multipleSelectionBackgroundView = v; [self simShowSelection:NO]; }
- (void)setSelectedBackgroundView:(UIView *)v { [_selectedBackgroundView removeFromSuperview]; _selectedBackgroundView = v; [self simShowSelection:NO]; }
- (void)setSelected:(BOOL)s { [self setSelected:s animated:NO]; }
- (void)setHighlighted:(BOOL)h { [self setHighlighted:h animated:NO]; }
- (void)setSelected:(BOOL)s animated:(BOOL)a { if (s != _selected) [self setNeedsUpdateConfiguration]; _selected = s; if (_simPicks) [self simShowControl]; [self simShowSelection:a]; }
- (void)setHighlighted:(BOOL)h animated:(BOOL)a { if (h != _highlighted) [self setNeedsUpdateConfiguration]; _highlighted = h; [self simShowSelection:a]; }
- (void)simShowSelection:(BOOL)animated {
  // A background configuration shows by itself that the cell is selected.
  BOOL on = (_selected || _highlighted) && _selectionStyle != UITableViewCellSelectionStyleNone && !_backgroundConfiguration;
  UIView *v = self.simSelectedView ?: _defaultSelected;
  if (on && !v) {
    v = _defaultSelected = [UIView new];
    v.backgroundColor = UIColor.systemGray4Color;
  }
  if (on) {
    v.alpha = 1;
    v.frame = self.bounds;
    if (v.superview != self) { if (_contentView.superview == self) [self insertSubview:v belowSubview:_contentView]; else [self insertSubview:v atIndex:0]; }
  } else if (v.superview) {
    if (!animated) { [v removeFromSuperview]; return; }
    [UIView animateWithDuration:0.35 animations:^{ v.alpha = 0; } completion:^(BOOL f) { if (v.alpha == 0) [v removeFromSuperview]; }];
  }
}
- (void)touchesBegan:(NSSet *)t withEvent:(UIEvent *)e { [self.simTable simCell:self touch:UITouchPhaseBegan]; }
- (void)touchesMoved:(NSSet *)t withEvent:(UIEvent *)e {}
- (void)touchesEnded:(NSSet *)t withEvent:(UIEvent *)e {
  [self.simTable simCell:self touch:[self pointInside:[[t anyObject] locationInView:self] withEvent:e] ? UITouchPhaseEnded : UITouchPhaseCancelled];
}
- (void)touchesCancelled:(NSSet *)t withEvent:(UIEvent *)e { [self.simTable simCell:self touch:UITouchPhaseCancelled]; }

#pragma mark Swipe actions
- (void)setSimActions:(NSArray<UIContextualAction *> *)a {
  _simActions = [a copy];
  [_pull removeFromSuperview];
  _pull = nil;
  if (!a.count) return;
  __weak UITableViewCell *me = self;
  _pull = [[UISwipeActionPullView alloc] initWithActions:a perform:^(UIContextualAction *x, UIView *source) { [me.simTable simPerform:x from:source]; }];
  [self insertSubview:_pull atIndex:0];
}
- (void)setSimSwipe:(CGFloat)s {
  UITableViewCellStateMask was = self.simState;
  _simSwipe = s;
  [self simStateFrom:was];
  [self.layer setNeedsLayout];
  [self layoutIfNeeded];
}
- (BOOL)showingDeleteConfirmation { return _simSwipe > 0; }
- (UITableViewCellStateMask)simState { return (_editing ? UITableViewCellStateShowingEditControlMask : 0) | (_simSwipe > 0 ? UITableViewCellStateShowingDeleteConfirmationMask : 0); }
- (void)simStateFrom:(UITableViewCellStateMask)was {
  UITableViewCellStateMask now = self.simState;
  if (was == now) return;
  [self willTransitionToState:now];
  // After the animation, if there is one around this.
  [UIView animateWithDuration:0 animations:^{} completion:^(BOOL f) { [self didTransitionToState:now]; }];
}
- (void)willTransitionToState:(UITableViewCellStateMask)s {}
- (void)didTransitionToState:(UITableViewCellStateMask)s {}
- (void)dragStateDidChange:(UITableViewCellDragState)s {}
// The content's own views show up directly in the cell.
- (NSArray *)simAccessibilityChildren {
  NSMutableArray *a = [NSMutableArray arrayWithObjects:_topSeparator, _system, nil];
  [a addObjectsFromArray:[_content isKindOfClass:[UIListContentView class]] ? _content.subviews : _contentView.subviews];
  [a addObject:_separator];
  if (_control.alpha > 0) [a insertObject:_control atIndex:0];
  if (_accessory) [a addObject:_accessory];
  if (_grip.alpha > 0) [a addObject:_grip];
  if (_pull) [a addObjectsFromArray:_pull.subviews];
  // Many apps add their views to the cell itself
  NSArray *own = [NSArray arrayWithObjects:_contentView, _system, _topSeparator, nil];
  for (UIView *v in self.subviews)
    if (![own containsObject:v] && v != _backgroundView && v != _selectedBackgroundView && v != _defaultSelected && v != _pull && v != _control && v != _grip && ![a containsObject:v]) [a addObject:v];
  return a;
}
- (NSString *)accessibilityValue { return super.accessibilityValue ?: @""; }
- (void)dealloc {}  // its own, for apps that swap it
@end

@implementation UITableViewHeaderFooterView { UIView<UIContentView> *_content; UILabel *_label; UIView *_plate; BOOL _stale; }
- (instancetype)initWithFrame:(CGRect)f { return [self initWithReuseIdentifier:nil]; }
- (instancetype)initWithReuseIdentifier:(NSString *)i {
  if ((self = [super initWithFrame:CGRectMake(0, 0, 320, 28)])) {
    _reuseIdentifier = [i copy];
    _stale = _automaticallyUpdatesContentConfiguration = _automaticallyUpdatesBackgroundConfiguration = YES;
    _contentView = [[UIView alloc] initWithFrame:self.bounds];
    _contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _contentView.layoutMargins = UIEdgeInsetsMake(4, Margin(), 4, Margin());
    [self addSubview:_contentView];
  }
  return self;
}
- (void)prepareForReuse { _stale = YES; }
- (void)setSimReuse:(NSString *)i { _reuseIdentifier = [i copy]; }
- (NSString *)simReuse { return _reuseIdentifier; }
- (NSString *)simAccessibilityRole { return self.isAccessibilityElement ? @"heading" : @"group"; }
- (BOOL)isAccessibilityElement { return SIMSpeaks(self, self.accessibilityLabel != nil); }
- (NSString *)accessibilityLabel {
  id c = _content.configuration;
  return super.accessibilityLabel ?: [c isKindOfClass:[UIListContentConfiguration class]] ? ((UIListContentConfiguration *)c).text : _label.text;
}
- (UILabel *)textLabel {
  if (!_label) {
    UIListContentTextProperties *p = self.defaultContentConfiguration.textProperties;
    _label = [UILabel new];
    _label.font = p.font; _label.textColor = p.color;
    [_contentView addSubview:_label];
  }
  return _label;
}
- (UIListContentConfiguration *)defaultContentConfiguration {
  UIListContentConfiguration *c = _simGrouped ? [UIListContentConfiguration groupedHeaderConfiguration] : [UIListContentConfiguration plainHeaderConfiguration];
  if (!Now()) c.directionalLayoutMargins = _simGrouped ? NSDirectionalEdgeInsetsMake(46.0 / 3, 16, 7, 16) : NSDirectionalEdgeInsetsMake(0, 20, 0, 16);  // tables have their own
  if (!_simGrouped && !Now()) c.textProperties.font = HeaderFont();
  if (_simGrouped) { NSDirectionalEdgeInsets m = c.directionalLayoutMargins; UIEdgeInsets e = HeaderExtra(c.textProperties.font); m.top += e.top; m.bottom += e.bottom; c.directionalLayoutMargins = m; }
  if (_simTextMargin > 0) { NSDirectionalEdgeInsets m = c.directionalLayoutMargins; m.leading = m.trailing = _simTextMargin; c.directionalLayoutMargins = m; }
  return c;
}
- (id<UIContentConfiguration>)contentConfiguration { return _content.configuration; }
- (void)setContentConfiguration:(id<UIContentConfiguration>)c {
  if (_automaticallyUpdatesContentConfiguration) c = SIMUpdatedContent(c, self.configurationState);
  _content = SIMInstallContent(_content, c, _contentView);
}
- (UIViewConfigurationState *)configurationState {
  UIViewConfigurationState *s = [[UIViewConfigurationState alloc] initWithTraitCollection:self.traitCollection];
  s.disabled = !self.userInteractionEnabled;
  return s;
}
- (void)setConfigurationUpdateHandler:(void (^)(__kindof UITableViewHeaderFooterView *, UIViewConfigurationState *))h { _configurationUpdateHandler = [h copy]; [self setNeedsUpdateConfiguration]; }
- (void)setNeedsUpdateConfiguration { _stale = YES; [self.layer setNeedsLayout]; }
- (void)simUpdateConfiguration {
  if (!_stale) return;
  _stale = NO;
  __weak typeof(self) weak = self;
  SIMTrackModelAlways(self, @selector(updateConfigurationUsingState:), ^{ [self updateConfigurationUsingState:self.configurationState]; }, ^{ [weak setNeedsUpdateConfiguration]; });
}
- (void)updateConfigurationUsingState:(UIViewConfigurationState *)s {
  if (_content && _automaticallyUpdatesContentConfiguration) { id was = _content.configuration, now = SIMUpdatedContent(was, s); if (now != was) self.contentConfiguration = now; }
  if (_backgroundConfiguration && _automaticallyUpdatesBackgroundConfiguration) self.backgroundConfiguration = _backgroundConfiguration;
  if (_configurationUpdateHandler) _configurationUpdateHandler(self, s);
}
- (UIBackgroundConfiguration *)defaultBackgroundConfiguration { return [UIBackgroundConfiguration listHeaderConfiguration]; }
- (void)setBackgroundView:(UIView *)v { [_backgroundView removeFromSuperview]; _backgroundView = v; if (v) [self insertSubview:v atIndex:0]; [self.layer setNeedsLayout]; }
- (void)setBackgroundConfiguration:(UIBackgroundConfiguration *)c {
  if (c && !_backgroundConfiguration) { self.backgroundColor = nil; self.backgroundView = nil; }
  if (c && _automaticallyUpdatesBackgroundConfiguration) c = [c updatedConfigurationForState:self.configurationState];
  _backgroundConfiguration = [c copy];
  _plate = SIMInstallBackground(_plate, _backgroundConfiguration, self);
  [self.layer setNeedsLayout];
}
- (CGFloat)simHeightForWidth:(CGFloat)w {
  [self simUpdateConfiguration];
  if (_content || _contentView.constraints.count) return [self simFittingHeight:w];
  CGFloat h = [self sizeThatFits:CGSizeMake(w, 0)].height;
  return h > 0 && isfinite(h) ? SIMCeilToPixel(h) : [self simFittingHeight:w];
}
- (CGSize)sizeThatFits:(CGSize)s {
  CGFloat w = s.width > 0 && isfinite(s.width) ? s.width : self.bounds.size.width;
  return CGSizeMake(w, [self simFittingHeight:w]);
}
- (CGFloat)simFittingHeight:(CGFloat)w {
  [self simUpdateConfiguration];
  if (_content) return MAX(28, SIMFitHeight(_content, w));
  if (_label) return MAX(28, _label.intrinsicContentSize.height + 8);
  return _contentView.subviews.count ? SIMFitHeight(_contentView, w) : 28;
}
- (void)layoutSubviews { [self simMirrored:^{ [self simPlaceUITableViewHeaderFooterView]; }]; }
- (void)setSimEdges:(UIEdgeInsets)e {
  if (UIEdgeInsetsEqualToEdgeInsets(e, _simEdges)) return;
  _simEdges = e;
  CGRect b = self.bounds;
  _contentView.frame = CGRectMake(e.left, 0, MAX(0, b.size.width - e.left - e.right), b.size.height);
}
- (void)simPlaceUITableViewHeaderFooterView {
  [self simUpdateConfiguration];
  [super layoutSubviews];
  _backgroundView.frame = self.bounds;
  SIMPlaceBackground(_plate, _backgroundConfiguration, self.bounds);
  CGSize s = _label.intrinsicContentSize;
  CGRect b = _contentView.bounds;
  _label.frame = CGRectMake(Margin(), (b.size.height - s.height) / 2, MAX(0, b.size.width - 32), s.height);
}
@end

@implementation UIContextualAction
+ (instancetype)contextualActionWithStyle:(UIContextualActionStyle)s title:(NSString *)t handler:(void (^)(UIContextualAction *, UIView *, void (^)(BOOL)))h {
  UIContextualAction *a = [self new];
  a->_style = s; a.title = t; a.simHandler = h;
  return a;
}
- (UIColor *)backgroundColor { return _backgroundColor ?: _style == UIContextualActionStyleDestructive ? UIColor.systemRedColor : UIColor.systemGrayColor; }
@end
@implementation UITableViewRowAction { @public void (^_handler)(UITableViewRowAction *, NSIndexPath *); }
+ (instancetype)rowActionWithStyle:(UITableViewRowActionStyle)s title:(NSString *)t handler:(void (^)(UITableViewRowAction *, NSIndexPath *))h {
  UITableViewRowAction *a = [self new];
  a->_style = s; a.title = t; a->_handler = [h copy];
  return a;
}
- (id)copyWithZone:(NSZone *)z { UITableViewRowAction *a = [[self class] rowActionWithStyle:_style title:_title handler:_handler]; a.backgroundColor = _backgroundColor; a.backgroundEffect = _backgroundEffect; return a; }
- (void)simRunAt:(NSIndexPath *)p { if (_handler) _handler(self, p); }
@end
@implementation UISwipeActionsConfiguration
+ (instancetype)configurationWithActions:(NSArray *)a { UISwipeActionsConfiguration *c = [self new]; c->_actions = [a copy]; c.performsFirstActionWithFullSwipe = YES; return c; }
@end
