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
@implementation UIScreen (UIScreenDetails)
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
static CGFloat gBrightness = 0.5;
- (UITraitCollection *)traitCollection { return [UITraitCollection simStyle:SIMSystemStyle() elevated:NO]; }
- (CGRect)applicationFrame {
  CGRect all = self.bounds, bar = UIApplication.sharedApplication.statusBarFrame; return CGRectMake(0, bar.size.height, all.size.width, all.size.height - bar.size.height);
}
- (CGRect)nativeBounds { CGSize s = self.bounds.size; return CGRectMake(0, 0, s.width * self.scale, s.height * self.scale); }
- (CGFloat)nativeScale { return self.scale; }
- (NSInteger)maximumFramesPerSecond { return 60; }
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
