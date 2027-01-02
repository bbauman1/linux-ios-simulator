import Foundation
import SimObjC

/// Linux Foundation's Progress doesn't tell anyone when it changes, so the bar looks at it thirty times a second.
private final class FollowedProgress {
    let progress: Progress
    var timer: Timer?
    private let show: @MainActor (Double) -> Void
    init(_ progress: Progress, show: @escaping @MainActor (Double) -> Void) {
        self.progress = progress; self.show = show
        timer = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in
            // The view keeps this object, so the view is alive as long as `self` is.
            guard let self else { return }
            MainActor.assumeIsolated { self.look() }
        }
        RunLoop.main.add(timer!, forMode: .common)
    }
    @MainActor func look() { show(progress.fractionCompleted) }
    deinit { timer?.invalidate() }

    @MainActor static func of(_ object: _P) -> Progress? { so_attached(object).map { Unmanaged<FollowedProgress>.fromOpaque(so_box_context($0)).takeUnretainedValue().progress } }
    @MainActor static func follow(_ progress: Progress?, for object: _P, show: @escaping @MainActor (Double) -> Void) {
        guard progress !== of(object) else { return }
        guard let progress else { return so_attach(object, nil) }
        let followed = FollowedProgress(progress, show: show)
        so_attach(object, so_box(Unmanaged.passRetained(followed).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() })
        followed.look()
    }
}
extension UIProgressView {
    /// The bar follows it.
    public var observedProgress: Progress? {
        get { FollowedProgress.of(_o) }
        set {
            let object = _o
            FollowedProgress.follow(newValue, for: object) { fraction in
                let view = _wrap(object) as! UIProgressView, done = Float(fraction)
                if view.progress != done { view.progress = done }
            }
        }
    }
}
extension UIDocumentBrowserTransitionController {
    /// While it is set and not finished, its progress shows over the document's row.
    public var loadingProgress: Progress? {
        get { FollowedProgress.of(_o) }
        set {
            let object = _o
            FollowedProgress.follow(newValue, for: object) { (_wrap(object) as! UIDocumentBrowserTransitionController).simLoadingFraction = $0 }
            if newValue == nil { simLoadingFraction = 1 }
        }
    }
}
