// The values, options and errors of PHASE.
@_exported import Foundation
@_exported import AVFoundation
@_exported import CoreAudioTypes
@_exported import ModelIO

extension PHASEEngine { public enum UpdateMode: Int, Sendable {
  case automatic
  case manual
} }
extension PHASEEngine { public enum RenderingMode: Int, Sendable {
  case local
  case client
} }
public enum PHASENormalizationMode: Int, Sendable {
  case dynamic = 1
  case none = 0
}
public enum PHASESpatializationMode: Int, Sendable {
  case automatic
  case alwaysUseBinaural
  case alwaysUseChannelBased
}
public enum PHASEReverbPreset: Int, Sendable {
  case cathedral = 1917023336
  case largeChamber = 1917600616
  case largeHall = 1917601841
  case largeHall2 = 1917601842
  case largeRoom = 1917604401
  case largeRoom2 = 1917604402
  case mediumChamber = 1917666152
  case mediumHall = 1917667377
  case mediumHall2 = 1917667378
  case mediumHall3 = 1917667379
  case mediumRoom = 1917669997
  case none = 1917742958
  case smallRoom = 1918063213
}
extension PHASEMedium { public enum Preset: Int, Sendable {
  case air
} }
public enum PHASEMaterialPreset: Int, Sendable {
  case brick = 1833071211
  case cardboard = 1833136740
  case concrete = 1833132914
  case drywall = 1833202295
  case glass = 1833397363
  case wood = 1834448228
}
extension PHASESoundEvent { public enum PrepareHandlerReason: Int, Sendable {
  case prepared
  case terminated
  case failure
} }
extension PHASESoundEvent { public enum PrepareState: Int, Sendable {
  case prepareInProgress
  case prepareNotStarted
  case prepared
} }
extension PHASESoundEvent { public enum RenderingState: Int, Sendable {
  case paused
  case started
  case stopped
} }
extension PHASESoundEvent { public enum StartHandlerReason: Int, Sendable {
  case finishedPlaying
  case terminated
  case failure
} }
extension PHASESoundEvent { public enum SeekHandlerReason: Int, Sendable {
  case seekSuccessful
  case failureSeekAlreadyInProgress
  case failure
} }
extension PHASEAsset { public enum AssetType: Int, Sendable {
  case resident
  case streamed
} }
public enum PHASECullOption: Int, Sendable {
  case terminate = 0
  case doNotCull = 4
  case sleepWakeAtRealtimeOffset = 3
  case sleepWakeAtZero = 1
  case sleepWakeAtRandomOffset = 2
}
public enum PHASEPlaybackMode: Int, Sendable {
  case oneShot
  case looping
}
public enum PHASEPushStreamCompletionCallbackCondition: Int, Sendable {
  case dataRendered
}
public struct PHASEPushStreamBufferOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let `default` = PHASEPushStreamBufferOptions(rawValue: 1 << 0)
  public static let interrupts = PHASEPushStreamBufferOptions(rawValue: 4)
  public static let interruptsAtLoop = PHASEPushStreamBufferOptions(rawValue: 8)
  public static let loops = PHASEPushStreamBufferOptions(rawValue: 2)
}
public enum PHASECalibrationMode: Int, Sendable {
  case absoluteSpl = 2
  case none = 0
  case relativeSpl = 1
}
extension PHASESpatialPipeline { public struct Flags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let directPathTransmission = Flags(rawValue: 1 << 0)
  public static let earlyReflections = Flags(rawValue: 1 << 1)
  public static let lateReverb = Flags(rawValue: 1 << 2)
} }
public struct PHASESpatialCategory: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let directPathTransmission = PHASESpatialCategory(rawValue: "PHASEDirectPathTransmission")
  public static let earlyReflections = PHASESpatialCategory(rawValue: "PHASEEarlyReflections")
  public static let lateReverb = PHASESpatialCategory(rawValue: "PHASELateReverb")
}
public enum PHASECurveType: Int, Sendable {
  case linear = 1668435054
  case squared = 1668436849
  case inverseSquared = 1668434257
  case cubed = 1668432757
  case inverseCubed = 1668434243
  case sine = 1668436846
  case inverseSine = 1668434259
  case sigmoid = 1668436839
  case inverseSigmoid = 1668434247
  case holdStartValue = 1668434003
  case jumpToEndValue = 1668434501
}
public struct PHASEError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PHASEErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var initializeFailed: PHASEError.Code { .initializeFailed }
  public static var invalidObject: PHASEError.Code { .invalidObject }
}
extension PHASEError { public enum Code: Int, Sendable {
  /// `catch PHASEError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PHASEError)?.code == code }
  case initializeFailed
  case invalidObject
} }
public struct PHASEAssetError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PHASEAssetErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var alreadyExists: PHASEAssetError.Code { .alreadyExists }
  public static var badParameters: PHASEAssetError.Code { .badParameters }
  public static var failedToLoad: PHASEAssetError.Code { .failedToLoad }
  public static var generalError: PHASEAssetError.Code { .generalError }
  public static var invalidEngineInstance: PHASEAssetError.Code { .invalidEngineInstance }
  public static var memoryAllocation: PHASEAssetError.Code { .memoryAllocation }
}
extension PHASEAssetError { public enum Code: Int, Sendable {
  /// `catch PHASEAssetError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PHASEAssetError)?.code == code }
  case alreadyExists
  case badParameters
  case failedToLoad
  case generalError
  case invalidEngineInstance
  case memoryAllocation
} }
public struct PHASESoundEventError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PHASESoundEventErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var apiMisuse: PHASESoundEventError.Code { .apiMisuse }
  public static var badData: PHASESoundEventError.Code { .badData }
  public static var invalidInstance: PHASESoundEventError.Code { .invalidInstance }
  public static var notFound: PHASESoundEventError.Code { .notFound }
  public static var outOfMemory: PHASESoundEventError.Code { .outOfMemory }
  public static var systemNotInitialized: PHASESoundEventError.Code { .systemNotInitialized }
}
extension PHASESoundEventError { public enum Code: Int, Sendable {
  /// `catch PHASESoundEventError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PHASESoundEventError)?.code == code }
  case apiMisuse
  case badData
  case invalidInstance
  case notFound
  case outOfMemory
  case systemNotInitialized
} }
public struct PHASEAutomaticHeadTrackingFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let orientation = PHASEAutomaticHeadTrackingFlags(rawValue: 1 << 0)
  public static let position = PHASEAutomaticHeadTrackingFlags(rawValue: 1 << 1)
}
public let PHASEErrorDomain: String = "PHASEErrorDomain"
public let PHASEAssetErrorDomain: String = "PHASEAssetErrorDomain"
public let PHASESoundEventErrorDomain: String = "PHASESoundEventErrorDomain"
