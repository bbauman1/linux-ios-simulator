// Links that come into the app, as when another app or `tapsim open_url` opens one, and links of the app's own kind that it opens itself.
#import "UIKitPrivate.h"
#import "SIMHostPrivate.h"

@interface UIOpenURLContext ()
@property(nonatomic, readwrite, copy) NSURL *URL;
@property(nonatomic, readwrite, strong) UISceneOpenURLOptions *options;
@end
@interface UISceneOpenURLOptions ()
@property(nonatomic, readwrite) BOOL openInPlace;
@end
@implementation UIOpenURLContext
@end
@implementation UISceneOpenURLOptions
@end

// Swift's sides, which know the views and types that only exist there. A taker says if something in the app wanted the link.
static SIMLinkTaker gTakers[4];
static int gTakerCount;
void SIMAddLinkTaker(SIMLinkTaker t) { if (gTakerCount < 4) gTakers[gTakerCount++] = t; }
// A Swift delegate always answers; the default of a method that the app left out says so here.
static BOOL gIgnored;
void SIMIgnoreLink(void) { gIgnored = YES; }
BOOL SIMLinkWasIgnored(void) { BOOL was = gIgnored; gIgnored = NO; return was; }

static BOOL IsWeb(NSURL *u) { return [@[ @"http", @"https" ] containsObject:u.scheme.lowercaseString ?: @""]; }
BOOL SIMAppHasScheme(NSURL *u) {
  NSString *s = u.scheme.lowercaseString;
  for (NSDictionary *type in [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleURLTypes"])
    for (NSString *x in type[@"CFBundleURLSchemes"]) if (s && [x.lowercaseString isEqual:s]) return YES;
  return NO;
}
static BOOL TellDelegates(NSURL *u) {
  UIApplication *app = UIApplication.sharedApplication;
  id<UIApplicationDelegate> d = app.delegate;
  UIScene *s = app.connectedScenes.anyObject;
  gIgnored = NO;
  // With a scene of its own, or an App of SwiftUI, the app's delegate isn't asked.
  if (s.delegate || !d || SIMAppIsSwiftUI()) {
    if (![s.delegate respondsToSelector:@selector(scene:openURLContexts:)]) return NO;
    UIOpenURLContext *c = [UIOpenURLContext new];
    c.URL = u;
    c.options = [UISceneOpenURLOptions new];
    c.options.openInPlace = u.isFileURL && [[NSBundle.mainBundle objectForInfoDictionaryKey:@"LSSupportsOpeningDocumentsInPlace"] boolValue];
    [s.delegate scene:s openURLContexts:[NSSet setWithObject:c]];
    return !SIMLinkWasIgnored();
  }
  if ([d respondsToSelector:@selector(application:openURL:options:)] && [d application:app openURL:u options:@{}]) return YES;
  if ([d respondsToSelector:@selector(application:openURL:sourceApplication:annotation:)]) return [d application:app openURL:u sourceApplication:nil annotation:@{}];
  return [d respondsToSelector:@selector(application:handleOpenURL:)] && [d application:app handleOpenURL:u];
}
NSString *SIMHostOpenLink(NSString *text) {
  NSURL *u = [NSURL URLWithString:text];
  if (!u.scheme.length) return @"this is not a link: it needs a scheme, as in myapp://page";
  BOOL web = IsWeb(u), taken = NO;
  if (!web && !u.isFileURL && !SIMAppHasScheme(u))
    return [NSString stringWithFormat:@"the app doesn't open %@: links; its Info.plist lists the schemes it opens under CFBundleURLTypes", u.scheme];
  if (!web) taken = TellDelegates(u);
  for (int i = 0; i < gTakerCount; i++) if (gTakers[i](u.absoluteString.UTF8String, web)) taken = YES;
  return taken ? nil : web ? @"nothing in the app takes links to web pages" : @"the app has no handler for links";
}
