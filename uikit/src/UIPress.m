#import "UIKitPrivate.h"
@interface UIKey ()
@property(nonatomic) NSString *characters, *charactersIgnoringModifiers;
@property(nonatomic) UIKeyModifierFlags modifierFlags;
@property(nonatomic) UIKeyboardHIDUsage keyCode;
@end
@implementation UIKey
- (id)copyWithZone:(NSZone *)z { return self; }
// The keys of a US keyboard.
- (instancetype)initWithName:(NSString *)k flags:(UIKeyModifierFlags)flags {
  if (!(self = [super init])) return nil;
  static NSDictionary *named;
  if (!named) named = @{@"return" : @[ @0x28, @"\r" ], @"escape" : @[ @0x29, UIKeyInputEscape ], @"delete" : @[ @0x2A, @"\b" ], @"backspace" : @[ @0x2A, @"\b" ], @"tab" : @[ @0x2B, @"\t" ],
                        @"home" : @[ @0x4A, UIKeyInputHome ], @"pageup" : @[ @0x4B, UIKeyInputPageUp ], @"end" : @[ @0x4D, UIKeyInputEnd ], @"pagedown" : @[ @0x4E, UIKeyInputPageDown ],
                        @"right" : @[ @0x4F, UIKeyInputRightArrow ], @"left" : @[ @0x50, UIKeyInputLeftArrow ], @"down" : @[ @0x51, UIKeyInputDownArrow ], @"up" : @[ @0x52, UIKeyInputUpArrow ]};
  NSArray *n = named[k];
  if (n) { _keyCode = [n[0] integerValue]; _characters = _charactersIgnoringModifiers = n[1]; _modifierFlags = flags; return self; }
  NSInteger number = k.length > 1 && [k hasPrefix:@"f"] ? [k substringFromIndex:1].integerValue : 0;
  if (number > 0 && number < 13) { _keyCode = 0x39 + number; _characters = _charactersIgnoringModifiers = [@"UIKeyInput" stringByAppendingString:k.uppercaseString]; _modifierFlags = flags; return self; }
  static NSString *const plain = @"abcdefghijklmnopqrstuvwxyz1234567890\r\e\b\t -=[]\\#;'`,./", *const shifted = @"ABCDEFGHIJKLMNOPQRSTUVWXYZ!@#$%^&*()\r\e\b\t _+{}|~:\"~<>?";
  NSUInteger at = k.length == 1 ? [plain rangeOfString:k].location : NSNotFound;
  if (at == NSNotFound && k.length == 1 && (at = [shifted rangeOfString:k].location) != NSNotFound) flags |= UIKeyModifierShift;
  if (at != NSNotFound) {
    _keyCode = 4 + at;
    _characters = [flags & UIKeyModifierShift ? shifted : plain substringWithRange:NSMakeRange(at, 1)];
    _charactersIgnoringModifiers = [plain substringWithRange:NSMakeRange(at, 1)];
  } else _characters = _charactersIgnoringModifiers = k;
  _modifierFlags = flags;
  return self;
}
@end
@interface UIPress ()
@property(nonatomic) NSTimeInterval timestamp;
@property(nonatomic) UIPressPhase phase;
@property(nonatomic) UIPressType type;
@property(nullable, nonatomic, strong) UIWindow *window;
@property(nullable, nonatomic, strong) UIResponder *responder;
@property(nullable, nonatomic) UIKey *key;
@end
@implementation UIPress
- (NSArray *)gestureRecognizers { return @[]; }
@end
@implementation UIPressesEvent { @package NSSet *_presses; }
- (UIEventType)type { return UIEventTypePresses; }
- (NSSet *)allPresses { return _presses ?: [NSSet set]; }
- (NSSet *)pressesForGestureRecognizer:(UIGestureRecognizer *)g { return [NSSet set]; }
@end
static __weak UIResponder *gPressed;  // who a press goes to first
static BOOL gPassedOn;
BOOL SIMSendPress(NSString *k, UIKeyModifierFlags flags) {
  UIPress *p = [UIPress new];
  p.key = [[UIKey alloc] initWithName:k flags:flags];
  NSDictionary *types = @{@"up" : @(UIPressTypeUpArrow), @"down" : @(UIPressTypeDownArrow), @"left" : @(UIPressTypeLeftArrow), @"right" : @(UIPressTypeRightArrow), @"return" : @(UIPressTypeSelect), @"escape" : @(UIPressTypeMenu)};
  p.type = types[k] ? [types[k] integerValue] : (UIPressType)(2000 + p.key.keyCode);  // other keys are none of the named buttons
  UIResponder *to = SIMKeyResponder();
  p.responder = to; p.window = UIApplication.sharedApplication.keyWindow;
  UIPressesEvent *e = [UIPressesEvent new];
  e->_presses = [NSSet setWithObject:p];
  gPressed = to; gPassedOn = NO;
  p.phase = UIPressPhaseBegan; p.timestamp = SIMNow();
  [to pressesBegan:e->_presses withEvent:e];
  BOOL on = gPassedOn || !to;
  p.phase = UIPressPhaseEnded; p.timestamp = SIMNow();
  [to pressesEnded:e->_presses withEvent:e];
  gPressed = nil;
  return on;
}
@implementation UIResponder (UIPress)
- (void)pressesBegan:(NSSet *)p withEvent:(UIPressesEvent *)e { if (self == gPressed) gPassedOn = YES; [self.nextResponder pressesBegan:p withEvent:e]; }
- (void)pressesChanged:(NSSet *)p withEvent:(UIPressesEvent *)e { [self.nextResponder pressesChanged:p withEvent:e]; }
- (void)pressesEnded:(NSSet *)p withEvent:(UIPressesEvent *)e { [self.nextResponder pressesEnded:p withEvent:e]; }
- (void)pressesCancelled:(NSSet *)p withEvent:(UIPressesEvent *)e { [self.nextResponder pressesCancelled:p withEvent:e]; }
@end
@implementation UIEvent (UIPress)
- (UIKeyModifierFlags)modifierFlags { return 0; }
@end
@implementation UIGestureRecognizer (UIPress)
- (UIKeyModifierFlags)modifierFlags { return 0; }
@end
