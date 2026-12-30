// The names of Apple's ThreadNetwork, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ThreadNetwork: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class THClient: NSObject, @unchecked Sendable {
  open func isPreferredNetworkAvailable(completion: @escaping (Bool) -> Void) { completion(false) }
  open func checkPreferredNetwork(forActiveOperationalDataset: Data, completion: @escaping (Bool) -> Void) { completion(false) }
  open func retrieveCredentials(forBorderAgent: Data, completion: @escaping (THCredentials?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func retrieveCredentials(forExtendedPANID: Data, completion: @escaping (THCredentials?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func retrieveAllCredentials(_ a: @escaping (Set<THCredentials>?, (any Error)?) -> Void) { a(nil, _unavailable()) }
  open func retrievePreferredCredentials(_ a: @escaping (THCredentials?, (any Error)?) -> Void) { a(nil, _unavailable()) }
  open func retrieveAllActiveCredentials(_ a: @escaping (Set<THCredentials>?, (any Error)?) -> Void) { a(nil, _unavailable()) }
  open func deleteCredentials(forBorderAgent: Data, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func storeCredentials(forBorderAgent: Data, activeOperationalDataSet: Data, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func enableCredentialSharingMode(forExtendedPANID: Data, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func retrieveActiveCredentialsForNearbyNetworks(completion: @escaping (Set<THCredentials>?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func retrieveNearbyNetworkCredentials(completion: @escaping (Set<THNearbyNetworkCredentials>?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
}
open class THCredentials: NSObject, @unchecked Sendable {
  open var activeOperationalDataSet: Data? = nil
  open var borderAgentID: Data? = nil
  open var channel: UInt8 = 0
  open var extendedPANID: Data? = nil
  open var networkKey: Data? = nil
  open var networkName: String? = nil
  open var panID: Data? = nil
  open var pskc: Data? = nil
  open var creationDate: Date? = nil
  open var lastModificationDate: Date? = nil
}
open class THNearbyNetworkCredentials: NSObject, @unchecked Sendable {
  open var isForPreferredNetwork: Bool = false
}
