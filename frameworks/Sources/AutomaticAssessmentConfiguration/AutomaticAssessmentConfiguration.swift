// The names of Apple's AutomaticAssessmentConfiguration, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("AutomaticAssessmentConfiguration: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AEAssessmentConfiguration: NSObject, @unchecked Sendable {
  open var configurationsByApplication: [AEAssessmentApplication : AEAssessmentParticipantConfiguration] = [:]
  private var _mainParticipantConfiguration: AEAssessmentParticipantConfiguration?; open var mainParticipantConfiguration: AEAssessmentParticipantConfiguration { get { if let it = _mainParticipantConfiguration { return it }; let it: AEAssessmentParticipantConfiguration = AEAssessmentParticipantConfiguration(); _mainParticipantConfiguration = it; return it } set { _mainParticipantConfiguration = newValue } }
  open var allowsAccessibilitySpeech: Bool = false
  open var allowsDictation: Bool = false
  open var allowsContinuousPathKeyboard: Bool = false
  open var allowsKeyboardShortcuts: Bool = false
  open var allowsPredictiveKeyboard: Bool = false
  open var allowsPasswordAutoFill: Bool = false
  open var allowsSpellCheck: Bool = false
  open var autocorrectMode: AEAssessmentConfiguration.AutocorrectMode = []
  open var allowsActivityContinuation: Bool = false
  open var allowedAppleMenuItems: Set<AEAppleMenuItem>? = nil
  open var allowedDirectoriesAndFiles: Set<URL>? = nil
  open var allowedMenuBarItems: Set<AEMenuBarItem>? = nil
  open var allowsAccessibilityAlternativeInputMethods: Bool = false
  open var allowsAccessibilityBackgroundSounds: Bool = false
  open var allowsAccessibilityFullKeyboardAccess: Bool = false
  open var allowsAccessibilityHoverText: Bool = false
  open var allowsAccessibilityKeyboard: Bool = false
  open var allowsAccessibilityLiveCaptions: Bool = false
  open var allowsAccessibilityLiveSpeech: Bool = false
  open var allowsAccessibilityReader: Bool = false
  open var allowsAccessibilitySpokenContent: Bool = false
  open var allowsAccessibilitySwitchControl: Bool = false
  open var allowsAccessibilityTypingFeedback: Bool = false
  open var allowsAccessibilityVoiceControl: Bool = false
  open var allowsAccessibilityVoiceOver: Bool = false
  open var allowsAccessibilityZoom: Bool = false
  open var allowsAutoFill: Bool = false
  open var allowsDock: Bool = false
  open var allowsEmojiKeyboard: Bool = false
  open var allowsForceQuitKeyboardShortcuts: Bool = false
  open var allowsLockdownMode: Bool = false
  open var allowsMenuBar: Bool = false
  open var allowsOnlyParticipantsToRun: Bool = false
  open var allowsPrivateRelay: Bool = false
  open var allowsScreenshots: Bool = false
  open var allowsStructuralInput: Bool = false
  open var allowsUserScriptExecution: Bool = false
  open var allowsVirtualMachine: Bool = false
  open var configurationsByBinaryExecutable: [AEAssessmentBinaryExecutable : AEAssessmentBinaryExecutableConfiguration] = [:]
  open var requiresManagedDevice: Bool = false
  open var requiresReleaseOS: Bool = false
  open var requiresSIP: Bool = false
  open var requiresSingleUser: Bool = false
  open var requiresUserAccountType: AEUserAccountType = .`any`
  open func setConfiguration(_ a: AEAssessmentParticipantConfiguration, for b: AEAssessmentApplication) {  }
  open func remove(_ a: AEAssessmentApplication) {  }
  open func remove(_ a: AEAssessmentBinaryExecutable) {  }
  open func setConfiguration(_ a: AEAssessmentBinaryExecutableConfiguration, for b: AEAssessmentBinaryExecutable) {  }
}
open class AEAssessmentApplication: NSObject, @unchecked Sendable {
  open var bundleIdentifier: String = ""
  open var teamIdentifier: String? = nil
  open var requiresSignatureValidation: Bool = false
  public convenience init(bundleIdentifier: String, teamIdentifier: String? = nil) { self.init(); self.bundleIdentifier = bundleIdentifier; self.teamIdentifier = teamIdentifier }
  public convenience init(bundleIdentifier: String) { self.init(); self.bundleIdentifier = bundleIdentifier }
}
open class AEAssessmentParticipantConfiguration: NSObject, @unchecked Sendable {
  open var allowsNetworkAccess: Bool = false
  open var allowedMenuItemLanguages: Set<Locale.Language> = []
  open var configurationInfo: [String : Any] = [:]
  open var isRequired: Bool = false
  public static func new() -> Self { _missing("new") }
  open func allowedMenuItems(for a: Locale.Language) -> Set<String>? { nil }
  open func setAllowedMenuItems(_ a: Set<String>?, for b: Locale.Language) {  }
}
extension AEAssessmentConfiguration { public struct AutocorrectMode: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let punctuation = AutocorrectMode(rawValue: 1 << 0)
  public static let spelling = AutocorrectMode(rawValue: 1 << 1)
} }
open class AEAssessmentSession: NSObject, @unchecked Sendable {
  private var _configuration: AEAssessmentConfiguration?; open var configuration: AEAssessmentConfiguration { get { if let it = _configuration { return it }; let it: AEAssessmentConfiguration = AEAssessmentConfiguration(); _configuration = it; return it } set { _configuration = newValue } }
  public static var supportsMultipleParticipants: Bool { false }
  public static var supportsConfigurationUpdates: Bool { false }
  open weak var delegate: (any AEAssessmentSessionDelegate)? = nil
  open var isActive: Bool = false
  public convenience init(configuration: AEAssessmentConfiguration) { self.init(); self.configuration = configuration }
  open func update(to: AEAssessmentConfiguration) {  }
  open func begin() {  }
  open func end() {  }
}
public protocol AEAssessmentSessionDelegate: NSObjectProtocol {
  func assessmentSessionDidBegin(_ a: AEAssessmentSession)
  func assessmentSession(_ a: AEAssessmentSession, failedToBeginWithError: any Error)
  func assessmentSession(_ a: AEAssessmentSession, wasInterruptedWithError: any Error)
  func assessmentSessionDidEnd(_ a: AEAssessmentSession)
  func assessmentSessionDidUpdate(_ a: AEAssessmentSession)
  func assessmentSession(_ a: AEAssessmentSession, failedToUpdateTo: AEAssessmentConfiguration, error: any Error)
}
extension AEAssessmentSessionDelegate {
  public func assessmentSessionDidBegin(_ a: AEAssessmentSession) {  }
  public func assessmentSession(_ a: AEAssessmentSession, failedToBeginWithError: any Error) {  }
  public func assessmentSession(_ a: AEAssessmentSession, wasInterruptedWithError: any Error) {  }
  public func assessmentSessionDidEnd(_ a: AEAssessmentSession) {  }
  public func assessmentSessionDidUpdate(_ a: AEAssessmentSession) {  }
  public func assessmentSession(_ a: AEAssessmentSession, failedToUpdateTo: AEAssessmentConfiguration, error: any Error) {  }
}
public struct AEAssessmentError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "AEAssessmentErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var unknown: AEAssessmentError.Code { .unknown }
  public static var unsupportedPlatform: AEAssessmentError.Code { .unsupportedPlatform }
  public static var configurationUpdatesNotSupported: AEAssessmentError.Code { .configurationUpdatesNotSupported }
  public static var multipleParticipantsNotSupported: AEAssessmentError.Code { .multipleParticipantsNotSupported }
  public static var requiredParticipantsNotAvailable: AEAssessmentError.Code { .requiredParticipantsNotAvailable }
}
extension AEAssessmentError { public enum Code: Int, Sendable {
  /// `catch AEAssessmentError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? AEAssessmentError)?.code == code }
  case configurationUpdatesNotSupported
  case multipleParticipantsNotSupported
  case unknown
  case unsupportedPlatform
  case requiredParticipantsNotAvailable
} }
open class AEAssessmentBinaryExecutable: NSObject, @unchecked Sendable {
  open var binaryExecutableURL: URL = URL(fileURLWithPath: "/")
  open var requiresSignatureValidation: Bool = false
  open var teamIdentifier: String? = nil
  public convenience init(binaryExecutableURL: URL) { self.init(); self.binaryExecutableURL = binaryExecutableURL }
  public convenience init(binaryExecutableURL: URL, teamIdentifier: String? = nil) { self.init(); self.binaryExecutableURL = binaryExecutableURL; self.teamIdentifier = teamIdentifier }
}
open class AEAssessmentBinaryExecutableConfiguration: NSObject, @unchecked Sendable {
  open var allowsNetworkAccess: Bool = false
  open var isRequired: Bool = false
  public static func new() -> Self { _missing("new") }
}
public struct AEAppleMenuItem: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let aboutThisMac = AEAppleMenuItem(rawValue: "aboutThisMac")
  public static let appStore = AEAppleMenuItem(rawValue: "appStore")
  public static let forceQuit = AEAppleMenuItem(rawValue: "forceQuit")
  public static let location = AEAppleMenuItem(rawValue: "location")
  public static let lockScreen = AEAppleMenuItem(rawValue: "lockScreen")
  public static let logout = AEAppleMenuItem(rawValue: "logout")
  public static let recent = AEAppleMenuItem(rawValue: "recent")
  public static let restart = AEAppleMenuItem(rawValue: "restart")
  public static let shutDown = AEAppleMenuItem(rawValue: "shutDown")
  public static let sleep = AEAppleMenuItem(rawValue: "sleep")
  public static let systemInformation = AEAppleMenuItem(rawValue: "systemInformation")
  public static let systemSettings = AEAppleMenuItem(rawValue: "systemSettings")
}
public struct AEMenuBarItem: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let battery = AEMenuBarItem(rawValue: "battery")
  public static let bluetooth = AEMenuBarItem(rawValue: "bluetooth")
  public static let clock = AEMenuBarItem(rawValue: "clock")
  public static let displays = AEMenuBarItem(rawValue: "displays")
  public static let keyboard = AEMenuBarItem(rawValue: "keyboard")
  public static let volume = AEMenuBarItem(rawValue: "volume")
  public static let wifi = AEMenuBarItem(rawValue: "wifi")
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static func menuBarExtra(bundleIdentifier: String) -> AEMenuBarItem { _missing("menuBarExtra") }
}
public enum AEUserAccountType: Int, Sendable {
  case `any`
  case guest
  case standard
}
public let AEAssessmentErrorDomain: String = "AEAssessmentErrorDomain"
