@_exported import Foundation

// Voice pushes. As in Apple's simulator, no device token ever comes.

public struct PKPushType: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let voIP = Self(rawValue: "PKPushTypeVoIP"), fileProvider = Self(rawValue: "PKPushTypeFileProvider")
}
open class PKPushCredentials: NSObject, @unchecked Sendable { public let type: PKPushType, token: Data; init(_ type: PKPushType, _ token: Data) { self.type = type; self.token = token } }
open class PKPushPayload: NSObject, @unchecked Sendable { public let type: PKPushType, dictionaryPayload: [AnyHashable: Any]; init(_ type: PKPushType, _ payload: [AnyHashable: Any]) { self.type = type; dictionaryPayload = payload } }
public protocol PKPushRegistryDelegate: NSObjectProtocol {
  func pushRegistry(_ registry: PKPushRegistry, didUpdate pushCredentials: PKPushCredentials, for type: PKPushType)
  // Optional in Objective-C.
  func pushRegistry(_ registry: PKPushRegistry, didReceiveIncomingPushWith payload: PKPushPayload, for type: PKPushType, completion: @escaping () -> Void)
  func pushRegistry(_ registry: PKPushRegistry, didInvalidatePushTokenFor type: PKPushType)
}
extension PKPushRegistryDelegate {
  public func pushRegistry(_ registry: PKPushRegistry, didReceiveIncomingPushWith payload: PKPushPayload, for type: PKPushType, completion: @escaping () -> Void) { completion() }
  public func pushRegistry(_ registry: PKPushRegistry, didInvalidatePushTokenFor type: PKPushType) {}
}
open class PKPushRegistry: NSObject, @unchecked Sendable {
  open weak var delegate: (any PKPushRegistryDelegate)?
  open var desiredPushTypes: Set<PKPushType>?
  public init(queue: DispatchQueue?) {}
  open func pushToken(for type: PKPushType) -> Data? { nil }
}
