import Foundation

// Swift's own types in these become numbers.
extension CBPeripheralManager {
  @objc(respondToRequest:withResult:) public func _respond(to request: CBATTRequest, result: Int) { respond(to: request, withResult: CBATTError.Code(rawValue: result) ?? .unlikelyError) }
}
