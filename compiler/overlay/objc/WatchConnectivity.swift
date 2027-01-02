// Objective-C reads these by two names, `paired` and `isPaired`.
import Foundation

extension WCSession {
  @objc(isPaired) public var _isPaired: Bool { isPaired }
  @objc(isWatchAppInstalled) public var _isWatchAppInstalled: Bool { isWatchAppInstalled }
  @objc(isComplicationEnabled) public var _isComplicationEnabled: Bool { isComplicationEnabled }
  @objc(isReachable) public var _isReachable: Bool { isReachable }
}
