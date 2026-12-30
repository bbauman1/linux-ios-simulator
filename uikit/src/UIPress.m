#import "UIKitPrivate.h"
@implementation UIPress
- (UIPressPhase)phase { return UIPressPhaseCancelled; }
@end
@implementation UIPressesEvent
- (UIEventType)type { return UIEventTypePresses; }
- (NSSet *)allPresses { return [NSSet set]; }
@end
@implementation UIResponder (UIPress)
- (void)pressesBegan:(NSSet *)p withEvent:(UIPressesEvent *)e { [self.nextResponder pressesBegan:p withEvent:e]; }
- (void)pressesChanged:(NSSet *)p withEvent:(UIPressesEvent *)e { [self.nextResponder pressesChanged:p withEvent:e]; }
- (void)pressesEnded:(NSSet *)p withEvent:(UIPressesEvent *)e { [self.nextResponder pressesEnded:p withEvent:e]; }
- (void)pressesCancelled:(NSSet *)p withEvent:(UIPressesEvent *)e { [self.nextResponder pressesCancelled:p withEvent:e]; }
@end
@implementation UIFocusSystem
+ (UIFocusSystem *)focusSystemForEnvironment:(id)e { return nil; }
@end
