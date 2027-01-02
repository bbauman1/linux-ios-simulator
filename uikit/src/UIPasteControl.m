#import <UIKit/UIKit.h>
#import "UIKitPrivate.h"
@implementation UIPasteControlConfiguration
- (instancetype)init { if ((self = [super init])) { _cornerStyle = UIButtonConfigurationCornerStyleDynamic; _cornerRadius = -1; } return self; }
@end
@implementation UIPasteControl { UIButton *_button; }
- (instancetype)initWithFrame:(CGRect)f { if ((self = [self initWithConfiguration:[UIPasteControlConfiguration new]])) self.frame = f; return self; }
- (instancetype)initWithConfiguration:(UIPasteControlConfiguration *)c {
  if ((self = [super initWithFrame:CGRectZero])) {
    _configuration = c;
    UIButtonConfiguration *b = [UIButtonConfiguration filledButtonConfiguration];
    if (c.displayMode != UIPasteControlDisplayModeIconOnly) b.title = @"Paste";
    if (c.displayMode != UIPasteControlDisplayModeLabelOnly) b.image = [UIImage systemImageNamed:@"doc.on.clipboard"];
    b.imagePadding = 6;
    b.cornerStyle = c.cornerStyle;
    if (c.baseForegroundColor) b.baseForegroundColor = c.baseForegroundColor;
    if (c.baseBackgroundColor) b.baseBackgroundColor = c.baseBackgroundColor;
    if (c.cornerRadius >= 0) { UIBackgroundConfiguration *g = b.background; g.cornerRadius = c.cornerRadius; b.background = g; b.cornerStyle = UIButtonConfigurationCornerStyleFixed; }
    _button = [UIButton buttonWithConfiguration:b primaryAction:nil];
    _button.accessibilityLabel = @"Paste";
    [_button addTarget:self action:@selector(simPaste) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_button];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(simCheck) name:UIPasteboardChangedNotification object:nil];
    [self simCheck];
  }
  return self;
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
// A target with a paste configuration is asked whether it takes what is there.
- (void)simCheck {
  UIResponder *t = _target;
  _button.enabled = self.enabled && UIPasteboard.generalPasteboard.numberOfItems > 0 && (!t.pasteConfiguration || SIMPasteItems(t, NO));
}
- (void)setTarget:(UIResponder *)t { _target = t; [self simCheck]; }
- (void)setEnabled:(BOOL)e { [super setEnabled:e]; [self simCheck]; }
- (void)didMoveToWindow { [super didMoveToWindow]; [self simCheck]; }
- (void)simPaste {
  UIResponder *t = _target;
  if (!SIMPasteItems(t, YES) && [t respondsToSelector:@selector(paste:)]) [t paste:self];
}
- (void)layoutSubviews { [super layoutSubviews]; _button.frame = self.bounds; }
- (CGSize)sizeThatFits:(CGSize)s { return [_button sizeThatFits:s]; }
- (CGSize)intrinsicContentSize { return _button.intrinsicContentSize; }
@end
