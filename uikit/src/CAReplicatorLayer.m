#import "UIKitPrivate.h"
#import "CALayerPrivate.h"

@implementation CAReplicatorLayer
- (NSInteger)instanceCount { return (NSInteger)[self simNumber:SR_REPLICATOR_COUNT]; }
- (void)setInstanceCount:(NSInteger)n { sr_layer_set_number(self.srLayer, SR_REPLICATOR_COUNT, n); }
- (CFTimeInterval)instanceDelay { return [self simNumber:SR_REPLICATOR_DELAY]; }
- (void)setInstanceDelay:(CFTimeInterval)d { sr_layer_set_number(self.srLayer, SR_REPLICATOR_DELAY, d); }
- (CATransform3D)instanceTransform { CATransform3D t; sr_layer_get(self.srLayer, SR_REPLICATOR_TRANSFORM, &t.m11, 16); return t; }
- (void)setInstanceTransform:(CATransform3D)t { [self simSet:SR_REPLICATOR_TRANSFORM values:&t.m11 count:16]; }
- (instancetype)init {
  if ((self = [super init])) _instanceColor = CGColorCreateSRGB(1, 1, 1, 1);
  return self;
}
- (void)dealloc { CGColorRelease(_instanceColor); }
- (void)setInstanceColor:(CGColorRef)c {
  CGColorRetain(c); CGColorRelease(_instanceColor); _instanceColor = c;
  if (c) [self simSet:SR_REPLICATOR_COLOR color:c];
  else { double white[4] = {1, 1, 1, 1}; [self simSet:SR_REPLICATOR_COLOR values:white count:4]; }
}
- (void)simSetOffset:(int)i to:(float)v {
  double o[4] = {0}; sr_layer_get(self.srLayer, SR_REPLICATOR_COLOR_OFFSET, o, 4);
  o[i] = v; [self simSet:SR_REPLICATOR_COLOR_OFFSET values:o count:4];
}
- (float)simOffset:(int)i { double o[4] = {0}; sr_layer_get(self.srLayer, SR_REPLICATOR_COLOR_OFFSET, o, 4); return o[i]; }
#define OFFSET(get, set, i) - (float)get { return [self simOffset:i]; } - (void)set:(float)v { [self simSetOffset:i to:v]; }
OFFSET(instanceRedOffset, setInstanceRedOffset, 0)
OFFSET(instanceGreenOffset, setInstanceGreenOffset, 1)
OFFSET(instanceBlueOffset, setInstanceBlueOffset, 2)
OFFSET(instanceAlphaOffset, setInstanceAlphaOffset, 3)
@end
