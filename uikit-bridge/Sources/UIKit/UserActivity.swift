import FoundationAdditions

/// What can go on with an activity. The only ones that arrive here are links to web pages, from `tapsim open_url`.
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
@_silgen_name("SIMIgnoreLink") func SIMIgnoreLink()
@_silgen_name("SIMLinkWasIgnored") private func linkWasIgnored() -> Bool
@_silgen_name("SIMAppIsSwiftUI") private func appIsSwiftUI() -> Bool
@_silgen_name("SIMAddLinkTaker") private func addLinkTaker(_ taker: @convention(c) (UnsafePointer<CChar>, Bool) -> Bool)
/// Links to web pages reach the delegates as an activity, whose type only exists in Swift.
let _takesWebLinks: Void = addLinkTaker { text, web in
    guard web, let url = URL(string: String(cString: text)) else { return false }
    return MainActor.assumeIsolated {
        let activity = NSUserActivity(activityType: NSUserActivityTypeBrowsingWeb), app = UIApplication.shared
        activity.webpageURL = url
        guard let scene = app.connectedScenes.first, let delegate = scene.delegate else {
            return !appIsSwiftUI() && app.delegate?.application(app, continue: activity) { $0?.forEach { $0.restoreUserActivityState(activity) } } == true
        }
        _ = linkWasIgnored()
        delegate.scene(scene, willContinueUserActivityWithType: activity.activityType)
        delegate.scene(scene, continue: activity)
        return !linkWasIgnored()
    }
}
