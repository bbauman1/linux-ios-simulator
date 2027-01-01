#import "UIKitPrivate.h"
NSNotificationName const UITextInputCurrentInputModeDidChangeNotification = @"UITextInputCurrentInputModeDidChangeNotification";
@implementation UITextInputMode
+ (UITextInputMode *)currentInputMode { static UITextInputMode *m; static dispatch_once_t once; dispatch_once(&once, ^{ m = [UITextInputMode new]; }); return m; }
+ (NSArray *)activeInputModes { return @[ self.currentInputMode ]; }
/// Not public, but apps with a keyboard ask for it by name to see whether theirs is switched on.
- (NSString *)identifier { return [[self.primaryLanguage stringByReplacingOccurrencesOfString:@"-" withString:@"_"] stringByAppendingString:@"@sw=QWERTY;hw=Automatic"]; }
- (NSString *)primaryLanguage { return NSBundle.mainBundle.preferredLocalizations.firstObject ?: @"en-US"; }
@end
@implementation UIResponder (UITextInputMode)
- (UITextInputMode *)textInputMode { return UITextInputMode.currentInputMode; }
- (NSString *)textInputContextIdentifier { return nil; }
+ (void)clearTextInputContextIdentifier:(NSString *)identifier {}
@end
