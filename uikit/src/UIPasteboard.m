#import "UIKitPrivate.h"
#import "SIMHostPrivate.h"

NSNotificationName const UIPasteboardChangedNotification = @"UIPasteboardChangedNotification", UIPasteboardRemovedNotification = @"UIPasteboardRemovedNotification";
static NSString *const kText = @"public.utf8-plain-text", *const kURL = @"public.url", *const kImage = @"public.png", *const kColor = @"com.apple.uikit.color";

UIPasteboardName const UIPasteboardNameGeneral = @"com.apple.UIKit.pboard.general";
UIApplicationExtensionPointIdentifier const UIApplicationKeyboardExtensionPointIdentifier = @"com.apple.keyboard-service";
NSString *const UIPasteboardTypeAutomatic = @"com.apple.uikit.type-automatic";
UIPasteboardOption const UIPasteboardOptionExpirationDate = @"UIPasteboardOptionExpirationDate", UIPasteboardOptionLocalOnly = @"UIPasteboardOptionLocalOnly";
UIApplicationOpenExternalURLOptionsKey const UIApplicationOpenURLOptionUniversalLinksOnly = @"UIApplicationOpenURLOptionUniversalLinksOnly";
static NSDictionary *Typed(NSDictionary *d) {
  id v = d[UIPasteboardTypeAutomatic];
  if (!v) return d;
  NSMutableDictionary *m = [d mutableCopy];
  [m removeObjectForKey:UIPasteboardTypeAutomatic];
  if ([v isKindOfClass:[NSString class]]) m[kText] = v;
  else if ([v isKindOfClass:[NSURL class]]) { m[kURL] = v; m[kText] = [v absoluteString]; }
  else if ([v isKindOfClass:[UIImage class]]) m[kImage] = v;
  else if ([v isKindOfClass:[UIColor class]]) m[kColor] = v;
  return m;
}
static NSData *Bytes(id v) {
  if ([v isKindOfClass:[NSString class]]) return [v dataUsingEncoding:NSUTF8StringEncoding];
  if ([v isKindOfClass:[NSURL class]]) return [[v absoluteString] dataUsingEncoding:NSUTF8StringEncoding];
  if ([v isKindOfClass:[UIImage class]]) return UIImagePNGRepresentation(v);
  return [v isKindOfClass:[NSData class]] ? v : nil;
}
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
+ (UIPasteboard *)generalPasteboard { return [self pasteboardWithName:UIPasteboardNameGeneral create:YES]; }
+ (UIPasteboard *)pasteboardWithName:(UIPasteboardName)n create:(BOOL)c {
  UIPasteboard *p = Boards()[n];
  if (!p && c) { p = [UIPasteboard new]; p->_name = [n copy]; p->_items = @[]; Boards()[n] = p; }
  return p;
}
+ (UIPasteboard *)pasteboardWithUniqueName { return [self pasteboardWithName:NSUUID.UUID.UUIDString create:YES]; }
- (void)setItems:(NSArray *)i {
  NSMutableArray *a = [NSMutableArray new];
  for (NSDictionary *d in i) [a addObject:Typed(d)];
  _items = [a copy];
  _changeCount++;
  [NSNotificationCenter.defaultCenter postNotificationName:UIPasteboardChangedNotification object:self];
}
+ (void)removePasteboardWithName:(NSString *)n {
  UIPasteboard *p = n ? Boards()[n] : nil;
  if (!p || p == self.generalPasteboard) return;
  [Boards() removeObjectForKey:n];
  [NSNotificationCenter.defaultCenter postNotificationName:UIPasteboardRemovedNotification object:p];
}
- (void)addItems:(NSArray *)i { self.items = [_items arrayByAddingObjectsFromArray:i ?: @[]]; }
- (NSIndexSet *)simSet:(NSIndexSet *)s {
  NSIndexSet *all = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, _items.count)];
  if (!s) return all;
  NSMutableIndexSet *some = [NSMutableIndexSet new];
  for (NSUInteger i = 0; i < _items.count; i++) if ([s containsIndex:i]) [some addIndex:i];
  return some;
}
- (NSArray *)pasteboardTypes { return _items.firstObject.allKeys ?: @[]; }
- (NSArray *)pasteboardTypesForItemSet:(NSIndexSet *)s { NSMutableArray *a = [NSMutableArray new]; for (NSDictionary *d in [_items objectsAtIndexes:[self simSet:s]]) [a addObject:d.allKeys]; return a; }
- (BOOL)containsPasteboardTypes:(NSArray *)types inItemSet:(NSIndexSet *)s {
  // Every one of the items has to have one of the types.
  NSArray *all = [_items objectsAtIndexes:[self simSet:s]];
  for (NSDictionary *d in all) if (![d.allKeys firstObjectCommonWithArray:types]) return NO;
  return all.count > 0;
}
- (NSIndexSet *)itemSetWithPasteboardTypes:(NSArray *)types {
  NSIndexSet *s = [_items indexesOfObjectsPassingTest:^BOOL(NSDictionary *d, NSUInteger i, BOOL *stop) { return [d.allKeys firstObjectCommonWithArray:types] != nil; }];
  return s;
}
- (NSArray *)valuesForPasteboardType:(NSString *)t inItemSet:(NSIndexSet *)s {
  NSMutableArray *a = [NSMutableArray new];
  for (NSDictionary *d in [_items objectsAtIndexes:[self simSet:s]]) if (d[t]) [a addObject:d[t]];
  return a.count ? a : nil;
}
- (NSArray *)dataForPasteboardType:(NSString *)t inItemSet:(NSIndexSet *)s {
  NSMutableArray *a = [NSMutableArray new];
  for (id v in [self valuesForPasteboardType:t inItemSet:s]) { NSData *d = Bytes(v); if (d) [a addObject:d]; }
  return a.count ? a : nil;
}
- (NSInteger)numberOfItems { return (NSInteger)_items.count; }
- (id)valueForPasteboardType:(NSString *)t { return _items.firstObject[t]; }
- (void)setValue:(id)v forPasteboardType:(NSString *)t { self.items = v ? @[ @{t : v} ] : @[]; }
- (void)setData:(NSData *)d forPasteboardType:(NSString *)t { [self setValue:d forPasteboardType:t]; }
- (NSData *)dataForPasteboardType:(NSString *)t {
  return Bytes([self valueForPasteboardType:t]);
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
- (NSURL *)URL { return self.URLs.firstObject; }
- (void)setURL:(NSURL *)u { self.items = u ? @[ @{kURL : u, kText : u.absoluteString} ] : @[]; }
- (NSArray *)URLs {
  NSMutableArray *a = [NSMutableArray new];
  for (id v in [self valuesForPasteboardType:kURL inItemSet:nil]) {
    NSURL *u = [v isKindOfClass:[NSData class]] ? [NSURL URLWithString:[[NSString alloc] initWithData:v encoding:NSUTF8StringEncoding]] : [v isKindOfClass:[NSString class]] ? [NSURL URLWithString:v] : v;
    if (u) [a addObject:u];
  }
  return a.count ? a : nil;
}
- (void)setURLs:(NSArray *)us { NSMutableArray *a = [NSMutableArray new]; for (NSURL *u in us) [a addObject:@{kURL : u, kText : u.absoluteString}]; self.items = a; }
- (NSArray *)images {
  NSMutableArray *a = [NSMutableArray new];
  for (NSDictionary *d in _items) {
    id v = d[kImage] ?: d[@"public.jpeg"] ?: d[@"public.image"];
    if ([v isKindOfClass:[NSData class]]) v = [UIImage imageWithData:v];
    if ([v isKindOfClass:[UIImage class]]) [a addObject:v];
  }
  return a.count ? a : nil;
}
- (void)setImages:(NSArray *)is { NSMutableArray *a = [NSMutableArray new]; for (UIImage *i in is) [a addObject:@{kImage : i}]; self.items = a; }
- (NSArray *)colors { return [self valuesForPasteboardType:kColor inItemSet:nil]; }
- (void)setColors:(NSArray *)cs { NSMutableArray *a = [NSMutableArray new]; for (UIColor *c in cs) [a addObject:@{kColor : c}]; self.items = a; }
- (UIImage *)image { return self.images.firstObject; }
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
- (BOOL)openURL:(NSURL *)u {
  if (!u || ![self canOpenURL:u]) return NO;
  [self openURL:u options:@{} completionHandler:nil];
  return YES;
}
- (BOOL)canOpenURL:(NSURL *)u { return SIMAppHasScheme(u) || [@[ @"http", @"https", @"mailto", @"tel", @"sms", @"app-settings" ] containsObject:u.scheme.lowercaseString ?: @""]; }
- (void)openURL:(NSURL *)u options:(NSDictionary *)o completionHandler:(void (^)(BOOL))done {
  BOOL ok = u && [self canOpenURL:u];
  if (ok && SIMAppHasScheme(u) && ![o[UIApplicationOpenURLOptionUniversalLinksOnly] boolValue]) {  // a link to the app itself
    dispatch_async(dispatch_get_main_queue(), ^{ SIMHostOpenLink(u.absoluteString); if (done) done(YES); });
    return;
  }
  if (ok) {
    if (!gOpened) gOpened = [NSMutableArray new];
    [gOpened addObject:u];
    NSLog(@"[UIKit] The app opens %@", u.absoluteString);
  }
  if (done) dispatch_async(dispatch_get_main_queue(), ^{ done(ok); });
}
@end
