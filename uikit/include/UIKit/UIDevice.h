#pragma once
#import <UIKit/UIWindow.h>
#import <UIKit/UITraitCollection.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, UIDeviceOrientation) {
  UIDeviceOrientationUnknown, UIDeviceOrientationPortrait, UIDeviceOrientationPortraitUpsideDown, UIDeviceOrientationLandscapeLeft,
  UIDeviceOrientationLandscapeRight, UIDeviceOrientationFaceUp, UIDeviceOrientationFaceDown,
};
typedef NS_ENUM(NSInteger, UIDeviceBatteryState) { UIDeviceBatteryStateUnknown, UIDeviceBatteryStateUnplugged, UIDeviceBatteryStateCharging, UIDeviceBatteryStateFull };
/// An iPhone that is held upright. As in Apple's simulator, it has no battery and no proximity sensor.
@interface UIDevice : NSObject
@property(class, nonatomic, readonly) UIDevice *currentDevice;
@property(nonatomic, readonly) NSString *name, *model, *localizedModel, *systemName, *systemVersion;
@property(nonatomic, readonly) UIUserInterfaceIdiom userInterfaceIdiom;
/// The click of a key. There is no sound.
- (void)playInputClick;
/// Made on first use and kept with the app's other settings.
@property(nullable, nonatomic, readonly) NSUUID *identifierForVendor;
@property(nonatomic, readonly) UIDeviceOrientation orientation;
@property(nonatomic, readonly, getter=isGeneratingDeviceOrientationNotifications) BOOL generatesDeviceOrientationNotifications;
- (void)beginGeneratingDeviceOrientationNotifications;
- (void)endGeneratingDeviceOrientationNotifications;
@property(nonatomic, getter=isBatteryMonitoringEnabled) BOOL batteryMonitoringEnabled;
@property(nonatomic, readonly) UIDeviceBatteryState batteryState;
@property(nonatomic, readonly) float batteryLevel;
@property(nonatomic, getter=isProximityMonitoringEnabled) BOOL proximityMonitoringEnabled;
@property(nonatomic, readonly) BOOL proximityState;
@property(nonatomic, readonly, getter=isMultitaskingSupported) BOOL multitaskingSupported;
@end
UIKIT_EXTERN NSNotificationName const UIDeviceOrientationDidChangeNotification, UIDeviceBatteryStateDidChangeNotification,
    UIDeviceBatteryLevelDidChangeNotification, UIDeviceProximityStateDidChangeNotification;

UIKIT_EXTERN NSNotificationName const UIScreenCapturedDidChangeNotification;
UIKIT_EXTERN NSNotificationName const UIScreenBrightnessDidChangeNotification;
/// Never sent: there is only the device's own screen.
UIKIT_EXTERN NSNotificationName const UIScreenDidConnectNotification, UIScreenDidDisconnectNotification, UIScreenModeDidChangeNotification;
@class CADisplayLink;
@interface UIScreen (UIScreenDetails) <UITraitEnvironment>
@property(class, nonatomic, readonly) NSArray<UIScreen *> *screens;
/// The screen that this one shows the picture of: none.
@property(nullable, nonatomic, readonly, strong) UIScreen *mirroredScreen;
- (nullable CADisplayLink *)displayLinkWithTarget:(id)target selector:(SEL)sel;
/// A picture of everything on the screen, every window with it.
- (UIView *)snapshotViewAfterScreenUpdates:(BOOL)afterUpdates;
@property(nonatomic, readonly) UITraitCollection *traitCollection;
/// The screen without the status bar. Old apps make their window with it.
@property(nonatomic, readonly) CGRect applicationFrame;
/// In pixels.
@property(nonatomic, readonly) CGRect nativeBounds;
@property(nonatomic, readonly) CGFloat nativeScale;
@property(nonatomic, readonly) NSInteger maximumFramesPerSecond;
/// 1: nothing is brighter than white.
@property(nonatomic, readonly) CGFloat currentEDRHeadroom, potentialEDRHeadroom;
@property(nonatomic) CGFloat brightness;
/// Nothing records or mirrors the screen in a way that apps are told about.
@property(nonatomic, readonly, getter=isCaptured) BOOL captured;
@end
NS_ASSUME_NONNULL_END
