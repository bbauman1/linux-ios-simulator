// The delegates of a web view, and what browsers tell extensions, for Swift and Objective-C.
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
// Swift finds by itself only handlers that are named completionHandler. Without this an async method of an app is never called.
#define SIM_ASYNC(number) __attribute__((swift_async(not_swift_private, number)))
#define SIM_ANSWER __attribute__((swift_attr("@Sendable"))) __attribute__((swift_attr("@MainActor")))

NS_ASSUME_NONNULL_BEGIN
__attribute__((swift_attr("@MainActor"))) @protocol WKNavigationDelegate <NSObject>
@optional
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(SIM_ANSWER void (^)(WKNavigationActionPolicy))decisionHandler NS_SWIFT_NAME(webView(_:decidePolicyFor:decisionHandler:)) SIM_ASYNC(3);
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction preferences:(WKWebpagePreferences *)preferences decisionHandler:(SIM_ANSWER void (^)(WKNavigationActionPolicy, WKWebpagePreferences *))decisionHandler NS_SWIFT_NAME(webView(_:decidePolicyFor:preferences:decisionHandler:)) SIM_ASYNC(4);
- (void)webView:(WKWebView *)webView decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse decisionHandler:(SIM_ANSWER void (^)(WKNavigationResponsePolicy))decisionHandler NS_SWIFT_NAME(webView(_:decidePolicyFor:decisionHandler:)) SIM_ASYNC(3);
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

typedef NS_ENUM(NSInteger, WKDownloadRedirectPolicy) { WKDownloadRedirectPolicyCancel, WKDownloadRedirectPolicyAllow } NS_SWIFT_SENDABLE;
__attribute__((swift_attr("@MainActor"))) @protocol WKDownloadDelegate <NSObject>
- (void)download:(WKDownload *)download decideDestinationUsingResponse:(NSURLResponse *)response suggestedFilename:(NSString *)suggestedFilename completionHandler:(SIM_ANSWER void (^)(NSURL *_Nullable destination))completionHandler NS_SWIFT_NAME(download(_:decideDestinationUsing:suggestedFilename:completionHandler:));
@optional
- (void)download:(WKDownload *)download didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(SIM_ANSWER void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *_Nullable))completionHandler NS_SWIFT_NAME(download(_:didReceive:completionHandler:)) __attribute__((swift_async_name("download(_:respondTo:)")));
- (void)download:(WKDownload *)download willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request decisionHandler:(SIM_ANSWER void (^)(WKDownloadRedirectPolicy))decisionHandler NS_SWIFT_NAME(download(_:willPerformHTTPRedirection:newRequest:decisionHandler:)) __attribute__((swift_async_name("download(_:decidedPolicyForHTTPRedirection:newRequest:)"))) SIM_ASYNC(4);
- (void)downloadDidFinish:(WKDownload *)download;
- (void)download:(WKDownload *)download didFailWithError:(NSError *)error resumeData:(nullable NSData *)resumeData NS_SWIFT_NAME(download(_:didFailWithError:resumeData:));
@end

@class WKContextMenuElementInfo, WKFrameInfo, WKOpenPanelParameters, WKPreviewElementInfo, WKSecurityOrigin, WKWebViewConfiguration, WKWindowFeatures;
@protocol WKPreviewActionItem <UIPreviewActionItem>
@property(nonatomic, readonly, copy) NSString *identifier;
@end
/// Without the methods for JavaScript's windows, alert() goes on, confirm() is false and prompt() is null. Presses and menus on elements are never reported.
__attribute__((swift_attr("@MainActor"))) @protocol WKUIDelegate <NSObject>
@optional
- (nullable WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures NS_SWIFT_NAME(webView(_:createWebViewWith:for:windowFeatures:));
- (void)webViewDidClose:(WKWebView *)webView;
- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(SIM_ANSWER void (^)(void))completionHandler;
- (void)webView:(WKWebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(SIM_ANSWER void (^)(BOOL result))completionHandler;
- (void)webView:(WKWebView *)webView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(nullable NSString *)defaultText initiatedByFrame:(WKFrameInfo *)frame completionHandler:(SIM_ANSWER void (^)(NSString *_Nullable_result result))completionHandler;
// Never asked: pages get no camera, microphone or place.
- (void)webView:(WKWebView *)webView requestMediaCapturePermissionForOrigin:(WKSecurityOrigin *)origin initiatedByFrame:(WKFrameInfo *)frame type:(WKMediaCaptureType)type decisionHandler:(SIM_ANSWER void (^)(WKPermissionDecision decision))decisionHandler NS_SWIFT_NAME(webView(_:requestMediaCapturePermissionFor:initiatedByFrame:type:decisionHandler:)) __attribute__((swift_async_name("webView(_:decideMediaCapturePermissionsFor:initiatedBy:type:)"))) SIM_ASYNC(5);
- (void)webView:(WKWebView *)webView requestGeolocationPermissionForOrigin:(WKSecurityOrigin *)origin initiatedByFrame:(WKFrameInfo *)frame decisionHandler:(SIM_ANSWER void (^)(WKPermissionDecision decision))decisionHandler NS_SWIFT_NAME(webView(_:requestGeolocationPermissionFor:initiatedByFrame:decisionHandler:)) SIM_ASYNC(4);
- (void)webView:(WKWebView *)webView runOpenPanelWithParameters:(WKOpenPanelParameters *)parameters initiatedByFrame:(WKFrameInfo *)frame completionHandler:(SIM_ANSWER void (^)(NSArray<NSURL *> *_Nullable URLs))completionHandler NS_SWIFT_NAME(webView(_:runOpenPanelWith:initiatedByFrame:completionHandler:));
// Nothing here shows a page's own menus yet.
- (void)webView:(WKWebView *)webView contextMenuConfigurationForElement:(WKContextMenuElementInfo *)elementInfo completionHandler:(SIM_ANSWER void (^)(UIContextMenuConfiguration *_Nullable_result configuration))completionHandler;
- (void)webView:(WKWebView *)webView contextMenuWillPresentForElement:(WKContextMenuElementInfo *)elementInfo;
- (void)webView:(WKWebView *)webView contextMenuForElement:(WKContextMenuElementInfo *)elementInfo willCommitWithAnimator:(id<UIContextMenuInteractionCommitAnimating>)animator;
- (void)webView:(WKWebView *)webView contextMenuDidEndForElement:(WKContextMenuElementInfo *)elementInfo;
- (BOOL)webView:(WKWebView *)webView shouldPreviewElement:(WKPreviewElementInfo *)elementInfo;
- (nullable UIViewController *)webView:(WKWebView *)webView previewingViewControllerForElement:(WKPreviewElementInfo *)elementInfo defaultActions:(NSArray<id<WKPreviewActionItem>> *)previewActions;
- (void)webView:(WKWebView *)webView commitPreviewingViewController:(UIViewController *)previewingViewController;
@end

// Browser extensions
@class WKWebExtensionContext, WKWebExtensionController, WKWebExtensionMatchPattern, WKWebExtensionAction, WKWebExtensionMessagePort, WKWebExtensionTabConfiguration, WKWebExtensionWindowConfiguration, WKSnapshotConfiguration;
@protocol WKWebExtensionTab;
typedef NSString *WKWebExtensionPermission __attribute__((swift_wrapper(struct)));
typedef NS_ENUM(NSInteger, WKWebExtensionWindowType) { WKWebExtensionWindowTypeNormal, WKWebExtensionWindowTypePopup } NS_SWIFT_SENDABLE;
typedef NS_ENUM(NSInteger, WKWebExtensionWindowState) { WKWebExtensionWindowStateNormal, WKWebExtensionWindowStateMinimized, WKWebExtensionWindowStateMaximized, WKWebExtensionWindowStateFullscreen } NS_SWIFT_SENDABLE;
typedef NS_OPTIONS(NSUInteger, WKWebExtensionTabChangedProperties) {
WKWebExtensionTabChangedPropertiesLoading = 1 << 1, WKWebExtensionTabChangedPropertiesMuted = 1 << 2, WKWebExtensionTabChangedPropertiesPinned = 1 << 3, WKWebExtensionTabChangedPropertiesPlayingAudio = 1 << 4, WKWebExtensionTabChangedPropertiesReaderMode = 1 << 5, WKWebExtensionTabChangedPropertiesSize = 1 << 6, WKWebExtensionTabChangedPropertiesTitle = 1 << 7, WKWebExtensionTabChangedPropertiesURL = 1 << 8, WKWebExtensionTabChangedPropertiesZoomFactor = 1 << 9,
} NS_SWIFT_SENDABLE;

__attribute__((swift_attr("@MainActor"))) @protocol WKWebExtensionWindow <NSObject>
@optional
- (NSArray<id<WKWebExtensionTab>> *)tabsForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(tabs(for:));
- (nullable id<WKWebExtensionTab>)activeTabForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(activeTab(for:));
- (WKWebExtensionWindowType)windowTypeForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(windowType(for:));
- (WKWebExtensionWindowState)windowStateForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(windowState(for:));
- (void)setWindowState:(WKWebExtensionWindowState)state forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setWindowState(_:for:completionHandler:));
- (BOOL)isPrivateForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isPrivate(for:));
- (CGRect)frameForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(frame(for:));
- (void)setFrame:(CGRect)frame forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setFrame(_:for:completionHandler:));
- (void)focusForWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(focus(for:completionHandler:));
- (void)closeForWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(close(for:completionHandler:));
@end

__attribute__((swift_attr("@MainActor"))) @protocol WKWebExtensionTab <NSObject>
@optional
- (nullable id<WKWebExtensionWindow>)windowForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(window(for:));
- (NSUInteger)indexInWindowForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(indexInWindow(for:));
- (nullable id<WKWebExtensionTab>)parentTabForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(parentTab(for:));
- (void)setParentTab:(nullable id<WKWebExtensionTab>)parentTab forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setParentTab(_:for:completionHandler:));
- (nullable WKWebView *)webViewForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(webView(for:));
- (nullable NSString *)titleForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(title(for:));
- (BOOL)isPinnedForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isPinned(for:));
- (void)setPinned:(BOOL)pinned forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setPinned(_:for:completionHandler:));
- (BOOL)isReaderModeAvailableForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isReaderModeAvailable(for:));
- (BOOL)isReaderModeActiveForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isReaderModeActive(for:));
- (void)setReaderModeActive:(BOOL)active forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setReaderModeActive(_:for:completionHandler:));
- (BOOL)isPlayingAudioForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isPlayingAudio(for:));
- (BOOL)isMutedForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isMuted(for:));
- (void)setMuted:(BOOL)muted forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setMuted(_:for:completionHandler:));
- (CGSize)sizeForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(size(for:));
- (double)zoomFactorForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(zoomFactor(for:));
- (void)setZoomFactor:(double)zoomFactor forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setZoomFactor(_:for:completionHandler:));
- (nullable NSURL *)urlForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(url(for:));
- (nullable NSURL *)pendingURLForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(pendingURL(for:));
- (BOOL)isLoadingCompleteForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isLoadingComplete(for:));
- (void)detectWebpageLocaleForWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSLocale *_Nullable_result locale, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(detectWebpageLocale(for:completionHandler:));
- (void)takeSnapshotUsingConfiguration:(WKSnapshotConfiguration *)configuration forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(UIImage *_Nullable_result image, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(takeSnapshot(using:for:completionHandler:));
- (void)loadURL:(NSURL *)url forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(loadURL(_:for:completionHandler:));
- (void)reloadFromOrigin:(BOOL)fromOrigin forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(reload(fromOrigin:for:completionHandler:));
- (void)goBackForWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(goBack(for:completionHandler:));
- (void)goForwardForWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(goForward(for:completionHandler:));
- (void)activateForWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(activate(for:completionHandler:));
- (BOOL)isSelectedForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(isSelected(for:));
- (void)setSelected:(BOOL)selected forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(setSelected(_:for:completionHandler:));
- (void)duplicateUsingConfiguration:(WKWebExtensionTabConfiguration *)configuration forWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(id<WKWebExtensionTab> _Nullable_result duplicatedTab, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(duplicate(using:for:completionHandler:));
- (void)closeForWebExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(close(for:completionHandler:));
- (BOOL)shouldGrantPermissionsOnUserGestureForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(shouldGrantPermissionsOnUserGesture(for:));
- (BOOL)shouldBypassPermissionsForWebExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(shouldBypassPermissions(for:));
@end

__attribute__((swift_attr("@MainActor"))) @protocol WKWebExtensionControllerDelegate <NSObject>
@optional
- (NSArray<id<WKWebExtensionWindow>> *)webExtensionController:(WKWebExtensionController *)controller openWindowsForExtensionContext:(WKWebExtensionContext *)extensionContext NS_SWIFT_NAME(webExtensionController(_:openWindowsFor:));
- (nullable id<WKWebExtensionWindow>)webExtensionController:(WKWebExtensionController *)controller focusedWindowForExtensionContext:(WKWebExtensionContext *)extensionContext NS_SWIFT_NAME(webExtensionController(_:focusedWindowFor:));
- (void)webExtensionController:(WKWebExtensionController *)controller openNewWindowUsingConfiguration:(WKWebExtensionWindowConfiguration *)configuration forExtensionContext:(WKWebExtensionContext *)extensionContext completionHandler:(SIM_ANSWER void (^)(id<WKWebExtensionWindow> _Nullable_result newWindow, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(webExtensionController(_:openNewWindowUsing:for:completionHandler:));
- (void)webExtensionController:(WKWebExtensionController *)controller openNewTabUsingConfiguration:(WKWebExtensionTabConfiguration *)configuration forExtensionContext:(WKWebExtensionContext *)extensionContext completionHandler:(SIM_ANSWER void (^)(id<WKWebExtensionTab> _Nullable_result newTab, NSError *_Nullable error))completionHandler NS_SWIFT_NAME(webExtensionController(_:openNewTabUsing:for:completionHandler:));
- (void)webExtensionController:(WKWebExtensionController *)controller openOptionsPageForExtensionContext:(WKWebExtensionContext *)extensionContext completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(webExtensionController(_:openOptionsPageFor:completionHandler:));
- (void)webExtensionController:(WKWebExtensionController *)controller promptForPermissions:(NSSet<WKWebExtensionPermission> *)permissions inTab:(nullable id<WKWebExtensionTab>)tab forExtensionContext:(WKWebExtensionContext *)extensionContext completionHandler:(SIM_ANSWER void (^)(NSSet<WKWebExtensionPermission> *allowedPermissions, NSDate *_Nullable expirationDate))completionHandler NS_SWIFT_NAME(webExtensionController(_:promptForPermissions:in:for:completionHandler:));
- (void)webExtensionController:(WKWebExtensionController *)controller promptForPermissionToAccessURLs:(NSSet<NSURL *> *)urls inTab:(nullable id<WKWebExtensionTab>)tab forExtensionContext:(WKWebExtensionContext *)extensionContext completionHandler:(SIM_ANSWER void (^)(NSSet<NSURL *> *allowedURLs, NSDate *_Nullable expirationDate))completionHandler NS_SWIFT_NAME(webExtensionController(_:promptForPermissionToAccess:in:for:completionHandler:));
- (void)webExtensionController:(WKWebExtensionController *)controller promptForPermissionMatchPatterns:(NSSet<WKWebExtensionMatchPattern *> *)matchPatterns inTab:(nullable id<WKWebExtensionTab>)tab forExtensionContext:(WKWebExtensionContext *)extensionContext completionHandler:(SIM_ANSWER void (^)(NSSet<WKWebExtensionMatchPattern *> *allowedMatchPatterns, NSDate *_Nullable expirationDate))completionHandler NS_SWIFT_NAME(webExtensionController(_:promptForPermissionMatchPatterns:in:for:completionHandler:));
- (void)webExtensionController:(WKWebExtensionController *)controller didUpdateAction:(WKWebExtensionAction *)action forExtensionContext:(WKWebExtensionContext *)context NS_SWIFT_NAME(webExtensionController(_:didUpdate:forExtensionContext:));
- (void)webExtensionController:(WKWebExtensionController *)controller presentPopupForAction:(WKWebExtensionAction *)action forExtensionContext:(WKWebExtensionContext *)context completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(webExtensionController(_:presentActionPopup:for:completionHandler:));
- (void)webExtensionController:(WKWebExtensionController *)controller sendMessage:(id)message toApplicationWithIdentifier:(nullable NSString *)applicationIdentifier forExtensionContext:(WKWebExtensionContext *)extensionContext replyHandler:(SIM_ANSWER void (^)(id _Nullable_result replyMessage, NSError *_Nullable error))replyHandler NS_SWIFT_NAME(webExtensionController(_:sendMessage:toApplicationWithIdentifier:for:replyHandler:)) __attribute__((swift_async_name("webExtensionController(_:sendMessage:toApplicationWithIdentifier:for:)"))) SIM_ASYNC(5);
- (void)webExtensionController:(WKWebExtensionController *)controller connectUsingMessagePort:(WKWebExtensionMessagePort *)port forExtensionContext:(WKWebExtensionContext *)extensionContext completionHandler:(SIM_ANSWER void (^)(NSError *_Nullable error))completionHandler NS_SWIFT_NAME(webExtensionController(_:connectUsing:for:completionHandler:));
@end
NS_ASSUME_NONNULL_END
