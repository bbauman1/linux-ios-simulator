import Foundation
import UIKit

/// What apps watch with observe(_:) or publisher(for:).
open class _AVObject: NSObject, _SIMWatched, @unchecked Sendable {
  public let _watchers = _SIMWatchers()
  /// The object whose watchers may reach into this one, as with \.currentItem?.status
  weak var owner: _AVObject?
  func changed() { _watchers.tell(); owner?.changed() }
}
