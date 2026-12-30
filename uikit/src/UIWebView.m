#import <UIKit/UIKit.h>

@implementation UIWebView { BOOL _failing; }
- (instancetype)initWithFrame:(CGRect)frame {
  if ((self = [super initWithFrame:frame])) {
    _scrollView = [[UIScrollView alloc] initWithFrame:self.bounds];
    _scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scrollView.delegate = self;
    [self addSubview:_scrollView];
    self.backgroundColor = UIColor.whiteColor;
  }
  return self;
}
- (void)fail {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ fprintf(stderr, "tapsim: UIWebView loads no pages. Apps have to use WKWebView, as Apple asks too.\n"); });
  if (_failing) return;
  _failing = YES;
  dispatch_async(dispatch_get_main_queue(), ^{
    self->_failing = NO;
    if ([self.delegate respondsToSelector:@selector(webView:didFailLoadWithError:)])
      [self.delegate webView:self didFailLoadWithError:[NSError errorWithDomain:NSURLErrorDomain code:-1002 userInfo:@{NSLocalizedDescriptionKey : @"UIWebView is no longer supported. Use WKWebView."}]];
  });
}
- (void)loadRequest:(NSURLRequest *)request { _request = request; [self fail]; }
- (void)loadHTMLString:(NSString *)string baseURL:(NSURL *)baseURL { [self fail]; }
- (void)loadData:(NSData *)data MIMEType:(NSString *)type textEncodingName:(NSString *)name baseURL:(NSURL *)baseURL { [self fail]; }
- (void)reload { if (_request) [self fail]; }
- (void)stopLoading {}
- (void)goBack {}
- (void)goForward {}
- (BOOL)canGoBack { return NO; }
- (BOOL)canGoForward { return NO; }
- (BOOL)isLoading { return _failing; }
- (NSString *)stringByEvaluatingJavaScriptFromString:(NSString *)script { return nil; }
@end
