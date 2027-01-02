#import "Frames.h"
@implementation Frame
- (instancetype)initWithPosition:(CMTime)position { if ((self = [super init])) _position = position; return self; }
- (CMSampleBufferRef)copySample {
  CMBlockBufferRef block = NULL; CMSampleBufferRef sample = NULL; CMFormatDescriptionRef format = NULL;
  CMBlockBufferCreateWithMemoryBlock(NULL, NULL, 4, NULL, NULL, 0, 4, kCMBlockBufferAssureMemoryNowFlag, &block);
  CMVideoFormatDescriptionCreate(NULL, kCMVideoCodecType_H264, 64, 48, NULL, &format);
  CMSampleTimingInfo timing = {CMTimeMake(1, 30), _position, kCMTimeInvalid}; size_t size = 4;
  CMSampleBufferCreate(NULL, block, true, NULL, NULL, format, 1, 1, &timing, 1, &size, &sample);
  if (block) CFRelease(block);
  if (format) CFRelease(format);
  return sample;
}
@end
