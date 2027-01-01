// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Dispatch
import Foundation
import FoundationAdditions

extension LAContext {
  public var maxBiometryFailures: NSNumber? { get { _simKept(self, "maxBiometryFailures") ?? nil } set { _simKeep(self, "maxBiometryFailures", newValue) } }
  public var domainState: LADomainState { get { _simKept(self, "domainState") ?? LADomainState() } set { _simKeep(self, "domainState", newValue) } }
}
extension LAPolicy {
  public static var deviceOwnerAuthenticationWithWatch: LAPolicy { .deviceOwnerAuthenticationWithBiometrics }
  public static var deviceOwnerAuthenticationWithBiometricsOrWatch: LAPolicy { .deviceOwnerAuthenticationWithBiometrics }
}
extension LAPublicKey {
}
extension LAPrivateKey {
}
extension LAError {
}
