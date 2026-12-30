import Foundation

/// The numbers are not Apple's.
public struct INIntentError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Hashable, Sendable { case decodingGeneric = 1, encodingFailed, encodingGeneric, imageGeneric, imageLoadingFailed, imageNoServiceAvailable, imageServiceFailure, imageProxyInvalid, imageProxyLoop, imageProxyTimeout, imageRetrievalFailed, imageStorageFailed, imageScalingFailed, permissionDenied, voiceShortcutCreationFailed, voiceShortcutDeleteFailed, voiceShortcutGetFailed, interactionOperationNotSupported, donatingInteraction, deletingAllInteractions, deletingInteractionWithIdentifiers, deletingInteractionWithGroupIdentifier, extensionLaunchingTimeout, extensionBringUpFailed, noAppAvailable, intentSupportedByMultipleExtension, restrictedIntentsNotSupportedByExtension, noHandlerProvidedForIntent, invalidIntentName, requestTimedOut, invalidUserVocabularyFileLocation, missingInformation, noAppIntent, unableToCreateAppIntentRepresentation }
  public let code: Code
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code }
  public static var errorDomain: String { INIntentErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static var decodingGeneric: Code { .decodingGeneric }
  public static var encodingFailed: Code { .encodingFailed }
  public static var encodingGeneric: Code { .encodingGeneric }
  public static var imageGeneric: Code { .imageGeneric }
  public static var imageLoadingFailed: Code { .imageLoadingFailed }
  public static var imageNoServiceAvailable: Code { .imageNoServiceAvailable }
  public static var imageServiceFailure: Code { .imageServiceFailure }
  public static var imageProxyInvalid: Code { .imageProxyInvalid }
  public static var imageProxyLoop: Code { .imageProxyLoop }
  public static var imageProxyTimeout: Code { .imageProxyTimeout }
  public static var imageRetrievalFailed: Code { .imageRetrievalFailed }
  public static var imageStorageFailed: Code { .imageStorageFailed }
  public static var imageScalingFailed: Code { .imageScalingFailed }
  public static var permissionDenied: Code { .permissionDenied }
  public static var voiceShortcutCreationFailed: Code { .voiceShortcutCreationFailed }
  public static var voiceShortcutDeleteFailed: Code { .voiceShortcutDeleteFailed }
  public static var voiceShortcutGetFailed: Code { .voiceShortcutGetFailed }
  public static var interactionOperationNotSupported: Code { .interactionOperationNotSupported }
  public static var donatingInteraction: Code { .donatingInteraction }
  public static var deletingAllInteractions: Code { .deletingAllInteractions }
  public static var deletingInteractionWithIdentifiers: Code { .deletingInteractionWithIdentifiers }
  public static var deletingInteractionWithGroupIdentifier: Code { .deletingInteractionWithGroupIdentifier }
  public static var extensionLaunchingTimeout: Code { .extensionLaunchingTimeout }
  public static var extensionBringUpFailed: Code { .extensionBringUpFailed }
  public static var noAppAvailable: Code { .noAppAvailable }
  public static var intentSupportedByMultipleExtension: Code { .intentSupportedByMultipleExtension }
  public static var restrictedIntentsNotSupportedByExtension: Code { .restrictedIntentsNotSupportedByExtension }
  public static var noHandlerProvidedForIntent: Code { .noHandlerProvidedForIntent }
  public static var invalidIntentName: Code { .invalidIntentName }
  public static var requestTimedOut: Code { .requestTimedOut }
  public static var invalidUserVocabularyFileLocation: Code { .invalidUserVocabularyFileLocation }
  public static var missingInformation: Code { .missingInformation }
  public static var noAppIntent: Code { .noAppIntent }
  public static var unableToCreateAppIntentRepresentation: Code { .unableToCreateAppIntentRepresentation }
}
