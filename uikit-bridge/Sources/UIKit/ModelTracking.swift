// Both routes, stock Swift and our own compiler, build this file.
import Observation

private final class Watch: @unchecked Sendable {
    let changed: @convention(c) (UnsafeMutableRawPointer) -> Void, forget: @convention(c) (UnsafeMutableRawPointer) -> Void, watch: UnsafeMutableRawPointer
    init(_ changed: @escaping @convention(c) (UnsafeMutableRawPointer) -> Void, _ forget: @escaping @convention(c) (UnsafeMutableRawPointer) -> Void, _ watch: UnsafeMutableRawPointer) { (self.changed, self.forget, self.watch) = (changed, forget, watch) }
    deinit { forget(watch) }
}
/// UIKit (SIMModels.m) finds this by its name. It runs the work, and calls `changed` when a model that the work read is about to change.
@_cdecl("SIMTrackModels")
public func _simTrackModels(_ work: @convention(c) (UnsafeMutableRawPointer) -> Void, _ block: UnsafeMutableRawPointer, _ changed: @escaping @convention(c) (UnsafeMutableRawPointer) -> Void,
                            _ forget: @escaping @convention(c) (UnsafeMutableRawPointer) -> Void, _ watch: UnsafeMutableRawPointer) {
    let watch = Watch(changed, forget, watch)
    withObservationTracking { work(block) } onChange: { watch.changed(watch.watch) }
}
