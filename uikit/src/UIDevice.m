#import "UIKitPrivate.h"
#import "SIMHostPrivate.h"

NSNotificationName const UIDeviceOrientationDidChangeNotification = @"UIDeviceOrientationDidChangeNotification",
    UIDeviceBatteryStateDidChangeNotification = @"UIDeviceBatteryStateDidChangeNotification",
    UIDeviceBatteryLevelDidChangeNotification = @"UIDeviceBatteryLevelDidChangeNotification",
    UIDeviceProximityStateDidChangeNotification = @"UIDeviceProximityStateDidChangeNotification";

@implementation UIDevice { NSInteger _asked; }
- (void)playInputClick {}
+ (UIDevice *)currentDevice {
  static UIDevice *d; static dispatch_once_t once;
  dispatch_once(&once, ^{ d = [UIDevice new]; });
  return d;
}
- (NSString *)name { return SIMOnPad() ? @"iPad" : @"iPhone"; }
- (NSString *)model { return SIMOnPad() ? @"iPad" : @"iPhone"; }
- (NSString *)localizedModel { return SIMOnPad() ? @"iPad" : @"iPhone"; }
- (NSString *)systemName { return @"iOS"; }
- (NSString *)systemVersion {
  const char *v = getenv("SIMULATOR_RUNTIME_VERSION");
  return v ? @(v) : SIMSystemVersion() >= 27 ? @"27.2" : [NSString stringWithFormat:@"%d.0", SIMSystemVersion()];
}
- (UIUserInterfaceIdiom)userInterfaceIdiom { return SIMOnPad() ? UIUserInterfaceIdiomPad : UIUserInterfaceIdiomPhone; }
- (NSUUID *)identifierForVendor {
  NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
  NSString *s = [d stringForKey:@"SIMIdentifierForVendor"];
  if (!s) [d setObject:s = NSUUID.UUID.UUIDString forKey:@"SIMIdentifierForVendor"];
  return [[NSUUID alloc] initWithUUIDString:s];
}
- (UIDeviceOrientation)orientation { return _asked > 0 ? SIMHeldSideways() ? UIDeviceOrientationLandscapeLeft : UIDeviceOrientationPortrait : UIDeviceOrientationUnknown; }
/// Older apps turn the screen with setValue(_:forKey: "orientation"). Since iOS 16 that does nothing but say so.
- (void)setOrientation:(NSInteger)o { NSLog(@"UIDevice.orientation can't be set since iOS 16. Use requestGeometryUpdate of the window scene to turn the screen."); }
- (BOOL)isGeneratingDeviceOrientationNotifications { return _asked > 0; }
- (void)beginGeneratingDeviceOrientationNotifications { _asked++; }
- (void)endGeneratingDeviceOrientationNotifications { if (_asked > 0) _asked--; }
- (UIDeviceBatteryState)batteryState { return UIDeviceBatteryStateUnknown; }
- (float)batteryLevel { return -1; }
- (void)setProximityMonitoringEnabled:(BOOL)on {}  // reads NO afterwards, as on a device without the sensor
- (BOOL)isProximityMonitoringEnabled { return NO; }
- (BOOL)proximityState { return NO; }
- (BOOL)isMultitaskingSupported { return YES; }
@end

NSNotificationName const UIScreenCapturedDidChangeNotification = @"UIScreenCapturedDidChangeNotification";
/// The camera's place at the top of the screen. Apps that draw around it ask the screen by the names that Apple's has for this.
@interface SIMScreenCutout : NSObject
@property(nonatomic) CGRect rect;
@end
@implementation SIMScreenCutout
@end
@implementation UIScreen (UIScreenDetails)
- (id)_exclusionArea {
  CGFloat top = SIMScreenSafeArea().top;
  if (top < 59) return nil;
  SIMScreenCutout *island = [SIMScreenCutout new];
  island.rect = CGRectMake((self.bounds.size.width - 125) / 2, top >= 62 ? 14 : 11, 125, 37);
  return island;
}
- (CGFloat)_displayCornerRadius {
  CGFloat top = SIMScreenSafeArea().top, width = MIN(self.bounds.size.width, self.bounds.size.height);
  if (UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad) return 18;
  return top >= 62 ? 62 : top >= 59 ? 55 : top < 44 ? 0 : width == 390 ? 47.33 : width == 428 ? 53.33 : 39;
}
- (UIView *)snapshotViewAfterScreenUpdates:(BOOL)after {
  UIView *all = [[UIView alloc] initWithFrame:self.bounds];
  for (UIWindow *w in UIApplication.sharedApplication.windows) {
    if (w.hidden) continue;
    UIView *v = [w snapshotViewAfterScreenUpdates:after];
    if (v) { v.frame = w.frame; [all addSubview:v]; }
  }
  return all;
}
NSNotificationName const UIScreenBrightnessDidChangeNotification = @"UIScreenBrightnessDidChangeNotification";
NSNotificationName const UIScreenDidConnectNotification = @"UIScreenDidConnectNotification", UIScreenDidDisconnectNotification = @"UIScreenDidDisconnectNotification",
  UIScreenModeDidChangeNotification = @"UIScreenModeDidChangeNotification";
static CGFloat gBrightness = 0.5;
- (UITraitCollection *)traitCollection { return [UITraitCollection simStyle:SIMSystemStyle() elevated:NO]; }
- (CGRect)applicationFrame {
  CGRect all = self.bounds, bar = UIApplication.sharedApplication.statusBarFrame; return CGRectMake(0, bar.size.height, all.size.width, all.size.height - bar.size.height);
}
- (CGRect)nativeBounds { CGSize s = self.bounds.size; return CGRectMake(0, 0, s.width * self.scale, s.height * self.scale); }
- (CGFloat)nativeScale { return self.scale; }
- (NSInteger)maximumFramesPerSecond { return 60; }
+ (NSArray<UIScreen *> *)screens { return @[ self.mainScreen ]; }
- (UIScreen *)mirroredScreen { return nil; }
- (CADisplayLink *)displayLinkWithTarget:(id)target selector:(SEL)sel { return [CADisplayLink displayLinkWithTarget:target selector:sel]; }
- (CGFloat)currentEDRHeadroom { return 1; }
- (CGFloat)potentialEDRHeadroom { return 1; }
- (BOOL)isCaptured { return NO; }
- (CGFloat)brightness { return gBrightness; }
- (void)setBrightness:(CGFloat)b {
  b = MIN(MAX(b, 0), 1);
  if (b == gBrightness) return;
  gBrightness = b;
  [NSNotificationCenter.defaultCenter postNotificationName:UIScreenBrightnessDidChangeNotification object:self];
}
@end
