import FoundationAdditions

/// What can go on with an activity from another device. Nothing sends activities here, so `application(_:continue:restorationHandler:)`
/// and `restoreUserActivityState(_:)` are only called by the app itself.
@MainActor public protocol UIUserActivityRestoring: AnyObject {
    func restoreUserActivityState(_ userActivity: NSUserActivity)
}
