#import "UIKitPrivate.h"

// The looks here are guesses; there is no measurement of Apple's yet.
enum { kColumns = 12, kRows = 10 };

/// The first row is grey, the others go from dark to light, a hue in each column.
static UIColor *GridColor(int column, int row) {
  if (!row) return [UIColor colorWithWhite:1 - column / (kColumns - 1.0) alpha:1];
  double hue = fmod(195 + column * 30, 360) / 360, t = (row - 1) / (kRows - 2.0);
  return [UIColor colorWithHue:hue saturation:t < 0.5 ? 1 : 1 - (t - 0.5) * 1.7 brightness:t < 0.5 ? 0.3 + t * 1.4 : 1 alpha:1];
}

@interface SIMColorGrid : UIControl
@property(nonatomic, strong) UIColor *color;
@end
@implementation SIMColorGrid { int _column, _row; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) { self.layer.cornerRadius = 10; self.clipsToBounds = YES; _column = _row = -1; self.contentMode = UIViewContentModeRedraw; }
  return self;
}
- (void)drawRect:(CGRect)r {
  CGFloat w = self.bounds.size.width / kColumns, h = self.bounds.size.height / kRows;
  for (int y = 0; y < kRows; y++) for (int x = 0; x < kColumns; x++) { [GridColor(x, y) setFill]; UIRectFill(CGRectMake(floor(x * w), floor(y * h), ceil(w) + 1, ceil(h) + 1)); }
  if (_row < 0) return;
  UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(CGRectMake(_column * w, _row * h, w, h), 1, 1) cornerRadius:3];
  p.lineWidth = 3;
  [(_row == 0 && _column < 4 ? UIColor.darkGrayColor : UIColor.whiteColor) setStroke];
  [p stroke];
}
- (void)simPick:(UITouch *)t {
  CGPoint p = [t locationInView:self];
  _column = MAX(0, MIN(kColumns - 1, (int)(p.x / self.bounds.size.width * kColumns)));
  _row = MAX(0, MIN(kRows - 1, (int)(p.y / self.bounds.size.height * kRows)));
  _color = GridColor(_column, _row);
  [self setNeedsDisplay];
  [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [self simPick:t]; return YES; }
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)e { [self simPick:t]; return YES; }
@end

@implementation UIColorPickerViewController { SIMColorGrid *_grid; UISlider *_alpha; UIView *_sample; UILabel *_label; BOOL _done; }
- (instancetype)initWithNibName:(NSString *)n bundle:(NSBundle *)b {
  if ((self = [super initWithNibName:n bundle:b])) { _supportsAlpha = YES; _selectedColor = UIColor.whiteColor; self.modalPresentationStyle = UIModalPresentationPageSheet; }
  return self;
}
- (void)viewDidLoad {
  [super viewDidLoad];
  UIView *v = self.view;
  v.backgroundColor = UIColor.systemBackgroundColor;
  UILabel *title = [UILabel new];
  title.text = @"Colors";
  title.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
  __weak UIColorPickerViewController *me = self;
  UIButton *close = [UIButton systemButtonWithPrimaryAction:[UIAction actionWithTitle:@"" image:[UIImage systemImageNamed:@"xmark"] identifier:nil handler:^(UIAction *a) { [me simClose]; }]];
  close.accessibilityLabel = @"Close";
  _grid = [SIMColorGrid new];
  _grid.accessibilityLabel = @"Colors";
  [_grid addTarget:self action:@selector(simPicked) forControlEvents:UIControlEventValueChanged];
  _label = [UILabel new];
  _label.text = @"OPACITY";
  _label.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
  _label.textColor = UIColor.secondaryLabelColor;
  _alpha = [UISlider new];
  _alpha.value = CGColorGetAlpha(_selectedColor.CGColor);
  _alpha.accessibilityLabel = @"Opacity";
  [_alpha addTarget:self action:@selector(simPicked) forControlEvents:UIControlEventValueChanged];
  _sample = [UIView new];
  _sample.layer.cornerRadius = 10;
  _sample.backgroundColor = _selectedColor;
  _label.hidden = _alpha.hidden = !_supportsAlpha;
  CGFloat w = v.bounds.size.width, m = 16;
  title.frame = CGRectMake(m, 16, w - 80, 28);
  close.frame = CGRectMake(w - m - 44, 8, 44, 44);
  close.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
  _grid.frame = CGRectMake(m, 64, w - 2 * m, (w - 2 * m) / kColumns * kRows);
  _grid.autoresizingMask = UIViewAutoresizingFlexibleWidth;
  CGFloat y = CGRectGetMaxY(_grid.frame) + 20;
  _label.frame = CGRectMake(m, y, 200, 18);
  _alpha.frame = CGRectMake(m, y + 24, w - 2 * m, 31);
  _sample.frame = CGRectMake(m, y + 76, 76, 76);
  for (UIView *s in @[ title, close, _grid, _label, _alpha, _sample ]) [v addSubview:s];
}
- (void)setSelectedColor:(UIColor *)c { _selectedColor = c; _sample.backgroundColor = c; if (c) _alpha.value = CGColorGetAlpha(c.CGColor); }
- (void)setSupportsAlpha:(BOOL)s { _supportsAlpha = s; _label.hidden = _alpha.hidden = !s; }
- (void)simPicked {
  _selectedColor = [_grid.color ?: _selectedColor colorWithAlphaComponent:_supportsAlpha ? _alpha.value : 1];
  _sample.backgroundColor = _selectedColor;
  if ([_delegate respondsToSelector:@selector(colorPickerViewController:didSelectColor:continuously:)]) [_delegate colorPickerViewController:self didSelectColor:_selectedColor continuously:_grid.tracking || _alpha.tracking];
}
- (void)simClose { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)viewDidDisappear:(BOOL)a {
  [super viewDidDisappear:a];
  if (_done) return;
  _done = YES;
  if ([_delegate respondsToSelector:@selector(colorPickerViewControllerDidFinish:)]) [_delegate colorPickerViewControllerDidFinish:self];
}
@end

@interface UIColorWell () <UIColorPickerViewControllerDelegate>
@end
@implementation UIColorWell { UIView *_dot; }
- (instancetype)initWithFrame:(CGRect)f {
  if ((self = [super initWithFrame:f])) {
    _supportsAlpha = YES;
    _dot = [UIView new];
    _dot.userInteractionEnabled = NO;
    [self addSubview:_dot];
    [self addTarget:self action:@selector(simOpen) forControlEvents:UIControlEventTouchUpInside];
  }
  return self;
}
- (CGSize)intrinsicContentSize { return CGSizeMake(28, 28); }
- (CGSize)sizeThatFits:(CGSize)s { return CGSizeMake(28, 28); }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGFloat d = MIN(28, MIN(self.bounds.size.width, self.bounds.size.height));
  self.layer.cornerRadius = d / 2;
  self.layer.borderWidth = 3;
  self.layer.borderColor = UIColor.systemGray3Color.CGColor;
  _dot.frame = CGRectMake((self.bounds.size.width - d) / 2 + 5, (self.bounds.size.height - d) / 2 + 5, d - 10, d - 10);
  _dot.layer.cornerRadius = (d - 10) / 2;
}
- (void)setSelectedColor:(UIColor *)c { _selectedColor = c; _dot.backgroundColor = c; }
- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)simAccessibilityRole { return @"button"; }
- (NSString *)accessibilityLabel { return [super accessibilityLabel] ?: _title ?: @"Color well"; }
- (void)simOpen {
  UIResponder *r = self;
  while (r && ![r isKindOfClass:[UIViewController class]]) r = r.nextResponder;
  UIColorPickerViewController *p = [UIColorPickerViewController new];
  p.supportsAlpha = _supportsAlpha;
  p.title = _title;
  if (_selectedColor) p.selectedColor = _selectedColor;
  p.delegate = self;
  [(UIViewController *)r ?: self.window.rootViewController presentViewController:p animated:YES completion:nil];
}
- (void)colorPickerViewController:(UIColorPickerViewController *)v didSelectColor:(UIColor *)c continuously:(BOOL)k { self.selectedColor = c; [self sendActionsForControlEvents:UIControlEventValueChanged]; }
@end
