// The old names for file types. On Apple's systems MobileCoreServices is another name for the same module.
@_exported import CoreFoundation
@_exported import UniformTypeIdentifiers
import Foundation

public var kUTTagClassFilenameExtension: CFString { "public.filename-extension" as NSString }
public var kUTTagClassMIMEType: CFString { "public.mime-type" as NSString }
public var kUTTypeItem: CFString { "public.item" as NSString }
public var kUTTypeContent: CFString { "public.content" as NSString }
public var kUTTypeData: CFString { "public.data" as NSString }
public var kUTTypeText: CFString { "public.text" as NSString }
public var kUTTypePlainText: CFString { "public.plain-text" as NSString }
public var kUTTypeUTF8PlainText: CFString { "public.utf8-plain-text" as NSString }
public var kUTTypeRTF: CFString { "public.rtf" as NSString }
public var kUTTypeHTML: CFString { "public.html" as NSString }
public var kUTTypeXML: CFString { "public.xml" as NSString }
public var kUTTypeJSON: CFString { "public.json" as NSString }
public var kUTTypePropertyList: CFString { "com.apple.property-list" as NSString }
public var kUTTypeURL: CFString { "public.url" as NSString }
public var kUTTypeFileURL: CFString { "public.file-url" as NSString }
public var kUTTypeFolder: CFString { "public.folder" as NSString }
public var kUTTypeDirectory: CFString { "public.directory" as NSString }
public var kUTTypeImage: CFString { "public.image" as NSString }
public var kUTTypePNG: CFString { "public.png" as NSString }
public var kUTTypeJPEG: CFString { "public.jpeg" as NSString }
public var kUTTypeGIF: CFString { "com.compuserve.gif" as NSString }
public var kUTTypeTIFF: CFString { "public.tiff" as NSString }
public var kUTTypeBMP: CFString { "com.microsoft.bmp" as NSString }
public var kUTTypeICO: CFString { "com.microsoft.ico" as NSString }
public var kUTTypeScalableVectorGraphics: CFString { "public.svg-image" as NSString }
public var kUTTypeLivePhoto: CFString { "com.apple.live-photo" as NSString }
public var kUTTypePDF: CFString { "com.adobe.pdf" as NSString }
public var kUTTypeAudiovisualContent: CFString { "public.audiovisual-content" as NSString }
public var kUTTypeMovie: CFString { "public.movie" as NSString }
public var kUTTypeVideo: CFString { "public.video" as NSString }
public var kUTTypeAudio: CFString { "public.audio" as NSString }
public var kUTTypeQuickTimeMovie: CFString { "com.apple.quicktime-movie" as NSString }
public var kUTTypeMPEG: CFString { "public.mpeg" as NSString }
public var kUTTypeMPEG4: CFString { "public.mpeg-4" as NSString }
public var kUTTypeMPEG4Audio: CFString { "public.mpeg-4-audio" as NSString }
public var kUTTypeMP3: CFString { "public.mp3" as NSString }
public var kUTTypeWaveformAudio: CFString { "com.microsoft.waveform-audio" as NSString }
public var kUTTypeArchive: CFString { "public.archive" as NSString }
public var kUTTypeZipArchive: CFString { "public.zip-archive" as NSString }
public var kUTTypeVCard: CFString { "public.vcard" as NSString }
public var kUTTypeCalendarEvent: CFString { "public.calendar-event" as NSString }

private func tag(_ name: CFString) -> UTTagClass { UTTagClass(rawValue: String(describing: name)) }
public func UTTypeCreatePreferredIdentifierForTag(_ tagClass: CFString, _ text: CFString, _ parent: CFString?) -> Unmanaged<CFString>? {
  let parent = parent.flatMap { UTType(String(describing: $0)) }
  return UTType(tag: String(describing: text), tagClass: tag(tagClass), conformingTo: parent).map { .passRetained($0.identifier as NSString) }
}
public func UTTypeCopyPreferredTagWithClass(_ type: CFString, _ tagClass: CFString) -> Unmanaged<CFString>? {
  UTType(String(describing: type))?.tags[tag(tagClass)]?.first.map { .passRetained($0 as NSString) }
}
public func UTTypeConformsTo(_ type: CFString, _ parent: CFString) -> Bool {
  guard let type = UTType(String(describing: type)), let parent = UTType(String(describing: parent)) else { return false }
  return type.conforms(to: parent)
}
public func UTTypeEqual(_ a: CFString, _ b: CFString) -> Bool { String(describing: a).lowercased() == String(describing: b).lowercased() }
