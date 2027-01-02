import CoreTransferable

extension GroupActivity where Self: Transferable {
  /// An activity can be shared as itself
  public static var transferRepresentation: some TransferRepresentation { GroupActivityTransferRepresentation<Self> { $0 } }
}
