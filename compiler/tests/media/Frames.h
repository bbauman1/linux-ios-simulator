// A library in C and Objective-C whose public header brings Core Media along, as FFmpeg wrappers do.
#import <Foundation/Foundation.h>
#import <CoreMedia/CoreMedia.h>
#import <AudioToolbox/AudioToolbox.h>
NS_ASSUME_NONNULL_BEGIN
@interface Frame : NSObject
@property (nonatomic) CMTime position;
@property (nonatomic, nullable) CVPixelBufferRef pixels;
- (nullable CMSampleBufferRef)copySample CF_RETURNS_RETAINED;
- (instancetype)initWithPosition:(CMTime)position;
@end
NS_ASSUME_NONNULL_END
