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

void SIMApplyFilters(CALayer *layer, NSArray *filters);
/// Its filters change what is behind it, not itself.
@implementation CABackdropLayer
- (instancetype)init { if ((self = [super init])) _scale = 1; return self; }
- (void)setScale:(CGFloat)s { if (s != _scale) { _scale = s; if (_simOwnFilters) SIMApplyFilters(self, self.filters); } }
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
@end

/// Sublayers that a layer's filters take as input, by name. They are never drawn themselves; a variable blur is as wide as their alpha says.
@implementation SIMFilterSources { NSSet *_names; NSHashTable *_hidden; id _contents; CGRect _frame, _bounds, _center; BOOL _made; }
- (instancetype)initWithNames:(NSSet *)n { if ((self = [super init])) { _names = n; _hidden = [NSHashTable weakObjectsHashTable]; } return self; }
- (void)hideIn:(CALayer *)layer {
  for (CALayer *l in _hidden.allObjects) if (l.superlayer != layer || ![_names containsObject:l.name]) { sr_layer_set_number(l.srLayer, SR_HIDDEN, 0); [_hidden removeObject:l]; }
  for (CALayer *l in layer.sublayers) if (l.name && [_names containsObject:l.name] && !l.hidden) { [_hidden addObject:l]; sr_layer_set_number(l.srLayer, SR_HIDDEN, 1); }
}
- (void)end { for (CALayer *l in _hidden.allObjects) sr_layer_set_number(l.srLayer, SR_HIDDEN, 0); }
/// Draws the source into a mask as large as the layer, when either has changed.
- (void)maskIn:(CALayer *)layer {
  CALayer *source = nil;
  for (CALayer *l in layer.sublayers) if (l.name && [_names containsObject:l.name]) { source = l; break; }
  const CGRect f = source ? source.frame : CGRectNull, b = layer.bounds, c = source ? source.contentsCenter : CGRectNull;
  if (_made && source.contents == _contents && CGRectEqualToRect(f, _frame) && CGRectEqualToRect(b, _bounds) && CGRectEqualToRect(c, _center)) return;
  _made = YES; _contents = source.contents; _frame = f; _bounds = b; _center = c;
  if (!_contents || b.size.width < 1 || b.size.height < 1) { sr_layer_set_blur_mask(layer.srLayer, NULL); return; }
  CALayer *page = [CALayer layer], *copy = [CALayer layer];
  page.simFollowsViews = copy.simFollowsViews = YES;
  page.bounds = b; copy.frame = f;
  copy.contentsScale = source.contentsScale; copy.contents = _contents; copy.contentsCenter = c; copy.contentsGravity = source.contentsGravity;
  [page addSublayer:copy];
  const int w = (int)MIN(ceil(b.size.width), 2048), h = (int)MIN(ceil(b.size.height), 2048);
  CGContextRef g = CGBitmapContextCreate(NULL, w, h, 8, 0, CGColorSpaceCreateDeviceRGB(), kCGImageAlphaPremultipliedLast);
  CGContextTranslateCTM(g, 0, h); CGContextScaleCTM(g, w / b.size.width, -h / b.size.height); CGContextTranslateCTM(g, -b.origin.x, -b.origin.y);
  [page renderInContext:g];
  CGImageRef image = CGBitmapContextCreateImage(g);
  sr_layer_set_blur_mask(layer.srLayer, SIMImage(image));
  CGImageRelease(image); CGContextRelease(g);
}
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

id SIMFilter(NSString *type) {
  CAFilter *f = [CAFilter filterWithType:type];
  f.name = type;
  return f;
}
void SIMApplyFilters(CALayer *layer, NSArray *filters) {
  static const double kIdentity[20] = {1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0};
  BOOL backdrop = [layer isKindOfClass:[CABackdropLayer class]];
  // Shows what is behind through its matrix, by the layer's own alpha. Known only from how apps use it.
  BOOL behind = NO;
  double blur = 0, saturation = 1, matrix[20];
  memcpy(matrix, kIdentity, sizeof matrix);
  NSMutableSet *sources = nil;
  SrImage *mask = NULL;
  for (CAFilter *f in filters) {
    if (![f isKindOfClass:[CAFilter class]] || !f.enabled) continue;
    NSString *source = [f valueForKey:@"inputSourceSublayerName"];
    if (source) { if (!sources) sources = [NSMutableSet new]; [sources addObject:source]; }
    if ([f.type isEqualToString:@"gaussianBlur"]) blur = [[f valueForKey:@"inputRadius"] doubleValue];
    else if ([f.type isEqualToString:@"variableBlur"]) {
      // A backdrop is blurred after it was made smaller by its scale: measured in iOS 27.2, 0.5 doubles the width.
      blur = [[f valueForKey:@"inputRadius"] doubleValue] / (backdrop ? MAX(((CABackdropLayer *)layer).scale, 0.05) : 1);
      id image = [f valueForKey:@"inputMaskImage"];
      if ([image isKindOfClass:[SIMCGImage class]]) mask = SIMImage((__bridge CGImageRef)image);
      else if (!source) blur = 0;  // nothing says where
    }
    else if ([f.type isEqualToString:@"colorSaturate"]) {
      double s = [[f valueForKey:@"inputAmount"] doubleValue], n = 1 - s;
      // The renderer saturates what is behind before all else, so only a first one can go that way.
      if (backdrop && saturation == 1 && !memcmp(matrix, kIdentity, sizeof matrix)) saturation = s;
      else Then(matrix, (double[20]){n * kRed + s, n * kGreen, n * kBlue, 0, 0, n * kRed, n * kGreen + s, n * kBlue, 0, 0, n * kRed, n * kGreen, n * kBlue + s, 0, 0, 0, 0, 0, 1, 0});
    }
    else if ([f.type isEqualToString:@"luminanceToAlpha"]) Then(matrix, (double[20]){[15] = kRed, [16] = kGreen, [17] = kBlue});  // for masks: white shows, black hides
    else if ([f.type isEqualToString:@"colorInvert"]) Then(matrix, (double[20]){[0] = -1, [4] = 1, [6] = -1, [9] = 1, [12] = -1, [14] = 1, [18] = 1});
    else if ([f.type isEqualToString:@"colorMatrix"] || [f.type isEqualToString:@"vibrantColorMatrix"]) {
      if (!backdrop && [f.type isEqualToString:@"vibrantColorMatrix"]) behind = YES;
      NSValue *v = [f valueForKey:@"inputColorMatrix"]; NSUInteger size = 0;
      if ([v isKindOfClass:[NSValue class]]) NSGetSizeAndAlignment(v.objCType, &size, NULL);
      if (size == 20 * sizeof(float)) { float m[20]; double d[20]; [v getValue:m]; for (int i = 0; i < 20; i++) d[i] = m[i]; Then(matrix, d); }
    }
  }
  sr_layer_set_number(layer.srLayer, backdrop ? SR_BACKDROP_BLUR_RADIUS : SR_BLUR_RADIUS, blur);
  sr_layer_set_blur_mask(layer.srLayer, mask);
  [layer.simFilterSources end];
  layer.simFilterSources = sources ? [[SIMFilterSources alloc] initWithNames:sources] : nil;
  [layer.simFilterSources hideIn:layer];
  if (backdrop) sr_layer_set_number(layer.srLayer, SR_BACKDROP_SATURATION, saturation);
  sr_layer_set_number(layer.srLayer, SR_COLOR_MATRIX_BEHIND, behind);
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
