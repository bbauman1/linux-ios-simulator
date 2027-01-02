// WebKit without a web engine: settings are kept, and loading a page or running a script reports an error.
#import <WebKit/WebKit.h>
NSErrorDomain const WKErrorDomain = @"WKErrorDomain";
#define NAME(n) NSString *const n = @#n;
NAME(WKWebsiteDataTypeFetchCache) NAME(WKWebsiteDataTypeDiskCache) NAME(WKWebsiteDataTypeMemoryCache) NAME(WKWebsiteDataTypeOfflineWebApplicationCache)
NAME(WKWebsiteDataTypeCookies) NAME(WKWebsiteDataTypeSessionStorage) NAME(WKWebsiteDataTypeLocalStorage) NAME(WKWebsiteDataTypeWebSQLDatabases)
NAME(WKWebsiteDataTypeIndexedDBDatabases) NAME(WKWebsiteDataTypeServiceWorkerRegistrations)

static NSError *noEngine(NSInteger code, NSURL *url) {
    NSMutableDictionary *info = [@{NSLocalizedDescriptionKey: @"Web pages don't load here, because tapsim has no web engine."} mutableCopy];
    if (url) info[@"NSErrorFailingURLKey"] = url;
    return [NSError errorWithDomain:WKErrorDomain code:code userInfo:info];
}
static void later(void (^block)(void)) { if (block) dispatch_async(dispatch_get_main_queue(), block); }

@implementation WKContentWorld
- (instancetype)initNamed:(NSString *)name { if ((self = [super init])) _name = [name copy]; return self; }
+ (WKContentWorld *)pageWorld { static WKContentWorld *w; static dispatch_once_t o; dispatch_once(&o, ^{ w = [[self alloc] initNamed:nil]; }); return w; }
+ (WKContentWorld *)defaultClientWorld { static WKContentWorld *w; static dispatch_once_t o; dispatch_once(&o, ^{ w = [[self alloc] initNamed:nil]; }); return w; }
+ (WKContentWorld *)worldWithName:(NSString *)name {
    static NSMutableDictionary *worlds; static dispatch_once_t o; dispatch_once(&o, ^{ worlds = [NSMutableDictionary new]; });
    @synchronized(worlds) { return worlds[name] ?: (worlds[name] = [[self alloc] initNamed:name]); }
}
@end
@implementation WKSecurityOrigin
@synthesize protocol = _protocol;
- (instancetype)initWithURL:(NSURL *)url {
    if ((self = [super init])) { _protocol = [url.scheme copy] ?: @""; _host = [url.host copy] ?: @""; _port = url.port.integerValue; }
    return self;
}
@end
@implementation WKFrameInfo
- (instancetype)initWithRequest:(NSURLRequest *)request webView:(WKWebView *)webView {
    if ((self = [super init])) { _mainFrame = YES; _request = [request copy]; _webView = webView; _securityOrigin = [[WKSecurityOrigin alloc] initWithURL:request.URL]; }
    return self;
}
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation WKUserScript
- (instancetype)initWithSource:(NSString *)source injectionTime:(WKUserScriptInjectionTime)time forMainFrameOnly:(BOOL)mainFrameOnly {
    return [self initWithSource:source injectionTime:time forMainFrameOnly:mainFrameOnly inContentWorld:WKContentWorld.pageWorld];
}
- (instancetype)initWithSource:(NSString *)source injectionTime:(WKUserScriptInjectionTime)time forMainFrameOnly:(BOOL)mainFrameOnly inContentWorld:(WKContentWorld *)world {
    if ((self = [super init])) { _source = [source copy]; _injectionTime = time; _forMainFrameOnly = mainFrameOnly; }
    return self;
}
- (id)copyWithZone:(NSZone *)zone { return self; }
@end
@implementation WKScriptMessage
@end
@implementation WKContentRuleList
- (instancetype)initWithIdentifier:(NSString *)identifier { if ((self = [super init])) _identifier = [identifier copy]; return self; }
@end
@implementation WKContentRuleListStore { NSMutableDictionary<NSString *, WKContentRuleList *> *_lists; }
- (instancetype)init { if ((self = [super init])) _lists = [NSMutableDictionary new]; return self; }
+ (instancetype)defaultStore { static WKContentRuleListStore *s; static dispatch_once_t o; dispatch_once(&o, ^{ s = [self new]; }); return s; }
+ (instancetype)storeWithURL:(NSURL *)url { return [self new]; }
- (void)compileContentRuleListForIdentifier:(NSString *)identifier encodedContentRuleList:(NSString *)rules completionHandler:(void (^)(WKContentRuleList *, NSError *))handler {
    NSData *data = [rules dataUsingEncoding:NSUTF8StringEncoding];
    BOOL valid = data && [[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] isKindOfClass:NSArray.class];
    WKContentRuleList *list = valid ? [[WKContentRuleList alloc] initWithIdentifier:identifier] : nil;
    later(^{
        if (list) self->_lists[identifier] = list;
        if (handler) handler(list, list ? nil : [NSError errorWithDomain:WKErrorDomain code:WKErrorContentRuleListStoreCompileFailed userInfo:nil]);
    });
}
- (void)lookUpContentRuleListForIdentifier:(NSString *)identifier completionHandler:(void (^)(WKContentRuleList *, NSError *))handler {
    later(^{
        WKContentRuleList *list = self->_lists[identifier];
        if (handler) handler(list, list ? nil : [NSError errorWithDomain:WKErrorDomain code:WKErrorContentRuleListStoreLookUpFailed userInfo:nil]);
    });
}
- (void)getAvailableContentRuleListIdentifiers:(void (^)(NSArray<NSString *> *))handler { later(^{ if (handler) handler(self->_lists.allKeys); }); }
- (void)removeContentRuleListForIdentifier:(NSString *)identifier completionHandler:(void (^)(NSError *))handler {
    later(^{
        BOOL found = self->_lists[identifier] != nil;
        [self->_lists removeObjectForKey:identifier];
        if (handler) handler(found ? nil : [NSError errorWithDomain:WKErrorDomain code:WKErrorContentRuleListStoreRemoveFailed userInfo:nil]);
    });
}
@end
@implementation WKUserContentController { NSMutableArray<WKUserScript *> *_scripts; NSMutableDictionary<NSArray *, id> *_handlers; }
- (instancetype)init { if ((self = [super init])) { _scripts = [NSMutableArray new]; _handlers = [NSMutableDictionary new]; } return self; }
- (NSArray<WKUserScript *> *)userScripts { return [_scripts copy]; }
- (void)addUserScript:(WKUserScript *)script { [_scripts addObject:script]; }
- (void)removeAllUserScripts { [_scripts removeAllObjects]; }
- (void)add:(id)handler world:(WKContentWorld *)world name:(NSString *)name {
    NSArray *key = @[[NSValue valueWithPointer:(__bridge void *)world], name];
    if (_handlers[key]) [NSException raise:NSInvalidArgumentException format:@"Attempt to add script message handler with name '%@' when one already exists.", name];
    _handlers[key] = handler;
}
- (void)addScriptMessageHandler:(id<WKScriptMessageHandler>)handler name:(NSString *)name { [self add:handler world:WKContentWorld.pageWorld name:name]; }
- (void)addScriptMessageHandler:(id<WKScriptMessageHandler>)handler contentWorld:(WKContentWorld *)world name:(NSString *)name { [self add:handler world:world name:name]; }
- (void)addScriptMessageHandlerWithReply:(id<WKScriptMessageHandlerWithReply>)handler contentWorld:(WKContentWorld *)world name:(NSString *)name { [self add:handler world:world name:name]; }
- (void)removeScriptMessageHandlerForName:(NSString *)name { [self removeScriptMessageHandlerForName:name contentWorld:WKContentWorld.pageWorld]; }
- (void)removeScriptMessageHandlerForName:(NSString *)name contentWorld:(WKContentWorld *)world { [_handlers removeObjectForKey:@[[NSValue valueWithPointer:(__bridge void *)world], name]]; }
- (void)removeAllScriptMessageHandlers { [_handlers removeAllObjects]; }
- (void)addContentRuleList:(WKContentRuleList *)list {}
- (void)removeContentRuleList:(WKContentRuleList *)list {}
- (void)removeAllContentRuleLists {}
@end
@implementation WKHTTPCookieStore { NSMutableArray<NSHTTPCookie *> *_cookies; NSHashTable *_observers; }
- (instancetype)init { if ((self = [super init])) { _cookies = [NSMutableArray new]; _observers = [NSHashTable weakObjectsHashTable]; } return self; }
- (void)changed { for (id<WKHTTPCookieStoreObserver> o in _observers.allObjects) if ([o respondsToSelector:@selector(cookiesDidChangeInCookieStore:)]) [o cookiesDidChangeInCookieStore:self]; }
- (void)drop:(NSHTTPCookie *)cookie {
    for (NSHTTPCookie *c in [_cookies copy]) if ([c.name isEqual:cookie.name] && [c.domain isEqual:cookie.domain] && [c.path isEqual:cookie.path]) [_cookies removeObject:c];
}
- (void)removeAll { if (_cookies.count) { [_cookies removeAllObjects]; [self changed]; } }
- (void)getAllCookies:(void (^)(NSArray<NSHTTPCookie *> *))handler { later(^{ handler([self->_cookies copy]); }); }
- (void)setCookie:(NSHTTPCookie *)cookie completionHandler:(void (^)(void))handler { later(^{ [self drop:cookie]; [self->_cookies addObject:cookie]; [self changed]; if (handler) handler(); }); }
- (void)deleteCookie:(NSHTTPCookie *)cookie completionHandler:(void (^)(void))handler { later(^{ [self drop:cookie]; [self changed]; if (handler) handler(); }); }
- (void)addObserver:(id<WKHTTPCookieStoreObserver>)observer { [_observers addObject:observer]; }
- (void)removeObserver:(id<WKHTTPCookieStoreObserver>)observer { [_observers removeObject:observer]; }
@end
@implementation WKWebsiteDataRecord
@end
@implementation WKWebsiteDataStore
- (instancetype)initPersistent:(BOOL)persistent { if ((self = [super init])) { _persistent = persistent; _httpCookieStore = [WKHTTPCookieStore new]; } return self; }
+ (WKWebsiteDataStore *)defaultDataStore { static WKWebsiteDataStore *s; static dispatch_once_t o; dispatch_once(&o, ^{ s = [[self alloc] initPersistent:YES]; }); return s; }
+ (WKWebsiteDataStore *)dataStoreForIdentifier:(NSUUID *)identifier {
  static NSMutableDictionary *all; static dispatch_once_t o; dispatch_once(&o, ^{ all = [NSMutableDictionary new]; });
  @synchronized(all) {
    WKWebsiteDataStore *s = all[identifier];
    if (!s) { s = [[self alloc] initPersistent:YES]; s->_identifier = [identifier copy]; all[identifier] = s; }
    return s;
  }
}
+ (WKWebsiteDataStore *)nonPersistentDataStore { return [[self alloc] initPersistent:NO]; }
+ (NSSet<NSString *> *)allWebsiteDataTypes {
    return [NSSet setWithObjects:WKWebsiteDataTypeFetchCache, WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeOfflineWebApplicationCache, WKWebsiteDataTypeCookies,
        WKWebsiteDataTypeSessionStorage, WKWebsiteDataTypeLocalStorage, WKWebsiteDataTypeWebSQLDatabases, WKWebsiteDataTypeIndexedDBDatabases, WKWebsiteDataTypeServiceWorkerRegistrations, nil];
}
- (void)fetchDataRecordsOfTypes:(NSSet<NSString *> *)types completionHandler:(void (^)(NSArray<WKWebsiteDataRecord *> *))handler { later(^{ handler(@[]); }); }
- (void)removeDataOfTypes:(NSSet<NSString *> *)types forDataRecords:(NSArray<WKWebsiteDataRecord *> *)records completionHandler:(void (^)(void))handler { later(handler); }
- (void)removeDataOfTypes:(NSSet<NSString *> *)types modifiedSince:(NSDate *)date completionHandler:(void (^)(void))handler {
    later(^{ if ([types containsObject:WKWebsiteDataTypeCookies]) [self.httpCookieStore removeAll]; handler(); });
}
@end
@implementation WKProcessPool
@end
@implementation WKPreferences
- (instancetype)init { if ((self = [super init])) { _javaScriptEnabled = _fraudulentWebsiteWarningEnabled = _textInteractionEnabled = _siteSpecificQuirksModeEnabled = YES; } return self; }
- (id)copyWithZone:(NSZone *)zone {
    WKPreferences *c = [WKPreferences new];
    c->_minimumFontSize = _minimumFontSize; c->_javaScriptEnabled = _javaScriptEnabled; c->_javaScriptCanOpenWindowsAutomatically = _javaScriptCanOpenWindowsAutomatically;
    c->_fraudulentWebsiteWarningEnabled = _fraudulentWebsiteWarningEnabled; c->_textInteractionEnabled = _textInteractionEnabled; c->_elementFullscreenEnabled = _elementFullscreenEnabled;
    c->_siteSpecificQuirksModeEnabled = _siteSpecificQuirksModeEnabled; c->_shouldPrintBackgrounds = _shouldPrintBackgrounds;
    return c;
}
@end
@interface WKWebpagePreferences () <NSCopying>
@end
@implementation WKWebpagePreferences
- (instancetype)init { if ((self = [super init])) _allowsContentJavaScript = YES; return self; }
- (id)copyWithZone:(NSZone *)zone {
    WKWebpagePreferences *c = [WKWebpagePreferences new];
    c->_preferredContentMode = _preferredContentMode; c->_allowsContentJavaScript = _allowsContentJavaScript; c->_lockdownModeEnabled = _lockdownModeEnabled;
    return c;
}
@end
@implementation WKWebViewConfiguration { NSMutableDictionary<NSString *, id<WKURLSchemeHandler>> *_schemes; }
- (instancetype)init {
    if ((self = [super init])) {
        _processPool = [WKProcessPool new]; _preferences = [WKPreferences new]; _userContentController = [WKUserContentController new];
        _websiteDataStore = WKWebsiteDataStore.defaultDataStore; _defaultWebpagePreferences = [WKWebpagePreferences new];
        _allowsAirPlayForMediaPlayback = _allowsPictureInPictureMediaPlayback = _upgradeKnownHostsToHTTPS = YES;
        _mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeAll; _mediaPlaybackRequiresUserAction = YES;
        _schemes = [NSMutableDictionary new];
    }
    return self;
}
- (void)setDefaultWebpagePreferences:(WKWebpagePreferences *)p { _defaultWebpagePreferences = [p copy] ?: [WKWebpagePreferences new]; }
- (id)copyWithZone:(NSZone *)zone {
    WKWebViewConfiguration *c = [[self class] new];
    c->_processPool = _processPool; c->_preferences = _preferences; c->_userContentController = _userContentController; c->_websiteDataStore = _websiteDataStore;
    c->_defaultWebpagePreferences = [_defaultWebpagePreferences copy]; c->_applicationNameForUserAgent = _applicationNameForUserAgent;
    c->_suppressesIncrementalRendering = _suppressesIncrementalRendering; c->_allowsAirPlayForMediaPlayback = _allowsAirPlayForMediaPlayback;
    c->_allowsInlineMediaPlayback = _allowsInlineMediaPlayback; c->_allowsPictureInPictureMediaPlayback = _allowsPictureInPictureMediaPlayback;
    c->_mediaPlaybackRequiresUserAction = _mediaPlaybackRequiresUserAction; c->_limitsNavigationsToAppBoundDomains = _limitsNavigationsToAppBoundDomains;
    c->_upgradeKnownHostsToHTTPS = _upgradeKnownHostsToHTTPS; c->_ignoresViewportScaleLimits = _ignoresViewportScaleLimits;
    c->_mediaTypesRequiringUserActionForPlayback = _mediaTypesRequiringUserActionForPlayback; c->_dataDetectorTypes = _dataDetectorTypes;
    c->_selectionGranularity = _selectionGranularity; c->_schemes = [_schemes mutableCopy];
    return c;
}
- (void)setURLSchemeHandler:(id<WKURLSchemeHandler>)handler forURLScheme:(NSString *)scheme {
    if ([WKWebView handlesURLScheme:scheme]) [NSException raise:NSInvalidArgumentException format:@"'%@' is a URL scheme that WKWebView handles natively", scheme];
    scheme = scheme.lowercaseString;
    if (handler && _schemes[scheme]) [NSException raise:NSInvalidArgumentException format:@"URL scheme '%@' already has a registered URL scheme handler", scheme];
    if (handler) _schemes[scheme] = handler; else [_schemes removeObjectForKey:scheme];
}
- (id<WKURLSchemeHandler>)urlSchemeHandlerForURLScheme:(NSString *)scheme { return _schemes[scheme.lowercaseString]; }
@end
@implementation WKNavigation
- (WKContentMode)effectiveContentMode { return WKContentModeMobile; }
@end
@implementation WKNavigationAction
- (instancetype)initWithRequest:(NSURLRequest *)request webView:(WKWebView *)webView type:(WKNavigationType)type {
    if ((self = [super init])) { _request = [request copy]; _navigationType = type; _sourceFrame = _targetFrame = [[WKFrameInfo alloc] initWithRequest:request webView:webView]; }
    return self;
}
@end
#define EMPTY(c) @implementation c @end
EMPTY(WKNavigationResponse) EMPTY(WKWindowFeatures) EMPTY(WKOpenPanelParameters) EMPTY(WKContextMenuElementInfo) EMPTY(WKBackForwardListItem)
@implementation WKBackForwardList
- (WKBackForwardListItem *)itemAtIndex:(NSInteger)index { return nil; }
- (NSArray *)backList { return @[]; }
- (NSArray *)forwardList { return @[]; }
@end
@implementation WKDownload
@synthesize progress = _progress;
- (NSProgress *)progress { return _progress ?: (_progress = [NSProgress progressWithTotalUnitCount:-1]); }
- (void)cancel:(void (^)(NSData *))handler { later(^{ if (handler) handler(nil); }); }
@end
@implementation WKSnapshotConfiguration
- (instancetype)init { if ((self = [super init])) { _rect = CGRectNull; _afterScreenUpdates = YES; } return self; }
- (id)copyWithZone:(NSZone *)zone { WKSnapshotConfiguration *c = [WKSnapshotConfiguration new]; c.rect = _rect; c.snapshotWidth = _snapshotWidth; c.afterScreenUpdates = _afterScreenUpdates; return c; }
@end
@implementation WKPDFConfiguration
- (instancetype)init { if ((self = [super init])) _rect = CGRectNull; return self; }
- (id)copyWithZone:(NSZone *)zone { WKPDFConfiguration *c = [WKPDFConfiguration new]; c.rect = _rect; return c; }
@end

@interface WKWebView ()
@property(nullable, nonatomic, readwrite, copy) NSURL *URL;
@property(nonatomic, readwrite, getter=isLoading) BOOL loading;
@property(nonatomic, readwrite) double estimatedProgress;
@end
@implementation WKWebView { WKNavigation *_current; NSURLRequest *_last; }
- (void)setUp:(WKWebViewConfiguration *)configuration {
    _configuration = [configuration copy]; _backForwardList = [WKBackForwardList new]; _allowsLinkPreview = YES; _pageZoom = 1;
    _scrollView = [[UIScrollView alloc] initWithFrame:self.bounds];
    _scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.backgroundColor = _scrollView.backgroundColor = UIColor.systemBackgroundColor;
    [self addSubview:_scrollView];
}
- (instancetype)initWithFrame:(CGRect)frame { return [self initWithFrame:frame configuration:[WKWebViewConfiguration new]]; }
- (instancetype)initWithFrame:(CGRect)frame configuration:(WKWebViewConfiguration *)configuration { if ((self = [super initWithFrame:frame])) [self setUp:configuration]; return self; }
- (instancetype)initWithCoder:(NSCoder *)coder { if ((self = [super initWithCoder:coder])) [self setUp:[WKWebViewConfiguration new]]; return self; }
- (UIColor *)underPageBackgroundColor { return _underPageBackgroundColor ?: self.backgroundColor; }

- (void)finish:(WKNavigation *)navigation url:(NSURL *)url error:(NSError *)error {
    if (_current != navigation) return;
    _current = nil; self.loading = NO; self.URL = nil;
    id<WKNavigationDelegate> d = self.navigationDelegate;
    if ([d respondsToSelector:@selector(webView:didFailProvisionalNavigation:withError:)]) [d webView:self didFailProvisionalNavigation:navigation withError:error];
}
- (void)start:(WKNavigation *)navigation url:(NSURL *)url {
    if (_current != navigation) return;
    id<WKNavigationDelegate> d = self.navigationDelegate;
    if ([d respondsToSelector:@selector(webView:didStartProvisionalNavigation:)]) [d webView:self didStartProvisionalNavigation:navigation];
    later(^{ [self finish:navigation url:url error:noEngine(WKErrorUnknown, url)]; });
}
// Asks the delegate first, as for a real page, then reports the start and the error.
- (WKNavigation *)load:(NSURLRequest *)request type:(WKNavigationType)type {
    WKNavigation *navigation = [WKNavigation new];
    [self stopLoading];
    _current = navigation; _last = [request copy]; self.URL = request.URL; self.loading = YES; self.estimatedProgress = 0.1;
    later(^{
        if (self->_current != navigation) return;
        id<WKNavigationDelegate> d = self.navigationDelegate;
        WKNavigationAction *action = [[WKNavigationAction alloc] initWithRequest:request webView:self type:type];
        void (^decided)(WKNavigationActionPolicy) = ^(WKNavigationActionPolicy policy) {
            if (policy == WKNavigationActionPolicyAllow) return [self start:navigation url:request.URL];
            if (self->_current == navigation) { self->_current = nil; self.loading = NO; self.URL = nil; }
        };
        if ([d respondsToSelector:@selector(webView:decidePolicyForNavigationAction:preferences:decisionHandler:)])
            [d webView:self decidePolicyForNavigationAction:action preferences:[self.configuration.defaultWebpagePreferences copy] decisionHandler:^(WKNavigationActionPolicy p, WKWebpagePreferences *x) { decided(p); }];
        else if ([d respondsToSelector:@selector(webView:decidePolicyForNavigationAction:decisionHandler:)])
            [d webView:self decidePolicyForNavigationAction:action decisionHandler:decided];
        else decided(WKNavigationActionPolicyAllow);
    });
    return navigation;
}
- (WKNavigation *)loadRequest:(NSURLRequest *)request { return [self load:request type:WKNavigationTypeOther]; }
- (WKNavigation *)loadFileURL:(NSURL *)url allowingReadAccessToURL:(NSURL *)access { return [self loadRequest:[NSURLRequest requestWithURL:url]]; }
- (WKNavigation *)loadHTMLString:(NSString *)string baseURL:(NSURL *)base { return [self loadRequest:[NSURLRequest requestWithURL:base ?: [NSURL URLWithString:@"about:blank"]]]; }
- (WKNavigation *)loadData:(NSData *)data MIMEType:(NSString *)type characterEncodingName:(NSString *)encoding baseURL:(NSURL *)base { return [self loadHTMLString:@"" baseURL:base]; }
- (WKNavigation *)goToBackForwardListItem:(WKBackForwardListItem *)item { return nil; }
- (WKNavigation *)goBack { return nil; }
- (WKNavigation *)goForward { return nil; }
- (WKNavigation *)reload { return _last ? [self load:_last type:WKNavigationTypeReload] : nil; }
- (WKNavigation *)reloadFromOrigin { return [self reload]; }
- (void)stopLoading {
    WKNavigation *navigation = _current; NSURL *url = self.URL;
    if (navigation) [self finish:navigation url:url error:[NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil]];
}
- (BOOL)hasOnlySecureContent { return NO; }
- (BOOL)canGoBack { return NO; }
- (BOOL)canGoForward { return NO; }
- (void)evaluateJavaScript:(NSString *)script completionHandler:(void (^)(id, NSError *))handler { later(^{ if (handler) handler(nil, noEngine(WKErrorJavaScriptExceptionOccurred, nil)); }); }
- (void)evaluateJavaScript:(NSString *)script inFrame:(WKFrameInfo *)frame inContentWorld:(WKContentWorld *)world completionHandler:(void (^)(id, NSError *))handler { [self evaluateJavaScript:script completionHandler:handler]; }
- (void)callAsyncJavaScript:(NSString *)body arguments:(NSDictionary<NSString *, id> *)arguments inFrame:(WKFrameInfo *)frame inContentWorld:(WKContentWorld *)world completionHandler:(void (^)(id, NSError *))handler { [self evaluateJavaScript:body completionHandler:handler]; }
- (void)takeSnapshotWithConfiguration:(WKSnapshotConfiguration *)configuration completionHandler:(void (^)(UIImage *, NSError *))handler { later(^{ handler(nil, noEngine(WKErrorUnknown, nil)); }); }
- (void)createPDFWithConfiguration:(WKPDFConfiguration *)configuration completionHandler:(void (^)(NSData *, NSError *))handler { later(^{ handler(nil, noEngine(WKErrorUnknown, nil)); }); }
- (void)createWebArchiveDataWithCompletionHandler:(void (^)(NSData *, NSError *))handler { later(^{ handler(nil, noEngine(WKErrorUnknown, nil)); }); }
- (void)closeAllMediaPresentationsWithCompletionHandler:(void (^)(void))handler { later(handler); }
- (void)pauseAllMediaPlaybackWithCompletionHandler:(void (^)(void))handler { later(handler); }
- (void)setAllMediaPlaybackSuspended:(BOOL)suspended completionHandler:(void (^)(void))handler { later(handler); }
- (void)requestMediaPlaybackStateWithCompletionHandler:(void (^)(WKMediaPlaybackState))handler { later(^{ handler(WKMediaPlaybackStateNone); }); }
- (void)setCameraCaptureState:(WKMediaCaptureState)state completionHandler:(void (^)(void))handler { later(handler); }
- (void)setMicrophoneCaptureState:(WKMediaCaptureState)state completionHandler:(void (^)(void))handler { later(handler); }
+ (BOOL)handlesURLScheme:(NSString *)scheme { return [@[@"http", @"https", @"file", @"about", @"data", @"blob", @"ws", @"wss", @"javascript"] containsObject:scheme.lowercaseString]; }
@end
