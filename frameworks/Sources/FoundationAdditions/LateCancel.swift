import Foundation
import FoundationNetworking

// A request that is cancelled at the moment it ends reports that it failed once more, when its session has already forgotten it. That stopped
// the whole program: "Trying to access a behaviour for a task that in not in the registry." A request that is over has nobody to report to.
extension URLProtocol {
  @_silgen_name("$s20FoundationNetworking11URLProtocolC6clientAA0C6Client_pSgvg") private func foundationsClient() -> (any URLProtocolClient)?
  @_silgen_name("tapsim_protocol_client") public func _clientWhileRunning() -> (any URLProtocolClient)? { task?.state == .completed ? nil : foundationsClient() }
}
let protocolMethods: [(type: AnyClass, old: String, new: String)] =
  ([URLProtocol.self] + ["_HTTPURLProtocol", "_NativeProtocol", "_FTPURLProtocol", "_DataURLProtocol", "_WebSocketURLProtocol"].compactMap { _typeByName("FoundationNetworking.\($0)") as? AnyClass })
    .map { ($0, "$s20FoundationNetworking11URLProtocolC6clientAA0C6Client_pSgvg", "tapsim_protocol_client") }
