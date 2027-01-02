#import <SIMFoundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <GLKit/GLKit.h>
#import <SIMHost.h>
#import <AssertMacros.h>
#import <CFNetwork/CFNetwork.h>
#import <CommonCrypto/CommonCrypto.h>
#import <CommonCrypto/CommonHMac.h>
#import <Network/Network.h>
#import <Security/Security.h>
#import <SystemConfiguration/SystemConfiguration.h>
#import <libkern/OSByteOrder.h>
#import <netinet/in.h>
#import <sys/sysctl.h>
__Check_Compile_Time(sizeof(int) == 4);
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
  // As on iOS, the pixels stay as they are, and drawing turns them.
  CFDataRef t = CGDataProviderCopyData(CGImageGetDataProvider(turned.CGImage));
  CHECK(CFDataGetBytePtr(t)[48 + 3] == 255 && CFDataGetBytePtr(t)[3] == 0 && turned.size.width == 2 && turned.imageOrientation == UIImageOrientationRight);
  UIGraphicsBeginImageContextWithOptions(CGSizeMake(2, 2), NO, 2);
  [turned drawAtPoint:CGPointZero];
  CFDataRef drawn = CGDataProviderCopyData(CGImageGetDataProvider(UIGraphicsGetImageFromCurrentImageContext().CGImage));
  UIGraphicsEndImageContext();
  CHECK(CFDataGetBytePtr(drawn)[3] == 255 && CFDataGetBytePtr(drawn)[48 + 3] == 0);
  CFRelease(drawn);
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
  CGColorRef color = CGColorCreateSRGB(1, 0, 0, 1);
  CHECK(CFGetTypeID(i) == CGImageGetTypeID() && CFGetTypeID(color) == CGColorGetTypeID() && CFGetTypeID(rgb) == CGColorSpaceGetTypeID() && CFGetTypeID(c) == CGContextGetTypeID());
  CHECK(CFGetTypeID(d) == CFDataGetTypeID() && CGImageGetTypeID() != CGColorGetTypeID());
  CGColorRelease(color);
  CGGradientRelease(gr); CGImageRelease(i); CGContextRelease(c); CGContextRelease(c2); CGContextRelease(c3);
  CFRelease(d); CFRelease(t); CGColorSpaceRelease(rgb); CGColorSpaceRelease(g);
}

static void Core(void) {
  // Encodings that Foundation has no names for
  CHECK(CFStringConvertEncodingToNSStringEncoding(kCFStringEncodingGB_18030_2000) == 0x80000632 && CFStringConvertNSStringEncodingToEncoding(0x80000632) == kCFStringEncodingGB_18030_2000);
  CHECK([[[NSString alloc] initWithBytes:"\xc4\xe3" length:2 encoding:CFStringConvertEncodingToNSStringEncoding(kCFStringEncodingGB_18030_2000)] isEqual:@"你"]);
  CHECK([[[NSString alloc] initWithBytes:"\x82" length:1 encoding:CFStringConvertEncodingToNSStringEncoding(kCFStringEncodingDOSLatinUS)] isEqual:@"é"]);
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
  // Keys are kept, not copied, so any object will do. Without callbacks they are bare pointers.
  NSObject *key = [NSObject new];
  CFMutableDictionaryRef m = CFDictionaryCreateMutable(NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  CFDictionarySetValue(m, (__bridge void *)key, kCFBooleanTrue);
  CFDictionarySetValue(m, CFSTR("b"), kCFBooleanFalse);
  CHECK(CFDictionaryGetValue(m, (__bridge void *)key) == kCFBooleanTrue && CFDictionaryGetCount(m) == 2 && [((__bridge NSDictionary *)m).allKeys containsObject:key]);
  CHECK(CFGetRetainCount((__bridge void *)key) > 1 && [((__bridge NSDictionary *)m)[@"b"] isEqual:@NO]);
  CFDictionaryRemoveValue(m, (__bridge void *)key);
  CHECK(CFDictionaryGetCount(m) == 1 && !CFDictionaryContainsKey(m, (__bridge void *)key));
  CFRelease(m);
  int bare[2];
  m = CFDictionaryCreateMutable(NULL, 0, NULL, NULL);
  CFDictionarySetValue(m, &bare[0], &bare[1]);
  CHECK(CFDictionaryGetValue(m, &bare[0]) == &bare[1] && !CFDictionaryGetValue(m, &bare[1]));
  CFRelease(m);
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

static int arrivals, resolutions; static char arrived[8]; static NSThread *arrivedOn;
static void Arrived(CFSocketRef s, CFSocketCallBackType type, CFDataRef address, const void *data, void *info) {
  char b[8];
  ssize_t n = read(CFSocketGetNative(s), b, 1);  // a byte at a time, so the callback has to come back
  if (n == 1 && arrivals < 7) arrived[arrivals++] = b[0];
  arrivedOn = NSThread.currentThread;
}
static void Resolved(CFHostRef h, CFHostInfoType type, const CFStreamError *e, void *info) {
  Boolean done = false;
  NSArray *a = (__bridge NSArray *)CFHostGetAddressing(h, &done);
  resolutions += done && !e->error && a.count > 0 && ((const struct sockaddr *)[a[0] bytes])->sa_family == AF_INET;
}
static void HTTPMessages(void) {
  NSURL *page = [NSURL URLWithString:@"http://host:80/a%20b/c/?q=1%262#end"];
  CHECK([CFBridgingRelease(CFURLCopyPath((CFURLRef)page)) isEqual:@"/a%20b/c/"] && [CFBridgingRelease(CFURLCopyQueryString((CFURLRef)page, NULL)) isEqual:@"q=1%262"] &&
      [CFBridgingRelease(CFURLCopyQueryString((CFURLRef)page, CFSTR(""))) isEqual:@"q=1&2"]);  // as written
  NSURL *bare = [NSURL URLWithString:@"http://host"], *relative = [NSURL URLWithString:@"x/y:z"];
  CHECK(!CFURLCopyPath((CFURLRef)bare) && !CFURLCopyQueryString((CFURLRef)bare, NULL) && [CFBridgingRelease(CFURLCopyPath((CFURLRef)relative)) isEqual:@"x/y:z"]);
  __block int fired = 0;
  CFRunLoopTimerRef timer = CFRunLoopTimerCreateWithHandler(NULL, CFAbsoluteTimeGetCurrent() + 0.01, 0.01, 0, 0, ^(CFRunLoopTimerRef t) { if (++fired == 2) CFRunLoopTimerInvalidate(t); });
  CFRunLoopAddTimer(CFRunLoopGetCurrent(), timer, kCFRunLoopCommonModes); CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.15, false);
  CHECK(fired == 2 && !CFRunLoopTimerIsValid(timer)); CFRelease(timer);
  CFHTTPMessageRef m = CFHTTPMessageCreateEmpty(NULL, true);
  const char *text = "GET /a?b=1 HTTP/1.1\r\nHost: me:80\r\nAccept: x\r\naccept: y\r\n\r\nhi";
  CHECK(CFHTTPMessageAppendBytes(m, (const UInt8 *)text, 30) && !CFHTTPMessageIsHeaderComplete(m) && !CFHTTPMessageCopyRequestMethod(m));
  CHECK(CFHTTPMessageAppendBytes(m, (const UInt8 *)text + 30, strlen(text) - 30) && CFHTTPMessageIsHeaderComplete(m));
  NSString *method = CFBridgingRelease(CFHTTPMessageCopyRequestMethod(m)); NSURL *url = CFBridgingRelease(CFHTTPMessageCopyRequestURL(m));
  NSDictionary *fields = CFBridgingRelease(CFHTTPMessageCopyAllHeaderFields(m)); NSData *body = CFBridgingRelease(CFHTTPMessageCopyBody(m));
  CHECK([method isEqual:@"GET"] && [url.absoluteString isEqual:@"http://me:80/a?b=1"] && [fields[@"Accept"] isEqual:@"x, y"] && body.length == 2);
  CFRelease(m);
  m = CFHTTPMessageCreateResponse(NULL, 404, NULL, kCFHTTPVersion1_1);
  CFHTTPMessageSetHeaderFieldValue(m, CFSTR("Connection"), CFSTR("Close"));
  NSString *out = [[NSString alloc] initWithData:CFBridgingRelease(CFHTTPMessageCopySerializedMessage(m)) encoding:NSUTF8StringEncoding];
  CHECK([out isEqual:@"HTTP/1.1 404 Not Found\r\nConnection: Close\r\n\r\n"]);
  CFRelease(m);
  m = CFHTTPMessageCreateEmpty(NULL, true); CHECK(!CFHTTPMessageAppendBytes(m, (const UInt8 *)"nonsense\r\n\r\n", 12)); CFRelease(m);
  NSString *charset = @"UTF-8"; CHECK(CFStringConvertIANACharSetNameToEncoding((CFStringRef)charset) == kCFStringEncodingUTF8);
  struct sockaddr_in6 six = {.sin6_family = AF_INET6}; const struct sockaddr *any = (const struct sockaddr *)&six; CHECK(any->sa_len == sizeof six);
  struct stat info; stat("/", &info); CHECK(info.st_mtimespec.tv_sec > 0);
}
static void Network(void) {
  __block bool closed = false, other = false;
  NSThread *t = [[NSThread alloc] initWithBlock:^{  // away from the main run loop, where libdispatch works too
    int fd[2];
    socketpair(AF_UNIX, SOCK_STREAM, 0, fd);
    int peer = fd[1];
    CFSocketRef s = CFSocketCreateWithNative(NULL, fd[0], kCFSocketReadCallBack, Arrived, NULL);
    CFRunLoopSourceRef source = CFSocketCreateRunLoopSource(NULL, s, 0);
    CFRunLoopAddSource(CFRunLoopGetCurrent(), source, kCFRunLoopDefaultMode);
    CFHostRef h = CFHostCreateWithName(NULL, CFSTR("127.0.0.1"));
    CFHostSetClient(h, Resolved, NULL);
    CFHostScheduleWithRunLoop(h, CFRunLoopGetCurrent(), kCFRunLoopDefaultMode);
    CFHostStartInfoResolution(h, kCFHostAddresses, NULL);
    NSTimer *keeps = [NSTimer scheduledTimerWithTimeInterval:60 target:[Counter new] selector:@selector(hit) userInfo:nil repeats:YES];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_MSEC), dispatch_get_global_queue(0, 0), ^{ write(peer, "abc", 3); });
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:3];
    while ((arrivals < 3 || !resolutions) && end.timeIntervalSinceNow > 0) [NSRunLoop.currentRunLoop runMode:NSDefaultRunLoopMode beforeDate:end];
    [keeps invalidate];
    other = arrivedOn == NSThread.currentThread;
    CFSocketInvalidate(s);
    char b;
    closed = !CFSocketIsValid(s) && read(fd[1], &b, 1) == 0;  // the other end sees the close
    close(fd[1]);
    CFRelease(source); CFRelease(s); CFRelease(h);
  }];
  NSDate *start = NSDate.date;
  [t start];
  while (!t.isFinished) usleep(1000);
  CHECK(arrivals == 3 && !strcmp(arrived, "abc") && other && closed && resolutions == 1);
  CHECK(-start.timeIntervalSinceNow < 1);  // the callbacks woke the run loop
  SCNetworkReachabilityFlags flags;
  SCNetworkReachabilityRef r = SCNetworkReachabilityCreateWithName(NULL, "example.com");
  CHECK(SCNetworkReachabilityGetFlags(r, &flags));
  setenv("SIM_NETWORK", "none", 1); CHECK(SCNetworkReachabilityGetFlags(r, &flags) && flags == 0);
  setenv("SIM_NETWORK", "wifi", 1); CHECK(SCNetworkReachabilityGetFlags(r, &flags) && flags == kSCNetworkReachabilityFlagsReachable);
  setenv("SIM_NETWORK", "cellular", 1); CHECK(SCNetworkReachabilityGetFlags(r, &flags) && (flags & kSCNetworkReachabilityFlagsIsWWAN));
  unsetenv("SIM_NETWORK");
  CFRelease(r);
}
static void Timers(void) {
  __block int fired = 0;
  NSTimer *t = [NSTimer timerWithTimeInterval:0.01 repeats:NO block:^(NSTimer *x) { fired++; }];
  CFRunLoopAddTimer(CFRunLoopGetCurrent(), (__bridge CFRunLoopTimerRef)t, kCFRunLoopCommonModes);
  [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
  CHECK(fired == 1);
}
static void Crypto(void) {
  uint8_t d[CC_SHA1_DIGEST_LENGTH], a[32] = {0}, b[32] = {0}, key[32] = {1}, out[32], back[32];
  CC_SHA1("abc", 3, d);
  CHECK(d[0] == 0xa9 && d[1] == 0x99 && d[19] == 0x9d);
  size_t n = 0;
  CHECK(CCCrypt(kCCEncrypt, kCCAlgorithmAES, 0, key, 32, b, a, 32, out, 32, &n) == kCCSuccess && n == 32 && memcmp(out, a, 32));
  CHECK(CCCrypt(kCCDecrypt, kCCAlgorithmAES, 0, key, 32, b, out, 32, back, 32, &n) == kCCSuccess && !memcmp(back, a, 32));
  CHECK(SecRandomCopyBytes(kSecRandomDefault, 32, b) == errSecSuccess && memcmp(a, b, 32));
  const uint8_t der[] = {0x30, 0x00}; SecTrustRef trust = NULL; SecTrustResultType how = kSecTrustResultProceed;
  SecCertificateRef c = SecCertificateCreateWithData(NULL, (__bridge CFDataRef)[NSData dataWithBytes:der length:2]);
  CHECK(c && !SecCertificateCreateWithData(NULL, (__bridge CFDataRef)[@"no" dataUsingEncoding:NSUTF8StringEncoding]));
  CHECK(SecTrustCreateWithCertificates((__bridge CFArrayRef)@[(__bridge id)c], NULL, &trust) == errSecSuccess && SecTrustGetCertificateCount(trust) == 1);
  CHECK([(__bridge_transfer NSData *)SecCertificateCopyData(SecTrustGetCertificateAtIndex(trust, 0)) length] == 2 && !SecTrustGetCertificateAtIndex(trust, 1));
  CHECK(SecTrustEvaluate(trust, &how) == errSecSuccess && how == kSecTrustResultRecoverableTrustFailure);  // nothing was verified
  CHECK(OSSwapHostToBigInt16(0x1234) == 0x3412 && OSSwapInt32(0x11223344) == 0x44332211 && OSSwapHostToLittleInt32(5) == 5);
  char model[4]; size_t size = 0;
  CHECK(sysctlbyname("hw.machine", NULL, &size, NULL, 0) == 0 && size > 4);
  size = 4;
  CHECK(sysctlbyname("hw.machine", model, &size, NULL, 0) == -1 && sysctlbyname("no.such", NULL, &size, NULL, 0) == -1);
  char path[1024]; int opened = open("/etc/hostname", O_RDONLY);
  CHECK(fcntl(opened, F_GETPATH, path) == 0 && !strcmp(path, "/etc/hostname") && fcntl(opened, F_GETFD) >= 0); close(opened);
  NSDictionary<NSObject *, NSString *> *plain = @{@1 : @"one"};  // the key type isn't NSCopying
  __block NSString *seen;
  [plain enumerateKeysAndObjectsUsingBlock:^(NSObject *k, NSString *v, BOOL *stop) { seen = v; }];
  CHECK([seen isEqual:@"one"]);
}

static NSString *FileName(NSString *url, NSString *type, NSString *disposition) {
  NSMutableDictionary *h = [NSMutableDictionary dictionaryWithObject:type forKey:@"Content-Type"];
  if (disposition) [h setObject:disposition forKey:@"Content-Disposition"];
  return [[[NSHTTPURLResponse alloc] initWithURL:[NSURL URLWithString:url] statusCode:200 HTTPVersion:@"HTTP/1.1" headerFields:h] suggestedFilename];
}
static void FileNames(void) {
  CHECK([FileName(@"https://a.example/x/seeds.zip?v=1.2", @"application/zip", nil) isEqual:@"seeds.zip"]);
  CHECK([FileName(@"https://a.example/get", @"application/zip", @"attachment; filename=\"my list.tar.gz\"; size=3") isEqual:@"my list.tar.gz"]);
  CHECK([FileName(@"https://a.example/get", @"text/plain", @"attachment; filename=../list.md") isEqual:@"list.md"]);
  CHECK([FileName(@"https://a.example/page", @"text/html; charset=utf-8", nil) isEqual:@"page.html"]);
}
/// The two sides that web servers in apps open, also on a machine without IPv6.
static void WebServerSockets(void) {
  struct sockaddr_in four = {.sin_family = AF_INET, .sin_addr.s_addr = htonl(INADDR_LOOPBACK)};
  const int a = socket(PF_INET, SOCK_STREAM, IPPROTO_TCP);
  socklen_t n = sizeof(four);
  CHECK(a > 0 && bind(a, (struct sockaddr *)&four, n) == 0 && listen(a, 4) == 0 && getsockname(a, (struct sockaddr *)&four, &n) == 0 && four.sin_port);
  struct sockaddr_in6 six = {.sin6_family = AF_INET6, .sin6_port = four.sin_port, .sin6_addr = in6addr_loopback};
  const int b = socket(PF_INET6, SOCK_STREAM, IPPROTO_TCP);
  CHECK(b > 0 && bind(b, (const void *)&six, sizeof(six)) == 0 && listen(b, 4) == 0);
  close(a); close(b);
}
static CFComparisonResult ByLength(const void *a, const void *b, void *context) { return CFStringGetLength(a) < CFStringGetLength(b) ? kCFCompareLessThan : kCFCompareGreaterThan; }
static void Count(const void *value, void *sum) { *(CFIndex *)sum += CFStringGetLength(value); }
/// What text libraries in C use, as Google's diff-match-patch does.
static void Texts(void) {
  CFMutableStringRef s = CFStringCreateMutable(NULL, 0);
  CFStringAppend(s, CFSTR("one two two")); CFStringAppendCharacters(s, (const UniChar[]){'!', 0x20AC}, 2); CFStringAppendFormat(s, NULL, CFSTR(" %d"), 7);
  CHECK(CFEqual(s, CFSTR("one two two!\u20AC 7")));
  CFRange found = {0, 0};
  CHECK(CFStringFindWithOptions(s, CFSTR("two"), CFRangeMake(0, CFStringGetLength(s)), kCFCompareBackwards, &found) && found.location == 8 && found.length == 3);
  CHECK(!CFStringFindWithOptions(s, CFSTR("two"), CFRangeMake(0, 6), 0, &found));
  CHECK(CFStringFindAndReplace(s, CFSTR("two"), CFSTR("2"), CFRangeMake(0, CFStringGetLength(s)), 0) == 2 && CFStringHasPrefix(s, CFSTR("one 2 2!")));
  CFStringDelete(s, CFRangeMake(0, 4)); CFStringInsert(s, 1, CFSTR(" ")); CFStringReplace(s, CFRangeMake(0, 1), CFSTR("  "));
  CFStringTrimWhitespace(s); CHECK(CFEqual(s, CFSTR("2!\u20AC 7")));
  // Longer than the buffer, read forwards and back
  CFStringRef line = CFSTR("0123456789012345678901234567890123456789012345678901234567890123456789abc"); CFStringInlineBuffer b; BOOL same = YES;
  CFStringInitInlineBuffer(line, &b, CFRangeMake(3, 70));
  for (int i = 0; i < 70; i++) same &= CFStringGetCharacterFromInlineBuffer(&b, i) == CFStringGetCharacterAtIndex(line, i + 3);
  for (int i = 69; i >= 0; i--) same &= CFStringGetCharacterFromInlineBuffer(&b, i) == CFStringGetCharacterAtIndex(line, i + 3);
  CHECK(same && CFStringGetCharacterFromInlineBuffer(&b, 70) == 0);
  CFCharacterSetRef digits = CFCharacterSetGetPredefined(kCFCharacterSetDecimalDigit);
  CHECK(CFCharacterSetIsCharacterMember(digits, '5') && !CFCharacterSetIsCharacterMember(digits, 'x'));
  CFArrayRef parts = CFStringCreateArrayBySeparatingStrings(NULL, CFSTR("ccc,a,bb"), CFSTR(","));
  CFMutableArrayRef list = CFArrayCreateMutableCopy(NULL, 0, parts);
  CFArraySortValues(list, CFRangeMake(0, 3), ByLength, NULL);
  CFStringRef joined = CFStringCreateByCombiningStrings(NULL, list, CFSTR("-"));
  CHECK(CFEqual(joined, CFSTR("a-bb-ccc")));
  CFIndex sum = 0; CFArrayApplyFunction(list, CFRangeMake(0, 3), Count, &sum); CHECK(sum == 6);
  CHECK(CFArrayGetFirstIndexOfValue(list, CFRangeMake(0, 3), CFSTR("bb")) == 1 && CFArrayGetFirstIndexOfValue(list, CFRangeMake(0, 1), CFSTR("bb")) == kCFNotFound);
}
static void NetworkPaths(void) {
  setenv("SIM_NETWORK", "cellular", 1);
  nw_path_monitor_t monitor = nw_path_monitor_create();
  __block int told = 0, ended = 0;
  nw_path_monitor_set_queue(monitor, dispatch_queue_create("paths", NULL));
  nw_path_monitor_set_update_handler(monitor, ^(nw_path_t path) {
    told += nw_path_get_status(path) == nw_path_status_satisfied && nw_path_uses_interface_type(path, nw_interface_type_cellular) && nw_path_is_expensive(path) && !nw_path_uses_interface_type(path, nw_interface_type_wifi);
  });
  nw_path_monitor_set_cancel_handler(monitor, ^{ ended++; });
  nw_path_monitor_start(monitor); usleep(300000); nw_path_monitor_cancel(monitor); nw_path_monitor_cancel(monitor); usleep(100000);
  CHECK(told == 1 && ended == 1);
  unsetenv("SIM_NETWORK");
}
int main(void) {
  @autoreleasepool { Bitmaps(); Core(); OpenGL(); RunLoop(); Gestures(); RuntimeMethods(); DynamicLayerProperties(); WeakTables(); AttributeRuns(); HTTPMessages(); Network(); FileNames();
  WebServerSockets(); Timers(); Crypto(); Texts(); NetworkPaths(); }
  printf("%d passed, %d failed\n", passed, failed);
  return failed != 0;
}
