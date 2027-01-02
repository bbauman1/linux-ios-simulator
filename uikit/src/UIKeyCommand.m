#import "UIKitPrivate.h"

NSString *const UIKeyInputUpArrow = @"UIKeyInputUpArrow", *const UIKeyInputDownArrow = @"UIKeyInputDownArrow";
NSString *const UIKeyInputLeftArrow = @"UIKeyInputLeftArrow", *const UIKeyInputRightArrow = @"UIKeyInputRightArrow";
NSString *const UIKeyInputEscape = @"UIKeyInputEscape", *const UIKeyInputPageUp = @"UIKeyInputPageUp", *const UIKeyInputPageDown = @"UIKeyInputPageDown";
NSString *const UIKeyInputF1 = @"UIKeyInputF1", *const UIKeyInputF2 = @"UIKeyInputF2", *const UIKeyInputF3 = @"UIKeyInputF3", *const UIKeyInputF4 = @"UIKeyInputF4", *const UIKeyInputF5 = @"UIKeyInputF5", *const UIKeyInputF6 = @"UIKeyInputF6", *const UIKeyInputF7 = @"UIKeyInputF7", *const UIKeyInputF8 = @"UIKeyInputF8", *const UIKeyInputF9 = @"UIKeyInputF9", *const UIKeyInputF10 = @"UIKeyInputF10", *const UIKeyInputF11 = @"UIKeyInputF11", *const UIKeyInputF12 = @"UIKeyInputF12";
NSString *const UIKeyInputHome = @"UIKeyInputHome", *const UIKeyInputEnd = @"UIKeyInputEnd", *const UIKeyInputDelete = @"\b";

UIResponder *SIMKeyResponder(void);
@implementation UICommandAlternate
+ (instancetype)alternateWithTitle:(NSString *)t action:(SEL)a modifierFlags:(UIKeyModifierFlags)m { UICommandAlternate *c = [self new]; c->_title = [t copy]; c->_action = a; c->_modifierFlags = m; return c; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UICommand { @protected SEL _action; id _propertyList; NSArray *_alternates; }
- (NSArray *)alternates { return _alternates ?: @[]; }
- (void)simSetAlternates:(NSArray *)a { _alternates = [a copy]; }
@synthesize title = _title, image = _image, sender = _sender;
+ (instancetype)commandWithTitle:(NSString *)t image:(UIImage *)i action:(SEL)a propertyList:(id)p {
  UICommand *c = [self new];
  c.title = t; c.image = i; c->_action = a; c->_propertyList = p;
  return c;
}
- (instancetype)init { if ((self = [super init])) { _title = @""; _alternates = @[]; } return self; }
- (SEL)action { return _action; }
- (void)performWithSender:(id)s target:(id)t {
  _sender = s;
  if (!t) t = [[s isKindOfClass:[UIResponder class]] ? s : SIMKeyResponder() targetForAction:_action withSender:self];
  if (t && _action) SIMPerform(t, _action, s ?: self, nil);
}
- (id)propertyList { return _propertyList; }
- (id)copyWithZone:(NSZone *)z {
  UICommand *c = [[self class] commandWithTitle:self.title image:self.image action:_action propertyList:_propertyList];
  c.subtitle = self.subtitle; c.discoverabilityTitle = _discoverabilityTitle; c.attributes = _attributes; c.state = _state; c->_alternates = _alternates;
  return c;
}
@end
@implementation UIKeyCommand
+ (instancetype)keyCommandWithInput:(NSString *)i modifierFlags:(UIKeyModifierFlags)m action:(SEL)a { return [self commandWithTitle:@"" image:nil action:a input:i modifierFlags:m propertyList:nil]; }
+ (instancetype)keyCommandWithInput:(NSString *)i modifierFlags:(UIKeyModifierFlags)m action:(SEL)a discoverabilityTitle:(NSString *)t {
  UIKeyCommand *c = [self keyCommandWithInput:i modifierFlags:m action:a];
  c.discoverabilityTitle = t;
  return c;
}
+ (instancetype)commandWithTitle:(NSString *)t image:(UIImage *)i action:(SEL)a input:(NSString *)k modifierFlags:(UIKeyModifierFlags)m propertyList:(id)p {
  UIKeyCommand *c = [self commandWithTitle:t image:i action:a propertyList:p];
  c->_input = [k copy]; c->_modifierFlags = m;
  return c;
}
- (instancetype)init { if ((self = [super init])) _allowsAutomaticLocalization = _allowsAutomaticMirroring = YES; return self; }
- (id)copyWithZone:(NSZone *)z {
  UIKeyCommand *c = [super copyWithZone:z];
  c->_input = _input; c->_modifierFlags = _modifierFlags; c->_wantsPriorityOverSystemBehavior = _wantsPriorityOverSystemBehavior;
  c->_allowsAutomaticLocalization = _allowsAutomaticLocalization; c->_allowsAutomaticMirroring = _allowsAutomaticMirroring;
  return c;
}
@end

static UIViewController *Front(UIViewController *c) {
  for (;;) {
    UIViewController *next = c.presentedViewController;
    if (!next && [c isKindOfClass:[UINavigationController class]]) next = ((UINavigationController *)c).topViewController;
    if (!next && [c isKindOfClass:[UITabBarController class]]) next = ((UITabBarController *)c).selectedViewController;
    if (!next) return c;
    c = next;
  }
}
UIResponder *SIMKeyResponder(void) {
  UIApplication *app = UIApplication.sharedApplication;
  return app.simFirstResponder ?: Front(app.keyWindow.rootViewController) ?: app.keyWindow ?: app;
}
UICommand *SIMValidated(UICommand *c) {
  c = [c copy];
  id target = [SIMKeyResponder() targetForAction:c.action withSender:c];
  if (!target) c.attributes |= UIMenuElementAttributesDisabled;
  else if ([target isKindOfClass:[UIResponder class]]) [target validateCommand:c];
  return c;
}
BOOL SIMSendCommand(UICommand *c, UIResponder *from) {
  id target = [from ?: SIMKeyResponder() targetForAction:c.action withSender:c];
  if (target) SIMPerform(target, c.action, c, nil);
  return target != nil;
}
// SwiftUI inside UIKit: its view answers a key with the app's keyboardShortcut, onKeyPress or a focused text.
static BOOL PressIn(UIView *v, NSString *name, NSHashTable *asked) {
  if (v.hidden) return NO;
  for (UIView *s in v.subviews.reverseObjectEnumerator) if (PressIn(s, name, asked)) return YES;
  if (![v respondsToSelector:@selector(simPressKeyNamed:)] || [asked containsObject:v]) return NO;
  [asked addObject:v];
  return [v simPressKeyNamed:name];
}
BOOL SIMPressSwiftUIKey(NSString *k, UIKeyModifierFlags flags) {
  NSMutableString *name = [NSMutableString string];
  if (flags & UIKeyModifierCommand) [name appendString:@"command+"];
  if (flags & UIKeyModifierShift) [name appendString:@"shift+"];
  if (flags & UIKeyModifierAlternate) [name appendString:@"option+"];
  if (flags & UIKeyModifierControl) [name appendString:@"control+"];
  [name appendString:[k isEqualToString:@" "] ? @"space" : k];
  UIApplication *app = UIApplication.sharedApplication;
  NSHashTable *asked = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
  for (UIResponder *r = app.simFirstResponder; r; r = r.nextResponder)
    if ([r respondsToSelector:@selector(simPressKeyNamed:)]) { [asked addObject:r]; if ([(UIView *)r simPressKeyNamed:name]) return YES; }
  // Then everything on the screen, from the front, but nothing under a page that lies on top.
  UIViewController *c = app.keyWindow.rootViewController;
  while (c.presentedViewController) c = c.presentedViewController;
  return PressIn(c.viewIfLoaded, name, asked);
}
BOOL SIMPressKey(NSString *k, UIKeyModifierFlags flags) {
  static NSDictionary *names;
  if (!names) names = @{@"up" : UIKeyInputUpArrow, @"down" : UIKeyInputDownArrow, @"left" : UIKeyInputLeftArrow, @"right" : UIKeyInputRightArrow, @"escape" : UIKeyInputEscape,
                        @"pageup" : UIKeyInputPageUp, @"pagedown" : UIKeyInputPageDown, @"home" : UIKeyInputHome, @"end" : UIKeyInputEnd, @"delete" : UIKeyInputDelete, @"return" : @"\r", @"tab" : @"\t"};
  NSString *input = names[k] ?: k.length > 1 && [k hasPrefix:@"f"] && k.length < 4 ? [@"UIKeyInput" stringByAppendingString:k.uppercaseString] : k;  // "f5"
  UIResponder *start = SIMKeyResponder();
  UIKeyCommand *hit = nil;
  BOOL (^match)(UIMenuElement *) = ^BOOL(UIMenuElement *e) {
    if (![e isKindOfClass:[UIKeyCommand class]]) return NO;
    UIKeyCommand *c = (UIKeyCommand *)e;
    return (c.modifierFlags & ~UIKeyModifierAlphaShift) == flags && !(c.attributes & UIMenuElementAttributesDisabled) && ([c.input caseInsensitiveCompare:input] == NSOrderedSame || ([k isEqualToString:@"return"] && [c.input isEqualToString:@"\n"]));
  };
  UIResponder *from = start;
  for (UIResponder *r = start; r && !hit; r = r.nextResponder)
    for (UIKeyCommand *c in r.keyCommands) if (match(c)) { hit = c; from = r; break; }
  if (!hit) for (UIMenuElement *e in UIMenuSystem.mainSystem.simElements) if (match(e)) { hit = (UIKeyCommand *)e; break; }
  return hit && SIMSendCommand(hit, from);
}
