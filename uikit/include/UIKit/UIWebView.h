#pragma once
// The web view from before WKWebView. Libraries still extend it, so it is here for them. It loads no pages.
#import <UIKit/UIScrollView.h>
NS_ASSUME_NONNULL_BEGIN
@class UIWebView;
typedef NS_ENUM(NSInteger, UIWebViewNavigationType) {
  UIWebViewNavigationTypeLinkClicked, UIWebViewNavigationTypeFormSubmitted, UIWebViewNavigationTypeBackForward, UIWebViewNavigationTypeReload,
  UIWebViewNavigationTypeFormResubmitted, UIWebViewNavigationTypeOther
};
@protocol UIWebViewDelegate <NSObject>
@optional
- (BOOL)webView:(UIWebView *)webView shouldStartLoadWithRequest:(NSURLRequest *)request navigationType:(UIWebViewNavigationType)navigationType;
- (void)webViewDidStartLoad:(UIWebView *)webView;
- (void)webViewDidFinishLoad:(UIWebView *)webView;
- (void)webView:(UIWebView *)webView didFailLoadWithError:(NSError *)error;
@end
/// Whatever it should load fails at once: the delegate hears that WKWebView is needed.
@interface UIWebView : UIView <UIScrollViewDelegate>
@property(nullable, nonatomic, weak) id<UIWebViewDelegate> delegate;
@property(nonatomic, readonly, strong) UIScrollView *scrollView;
@property(nullable, nonatomic, readonly, strong) NSURLRequest *request;
@property(nonatomic, readonly, getter=canGoBack) BOOL canGoBack;
@property(nonatomic, readonly, getter=canGoForward) BOOL canGoForward;
@property(nonatomic, readonly, getter=isLoading) BOOL loading;
@property(nonatomic) BOOL scalesPageToFit;
@property(nonatomic) BOOL allowsInlineMediaPlayback;
@property(nonatomic) BOOL mediaPlaybackRequiresUserAction;
- (void)loadRequest:(NSURLRequest *)request;
- (void)loadHTMLString:(NSString *)string baseURL:(nullable NSURL *)baseURL;
- (void)loadData:(NSData *)data MIMEType:(NSString *)MIMEType textEncodingName:(NSString *)textEncodingName baseURL:(NSURL *)baseURL;
- (void)reload;
- (void)stopLoading;
- (void)goBack;
- (void)goForward;
- (nullable NSString *)stringByEvaluatingJavaScriptFromString:(NSString *)script;
@end
NS_ASSUME_NONNULL_END
