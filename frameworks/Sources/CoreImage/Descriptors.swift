@_exported import Foundation

/// What a barcode is made of, as detectors tell it.
open class CIBarcodeDescriptor: NSObject, @unchecked Sendable {}
open class CIQRCodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
  public enum ErrorCorrectionLevel: Int, Sendable { case levelL = 76, levelM = 77, levelQ = 81, levelH = 72 }
  public let errorCorrectedPayload: Data, symbolVersion: Int, maskPattern: UInt8, errorCorrectionLevel: ErrorCorrectionLevel
  public init?(payload: Data, symbolVersion: Int, maskPattern: UInt8, errorCorrectionLevel: ErrorCorrectionLevel) {
    guard 1...40 ~= symbolVersion, maskPattern < 8 else { return nil }
    errorCorrectedPayload = payload; self.symbolVersion = symbolVersion; self.maskPattern = maskPattern; self.errorCorrectionLevel = errorCorrectionLevel
  }
}
open class CIAztecCodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
  public let errorCorrectedPayload: Data, isCompact: Bool, layerCount: Int, dataCodewordCount: Int
  public init?(payload: Data, isCompact: Bool, layerCount: Int, dataCodewordCount: Int) {
    guard 1...32 ~= layerCount, 1...2048 ~= dataCodewordCount else { return nil }
    errorCorrectedPayload = payload; self.isCompact = isCompact; self.layerCount = layerCount; self.dataCodewordCount = dataCodewordCount
  }
}
open class CIPDF417CodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
  public let errorCorrectedPayload: Data, isCompact: Bool, rowCount: Int, columnCount: Int
  public init?(payload: Data, isCompact: Bool, rowCount: Int, columnCount: Int) {
    guard 3...90 ~= rowCount, 1...30 ~= columnCount else { return nil }
    errorCorrectedPayload = payload; self.isCompact = isCompact; self.rowCount = rowCount; self.columnCount = columnCount
  }
}
open class CIDataMatrixCodeDescriptor: CIBarcodeDescriptor, @unchecked Sendable {
  public enum ECCVersion: Int, Sendable { case v000 = 0, v050 = 50, v080 = 80, v100 = 100, v140 = 140, v200 = 200 }
  public let errorCorrectedPayload: Data, rowCount: Int, columnCount: Int, eccVersion: ECCVersion
  public init?(payload: Data, rowCount: Int, columnCount: Int, eccVersion: ECCVersion) {
    errorCorrectedPayload = payload; self.rowCount = rowCount; self.columnCount = columnCount; self.eccVersion = eccVersion
  }
}
public enum CIRenderDestinationAlphaMode: UInt, Sendable { case none, premultiplied, unpremultiplied }
