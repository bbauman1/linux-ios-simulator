#import "UIKitPrivate.h"
#import "SIMOwnSymbol.h"
#import "SIMSymbolMotions.h"
#include <dlfcn.h>
#if SIM_HAS_SYMBOLS
#include "simsymbols_simrender.h"
#endif

#pragma mark Asset catalogs (contracts/compiled-assets.md)

// Where a bundle's resources may be. A plain executable's are next to it.
static NSArray<NSString *> *ResourceFolders(NSBundle *b) {
  NSMutableOrderedSet *s = [NSMutableOrderedSet new];
  if (b.resourcePath) [s addObject:b.resourcePath];
  if (b.bundlePath) [s addObject:b.bundlePath];
  if (b == NSBundle.mainBundle && b.executablePath) [s addObject:b.executablePath.stringByDeletingLastPathComponent];
  return s.array;
}
NSDictionary *SIMAssets(NSBundle *b) {
  static NSMutableDictionary<NSString *, NSDictionary *> *cache;
  if (!cache) cache = [NSMutableDictionary new];
  b = b ?: NSBundle.mainBundle;
  NSString *key = b.bundlePath ?: @"";
  NSDictionary *hit = cache[key];
  if (hit) return hit;
  NSDictionary *found = @{};
  for (NSString *f in ResourceFolders(b)) {
    NSString *root = [f stringByAppendingPathComponent:@"Assets.simassets"];
    NSData *d = [NSData dataWithContentsOfFile:[root stringByAppendingPathComponent:@"index.json"]];
    id j = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL] : nil;
    if (![j isKindOfClass:[NSDictionary class]]) continue;
    NSMutableDictionary *m = [j mutableCopy];
    m[@"root"] = root;
    found = m;
    break;
  }
  return cache[key] = found;
}
NSDictionary *SIMPickAsset(NSArray<NSDictionary *> *variants, UITraitCollection *t, CGFloat scale) {
  BOOL pad = SIMOnPad();
  NSDictionary *env = @{@"idiom" : pad ? @"ipad" : @"iphone", @"luminosity" : t.userInterfaceStyle == UIUserInterfaceStyleDark ? @"dark" : @"light",
                        @"widthClass" : SIMIsPad() ? @"regular" : @"compact", @"heightClass" : @"regular",
                        @"direction" : SIMAppIsRightToLeft() ? @"right-to-left" : @"left-to-right"};
  // A picture with one direction only is shown for both, and UIImageView turns it around for the other one.
  NSMutableSet *directions = [NSMutableSet new];
  for (NSDictionary *v in variants) if (v[@"traits"][@"direction"]) [directions addObject:v[@"traits"][@"direction"]];
  NSDictionary *best = nil;
  NSInteger bestTraits = 0;
  double bestCost = 0;
  for (NSDictionary *v in variants) {
    NSDictionary *traits = v[@"traits"];
    BOOL fits = YES;
    // What is only for the other kind of device comes last, so that an app without a picture for this one still shows something.
    BOOL other = [traits[@"idiom"] isEqual:pad ? @"iphone" : @"ipad"];
    for (NSString *k in traits) if (![env[k] isEqual:traits[k]] && !(other && [k isEqual:@"idiom"]) && !(directions.count == 1 && [k isEqual:@"direction"])) fits = NO;
    if (!fits) continue;
    NSInteger count = (NSInteger)traits.count - (other ? 100 : 0);
    double s = [v[@"scale"] doubleValue] ?: 1;
    double cost = s >= scale ? s - scale : 100 + scale - s;  // nearest from above, else the largest
    if (!best || count > bestTraits || (count == bestTraits && cost < bestCost)) { best = v; bestTraits = count; bestCost = cost; }
  }
  return best;
}

UIImage *SIMAppIcon(void) {
  NSDictionary *assets = SIMAssets(nil), *best = nil;
  NSString *name = assets[@"appIcon"];
  double most = 0;
  for (NSDictionary *r in name ? assets[@"appIcons"][name][@"renditions"] : nil) {
    if ([r[@"traits"][@"luminosity"] isEqual:@"dark"] || !r[@"file"]) continue;
    id size = r[@"size"];
    double w = [([size isKindOfClass:[NSArray class]] ? [size firstObject] : size) doubleValue] * ([r[@"scale"] doubleValue] ?: 1);
    if (!best || w > most) { best = r; most = w; }
  }
  return best ? [UIImage imageWithContentsOfFile:[assets[@"root"] stringByAppendingPathComponent:best[@"file"]]] : nil;
}

#pragma mark Symbols

@implementation UIImageConfiguration
- (id)copyWithZone:(NSZone *)z { return self; }
@end
@implementation UIImageSymbolConfiguration { @package CGFloat _size; UIImageSymbolWeight _weight; UIImageSymbolScale _scale; NSArray<UIColor *> *_colors; }  // colours: front layer first
+ (UIImageSymbolConfiguration *)unspecifiedConfiguration { return [UIImageSymbolConfiguration new]; }
+ (instancetype)configurationWithPointSize:(CGFloat)p { return [self configurationWithPointSize:p weight:0]; }
+ (instancetype)configurationWithPointSize:(CGFloat)p weight:(UIImageSymbolWeight)w { return [self configurationWithPointSize:p weight:w scale:0]; }
+ (instancetype)configurationWithPointSize:(CGFloat)p weight:(UIImageSymbolWeight)w scale:(UIImageSymbolScale)s {
  UIImageSymbolConfiguration *c = [self new];
  c->_size = p; c->_weight = w; c->_scale = s;
  return c;
}
+ (instancetype)configurationWithWeight:(UIImageSymbolWeight)w { return [self configurationWithPointSize:0 weight:w scale:0]; }
+ (instancetype)configurationWithScale:(UIImageSymbolScale)s { return [self configurationWithPointSize:0 weight:0 scale:s]; }
+ (instancetype)configurationWithTextStyle:(UIFontTextStyle)t { return [self configurationWithTextStyle:t scale:0]; }
+ (instancetype)configurationWithTextStyle:(UIFontTextStyle)t scale:(UIImageSymbolScale)s { return [self configurationWithFont:[UIFont preferredFontForTextStyle:t] scale:s]; }
+ (instancetype)configurationWithFont:(UIFont *)f { return [self configurationWithFont:f scale:0]; }
+ (instancetype)configurationWithFont:(UIFont *)f scale:(UIImageSymbolScale)s {
  double w = sr_font_weight(f.srFont);
  return [self configurationWithPointSize:f.pointSize weight:MAX(1, MIN(9, (int)round(w / 100))) scale:s];
}
+ (instancetype)configurationWithHierarchicalColor:(UIColor *)c { return [self configurationWithPaletteColors:@[ c, [c colorWithAlphaComponent:0.5], [c colorWithAlphaComponent:0.25] ]]; }  // the last for shapes behind a mark
+ (instancetype)configurationWithPaletteColors:(NSArray<UIColor *> *)a { UIImageSymbolConfiguration *c = [self new]; c->_colors = [a copy]; return c; }
+ (instancetype)configurationPreferringMulticolor { return [self new]; }
+ (instancetype)configurationPreferringMonochrome { UIImageSymbolConfiguration *c = [self new]; c->_colors = @[]; return c; }
- (BOOL)isEqual:(UIImageSymbolConfiguration *)o {
  return o == self || ([o isKindOfClass:[UIImageSymbolConfiguration class]] && o->_size == _size && o->_weight == _weight && o->_scale == _scale && (o->_colors == _colors || [o->_colors isEqual:_colors]));
}
- (NSUInteger)hash { return (NSUInteger)(_size * 100) + _weight * 7 + _scale; }
- (instancetype)configurationByApplyingConfiguration:(UIImageConfiguration *)other {
  if (![other isKindOfClass:[UIImageSymbolConfiguration class]]) return self;
  UIImageSymbolConfiguration *o = (id)other;
  UIImageSymbolConfiguration *c = [UIImageSymbolConfiguration configurationWithPointSize:o->_size ?: _size weight:o->_weight ?: _weight scale:o->_scale ?: _scale];
  c->_colors = o->_colors ?: _colors;
  return c;
}
@end

#pragma mark UIImage

@interface UIImageAsset () { @public UIImage *_named; NSMutableDictionary<NSNumber *, UIImage *> *_images; }
- (UIImage *)simPick:(UITraitCollection *)t;
@end
@interface UIImage ()
- (void)simSetAsset:(UIImageAsset *)asset;
@end
@implementation UIImageAsset
- (UIImage *)simPick:(UITraitCollection *)t {
  UIImage *i = _images[@(t.userInterfaceStyle)] ?: _images[@(UIUserInterfaceStyleUnspecified)] ?: _images[@(UIUserInterfaceStyleLight)] ?: _images.allValues.firstObject;
  return i ?: [_named simImageForTraits:t];
}
- (UIImage *)imageWithTraitCollection:(UITraitCollection *)t { return [self simPick:t] ?: [UIImage new]; }
- (void)registerImage:(UIImage *)i withTraitCollection:(UITraitCollection *)t {
  if (!_images) _images = [NSMutableDictionary new];
  if (_named && !_images.count) _images[@(UIUserInterfaceStyleUnspecified)] = _named;
  _images[@(t.userInterfaceStyle)] = i;
  [i simSetAsset:self];
  if (_named) [_named simSetAsset:self];
}
- (void)unregisterImageWithTraitCollection:(UITraitCollection *)t { [_images removeObjectForKey:@(t.userInterfaceStyle)]; }
@end
static NSString *SymbolLook(UITraitCollection *t) { return [NSString stringWithFormat:@"%d %d", (int)(t.userInterfaceStyle == UIUserInterfaceStyleDark), (int)t.userInterfaceLevel]; }

// The app's icon, asked for by its name or as "AppIcon60x60", which is what Info.plist lists. Xcode puts it at two pixels per point in the app.
static UIImage *AppIconPicture(NSDictionary *assets, NSString *name, UITraitCollection *t) {
  NSDictionary *icons = assets[@"appIcons"];
  if (!icons.count) return nil;
  double side = 60;
  NSDictionary *icon = icons[name];
  if (!icon) {
    NSRange r = [name rangeOfString:@"[0-9.]+x[0-9.]+$" options:NSRegularExpressionSearch];
    if (r.location == NSNotFound) return nil;
    icon = icons[[name substringToIndex:r.location]];
    side = [[name substringFromIndex:r.location] doubleValue];
  }
  if (!icon || side <= 0) return nil;
  static NSCache *cache;
  if (!cache) cache = [NSCache new];
  BOOL dark = NO;  // An icon can have a picture for dark mode.
  if (t.userInterfaceStyle == UIUserInterfaceStyleDark)
    for (NSDictionary *r in icon[@"renditions"]) dark |= [r[@"traits"][@"luminosity"] isEqual:@"dark"];
  NSString *key = [NSString stringWithFormat:@"%@/%@/%d", assets[@"root"], name, dark];
  UIImage *made = [cache objectForKey:key];
  if (made) return made;
  NSDictionary *best;
  double bestSide = 0;
  for (NSDictionary *r in icon[@"renditions"]) {
    NSString *look = r[@"traits"][@"luminosity"];
    if (dark ? ![look isEqual:@"dark"] : look != nil) continue;  // tinted icons have one too
    double pixels = [[r[@"size"] firstObject] doubleValue] * ([r[@"scale"] doubleValue] ?: 1);
    BOOL fits = pixels >= side * 2, better = bestSide >= side * 2 ? fits && pixels < bestSide : pixels > bestSide;
    if (!best || better) { best = r; bestSide = pixels; }
  }
  UIImage *whole = best ? [UIImage imageWithContentsOfFile:[assets[@"root"] stringByAppendingPathComponent:best[@"file"]]] : nil;
  if (!whole) return nil;
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat preferredFormat];
  f.scale = 2;
  CGRect all = CGRectMake(0, 0, side, side);
  made = [[[UIGraphicsImageRenderer alloc] initWithSize:all.size format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) { [whole drawInRect:all]; }];
  if (made) [cache setObject:made forKey:key];
  return made;
}

@implementation UIImage { SrImage *_i; CGImageRef _cg; UIColor *_tint; NSBundle *_bundle; NSString *_name, *_symbol; UIImageSymbolConfiguration *_config; BOOL _isOwnSymbol, _hasValue; double _value; NSString *_drawnFor; UIImageAsset *_asset; }
static const int32_t kExif[] = {1, 3, 8, 6, 2, 4, 5, 7};  // for each UIImageOrientation
// _i is upright and what gets drawn; CGImage has the pixels as they were stored.
- (void)simKeep:(CGImageRef)i as:(UIImageOrientation)o { CGImageRetain(i); CGImageRelease(_cg); _cg = i; _imageOrientation = o; }
// Takes over the caller's reference.
- (instancetype)initTaking:(SrImage *)i {
  if (!i) return nil;
  if ((self = [super init])) { _i = i; _cg = (CGImageRef)(__bridge_retained void *)[[SIMCGImage alloc] initTaking:sr_retain(i)]; }
  return self;
}
- (void)dealloc { sr_release(_i); CGImageRelease(_cg); }
- (id)copyWithZone:(NSZone *)z { return self; }
- (UIImage *)simVariant {
  UIImage *v = _i ? [[UIImage alloc] initTaking:sr_retain(_i)] : [UIImage new];  // UIImage() is empty
  [v simKeep:_cg as:_imageOrientation];
  v->_renderingMode = _renderingMode; v->_capInsets = _capInsets; v->_resizingMode = _resizingMode;
  v->_simResizable = _simResizable; v->_tint = _tint; v->_bundle = _bundle; v->_name = _name;
  v->_images = _images; v->_duration = _duration;
  v->_symbol = _symbol; v->_isOwnSymbol = _isOwnSymbol; v->_config = _config; v->_baselineOffsetFromBottom = _baselineOffsetFromBottom; v->_hasBaseline = _hasBaseline;
  v->_flipsForRightToLeftLayoutDirection = _flipsForRightToLeftLayoutDirection; v->_alignmentRectInsets = _alignmentRectInsets; v->_asset = _asset; v->_drawnFor = _drawnFor;
  v->_hasValue = _hasValue; v->_value = _value;
  return v;
}
// Equal when they look the same everywhere: the same symbol in the same configuration, or the same pixels used in the same way.
- (BOOL)isEqual:(UIImage *)o {
  if (o == self) return YES;
  if (![o isKindOfClass:[UIImage class]] || o->_renderingMode != _renderingMode || o->_imageOrientation != _imageOrientation || o->_resizingMode != _resizingMode || o->_simResizable != _simResizable) return NO;
  if (!UIEdgeInsetsEqualToEdgeInsets(o->_capInsets, _capInsets) || !UIEdgeInsetsEqualToEdgeInsets(o->_alignmentRectInsets, _alignmentRectInsets)) return NO;
  if (o->_flipsForRightToLeftLayoutDirection != _flipsForRightToLeftLayoutDirection || o->_hasBaseline != _hasBaseline || o->_baselineOffsetFromBottom != _baselineOffsetFromBottom || o->_duration != _duration) return NO;
  if ((o->_tint || _tint) && ![o->_tint isEqual:_tint]) return NO;
  if ((o->_images || _images) && ![o->_images isEqual:_images]) return NO;
  if (!_symbol || !o->_symbol) return o->_i == _i;
  if (o->_hasValue != _hasValue || o->_value != _value || o->_isOwnSymbol != _isOwnSymbol || (_isOwnSymbol && o->_bundle != _bundle)) return NO;
  return [o->_symbol isEqual:_symbol] && (o->_config == _config || [o->_config isEqual:_config]) && (o->_drawnFor == _drawnFor || [o->_drawnFor isEqual:_drawnFor]);
}
- (NSUInteger)hash { return _symbol ? _symbol.hash : (NSUInteger)_i; }
+ (UIImage *)animatedImageWithImages:(NSArray<UIImage *> *)a duration:(NSTimeInterval)d {
  NSMutableArray *all = [NSMutableArray new];
  for (UIImage *i in a) [all addObjectsFromArray:i->_images ?: @[ i ]];
  if (!all.count) return nil;
  UIImage *v = [all[0] simVariant];
  v->_images = [all copy];
  v->_duration = d > 0 ? d : all.count / 30.0;
  return v;
}
+ (UIImage *)animatedImageNamed:(NSString *)n duration:(NSTimeInterval)d {
  NSMutableArray *a = [NSMutableArray new];
  for (int k = 0; k < 1024; k++) {
    UIImage *i = [self imageNamed:[n stringByAppendingFormat:@"%d", k]];
    if (i) [a addObject:i]; else if (k) break;  // the first may be 0 or 1
  }
  return [self animatedImageWithImages:a duration:d];
}
+ (UIImage *)imageNamed:(NSString *)n { return [self imageNamed:n inBundle:nil compatibleWithTraitCollection:nil]; }
+ (UIImage *)imageNamed:(NSString *)n inBundle:(NSBundle *)b withConfiguration:(UIImageConfiguration *)c {
  UIImage *i = [self imageNamed:n inBundle:b compatibleWithTraitCollection:nil];
  return c ? [i imageWithConfiguration:c] : i;
}
// Icons of an app have no parts that a value could turn off here; the value stays with the image.
+ (UIImage *)imageNamed:(NSString *)n inBundle:(NSBundle *)b variableValue:(double)v withConfiguration:(UIImageConfiguration *)c {
  UIImage *i = [[self imageNamed:n inBundle:b withConfiguration:c] simVariant];
  if (i && i->_symbol) { i->_hasValue = YES; i->_value = MIN(1, MAX(0, v)); }
  return i;
}
+ (UIImage *)imageNamed:(NSString *)n inBundle:(NSBundle *)b compatibleWithTraitCollection:(UITraitCollection *)t {
  if (!n.length) return nil;
  b = b ?: NSBundle.mainBundle;
  t = t ?: UITraitCollection.currentTraitCollection;
  CGFloat scale = UIScreen.mainScreen.scale;
  NSDictionary *assets = SIMAssets(b), *entry = assets[@"images"][n];
  NSDictionary *r = SIMPickAsset(entry[@"renditions"], t, scale);
  if (r) {
    static NSCache *cache;
    if (!cache) cache = [NSCache new];
    NSString *path = [assets[@"root"] stringByAppendingPathComponent:r[@"file"]];
    UIImage *i = [cache objectForKey:path];
    if (i) return i;
    NSData *d = [NSData dataWithContentsOfFile:path];
    double s = [r[@"scale"] doubleValue] ?: 1;
    i = d ? [[UIImage alloc] initWithData:d scale:s] : nil;
    if (!i) { NSLog(@"[UIKit] Can't read the image \"%@\" (%@)", n, r[@"file"]); return nil; }
    i->_bundle = b; i->_name = [n copy];
    if ([entry[@"rendering"] isEqual:@"template"]) i->_renderingMode = UIImageRenderingModeAlwaysTemplate;
    if ([entry[@"rendering"] isEqual:@"original"]) i->_renderingMode = UIImageRenderingModeAlwaysOriginal;
    if (r[@"traits"][@"direction"]) {
      i->_flipsForRightToLeftLayoutDirection = YES;
      for (NSDictionary *o in entry[@"renditions"]) if (o[@"traits"][@"direction"] && ![o[@"traits"][@"direction"] isEqual:r[@"traits"][@"direction"]]) i->_flipsForRightToLeftLayoutDirection = NO;
    }
    NSDictionary *c = r[@"capInsets"];
    if (c) {
      if (![r[@"centerMode"] isEqual:@"tile"]) i = [i simSliced:c scale:s];
      i->_capInsets = UIEdgeInsetsMake([c[@"top"] doubleValue] / s, [c[@"left"] doubleValue] / s, [c[@"bottom"] doubleValue] / s, [c[@"right"] doubleValue] / s);
      i->_resizingMode = [r[@"centerMode"] isEqual:@"tile"] ? UIImageResizingModeTile : UIImageResizingModeStretch;
    }
    [cache setObject:i forKey:path];
    return i;
  }
  UIImage *symbol = [self simOwnSymbolNamed:n inBundle:b withConfiguration:nil];
  if (symbol) return symbol;
  UIImage *icon = AppIconPicture(assets, n, t);
  if (icon) return icon;
  NSString *ext = n.pathExtension.length ? n.pathExtension : @"png", *base = n.pathExtension.length ? n.stringByDeletingPathExtension : n;
  static NSCache *files;
  if (!files) files = [NSCache new];
  for (NSString *folder in ResourceFolders(b))
    for (NSString *suffix in @[ @"@3x", @"@2x", @"" ]) {
      NSString *path = [folder stringByAppendingPathComponent:[NSString stringWithFormat:@"%@%@.%@", base, suffix, ext]];
      UIImage *i = [files objectForKey:path] ?: [self imageWithContentsOfFile:path];
      if (i) { [files setObject:i forKey:path]; return i; }
    }
  // Old code asks for "flower.jpg" after the picture has moved into a catalog, where it is only "flower".
  return n.pathExtension.length && assets[@"images"][base] ? [self imageNamed:base inBundle:b compatibleWithTraitCollection:t] : nil;
}
/// Xcode leaves the part that is stretched out of a sliced picture, except for one pixel. So the picture is as large as its edges and that
/// pixel, and an app that tiles it again with the same edges sees no seams.
- (UIImage *)simSliced:(NSDictionary *)c scale:(double)s {
  CGImageRef whole = self.CGImage;
  if (!whole || self.size.width <= 0) return self;
  // The edges count in pixels of the file. A PDF is drawn finer than that.
  CGFloat fine = CGImageGetWidth(whole) / self.size.width, k = fine / s, pixel = MAX(1, round(k));
  CGFloat size[2] = {CGImageGetWidth(whole), CGImageGetHeight(whole)}, to[2][4], from[2][4];
  int parts[2];
  BOOL cut = NO;
  NSArray *names = @[ @"left", @"right", @"top", @"bottom" ];
  for (int a = 0; a < 2; a++) {
    CGFloat first = round([c[names[a * 2]] doubleValue] * k), last = round([c[names[a * 2 + 1]] doubleValue] * k);
    BOOL here = first + last > 0 && first + last + pixel < size[a];
    cut |= here; parts[a] = here ? 2 : 1;
    // Everything up to the pixel in the middle, and what comes after the stretched part.
    from[a][0] = 0; from[a][1] = here ? first + pixel : size[a]; from[a][2] = size[a] - last; from[a][3] = last;
    to[a][0] = 0; to[a][1] = first + pixel;
  }
  if (!cut) return self;
  CGSize new = CGSizeMake(parts[0] == 2 ? from[0][1] + from[0][3] : size[0], parts[1] == 2 ? from[1][1] + from[1][3] : size[1]);
  UIGraphicsBeginImageContextWithOptions(new, NO, 1);
  for (int x = 0; x < parts[0]; x++) for (int y = 0; y < parts[1]; y++) {
    CGRect r = CGRectMake(from[0][x * 2], from[1][y * 2], from[0][x * 2 + 1], from[1][y * 2 + 1]);
    if (r.size.width <= 0 || r.size.height <= 0) continue;
    CGImageRef piece = CGImageCreateWithImageInRect(whole, r);
    [[UIImage imageWithCGImage:piece] drawAtPoint:CGPointMake(to[0][x], to[1][y])];
    CGImageRelease(piece);
  }
  CGImageRef done = UIGraphicsGetImageFromCurrentImageContext().CGImage;
  UIImage *v = done ? [[UIImage alloc] initWithCGImage:done scale:fine orientation:UIImageOrientationUp] : self;
  UIGraphicsEndImageContext();
  if (v != self) { v->_renderingMode = _renderingMode; v->_bundle = _bundle; v->_name = _name; v->_flipsForRightToLeftLayoutDirection = _flipsForRightToLeftLayoutDirection; }
  return v;
}
+ (UIImage *)simOwnSymbolNamed:(NSString *)n inBundle:(NSBundle *)b withConfiguration:(UIImageSymbolConfiguration *)k {
  CGFloat times = 1, size = k && k->_size > 0 ? k->_size : 17;
  SIMOwnSymbol *s = SIMFindOwnSymbol(b, n, k ? k->_weight : 0, k && k->_scale > 0 ? k->_scale : UIImageSymbolScaleMedium, &times);
  if (!s) return nil;
  times *= size / 100;
  // System symbols have about this much room above and below what is drawn.
  CGFloat room = size * 0.06, scale = UIScreen.mainScreen.scale;
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat preferredFormat];
  f.scale = scale; f.opaque = NO;
  CGSize whole = CGSizeMake(MAX(1, round(s.width * times * scale)) / scale, MAX(1, round((s.ink.size.height * times + 2 * room) * scale)) / scale);
  UIImage *drawn = [[[UIGraphicsImageRenderer alloc] initWithSize:whole format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) {
    CGContextTranslateCTM(c.CGContext, 0, room - CGRectGetMinY(s.ink) * times);
    CGContextScaleCTM(c.CGContext, times, times);
    for (NSUInteger x = 0; x < s.paths.count; x++) {
      NSUInteger colors = k ? k->_colors.count : 0;
      [colors ? k->_colors[MIN(colors - 1, s.levels[x].unsignedIntegerValue)] : UIColor.blackColor setFill];
      [s.paths[x] fill];
    }
  }];
  UIImage *i = [[self alloc] initTaking:sr_retain(drawn->_i)];
  i->_symbol = [n copy]; i->_isOwnSymbol = YES; i->_bundle = b; i->_config = k; i->_hasBaseline = YES;
  if (k && k->_colors.count) { i->_renderingMode = UIImageRenderingModeAlwaysOriginal; i->_drawnFor = SymbolLook(UITraitCollection.currentTraitCollection); }
  i->_baselineOffsetFromBottom = round((CGRectGetMaxY(s.ink) * times + room) * scale) / scale;
  return i;
}
- (UIImage *)simSymbolWithConfiguration:(UIImageSymbolConfiguration *)c {
  if (!_isOwnSymbol) return [UIImage simSymbolNamed:_symbol value:_hasValue ? &_value : NULL withConfiguration:c];
  UIImage *i = [UIImage simOwnSymbolNamed:_symbol inBundle:_bundle withConfiguration:c];
  if (i) { i->_hasValue = _hasValue; i->_value = _value; }
  return i;
}
// Apple's own way to its private symbols, which libraries use for all of them.
+ (UIImage *)_systemImageNamed:(NSString *)n { return [self systemImageNamed:n withConfiguration:nil]; }
+ (UIImage *)_systemImageNamed:(NSString *)n withConfiguration:(UIImageConfiguration *)c { return [self systemImageNamed:n withConfiguration:c]; }
+ (UIImage *)systemImageNamed:(NSString *)n { return [self systemImageNamed:n withConfiguration:nil]; }
// Drawn at the screen's scale at its final size.
+ (UIImage *)systemImageNamed:(NSString *)n compatibleWithTraitCollection:(UITraitCollection *)t { return [self systemImageNamed:n withConfiguration:nil]; }
+ (UIImage *)systemImageNamed:(NSString *)n variableValue:(double)v withConfiguration:(UIImageConfiguration *)c { return [self simSymbolNamed:n value:&v withConfiguration:c]; }
+ (UIImage *)systemImageNamed:(NSString *)n withConfiguration:(UIImageConfiguration *)c { return [self simSymbolNamed:n value:NULL withConfiguration:c]; }
#if SIM_HAS_SYMBOLS
// Arrows named after a direction of reading turn around with it.
static NSString *Turned(NSString *n) {
  if (!SIMAppIsRightToLeft() || !([n hasPrefix:@"chevron."] || [n hasPrefix:@"arrow"])) return n;
  NSMutableArray *parts = [[n componentsSeparatedByString:@"."] mutableCopy];
  for (NSUInteger i = 0; i < parts.count; i++) {
    if ([parts[i] isEqual:@"forward"]) parts[i] = @"backward";
    else if ([parts[i] isEqual:@"backward"]) parts[i] = @"forward";
  }
  return [parts componentsJoinedByString:@"."];
}
static SimSymbolMatch Find(NSString *n, double size, NSInteger weight, NSInteger scale, SimSymbol *s) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{ sim_symbols_set_ios_version(SIMSystemVersion()); });
  return sim_symbol_lookup(n.UTF8String, size > 0 ? size : 17, (int)weight, scale > 0 ? (SimSymbolScale)scale : SIM_SYMBOL_MEDIUM, s);
}
#endif
// The value, from 0 to 1, fades the parts of symbols such as wifi that are above it.
+ (UIImage *)simSymbolNamed:(NSString *)n value:(const double *)value withConfiguration:(UIImageConfiguration *)c {
#if SIM_HAS_SYMBOLS
  if (!n.length) return nil;
  UIImageSymbolConfiguration *k = [c isKindOfClass:[UIImageSymbolConfiguration class]] ? (id)c : nil;
  SimSymbol s;
  NSString *asked = Turned(n);
  if (Find(asked, k ? k->_size : 0, k ? k->_weight : 0, k ? k->_scale : 0, &s) == SIM_SYMBOL_MISSING) {
    static NSMutableSet *logged;
    if (!logged) logged = [NSMutableSet new];
    if (![logged containsObject:n]) { [logged addObject:n]; NSLog(@"[UIKit] No symbol named \"%@\"", n); }
  }
  double v = value ? MIN(1, MAX(0, *value)) : 0;
  if (value) sim_symbol_set_value(&s, v);
  double scale = UIScreen.mainScreen.scale;
  int32_t w = MAX(1, (int32_t)round(s.width * scale)), h = MAX(1, (int32_t)round(s.height * scale));
  SrContext *ctx = sr_context_create_bitmap(w, h, scale);
  SrColor black = sr_rgba(0, 0, 0, 1);
  int n_ = k ? (int)MIN(3, k->_colors.count) : 0;
  SrColor paints[3];
  for (int x = 0; x < n_; x++) paints[x] = SIMColor(k->_colors[x].CGColor);
  sim_symbol_draw(ctx, &s, n_ ? paints : &black, n_ ? n_ : 1);
  UIImage *i = [[self alloc] initTaking:sr_context_copy_image(ctx)];
  sr_release(ctx);
  i->_symbol = [n copy]; i->_config = k; i->_hasBaseline = YES; i->_hasValue = value != NULL; i->_value = v;
  if (n_) { i->_renderingMode = UIImageRenderingModeAlwaysOriginal; i->_drawnFor = SymbolLook(UITraitCollection.currentTraitCollection); }
  i->_baselineOffsetFromBottom = round(s.baseline * scale) / scale;
  return i;
#else
  static dispatch_once_t once;
  dispatch_once(&once, ^{ NSLog(@"[UIKit] Built without system symbols (SIMSYMBOLS_DIR)"); });
  return nil;
#endif
}
- (BOOL)isSymbolImage { return _symbol != nil; }
- (NSString *)simSymbolName { return _isOwnSymbol ? nil : _symbol; }
#if SIM_HAS_SYMBOLS
- (int)simSymbol:(SimSymbol *)s paints:(SrColor *)paints {
  UIImageSymbolConfiguration *k = _config;
  // An app's own symbol moves as one piece, like a square of its size.
  Find(_isOwnSymbol ? @"square.fill" : Turned(_symbol), k ? k->_size : 0, k ? k->_weight : 0, k ? k->_scale : 0, s);
  if (_hasValue) sim_symbol_set_value(s, _value);
  int n = k ? (int)MIN(3, k->_colors.count) : 0;
  for (int x = 0; x < n; x++) paints[x] = SIMColor(k->_colors[x].CGColor);
  return n;
}
#endif
- (BOOL)isHighDynamicRange { return NO; }
+ (UIImage *)addImage { return [self systemImageNamed:@"plus.circle"]; }
+ (UIImage *)removeImage { return [self systemImageNamed:@"minus.circle"]; }
+ (UIImage *)actionsImage { return [self systemImageNamed:@"ellipsis.circle"]; }
+ (UIImage *)checkmarkImage { return [self systemImageNamed:@"checkmark"]; }
+ (UIImage *)strokedCheckmarkImage { return [self systemImageNamed:@"checkmark.circle"]; }
- (UIImageConfiguration *)configuration { return _config; }
- (UIImageSymbolConfiguration *)symbolConfiguration { return _config ?: _symbol ? UIImageSymbolConfiguration.unspecifiedConfiguration : nil; }
- (UIImage *)imageByApplyingSymbolConfiguration:(UIImageSymbolConfiguration *)c {
  if (!_symbol) return self;
  UIImage *i = [self simSymbolWithConfiguration:_config ? [_config configurationByApplyingConfiguration:c] : c];
  if (_renderingMode != UIImageRenderingModeAutomatic && !_drawnFor) i->_renderingMode = _renderingMode;  // unless colours of a configuration set it
  i->_tint = _tint;
  return i;
}
- (UIImage *)imageWithConfiguration:(UIImageConfiguration *)c { return [c isKindOfClass:[UIImageSymbolConfiguration class]] ? [self imageByApplyingSymbolConfiguration:(id)c] : self; }
- (UIImage *)simFilled {
#if SIM_HAS_SYMBOLS
  NSString *n = _symbol && !_isOwnSymbol ? [_symbol stringByAppendingString:@".fill"] : nil;
  SimSymbol s;
  if (!n || Find(n, 17, 0, 0, &s) == SIM_SYMBOL_MISSING) return self;
  UIImage *i = [UIImage simSymbolNamed:n value:_hasValue ? &_value : NULL withConfiguration:_config];
  i->_renderingMode = _renderingMode; i->_tint = _tint;
  return i;
#else
  return self;
#endif
}
// The same named image as it should look with other traits.
- (UIImage *)simImageForTraits:(UITraitCollection *)t {
  if (_asset) {
    UIImage *i = [_asset simPick:t];
    if (i && i->_i != _i) { UIImage *v = [i simVariant]; v->_renderingMode = _renderingMode; v->_tint = _tint; v->_asset = _asset; return v; }
    return self;
  }
  if (_drawnFor && ![_drawnFor isEqual:SymbolLook(t)]) {  // its colours may differ in the dark
    __block UIImage *i;
    [t performAsCurrentTraitCollection:^{ i = [self simSymbolWithConfiguration:self->_config]; }];
    i->_renderingMode = _renderingMode; i->_tint = _tint;
    return i;
  }
  if (!_name) return self;
  UIImage *i = [UIImage imageNamed:_name inBundle:_bundle compatibleWithTraitCollection:t];
  if (!i || i->_i == _i) return self;
  UIImage *v = [i simVariant];
  v->_renderingMode = _renderingMode; v->_capInsets = _capInsets; v->_resizingMode = _resizingMode; v->_simResizable = _simResizable; v->_tint = _tint;
  return v;
}
- (UIImageAsset *)imageAsset {
  if (_asset) return _asset;
  UIImageAsset *a = [UIImageAsset new];
  a->_named = self;
  return a;
}
- (void)simSetAsset:(UIImageAsset *)a { _asset = a; }
- (UIImage *)simRedraw:(CGSize)s with:(void (^)(void))draw {
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new];
  f.scale = self.scale;
  return [[[UIGraphicsImageRenderer alloc] initWithSize:s format:f] imageWithActions:^(UIGraphicsImageRendererContext *c) { draw(); }];
}
- (UIImage *)imageWithHorizontallyFlippedOrientation {
  CGSize s = self.size;
  UIImage *plain = [[UIImage alloc] initTaking:sr_retain(_i)];
  UIImage *i = [self simRedraw:s with:^{ CGContextRef c = UIGraphicsGetCurrentContext(); CGContextTranslateCTM(c, s.width, 0); CGContextScaleCTM(c, -1, 1); [plain drawInRect:CGRectMake(0, 0, s.width, s.height)]; }];
  i->_renderingMode = _symbol && _renderingMode == UIImageRenderingModeAutomatic ? UIImageRenderingModeAlwaysTemplate : _renderingMode;
  i->_tint = _tint; i->_baselineOffsetFromBottom = _baselineOffsetFromBottom; i->_hasBaseline = _hasBaseline;
  i->_capInsets = UIEdgeInsetsMake(_capInsets.top, _capInsets.right, _capInsets.bottom, _capInsets.left); i->_resizingMode = _resizingMode; i->_simResizable = _simResizable;
  return i;
}
- (UIImage *)imageFlippedForRightToLeftLayoutDirection { UIImage *v = [self simVariant]; v->_flipsForRightToLeftLayoutDirection = YES; return v; }
- (UIImage *)imageWithBaselineOffsetFromBottom:(CGFloat)o { UIImage *v = [self simVariant]; v->_baselineOffsetFromBottom = o; v->_hasBaseline = YES; return v; }
- (UIImage *)imageWithoutBaseline { UIImage *v = [self simVariant]; v->_baselineOffsetFromBottom = 0; v->_hasBaseline = NO; return v; }
- (UIImage *)imageWithAlignmentRectInsets:(UIEdgeInsets)i { UIImage *v = [self simVariant]; v->_alignmentRectInsets = i; return v; }
- (UIImage *)imageByPreparingForDisplay { return self; }
- (void)prepareForDisplayWithCompletionHandler:(void (^)(UIImage *))h { dispatch_async(dispatch_get_global_queue(0, 0), ^{ h(self); }); }
// Fits inside the size, as Apple's does.
- (UIImage *)imageByPreparingThumbnailOfSize:(CGSize)z {
  CGSize s = self.size;
  if (s.width <= 0 || s.height <= 0 || z.width <= 0 || z.height <= 0) return nil;
  CGFloat k = MIN(z.width / s.width, z.height / s.height);
  CGSize to = CGSizeMake(MAX(1, round(s.width * k)), MAX(1, round(s.height * k)));
  UIImage *i = [self simRedraw:to with:^{ [self drawInRect:CGRectMake(0, 0, to.width, to.height)]; }];
  i->_renderingMode = _renderingMode;
  return i;
}
- (void)prepareThumbnailOfSize:(CGSize)z completionHandler:(void (^)(UIImage *))h { dispatch_async(dispatch_get_global_queue(0, 0), ^{ h([self imageByPreparingThumbnailOfSize:z]); }); }
+ (UIImage *)imageWithContentsOfFile:(NSString *)p { return [[self alloc] initWithContentsOfFile:p]; }
+ (UIImage *)imageWithData:(NSData *)d { return [[self alloc] initWithData:d]; }
+ (UIImage *)imageWithData:(NSData *)d scale:(CGFloat)s { return [[self alloc] initWithData:d scale:s]; }
+ (UIImage *)imageWithCGImage:(CGImageRef)i { return [[self alloc] initWithCGImage:i]; }
- (instancetype)initWithContentsOfFile:(NSString *)p {
  NSData *d = [NSData dataWithContentsOfFile:p];
  NSString *base = p.lastPathComponent.stringByDeletingPathExtension;
  return d ? [self initWithData:d scale:[base hasSuffix:@"@3x"] ? 3 : [base hasSuffix:@"@2x"] ? 2 : 1] : nil;
}
- (instancetype)initWithData:(NSData *)d { return [self initWithData:d scale:1]; }
- (instancetype)initWithData:(NSData *)d scale:(CGFloat)s {
  SrImageFile *f = d.length ? sr_image_file_open(d.bytes, d.length) : NULL;
  int32_t turn = f ? sr_image_file_orientation(f) : 1;
  BOOL opaque = f && !sr_image_file_has_alpha(f);
  SrImage *i = sr_image_create_encoded(d.bytes, d.length, s);
  if (!i && f) {  // GIFs, and files that are cut off
    SrImage *first = sr_image_file_copy_frame(f, 0, 0);
    if (first) { i = sr_image_copy_with_scale(first, s); sr_release(first); }
  }
  if (f) sr_release(f);
  if (!i) return nil;
  CGImageRef cg = (CGImageRef)(__bridge_retained void *)[[SIMCGImage alloc] initTaking:i];
  ((__bridge SIMCGImage *)(void *)cg)->_opaque = opaque;
  UIImageOrientation o = UIImageOrientationUp;
  for (int k = 0; k < 8; k++) if (kExif[k] == turn) o = k;
  self = [self initWithCGImage:cg scale:s orientation:o];
  CGImageRelease(cg);
  return self;
}
+ (UIImage *)imageWithCGImage:(CGImageRef)i scale:(CGFloat)s orientation:(UIImageOrientation)o { return [[self alloc] initWithCGImage:i scale:s orientation:o]; }
- (instancetype)initWithCGImage:(CGImageRef)i scale:(CGFloat)s orientation:(UIImageOrientation)o {
  if (!i) return nil;
  if (o == UIImageOrientationUp) { if ((self = [self initTaking:sr_image_copy_with_scale(SIMImage(i), s)])) [self simKeep:i as:o]; return self; }
  SrImage *upright = sr_image_copy_upright(SIMImage(i), kExif[o]), *scaled = sr_image_copy_with_scale(upright, s);
  sr_release(upright);
  if ((self = [self initTaking:scaled])) [self simKeep:i as:o];
  return self;
}
- (instancetype)initWithCGImage:(CGImageRef)i { return [self initWithCGImage:i scale:1 orientation:UIImageOrientationUp]; }
- (CGSize)size { SrSize s = sr_image_size(_i); return CGSizeMake(s.width, s.height); }
- (CGFloat)scale { return sr_image_scale(_i); }
// Lives until the autorelease pool drains, as apps often let go of the UIImage and keep using this.
extern id objc_retainAutorelease(id);
- (CGImageRef)CGImage { return (__bridge CGImageRef)objc_retainAutorelease((__bridge id)_cg); }
- (SrImage *)simUpright { return _i; }
- (UIColor *)simTint { return _tint; }
- (UIImage *)imageWithRenderingMode:(UIImageRenderingMode)m { UIImage *v = [self simVariant]; v->_renderingMode = m; return v; }
- (UIImage *)stretchableImageWithLeftCapWidth:(NSInteger)l topCapHeight:(NSInteger)t {
  CGSize s = self.size;
  return [self resizableImageWithCapInsets:UIEdgeInsetsMake(t, l, t > 0 ? MAX(0, s.height - t - 1) : 0, l > 0 ? MAX(0, s.width - l - 1) : 0) resizingMode:UIImageResizingModeStretch];
}
- (NSInteger)leftCapWidth { return (NSInteger)_capInsets.left; }
- (NSInteger)topCapHeight { return (NSInteger)_capInsets.top; }
- (UIImage *)resizableImageWithCapInsets:(UIEdgeInsets)i { return [self resizableImageWithCapInsets:i resizingMode:UIImageResizingModeTile]; }
- (UIImage *)resizableImageWithCapInsets:(UIEdgeInsets)i resizingMode:(UIImageResizingMode)m {
  UIImage *v = [self simVariant];
  v->_capInsets = i; v->_resizingMode = m; v->_simResizable = YES;
  return v;
}
- (UIImage *)imageWithTintColor:(UIColor *)c { return [self imageWithTintColor:c renderingMode:_renderingMode]; }
- (UIImage *)imageWithTintColor:(UIColor *)c renderingMode:(UIImageRenderingMode)m { UIImage *v = [self simVariant]; v->_tint = c; v->_renderingMode = m; return v; }
- (void)drawAtPoint:(CGPoint)p { CGSize s = self.size; [self drawInRect:CGRectMake(p.x, p.y, s.width, s.height)]; }
- (void)drawAtPoint:(CGPoint)p blendMode:(CGBlendMode)m alpha:(CGFloat)a { CGSize s = self.size; [self drawInRect:CGRectMake(p.x, p.y, s.width, s.height) blendMode:m alpha:a]; }
- (void)drawInRect:(CGRect)r { [self drawInRect:r blendMode:kCGBlendModeNormal alpha:1]; }
- (void)drawInRect:(CGRect)r blendMode:(CGBlendMode)m alpha:(CGFloat)a {
  CGContextRef ref = UIGraphicsGetCurrentContext();
  SrContext *c = SIMContext(ref);
  if (!c) return;
  BOOL state = m != kCGBlendModeNormal || a != 1;
  if (state) { CGContextSaveGState(ref); CGContextSetBlendMode(ref, m); CGContextSetAlpha(ref, a); }
  UIEdgeInsets i = _capInsets;
  // iOS draws a template in the color that shapes are filled with at that moment. A symbol that wasn't made a template stays black.
  if (_tint || _renderingMode == UIImageRenderingModeAlwaysTemplate) sr_context_draw_image_tinted(c, _i, SIMRect(r), _tint ? SIMColor(_tint.CGColor) : sr_context_fill_color(c));
  else if (UIEdgeInsetsEqualToEdgeInsets(i, UIEdgeInsetsZero) && !_simResizable) sr_context_draw_image(c, _i, SIMRect(r));
  else if (_resizingMode == UIImageResizingModeTile) sr_context_draw_image_nine_tiled(c, _i, i.top, i.left, i.bottom, i.right, SIMRect(r));
  else sr_context_draw_image_nine(c, _i, i.top, i.left, i.bottom, i.right, SIMRect(r));
  if (state) CGContextRestoreGState(ref);
}
@end

static void Append(void *user, const void *bytes, size_t n) { [(__bridge NSMutableData *)user appendBytes:bytes length:n]; }
static NSData *Encode(UIImage *i, double q) {
  NSMutableData *d = [NSMutableData new];
  return i && sr_image_encode(i.simUpright, q, Append, (__bridge void *)d) ? d : nil;
}
NSString *SIMPhotosFolder(void) {
  NSString *f = NSProcessInfo.processInfo.environment[@"SIM_PHOTOS"];
  if (f.length) return f;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    // Swift's Photos fills a new library with a few pictures. Without that module the library starts empty.
    void *photos = dlopen("lib_PhotosCore.so", RTLD_LAZY);
    void (*prepare)(void) = photos ? dlsym(photos, "simPreparePhotos") : NULL;
    if (prepare) prepare();
  });
  // The app's own home folder, as Swift's Foundation sees it. GNUstep's NSHomeDirectory looks up the user's instead.
  NSString *home = @(getenv("CFFIXED_USER_HOME") ?: getenv("HOME") ?: "");
  return [home.length ? home : NSHomeDirectory() stringByAppendingPathComponent:@"Photos"];
}
// Saving needs the user's permission. Swift's Photos asks and remembers, so that the app sees the answer there too.
static void Answered(void *context, _Bool allowed) {
  void (^then)(NSError *) = (__bridge_transfer id)context;
  NSError *e = allowed ? nil : [NSError errorWithDomain:@"ALAssetsLibraryErrorDomain" code:-3310 userInfo:@{NSLocalizedDescriptionKey : @"Data unavailable", NSLocalizedFailureReasonErrorKey : @"The user has denied the application access to their media."}];
  dispatch_async(dispatch_get_main_queue(), ^{ then(e); });
}
void SIMBeforeAddingPhotos(void (^then)(NSError *)) {
  static void (*ask)(void *, void (*)(void *, _Bool)); static dispatch_once_t once;
  dispatch_once(&once, ^{ void *photos = dlopen("libPhotos.so", RTLD_LAZY); if (photos) ask = dlsym(photos, "simAskToAddPhotos"); });
  void *context = (__bridge_retained void *)[then copy];
  if (ask) ask(context, Answered);
  else Answered(context, strcmp(getenv("SIM_PHOTOS_ACCESS") ?: "", "deny") != 0);
}
static void SavePhoto(UIImage *i, id target, SEL done, void *context);
void UIImageWriteToSavedPhotosAlbum(UIImage *i, id target, SEL done, void *context) {
  SIMBeforeAddingPhotos(^(NSError *refused) {
    if (!refused) SavePhoto(i, target, done, context);
    else if (target && done) ((void (*)(id, SEL, UIImage *, NSError *, void *))[target methodForSelector:done])(target, done, i, refused, context);
  });
}
static void SavePhoto(UIImage *i, id target, SEL done, void *context) {
  NSString *dir = SIMPhotosFolder();
  NSFileManager *fm = NSFileManager.defaultManager;
  NSError *error = nil;
  NSString *path = nil;
  for (int n = 1; !path || [fm fileExistsAtPath:path]; n++) path = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"IMG_%04d.PNG", n]];
  if ([fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&error]) [UIImagePNGRepresentation(i) writeToFile:path options:NSDataWritingAtomic error:&error];
  if (!target || !done) return;
  dispatch_async(dispatch_get_main_queue(), ^{ ((void (*)(id, SEL, UIImage *, NSError *, void *))[target methodForSelector:done])(target, done, i, error, context); });
}
NSData *UIImagePNGRepresentation(UIImage *i) { return Encode(i, -1); }
NSData *UIImageJPEGRepresentation(UIImage *i, CGFloat q) { return Encode(i, MAX(0, MIN(1, q))); }
NSData *UIImageHEICRepresentation(UIImage *i) {
  NSMutableData *d = [NSMutableData new];
  return i && sr_heif_encode(i.simUpright, false, 0.8, 1, Append, (__bridge void *)d) ? d : nil;
}

#pragma mark Drawing into images

@interface UIGraphicsImageRendererFormat ()
@property(nonatomic, readwrite) CGRect bounds;
@end
@implementation UIGraphicsRendererFormat
+ (instancetype)defaultFormat { return [self new]; }
+ (instancetype)preferredFormat { return [self new]; }
- (id)copyWithZone:(NSZone *)z { UIGraphicsRendererFormat *f = [self.class new]; f.bounds = _bounds; return f; }
@end
@implementation UIGraphicsRendererContext
- (CGContextRef)CGContext { return UIGraphicsGetCurrentContext(); }
- (void)fillRect:(CGRect)r { CGContextFillRect(self.CGContext, r); }
- (void)strokeRect:(CGRect)r { CGContextStrokeRect(self.CGContext, r); }
- (void)simBlend:(CGBlendMode)m draw:(void (NS_NOESCAPE ^)(CGContextRef))draw { CGContextRef c = self.CGContext; CGContextSaveGState(c); CGContextSetBlendMode(c, m); draw(c); CGContextRestoreGState(c); }
- (void)fillRect:(CGRect)r blendMode:(CGBlendMode)m { [self simBlend:m draw:^(CGContextRef c) { CGContextFillRect(c, r); }]; }
- (void)strokeRect:(CGRect)r blendMode:(CGBlendMode)m { [self simBlend:m draw:^(CGContextRef c) { CGContextStrokeRect(c, r); }]; }
- (void)clipToRect:(CGRect)r { CGContextClipToRect(self.CGContext, r); }
@end
@implementation UIGraphicsRenderer
- (instancetype)initWithBounds:(CGRect)b { if ((self = [super init])) { _format = [UIGraphicsRendererFormat new]; _format.bounds = b; } return self; }
- (BOOL)allowsImageOutput { return NO; }
@end
@implementation UIGraphicsImageRendererFormat
+ (instancetype)defaultFormat { return [super defaultFormat]; }
+ (instancetype)preferredFormat { return [super preferredFormat]; }
- (id)copyWithZone:(NSZone *)z { UIGraphicsImageRendererFormat *f = [super copyWithZone:z]; f.scale = _scale; f.opaque = _opaque; return f; }
- (instancetype)init { if ((self = [super init])) _scale = UIScreen.mainScreen.scale; return self; }
@end

@interface UIGraphicsImageRendererContext () { @public SIMCGContext *_c; CGSize _size; }
@end
SIMCGContext *SIMImageContext(size_t w, size_t h, double k, BOOL opaque);  // CGBitmap.m
@implementation UIGraphicsImageRendererContext
- (instancetype)initWithSize:(CGSize)s format:(UIGraphicsImageRendererFormat *)f {
  if ((self = [super init])) {
    CGFloat k = f.scale > 0 ? f.scale : UIScreen.mainScreen.scale;
    _size = s; self.format = f;
    _c = SIMImageContext(MAX(1, ceil(s.width * k)), MAX(1, ceil(s.height * k)), k, f.opaque);
    if (f.opaque) {
      sr_context_save(_c->_c);
      sr_context_set_fill_color(_c->_c, sr_rgba(0, 0, 0, 1));
      sr_context_fill_rect(_c->_c, sr_rect(0, 0, s.width, s.height));
      sr_context_restore(_c->_c);
    }
  }
  return self;
}
- (CGContextRef)CGContext { return _c.ref; }
- (UIImage *)currentImage {
  UIImage *i = [[UIImage alloc] initTaking:sr_context_copy_image(_c->_c)]; SIMCGImage *g = (__bridge SIMCGImage *)(void *)i.CGImage;
  if (g) { g->_drawn = YES; g->_opaque = [(UIGraphicsImageRendererFormat *)self.format opaque]; }
  return i;
}
@end

@implementation UIGraphicsImageRenderer { CGRect _bounds; }
- (BOOL)allowsImageOutput { return YES; }
- (instancetype)initWithSize:(CGSize)s { return [self initWithSize:s format:[UIGraphicsImageRendererFormat new]]; }
- (instancetype)initWithBounds:(CGRect)b { return [self initWithBounds:b format:[UIGraphicsImageRendererFormat new]]; }
- (instancetype)initWithSize:(CGSize)s format:(UIGraphicsImageRendererFormat *)f { return [self initWithBounds:(CGRect){CGPointZero, s} format:f]; }
- (instancetype)initWithBounds:(CGRect)b format:(UIGraphicsImageRendererFormat *)f { if ((self = [super initWithBounds:b])) { _bounds = b; self.format = f; } return self; }
- (BOOL)runDrawingActions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *))actions completionActions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *))after error:(NSError **)e {
  [self imageWithActions:^(UIGraphicsImageRendererContext *c) { actions(c); if (after) after(c); }];
  return YES;
}
- (UIImage *)imageWithActions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *))actions {
  UIGraphicsImageRendererFormat *_format = self.format;
  _format.bounds = _bounds;
  UIGraphicsImageRendererContext *c = [[UIGraphicsImageRendererContext alloc] initWithSize:_bounds.size format:_format];
  CGContextTranslateCTM(c.CGContext, -_bounds.origin.x, -_bounds.origin.y);
  UIGraphicsPushContext(c.CGContext);
  @try { actions(c); } @finally { UIGraphicsPopContext(); }
  return c.currentImage;
}
- (NSData *)JPEGDataWithCompressionQuality:(CGFloat)q actions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *))actions { return UIImageJPEGRepresentation([self imageWithActions:actions], q); }
- (NSData *)PNGDataWithActions:(void (NS_NOESCAPE ^)(UIGraphicsImageRendererContext *))actions { return UIImagePNGRepresentation([self imageWithActions:actions]); }
@end

#define gImageContexts SIMThreadStack(SIMStackImageContexts)
void UIGraphicsBeginImageContext(CGSize size) { UIGraphicsBeginImageContextWithOptions(size, NO, 1); }
void UIGraphicsBeginImageContextWithOptions(CGSize size, BOOL opaque, CGFloat scale) {
  UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new];
  f.opaque = opaque;
  if (scale > 0) f.scale = scale;
  UIGraphicsImageRendererContext *c = [[UIGraphicsImageRendererContext alloc] initWithSize:size format:f];
  [gImageContexts addObject:c];
  UIGraphicsPushContext(c.CGContext);
}
UIImage *UIGraphicsGetImageFromCurrentImageContext(void) { return [(UIGraphicsImageRendererContext *)gImageContexts.lastObject currentImage]; }
void UIGraphicsEndImageContext(void) { if (gImageContexts.count) { [gImageContexts removeLastObject]; UIGraphicsPopContext(); } }
void UIRectFill(CGRect r) { CGContextRef c = UIGraphicsGetCurrentContext(); if (c) CGContextFillRect(c, r); }

#pragma mark UIImageView

@interface UIImageView () <SIMFrameClient>
@end
@implementation UIImageView { SIMSymbolMotions *_motions; UIImage *_frame; NSTimeInterval _since; BOOL _running, _registered, _tinted, _onGlass; }
- (instancetype)initWithFrame:(CGRect)f { if ((self = [super initWithFrame:f])) self.userInteractionEnabled = NO; return self; }
- (instancetype)initWithImage:(UIImage *)i { return [self initWithImage:i highlightedImage:nil]; }
- (instancetype)initWithImage:(UIImage *)i highlightedImage:(UIImage *)h {
  CGSize s = i ? i.size : CGSizeZero;
  if ((self = [self initWithFrame:CGRectMake(0, 0, s.width, s.height)])) { _highlightedImage = h; self.image = i; }
  return self;
}
- (void)setImage:(UIImage *)i {
  BOOL resized = !CGSizeEqualToSize(i ? i.size : CGSizeZero, _image ? _image.size : CGSizeZero);
  _image = i;
  _frame = nil;
  if (i.images) [self startAnimating]; else if (!_animationImages) _running = NO;
  [self simShowImage];
  if (resized) [self invalidateIntrinsicContentSize];
}
- (void)setPreferredSymbolConfiguration:(UIImageSymbolConfiguration *)c { _preferredSymbolConfiguration = c; self.image = _image; [self invalidateIntrinsicContentSize]; }
// Settings made on the image itself win over the view's.
- (UIImage *)simConfigured:(UIImage *)i {
  UIImageSymbolConfiguration *mine = _preferredSymbolConfiguration;
  if (!mine || !i.symbolImage) return i;
  return [i imageByApplyingSymbolConfiguration:i.configuration ? [mine configurationByApplyingConfiguration:i.configuration] : mine];
}
- (void)setHighlightedImage:(UIImage *)i { _highlightedImage = i; [self simShowImage]; }
- (void)setHighlighted:(BOOL)h { _highlighted = h; [self simShowImage]; }
- (UIImageDynamicRange)imageDynamicRange { return self.image ? UIImageDynamicRangeStandard : UIImageDynamicRangeUnspecified; }
- (void)setContentMode:(UIViewContentMode)m { [super setContentMode:m]; [self simShowImage]; }
- (void)tintColorDidChange { [self simShowImage]; [self simPaintColors]; }
- (void)simPaintColors {
  // Only a tint of its own counts, not one from further out.
  SrBlendMode mode = SIMGlassBlend(self, self.simSetTint);
  if (mode == SR_BLEND_NORMAL && !_onGlass) return;
  _onGlass = mode != SR_BLEND_NORMAL;
  [self.layer simSet:SR_BLEND_MODE number:mode];
}
- (void)traitCollectionDidChange:(UITraitCollection *)old { [super traitCollectionDidChange:old]; [self simShowImage]; }
- (void)simShowImage {
  UITraitCollection *t = self.traitCollection;
  UIImage *i = [[self simConfigured:_running && _frame ? _frame : _highlighted && _highlightedImage ? _highlightedImage : _image] simImageForTraits:t];
  CALayer *l = self.layer;
  SrLayer *s = l.srLayer;
  UIImage *seen = i;
  if (i.flipsForRightToLeftLayoutDirection && self.simRTL) {
    static const UIImageOrientation other[] = {UIImageOrientationUpMirrored, UIImageOrientationDownMirrored, UIImageOrientationRightMirrored, UIImageOrientationLeftMirrored,
                                               UIImageOrientationUp, UIImageOrientationDown, UIImageOrientationRight, UIImageOrientationLeft};
    seen = [UIImage imageWithCGImage:i.CGImage scale:i.scale orientation:other[i.imageOrientation]];
  }
  if (i) l.contentsScale = i.scale;
  l.contents = seen.imageOrientation == UIImageOrientationUp ? (__bridge id)seen.CGImage : (id)[[SIMCGImage alloc] initTaking:sr_retain(seen.simUpright)];
  UIViewContentMode m = self.contentMode;  // SrGravity is the same list without Redraw
  sr_layer_set_number(s, SR_CONTENTS_GRAVITY, m < UIViewContentModeRedraw ? (int)m : m == UIViewContentModeRedraw ? 0 : (int)m - 1);
  BOOL template = i.renderingMode == UIImageRenderingModeAlwaysTemplate || (i.symbolImage && i.renderingMode == UIImageRenderingModeAutomatic);
  UIColor *tint = template ? (i.simTint ?: self.tintColor) : i.simTint;
  // White, times the tint: apps read and animate the tint of a picture as the layer's `contentsMultiplyColor`.
  if (tint) [l setValue:(id)[tint resolvedColorWithTraitCollection:t].CGColor forKey:@"contentsMultiplyColor"];
  else if (_tinted) [l setValue:nil forKey:@"contentsMultiplyColor"];
  _tinted = tint != nil;
  sr_layer_set_color(s, SR_CONTENTS_TINT, tint ? (SrColor){1, 1, 1, 1} : (SrColor){0, 0, 0, 0});
  double center[4] = {0, 0, 1, 1};
  UIEdgeInsets c = i.capInsets;
  CGSize z = i ? i.size : CGSizeZero;
  if (z.width > 0 && z.height > 0) {
    center[0] = c.left / z.width; center[1] = c.top / z.height;
    center[2] = MAX(0, 1 - (c.left + c.right) / z.width); center[3] = MAX(0, 1 - (c.top + c.bottom) / z.height);
  }
  sr_layer_set(s, SR_CONTENTS_CENTER, center, 4);
  sr_layer_set_number(s, SR_CONTENTS_TILED, i.simResizable && i.resizingMode == UIImageResizingModeTile);
  if (_motions) {
    _motions.image = i; _motions.tint = tint; _motions.mirrored = seen.imageOrientation == UIImageOrientationUpMirrored;
    if ([_motions drawIn:self]) l.contents = nil;
  }
}
- (CGSize)intrinsicContentSize {
  if (!_image) return CGSizeMake(UIViewNoIntrinsicMetric, UIViewNoIntrinsicMetric);
  CGSize s = [self simConfigured:_image].size;
  if (!_image.isSymbolImage && self.adjustsImageSizeForAccessibilityContentSizeCategory && SIMAccessibilitySizes()) {
    CGFloat k = [UIFontMetrics.defaultMetrics scaledValueForValue:100] / 100;
    s.width *= k; s.height *= k;
  }
  return s;
}
- (CGSize)sizeThatFits:(CGSize)s { return _image ? [self simConfigured:_image].size : s; }
- (NSString *)simAccessibilityRole { return @"image"; }

#pragma mark Moving pictures
- (NSArray<UIImage *> *)simFrames { return _highlighted && _highlightedAnimationImages.count ? _highlightedAnimationImages : _animationImages.count ? _animationImages : _image.images; }
- (BOOL)isAnimating { return _running; }
- (void)setAnimationImages:(NSArray *)a { _animationImages = [a copy]; [self stopAnimating]; }
- (void)startAnimating {
  if (!self.simFrames.count) return;
  _running = YES;
  _since = 0;
  [self simRegister];
}
- (void)stopAnimating { _running = NO; _frame = nil; [self simShowImage]; }
- (void)simRegister { if ((_running || _motions.moves) && !_registered && self.window) { _registered = YES; SIMAddFrameClient(self); } }
- (void)didMoveToWindow { [super didMoveToWindow]; [self simRegister]; }
- (BOOL)simNeverSettles { return _running || _motions.endless; }
- (BOOL)simFrameAtTime:(NSTimeInterval)now {
  if (_motions && self.window) {
    BOOL moves = [_motions runTo:now];
    if (_motions.empty) { _motions = nil; [self simShowImage]; } else [_motions drawIn:self];
    if (!_running) { _registered = moves; return moves; }
  }
  NSArray<UIImage *> *f = self.simFrames;
  if (!_running || !self.window || !f.count) { _registered = NO; return NO; }
  if (!_since) _since = now;
  NSTimeInterval all = _animationImages.count ? (_animationDuration > 0 ? _animationDuration : f.count / 30.0) : _image.duration, t = now - _since;
  if (_animationImages.count && _animationRepeatCount > 0 && t >= all * _animationRepeatCount) { _registered = NO; [self stopAnimating]; return NO; }
  UIImage *next = f[MIN(f.count - 1, (NSUInteger)(fmod(t, all) / all * f.count))];
  if (next != _frame) { _frame = next; [self simShowImage]; }
  return YES;
}

#pragma mark Symbol effects
- (void)layoutSubviews { [super layoutSubviews]; if (_motions) [_motions drawIn:self]; }
- (SIMSymbolMotions *)simMotions { return _motions ?: (_motions = [SIMSymbolMotions new]); }
- (void)simAddSymbolEffect:(NSInteger)kind numbers:(NSArray<NSNumber *> *)n animated:(BOOL)animated completion:(void (^)(BOOL))done {
  if (!_image.symbolImage) { if (done) done(NO); return; }
  [self.simMotions add:kind numbers:n animated:animated completion:done];
  if (_motions.empty) _motions = nil;
  [self simShowImage]; [self simRegister];
}
- (void)simRemoveSymbolEffect:(NSInteger)kind animated:(BOOL)animated completion:(void (^)(BOOL))done {
  if (![_motions remove:kind animated:animated completion:done]) { if (done) done(YES); }
  if (_motions.empty) _motions = nil;
  [self simShowImage]; [self simRegister];
}
- (void)simReplaceSymbolWith:(UIImage *)i style:(NSInteger)style magic:(BOOL)magic speed:(double)speed completion:(void (^)(BOOL))done {
  UIImage *old = _motions.image ?: [[self simConfigured:_image] simImageForTraits:self.traitCollection];
  if (!_image.symbolImage || !i.symbolImage || !self.window) { self.image = i; if (done) done(YES); return; }
  [self.simMotions replace:old style:style magic:magic speed:speed completion:done];
  self.image = i;
  [self simRegister];
}
- (void)dealloc {}  // its own, for apps that swap it
@end

@implementation UIGraphicsImageRendererFormat (UIImageRange)
+ (instancetype)formatForTraitCollection:(UITraitCollection *)t { UIGraphicsImageRendererFormat *f = [self defaultFormat]; if (t.displayScale > 0) f.scale = t.displayScale; return f; }
- (BOOL)supportsHighDynamicRange { return NO; }
- (UIGraphicsImageRendererFormatRange)preferredRange { return UIGraphicsImageRendererFormatRangeStandard; }
- (void)setPreferredRange:(UIGraphicsImageRendererFormatRange)r {}
@end
@implementation UIImage (UIImageRendererFormat)
- (UIGraphicsImageRendererFormat *)imageRendererFormat { UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat new]; f.scale = self.scale; return f; }
@end

@implementation UIGraphicsImageRendererFormat (UIImageOlderNames)
- (BOOL)prefersExtendedRange { return self.preferredRange == UIGraphicsImageRendererFormatRangeExtended; }
- (void)setPrefersExtendedRange:(BOOL)on { self.preferredRange = on ? UIGraphicsImageRendererFormatRangeExtended : UIGraphicsImageRendererFormatRangeStandard; }
@end
@implementation UIImage (UIImageForObjectiveC)
- (CIImage *)CIImage { return nil; }
@end
@implementation UIImage (UIImageCoding)
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithCoder:(NSCoder *)c {
  NSData *data = [c decodeObjectOfClass:[NSData class] forKey:@"SIMImageData"];
  return data ? [self initWithData:data scale:[c decodeDoubleForKey:@"SIMImageScale"] ?: 1] : nil;
}
- (void)encodeWithCoder:(NSCoder *)c {
  [c encodeObject:UIImagePNGRepresentation(self) forKey:@"SIMImageData"];
  [c encodeDouble:self.scale forKey:@"SIMImageScale"];
}
@end

#pragma mark Spoken names
/// What a button with only a symbol is called. Lower case as in Apple's trees of UIKit apps; SwiftUI has the same names with capitals (SpokenSymbols.swift).
/// Read from iOS 18.0 and 27.2 (page symbol-names of 24-pad-uikit), except "New Folder". A symbol without a name is called what the app calls it, "gearshape", on iOS 18.
NSString *SIMSpokenSymbol(UIImage *image) {
  static NSDictionary<NSString *, NSString *> *names, *newer;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    names = @{
      @"folder" : @"move", @"tray" : @"inbox", @"doc" : @"document", @"book" : @"bookmark", @"bell" : @"notifications", @"tag" : @"tag", @"heart" : @"love", @"star" : @"favorite",
      @"flag" : @"flag", @"pencil" : @"edit", @"trash" : @"trash", @"plus" : @"add", @"ellipsis" : @"More", @"magnifyingglass" : @"Search", @"xmark" : @"Close", @"checkmark" : @"selected",
      @"arrow.up" : @"Up", @"photo" : @"photo", @"gear" : @"settings", @"square.and.arrow.up" : @"Share", @"person.crop.circle" : @"account", @"folder.badge.plus" : @"new folder", @"chevron.right" : @"Forward", @"chevron.forward" : @"Forward",
      @"chevron.left" : @"Back", @"chevron.backward" : @"Back", @"minus" : @"remove", @"square.and.pencil" : @"compose", @"square.and.arrow.down" : @"download", @"arrow.down" : @"Down", @"arrow.left" : @"Left", @"arrow.right" : @"Right",
      @"arrow.clockwise" : @"refresh", @"chevron.up" : @"go up", @"chevron.down" : @"go down", @"house" : @"home", @"envelope" : @"get mail", @"phone" : @"Call", @"message" : @"message", @"bubble.left" : @"comment left",
      @"paperplane" : @"send", @"camera" : @"camera", @"video" : @"video", @"mic" : @"microphone", @"play" : @"play", @"pause" : @"pause", @"stop" : @"stop", @"backward" : @"go backward",
      @"forward" : @"go forward", @"speaker.wave.2" : @"volume high", @"music.note" : @"song", @"bookmark" : @"bookmark", @"doc.text" : @"plain text document", @"calendar" : @"calendar", @"clock" : @"clock", @"timer" : @"Timer",
      @"map" : @"show map", @"location" : @"location services", @"globe" : @"Globe", @"lock" : @"lock", @"lock.open" : @"unlock", @"key" : @"passwords", @"eye" : @"show", @"eye.slash" : @"hide",
      @"hand.thumbsup" : @"like", @"info.circle" : @"info", @"exclamationmark.triangle" : @"warning", @"line.3.horizontal" : @"drag", @"line.3.horizontal.decrease.circle" : @"filter", @"list.bullet" : @"List", @"square.grid.2x2" : @"Grid view", @"slider.horizontal.3" : @"edit",
      @"cart" : @"shopping cart", @"creditcard" : @"card", @"gift" : @"gift", @"wifi" : @"Wi-Fi", @"paperclip" : @"attachements",
    };
    newer = @{
      @"gearshape" : @"Gear shape", @"person" : @"Person silhouette", @"paperclip" : @"Attachments", @"stop" : @"Stop button square", @"arrow.counterclockwise" : @"Counterclockwise curved arrow", @"person.2" : @"Two people", @"questionmark.circle" : @"Question mark in a circle",
    };
  });
  NSString *n = image.simSymbolName;
  while (n.length) {
    NSString *known = (SIMSystemVersion() >= 26 ? newer[n] : nil) ?: names[n];
    if (known) return known;
    NSString *shorter = nil;
    for (NSString *shape in @[ @".fill", @".circle", @".square" ]) if ([n hasSuffix:shape]) { shorter = [n substringToIndex:n.length - shape.length]; break; }
    n = shorter;
  }
  return image.simSymbolName;
}
