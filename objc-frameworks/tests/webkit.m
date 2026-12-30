#import <CloudKit/CloudKit.h>
#import <LinkPresentation/LinkPresentation.h>
#import <WebKit/WebKit.h>
static int failures;
#define CHECK(x) ((x) ? (void)0 : (void)(failures++, printf("FAILED webkit.m:%d: %s\n", __LINE__, #x)))
static void spin(BOOL (^done)(void)) {
  for (int i = 0; i < 200 && !done(); i++) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
  CHECK(done());
}
@interface PageLog : NSObject <WKNavigationDelegate>
@property NSMutableString *log;
@property BOOL refuse;
@end
@implementation PageLog
- (void)webView:(WKWebView *)w decidePolicyForNavigationAction:(WKNavigationAction *)a decisionHandler:(void (^)(WKNavigationActionPolicy))h {
  [_log appendFormat:@"ask %@ %d;", a.request.URL.host, a.targetFrame.mainFrame];
  h(_refuse ? WKNavigationActionPolicyCancel : WKNavigationActionPolicyAllow);
}
- (void)webView:(WKWebView *)w didStartProvisionalNavigation:(WKNavigation *)n { [_log appendFormat:@"start %d;", w.loading]; }
- (void)webView:(WKWebView *)w didFailProvisionalNavigation:(WKNavigation *)n withError:(NSError *)e { [_log appendFormat:@"fail %@ %d;", e.domain, w.loading]; }
@end
int RunWebKitTests(void);
int RunWebKitTests(void) {
  WKWebViewConfiguration *config = [WKWebViewConfiguration new];
  config.applicationNameForUserAgent = @"Test/1";
  [config.userContentController addUserScript:[[WKUserScript alloc] initWithSource:@"1" injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:YES]];
  WKWebView *web = [[WKWebView alloc] initWithFrame:CGRectMake(0, 0, 100, 80) configuration:config];
  config.applicationNameForUserAgent = @"Changed";
  CHECK([web.configuration.applicationNameForUserAgent isEqual:@"Test/1"] && web.configuration.userContentController.userScripts.count == 1);
  CHECK(web.scrollView.superview == web && web.scrollView.bounds.size.width == 100 && !web.canGoBack);
  PageLog *log = [PageLog new];
  log.log = [NSMutableString string];
  web.navigationDelegate = log;
  NSURLRequest *request = [NSURLRequest requestWithURL:[NSURL URLWithString:@"https://example.com/a"]];
  CHECK([web loadRequest:request] && web.loading && [web.URL.host isEqual:@"example.com"]);
  spin(^{ return (BOOL)!web.loading; });
  CHECK([log.log isEqual:@"ask example.com 1;start 1;fail WKErrorDomain 0;"]);
  // A second page replaces the first, which ends as cancelled. A refused page never starts.
  log.log = [NSMutableString string];
  log.refuse = YES;
  [web loadRequest:request];
  [web reload];
  spin(^{ return (BOOL)!web.loading; });
  CHECK([log.log isEqual:@"fail NSURLErrorDomain 0;ask example.com 1;"]);
  __block NSError *scriptError = nil;
  [web evaluateJavaScript:@"1 + 1" completionHandler:^(id value, NSError *error) { if (!value) scriptError = error; }];
  spin(^{ return (BOOL)(scriptError != nil); });
  id<WKScriptMessageHandler> handler = (id)log;
  WKUserContentController *scripts = [WKUserContentController new];
  [scripts addScriptMessageHandler:handler name:@"a"];
  BOOL threw = NO;
  @try { [scripts addScriptMessageHandler:handler name:@"a"]; } @catch (NSException *e) { threw = YES; }
  CHECK(threw);
  [scripts removeScriptMessageHandlerForName:@"a"];
  [scripts addScriptMessageHandler:handler name:@"a"];
  __block NSArray *cookies = nil;
  WKWebsiteDataStore *store = WKWebsiteDataStore.nonPersistentDataStore;
  NSHTTPCookie *cookie = [NSHTTPCookie cookieWithProperties:@{NSHTTPCookieName: @"n", NSHTTPCookieValue: @"v", NSHTTPCookieDomain: @"example.com", NSHTTPCookiePath: @"/"}];
  [store.httpCookieStore setCookie:cookie completionHandler:^{ [store.httpCookieStore getAllCookies:^(NSArray *all) { cookies = all; }]; }];
  spin(^{ return (BOOL)(cookies.count == 1); });

  __block NSError *cloudError = nil;
  [[CKContainer.defaultContainer databaseWithDatabaseScope:CKDatabaseScopePublic] fetchRecordWithID:[[CKRecordID alloc] initWithRecordName:@"r"]
                                                                                  completionHandler:^(CKRecord *record, NSError *error) { cloudError = error; }];
  spin(^{ return (BOOL)(cloudError.code == CKErrorNotAuthenticated && [cloudError.domain isEqual:CKErrorDomain]); });
  CKRecord *record = [[CKRecord alloc] initWithRecordType:@"T"];
  record[@"k"] = @3;
  CKRecord *copy = [record copy];
  record[@"k"] = nil;
  CHECK([copy[@"k"] isEqual:@3] && !record[@"k"] && [copy.recordID isEqual:record.recordID]);

  __block NSError *linkError = nil;
  NSURL *url = [NSURL URLWithString:@"https://example.com/a"];
  [[LPMetadataProvider new] startFetchingMetadataForURL:url completionHandler:^(LPLinkMetadata *m, NSError *error) { if (!m) linkError = error; }];
  spin(^{ return (BOOL)(linkError.code == LPErrorMetadataFetchFailed); });
  LPLinkView *link = [[LPLinkView alloc] initWithURL:url];
  CHECK([link.metadata.URL isEqual:url] && [link sizeThatFits:CGSizeMake(300, 0)].height > 40);
  return failures;
}
