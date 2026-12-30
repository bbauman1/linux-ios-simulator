#import "UIKitPrivate.h"

NSNotificationName const UIPasteboardChangedNotification = @"UIPasteboardChangedNotification";
static NSString *const kText = @"public.utf8-plain-text", *const kURL = @"public.url", *const kImage = @"public.png", *const kColor = @"com.apple.uikit.color";

UIPasteboardOption const UIPasteboardOptionExpirationDate = @"UIPasteboardOptionExpirationDate", UIPasteboardOptionLocalOnly = @"UIPasteboardOptionLocalOnly";
UIApplicationOpenExternalURLOptionsKey const UIApplicationOpenURLOptionUniversalLinksOnly = @"UIApplicationOpenURLOptionUniversalLinksOnly";
@implementation UIPasteboard
- (void)setItems:(NSArray *)items options:(NSDictionary *)options { self.items = items; }
- (BOOL)containsPasteboardTypes:(NSArray<NSString *> *)types {
  for (NSDictionary *i in self.items) for (NSString *t in types) if (i[t]) return YES;
  return NO;
}
static NSMutableDictionary<NSString *, UIPasteboard *> *Boards(void) {
  static NSMutableDictionary *d;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ d = [NSMutableDictionary new]; });
  return d;
}
+ (UIPasteboard *)generalPasteboard { return [self pasteboardWithName:@"com.apple.UIKit.pboard.general" create:YES]; }
+ (UIPasteboard *)pasteboardWithName:(NSString *)n create:(BOOL)c {
  UIPasteboard *p = Boards()[n];
  if (!p && c) { p = [UIPasteboard new]; p->_name = [n copy]; p->_items = @[]; Boards()[n] = p; }
  return p;
}
+ (UIPasteboard *)pasteboardWithUniqueName { return [self pasteboardWithName:NSUUID.UUID.UUIDString create:YES]; }
- (void)setItems:(NSArray *)i {
  _items = [i copy] ?: @[];
  _changeCount++;
  [NSNotificationCenter.defaultCenter postNotificationName:UIPasteboardChangedNotification object:self];
}
- (NSInteger)numberOfItems { return (NSInteger)_items.count; }
- (id)valueForPasteboardType:(NSString *)t { return _items.firstObject[t]; }
- (void)setValue:(id)v forPasteboardType:(NSString *)t { self.items = v ? @[ @{t : v} ] : @[]; }
- (void)setData:(NSData *)d forPasteboardType:(NSString *)t { [self setValue:d forPasteboardType:t]; }
- (NSData *)dataForPasteboardType:(NSString *)t {
  id v = [self valueForPasteboardType:t];
  if ([v isKindOfClass:[NSString class]]) return [v dataUsingEncoding:NSUTF8StringEncoding];
  if ([v isKindOfClass:[UIImage class]]) return UIImagePNGRepresentation(v);
  return [v isKindOfClass:[NSData class]] ? v : nil;
}
- (NSArray *)strings {
  NSMutableArray *a = [NSMutableArray new];
  for (NSDictionary *d in _items) {
    id v = d[kText] ?: d[@"public.text"] ?: d[@"public.plain-text"];
    if ([v isKindOfClass:[NSData class]]) v = [[NSString alloc] initWithData:v encoding:NSUTF8StringEncoding];
    if ([v isKindOfClass:[NSString class]]) [a addObject:v];
  }
  return a.count ? a : nil;
}
- (void)setStrings:(NSArray *)s { NSMutableArray *a = [NSMutableArray new]; for (NSString *x in s) [a addObject:@{kText : x}]; self.items = a; }
- (NSString *)string { return self.strings.firstObject; }
- (void)setString:(NSString *)s { self.strings = s ? @[ s ] : nil; }
- (NSURL *)URL { return [self valueForPasteboardType:kURL]; }
- (void)setURL:(NSURL *)u { self.items = u ? @[ @{kURL : u, kText : u.absoluteString} ] : @[]; }
- (UIImage *)image { id v = [self valueForPasteboardType:kImage]; return [v isKindOfClass:[NSData class]] ? [UIImage imageWithData:v] : v; }
- (void)setImage:(UIImage *)i { [self setValue:i forPasteboardType:kImage]; }
- (UIColor *)color { return [self valueForPasteboardType:kColor]; }
- (void)setColor:(UIColor *)c { [self setValue:c forPasteboardType:kColor]; }
- (BOOL)hasStrings { return self.strings != nil; }
- (BOOL)hasURLs { return self.URL != nil; }
- (BOOL)hasImages { return self.image != nil; }
- (BOOL)hasColors { return self.color != nil; }
@end

NSString *const UIApplicationOpenSettingsURLString = @"app-settings:";
static NSMutableArray<NSURL *> *gOpened;
NSArray<NSURL *> *SIMHostOpenedURLs(void) { return [gOpened copy] ?: @[]; }
@implementation UIApplication (UIOpenURL)
- (BOOL)canOpenURL:(NSURL *)u { return [@[ @"http", @"https", @"mailto", @"tel", @"sms", @"app-settings" ] containsObject:u.scheme.lowercaseString ?: @""]; }
- (void)openURL:(NSURL *)u options:(NSDictionary *)o completionHandler:(void (^)(BOOL))done {
  BOOL ok = u && [self canOpenURL:u];
  if (ok) {
    if (!gOpened) gOpened = [NSMutableArray new];
    [gOpened addObject:u];
    NSLog(@"[UIKit] The app opens %@", u.absoluteString);
  }
  if (done) dispatch_async(dispatch_get_main_queue(), ^{ done(ok); });
}
@end
