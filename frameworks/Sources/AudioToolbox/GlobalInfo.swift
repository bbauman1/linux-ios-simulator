// What kinds of sound files there are, and by which endings and names they go.
import CoreAudioTypes
import Foundation

public let kAudioFileGlobalInfo_ReadableTypes: AudioFilePropertyID = 0x61667266  // 'afrf'
public let kAudioFileGlobalInfo_WritableTypes: AudioFilePropertyID = 0x61667766  // 'afwf'
public let kAudioFileGlobalInfo_FileTypeName: AudioFilePropertyID = 0x66746e6d  // 'ftnm'
public let kAudioFileGlobalInfo_AvailableFormatIDs: AudioFilePropertyID = 0x666d6964  // 'fmid'
public let kAudioFileGlobalInfo_AvailableStreamDescriptionsForFormat: AudioFilePropertyID = 0x73646964  // 'sdid'
public let kAudioFileGlobalInfo_AllExtensions: AudioFilePropertyID = 0x616c7874  // 'alxt'
public let kAudioFileGlobalInfo_AllHFSTypeCodes: AudioFilePropertyID = 0x61686673  // 'ahfs'
public let kAudioFileGlobalInfo_AllUTIs: AudioFilePropertyID = 0x61757469  // 'auti'
public let kAudioFileGlobalInfo_AllMIMETypes: AudioFilePropertyID = 0x616d696d  // 'amim'
public let kAudioFileGlobalInfo_ExtensionsForType: AudioFilePropertyID = 0x66657874  // 'fext'
public let kAudioFileGlobalInfo_HFSTypeCodesForType: AudioFilePropertyID = 0x66686673  // 'fhfs'
public let kAudioFileGlobalInfo_UTIsForType: AudioFilePropertyID = 0x66757469  // 'futi'
public let kAudioFileGlobalInfo_MIMETypesForType: AudioFilePropertyID = 0x666d696d  // 'fmim'
public let kAudioFileGlobalInfo_TypesForMIMEType: AudioFilePropertyID = 0x746d696d  // 'tmim'
public let kAudioFileGlobalInfo_TypesForUTI: AudioFilePropertyID = 0x74757469  // 'tuti'
public let kAudioFileGlobalInfo_TypesForHFSTypeCode: AudioFilePropertyID = 0x74686673  // 'thfs'
public let kAudioFileGlobalInfo_TypesForExtension: AudioFilePropertyID = 0x74657874  // 'text'
public let kAudioUnitProperty_IsInterAppConnected: AudioUnitPropertyID = 101, kAudioUnitProperty_PeerURL: AudioUnitPropertyID = 102

private struct Kind { let type: AudioFileTypeID, name: String, extensions: [String], mime: [String], uti: [String], writes: Bool }
private let kinds: [Kind] = [
  .init(type: kAudioFileWAVEType, name: "WAVE", extensions: ["wav", "wave"], mime: ["audio/wav", "audio/x-wav", "audio/vnd.wave", "audio/wave"], uti: ["com.microsoft.waveform-audio"], writes: true),
  .init(type: kAudioFileAIFFType, name: "AIFF", extensions: ["aif", "aiff"], mime: ["audio/aiff", "audio/x-aiff"], uti: ["public.aiff-audio"], writes: true),
  .init(type: kAudioFileAIFCType, name: "AIFC", extensions: ["aifc", "aiff", "aif"], mime: ["audio/aiff", "audio/x-aiff"], uti: ["public.aifc-audio"], writes: true),
  .init(type: kAudioFileCAFType, name: "CAF", extensions: ["caf"], mime: ["audio/x-caf"], uti: ["com.apple.coreaudio-format"], writes: true),
  .init(type: kAudioFileMP3Type, name: "MPEG Layer 3", extensions: ["mp3", "mpga"], mime: ["audio/mpeg", "audio/mp3", "audio/x-mp3", "audio/x-mpeg", "audio/mpeg3", "audio/x-mpeg3", "audio/mpg", "audio/x-mpg"], uti: ["public.mp3"], writes: false),
  .init(type: kAudioFileM4AType, name: "Apple MPEG-4 Audio", extensions: ["m4a", "m4r"], mime: ["audio/x-m4a", "audio/m4a", "audio/mp4"], uti: ["com.apple.m4a-audio"], writes: true),
  .init(type: kAudioFileMPEG4Type, name: "MPEG-4 Audio", extensions: ["mp4", "mpg4"], mime: ["audio/mp4", "video/mp4"], uti: ["public.mpeg-4-audio", "public.mpeg-4"], writes: true),
  .init(type: kAudioFileAAC_ADTSType, name: "AAC ADTS", extensions: ["aac", "adts"], mime: ["audio/aac", "audio/x-aac", "audio/aacp"], uti: ["public.aac-audio"], writes: true),
  .init(type: kAudioFileFLACType, name: "FLAC", extensions: ["flac"], mime: ["audio/flac", "audio/x-flac"], uti: ["org.xiph.flac"], writes: true)]

private enum Answer { case codes([UInt32]), list([String]), text(String) }
private func answer(_ property: AudioFilePropertyID, _ size: UInt32, _ specifier: UnsafeMutableRawPointer?) -> Answer? {
  func type() -> Kind? { guard size >= 4, let specifier else { return nil }; let t = specifier.loadUnaligned(as: UInt32.self); return kinds.first { $0.type == t } }
  func name() -> String { guard size >= 8, let p = specifier?.loadUnaligned(as: UnsafeRawPointer?.self) else { return "" }; return "\(Unmanaged<NSString>.fromOpaque(p).takeUnretainedValue())".lowercased() }
  switch property {
  case kAudioFileGlobalInfo_ReadableTypes: return .codes(kinds.map(\.type))
  case kAudioFileGlobalInfo_WritableTypes: return .codes(kinds.filter(\.writes).map(\.type))
  case kAudioFileGlobalInfo_FileTypeName: return type().map { .text($0.name) }
  case kAudioFileGlobalInfo_AvailableFormatIDs:
    return type().map { switch $0.type {
      case kAudioFileMP3Type: .codes([kAudioFormatMPEGLayer3]); case kAudioFileAAC_ADTSType: .codes([kAudioFormatMPEG4AAC]); case kAudioFileFLACType: .codes([kAudioFormatFLAC])
      case kAudioFileM4AType, kAudioFileMPEG4Type: .codes([kAudioFormatMPEG4AAC, kAudioFormatAppleLossless]); case kAudioFileCAFType: .codes([kAudioFormatLinearPCM, kAudioFormatMPEG4AAC, kAudioFormatAppleLossless])
      default: .codes([kAudioFormatLinearPCM]) } }
  case kAudioFileGlobalInfo_AllExtensions: return .list(Set(kinds.flatMap(\.extensions)).sorted())
  case kAudioFileGlobalInfo_AllMIMETypes: return .list(Set(kinds.flatMap(\.mime)).sorted())
  case kAudioFileGlobalInfo_AllUTIs: return .list(Set(kinds.flatMap(\.uti)).sorted())
  case kAudioFileGlobalInfo_ExtensionsForType: return type().map { .list($0.extensions) }
  case kAudioFileGlobalInfo_MIMETypesForType: return type().map { .list($0.mime) }
  case kAudioFileGlobalInfo_UTIsForType: return type().map { .list($0.uti) }
  case kAudioFileGlobalInfo_TypesForExtension: let n = name(); return .codes(kinds.filter { $0.extensions.contains(n) }.map(\.type))
  case kAudioFileGlobalInfo_TypesForMIMEType: let n = name(); return .codes(kinds.filter { $0.mime.contains(n) }.map(\.type))
  case kAudioFileGlobalInfo_TypesForUTI: let n = name(); return .codes(kinds.filter { $0.uti.contains(n) }.map(\.type))
  default: return nil
  }
}

public func AudioFileGetGlobalInfoSize(_ property: AudioFilePropertyID, _ specifierSize: UInt32, _ specifier: UnsafeMutableRawPointer?, _ out: UnsafeMutablePointer<UInt32>) -> OSStatus {
  guard let answer = answer(property, specifierSize, specifier) else { return kAudioFileUnsupportedPropertyError }
  if case .codes(let all) = answer { out.pointee = UInt32(all.count * 4) } else { out.pointee = 8 }
  return noErr
}
public func AudioFileGetGlobalInfo(_ property: AudioFilePropertyID, _ specifierSize: UInt32, _ specifier: UnsafeMutableRawPointer?, _ size: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer) -> OSStatus {
  guard let answer = answer(property, specifierSize, specifier) else { return kAudioFileUnsupportedPropertyError }
  let object: AnyObject
  switch answer {
  case .codes(let all):
    let n = min(all.count * 4, Int(size.pointee)); all.withUnsafeBytes { if n > 0 { out.copyMemory(from: $0.baseAddress!, byteCount: n) } }; size.pointee = UInt32(n); return noErr
  case .list(let all): object = all.map { $0 as NSString } as NSArray
  case .text(let text): object = text as NSString
  }
  guard size.pointee >= 8 else { return kAudioFileBadPropertySizeError }
  out.storeBytes(of: Unmanaged.passRetained(object).toOpaque(), as: UnsafeMutableRawPointer.self); size.pointee = 8; return noErr
}
