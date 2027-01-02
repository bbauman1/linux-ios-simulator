// What UIKit adds to Core Image's classes. Core Image itself is built without UIKit's headers.
#import <Foundation/Foundation.h>
typedef struct CGImage *CGImageRef;
@interface CIImage : NSObject
- (nonnull instancetype)initWithCGImage:(nonnull CGImageRef)image;
@end
@interface UIImage : NSObject
@property(nullable, nonatomic, readonly) CGImageRef CGImage;
@end
// header
@class UIImage;
@implementation CIImage (UIKitAdditions)
- (nullable instancetype)initWithImage:(UIImage *)image { return image.CGImage ? [self initWithCGImage:image.CGImage] : nil; }
- (nullable instancetype)initWithImage:(UIImage *)image options:(nullable NSDictionary *)options { return [self initWithImage:image]; }
@end
