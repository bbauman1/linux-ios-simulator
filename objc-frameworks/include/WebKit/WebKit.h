#pragma once
// WebKit's names and settings. There is no web engine: a page that is loaded reports an error to the navigation delegate,
// and scripts report an error to their completion handler. Everything an app sets can be read back.
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@class WKWebView, WKFrameInfo, WKNavigation, WKDownload, WKUserContentController, WKContentWorld, WKWebsiteDataStore, WKHTTPCookieStore, WKPreferences;

extern NSErrorDomain const WKErrorDomain;
typedef NS_ERROR_ENUM(WKErrorDomain, WKErrorCode) {
    WKErrorUnknown = 1, WKErrorWebContentProcessTerminated, WKErrorWebViewInvalidated, WKErrorJavaScriptExceptionOccurred,
    WKErrorJavaScriptResultTypeIsUnsupported, WKErrorContentRuleListStoreCompileFailed, WKErrorContentRuleListStoreLookUpFailed,
    WKErrorContentRuleListStoreRemoveFailed, WKErrorContentRuleListStoreVersionMismatch, WKErrorAttributedStringContentFailedToLoad,
    WKErrorAttributedStringContentLoadTimedOut, WKErrorJavaScriptInvalidFrameTarget, WKErrorNavigationAppBoundDomain,
    WKErrorJavaScriptAppBoundDomain,
};
typedef NS_OPTIONS(NSUInteger, WKAudiovisualMediaTypes) {
    WKAudiovisualMediaTypeNone = 0, WKAudiovisualMediaTypeAudio = 1 << 0, WKAudiovisualMediaTypeVideo = 1 << 1,
    WKAudiovisualMediaTypeAll = NSUIntegerMax,
};
typedef NS_OPTIONS(NSUInteger, WKDataDetectorTypes) {
    WKDataDetectorTypeNone = 0, WKDataDetectorTypePhoneNumber = 1 << 0, WKDataDetectorTypeLink = 1 << 1,
    WKDataDetectorTypeAddress = 1 << 2, WKDataDetectorTypeCalendarEvent = 1 << 3, WKDataDetectorTypeTrackingNumber = 1 << 4,
    WKDataDetectorTypeFlightNumber = 1 << 5, WKDataDetectorTypeLookupSuggestion = 1 << 6, WKDataDetectorTypeAll = NSUIntegerMax,
};
typedef NS_ENUM(NSInteger, WKSelectionGranularity) { WKSelectionGranularityDynamic, WKSelectionGranularityCharacter };
typedef NS_ENUM(NSInteger, WKMediaPlaybackState) { WKMediaPlaybackStateNone, WKMediaPlaybackStatePlaying, WKMediaPlaybackStatePaused, WKMediaPlaybackStateSuspended };
typedef NS_ENUM(NSInteger, WKContentMode) { WKContentModeRecommended, WKContentModeMobile, WKContentModeDesktop };
typedef NS_ENUM(NSInteger, WKUserScriptInjectionTime) { WKUserScriptInjectionTimeAtDocumentStart, WKUserScriptInjectionTimeAtDocumentEnd };
typedef NS_ENUM(NSInteger, WKNavigationType) {
    WKNavigationTypeLinkActivated, WKNavigationTypeFormSubmitted, WKNavigationTypeBackForward, WKNavigationTypeReload,
    WKNavigationTypeFormResubmitted, WKNavigationTypeOther = -1,
};
typedef NS_ENUM(NSInteger, WKNavigationActionPolicy) { WKNavigationActionPolicyCancel, WKNavigationActionPolicyAllow, WKNavigationActionPolicyDownload };
typedef NS_ENUM(NSInteger, WKNavigationResponsePolicy) { WKNavigationResponsePolicyCancel, WKNavigationResponsePolicyAllow, WKNavigationResponsePolicyDownload };
typedef NS_ENUM(NSInteger, WKPermissionDecision) { WKPermissionDecisionPrompt, WKPermissionDecisionGrant, WKPermissionDecisionDeny };
typedef NS_ENUM(NSInteger, WKMediaCaptureType) { WKMediaCaptureTypeCamera, WKMediaCaptureTypeMicrophone, WKMediaCaptureTypeCameraAndMicrophone };
typedef NS_ENUM(NSInteger, WKMediaCaptureState) { WKMediaCaptureStateNone, WKMediaCaptureStateActive, WKMediaCaptureStateMuted };

@interface WKContentWorld : NSObject
@property(class, nonatomic, readonly) WKContentWorld *pageWorld NS_SWIFT_NAME(page);
@property(class, nonatomic, readonly) WKContentWorld *defaultClientWorld NS_SWIFT_NAME(defaultClient);
+ (WKContentWorld *)worldWithName:(NSString *)name NS_SWIFT_NAME(world(name:));
@property(nullable, nonatomic, readonly, copy) NSString *name;
- (instancetype)init NS_UNAVAILABLE;
@end

@interface WKSecurityOrigin : NSObject
@property(nonatomic, readonly, copy) NSString *protocol;
@property(nonatomic, readonly, copy) NSString *host;
@property(nonatomic, readonly) NSInteger port;
- (instancetype)init NS_UNAVAILABLE;
@end

@interface WKFrameInfo : NSObject <NSCopying>
@property(nonatomic, readonly, getter=isMainFrame) BOOL mainFrame;
@property(nonatomic, readonly, copy) NSURLRequest *request;
@property(nonatomic, readonly) WKSecurityOrigin *securityOrigin;
@property(nullable, nonatomic, readonly, weak) WKWebView *webView;
@end

@interface WKUserScript : NSObject <NSCopying>
- (instancetype)initWithSource:(NSString *)source injectionTime:(WKUserScriptInjectionTime)injectionTime forMainFrameOnly:(BOOL)forMainFrameOnly;
- (instancetype)initWithSource:(NSString *)source injectionTime:(WKUserScriptInjectionTime)injectionTime forMainFrameOnly:(BOOL)forMainFrameOnly inContentWorld:(WKContentWorld *)contentWorld;
@property(nonatomic, readonly, copy) NSString *source;
@property(nonatomic, readonly) WKUserScriptInjectionTime injectionTime;
@property(nonatomic, readonly, getter=isForMainFrameOnly) BOOL forMainFrameOnly;
@end

@interface WKScriptMessage : NSObject
@property(nonatomic, readonly, copy) id body;
@property(nullable, nonatomic, readonly, weak) WKWebView *webView;
@property(nonatomic, readonly, copy) WKFrameInfo *frameInfo;
@property(nonatomic, readonly, copy) NSString *name;
@property(nonatomic, readonly) WKContentWorld *world;
@end
@protocol WKScriptMessageHandler <NSObject>
- (void)userContentController:(WKUserContentController *)userContentController didReceiveScriptMessage:(WKScriptMessage *)message;
@end
@protocol WKScriptMessageHandlerWithReply <NSObject>
- (void)userContentController:(WKUserContentController *)userContentController didReceiveScriptMessage:(WKScriptMessage *)message replyHandler:(void (^)(id _Nullable reply, NSString *_Nullable errorMessage))replyHandler;
@end

@interface WKContentRuleList : NSObject
@property(nonatomic, readonly, copy) NSString *identifier;
@end
@interface WKContentRuleListStore : NSObject
+ (instancetype)defaultStore NS_SWIFT_NAME(default());
+ (instancetype)storeWithURL:(NSURL *)url;
- (void)compileContentRuleListForIdentifier:(null_unspecified NSString *)identifier encodedContentRuleList:(null_unspecified NSString *)encodedContentRuleList completionHandler:(null_unspecified void (^)(WKContentRuleList *_Nullable, NSError *_Nullable))completionHandler;
- (void)lookUpContentRuleListForIdentifier:(null_unspecified NSString *)identifier completionHandler:(null_unspecified void (^)(WKContentRuleList *_Nullable, NSError *_Nullable))completionHandler;
- (void)getAvailableContentRuleListIdentifiers:(null_unspecified void (^)(NSArray<NSString *> *_Nullable))completionHandler;
- (void)removeContentRuleListForIdentifier:(null_unspecified NSString *)identifier completionHandler:(null_unspecified void (^)(NSError *_Nullable))completionHandler;
@end

@interface WKUserContentController : NSObject
@property(nonatomic, readonly, copy) NSArray<WKUserScript *> *userScripts;
- (void)addUserScript:(WKUserScript *)userScript;
- (void)removeAllUserScripts;
- (void)addScriptMessageHandler:(id<WKScriptMessageHandler>)scriptMessageHandler name:(NSString *)name;
- (void)addScriptMessageHandler:(id<WKScriptMessageHandler>)scriptMessageHandler contentWorld:(WKContentWorld *)world name:(NSString *)name;
- (void)addScriptMessageHandlerWithReply:(id<WKScriptMessageHandlerWithReply>)scriptMessageHandlerWithReply contentWorld:(WKContentWorld *)contentWorld name:(NSString *)name;
- (void)removeScriptMessageHandlerForName:(NSString *)name;
- (void)removeScriptMessageHandlerForName:(NSString *)name contentWorld:(WKContentWorld *)contentWorld;
- (void)removeAllScriptMessageHandlers;
- (void)addContentRuleList:(WKContentRuleList *)contentRuleList;
- (void)removeContentRuleList:(WKContentRuleList *)contentRuleList;
- (void)removeAllContentRuleLists;
@end

@protocol WKHTTPCookieStoreObserver <NSObject>
@optional
- (void)cookiesDidChangeInCookieStore:(WKHTTPCookieStore *)cookieStore;
@end
@interface WKHTTPCookieStore : NSObject
- (void)getAllCookies:(void (^)(NSArray<NSHTTPCookie *> *cookies))completionHandler;
- (void)setCookie:(NSHTTPCookie *)cookie completionHandler:(nullable void (^)(void))completionHandler;
- (void)deleteCookie:(NSHTTPCookie *)cookie completionHandler:(nullable void (^)(void))completionHandler;
- (void)addObserver:(id<WKHTTPCookieStoreObserver>)observer;
- (void)removeObserver:(id<WKHTTPCookieStoreObserver>)observer;
@end

extern NSString *const WKWebsiteDataTypeFetchCache;
extern NSString *const WKWebsiteDataTypeDiskCache;
extern NSString *const WKWebsiteDataTypeMemoryCache;
extern NSString *const WKWebsiteDataTypeOfflineWebApplicationCache;
extern NSString *const WKWebsiteDataTypeCookies;
extern NSString *const WKWebsiteDataTypeSessionStorage;
extern NSString *const WKWebsiteDataTypeLocalStorage;
extern NSString *const WKWebsiteDataTypeWebSQLDatabases;
extern NSString *const WKWebsiteDataTypeIndexedDBDatabases;
extern NSString *const WKWebsiteDataTypeServiceWorkerRegistrations;
@interface WKWebsiteDataRecord : NSObject
@property(nonatomic, readonly, copy) NSString *displayName;
@property(nonatomic, readonly, copy) NSSet<NSString *> *dataTypes;
@end
@interface WKWebsiteDataStore : NSObject
+ (WKWebsiteDataStore *)defaultDataStore;
+ (WKWebsiteDataStore *)nonPersistentDataStore;
/// The same store each time for the same identifier.
+ (WKWebsiteDataStore *)dataStoreForIdentifier:(NSUUID *)identifier;
@property(nullable, nonatomic, readonly) NSUUID *identifier;
@property(nonatomic, readonly, getter=isPersistent) BOOL persistent;
@property(nonatomic, readonly) WKHTTPCookieStore *httpCookieStore;
+ (NSSet<NSString *> *)allWebsiteDataTypes;
- (void)fetchDataRecordsOfTypes:(NSSet<NSString *> *)dataTypes completionHandler:(void (^)(NSArray<WKWebsiteDataRecord *> *))completionHandler;
- (void)removeDataOfTypes:(NSSet<NSString *> *)dataTypes forDataRecords:(NSArray<WKWebsiteDataRecord *> *)dataRecords completionHandler:(void (^)(void))completionHandler;
- (void)removeDataOfTypes:(NSSet<NSString *> *)dataTypes modifiedSince:(NSDate *)date completionHandler:(void (^)(void))completionHandler;
- (instancetype)init NS_UNAVAILABLE;
@end

@interface WKProcessPool : NSObject
@end
@interface WKPreferences : NSObject <NSCopying>
@property(nonatomic) CGFloat minimumFontSize;
@property(nonatomic) BOOL javaScriptEnabled;
@property(nonatomic) BOOL javaScriptCanOpenWindowsAutomatically;
@property(nonatomic, getter=isFraudulentWebsiteWarningEnabled) BOOL fraudulentWebsiteWarningEnabled;
@property(nonatomic, getter=isTextInteractionEnabled) BOOL textInteractionEnabled;
@property(nonatomic, getter=isElementFullscreenEnabled) BOOL elementFullscreenEnabled;
@property(nonatomic, getter=isSiteSpecificQuirksModeEnabled) BOOL siteSpecificQuirksModeEnabled;
@property(nonatomic) BOOL shouldPrintBackgrounds;
@end
@interface WKWebpagePreferences : NSObject
@property(nonatomic) WKContentMode preferredContentMode;
@property(nonatomic) BOOL allowsContentJavaScript;
@property(nonatomic, getter=isLockdownModeEnabled) BOOL lockdownModeEnabled;
@end

@protocol WKURLSchemeTask <NSObject>
@property(nonatomic, readonly, copy) NSURLRequest *request;
- (void)didReceiveResponse:(NSURLResponse *)response;
- (void)didReceiveData:(NSData *)data;
- (void)didFinish;
- (void)didFailWithError:(NSError *)error;
@end
@protocol WKURLSchemeHandler <NSObject>
- (void)webView:(WKWebView *)webView startURLSchemeTask:(id<WKURLSchemeTask>)urlSchemeTask NS_SWIFT_NAME(webView(_:start:));
- (void)webView:(WKWebView *)webView stopURLSchemeTask:(id<WKURLSchemeTask>)urlSchemeTask NS_SWIFT_NAME(webView(_:stop:));
@end

@interface WKWebViewConfiguration : NSObject <NSCopying>
@property(nonatomic, strong) WKProcessPool *processPool;
@property(nonatomic, strong) WKPreferences *preferences;
@property(nonatomic, strong) WKUserContentController *userContentController;
@property(nonatomic, strong) WKWebsiteDataStore *websiteDataStore;
@property(null_resettable, nonatomic, copy) WKWebpagePreferences *defaultWebpagePreferences;
@property(nullable, nonatomic, copy) NSString *applicationNameForUserAgent;
@property(nonatomic) BOOL suppressesIncrementalRendering;
@property(nonatomic) BOOL allowsAirPlayForMediaPlayback;
@property(nonatomic) BOOL allowsInlineMediaPlayback;
@property(nonatomic) BOOL allowsPictureInPictureMediaPlayback;
@property(nonatomic) BOOL mediaPlaybackRequiresUserAction;
@property(nonatomic) BOOL limitsNavigationsToAppBoundDomains;
@property(nonatomic) BOOL upgradeKnownHostsToHTTPS;
@property(nonatomic) BOOL ignoresViewportScaleLimits;
@property(nonatomic) WKAudiovisualMediaTypes mediaTypesRequiringUserActionForPlayback;
@property(nonatomic) WKDataDetectorTypes dataDetectorTypes;
@property(nonatomic) WKSelectionGranularity selectionGranularity;
- (void)setURLSchemeHandler:(nullable id<WKURLSchemeHandler>)urlSchemeHandler forURLScheme:(NSString *)urlScheme;
- (nullable id<WKURLSchemeHandler>)urlSchemeHandlerForURLScheme:(NSString *)urlScheme;
@end

@interface WKNavigation : NSObject
@property(nonatomic, readonly) WKContentMode effectiveContentMode;
@end
@interface WKNavigationAction : NSObject
@property(nonatomic, readonly, copy) WKFrameInfo *sourceFrame;
@property(nullable, nonatomic, readonly, copy) WKFrameInfo *targetFrame;
@property(nonatomic, readonly) WKNavigationType navigationType;
@property(nonatomic, readonly, copy) NSURLRequest *request;
@property(nonatomic, readonly) BOOL shouldPerformDownload;
@end
@interface WKNavigationResponse : NSObject
@property(nonatomic, readonly, getter=isForMainFrame) BOOL forMainFrame;
@property(nonatomic, readonly, copy) NSURLResponse *response;
@property(nonatomic, readonly) BOOL canShowMIMEType;
@end
@interface WKWindowFeatures : NSObject
@property(nullable, nonatomic, readonly) NSNumber *menuBarVisibility;
@property(nullable, nonatomic, readonly) NSNumber *statusBarVisibility;
@property(nullable, nonatomic, readonly) NSNumber *toolbarsVisibility;
@property(nullable, nonatomic, readonly) NSNumber *allowsResizing;
@property(nullable, nonatomic, readonly) NSNumber *x;
@property(nullable, nonatomic, readonly) NSNumber *y;
@property(nullable, nonatomic, readonly) NSNumber *width;
@property(nullable, nonatomic, readonly) NSNumber *height;
@end
@interface WKOpenPanelParameters : NSObject
@property(nonatomic, readonly) BOOL allowsMultipleSelection;
@property(nonatomic, readonly) BOOL allowsDirectories;
@end
@interface WKContextMenuElementInfo : NSObject
@property(nullable, nonatomic, readonly) NSURL *linkURL;
@end
@interface WKBackForwardListItem : NSObject
@property(nonatomic, readonly, copy) NSURL *URL;
@property(nullable, nonatomic, readonly, copy) NSString *title;
@property(nonatomic, readonly, copy) NSURL *initialURL;
@end
@interface WKBackForwardList : NSObject
@property(nullable, nonatomic, readonly) WKBackForwardListItem *currentItem;
@property(nullable, nonatomic, readonly) WKBackForwardListItem *backItem;
@property(nullable, nonatomic, readonly) WKBackForwardListItem *forwardItem;
- (nullable WKBackForwardListItem *)itemAtIndex:(NSInteger)index;
@property(nonatomic, readonly, copy) NSArray<WKBackForwardListItem *> *backList;
@property(nonatomic, readonly, copy) NSArray<WKBackForwardListItem *> *forwardList;
@end

@protocol WKDownloadDelegate <NSObject>
- (void)download:(WKDownload *)download decideDestinationUsingResponse:(NSURLResponse *)response suggestedFilename:(NSString *)suggestedFilename completionHandler:(void (^)(NSURL *_Nullable destination))completionHandler;
@optional
- (void)downloadDidFinish:(WKDownload *)download;
- (void)download:(WKDownload *)download didFailWithError:(NSError *)error resumeData:(nullable NSData *)resumeData;
@end
@interface WKDownload : NSObject <NSProgressReporting>
@property(readonly) NSProgress *progress;
@property(nullable, nonatomic, readonly) NSURLRequest *originalRequest;
@property(nullable, nonatomic, readonly, weak) WKWebView *webView;
@property(nullable, nonatomic, weak) id<WKDownloadDelegate> delegate;
- (void)cancel:(void (^_Nullable)(NSData *_Nullable resumeData))completionHandler;
@end

@protocol WKNavigationDelegate <NSObject>
@optional
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler;
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction preferences:(WKWebpagePreferences *)preferences decisionHandler:(void (^)(WKNavigationActionPolicy, WKWebpagePreferences *))decisionHandler;
- (void)webView:(WKWebView *)webView decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse decisionHandler:(void (^)(WKNavigationResponsePolicy))decisionHandler;
- (void)webView:(WKWebView *)webView didStartProvisionalNavigation:(null_unspecified WKNavigation *)navigation;
- (void)webView:(WKWebView *)webView didReceiveServerRedirectForProvisionalNavigation:(null_unspecified WKNavigation *)navigation;
- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(null_unspecified WKNavigation *)navigation withError:(NSError *)error;
- (void)webView:(WKWebView *)webView didCommitNavigation:(null_unspecified WKNavigation *)navigation;
- (void)webView:(WKWebView *)webView didFinishNavigation:(null_unspecified WKNavigation *)navigation;
- (void)webView:(WKWebView *)webView didFailNavigation:(null_unspecified WKNavigation *)navigation withError:(NSError *)error;
- (void)webView:(WKWebView *)webView didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *_Nullable credential))completionHandler;
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView;
- (void)webView:(WKWebView *)webView navigationAction:(WKNavigationAction *)navigationAction didBecomeDownload:(WKDownload *)download;
- (void)webView:(WKWebView *)webView navigationResponse:(WKNavigationResponse *)navigationResponse didBecomeDownload:(WKDownload *)download;
@end

@protocol WKUIDelegate <NSObject>
@optional
- (nullable WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures;
- (void)webViewDidClose:(WKWebView *)webView;
- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))completionHandler;
- (void)webView:(WKWebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(BOOL result))completionHandler;
- (void)webView:(WKWebView *)webView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(nullable NSString *)defaultText initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSString *_Nullable result))completionHandler;
- (void)webView:(WKWebView *)webView requestMediaCapturePermissionForOrigin:(WKSecurityOrigin *)origin initiatedByFrame:(WKFrameInfo *)frame type:(WKMediaCaptureType)type decisionHandler:(void (^)(WKPermissionDecision decision))decisionHandler;
- (void)webView:(WKWebView *)webView requestDeviceOrientationAndMotionPermissionForOrigin:(WKSecurityOrigin *)origin initiatedByFrame:(WKFrameInfo *)frame decisionHandler:(void (^)(WKPermissionDecision decision))decisionHandler;
- (void)webView:(WKWebView *)webView runOpenPanelWithParameters:(WKOpenPanelParameters *)parameters initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSArray<NSURL *> *_Nullable URLs))completionHandler;
- (void)webView:(WKWebView *)webView contextMenuConfigurationForElement:(WKContextMenuElementInfo *)elementInfo completionHandler:(void (^)(UIContextMenuConfiguration *_Nullable configuration))completionHandler;
@end

@interface WKSnapshotConfiguration : NSObject <NSCopying>
@property(nonatomic) CGRect rect;
@property(nullable, nonatomic, copy) NSNumber *snapshotWidth;
@property(nonatomic) BOOL afterScreenUpdates;
@end
@interface WKPDFConfiguration : NSObject <NSCopying>
@property(nonatomic) CGRect rect;
@end

@interface WKWebView : UIView
@property(nonatomic, readonly, copy) WKWebViewConfiguration *configuration;
@property(nullable, nonatomic, weak) id<WKNavigationDelegate> navigationDelegate;
@property(nullable, nonatomic, weak) id<WKUIDelegate> UIDelegate;
@property(nonatomic, readonly, strong) WKBackForwardList *backForwardList;
@property(nonatomic, readonly, strong) UIScrollView *scrollView;
- (instancetype)initWithFrame:(CGRect)frame configuration:(WKWebViewConfiguration *)configuration NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (nullable WKNavigation *)loadRequest:(NSURLRequest *)request;
- (nullable WKNavigation *)loadFileURL:(NSURL *)URL allowingReadAccessToURL:(NSURL *)readAccessURL;
- (nullable WKNavigation *)loadHTMLString:(NSString *)string baseURL:(nullable NSURL *)baseURL;
- (nullable WKNavigation *)loadData:(NSData *)data MIMEType:(NSString *)MIMEType characterEncodingName:(NSString *)characterEncodingName baseURL:(NSURL *)baseURL;
- (nullable WKNavigation *)goToBackForwardListItem:(WKBackForwardListItem *)item;
@property(nullable, nonatomic, readonly, copy) NSString *title;
@property(nullable, nonatomic, readonly, copy) NSURL *URL;
@property(nonatomic, readonly, getter=isLoading) BOOL loading;
@property(nonatomic, readonly) double estimatedProgress;
@property(nonatomic, readonly) BOOL hasOnlySecureContent;
@property(nonatomic, readonly) BOOL canGoBack;
@property(nonatomic, readonly) BOOL canGoForward;
- (nullable WKNavigation *)goBack;
- (nullable WKNavigation *)goForward;
- (nullable WKNavigation *)reload;
- (nullable WKNavigation *)reloadFromOrigin;
- (void)stopLoading;
- (void)evaluateJavaScript:(NSString *)javaScriptString completionHandler:(void (^_Nullable)(id _Nullable, NSError *_Nullable error))completionHandler;
- (void)evaluateJavaScript:(NSString *)javaScriptString inFrame:(nullable WKFrameInfo *)frame inContentWorld:(WKContentWorld *)contentWorld completionHandler:(void (^_Nullable)(id _Nullable, NSError *_Nullable error))completionHandler NS_REFINED_FOR_SWIFT;
- (void)callAsyncJavaScript:(NSString *)functionBody arguments:(nullable NSDictionary<NSString *, id> *)arguments inFrame:(nullable WKFrameInfo *)frame inContentWorld:(WKContentWorld *)contentWorld completionHandler:(void (^_Nullable)(id _Nullable, NSError *_Nullable error))completionHandler NS_REFINED_FOR_SWIFT;
- (void)takeSnapshotWithConfiguration:(nullable WKSnapshotConfiguration *)snapshotConfiguration completionHandler:(void (^)(UIImage *_Nullable snapshotImage, NSError *_Nullable error))completionHandler;
- (void)createPDFWithConfiguration:(nullable WKPDFConfiguration *)pdfConfiguration completionHandler:(void (^)(NSData *_Nullable pdfDocumentData, NSError *_Nullable error))completionHandler NS_REFINED_FOR_SWIFT;
- (void)createWebArchiveDataWithCompletionHandler:(void (^)(NSData *, NSError *))completionHandler NS_REFINED_FOR_SWIFT;
- (void)closeAllMediaPresentationsWithCompletionHandler:(void (^_Nullable)(void))completionHandler;
- (void)pauseAllMediaPlaybackWithCompletionHandler:(void (^_Nullable)(void))completionHandler;
- (void)setAllMediaPlaybackSuspended:(BOOL)suspended completionHandler:(void (^_Nullable)(void))completionHandler;
- (void)requestMediaPlaybackStateWithCompletionHandler:(void (^)(WKMediaPlaybackState state))completionHandler;
- (void)setCameraCaptureState:(WKMediaCaptureState)state completionHandler:(void (^_Nullable)(void))completionHandler;
- (void)setMicrophoneCaptureState:(WKMediaCaptureState)state completionHandler:(void (^_Nullable)(void))completionHandler;
@property(nonatomic, readonly) WKMediaCaptureState cameraCaptureState;
@property(nonatomic, readonly) WKMediaCaptureState microphoneCaptureState;
@property(nonatomic) BOOL allowsBackForwardNavigationGestures;
@property(nullable, nonatomic, copy) NSString *customUserAgent;
@property(nonatomic) BOOL allowsLinkPreview;
@property(nonatomic) CGFloat pageZoom;
@property(nullable, nonatomic, copy) NSString *mediaType;
@property(nullable, nonatomic, copy) id interactionState;
@property(null_resettable, nonatomic, copy) UIColor *underPageBackgroundColor;
@property(nullable, nonatomic, readonly) UIColor *themeColor;
@property(nonatomic, getter=isInspectable) BOOL inspectable;
@property(nonatomic, getter=isFindInteractionEnabled) BOOL findInteractionEnabled;
/// Always nil: no page is shown, so there is nothing to search.
@property(nullable, nonatomic, readonly) UIFindInteraction *findInteraction;
+ (BOOL)handlesURLScheme:(NSString *)urlScheme;
@end
NS_ASSUME_NONNULL_END
