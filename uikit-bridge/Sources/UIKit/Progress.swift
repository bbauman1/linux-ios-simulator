import Foundation
import SimObjC

/// Linux Foundation's Progress doesn't tell anyone when it changes, so the bar looks at it thirty times a second.
private final class FollowedProgress {
    let progress: Progress
    var timer: Timer?
    init(_ progress: Progress, _ view: _P) {
        self.progress = progress
        timer = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in
            // The view keeps this object, so the view is alive as long as `self` is.
            guard let self else { return }
            MainActor.assumeIsolated { self.show(on: _wrap(view) as! UIProgressView) }
        }
        RunLoop.main.add(timer!, forMode: .common)
    }
    @MainActor func show(on view: UIProgressView) {
        let done = Float(progress.fractionCompleted)
        if view.progress != done { view.progress = done }
    }
    deinit { timer?.invalidate() }
}
extension UIProgressView {
    /// The bar follows it.
    public var observedProgress: Progress? {
        get { so_attached(_o).map { (Unmanaged<FollowedProgress>.fromOpaque(so_box_context($0)).takeUnretainedValue()).progress } }
        set {
            guard newValue !== observedProgress else { return }
            guard let newValue else { return so_attach(_o, nil) }
            let followed = FollowedProgress(newValue, _o)
            so_attach(_o, so_box(Unmanaged.passRetained(followed).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() })
            followed.show(on: self)
        }
    }
}
