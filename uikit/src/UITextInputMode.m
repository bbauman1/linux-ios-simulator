#import "UIKitPrivate.h"
NSNotificationName const UITextInputCurrentInputModeDidChangeNotification = @"UITextInputCurrentInputModeDidChangeNotification";
@implementation UITextInputMode
+ (UITextInputMode *)currentInputMode { static UITextInputMode *m; static dispatch_once_t once; dispatch_once(&once, ^{ m = [UITextInputMode new]; }); return m; }
+ (NSArray *)activeInputModes { return @[ self.currentInputMode ]; }
- (NSString *)primaryLanguage { return NSBundle.mainBundle.preferredLocalizations.firstObject ?: @"en-US"; }
@end
@implementation UIResponder (UITextInputMode)
- (UITextInputMode *)textInputMode { return UITextInputMode.currentInputMode; }
- (NSString *)textInputContextIdentifier { return nil; }
+ (void)clearTextInputContextIdentifier:(NSString *)identifier {}
@end
