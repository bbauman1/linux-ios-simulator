// The two classes that apps look up by name for blurs that UIVisualEffectView can't do. Known by name only: they are in no header.
#import <QuartzCore/QuartzCore.h>
#import "UIKitPrivate.h"

/// A filter is a name with inputs. SIMApplyFilters says which ones are drawn.
@interface CAFilter : NSObject <NSCopying, NSMutableCopying>
@property(nonatomic, copy) NSString *name;
@property(nonatomic, readonly, copy) NSString *type;
@property(nonatomic, getter=isEnabled) BOOL enabled;
@end
@implementation CAFilter { NSMutableDictionary *_inputs; }
+ (instancetype)filterWithType:(NSString *)type { return [[self alloc] initWithType:type]; }
+ (instancetype)filterWithName:(NSString *)name { return [[self alloc] initWithType:name]; }
- (instancetype)initWithType:(NSString *)type {
  if ((self = [super init])) { _type = [type copy]; _name = _type; _enabled = YES; _inputs = [NSMutableDictionary new]; }
  return self;
}
- (instancetype)initWithName:(NSString *)name { return [self initWithType:name]; }
- (void)setDefaults { [_inputs removeAllObjects]; }
- (id)valueForUndefinedKey:(NSString *)k { return _inputs[k]; }
- (void)setValue:(id)v forUndefinedKey:(NSString *)k { [_inputs setValue:v forKey:k]; }
- (id)copyWithZone:(NSZone *)z {
  CAFilter *f = [[[self class] alloc] initWithType:_type];
  f.name = _name; f.enabled = _enabled; [f->_inputs setDictionary:_inputs];
  return f;
}
- (id)mutableCopyWithZone:(NSZone *)z { return [self copyWithZone:z]; }
@end

@interface CALayer (SIMInsert)
- (void)simInsert:(CALayer *)l at:(NSUInteger)i;
@end

/// Its filters change what is behind it, not itself.
@interface CABackdropLayer : CALayer
@property(nonatomic) CGFloat scale;
@property(nonatomic, copy) NSString *groupName;
@end
@implementation CABackdropLayer { NSSet *_sources; }
- (instancetype)init { if ((self = [super init])) _scale = 1; return self; }
/// A sublayer that a filter takes as its input is never drawn itself.
- (void)simHideSources {
  for (CALayer *l in self.sublayers) if (l.name && [_sources containsObject:l.name]) sr_layer_set_number(l.srLayer, SR_HIDDEN, 1);
}
- (void)simSetSources:(NSSet *)names { _sources = names; [self simHideSources]; }
- (void)simInsert:(CALayer *)l at:(NSUInteger)i { [super simInsert:l at:i]; [self simHideSources]; }
@end

void SIMApplyFilters(CALayer *layer, NSArray *filters) {
  static const double kIdentity[20] = {1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0};
  BOOL backdrop = [layer isKindOfClass:[CABackdropLayer class]];
  double blur = 0, saturation = 1, matrix[20];
  memcpy(matrix, kIdentity, sizeof matrix);
  NSMutableSet *sources = [NSMutableSet set];
  for (CAFilter *f in filters) {
    if (![f isKindOfClass:[CAFilter class]] || !f.enabled) continue;
    NSString *source = [f valueForKey:@"inputSourceSublayerName"];
    if (source) [sources addObject:source];
    if ([f.type isEqualToString:@"gaussianBlur"]) blur = [[f valueForKey:@"inputRadius"] doubleValue];
    else if ([f.type isEqualToString:@"colorSaturate"]) saturation = [[f valueForKey:@"inputAmount"] doubleValue];
    else if ([f.type isEqualToString:@"colorMatrix"]) {
      NSValue *v = [f valueForKey:@"inputColorMatrix"]; NSUInteger size = 0;
      if ([v isKindOfClass:[NSValue class]]) NSGetSizeAndAlignment(v.objCType, &size, NULL);
      if (size == 20 * sizeof(float)) { float m[20]; [v getValue:m]; for (int i = 0; i < 20; i++) matrix[i] = m[i]; }
    }
  }
  sr_layer_set_number(layer.srLayer, backdrop ? SR_BACKDROP_BLUR_RADIUS : SR_BLUR_RADIUS, blur);
  if (backdrop) [(CABackdropLayer *)layer simSetSources:sources];
  if (backdrop) sr_layer_set_number(layer.srLayer, SR_BACKDROP_SATURATION, saturation);
  else sr_layer_set(layer.srLayer, SR_COLOR_MATRIX, matrix, 20);
}
