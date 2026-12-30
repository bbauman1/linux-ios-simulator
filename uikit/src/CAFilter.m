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
- (NSString *)description { return _name; }  // apps tell filters apart by it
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
@implementation CABackdropLayer { NSSet *_sources; NSHashTable *_hidden; }
- (instancetype)init { if ((self = [super init])) _scale = 1; return self; }
- (void)simOfferFilters {
  CAFilter *blur = [CAFilter filterWithType:@"gaussianBlur"], *saturate = [CAFilter filterWithType:@"colorSaturate"];
  [blur setValue:@30 forKey:@"inputRadius"]; [saturate setValue:@1.8 forKey:@"inputAmount"];
  _simOwnFilters = NO;
  [self simKeepFilters:@[ saturate, blur ]];
}
- (void)setFilters:(NSArray *)f {
  static const SrMaterial none;
  if (!_simOwnFilters) sr_layer_set(self.srLayer, SR_MATERIAL, (const double *)&none, sizeof none / sizeof(double));
  _simOwnFilters = YES;
  [super setFilters:f];
}
/// A sublayer that a filter takes as its input is never drawn itself.
- (void)simHideSources {
  for (CALayer *l in _hidden.allObjects) if (l.superlayer != self || ![_sources containsObject:l.name]) { sr_layer_set_number(l.srLayer, SR_HIDDEN, 0); [_hidden removeObject:l]; }
  for (CALayer *l in self.sublayers) if (l.name && [_sources containsObject:l.name] && !l.hidden) {
    if (!_hidden) _hidden = [NSHashTable weakObjectsHashTable];
    [_hidden addObject:l];
    sr_layer_set_number(l.srLayer, SR_HIDDEN, 1);
  }
}
- (void)simSetSources:(NSSet *)names { _sources = names; [self simHideSources]; }
- (void)simInsert:(CALayer *)l at:(NSUInteger)i { [super simInsert:l at:i]; [self simHideSources]; }
@end

// Colour filters work in the order they are listed: m = then after m. Both are 4 x 5, by rows.
static void Then(double m[20], const double then[20]) {
  double out[20];
  for (int r = 0; r < 4; r++) for (int c = 0; c < 5; c++) {
    double v = c == 4 ? then[r * 5 + 4] : 0;
    for (int k = 0; k < 4; k++) v += then[r * 5 + k] * m[k * 5 + c];
    out[r * 5 + c] = v;
  }
  memcpy(m, out, sizeof out);
}
// The weights of red, green and blue in how bright a colour looks.
static const double kRed = 0.2126, kGreen = 0.7152, kBlue = 0.0722;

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
    else if ([f.type isEqualToString:@"colorSaturate"]) {
      double s = [[f valueForKey:@"inputAmount"] doubleValue], n = 1 - s;
      // The renderer saturates what is behind before all else, so only a first one can go that way.
      if (backdrop && saturation == 1 && !memcmp(matrix, kIdentity, sizeof matrix)) saturation = s;
      else Then(matrix, (double[20]){n * kRed + s, n * kGreen, n * kBlue, 0, 0, n * kRed, n * kGreen + s, n * kBlue, 0, 0, n * kRed, n * kGreen, n * kBlue + s, 0, 0, 0, 0, 0, 1, 0});
    }
    else if ([f.type isEqualToString:@"luminanceToAlpha"]) Then(matrix, (double[20]){[15] = kRed, [16] = kGreen, [17] = kBlue});  // for masks: white shows, black hides
    else if ([f.type isEqualToString:@"colorInvert"]) Then(matrix, (double[20]){[0] = -1, [4] = 1, [6] = -1, [9] = 1, [12] = -1, [14] = 1, [18] = 1});
    else if ([f.type isEqualToString:@"colorMatrix"]) {
      NSValue *v = [f valueForKey:@"inputColorMatrix"]; NSUInteger size = 0;
      if ([v isKindOfClass:[NSValue class]]) NSGetSizeAndAlignment(v.objCType, &size, NULL);
      if (size == 20 * sizeof(float)) { float m[20]; double d[20]; [v getValue:m]; for (int i = 0; i < 20; i++) d[i] = m[i]; Then(matrix, d); }
    }
  }
  sr_layer_set_number(layer.srLayer, backdrop ? SR_BACKDROP_BLUR_RADIUS : SR_BLUR_RADIUS, blur);
  if (backdrop) [(CABackdropLayer *)layer simSetSources:sources];
  if (backdrop) sr_layer_set_number(layer.srLayer, SR_BACKDROP_SATURATION, saturation);
  sr_layer_set(layer.srLayer, backdrop ? SR_BACKDROP_COLOR_MATRIX : SR_COLOR_MATRIX, matrix, 20);
}

void SIMApplyCompositingFilter(CALayer *layer, id filter) {
  NSString *name = [filter isKindOfClass:[CAFilter class]] ? (((CAFilter *)filter).enabled ? ((CAFilter *)filter).type : nil) : [filter isKindOfClass:[NSString class]] ? filter : nil;
  NSNumber *mode = name ? @{
    @"multiplyBlendMode" : @(SR_BLEND_MULTIPLY), @"screenBlendMode" : @(SR_BLEND_SCREEN), @"overlayBlendMode" : @(SR_BLEND_OVERLAY),
    @"darkenBlendMode" : @(SR_BLEND_DARKEN), @"lightenBlendMode" : @(SR_BLEND_LIGHTEN), @"colorDodgeBlendMode" : @(SR_BLEND_COLOR_DODGE),
    @"colorBurnBlendMode" : @(SR_BLEND_COLOR_BURN), @"softLightBlendMode" : @(SR_BLEND_SOFT_LIGHT), @"hardLightBlendMode" : @(SR_BLEND_HARD_LIGHT),
    @"differenceBlendMode" : @(SR_BLEND_DIFFERENCE), @"exclusionBlendMode" : @(SR_BLEND_EXCLUSION), @"hueBlendMode" : @(SR_BLEND_HUE),
    @"saturationBlendMode" : @(SR_BLEND_SATURATION), @"colorBlendMode" : @(SR_BLEND_COLOR), @"luminosityBlendMode" : @(SR_BLEND_LUMINOSITY),
    @"plusL" : @(SR_BLEND_PLUS_LIGHTER), @"plusD" : @(SR_BLEND_PLUS_DARKER), @"destOut" : @(SR_BLEND_CUT_SIBLINGS),
  }[name] : nil;
  sr_layer_set_number(layer.srLayer, SR_BLEND_MODE, mode ? mode.intValue : SR_BLEND_NORMAL);
}
