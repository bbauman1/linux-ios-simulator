// Keys that a class doesn't have.
#import "UIKitPrivate.h"

// Libraries also read and set properties that only Apple's UIKit has, such as `_backdropViewLayerGroupName`. Nearly all start with an underscore, and the list has
// others that LNPopupController uses. Here such a key is nil and can't be set, and the log says so once. Any other unknown key ends the app with the text
// that iOS has.
static BOOL IsPrivate(id object, NSString *key) {
  static NSSet *known; static dispatch_once_t first;
  dispatch_once(&first, ^{ known = [NSSet setWithObjects:@"visualProvider", @"visualStyle", @"floatingBarContainerView", @"toolbarOverlayInset", @"backgroundTransitionProgress", @"sidebarLayout", @"hostWindow", nil]; });
  if (![key hasPrefix:@"_"] && ![known containsObject:key]) return NO;
  static NSMutableSet *told; static dispatch_once_t once; dispatch_once(&once, ^{ told = [NSMutableSet new]; });
  NSString *name = [NSString stringWithFormat:@"%@.%@", [object class], key]; BOOL isNew;
  @synchronized (told) { isNew = ![told containsObject:name]; [told addObject:name]; }
  if (isNew) NSLog(@"tapsim doesn't have UIKit's private property %@. It reads as nil.", name);
  return YES;
}
static id Read(id object, NSString *key) {
  if (IsPrivate(object, key)) return nil;
  [NSException raise:NSUndefinedKeyException format:@"[<%@ %p> valueForUndefinedKey:]: this class is not key value coding-compliant for the key %@.", [object class], object, key];
  return nil;
}
static void Write(id object, NSString *key) {
  if (!IsPrivate(object, key)) [NSException raise:NSUndefinedKeyException format:@"[<%@ %p> setValue:forUndefinedKey:]: this class is not key value coding-compliant for the key %@.", [object class], object, key];
}
#define KEYS(type) @implementation type (SIMPrivateKeys) \
- (id)valueForUndefinedKey:(NSString *)key { return Read(self, key); } \
- (void)setValue:(id)value forUndefinedKey:(NSString *)key { Write(self, key); } \
@end
KEYS(UIResponder)
KEYS(UIBarItem)
KEYS(UIBarAppearance)
KEYS(UINavigationItem)
KEYS(UIScreen)
KEYS(UIVisualEffect)
KEYS(UIBackgroundConfiguration)
KEYS(UIGestureRecognizer)
KEYS(UIPresentationController)
