@_exported import Foundation
import SwiftUI
import UIKit

// Views for documents that a school's app has assigned. There is no such app and no school account here, so no document is assigned:
// the button is disabled and the labels are empty. The menu items are left out.

@preconcurrency @MainActor public struct AssignedDocumentSubmissionButton: View {
  public init(documentURL: URL) {}
  public var body: some View { Button("Submit") {}.disabled(true) }
}
@preconcurrency @MainActor public struct AssignedDocumentLabel: View {
  public struct Role: Hashable, Sendable {
    let name: String
    public static let date = Role(name: "date"), status = Role(name: "status")
  }
  public init(role: Role, documentURL: URL) {}
  public var body: some View { EmptyView() }
}
extension View {
  /// No document is ever handed in here, so none of these are called.
  @MainActor @preconcurrency public func onAssignedDocumentWillSubmit(_ action: @escaping @Sendable (URL) async -> Bool) -> some View { self }
  @MainActor @preconcurrency public func onAssignedDocumentDidSubmit(_ action: @escaping (URL) -> Void) -> some View { self }
  @MainActor @preconcurrency public func onAssignedDocumentWillWithdraw(_ action: @escaping @Sendable (URL) async -> Bool) -> some View { self }
  @MainActor @preconcurrency public func onAssignedDocumentDidWithdraw(_ action: @escaping (URL) -> Void) -> some View { self }
}
