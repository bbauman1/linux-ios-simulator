// Plays a scenario of a test app's flow.json without a screen and saves its screenshots and accessibility trees. It takes the
// same environment as the SwiftUI one: SIM_FLOW, SIM_SCENARIO, SIM_OUT, SIM_SCHEME (light or dark), SIM_DEVICE, SIM_LABEL.
#import <SIMHost.h>
#include <unistd.h>

static NSString *Setting(const char *n, NSString *fallback) { const char *v = getenv(n); return v ? @(v) : fallback; }
static CGPoint Center(NSDictionary *e) {
  NSArray *a = e[@"activationPoint"];
  if ([a isKindOfClass:[NSArray class]]) return CGPointMake([a[0] doubleValue], [a[1] doubleValue]);
  NSArray *f = e[@"frame"];
  return CGPointMake([f[0] doubleValue] + [f[2] doubleValue] / 2, [f[1] doubleValue] + [f[3] doubleValue] / 2);
}
// A label also matches a part of a joined one, such as "Copies: 1, Increment", when nothing has exactly this label.
static NSDictionary *PartLabeled(NSDictionary *e, NSString *want) {
  id label = e[@"label"];
  if (![e[@"role"] isEqual:@"staticText"] && [label isKindOfClass:NSString.class] && [[label componentsSeparatedByString:@", "] containsObject:want]) return e;
  for (NSDictionary *k in e[@"children"]) { NSDictionary *hit = PartLabeled(k, want); if (hit) return hit; }
  return nil;
}
// Swift's own timers and queues follow the real clock, so waiting takes real time here.
static void Wait(double seconds) {
  for (double t = 0; t < seconds; t += 1 / 60.0) { SIMHostAdvance(1 / 60.0); usleep(16667); }
}
// Starts the program again in place, as a person would after quitting it. It goes on after the steps that are done.
static void Relaunch(int step, int failures) {
  NSArray *args = NSProcessInfo.processInfo.arguments;
  char **argv = calloc(args.count + 1, sizeof(char *));
  for (NSUInteger i = 0; i < args.count; i++) argv[i] = strdup([args[i] UTF8String]);
  setenv("SIM_FLOW_STEP", [NSString stringWithFormat:@"%d", step].UTF8String, 1);
  setenv("SIM_FLOW_FAILURES", [NSString stringWithFormat:@"%d", failures].UTF8String, 1);
  SIMHostLeave();
  [NSUserDefaults.standardUserDefaults synchronize];
  fflush(NULL);
  execv("/proc/self/exe", argv);
  perror("relaunch");
  exit(1);
}
int SOPlayFlow(NSString *delegate) {
  BOOL dark = [Setting("SIM_SCHEME", @"light") isEqual:@"dark"];
  NSString *device = Setting("SIM_DEVICE", @"iphone17");
  BOOL isOld = [Setting("SIM_IOS", @"27") intValue] < 26;
  SIMHostSetDevice([device isEqual:@"ipadpro11"] ? (SIMDevice){834, 1210, 2, {isOld ? 24 : 32, 0, isOld ? 25 : 20, 0}}
                   : [device isEqual:@"iphone16"] ? SIMDeviceIPhone16 : SIMDeviceIPhone17);
  SIMHostSetDarkMode(dark);
  NSString *out = Setting("SIM_OUT", @"."), *label = Setting("SIM_LABEL", nil);
  [NSFileManager.defaultManager createDirectoryAtPath:out withIntermediateDirectories:YES attributes:nil error:NULL];
  NSDictionary *flow = [NSJSONSerialization JSONObjectWithData:[NSData dataWithContentsOfFile:Setting("SIM_FLOW", @"")] options:0 error:NULL];
  NSArray *steps = flow[@"scenarios"][[Setting("SIM_SCENARIO", @"0") intValue]][@"steps"];
  // SwiftUI draws a keyboard of its own, when asked.
  for (NSDictionary *step in steps) if (step[@"keys"]) setenv("SIM_KEYBOARD", "1", 0);
  SIMHostLaunch(delegate);
  SIMHostAdvance(1);
  Wait(0.1);
  int failures = [Setting("SIM_FLOW_FAILURES", @"0") intValue], first = [Setting("SIM_FLOW_STEP", @"0") intValue], number = 0;
  for (NSDictionary *step in steps) @autoreleasepool {
    if (number++ < first) continue;
    for (NSString *key in step) {
      id v = step[key];
      if ([key isEqual:@"tap"] || [key isEqual:@"tapLabel"] || [key isEqual:@"swipeLeft"] || [key isEqual:@"longPress"]) {
        NSDictionary *e = SIMHostFindElement(v) ?: [key isEqual:@"tapLabel"] ? PartLabeled(SIMHostAccessibilityTree(), v) : nil;
        if (!e) { printf("FAILED %s %s: not found\n", key.UTF8String, [v UTF8String]); failures++; continue; }
        CGPoint p = Center(e);
        if ([key isEqual:@"swipeLeft"]) SIMHostSwipe(CGPointMake([e[@"frame"][0] doubleValue] + [e[@"frame"][2] doubleValue] - 20, p.y), CGPointMake(10, p.y), 0.3);
        else if ([key isEqual:@"longPress"]) { SIMHostTouch(UITouchPhaseBegan, 0, p); Wait(1); SIMHostTouch(UITouchPhaseEnded, 0, p); SIMHostAdvance(1 / 60.0); }
        else SIMHostTap(p);
      } else if ([key isEqual:@"tapAt27"]) {
      } else if ([key isEqual:@"tapAt"]) {
        // With the look of iOS 27 the place may be another one, or none.
        if (step[@"tapAt27"] && [Setting("SIM_IOS", @"18") intValue] >= 27) v = step[@"tapAt27"];
        if ([v count] == 2) SIMHostTap(CGPointMake([v[0] doubleValue], [v[1] doubleValue]));
      } else if ([key isEqual:@"drag"]) {
        // A slow drag that rests before it lets go, so nothing coasts. The same as in swiftui/Sources/SimRenderHost/FlowRunner.swift.
        CGPoint a = CGPointMake([v[0] doubleValue], [v[1] doubleValue]), b = CGPointMake([v[2] doubleValue], [v[3] doubleValue]);
        SIMHostTouch(UITouchPhaseBegan, 0, a);
        for (int i = 1; i <= 30; i++) { SIMHostAdvance(0); SIMHostTouch(UITouchPhaseMoved, 0, CGPointMake(a.x + (b.x - a.x) * i / 30, a.y + (b.y - a.y) * i / 30)); }
        SIMHostAdvance(0.3);
        SIMHostTouch(UITouchPhaseMoved, 0, b);
        SIMHostTouch(UITouchPhaseEnded, 0, b);
        SIMHostAdvance(0);
      } else if ([key isEqual:@"swipe"]) {
        SIMHostSwipe(CGPointMake([v[0] doubleValue], [v[1] doubleValue]), CGPointMake([v[2] doubleValue], [v[3] doubleValue]), 0.25);
      } else if ([key isEqual:@"keys"]) {
        // As from the on-screen keyboard, which stays.
        id<UIKeyInput> input = [(id)UIApplication.sharedApplication valueForKey:@"simFirstResponder"];
        if (![input respondsToSelector:@selector(insertText:)]) { printf("FAILED keys: nothing takes text\n"); failures++; continue; }
        NSString *text = v;
        for (NSUInteger c = 0; c < text.length; c++) { [input insertText:[text substringWithRange:NSMakeRange(c, 1)]]; SIMHostAdvance(1 / 30.0); }
      } else if ([key isEqual:@"type"]) {
        SIMHostType(v);
      } else if ([key isEqual:@"wait"]) {
        Wait([v doubleValue]);
        continue;
      } else if ([key isEqual:@"shot"]) {
        NSString *base = [NSString stringWithFormat:@"%@/%@-%@", out, v, dark ? @"dark" : @"light"];
        if (!SIMHostWritePNG([base stringByAppendingString:@".png"])) { printf("FAILED shot %s\n", [v UTF8String]); failures++; }
        NSMutableDictionary *tree = [SIMHostAccessibilityTree() mutableCopy];
        if (label) tree[@"label"] = label;
        [[NSJSONSerialization dataWithJSONObject:tree options:NSJSONWritingPrettyPrinted error:NULL] writeToFile:[base stringByAppendingString:@".json"] atomically:YES];
        continue;
      } else if ([key isEqual:@"relaunch"]) {
        Relaunch(number, failures);
      } else { printf("skipped step %s\n", key.UTF8String); continue; }
      SIMHostAdvance(1);
      Wait(0.05);
    }
  }
  return failures ? 1 : 0;
}
