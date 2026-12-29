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
static void RunLoop(void) {
  Counter *c = [Counter new];
  NSTimer *t = [NSTimer timerWithTimeInterval:0.01 target:c selector:@selector(hit) userInfo:nil repeats:YES];
  [NSRunLoop.mainRunLoop addTimer:t forMode:NSRunLoopCommonModes];
  Counter *once = [Counter new];
  [once performSelector:@selector(hit) withObject:nil afterDelay:0.01 inModes:@[ NSRunLoopCommonModes ]];
  [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
  [t invalidate];
  CHECK(c->n > 2 && once->n == 1);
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

int main(void) {
  @autoreleasepool { Bitmaps(); Core(); OpenGL(); RunLoop(); Gestures(); }
  printf("%d passed, %d failed\n", passed, failed);
  return failed != 0;
}
