#import <SIMFoundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <GLKit/GLKit.h>
#import <SIMHost.h>
static int failed, passed;
#define CHECK(x) do { if (x) passed++; else { failed++; printf("FAILED %s:%d %s\n", __FILE__, __LINE__, #x); } } while (0)

static void Bitmaps(void) {
  uint8_t px[4 * 4 * 4] = {0};
  CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
  CGContextRef c = CGBitmapContextCreate(px, 4, 4, 8, 16, rgb, kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
  CGContextSetRGBFillColor(c, 1, 0, 0, 1);
  CGContextFillRect(c, CGRectMake(0, 0, 2, 1));  // bottom left, straight into px, blue first in memory
  CHECK(px[3 * 16 + 2] == 255 && px[3 * 16] == 0 && px[3 * 16 + 3] == 255);
  CHECK(px[2] == 0 && px[3] == 0);
  CHECK(CGAffineTransformIsIdentity(CGContextGetCTM(c)));
  CGContextTranslateCTM(c, 1, 2);
  CHECK(CGAffineTransformEqualToTransform(CGContextGetCTM(c), CGAffineTransformMakeTranslation(1, 2)));
  CGImageRef i = CGBitmapContextCreateImage(c);
  CFDataRef d = CGDataProviderCopyData(CGImageGetDataProvider(i));
  const uint8_t *q = CFDataGetBytePtr(d);  // red first
  CHECK(CFDataGetLength(d) == 64 && q[48] == 255 && q[50] == 0 && q[51] == 255 && q[0] == 0);
  // Images keep their top at the top in a bitmap.
  uint8_t copy[64] = {0};
  CGContextRef c2 = CGBitmapContextCreate(copy, 4, 4, 8, 16, rgb, kCGImageAlphaPremultipliedLast);
  CGContextDrawImage(c2, CGRectMake(0, 0, 4, 4), i);
  CHECK(copy[48] == 255 && copy[0] == 0);
  UIImage *turned = [UIImage imageWithCGImage:i scale:2 orientation:UIImageOrientationRight];  // bottom left goes to top left
  CFDataRef t = CGDataProviderCopyData(CGImageGetDataProvider(turned.CGImage));
  CHECK(CFDataGetBytePtr(t)[3] == 255 && CFDataGetBytePtr(t)[48 + 3] == 0 && turned.size.width == 2);
  uint8_t gray[4] = {0};
  CGColorSpaceRef g = CGColorSpaceCreateDeviceGray();
  CGContextRef c3 = CGBitmapContextCreate(gray, 2, 2, 8, 2, g, kCGImageAlphaNone);
  CGContextSetRGBFillColor(c3, 1, 1, 1, 1);
  CGContextFillRect(c3, CGRectMake(0, 1, 2, 1));
  CHECK(gray[0] == 255 && gray[2] == 0);
  CGFloat at[] = {0, 1};
  CGGradientRef gr = CGGradientCreateWithColors(rgb, @[ (id)UIColor.blackColor.CGColor, (id)UIColor.whiteColor.CGColor ], at);
  CGContextDrawLinearGradient(c2, gr, CGPointMake(0, 0), CGPointMake(4, 0), 0);
  CHECK(copy[0] < copy[4] && copy[4] < copy[8] && copy[8] < copy[12]);
  CHECK(!CGBitmapContextCreate(NULL, 4, 4, 8, 16, rgb, kCGImageAlphaLast));  // as on iOS
  CGGradientRelease(gr); CGImageRelease(i); CGContextRelease(c); CGContextRelease(c2); CGContextRelease(c3);
  CFRelease(d); CFRelease(t); CGColorSpaceRelease(rgb); CGColorSpaceRelease(g);
}

static void Core(void) {
  CFStringRef s = CFStringCreateWithCString(NULL, "héllo", kCFStringEncodingUTF8);
  CHECK(CFStringGetLength(s) == 5 && CFEqual(s, CFSTR("héllo")) && CFGetTypeID(s) == CFStringGetTypeID());
  const void *k[] = {CFSTR("a")}, *v[] = {kCFBooleanTrue};
  CFDictionaryRef d = CFDictionaryCreate(NULL, k, v, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  CHECK(CFDictionaryGetValue(d, CFSTR("a")) == kCFBooleanTrue && [((__bridge NSDictionary *)d)[@"a"] boolValue]);
  CGFloat f = 2.5, out = 0;
  CFNumberRef n = CFNumberCreate(NULL, kCFNumberCGFloatType, &f);
  CHECK(CFNumberGetValue(n, kCFNumberCGFloatType, &out) && out == 2.5);
  CHECK(kCFNull == (__bridge CFNullRef)NSNull.null);
  CFRelease(s); CFRelease(d); CFRelease(n);
  int one;
  CFMutableSetRef set = CFSetCreateMutable(NULL, 0, NULL);
  CFSetAddValue(set, &one); CFSetAddValue(set, &one);
  CHECK(CFSetGetCount(set) == 1 && CFSetContainsValue(set, &one));
  CFSetRemoveAllValues(set);
  CHECK(!CFSetContainsValue(set, &one));
  CFRelease(set);
  NSMutableArray *order = [NSMutableArray new];
  CFRunLoopObserverRef o[2];
  for (int i = 0; i < 2; i++) {
    o[i] = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopBeforeWaiting, i, 10 - i, ^(CFRunLoopObserverRef x, CFRunLoopActivity a) { [order addObject:@(i)]; });
    CFRunLoopAddObserver(CFRunLoopGetMain(), o[i], kCFRunLoopCommonModes);
  }
  for (int i = 0; i < 2; i++) [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:NSDate.distantPast];
  CFRunLoopRemoveObserver(CFRunLoopGetMain(), o[1], kCFRunLoopCommonModes);
  [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:NSDate.distantPast];
  CHECK([order isEqual:(@[ @1, @0, @1 ])]);  // lower order first; the other ran once
  CFRelease(o[0]); CFRelease(o[1]);
}

@interface Painter : NSObject <GLKViewDelegate>
@end
@implementation Painter
- (void)glkView:(GLKView *)v drawInRect:(CGRect)r {
  glClearColor(0, 0, 1, 1);
  glClear(GL_COLOR_BUFFER_BIT);
  glEnable(GL_SCISSOR_TEST);  // the bottom half
  glScissor(0, 0, (GLsizei)v.drawableWidth, (GLsizei)v.drawableHeight / 2);
  glClearColor(1, 0, 0, 1);
  glClear(GL_COLOR_BUFFER_BIT);
  glDisable(GL_SCISSOR_TEST);
}
@end
static void OpenGL(void) {
  CHECK(![[EAGLContext alloc] initWithAPI:kEAGLRenderingAPIOpenGLES1]);
  EAGLContext *c = [[EAGLContext alloc] initWithAPI:kEAGLRenderingAPIOpenGLES2];
  CHECK(c);
  if (!c) return;
  Painter *p = [Painter new];
  for (int samples = 0; samples < 2; samples++) {
    GLKView *v = [[GLKView alloc] initWithFrame:CGRectMake(0, 0, 10, 20) context:c];
    v.delegate = p;
    v.drawableMultisample = samples;
    v.drawableDepthFormat = GLKViewDrawableDepthFormat24;
    [v display];
    CHECK(EAGLContext.currentContext == c && glGetError() == GL_NO_ERROR && v.drawableWidth == 10 * UIScreen.mainScreen.scale);
    CGImageRef i = (__bridge CGImageRef)v.layer.contents;
    CFDataRef d = CGDataProviderCopyData(CGImageGetDataProvider(i));
    const uint8_t *px = CFDataGetBytePtr(d);
    CFIndex n = CFDataGetLength(d);
    CHECK(px[0] == 0 && px[2] == 255 && px[n - 4] == 255 && px[n - 2] == 0);  // blue above red
    CHECK(v.snapshot.size.width == 10);
    CFRelease(d);
  }
  [EAGLContext setCurrentContext:nil];
  CHECK(!EAGLContext.currentContext);
}

@interface Counter : NSObject { @public int n; }
@end
@implementation Counter
- (void)hit { n++; }
@end
static void Hit(void *info) { [(__bridge Counter *)info hit]; }
static void RunLoop(void) {
  Counter *c = [Counter new];
  NSTimer *t = [NSTimer timerWithTimeInterval:0.01 target:c selector:@selector(hit) userInfo:nil repeats:YES];
  [NSRunLoop.mainRunLoop addTimer:t forMode:NSRunLoopCommonModes];
  Counter *once = [Counter new];
  [once performSelector:@selector(hit) withObject:nil afterDelay:0.01 inModes:@[ NSRunLoopCommonModes ]];
  [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
  [t invalidate];
  CHECK(c->n > 2 && once->n == 1);
  Counter *s = [Counter new];
  CFRunLoopSourceContext context = {.info = (__bridge void *)s, .perform = Hit};
  CFRunLoopSourceRef source = CFRunLoopSourceCreate(NULL, 0, &context);
  CFRunLoopAddSource(CFRunLoopGetMain(), source, kCFRunLoopCommonModes);
  [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
  CHECK(s->n == 0 && CFRunLoopContainsSource(CFRunLoopGetMain(), source, kCFRunLoopCommonModes));
  CFRunLoopSourceSignal(source);
  CFRunLoopSourceSignal(source);
  CFRunLoopWakeUp(CFRunLoopGetMain());
  [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
  CHECK(s->n == 1);
  CFRunLoopRemoveSource(CFRunLoopGetMain(), source, kCFRunLoopCommonModes);
  CFRelease(source);
}

static UIPinchGestureRecognizer *pinch;
static UIRotationGestureRecognizer *turn;
static UIPageControl *pages;
@interface TestApp : UIResponder <UIApplicationDelegate>
@property(nullable, nonatomic, strong) UIWindow *window;
@end
@implementation TestApp
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o {
  _window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  _window.rootViewController = [UIViewController new];
  UIView *v = _window.rootViewController.view;
  [v addGestureRecognizer:pinch = [UIPinchGestureRecognizer new]];
  [v addGestureRecognizer:turn = [UIRotationGestureRecognizer new]];
  pages = [[UIPageControl alloc] initWithFrame:CGRectMake(100, 500, 200, 26)];
  pages.numberOfPages = 4;
  [v addSubview:pages];
  [_window makeKeyAndVisible];
  return YES;
}
@end
static void Gestures(void) {
  SIMHostLaunch(@"TestApp");
  SIMHostAdvance(0.1);
  SIMHostTouch(UITouchPhaseBegan, 1, CGPointMake(150, 300));
  SIMHostTouch(UITouchPhaseBegan, 2, CGPointMake(250, 300));
  SIMHostAdvance(1 / 60.0);
  SIMHostTouch(UITouchPhaseMoved, 2, CGPointMake(260, 300)); SIMHostAdvance(1 / 60.0);  // begins: 110 apart
  CHECK(pinch.state == UIGestureRecognizerStateBegan && pinch.scale == 1);
  SIMHostTouch(UITouchPhaseMoved, 2, CGPointMake(370, 300)); SIMHostAdvance(1 / 60.0);
  CHECK(fabs(pinch.scale - 2) < 1e-6 && pinch.velocity > 0 && turn.rotation == 0);
  SIMHostTouch(UITouchPhaseEnded, 2, CGPointMake(370, 300));
  CHECK(pinch.scale == 1 || pinch.state == UIGestureRecognizerStateEnded);
  SIMHostTouch(UITouchPhaseEnded, 1, CGPointMake(150, 300));
  SIMHostAdvance(0.5);
  SIMHostTap(CGPointMake(290, 513)); SIMHostTap(CGPointMake(290, 513));
  CHECK(pages.currentPage == 2 && [pages.accessibilityValue isEqual:@"page 3 of 4"]);
  SIMHostTap(CGPointMake(110, 513));
  CHECK(pages.currentPage == 1);
  CHECK(CGRectEqualToRect(pages.accessibilityFrame, CGRectMake(100, 500, 200, 26)) && pages.accessibilityActivationPoint.x == 200);
}

@interface Added : NSObject
- (int)number;
- (int)other;
@end
@implementation Added
- (int)number { return 1; }
- (int)other { return 1; }
@end
@interface AddedChild : Added
@end
@implementation AddedChild
@end
@interface DialLayer : CALayer
@property(nonatomic) CGFloat turn;
@property(nonatomic) BOOL lit;
@property(nonatomic, copy) NSString *label;
@property(nonatomic, strong, setter=putCard:) NSObject *card;  // can not be copied, and the setter has a C
@property(nonatomic) CGRect face;
@end
@implementation DialLayer
@dynamic turn, lit, label, face, card;
+ (id)defaultValueForKey:(NSString *)k { return [k isEqual:@"turn"] ? @0.25 : [super defaultValueForKey:k]; }
+ (BOOL)needsDisplayForKey:(NSString *)k { return [k isEqual:@"turn"] || [super needsDisplayForKey:k]; }
@end
static void AttributeRuns(void) {
  NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithString:@"abcdefgh"];
  [s addAttribute:@"a" value:@1 range:NSMakeRange(2, 3)];
  [s addAttribute:@"b" value:@2 range:NSMakeRange(4, 2)];
  NSMutableString *seen = [NSMutableString new];
  [s enumerateAttributesInRange:NSMakeRange(1, 6) options:0 usingBlock:^(NSDictionary *d, NSRange r, BOOL *stop) { [seen appendFormat:@"%lu+%lu:%lu ", r.location, r.length, d.count]; }];
  CHECK([seen isEqual:@"1+1:0 2+2:1 4+1:2 5+1:1 6+1:0 "]);
  seen.string = @"";
  [s enumerateAttribute:@"a" inRange:NSMakeRange(0, 8) options:NSAttributedStringEnumerationReverse usingBlock:^(id v, NSRange r, BOOL *stop) { [seen appendFormat:@"%lu+%lu:%@ ", r.location, r.length, v ?: @"-"]; *stop = v != nil; }];
  CHECK([seen isEqual:@"5+3:- 2+3:1 "]);
  [s enumerateAttribute:@"a" inRange:NSMakeRange(0, 8) options:0 usingBlock:^(id v, NSRange r, BOOL *stop) { if (v) [s replaceCharactersInRange:r withString:@"X"]; }];
  CHECK([s.string isEqual:@"abXfgh"]);
}
static void WeakTables(void) {
  NSHashTable *t = [NSHashTable weakObjectsHashTable];
  CHECK(t.anyObject == nil);
  @autoreleasepool {
    NSObject *o = [NSObject new];
    [t addObject:o];
    NSObject *any = t.anyObject;  // kept, or libobjc2 holds on to it until the next returned object
    CHECK(any == o);
  }
  CHECK(t.anyObject == nil);
  NSMapTable *m = [NSMapTable weakToStrongObjectsMapTable];
  @autoreleasepool { [m setObject:@1 forKey:[NSObject new]]; }
  int found = 0;
  for (id key in m) found += key != nil;
  CHECK(found == 0);
}
static void DynamicLayerProperties(void) {
  DialLayer *l = [DialLayer layer];
  CHECK(l.turn == 0.25 && !l.lit && !l.label && CGRectIsEmpty(l.face) && !l.needsDisplay);
  l.lit = YES;
  CHECK(l.lit && !l.needsDisplay);
  l.turn = 0.5; l.label = @"dial"; l.face = CGRectMake(1, 2, 3, 4);
  CHECK(l.turn == 0.5 && l.needsDisplay && [l.label isEqual:@"dial"] && CGRectEqualToRect(l.face, CGRectMake(1, 2, 3, 4)));
  NSObject *card = [NSObject new];
  l.card = card;
  CHECK(l.card == card);
  CHECK([[l valueForKey:@"turn"] doubleValue] == 0.5 && ((DialLayer *)l.presentationLayer).turn == 0.5);
}
static void RuntimeMethods(void) {
  IMP two = imp_implementationWithBlock(^int(id self) { return 2; });
  class_replaceMethod(AddedChild.class, @selector(number), two, "i:@");  // written the wrong way round
  CHECK([AddedChild new].number == 2 && [Added new].number == 1);
  CHECK(class_addMethod(AddedChild.class, @selector(other), two, "v:@") && [AddedChild new].other == 2);
  CHECK(!class_addMethod(AddedChild.class, @selector(other), two, "v:@"));
}

int main(void) {
  @autoreleasepool { Bitmaps(); Core(); OpenGL(); RunLoop(); Gestures(); RuntimeMethods(); DynamicLayerProperties(); WeakTables(); AttributeRuns(); }
  printf("%d passed, %d failed\n", passed, failed);
  return failed != 0;
}
