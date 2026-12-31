import Foundation

// The app's notifications as types of their own, since iOS 26.

/// A notification that carries nothing but the app.
public protocol _SIMAppMessage: NotificationCenter.MainActorMessage where Subject == UIApplication { init(); static var _note: Notification.Name { get } }
extension _SIMAppMessage {
    public static var name: Notification.Name { _note }
    @MainActor public static func makeMessage(_ notification: Notification) -> Self? { Self() }
    @MainActor public static func makeNotification(_ message: Self) -> Notification { Notification(name: _note, object: UIApplication.shared) }
}
extension UIApplication {
    public struct DidFinishLaunchingMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.didFinishLaunchingNotification }; public init() {} }
    public struct DidBecomeActiveMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.didBecomeActiveNotification }; public init() {} }
    public struct WillResignActiveMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.willResignActiveNotification }; public init() {} }
    public struct DidEnterBackgroundMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.didEnterBackgroundNotification }; public init() {} }
    public struct WillEnterForegroundMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.willEnterForegroundNotification }; public init() {} }
    public struct WillTerminateMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.willTerminateNotification }; public init() {} }
    public struct DidReceiveMemoryWarningMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.didReceiveMemoryWarningNotification }; public init() {} }
    public struct SignificantTimeChangeMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.significantTimeChangeNotification }; public init() {} }
    public struct UserDidTakeScreenshotMessage: _SIMAppMessage { public static var _note: Notification.Name { UIApplication.userDidTakeScreenshotNotification }; public init() {} }
}
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.DidBecomeActiveMessage> { public static var didBecomeActive: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.WillResignActiveMessage> { public static var willResignActive: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.DidEnterBackgroundMessage> { public static var didEnterBackground: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.WillEnterForegroundMessage> { public static var willEnterForeground: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.WillTerminateMessage> { public static var willTerminate: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<UIApplication.DidReceiveMemoryWarningMessage> { public static var didReceiveMemoryWarning: Self { .init() } }
