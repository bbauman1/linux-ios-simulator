// The delegate that hears about a web view's pages, for Swift and Objective-C.
#import <UIKit/UIKit.h>

@class WKWebView, WKNavigation, WKNavigationAction, WKNavigationResponse, WKWebpagePreferences, WKDownload;

typedef NS_ENUM(NSInteger, WKNavigationActionPolicy) { WKNavigationActionPolicyCancel, WKNavigationActionPolicyAllow, WKNavigationActionPolicyDownload } NS_SWIFT_SENDABLE;
typedef NS_ENUM(NSInteger, WKNavigationResponsePolicy) { WKNavigationResponsePolicyCancel, WKNavigationResponsePolicyAllow, WKNavigationResponsePolicyDownload } NS_SWIFT_SENDABLE;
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

__attribute__((swift_attr("@MainActor"))) @protocol WKDownloadDelegate <NSObject>
- (void)download:(WKDownload *)download decideDestinationUsingResponse:(NSURLResponse *)response suggestedFilename:(NSString *)suggestedFilename completionHandler:(SIM_ANSWER void (^)(NSURL *_Nullable destination))completionHandler NS_SWIFT_NAME(download(_:decideDestinationUsing:suggestedFilename:completionHandler:));
@optional
- (void)download:(WKDownload *)download didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(SIM_ANSWER void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *_Nullable))completionHandler NS_SWIFT_NAME(download(_:didReceive:completionHandler:)) __attribute__((swift_async_name("download(_:respondTo:)")));
- (void)downloadDidFinish:(WKDownload *)download;
- (void)download:(WKDownload *)download didFailWithError:(NSError *)error resumeData:(nullable NSData *)resumeData NS_SWIFT_NAME(download(_:didFailWithError:resumeData:));
@end
NS_ASSUME_NONNULL_END
