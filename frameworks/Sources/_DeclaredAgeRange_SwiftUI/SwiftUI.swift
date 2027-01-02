@_exported import DeclaredAgeRange
@_exported import SwiftUI
import UIKit

/// Asks how old the person is, from SwiftUI's environment. Nobody can answer here, so it throws, as on a device where that isn't set up.
public struct DeclaredAgeRangeAction: Sendable {
  @MainActor public func callAsFunction(ageGates first: Int, _ second: Int? = nil, _ third: Int? = nil) async throws -> AgeRangeService.Response {
    throw AgeRangeService.Error.notAvailable
  }
}
extension EnvironmentValues {
  public var requestAgeRange: DeclaredAgeRangeAction { DeclaredAgeRangeAction() }
}
