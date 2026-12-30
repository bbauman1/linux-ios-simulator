import Foundation
import UIKit

/// What apps watch with observe(_:) or publisher(for:).
open class _AVObject: NSObject, _SIMWatched, @unchecked Sendable {
  public let _watchers = _SIMWatchers()
  /// The object whose watchers may reach into this one, as with \.currentItem?.status
  weak var owner: _AVObject?
  #if SIM_OBJC_RUNTIME
  override open func addObserver(_ observer: NSObject, forKeyPath keyPath: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) { _addWatcher(observer, keyPath, options, context) }
  override open func removeObserver(_ observer: NSObject, forKeyPath keyPath: String, context: UnsafeMutableRawPointer?) { _removeWatcher(observer, keyPath) }
  override open func removeObserver(_ observer: NSObject, forKeyPath keyPath: String) { _removeWatcher(observer, keyPath) }
  #endif
  func changed() { _watchers.tell(); owner?.changed() }
}
