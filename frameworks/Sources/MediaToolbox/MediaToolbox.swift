// Audio processing taps are in CoreMedia's ProcessingTap.swift. The other names of Apple's MediaToolbox do nothing here.
@_exported import Foundation
@_exported import CoreMedia
import CoreAudioTypes
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaToolbox: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public func MTRegisterProfessionalVideoWorkflowFormatReaders() {  }
public func MTCopyLocalizedNameForMediaType(_ a: CMMediaType) -> CFString? { nil }
public func MTCopyLocalizedNameForMediaSubType(_ a: CMMediaType, _ b: FourCharCode) -> CFString? { nil }
