#pragma once
// Names only, so that code which mentions web views compiles. Code that uses these classes doesn't link yet.
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@interface WKWebViewConfiguration : NSObject <NSCopying>
@end
@interface WKWebView : UIView
@property(nonatomic, readonly, copy) WKWebViewConfiguration *configuration;
@property(nonatomic, readonly, strong) UIScrollView *scrollView;
@end
@interface WKWebsiteDataStore : NSObject
+ (WKWebsiteDataStore *)defaultDataStore;
+ (WKWebsiteDataStore *)nonPersistentDataStore;
@end
NS_ASSUME_NONNULL_END
