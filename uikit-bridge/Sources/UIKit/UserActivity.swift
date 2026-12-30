import FoundationAdditions

/// What can go on with an activity from another device. Nothing sends activities here, so `application(_:continue:restorationHandler:)`
/// and `restoreUserActivityState(_:)` are only called by the app itself.
@MainActor public protocol UIUserActivityRestoring: AnyObject {
    func restoreUserActivityState(_ userActivity: NSUserActivity)
}

nonisolated(unsafe) private var restorationKey: UInt8 = 0
extension UISceneSession {
    /// What the app wants to go on with when the scene opens again. It lasts as long as the app runs.
    public var stateRestorationActivity: NSUserActivity? {
        get { objc_getAssociatedObject(self, &restorationKey) as? NSUserActivity }
        set { objc_setAssociatedObject(self, &restorationKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
}
extension UIScene.ConnectionOptions {
    /// Nothing hands work over to an app here.
    public var userActivities: Set<NSUserActivity> { [] }
}
