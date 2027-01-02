// Frameworks that are written in Swift, used from Objective-C: their classes, structures, constants and functions, and a subclass.
#import <CoreLocation/CoreLocation.h>
#import <UserNotifications/UserNotifications.h>
#import <ImageIO/ImageIO.h>
#import <WebKit/WebKit.h>
#import <AuthenticationServices/AuthenticationServices.h>
#import <DeviceCheck/DeviceCheck.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <SafariServices/SafariServices.h>
#import <Security/Security.h>
@import CoreMedia;
#import <StoreKit/StoreKit.h>
@import CoreSpotlight;
@import MobileCoreServices;
@import CoreText;

static int failed;
static void check(BOOL ok, NSString *what) { if (!ok) { failed = 1; printf("FAIL %s\n", what.UTF8String); } }

@interface CLLocation (Test)
- (BOOL)isNorthOf:(CLLocation *)other;
@end
@implementation CLLocation (Test)
- (BOOL)isNorthOf:(CLLocation *)other { return self.coordinate.latitude > other.coordinate.latitude; }
@end

@interface QuietWebView : WKWebView
@property(nonatomic, copy) NSString *note;
@end
@implementation QuietWebView
- (BOOL)canPerformAction:(SEL)action withSender:(id)sender { return action == @selector(share:) ? NO : [super canPerformAction:action withSender:sender]; }
- (void)share:(id)sender {}
- (BOOL)canGoBack { return YES; }
@end
@interface Pages : NSObject <WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler>
@end
@implementation Pages
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)action decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
  decisionHandler(action.navigationType == WKNavigationTypeLinkActivated ? WKNavigationActionPolicyCancel : WKNavigationActionPolicyAllow);
}
- (WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)action windowFeatures:(WKWindowFeatures *)features { return nil; }
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message {}
@end

/// What sign-in libraries do: a web session with an anchor, the keychain, and a check of the device.
@interface SignIn : NSObject <ASWebAuthenticationPresentationContextProviding>
@end
@implementation SignIn
- (ASPresentationAnchor)presentationAnchorForWebAuthenticationSession:(ASWebAuthenticationSession *)session { return [UIWindow new]; }
@end
/// Sign in with Apple, as Realm's package asks for it
@interface AppleSignIn : NSObject <ASAuthorizationControllerDelegate>
@property NSString *token, *user; @property NSError *error;
@end
@implementation AppleSignIn
- (void)authorizationController:(ASAuthorizationController *)controller didCompleteWithAuthorization:(ASAuthorization *)authorization {
  ASAuthorizationAppleIDCredential *c = (ASAuthorizationAppleIDCredential *)authorization.credential;
  self.token = [[NSString alloc] initWithData:c.identityToken encoding:NSUTF8StringEncoding]; self.user = c.user;
}
- (void)authorizationController:(ASAuthorizationController *)controller didCompleteWithError:(NSError *)error { self.error = error; }
@end
/// Hears that the person closed Safari's page. The other methods are left out, as most apps do.
@interface Reader : NSObject <SFSafariViewControllerDelegate>
@property BOOL done;
@end
@implementation Reader
- (void)safariViewControllerDidFinish:(SFSafariViewController *)controller { self.done = YES; }
@end
static void signIn(void) {
  Reader *reader = [Reader new]; SFSafariViewController *page = [[SFSafariViewController alloc] initWithURL:[NSURL URLWithString:@"https://example.org"]];
  page.delegate = reader; [page.delegate safariViewControllerDidFinish:page];
  check(reader.done && page.delegate == reader, @"Safari's delegate");
  SignIn *anchor = [SignIn new];
  ASWebAuthenticationSession *session = [[ASWebAuthenticationSession alloc] initWithURL:[NSURL URLWithString:@"https://example.org"] callbackURLScheme:@"app"
    completionHandler:^(NSURL *_Nullable url, NSError *_Nullable error) { (void)(error.code == ASWebAuthenticationSessionErrorCodeCanceledLogin); }];
  session.presentationContextProvider = anchor; session.prefersEphemeralWebBrowserSession = YES;
  check(session.presentationContextProvider == anchor && ASWebAuthenticationSessionErrorDomain.length > 0, @"web session");
  ASAuthorizationAppleIDRequest *request = [[ASAuthorizationAppleIDProvider new] createRequest]; request.requestedScopes = @[ASAuthorizationScopeEmail]; request.nonce = @"n";
  ASAuthorizationController *apple = [[ASAuthorizationController alloc] initWithAuthorizationRequests:@[request]]; AppleSignIn *signIn = [AppleSignIn new];
  apple.delegate = signIn; [apple performRequests];
  for (int i = 0; i < 100 && !signIn.error && !signIn.token; i++) [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
  check(getenv("SIM_APPLE_ID") ? signIn.user.length && signIn.token.length : signIn.error.code == ASAuthorizationErrorCanceled, @"sign in with Apple");
  NSExpression *choice = [NSExpression expressionForConditional:[NSPredicate predicateWithValue:YES] trueExpression:[NSExpression expressionForConstantValue:@1] falseExpression:[NSExpression expressionForConstantValue:@2]];
  check([choice.trueExpression.constantValue isEqual:@1] && [choice.falseExpression.constantValue isEqual:@2], @"parts of a conditional expression");
  NSError *error; LAContext *context = [LAContext new];
  BOOL can = [context canEvaluatePolicy:LAPolicyDeviceOwnerAuthenticationWithBiometrics error:&error];
  check(can ? !error : [error.domain isEqual:LAErrorDomain], @"local authentication");
  NSDictionary *query = @{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrAccount: @"nobody", (id)kSecReturnData: @YES};
  CFTypeRef found = NULL; check(SecItemCopyMatching((CFDictionaryRef)query, &found) == errSecItemNotFound && !found, @"keychain without a bridge");
  NSDictionary *item = @{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrAccount: @"me", (id)kSecAttrService: @"test"};
  SecItemDelete((CFDictionaryRef)item);
  NSMutableDictionary *adding = [item mutableCopy]; adding[(id)kSecValueData] = [@"secret" dataUsingEncoding:NSUTF8StringEncoding];
  adding[(id)kSecAttrAccessible] = (id)kSecAttrAccessibleAfterFirstUnlock;
  check(SecItemAdd((CFDictionaryRef)adding, NULL) == errSecSuccess && SecItemAdd((CFDictionaryRef)adding, NULL) == errSecDuplicateItem, @"add to the keychain");
  check(SecItemUpdate((CFDictionaryRef)item, (CFDictionaryRef)@{(id)kSecValueData: [@"new" dataUsingEncoding:NSUTF8StringEncoding]}) == errSecSuccess, @"change in the keychain");
  NSMutableDictionary *asking = [item mutableCopy]; asking[(id)kSecReturnData] = @YES; asking[(id)kSecReturnAttributes] = @YES; asking[(id)kSecMatchLimit] = (id)kSecMatchLimitOne;
  check(SecItemCopyMatching((CFDictionaryRef)asking, &found) == errSecSuccess, @"find in the keychain");
  NSDictionary *got = CFBridgingRelease(found);
  check([got[(id)kSecValueData] isEqual:[@"new" dataUsingEncoding:NSUTF8StringEncoding]] && [got[(id)kSecAttrAccount] isEqual:@"me"], @"what the keychain kept");
  check(SecItemDelete((CFDictionaryRef)item) == errSecSuccess && SecItemDelete((CFDictionaryRef)item) == errSecItemNotFound, @"delete from the keychain");
  check(CMTimeGetSeconds(CMTimeMake(3, 2)) == 1.5, @"module of CoreMedia");
  CGDataProviderRef bytes = CGDataProviderCreateWithFilename("../../rendering/fonts/TapsimRounded-Bold.ttf");
  CGFontRef font = CGFontCreateWithDataProvider(bytes); CGDataProviderRelease(bytes);
  check(font && CTFontManagerRegisterGraphicsFont(font, NULL), @"font from a file"); CGFontRelease(font);
  check(!CGDataProviderCreateWithFilename("/no/such/file"), @"no file");
}

/// A shop as older apps have it. No product is known here.
@interface Shop : NSObject <SKProductsRequestDelegate, SKPaymentTransactionObserver>
@property(nonatomic, copy) NSArray<NSString *> *missing;
@property(nonatomic) NSError *refused;
@property(nonatomic) NSInteger seen;
@property(nonatomic) BOOL finished, removed;
@end
@implementation Shop
- (void)productsRequest:(SKProductsRequest *)request didReceiveResponse:(SKProductsResponse *)response { self.missing = response.invalidProductIdentifiers; }
- (void)requestDidFinish:(SKRequest *)request { self.finished = YES; }
- (void)paymentQueue:(SKPaymentQueue *)queue updatedTransactions:(NSArray<SKPaymentTransaction *> *)transactions {
  for (SKPaymentTransaction *t in transactions) {
    self.seen += t.payment.quantity;
    if (t.transactionState == SKPaymentTransactionStateFailed) { self.refused = t.error; [queue finishTransaction:t]; }
  }
}
- (void)paymentQueue:(SKPaymentQueue *)queue removedTransactions:(NSArray<SKPaymentTransaction *> *)transactions { self.removed = YES; }
@end

int main(void) {
  @autoreleasepool {
    signIn();
    __block NSError *refused;
    [DCDevice.currentDevice generateTokenWithCompletionHandler:^(NSData *token, NSError *error) { refused = error; }];
    check(!DCDevice.currentDevice.supported && !DCAppAttestService.sharedService.isSupported && [refused.domain isEqual:DCErrorDomain] && refused.code == DCErrorFeatureUnsupported, @"device check");
    Shop *shop = [Shop new]; SKPaymentQueue *queue = SKPaymentQueue.defaultQueue; [queue addTransactionObserver:shop];
    SKProductsRequest *ask = [[SKProductsRequest alloc] initWithProductIdentifiers:[NSSet setWithObject:@"tea"]]; ask.delegate = shop; [ask start];
    SKProduct *tea = [SKProduct new]; [tea setValue:@"tea" forKey:@"productIdentifier"];
    SKMutablePayment *payment = [SKMutablePayment paymentWithProduct:tea]; payment.quantity = 2; [queue addPayment:payment];
    for (int i = 0; i < 100 && !(shop.finished && shop.removed); i++) [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
    check([shop.missing isEqual:@[@"tea"]] && shop.finished, @"asking for products");
    check(shop.seen == 4 && shop.removed && [shop.refused.domain isEqual:SKErrorDomain] && shop.refused.code == SKErrorStoreProductNotAvailable, @"buying");
    CLLocation *paris = [[CLLocation alloc] initWithLatitude:48.86611 longitude:2.31444], *rome = [[CLLocation alloc] initWithLatitude:41.9 longitude:12.5];
    CLLocationDistance far = [paris distanceFromLocation:rome];
    check(far > 1100000 && far < 1110000, @"distance"); check([paris isNorthOf:rome], @"category");
    CLCircularRegion *region = [[CLCircularRegion alloc] initWithCenter:CLLocationCoordinate2DMake(48.9, 2.3) radius:10000 identifier:@"city"];
    check([region containsCoordinate:paris.coordinate] && ![region containsCoordinate:rome.coordinate] && [region.identifier isEqual:@"city"], @"region");
    check(kCLLocationAccuracyBest == -1 && CLLocationCoordinate2DIsValid(paris.coordinate) && !CLLocationCoordinate2DIsValid(kCLLocationCoordinate2DInvalid), @"numbers");
    CLLocation *copy = [NSKeyedUnarchiver unarchiveObjectWithData:[NSKeyedArchiver archivedDataWithRootObject:paris]];
    check([copy distanceFromLocation:paris] == 0 && copy, @"archive");

    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init]; content.title = @"Hello";
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:@"one" content:content trigger:nil];
    check([request.content.title isEqual:@"Hello"] && [request.identifier isEqual:@"one"], @"notification");
    check((UNAuthorizationOptionBadge | UNAuthorizationOptionAlert) == 5 && UNAuthorizationStatusEphemeral == 4, @"options");
    check([UNUserNotificationCenter currentNotificationCenter] == [UNUserNotificationCenter currentNotificationCenter], @"center");
    check([CSSearchableItemActivityIdentifier isEqual:@"kCSSearchableItemActivityIdentifier"], @"string");

    CGColorSpaceRef colors = CGColorSpaceCreateDeviceRGB();
    CGContextRef drawing = CGBitmapContextCreate(NULL, 4, 3, 8, 0, colors, kCGImageAlphaPremultipliedLast);
    CGContextSetRGBFillColor(drawing, 1, 0, 0, 1); CGContextFillRect(drawing, CGRectMake(0, 0, 4, 3));
    CGImageRef red = CGBitmapContextCreateImage(drawing);
    NSMutableData *file = [NSMutableData data];
    CGImageDestinationRef out = CGImageDestinationCreateWithData((__bridge CFMutableDataRef)file, CFSTR("public.png"), 1, NULL);
    CGImageDestinationAddImage(out, red, NULL); check(CGImageDestinationFinalize(out), @"write a picture"); CFRelease(out);
    CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)file, (__bridge CFDictionaryRef)@{(id)kCGImageSourceShouldCache: @NO});
    check(source && CGImageSourceGetCount(source) == 1 && [(__bridge NSString *)CGImageSourceGetType(source) isEqual:@"public.png"], @"read a picture");
    NSDictionary *properties = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
    check([properties[(id)kCGImagePropertyPixelWidth] intValue] == 4, @"properties");
    CGImageRef again = CGImageSourceCreateImageAtIndex(source, 0, NULL);
    check(again && CGImageGetHeight(again) == 3, @"picture"); CGImageRelease(again); CFRelease(source); CGImageRelease(red); CGContextRelease(drawing); CGColorSpaceRelease(colors);

    WKWebViewConfiguration *settings = [[WKWebViewConfiguration alloc] init]; settings.suppressesIncrementalRendering = YES;
    Pages *pages = [Pages new]; [settings.userContentController addScriptMessageHandler:pages name:@"app"];
    QuietWebView *web = [[QuietWebView alloc] initWithFrame:CGRectMake(0, 0, 100, 50) configuration:settings];
    web.UIDelegate = pages; settings.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
    check(web.UIDelegate == pages && settings.mediaTypesRequiringUserActionForPlayback == 0 && [[WKWebViewConfiguration alloc] init].mediaTypesRequiringUserActionForPlayback == WKAudiovisualMediaTypeAll, @"web view's windows and media");
    web.navigationDelegate = pages; web.note = @"mine";
    check(web.navigationDelegate == pages && [web.note isEqual:@"mine"] && web.scrollView != nil && web.configuration.suppressesIncrementalRendering, @"web view");
    check(web.canGoBack && ![[[WKWebView alloc] initWithFrame:CGRectZero configuration:settings] canGoBack], @"override");
    check(![web canPerformAction:@selector(share:) withSender:nil], @"action");
    check([WKWebsiteDataTypeDiskCache isEqual:@"WKWebsiteDataTypeDiskCache"] && [WKWebsiteDataStore defaultDataStore].isPersistent, @"web data");
    NSUserActivity *activity = [[NSUserActivity alloc] initWithActivityType:@"org.example.page"]; activity.title = @"Page"; activity.eligibleForSearch = YES;
    activity.keywords = [NSSet setWithObject:@"one"]; activity.userInfo = @{@"a": @1}; [activity addUserInfoEntriesFromDictionary:@{@"b": @2}]; [activity becomeCurrent];
    check([activity.activityType isEqual:@"org.example.page"] && [activity.title isEqual:@"Page"] && activity.isEligibleForSearch && activity.isEligibleForHandoff && activity.keywords.count == 1 && activity.userInfo.count == 2, @"user activity");
    if (!failed) puts("ok Swift frameworks from Objective-C");
  }
  return failed;
}
