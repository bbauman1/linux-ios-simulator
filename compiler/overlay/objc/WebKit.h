// The delegate that hears about a web view's pages, for Swift and Objective-C.
#import <UIKit/UIKit.h>

@class WKWebView, WKNavigation, WKNavigationAction, WKNavigationResponse, WKWebpagePreferences, WKDownload, WKWebViewConfiguration, WKWindowFeatures, WKFrameInfo, WKSecurityOrigin, WKContextMenuElementInfo;

typedef NS_ENUM(NSInteger, WKNavigationActionPolicy) { WKNavigationActionPolicyCancel, WKNavigationActionPolicyAllow, WKNavigationActionPolicyDownload } NS_SWIFT_SENDABLE;
typedef NS_ENUM(NSInteger, WKNavigationResponsePolicy) { WKNavigationResponsePolicyCancel, WKNavigationResponsePolicyAllow, WKNavigationResponsePolicyDownload } NS_SWIFT_SENDABLE;
typedef NS_ENUM(NSInteger, WKPermissionDecision) { WKPermissionDecisionPrompt, WKPermissionDecisionGrant, WKPermissionDecisionDeny } NS_SWIFT_SENDABLE;
typedef NS_ENUM(NSInteger, WKMediaCaptureType) { WKMediaCaptureTypeCamera, WKMediaCaptureTypeMicrophone, WKMediaCaptureTypeCameraAndMicrophone } NS_SWIFT_SENDABLE;
typedef NS_ENUM(NSInteger, WKMediaPlaybackState) { WKMediaPlaybackStateNone, WKMediaPlaybackStatePlaying, WKMediaPlaybackStatePaused, WKMediaPlaybackStateSuspended } NS_SWIFT_SENDABLE;
typedef NS_OPTIONS(NSUInteger, WKAudiovisualMediaTypes) {
  WKAudiovisualMediaTypeNone = 0, WKAudiovisualMediaTypeAudio = 1 << 0, WKAudiovisualMediaTypeVideo = 1 << 1, WKAudiovisualMediaTypeAll = NSUIntegerMax
} NS_SWIFT_SENDABLE;
typedef NS_OPTIONS(NSUInteger, WKDataDetectorTypes) {
  WKDataDetectorTypeNone = 0, WKDataDetectorTypePhoneNumber = 1 << 0, WKDataDetectorTypeLink = 1 << 1, WKDataDetectorTypeAddress = 1 << 2,
  WKDataDetectorTypeCalendarEvent = 1 << 3, WKDataDetectorTypeTrackingNumber = 1 << 4, WKDataDetectorTypeFlightNumber = 1 << 5,
  WKDataDetectorTypeLookupSuggestion = 1 << 6, WKDataDetectorTypeAll = NSUIntegerMax
} NS_SWIFT_SENDABLE;
#define SIM_ANSWER __attribute__((swift_attr("@Sendable"))) __attribute__((swift_attr("@MainActor")))

NS_ASSUME_NONNULL_BEGIN
__attribute__((swift_attr("@MainActor"))) @protocol WKNavigationDelegate <NSObject>
@optional
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(SIM_ANSWER void (^)(WKNavigationActionPolicy))decisionHandler NS_SWIFT_NAME(webView(_:decidePolicyFor:decisionHandler:));
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction preferences:(WKWebpagePreferences *)preferences decisionHandler:(SIM_ANSWER void (^)(WKNavigationActionPolicy, WKWebpagePreferences *))decisionHandler NS_SWIFT_NAME(webView(_:decidePolicyFor:preferences:decisionHandler:));
- (void)webView:(WKWebView *)webView decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse decisionHandler:(SIM_ANSWER void (^)(WKNavigationResponsePolicy))decisionHandler NS_SWIFT_NAME(webView(_:decidePolicyFor:decisionHandler:));
- (void)webView:(WKWebView *)webView didStartProvisionalNavigation:(null_unspecified WKNavigation *)navigation NS_SWIFT_NAME(webView(_:didStartProvisionalNavigation:));
- (void)webView:(WKWebView *)webView didReceiveServerRedirectForProvisionalNavigation:(null_unspecified WKNavigation *)navigation NS_SWIFT_NAME(webView(_:didReceiveServerRedirectForProvisionalNavigation:));
- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(null_unspecified WKNavigation *)navigation withError:(NSError *)error NS_SWIFT_NAME(webView(_:didFailProvisionalNavigation:withError:));
- (void)webView:(WKWebView *)webView didCommitNavigation:(null_unspecified WKNavigation *)navigation NS_SWIFT_NAME(webView(_:didCommit:));
- (void)webView:(WKWebView *)webView didFinishNavigation:(null_unspecified WKNavigation *)navigation NS_SWIFT_NAME(webView(_:didFinish:));
- (void)webView:(WKWebView *)webView didFailNavigation:(null_unspecified WKNavigation *)navigation withError:(NSError *)error NS_SWIFT_NAME(webView(_:didFail:withError:));
- (void)webView:(WKWebView *)webView didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(SIM_ANSWER void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *_Nullable))completionHandler NS_SWIFT_NAME(webView(_:didReceive:completionHandler:)) __attribute__((swift_async_name("webView(_:respondTo:)")));
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView;
- (void)webView:(WKWebView *)webView navigationAction:(WKNavigationAction *)navigationAction didBecomeDownload:(WKDownload *)download NS_SWIFT_NAME(webView(_:navigationAction:didBecome:));
- (void)webView:(WKWebView *)webView navigationResponse:(WKNavigationResponse *)navigationResponse didBecomeDownload:(WKDownload *)download NS_SWIFT_NAME(webView(_:navigationResponse:didBecome:));
@end
/// Without the methods for JavaScript's windows, alert() goes on, confirm() is false and prompt() is null. Presses and menus on elements are never reported.
__attribute__((swift_attr("@MainActor"))) @protocol WKUIDelegate <NSObject>
@optional
- (nullable WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures NS_SWIFT_NAME(webView(_:createWebViewWith:for:windowFeatures:));
- (void)webViewDidClose:(WKWebView *)webView;
- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(SIM_ANSWER void (^)(void))completionHandler;
- (void)webView:(WKWebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(SIM_ANSWER void (^)(BOOL result))completionHandler;
- (void)webView:(WKWebView *)webView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(nullable NSString *)defaultText initiatedByFrame:(WKFrameInfo *)frame completionHandler:(SIM_ANSWER void (^)(NSString *_Nullable result))completionHandler;
- (void)webView:(WKWebView *)webView requestMediaCapturePermissionForOrigin:(WKSecurityOrigin *)origin initiatedByFrame:(WKFrameInfo *)frame type:(WKMediaCaptureType)type decisionHandler:(SIM_ANSWER void (^)(WKPermissionDecision decision))decisionHandler NS_SWIFT_NAME(webView(_:requestMediaCapturePermissionFor:initiatedByFrame:type:decisionHandler:));
- (void)webView:(WKWebView *)webView contextMenuConfigurationForElement:(WKContextMenuElementInfo *)elementInfo completionHandler:(SIM_ANSWER void (^)(UIContextMenuConfiguration *_Nullable configuration))completionHandler NS_SWIFT_NAME(webView(_:contextMenuConfigurationForElement:completionHandler:));
- (void)webView:(WKWebView *)webView contextMenuWillPresentForElement:(WKContextMenuElementInfo *)elementInfo;
- (void)webView:(WKWebView *)webView contextMenuForElement:(WKContextMenuElementInfo *)elementInfo willCommitWithAnimator:(id<UIContextMenuInteractionCommitAnimating>)animator;
- (void)webView:(WKWebView *)webView contextMenuDidEndForElement:(WKContextMenuElementInfo *)elementInfo;
@end
NS_ASSUME_NONNULL_END
