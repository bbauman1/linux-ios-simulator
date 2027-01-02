// Sets of kinds are sets of numbers in Objective-C.
import Foundation
extension CXProviderConfiguration {
  @objc(supportedHandleTypes) public var _objc_supportedHandleTypes: Set<NSNumber> {
    get { Set(supportedHandleTypes.map { NSNumber(value: $0.rawValue) }) } set { supportedHandleTypes = Set(newValue.compactMap { CXHandle.HandleType(rawValue: $0.intValue) }) }
  }
}
