// The App Store page is in a Swift module of its own, because it needs UIKit.
#if !defined(__swift__) && __has_include(<_StoreKit_UIKit/_StoreKit_UIKitForStoreKit.h>)
#import <_StoreKit_UIKit/_StoreKit_UIKitForStoreKit.h>
#endif
