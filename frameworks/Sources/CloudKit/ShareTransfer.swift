import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// Shares a value's record with a ShareLink. Who gets it gets the link of the share, as no system sheet is here that could ask whom to invite.
public struct CKShareTransferRepresentation<Item: Transferable>: TransferRepresentation {
  public struct ExportedShare: Sendable {
    let share: @Sendable () async throws -> CKShare
    /// A share that the server has already
    public static func existing(_ share: CKShare, container: CKContainer, allowedSharingOptions: CKAllowedSharingOptions = .standard) -> ExportedShare {
      nonisolated(unsafe) let share = share
      return ExportedShare { share }
    }
    /// A new one. The handler makes it and saves it, only when someone really shares the value.
    public static func prepareShare(container: CKContainer, allowedSharingOptions: CKAllowedSharingOptions = .standard, preparationHandler: @escaping @Sendable () async throws -> CKShare) -> ExportedShare {
      ExportedShare(share: preparationHandler)
    }
  }
  private let exporter: @Sendable (Item) throws -> ExportedShare
  public init(exporter: @escaping @Sendable (Item) throws -> ExportedShare) { self.exporter = exporter }
  public var body: some TransferRepresentation<Item> {
    let exporter = exporter
    return DataRepresentation<Item>(exportedContentType: .url) { item in
      guard let url = try await exporter(item).share().url else { throw CKError(.unknownItem) }
      return url.dataRepresentation
    }
  }
}
