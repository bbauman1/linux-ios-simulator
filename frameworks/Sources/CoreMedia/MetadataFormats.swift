import CoreFoundation
import Foundation

// What a track of notes with times holds: each kind of note by its name and the kind of its value

public typealias CMMetadataFormatType = FourCharCode
public let kCMMetadataFormatType_ICY: CMMetadataFormatType = 0x6963_7920, kCMMetadataFormatType_ID3: CMMetadataFormatType = 0x6964_3320, kCMMetadataFormatType_Boxed: CMMetadataFormatType = 0x6D65_6278, kCMMetadataFormatType_EMSG: CMMetadataFormatType = 0x656D_7367

private let notes = "TimedNotes"
extension CMFormatDescription {
  /// Name and kind of value, by Core Media's keys for them
  fileprivate var specifications: [[String: Any]] { (facts[notes] as? NSArray)?.compactMap { $0 as? [String: Any] } ?? [] }
  fileprivate static func holding(_ list: [[String: Any]], _ type: CMMetadataFormatType) -> CMFormatDescription { CMFormatDescription(_mediaType: .metadata, subType: .init(rawValue: type), facts: [notes: list as NSArray]) }
}
public func CMMetadataFormatDescriptionCreateWithMetadataSpecifications(allocator: CFAllocator?, metadataType: CMMetadataFormatType, metadataSpecifications: CFArray, formatDescriptionOut: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus {
  let list = (metadataSpecifications as NSArray).compactMap { $0 as? [String: Any] }, id = kCMMetadataFormatDescriptionMetadataSpecificationKey_Identifier as String, kind = kCMMetadataFormatDescriptionMetadataSpecificationKey_DataType as String
  guard !list.isEmpty, list.allSatisfy({ $0[id] is String && $0[kind] is String }) else { return kCMFormatDescriptionError_InvalidParameter }
  formatDescriptionOut.pointee = .holding(list, metadataType); return noErr
}
public func CMMetadataFormatDescriptionCreateWithMetadataFormatDescriptionAndMetadataSpecifications(allocator: CFAllocator?, sourceDescription: CMMetadataFormatDescription, metadataSpecifications: CFArray, formatDescriptionOut: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus {
  CMMetadataFormatDescriptionCreateWithMetadataSpecifications(allocator: allocator, metadataType: sourceDescription.mediaSubType.rawValue, metadataSpecifications: (sourceDescription.specifications + (metadataSpecifications as NSArray).compactMap { $0 as? [String: Any] }) as NSArray as CFArray, formatDescriptionOut: formatDescriptionOut)
}
public func CMMetadataFormatDescriptionCreateByMergingMetadataFormatDescriptions(allocator: CFAllocator?, sourceDescription: CMMetadataFormatDescription, otherSourceDescription: CMMetadataFormatDescription, formatDescriptionOut: UnsafeMutablePointer<CMMetadataFormatDescription?>) -> OSStatus {
  formatDescriptionOut.pointee = .holding(sourceDescription.specifications + otherSourceDescription.specifications, sourceDescription.mediaSubType.rawValue); return noErr
}
public func CMMetadataFormatDescriptionGetIdentifiers(_ desc: CMMetadataFormatDescription) -> CFArray? {
  desc.specifications.compactMap { $0[kCMMetadataFormatDescriptionMetadataSpecificationKey_Identifier as String] as? String } as NSArray as CFArray
}
