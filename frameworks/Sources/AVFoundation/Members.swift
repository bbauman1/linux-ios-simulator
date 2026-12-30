// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
@_exported import Foundation
import FoundationNetworking
@_exported import SwiftUI
@_exported import CoreGraphics
import CoreVideo
import CoreMedia
import CoreAudioTypes
import UniformTypeIdentifiers
@_exported import simd
import CoreImage
import Contacts
import CoreFoundation
import ImageIO
import FoundationAdditions

extension AVAsset {
  public var referenceRestrictions: AVAssetReferenceRestrictions { get { _simKept(self, "referenceRestrictions") ?? [] } set { _simKeep(self, "referenceRestrictions", newValue) } }
  public var minimumTimeOffsetFromLive: CMTime { get { _simKept(self, "minimumTimeOffsetFromLive") ?? .invalid } set { _simKeep(self, "minimumTimeOffsetFromLive", newValue) } }
  public var trackGroups: [AVAssetTrackGroup] { get { _simKept(self, "trackGroups") ?? [] } set { _simKeep(self, "trackGroups", newValue) } }
  public var availableMetadataFormats: [AVMetadataFormat] { get { _simKept(self, "availableMetadataFormats") ?? [] } set { _simKeep(self, "availableMetadataFormats", newValue) } }
  public var lyrics: String? { get { _simKept(self, "lyrics") ?? nil } set { _simKeep(self, "lyrics", newValue) } }
  public var isCompatibleWithAirPlayVideo: Bool { get { _simKept(self, "isCompatibleWithAirPlayVideo") ?? false } set { _simKeep(self, "isCompatibleWithAirPlayVideo", newValue) } }
  public var isCompatibleWithSavedPhotosAlbum: Bool { get { _simKept(self, "isCompatibleWithSavedPhotosAlbum") ?? false } set { _simKeep(self, "isCompatibleWithSavedPhotosAlbum", newValue) } }
  public var preferredDisplayCriteria: AVDisplayCriteria { get { _simKept(self, "preferredDisplayCriteria") ?? _missing() } set { _simKeep(self, "preferredDisplayCriteria", newValue) } }
  public var preferredMediaSelection: AVMediaSelection { get { _simKept(self, "preferredMediaSelection") ?? _missing() } set { _simKeep(self, "preferredMediaSelection", newValue) } }
  public var allMediaSelections: [AVMediaSelection] { get { _simKept(self, "allMediaSelections") ?? [] } set { _simKeep(self, "allMediaSelections", newValue) } }
  public var availableMediaCharacteristicsWithMediaSelectionOptions: [AVMediaCharacteristic] { get { _simKept(self, "availableMediaCharacteristicsWithMediaSelectionOptions") ?? [] } set { _simKeep(self, "availableMediaCharacteristicsWithMediaSelectionOptions", newValue) } }
  public var availableChapterLocales: [Locale] { get { _simKept(self, "availableChapterLocales") ?? [] } set { _simKeep(self, "availableChapterLocales", newValue) } }
  public var canContainFragments: Bool { get { _simKept(self, "canContainFragments") ?? false } set { _simKeep(self, "canContainFragments", newValue) } }
  public var containsFragments: Bool { get { _simKept(self, "containsFragments") ?? false } set { _simKeep(self, "containsFragments", newValue) } }
  public var overallDurationHint: CMTime { get { _simKept(self, "overallDurationHint") ?? .invalid } set { _simKeep(self, "overallDurationHint", newValue) } }
  public var naturalSize: CGSize { get { _simKept(self, "naturalSize") ?? .zero } set { _simKeep(self, "naturalSize", newValue) } }
}
extension AVURLAsset {
  public var mayRequireContentKeysForMediaDataProcessing: Bool { get { _simKept(self, "mayRequireContentKeysForMediaDataProcessing") ?? false } set { _simKeep(self, "mayRequireContentKeysForMediaDataProcessing", newValue) } }
  public var variants: [AVAssetVariant] { get { _simKept(self, "variants") ?? [] } set { _simKeep(self, "variants", newValue) } }
  public var httpSessionIdentifier: UUID { get { _simKept(self, "httpSessionIdentifier") ?? UUID() } set { _simKeep(self, "httpSessionIdentifier", newValue) } }
  public var mediaExtensionProperties: AVMediaExtensionProperties? { get { _simKept(self, "mediaExtensionProperties") ?? nil } set { _simKeep(self, "mediaExtensionProperties", newValue) } }
  public static func setUpConnection(for a: URL, options: [String : Any]? = nil, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public static func setUpConnection(for a: URL, options: [String : Any]? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setUpConnection(for: a, options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension AVAssetTrack {
  public var isDecodable: Bool { get { _simKept(self, "isDecodable") ?? false } set { _simKeep(self, "isDecodable", newValue) } }
  public var isSelfContained: Bool { get { _simKept(self, "isSelfContained") ?? false } set { _simKeep(self, "isSelfContained", newValue) } }
  public var totalSampleDataLength: Int64 { get { _simKept(self, "totalSampleDataLength") ?? 0 } set { _simKeep(self, "totalSampleDataLength", newValue) } }
  public var naturalTimeScale: CMTimeScale { get { _simKept(self, "naturalTimeScale") ?? _missing() } set { _simKeep(self, "naturalTimeScale", newValue) } }
  public var extendedLanguageTag: String? { get { _simKept(self, "extendedLanguageTag") ?? nil } set { _simKeep(self, "extendedLanguageTag", newValue) } }
  public var preferredVolume: Float { get { _simKept(self, "preferredVolume") ?? 0 } set { _simKeep(self, "preferredVolume", newValue) } }
  public var hasAudioSampleDependencies: Bool { get { _simKept(self, "hasAudioSampleDependencies") ?? false } set { _simKeep(self, "hasAudioSampleDependencies", newValue) } }
  public var requiresFrameReordering: Bool { get { _simKept(self, "requiresFrameReordering") ?? false } set { _simKeep(self, "requiresFrameReordering", newValue) } }
  public var commonMetadata: [AVMetadataItem] { get { _simKept(self, "commonMetadata") ?? [] } set { _simKeep(self, "commonMetadata", newValue) } }
  public var availableMetadataFormats: [AVMetadataFormat] { get { _simKept(self, "availableMetadataFormats") ?? [] } set { _simKeep(self, "availableMetadataFormats", newValue) } }
  public var segments: [AVAssetTrackSegment] { get { _simKept(self, "segments") ?? [] } set { _simKeep(self, "segments", newValue) } }
  public var canProvideSampleCursors: Bool { get { _simKept(self, "canProvideSampleCursors") ?? false } set { _simKeep(self, "canProvideSampleCursors", newValue) } }
}
extension AVMetadataItem {
}
extension AVMutableMetadataItem {
}
extension AVMetadataIdentifier {
  public static let commonIdentifierAccessibilityDescription = AVMetadataIdentifier(rawValue: "commonIdentifierAccessibilityDescription")
  public static let commonIdentifierAssetIdentifier = AVMetadataIdentifier(rawValue: "commonIdentifierAssetIdentifier")
  public static let commonIdentifierAuthor = AVMetadataIdentifier(rawValue: "commonIdentifierAuthor")
  public static let commonIdentifierContributor = AVMetadataIdentifier(rawValue: "commonIdentifierContributor")
  public static let commonIdentifierCopyrights = AVMetadataIdentifier(rawValue: "commonIdentifierCopyrights")
  public static let commonIdentifierCreator = AVMetadataIdentifier(rawValue: "commonIdentifierCreator")
  public static let commonIdentifierFormat = AVMetadataIdentifier(rawValue: "commonIdentifierFormat")
  public static let commonIdentifierLanguage = AVMetadataIdentifier(rawValue: "commonIdentifierLanguage")
  public static let commonIdentifierLastModifiedDate = AVMetadataIdentifier(rawValue: "commonIdentifierLastModifiedDate")
  public static let commonIdentifierLocation = AVMetadataIdentifier(rawValue: "commonIdentifierLocation")
  public static let commonIdentifierMake = AVMetadataIdentifier(rawValue: "commonIdentifierMake")
  public static let commonIdentifierModel = AVMetadataIdentifier(rawValue: "commonIdentifierModel")
  public static let commonIdentifierPublisher = AVMetadataIdentifier(rawValue: "commonIdentifierPublisher")
  public static let commonIdentifierRelation = AVMetadataIdentifier(rawValue: "commonIdentifierRelation")
  public static let commonIdentifierSoftware = AVMetadataIdentifier(rawValue: "commonIdentifierSoftware")
  public static let commonIdentifierSource = AVMetadataIdentifier(rawValue: "commonIdentifierSource")
  public static let commonIdentifierSubject = AVMetadataIdentifier(rawValue: "commonIdentifierSubject")
  public static let commonIdentifierType = AVMetadataIdentifier(rawValue: "commonIdentifierType")
  public static let iTunesMetadataAccountKind = AVMetadataIdentifier(rawValue: "iTunesMetadataAccountKind")
  public static let iTunesMetadataAcknowledgement = AVMetadataIdentifier(rawValue: "iTunesMetadataAcknowledgement")
  public static let iTunesMetadataAlbum = AVMetadataIdentifier(rawValue: "iTunesMetadataAlbum")
  public static let iTunesMetadataAlbumArtist = AVMetadataIdentifier(rawValue: "iTunesMetadataAlbumArtist")
  public static let iTunesMetadataAppleID = AVMetadataIdentifier(rawValue: "iTunesMetadataAppleID")
  public static let iTunesMetadataArranger = AVMetadataIdentifier(rawValue: "iTunesMetadataArranger")
  public static let iTunesMetadataArtDirector = AVMetadataIdentifier(rawValue: "iTunesMetadataArtDirector")
  public static let iTunesMetadataArtist = AVMetadataIdentifier(rawValue: "iTunesMetadataArtist")
  public static let iTunesMetadataArtistID = AVMetadataIdentifier(rawValue: "iTunesMetadataArtistID")
  public static let iTunesMetadataAuthor = AVMetadataIdentifier(rawValue: "iTunesMetadataAuthor")
  public static let iTunesMetadataBeatsPerMin = AVMetadataIdentifier(rawValue: "iTunesMetadataBeatsPerMin")
  public static let iTunesMetadataComposer = AVMetadataIdentifier(rawValue: "iTunesMetadataComposer")
  public static let iTunesMetadataConductor = AVMetadataIdentifier(rawValue: "iTunesMetadataConductor")
  public static let iTunesMetadataContentRating = AVMetadataIdentifier(rawValue: "iTunesMetadataContentRating")
  public static let iTunesMetadataCopyright = AVMetadataIdentifier(rawValue: "iTunesMetadataCopyright")
  public static let iTunesMetadataCoverArt = AVMetadataIdentifier(rawValue: "iTunesMetadataCoverArt")
  public static let iTunesMetadataCredits = AVMetadataIdentifier(rawValue: "iTunesMetadataCredits")
  public static let iTunesMetadataDescription = AVMetadataIdentifier(rawValue: "iTunesMetadataDescription")
  public static let iTunesMetadataDirector = AVMetadataIdentifier(rawValue: "iTunesMetadataDirector")
  public static let iTunesMetadataDiscCompilation = AVMetadataIdentifier(rawValue: "iTunesMetadataDiscCompilation")
  public static let iTunesMetadataDiscNumber = AVMetadataIdentifier(rawValue: "iTunesMetadataDiscNumber")
  public static let iTunesMetadataEncodedBy = AVMetadataIdentifier(rawValue: "iTunesMetadataEncodedBy")
  public static let iTunesMetadataEncodingTool = AVMetadataIdentifier(rawValue: "iTunesMetadataEncodingTool")
  public static let iTunesMetadataEQ = AVMetadataIdentifier(rawValue: "iTunesMetadataEQ")
  public static let iTunesMetadataExecProducer = AVMetadataIdentifier(rawValue: "iTunesMetadataExecProducer")
  public static let iTunesMetadataGenreID = AVMetadataIdentifier(rawValue: "iTunesMetadataGenreID")
  public static let iTunesMetadataGrouping = AVMetadataIdentifier(rawValue: "iTunesMetadataGrouping")
  public static let iTunesMetadataLinerNotes = AVMetadataIdentifier(rawValue: "iTunesMetadataLinerNotes")
  public static let iTunesMetadataLyrics = AVMetadataIdentifier(rawValue: "iTunesMetadataLyrics")
  public static let iTunesMetadataOnlineExtras = AVMetadataIdentifier(rawValue: "iTunesMetadataOnlineExtras")
  public static let iTunesMetadataOriginalArtist = AVMetadataIdentifier(rawValue: "iTunesMetadataOriginalArtist")
  public static let iTunesMetadataPerformer = AVMetadataIdentifier(rawValue: "iTunesMetadataPerformer")
  public static let iTunesMetadataPhonogramRights = AVMetadataIdentifier(rawValue: "iTunesMetadataPhonogramRights")
  public static let iTunesMetadataPlaylistID = AVMetadataIdentifier(rawValue: "iTunesMetadataPlaylistID")
  public static let iTunesMetadataPredefinedGenre = AVMetadataIdentifier(rawValue: "iTunesMetadataPredefinedGenre")
  public static let iTunesMetadataProducer = AVMetadataIdentifier(rawValue: "iTunesMetadataProducer")
  public static let iTunesMetadataPublisher = AVMetadataIdentifier(rawValue: "iTunesMetadataPublisher")
  public static let iTunesMetadataRecordCompany = AVMetadataIdentifier(rawValue: "iTunesMetadataRecordCompany")
  public static let iTunesMetadataReleaseDate = AVMetadataIdentifier(rawValue: "iTunesMetadataReleaseDate")
  public static let iTunesMetadataSoloist = AVMetadataIdentifier(rawValue: "iTunesMetadataSoloist")
  public static let iTunesMetadataSongID = AVMetadataIdentifier(rawValue: "iTunesMetadataSongID")
  public static let iTunesMetadataSongName = AVMetadataIdentifier(rawValue: "iTunesMetadataSongName")
  public static let iTunesMetadataSoundEngineer = AVMetadataIdentifier(rawValue: "iTunesMetadataSoundEngineer")
  public static let iTunesMetadataThanks = AVMetadataIdentifier(rawValue: "iTunesMetadataThanks")
  public static let iTunesMetadataTrackNumber = AVMetadataIdentifier(rawValue: "iTunesMetadataTrackNumber")
  public static let iTunesMetadataUserComment = AVMetadataIdentifier(rawValue: "iTunesMetadataUserComment")
  public static let iTunesMetadataUserGenre = AVMetadataIdentifier(rawValue: "iTunesMetadataUserGenre")
  public static let quickTimeMetadataAIMEData = AVMetadataIdentifier(rawValue: "quickTimeMetadataAIMEData")
  public static let quickTimeMetadataAccessibilityDescription = AVMetadataIdentifier(rawValue: "quickTimeMetadataAccessibilityDescription")
  public static let quickTimeMetadataAlbum = AVMetadataIdentifier(rawValue: "quickTimeMetadataAlbum")
  public static let quickTimeMetadataArranger = AVMetadataIdentifier(rawValue: "quickTimeMetadataArranger")
  public static let quickTimeMetadataArtist = AVMetadataIdentifier(rawValue: "quickTimeMetadataArtist")
  public static let quickTimeMetadataArtwork = AVMetadataIdentifier(rawValue: "quickTimeMetadataArtwork")
  public static let quickTimeMetadataAuthor = AVMetadataIdentifier(rawValue: "quickTimeMetadataAuthor")
  public static let quickTimeMetadataAutoLivePhoto = AVMetadataIdentifier(rawValue: "quickTimeMetadataAutoLivePhoto")
  public static let quickTimeMetadataCameraFocalLength35mmEquivalent = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraFocalLength35mmEquivalent")
  public static let quickTimeMetadataCameraFrameReadoutTime = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraFrameReadoutTime")
  public static let quickTimeMetadataCameraISOSensitivity = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraISOSensitivity")
  public static let quickTimeMetadataCameraIdentifier = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraIdentifier")
  public static let quickTimeMetadataCameraLensIrisFNumber = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraLensIrisFNumber")
  public static let quickTimeMetadataCameraLensModel = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraLensModel")
  public static let quickTimeMetadataCameraShutterSpeedAngle = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraShutterSpeedAngle")
  public static let quickTimeMetadataCameraShutterSpeedTime = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraShutterSpeedTime")
  public static let quickTimeMetadataCameraWhiteBalance = AVMetadataIdentifier(rawValue: "quickTimeMetadataCameraWhiteBalance")
  public static let quickTimeMetadataCinematicVideoIntent = AVMetadataIdentifier(rawValue: "quickTimeMetadataCinematicVideoIntent")
  public static let quickTimeMetadataCollectionUser = AVMetadataIdentifier(rawValue: "quickTimeMetadataCollectionUser")
  public static let quickTimeMetadataComment = AVMetadataIdentifier(rawValue: "quickTimeMetadataComment")
  public static let quickTimeMetadataComposer = AVMetadataIdentifier(rawValue: "quickTimeMetadataComposer")
  public static let quickTimeMetadataContentIdentifier = AVMetadataIdentifier(rawValue: "quickTimeMetadataContentIdentifier")
  public static let quickTimeMetadataCopyright = AVMetadataIdentifier(rawValue: "quickTimeMetadataCopyright")
  public static let quickTimeMetadataCreationDate = AVMetadataIdentifier(rawValue: "quickTimeMetadataCreationDate")
  public static let quickTimeMetadataCredits = AVMetadataIdentifier(rawValue: "quickTimeMetadataCredits")
  public static let quickTimeMetadataDescription = AVMetadataIdentifier(rawValue: "quickTimeMetadataDescription")
  public static let quickTimeMetadataDetectedCatBody = AVMetadataIdentifier(rawValue: "quickTimeMetadataDetectedCatBody")
  public static let quickTimeMetadataDetectedDogBody = AVMetadataIdentifier(rawValue: "quickTimeMetadataDetectedDogBody")
  public static let quickTimeMetadataDetectedFace = AVMetadataIdentifier(rawValue: "quickTimeMetadataDetectedFace")
  public static let quickTimeMetadataDetectedHumanBody = AVMetadataIdentifier(rawValue: "quickTimeMetadataDetectedHumanBody")
  public static let quickTimeMetadataDetectedSalientObject = AVMetadataIdentifier(rawValue: "quickTimeMetadataDetectedSalientObject")
  public static let quickTimeMetadataDirectionFacing = AVMetadataIdentifier(rawValue: "quickTimeMetadataDirectionFacing")
  public static let quickTimeMetadataDirectionMotion = AVMetadataIdentifier(rawValue: "quickTimeMetadataDirectionMotion")
  public static let quickTimeMetadataDirector = AVMetadataIdentifier(rawValue: "quickTimeMetadataDirector")
  public static let quickTimeMetadataDisplayName = AVMetadataIdentifier(rawValue: "quickTimeMetadataDisplayName")
  public static let quickTimeMetadataEncodedBy = AVMetadataIdentifier(rawValue: "quickTimeMetadataEncodedBy")
  public static let quickTimeMetadataFullFrameRatePlaybackIntent = AVMetadataIdentifier(rawValue: "quickTimeMetadataFullFrameRatePlaybackIntent")
  public static let quickTimeMetadataInformation = AVMetadataIdentifier(rawValue: "quickTimeMetadataInformation")
  public static let quickTimeMetadataIsMontage = AVMetadataIdentifier(rawValue: "quickTimeMetadataIsMontage")
  public static let quickTimeMetadataKeywords = AVMetadataIdentifier(rawValue: "quickTimeMetadataKeywords")
  public static let quickTimeMetadataLivePhotoVitalityScore = AVMetadataIdentifier(rawValue: "quickTimeMetadataLivePhotoVitalityScore")
  public static let quickTimeMetadataLivePhotoVitalityScoringVersion = AVMetadataIdentifier(rawValue: "quickTimeMetadataLivePhotoVitalityScoringVersion")
  public static let quickTimeMetadataLocationBody = AVMetadataIdentifier(rawValue: "quickTimeMetadataLocationBody")
  public static let quickTimeMetadataLocationDate = AVMetadataIdentifier(rawValue: "quickTimeMetadataLocationDate")
  public static let quickTimeMetadataLocationHorizontalAccuracyInMeters = AVMetadataIdentifier(rawValue: "quickTimeMetadataLocationHorizontalAccuracyInMeters")
  public static let quickTimeMetadataLocationName = AVMetadataIdentifier(rawValue: "quickTimeMetadataLocationName")
  public static let quickTimeMetadataLocationNote = AVMetadataIdentifier(rawValue: "quickTimeMetadataLocationNote")
  public static let quickTimeMetadataLocationRole = AVMetadataIdentifier(rawValue: "quickTimeMetadataLocationRole")
  public static let quickTimeMetadataMake = AVMetadataIdentifier(rawValue: "quickTimeMetadataMake")
  public static let quickTimeMetadataModel = AVMetadataIdentifier(rawValue: "quickTimeMetadataModel")
  public static let quickTimeMetadataOriginalArtist = AVMetadataIdentifier(rawValue: "quickTimeMetadataOriginalArtist")
  public static let quickTimeMetadataPerformer = AVMetadataIdentifier(rawValue: "quickTimeMetadataPerformer")
  public static let quickTimeMetadataPhonogramRights = AVMetadataIdentifier(rawValue: "quickTimeMetadataPhonogramRights")
  public static let quickTimeMetadataPreferredAffineTransform = AVMetadataIdentifier(rawValue: "quickTimeMetadataPreferredAffineTransform")
  public static let quickTimeMetadataPresentationImmersiveMedia = AVMetadataIdentifier(rawValue: "quickTimeMetadataPresentationImmersiveMedia")
  public static let quickTimeMetadataProducer = AVMetadataIdentifier(rawValue: "quickTimeMetadataProducer")
  public static let quickTimeMetadataPublisher = AVMetadataIdentifier(rawValue: "quickTimeMetadataPublisher")
  public static let quickTimeMetadataRatingUser = AVMetadataIdentifier(rawValue: "quickTimeMetadataRatingUser")
  public static let quickTimeMetadataSoftware = AVMetadataIdentifier(rawValue: "quickTimeMetadataSoftware")
  public static let quickTimeMetadataSpatialOverCaptureQualityScore = AVMetadataIdentifier(rawValue: "quickTimeMetadataSpatialOverCaptureQualityScore")
  public static let quickTimeMetadataSpatialOverCaptureQualityScoringVersion = AVMetadataIdentifier(rawValue: "quickTimeMetadataSpatialOverCaptureQualityScoringVersion")
  public static let quickTimeMetadataTitle = AVMetadataIdentifier(rawValue: "quickTimeMetadataTitle")
  public static let quickTimeMetadataVideoOrientation = AVMetadataIdentifier(rawValue: "quickTimeMetadataVideoOrientation")
  public static let quickTimeMetadataWhiteBalanceByCCTColorMatrices = AVMetadataIdentifier(rawValue: "quickTimeMetadataWhiteBalanceByCCTColorMatrices")
  public static let quickTimeMetadataWhiteBalanceByCCTWhiteBalanceFactors = AVMetadataIdentifier(rawValue: "quickTimeMetadataWhiteBalanceByCCTWhiteBalanceFactors")
  public static let quickTimeMetadataYear = AVMetadataIdentifier(rawValue: "quickTimeMetadataYear")
  public static let quickTimeMetadataiXML = AVMetadataIdentifier(rawValue: "quickTimeMetadataiXML")
  public static let quickTimeUserDataAccessibilityDescription = AVMetadataIdentifier(rawValue: "quickTimeUserDataAccessibilityDescription")
  public static let quickTimeUserDataAlbum = AVMetadataIdentifier(rawValue: "quickTimeUserDataAlbum")
  public static let quickTimeUserDataArranger = AVMetadataIdentifier(rawValue: "quickTimeUserDataArranger")
  public static let quickTimeUserDataArtist = AVMetadataIdentifier(rawValue: "quickTimeUserDataArtist")
  public static let quickTimeUserDataAuthor = AVMetadataIdentifier(rawValue: "quickTimeUserDataAuthor")
  public static let quickTimeUserDataChapter = AVMetadataIdentifier(rawValue: "quickTimeUserDataChapter")
  public static let quickTimeUserDataComment = AVMetadataIdentifier(rawValue: "quickTimeUserDataComment")
  public static let quickTimeUserDataComposer = AVMetadataIdentifier(rawValue: "quickTimeUserDataComposer")
  public static let quickTimeUserDataCopyright = AVMetadataIdentifier(rawValue: "quickTimeUserDataCopyright")
  public static let quickTimeUserDataCreationDate = AVMetadataIdentifier(rawValue: "quickTimeUserDataCreationDate")
  public static let quickTimeUserDataCredits = AVMetadataIdentifier(rawValue: "quickTimeUserDataCredits")
  public static let quickTimeUserDataDescription = AVMetadataIdentifier(rawValue: "quickTimeUserDataDescription")
  public static let quickTimeUserDataDirector = AVMetadataIdentifier(rawValue: "quickTimeUserDataDirector")
  public static let quickTimeUserDataDisclaimer = AVMetadataIdentifier(rawValue: "quickTimeUserDataDisclaimer")
  public static let quickTimeUserDataEncodedBy = AVMetadataIdentifier(rawValue: "quickTimeUserDataEncodedBy")
  public static let quickTimeUserDataFullName = AVMetadataIdentifier(rawValue: "quickTimeUserDataFullName")
  public static let quickTimeUserDataGenre = AVMetadataIdentifier(rawValue: "quickTimeUserDataGenre")
  public static let quickTimeUserDataHostComputer = AVMetadataIdentifier(rawValue: "quickTimeUserDataHostComputer")
  public static let quickTimeUserDataInformation = AVMetadataIdentifier(rawValue: "quickTimeUserDataInformation")
  public static let quickTimeUserDataKeywords = AVMetadataIdentifier(rawValue: "quickTimeUserDataKeywords")
  public static let quickTimeUserDataLocationISO6709 = AVMetadataIdentifier(rawValue: "quickTimeUserDataLocationISO6709")
  public static let quickTimeUserDataMake = AVMetadataIdentifier(rawValue: "quickTimeUserDataMake")
  public static let quickTimeUserDataModel = AVMetadataIdentifier(rawValue: "quickTimeUserDataModel")
  public static let quickTimeUserDataOriginalArtist = AVMetadataIdentifier(rawValue: "quickTimeUserDataOriginalArtist")
  public static let quickTimeUserDataOriginalFormat = AVMetadataIdentifier(rawValue: "quickTimeUserDataOriginalFormat")
  public static let quickTimeUserDataOriginalSource = AVMetadataIdentifier(rawValue: "quickTimeUserDataOriginalSource")
  public static let quickTimeUserDataPerformers = AVMetadataIdentifier(rawValue: "quickTimeUserDataPerformers")
  public static let quickTimeUserDataPhonogramRights = AVMetadataIdentifier(rawValue: "quickTimeUserDataPhonogramRights")
  public static let quickTimeUserDataProducer = AVMetadataIdentifier(rawValue: "quickTimeUserDataProducer")
  public static let quickTimeUserDataProduct = AVMetadataIdentifier(rawValue: "quickTimeUserDataProduct")
  public static let quickTimeUserDataPublisher = AVMetadataIdentifier(rawValue: "quickTimeUserDataPublisher")
  public static let quickTimeUserDataSoftware = AVMetadataIdentifier(rawValue: "quickTimeUserDataSoftware")
  public static let quickTimeUserDataSpecialPlaybackRequirements = AVMetadataIdentifier(rawValue: "quickTimeUserDataSpecialPlaybackRequirements")
  public static let quickTimeUserDataTaggedCharacteristic = AVMetadataIdentifier(rawValue: "quickTimeUserDataTaggedCharacteristic")
  public static let quickTimeUserDataTrackName = AVMetadataIdentifier(rawValue: "quickTimeUserDataTrackName")
  public static let quickTimeUserDataTrack = AVMetadataIdentifier(rawValue: "quickTimeUserDataTrack")
  public static let quickTimeUserDataURLLink = AVMetadataIdentifier(rawValue: "quickTimeUserDataURLLink")
  public static let quickTimeUserDataWarning = AVMetadataIdentifier(rawValue: "quickTimeUserDataWarning")
  public static let quickTimeUserDataWriter = AVMetadataIdentifier(rawValue: "quickTimeUserDataWriter")
  public static let id3MetadataAlbumSortOrder = AVMetadataIdentifier(rawValue: "id3MetadataAlbumSortOrder")
  public static let id3MetadataAlbumTitle = AVMetadataIdentifier(rawValue: "id3MetadataAlbumTitle")
  public static let id3MetadataAttachedPicture = AVMetadataIdentifier(rawValue: "id3MetadataAttachedPicture")
  public static let id3MetadataAudioEncryption = AVMetadataIdentifier(rawValue: "id3MetadataAudioEncryption")
  public static let id3MetadataAudioSeekPointIndex = AVMetadataIdentifier(rawValue: "id3MetadataAudioSeekPointIndex")
  public static let id3MetadataBand = AVMetadataIdentifier(rawValue: "id3MetadataBand")
  public static let id3MetadataBeatsPerMinute = AVMetadataIdentifier(rawValue: "id3MetadataBeatsPerMinute")
  public static let id3MetadataComments = AVMetadataIdentifier(rawValue: "id3MetadataComments")
  public static let id3MetadataCommercial = AVMetadataIdentifier(rawValue: "id3MetadataCommercial")
  public static let id3MetadataCommercialInformation = AVMetadataIdentifier(rawValue: "id3MetadataCommercialInformation")
  public static let id3MetadataComposer = AVMetadataIdentifier(rawValue: "id3MetadataComposer")
  public static let id3MetadataConductor = AVMetadataIdentifier(rawValue: "id3MetadataConductor")
  public static let id3MetadataContentGroupDescription = AVMetadataIdentifier(rawValue: "id3MetadataContentGroupDescription")
  public static let id3MetadataContentType = AVMetadataIdentifier(rawValue: "id3MetadataContentType")
  public static let id3MetadataCopyright = AVMetadataIdentifier(rawValue: "id3MetadataCopyright")
  public static let id3MetadataCopyrightInformation = AVMetadataIdentifier(rawValue: "id3MetadataCopyrightInformation")
  public static let id3MetadataDate = AVMetadataIdentifier(rawValue: "id3MetadataDate")
  public static let id3MetadataEncodedBy = AVMetadataIdentifier(rawValue: "id3MetadataEncodedBy")
  public static let id3MetadataEncodedWith = AVMetadataIdentifier(rawValue: "id3MetadataEncodedWith")
  public static let id3MetadataEncodingTime = AVMetadataIdentifier(rawValue: "id3MetadataEncodingTime")
  public static let id3MetadataEncryption = AVMetadataIdentifier(rawValue: "id3MetadataEncryption")
  public static let id3MetadataEqualization = AVMetadataIdentifier(rawValue: "id3MetadataEqualization")
  public static let id3MetadataEqualization2 = AVMetadataIdentifier(rawValue: "id3MetadataEqualization2")
  public static let id3MetadataEventTimingCodes = AVMetadataIdentifier(rawValue: "id3MetadataEventTimingCodes")
  public static let id3MetadataFileOwner = AVMetadataIdentifier(rawValue: "id3MetadataFileOwner")
  public static let id3MetadataFileType = AVMetadataIdentifier(rawValue: "id3MetadataFileType")
  public static let id3MetadataGeneralEncapsulatedObject = AVMetadataIdentifier(rawValue: "id3MetadataGeneralEncapsulatedObject")
  public static let id3MetadataGroupIdentifier = AVMetadataIdentifier(rawValue: "id3MetadataGroupIdentifier")
  public static let id3MetadataInitialKey = AVMetadataIdentifier(rawValue: "id3MetadataInitialKey")
  public static let id3MetadataInternationalStandardRecordingCode = AVMetadataIdentifier(rawValue: "id3MetadataInternationalStandardRecordingCode")
  public static let id3MetadataInternetRadioStationName = AVMetadataIdentifier(rawValue: "id3MetadataInternetRadioStationName")
  public static let id3MetadataInternetRadioStationOwner = AVMetadataIdentifier(rawValue: "id3MetadataInternetRadioStationOwner")
  public static let id3MetadataInvolvedPeopleList_v23 = AVMetadataIdentifier(rawValue: "id3MetadataInvolvedPeopleList_v23")
  public static let id3MetadataInvolvedPeopleList_v24 = AVMetadataIdentifier(rawValue: "id3MetadataInvolvedPeopleList_v24")
  public static let id3MetadataLanguage = AVMetadataIdentifier(rawValue: "id3MetadataLanguage")
  public static let id3MetadataLeadPerformer = AVMetadataIdentifier(rawValue: "id3MetadataLeadPerformer")
  public static let id3MetadataLength = AVMetadataIdentifier(rawValue: "id3MetadataLength")
  public static let id3MetadataLink = AVMetadataIdentifier(rawValue: "id3MetadataLink")
  public static let id3MetadataLyricist = AVMetadataIdentifier(rawValue: "id3MetadataLyricist")
  public static let id3MetadataMediaType = AVMetadataIdentifier(rawValue: "id3MetadataMediaType")
  public static let id3MetadataModifiedBy = AVMetadataIdentifier(rawValue: "id3MetadataModifiedBy")
  public static let id3MetadataMood = AVMetadataIdentifier(rawValue: "id3MetadataMood")
  public static let id3MetadataMPEGLocationLookupTable = AVMetadataIdentifier(rawValue: "id3MetadataMPEGLocationLookupTable")
  public static let id3MetadataMusicCDIdentifier = AVMetadataIdentifier(rawValue: "id3MetadataMusicCDIdentifier")
  public static let id3MetadataMusicianCreditsList = AVMetadataIdentifier(rawValue: "id3MetadataMusicianCreditsList")
  public static let id3MetadataOfficialArtistWebpage = AVMetadataIdentifier(rawValue: "id3MetadataOfficialArtistWebpage")
  public static let id3MetadataOfficialAudioFileWebpage = AVMetadataIdentifier(rawValue: "id3MetadataOfficialAudioFileWebpage")
  public static let id3MetadataOfficialAudioSourceWebpage = AVMetadataIdentifier(rawValue: "id3MetadataOfficialAudioSourceWebpage")
  public static let id3MetadataOfficialInternetRadioStationHomepage = AVMetadataIdentifier(rawValue: "id3MetadataOfficialInternetRadioStationHomepage")
  public static let id3MetadataOfficialPublisherWebpage = AVMetadataIdentifier(rawValue: "id3MetadataOfficialPublisherWebpage")
  public static let id3MetadataOriginalAlbumTitle = AVMetadataIdentifier(rawValue: "id3MetadataOriginalAlbumTitle")
  public static let id3MetadataOriginalArtist = AVMetadataIdentifier(rawValue: "id3MetadataOriginalArtist")
  public static let id3MetadataOriginalFilename = AVMetadataIdentifier(rawValue: "id3MetadataOriginalFilename")
  public static let id3MetadataOriginalLyricist = AVMetadataIdentifier(rawValue: "id3MetadataOriginalLyricist")
  public static let id3MetadataOriginalReleaseTime = AVMetadataIdentifier(rawValue: "id3MetadataOriginalReleaseTime")
  public static let id3MetadataOriginalReleaseYear = AVMetadataIdentifier(rawValue: "id3MetadataOriginalReleaseYear")
  public static let id3MetadataOwnership = AVMetadataIdentifier(rawValue: "id3MetadataOwnership")
  public static let id3MetadataPartOfASet = AVMetadataIdentifier(rawValue: "id3MetadataPartOfASet")
  public static let id3MetadataPayment = AVMetadataIdentifier(rawValue: "id3MetadataPayment")
  public static let id3MetadataPerformerSortOrder = AVMetadataIdentifier(rawValue: "id3MetadataPerformerSortOrder")
  public static let id3MetadataPlayCounter = AVMetadataIdentifier(rawValue: "id3MetadataPlayCounter")
  public static let id3MetadataPlaylistDelay = AVMetadataIdentifier(rawValue: "id3MetadataPlaylistDelay")
  public static let id3MetadataPopularimeter = AVMetadataIdentifier(rawValue: "id3MetadataPopularimeter")
  public static let id3MetadataPositionSynchronization = AVMetadataIdentifier(rawValue: "id3MetadataPositionSynchronization")
  public static let id3MetadataPrivate = AVMetadataIdentifier(rawValue: "id3MetadataPrivate")
  public static let id3MetadataProducedNotice = AVMetadataIdentifier(rawValue: "id3MetadataProducedNotice")
  public static let id3MetadataPublisher = AVMetadataIdentifier(rawValue: "id3MetadataPublisher")
  public static let id3MetadataRecommendedBufferSize = AVMetadataIdentifier(rawValue: "id3MetadataRecommendedBufferSize")
  public static let id3MetadataRecordingDates = AVMetadataIdentifier(rawValue: "id3MetadataRecordingDates")
  public static let id3MetadataRecordingTime = AVMetadataIdentifier(rawValue: "id3MetadataRecordingTime")
  public static let id3MetadataRelativeVolumeAdjustment = AVMetadataIdentifier(rawValue: "id3MetadataRelativeVolumeAdjustment")
  public static let id3MetadataRelativeVolumeAdjustment2 = AVMetadataIdentifier(rawValue: "id3MetadataRelativeVolumeAdjustment2")
  public static let id3MetadataReleaseTime = AVMetadataIdentifier(rawValue: "id3MetadataReleaseTime")
  public static let id3MetadataReverb = AVMetadataIdentifier(rawValue: "id3MetadataReverb")
  public static let id3MetadataSeek = AVMetadataIdentifier(rawValue: "id3MetadataSeek")
  public static let id3MetadataSetSubtitle = AVMetadataIdentifier(rawValue: "id3MetadataSetSubtitle")
  public static let id3MetadataSignature = AVMetadataIdentifier(rawValue: "id3MetadataSignature")
  public static let id3MetadataSize = AVMetadataIdentifier(rawValue: "id3MetadataSize")
  public static let id3MetadataSubTitle = AVMetadataIdentifier(rawValue: "id3MetadataSubTitle")
  public static let id3MetadataSynchronizedLyric = AVMetadataIdentifier(rawValue: "id3MetadataSynchronizedLyric")
  public static let id3MetadataSynchronizedTempoCodes = AVMetadataIdentifier(rawValue: "id3MetadataSynchronizedTempoCodes")
  public static let id3MetadataTaggingTime = AVMetadataIdentifier(rawValue: "id3MetadataTaggingTime")
  public static let id3MetadataTermsOfUse = AVMetadataIdentifier(rawValue: "id3MetadataTermsOfUse")
  public static let id3MetadataTime = AVMetadataIdentifier(rawValue: "id3MetadataTime")
  public static let id3MetadataTitleDescription = AVMetadataIdentifier(rawValue: "id3MetadataTitleDescription")
  public static let id3MetadataTitleSortOrder = AVMetadataIdentifier(rawValue: "id3MetadataTitleSortOrder")
  public static let id3MetadataTrackNumber = AVMetadataIdentifier(rawValue: "id3MetadataTrackNumber")
  public static let id3MetadataUniqueFileIdentifier = AVMetadataIdentifier(rawValue: "id3MetadataUniqueFileIdentifier")
  public static let id3MetadataUnsynchronizedLyric = AVMetadataIdentifier(rawValue: "id3MetadataUnsynchronizedLyric")
  public static let id3MetadataUserText = AVMetadataIdentifier(rawValue: "id3MetadataUserText")
  public static let id3MetadataUserURL = AVMetadataIdentifier(rawValue: "id3MetadataUserURL")
  public static let id3MetadataYear = AVMetadataIdentifier(rawValue: "id3MetadataYear")
  public static let id3MetadataCommerical = AVMetadataIdentifier(rawValue: "id3MetadataCommerical")
  public static let identifier3GPUserDataAlbumAndTrack = AVMetadataIdentifier(rawValue: "identifier3GPUserDataAlbumAndTrack")
  public static let identifier3GPUserDataAuthor = AVMetadataIdentifier(rawValue: "identifier3GPUserDataAuthor")
  public static let identifier3GPUserDataCollection = AVMetadataIdentifier(rawValue: "identifier3GPUserDataCollection")
  public static let identifier3GPUserDataCopyright = AVMetadataIdentifier(rawValue: "identifier3GPUserDataCopyright")
  public static let identifier3GPUserDataDescription = AVMetadataIdentifier(rawValue: "identifier3GPUserDataDescription")
  public static let identifier3GPUserDataGenre = AVMetadataIdentifier(rawValue: "identifier3GPUserDataGenre")
  public static let identifier3GPUserDataKeywordList = AVMetadataIdentifier(rawValue: "identifier3GPUserDataKeywordList")
  public static let identifier3GPUserDataLocation = AVMetadataIdentifier(rawValue: "identifier3GPUserDataLocation")
  public static let identifier3GPUserDataMediaClassification = AVMetadataIdentifier(rawValue: "identifier3GPUserDataMediaClassification")
  public static let identifier3GPUserDataMediaRating = AVMetadataIdentifier(rawValue: "identifier3GPUserDataMediaRating")
  public static let identifier3GPUserDataPerformer = AVMetadataIdentifier(rawValue: "identifier3GPUserDataPerformer")
  public static let identifier3GPUserDataRecordingYear = AVMetadataIdentifier(rawValue: "identifier3GPUserDataRecordingYear")
  public static let identifier3GPUserDataThumbnail = AVMetadataIdentifier(rawValue: "identifier3GPUserDataThumbnail")
  public static let identifier3GPUserDataTitle = AVMetadataIdentifier(rawValue: "identifier3GPUserDataTitle")
  public static let identifier3GPUserDataUserRating = AVMetadataIdentifier(rawValue: "identifier3GPUserDataUserRating")
  public static let isoUserDataAccessibilityDescription = AVMetadataIdentifier(rawValue: "isoUserDataAccessibilityDescription")
  public static let isoUserDataCopyright = AVMetadataIdentifier(rawValue: "isoUserDataCopyright")
  public static let isoUserDataDate = AVMetadataIdentifier(rawValue: "isoUserDataDate")
  public static let isoUserDataTaggedCharacteristic = AVMetadataIdentifier(rawValue: "isoUserDataTaggedCharacteristic")
  public static let icyMetadataStreamTitle = AVMetadataIdentifier(rawValue: "icyMetadataStreamTitle")
  public static let icyMetadataStreamURL = AVMetadataIdentifier(rawValue: "icyMetadataStreamURL")
  public static let isoUserDataAudioStreamLoudness = AVMetadataIdentifier(rawValue: "isoUserDataAudioStreamLoudness")
  public static let isoUserDataContentTypeForLoudnessControl = AVMetadataIdentifier(rawValue: "isoUserDataContentTypeForLoudnessControl")
  public static let quickTimeUserDataAudioStreamLoudness = AVMetadataIdentifier(rawValue: "quickTimeUserDataAudioStreamLoudness")
  public static let quickTimeUserDataContentTypeForLoudnessControl = AVMetadataIdentifier(rawValue: "quickTimeUserDataContentTypeForLoudnessControl")
}
extension AVMetadataKey {
  public static let commonKeyAccessibilityDescription = AVMetadataKey(rawValue: "commonKeyAccessibilityDescription")
  public static let commonKeyContributor = AVMetadataKey(rawValue: "commonKeyContributor")
  public static let commonKeyCopyrights = AVMetadataKey(rawValue: "commonKeyCopyrights")
  public static let commonKeyCreator = AVMetadataKey(rawValue: "commonKeyCreator")
  public static let commonKeyFormat = AVMetadataKey(rawValue: "commonKeyFormat")
  public static let commonKeyIdentifier = AVMetadataKey(rawValue: "commonKeyIdentifier")
  public static let commonKeyLanguage = AVMetadataKey(rawValue: "commonKeyLanguage")
  public static let commonKeyLastModifiedDate = AVMetadataKey(rawValue: "commonKeyLastModifiedDate")
  public static let commonKeyMake = AVMetadataKey(rawValue: "commonKeyMake")
  public static let commonKeyModel = AVMetadataKey(rawValue: "commonKeyModel")
  public static let commonKeyPublisher = AVMetadataKey(rawValue: "commonKeyPublisher")
  public static let commonKeyRelation = AVMetadataKey(rawValue: "commonKeyRelation")
  public static let commonKeySoftware = AVMetadataKey(rawValue: "commonKeySoftware")
  public static let commonKeySource = AVMetadataKey(rawValue: "commonKeySource")
  public static let commonKeySubject = AVMetadataKey(rawValue: "commonKeySubject")
  public static let iTunesMetadataKeyAccountKind = AVMetadataKey(rawValue: "iTunesMetadataKeyAccountKind")
  public static let iTunesMetadataKeyAcknowledgement = AVMetadataKey(rawValue: "iTunesMetadataKeyAcknowledgement")
  public static let iTunesMetadataKeyAlbum = AVMetadataKey(rawValue: "iTunesMetadataKeyAlbum")
  public static let iTunesMetadataKeyAlbumArtist = AVMetadataKey(rawValue: "iTunesMetadataKeyAlbumArtist")
  public static let iTunesMetadataKeyAppleID = AVMetadataKey(rawValue: "iTunesMetadataKeyAppleID")
  public static let iTunesMetadataKeyArranger = AVMetadataKey(rawValue: "iTunesMetadataKeyArranger")
  public static let iTunesMetadataKeyArtDirector = AVMetadataKey(rawValue: "iTunesMetadataKeyArtDirector")
  public static let iTunesMetadataKeyArtist = AVMetadataKey(rawValue: "iTunesMetadataKeyArtist")
  public static let iTunesMetadataKeyArtistID = AVMetadataKey(rawValue: "iTunesMetadataKeyArtistID")
  public static let iTunesMetadataKeyAuthor = AVMetadataKey(rawValue: "iTunesMetadataKeyAuthor")
  public static let iTunesMetadataKeyBeatsPerMin = AVMetadataKey(rawValue: "iTunesMetadataKeyBeatsPerMin")
  public static let iTunesMetadataKeyComposer = AVMetadataKey(rawValue: "iTunesMetadataKeyComposer")
  public static let iTunesMetadataKeyConductor = AVMetadataKey(rawValue: "iTunesMetadataKeyConductor")
  public static let iTunesMetadataKeyContentRating = AVMetadataKey(rawValue: "iTunesMetadataKeyContentRating")
  public static let iTunesMetadataKeyCopyright = AVMetadataKey(rawValue: "iTunesMetadataKeyCopyright")
  public static let iTunesMetadataKeyCoverArt = AVMetadataKey(rawValue: "iTunesMetadataKeyCoverArt")
  public static let iTunesMetadataKeyCredits = AVMetadataKey(rawValue: "iTunesMetadataKeyCredits")
  public static let iTunesMetadataKeyDescription = AVMetadataKey(rawValue: "iTunesMetadataKeyDescription")
  public static let iTunesMetadataKeyDirector = AVMetadataKey(rawValue: "iTunesMetadataKeyDirector")
  public static let iTunesMetadataKeyDiscCompilation = AVMetadataKey(rawValue: "iTunesMetadataKeyDiscCompilation")
  public static let iTunesMetadataKeyDiscNumber = AVMetadataKey(rawValue: "iTunesMetadataKeyDiscNumber")
  public static let iTunesMetadataKeyEncodedBy = AVMetadataKey(rawValue: "iTunesMetadataKeyEncodedBy")
  public static let iTunesMetadataKeyEncodingTool = AVMetadataKey(rawValue: "iTunesMetadataKeyEncodingTool")
  public static let iTunesMetadataKeyEQ = AVMetadataKey(rawValue: "iTunesMetadataKeyEQ")
  public static let iTunesMetadataKeyExecProducer = AVMetadataKey(rawValue: "iTunesMetadataKeyExecProducer")
  public static let iTunesMetadataKeyGenreID = AVMetadataKey(rawValue: "iTunesMetadataKeyGenreID")
  public static let iTunesMetadataKeyGrouping = AVMetadataKey(rawValue: "iTunesMetadataKeyGrouping")
  public static let iTunesMetadataKeyLinerNotes = AVMetadataKey(rawValue: "iTunesMetadataKeyLinerNotes")
  public static let iTunesMetadataKeyLyrics = AVMetadataKey(rawValue: "iTunesMetadataKeyLyrics")
  public static let iTunesMetadataKeyOnlineExtras = AVMetadataKey(rawValue: "iTunesMetadataKeyOnlineExtras")
  public static let iTunesMetadataKeyOriginalArtist = AVMetadataKey(rawValue: "iTunesMetadataKeyOriginalArtist")
  public static let iTunesMetadataKeyPerformer = AVMetadataKey(rawValue: "iTunesMetadataKeyPerformer")
  public static let iTunesMetadataKeyPhonogramRights = AVMetadataKey(rawValue: "iTunesMetadataKeyPhonogramRights")
  public static let iTunesMetadataKeyPlaylistID = AVMetadataKey(rawValue: "iTunesMetadataKeyPlaylistID")
  public static let iTunesMetadataKeyPredefinedGenre = AVMetadataKey(rawValue: "iTunesMetadataKeyPredefinedGenre")
  public static let iTunesMetadataKeyProducer = AVMetadataKey(rawValue: "iTunesMetadataKeyProducer")
  public static let iTunesMetadataKeyPublisher = AVMetadataKey(rawValue: "iTunesMetadataKeyPublisher")
  public static let iTunesMetadataKeyRecordCompany = AVMetadataKey(rawValue: "iTunesMetadataKeyRecordCompany")
  public static let iTunesMetadataKeyReleaseDate = AVMetadataKey(rawValue: "iTunesMetadataKeyReleaseDate")
  public static let iTunesMetadataKeySoloist = AVMetadataKey(rawValue: "iTunesMetadataKeySoloist")
  public static let iTunesMetadataKeySongID = AVMetadataKey(rawValue: "iTunesMetadataKeySongID")
  public static let iTunesMetadataKeySongName = AVMetadataKey(rawValue: "iTunesMetadataKeySongName")
  public static let iTunesMetadataKeySoundEngineer = AVMetadataKey(rawValue: "iTunesMetadataKeySoundEngineer")
  public static let iTunesMetadataKeyThanks = AVMetadataKey(rawValue: "iTunesMetadataKeyThanks")
  public static let iTunesMetadataKeyTrackNumber = AVMetadataKey(rawValue: "iTunesMetadataKeyTrackNumber")
  public static let iTunesMetadataKeyTrackSubTitle = AVMetadataKey(rawValue: "iTunesMetadataKeyTrackSubTitle")
  public static let iTunesMetadataKeyUserComment = AVMetadataKey(rawValue: "iTunesMetadataKeyUserComment")
  public static let iTunesMetadataKeyUserGenre = AVMetadataKey(rawValue: "iTunesMetadataKeyUserGenre")
  public static let quickTimeMetadataKeyAccessibilityDescription = AVMetadataKey(rawValue: "quickTimeMetadataKeyAccessibilityDescription")
  public static let quickTimeMetadataKeyAlbum = AVMetadataKey(rawValue: "quickTimeMetadataKeyAlbum")
  public static let quickTimeMetadataKeyArranger = AVMetadataKey(rawValue: "quickTimeMetadataKeyArranger")
  public static let quickTimeMetadataKeyArtist = AVMetadataKey(rawValue: "quickTimeMetadataKeyArtist")
  public static let quickTimeMetadataKeyArtwork = AVMetadataKey(rawValue: "quickTimeMetadataKeyArtwork")
  public static let quickTimeMetadataKeyAuthor = AVMetadataKey(rawValue: "quickTimeMetadataKeyAuthor")
  public static let quickTimeMetadataKeyCameraFocalLength35mmEquivalent = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraFocalLength35mmEquivalent")
  public static let quickTimeMetadataKeyCameraFrameReadoutTime = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraFrameReadoutTime")
  public static let quickTimeMetadataKeyCameraISOSensitivity = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraISOSensitivity")
  public static let quickTimeMetadataKeyCameraIdentifier = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraIdentifier")
  public static let quickTimeMetadataKeyCameraLensIrisFNumber = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraLensIrisFNumber")
  public static let quickTimeMetadataKeyCameraLensModel = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraLensModel")
  public static let quickTimeMetadataKeyCameraShutterSpeedAngle = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraShutterSpeedAngle")
  public static let quickTimeMetadataKeyCameraShutterSpeedTime = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraShutterSpeedTime")
  public static let quickTimeMetadataKeyCameraWhiteBalance = AVMetadataKey(rawValue: "quickTimeMetadataKeyCameraWhiteBalance")
  public static let quickTimeMetadataKeyCinematicVideoIntent = AVMetadataKey(rawValue: "quickTimeMetadataKeyCinematicVideoIntent")
  public static let quickTimeMetadataKeyCollectionUser = AVMetadataKey(rawValue: "quickTimeMetadataKeyCollectionUser")
  public static let quickTimeMetadataKeyComment = AVMetadataKey(rawValue: "quickTimeMetadataKeyComment")
  public static let quickTimeMetadataKeyComposer = AVMetadataKey(rawValue: "quickTimeMetadataKeyComposer")
  public static let quickTimeMetadataKeyContentIdentifier = AVMetadataKey(rawValue: "quickTimeMetadataKeyContentIdentifier")
  public static let quickTimeMetadataKeyCopyright = AVMetadataKey(rawValue: "quickTimeMetadataKeyCopyright")
  public static let quickTimeMetadataKeyCreationDate = AVMetadataKey(rawValue: "quickTimeMetadataKeyCreationDate")
  public static let quickTimeMetadataKeyCredits = AVMetadataKey(rawValue: "quickTimeMetadataKeyCredits")
  public static let quickTimeMetadataKeyDescription = AVMetadataKey(rawValue: "quickTimeMetadataKeyDescription")
  public static let quickTimeMetadataKeyDirectionFacing = AVMetadataKey(rawValue: "quickTimeMetadataKeyDirectionFacing")
  public static let quickTimeMetadataKeyDirectionMotion = AVMetadataKey(rawValue: "quickTimeMetadataKeyDirectionMotion")
  public static let quickTimeMetadataKeyDirector = AVMetadataKey(rawValue: "quickTimeMetadataKeyDirector")
  public static let quickTimeMetadataKeyDisplayName = AVMetadataKey(rawValue: "quickTimeMetadataKeyDisplayName")
  public static let quickTimeMetadataKeyEncodedBy = AVMetadataKey(rawValue: "quickTimeMetadataKeyEncodedBy")
  public static let quickTimeMetadataKeyFullFrameRatePlaybackIntent = AVMetadataKey(rawValue: "quickTimeMetadataKeyFullFrameRatePlaybackIntent")
  public static let quickTimeMetadataKeyGenre = AVMetadataKey(rawValue: "quickTimeMetadataKeyGenre")
  public static let quickTimeMetadataKeyInformation = AVMetadataKey(rawValue: "quickTimeMetadataKeyInformation")
  public static let quickTimeMetadataKeyIsMontage = AVMetadataKey(rawValue: "quickTimeMetadataKeyIsMontage")
  public static let quickTimeMetadataKeyKeywords = AVMetadataKey(rawValue: "quickTimeMetadataKeyKeywords")
  public static let quickTimeMetadataKeyLocationBody = AVMetadataKey(rawValue: "quickTimeMetadataKeyLocationBody")
  public static let quickTimeMetadataKeyLocationDate = AVMetadataKey(rawValue: "quickTimeMetadataKeyLocationDate")
  public static let quickTimeMetadataKeyLocationISO6709 = AVMetadataKey(rawValue: "quickTimeMetadataKeyLocationISO6709")
  public static let quickTimeMetadataKeyLocationName = AVMetadataKey(rawValue: "quickTimeMetadataKeyLocationName")
  public static let quickTimeMetadataKeyLocationNote = AVMetadataKey(rawValue: "quickTimeMetadataKeyLocationNote")
  public static let quickTimeMetadataKeyLocationRole = AVMetadataKey(rawValue: "quickTimeMetadataKeyLocationRole")
  public static let quickTimeMetadataKeyMake = AVMetadataKey(rawValue: "quickTimeMetadataKeyMake")
  public static let quickTimeMetadataKeyModel = AVMetadataKey(rawValue: "quickTimeMetadataKeyModel")
  public static let quickTimeMetadataKeyOriginalArtist = AVMetadataKey(rawValue: "quickTimeMetadataKeyOriginalArtist")
  public static let quickTimeMetadataKeyPerformer = AVMetadataKey(rawValue: "quickTimeMetadataKeyPerformer")
  public static let quickTimeMetadataKeyPhonogramRights = AVMetadataKey(rawValue: "quickTimeMetadataKeyPhonogramRights")
  public static let quickTimeMetadataKeyProducer = AVMetadataKey(rawValue: "quickTimeMetadataKeyProducer")
  public static let quickTimeMetadataKeyPublisher = AVMetadataKey(rawValue: "quickTimeMetadataKeyPublisher")
  public static let quickTimeMetadataKeyRatingUser = AVMetadataKey(rawValue: "quickTimeMetadataKeyRatingUser")
  public static let quickTimeMetadataKeySoftware = AVMetadataKey(rawValue: "quickTimeMetadataKeySoftware")
  public static let quickTimeMetadataKeyTitle = AVMetadataKey(rawValue: "quickTimeMetadataKeyTitle")
  public static let quickTimeMetadataKeyWhiteBalanceByCCTColorMatrices = AVMetadataKey(rawValue: "quickTimeMetadataKeyWhiteBalanceByCCTColorMatrices")
  public static let quickTimeMetadataKeyWhiteBalanceByCCTWhiteBalanceFactors = AVMetadataKey(rawValue: "quickTimeMetadataKeyWhiteBalanceByCCTWhiteBalanceFactors")
  public static let quickTimeMetadataKeyYear = AVMetadataKey(rawValue: "quickTimeMetadataKeyYear")
  public static let quickTimeMetadataKeyiXML = AVMetadataKey(rawValue: "quickTimeMetadataKeyiXML")
  public static let quickTimeUserDataKeyAccessibilityDescription = AVMetadataKey(rawValue: "quickTimeUserDataKeyAccessibilityDescription")
  public static let quickTimeUserDataKeyAlbum = AVMetadataKey(rawValue: "quickTimeUserDataKeyAlbum")
  public static let quickTimeUserDataKeyArranger = AVMetadataKey(rawValue: "quickTimeUserDataKeyArranger")
  public static let quickTimeUserDataKeyArtist = AVMetadataKey(rawValue: "quickTimeUserDataKeyArtist")
  public static let quickTimeUserDataKeyAuthor = AVMetadataKey(rawValue: "quickTimeUserDataKeyAuthor")
  public static let quickTimeUserDataKeyChapter = AVMetadataKey(rawValue: "quickTimeUserDataKeyChapter")
  public static let quickTimeUserDataKeyComment = AVMetadataKey(rawValue: "quickTimeUserDataKeyComment")
  public static let quickTimeUserDataKeyComposer = AVMetadataKey(rawValue: "quickTimeUserDataKeyComposer")
  public static let quickTimeUserDataKeyCopyright = AVMetadataKey(rawValue: "quickTimeUserDataKeyCopyright")
  public static let quickTimeUserDataKeyCreationDate = AVMetadataKey(rawValue: "quickTimeUserDataKeyCreationDate")
  public static let quickTimeUserDataKeyCredits = AVMetadataKey(rawValue: "quickTimeUserDataKeyCredits")
  public static let quickTimeUserDataKeyDescription = AVMetadataKey(rawValue: "quickTimeUserDataKeyDescription")
  public static let quickTimeUserDataKeyDirector = AVMetadataKey(rawValue: "quickTimeUserDataKeyDirector")
  public static let quickTimeUserDataKeyDisclaimer = AVMetadataKey(rawValue: "quickTimeUserDataKeyDisclaimer")
  public static let quickTimeUserDataKeyEncodedBy = AVMetadataKey(rawValue: "quickTimeUserDataKeyEncodedBy")
  public static let quickTimeUserDataKeyFullName = AVMetadataKey(rawValue: "quickTimeUserDataKeyFullName")
  public static let quickTimeUserDataKeyGenre = AVMetadataKey(rawValue: "quickTimeUserDataKeyGenre")
  public static let quickTimeUserDataKeyHostComputer = AVMetadataKey(rawValue: "quickTimeUserDataKeyHostComputer")
  public static let quickTimeUserDataKeyInformation = AVMetadataKey(rawValue: "quickTimeUserDataKeyInformation")
  public static let quickTimeUserDataKeyKeywords = AVMetadataKey(rawValue: "quickTimeUserDataKeyKeywords")
  public static let quickTimeUserDataKeyLocationISO6709 = AVMetadataKey(rawValue: "quickTimeUserDataKeyLocationISO6709")
  public static let quickTimeUserDataKeyMake = AVMetadataKey(rawValue: "quickTimeUserDataKeyMake")
  public static let quickTimeUserDataKeyModel = AVMetadataKey(rawValue: "quickTimeUserDataKeyModel")
  public static let quickTimeUserDataKeyOriginalArtist = AVMetadataKey(rawValue: "quickTimeUserDataKeyOriginalArtist")
  public static let quickTimeUserDataKeyOriginalFormat = AVMetadataKey(rawValue: "quickTimeUserDataKeyOriginalFormat")
  public static let quickTimeUserDataKeyOriginalSource = AVMetadataKey(rawValue: "quickTimeUserDataKeyOriginalSource")
  public static let quickTimeUserDataKeyPerformers = AVMetadataKey(rawValue: "quickTimeUserDataKeyPerformers")
  public static let quickTimeUserDataKeyPhonogramRights = AVMetadataKey(rawValue: "quickTimeUserDataKeyPhonogramRights")
  public static let quickTimeUserDataKeyProducer = AVMetadataKey(rawValue: "quickTimeUserDataKeyProducer")
  public static let quickTimeUserDataKeyProduct = AVMetadataKey(rawValue: "quickTimeUserDataKeyProduct")
  public static let quickTimeUserDataKeyPublisher = AVMetadataKey(rawValue: "quickTimeUserDataKeyPublisher")
  public static let quickTimeUserDataKeySoftware = AVMetadataKey(rawValue: "quickTimeUserDataKeySoftware")
  public static let quickTimeUserDataKeySpecialPlaybackRequirements = AVMetadataKey(rawValue: "quickTimeUserDataKeySpecialPlaybackRequirements")
  public static let quickTimeUserDataKeyTaggedCharacteristic = AVMetadataKey(rawValue: "quickTimeUserDataKeyTaggedCharacteristic")
  public static let quickTimeUserDataKeyTrack = AVMetadataKey(rawValue: "quickTimeUserDataKeyTrack")
  public static let quickTimeUserDataKeyTrackName = AVMetadataKey(rawValue: "quickTimeUserDataKeyTrackName")
  public static let quickTimeUserDataKeyURLLink = AVMetadataKey(rawValue: "quickTimeUserDataKeyURLLink")
  public static let quickTimeUserDataKeyWarning = AVMetadataKey(rawValue: "quickTimeUserDataKeyWarning")
  public static let quickTimeUserDataKeyWriter = AVMetadataKey(rawValue: "quickTimeUserDataKeyWriter")
  public static let id3MetadataKeyAlbumSortOrder = AVMetadataKey(rawValue: "id3MetadataKeyAlbumSortOrder")
  public static let id3MetadataKeyAlbumTitle = AVMetadataKey(rawValue: "id3MetadataKeyAlbumTitle")
  public static let id3MetadataKeyAttachedPicture = AVMetadataKey(rawValue: "id3MetadataKeyAttachedPicture")
  public static let id3MetadataKeyAudioEncryption = AVMetadataKey(rawValue: "id3MetadataKeyAudioEncryption")
  public static let id3MetadataKeyAudioSeekPointIndex = AVMetadataKey(rawValue: "id3MetadataKeyAudioSeekPointIndex")
  public static let id3MetadataKeyBand = AVMetadataKey(rawValue: "id3MetadataKeyBand")
  public static let id3MetadataKeyBeatsPerMinute = AVMetadataKey(rawValue: "id3MetadataKeyBeatsPerMinute")
  public static let id3MetadataKeyComments = AVMetadataKey(rawValue: "id3MetadataKeyComments")
  public static let id3MetadataKeyCommercial = AVMetadataKey(rawValue: "id3MetadataKeyCommercial")
  public static let id3MetadataKeyCommercialInformation = AVMetadataKey(rawValue: "id3MetadataKeyCommercialInformation")
  public static let id3MetadataKeyComposer = AVMetadataKey(rawValue: "id3MetadataKeyComposer")
  public static let id3MetadataKeyConductor = AVMetadataKey(rawValue: "id3MetadataKeyConductor")
  public static let id3MetadataKeyContentGroupDescription = AVMetadataKey(rawValue: "id3MetadataKeyContentGroupDescription")
  public static let id3MetadataKeyContentType = AVMetadataKey(rawValue: "id3MetadataKeyContentType")
  public static let id3MetadataKeyCopyright = AVMetadataKey(rawValue: "id3MetadataKeyCopyright")
  public static let id3MetadataKeyCopyrightInformation = AVMetadataKey(rawValue: "id3MetadataKeyCopyrightInformation")
  public static let id3MetadataKeyDate = AVMetadataKey(rawValue: "id3MetadataKeyDate")
  public static let id3MetadataKeyEncodedBy = AVMetadataKey(rawValue: "id3MetadataKeyEncodedBy")
  public static let id3MetadataKeyEncodedWith = AVMetadataKey(rawValue: "id3MetadataKeyEncodedWith")
  public static let id3MetadataKeyEncodingTime = AVMetadataKey(rawValue: "id3MetadataKeyEncodingTime")
  public static let id3MetadataKeyEncryption = AVMetadataKey(rawValue: "id3MetadataKeyEncryption")
  public static let id3MetadataKeyEqualization = AVMetadataKey(rawValue: "id3MetadataKeyEqualization")
  public static let id3MetadataKeyEqualization2 = AVMetadataKey(rawValue: "id3MetadataKeyEqualization2")
  public static let id3MetadataKeyEventTimingCodes = AVMetadataKey(rawValue: "id3MetadataKeyEventTimingCodes")
  public static let id3MetadataKeyFileOwner = AVMetadataKey(rawValue: "id3MetadataKeyFileOwner")
  public static let id3MetadataKeyFileType = AVMetadataKey(rawValue: "id3MetadataKeyFileType")
  public static let id3MetadataKeyGeneralEncapsulatedObject = AVMetadataKey(rawValue: "id3MetadataKeyGeneralEncapsulatedObject")
  public static let id3MetadataKeyGroupIdentifier = AVMetadataKey(rawValue: "id3MetadataKeyGroupIdentifier")
  public static let id3MetadataKeyInitialKey = AVMetadataKey(rawValue: "id3MetadataKeyInitialKey")
  public static let id3MetadataKeyInternationalStandardRecordingCode = AVMetadataKey(rawValue: "id3MetadataKeyInternationalStandardRecordingCode")
  public static let id3MetadataKeyInternetRadioStationName = AVMetadataKey(rawValue: "id3MetadataKeyInternetRadioStationName")
  public static let id3MetadataKeyInternetRadioStationOwner = AVMetadataKey(rawValue: "id3MetadataKeyInternetRadioStationOwner")
  public static let id3MetadataKeyInvolvedPeopleList_v23 = AVMetadataKey(rawValue: "id3MetadataKeyInvolvedPeopleList_v23")
  public static let id3MetadataKeyInvolvedPeopleList_v24 = AVMetadataKey(rawValue: "id3MetadataKeyInvolvedPeopleList_v24")
  public static let id3MetadataKeyLanguage = AVMetadataKey(rawValue: "id3MetadataKeyLanguage")
  public static let id3MetadataKeyLeadPerformer = AVMetadataKey(rawValue: "id3MetadataKeyLeadPerformer")
  public static let id3MetadataKeyLength = AVMetadataKey(rawValue: "id3MetadataKeyLength")
  public static let id3MetadataKeyLink = AVMetadataKey(rawValue: "id3MetadataKeyLink")
  public static let id3MetadataKeyLyricist = AVMetadataKey(rawValue: "id3MetadataKeyLyricist")
  public static let id3MetadataKeyMediaType = AVMetadataKey(rawValue: "id3MetadataKeyMediaType")
  public static let id3MetadataKeyModifiedBy = AVMetadataKey(rawValue: "id3MetadataKeyModifiedBy")
  public static let id3MetadataKeyMood = AVMetadataKey(rawValue: "id3MetadataKeyMood")
  public static let id3MetadataKeyMPEGLocationLookupTable = AVMetadataKey(rawValue: "id3MetadataKeyMPEGLocationLookupTable")
  public static let id3MetadataKeyMusicCDIdentifier = AVMetadataKey(rawValue: "id3MetadataKeyMusicCDIdentifier")
  public static let id3MetadataKeyMusicianCreditsList = AVMetadataKey(rawValue: "id3MetadataKeyMusicianCreditsList")
  public static let id3MetadataKeyOfficialArtistWebpage = AVMetadataKey(rawValue: "id3MetadataKeyOfficialArtistWebpage")
  public static let id3MetadataKeyOfficialAudioFileWebpage = AVMetadataKey(rawValue: "id3MetadataKeyOfficialAudioFileWebpage")
  public static let id3MetadataKeyOfficialAudioSourceWebpage = AVMetadataKey(rawValue: "id3MetadataKeyOfficialAudioSourceWebpage")
  public static let id3MetadataKeyOfficialInternetRadioStationHomepage = AVMetadataKey(rawValue: "id3MetadataKeyOfficialInternetRadioStationHomepage")
  public static let id3MetadataKeyOfficialPublisherWebpage = AVMetadataKey(rawValue: "id3MetadataKeyOfficialPublisherWebpage")
  public static let id3MetadataKeyOriginalAlbumTitle = AVMetadataKey(rawValue: "id3MetadataKeyOriginalAlbumTitle")
  public static let id3MetadataKeyOriginalArtist = AVMetadataKey(rawValue: "id3MetadataKeyOriginalArtist")
  public static let id3MetadataKeyOriginalFilename = AVMetadataKey(rawValue: "id3MetadataKeyOriginalFilename")
  public static let id3MetadataKeyOriginalLyricist = AVMetadataKey(rawValue: "id3MetadataKeyOriginalLyricist")
  public static let id3MetadataKeyOriginalReleaseTime = AVMetadataKey(rawValue: "id3MetadataKeyOriginalReleaseTime")
  public static let id3MetadataKeyOriginalReleaseYear = AVMetadataKey(rawValue: "id3MetadataKeyOriginalReleaseYear")
  public static let id3MetadataKeyOwnership = AVMetadataKey(rawValue: "id3MetadataKeyOwnership")
  public static let id3MetadataKeyPartOfASet = AVMetadataKey(rawValue: "id3MetadataKeyPartOfASet")
  public static let id3MetadataKeyPayment = AVMetadataKey(rawValue: "id3MetadataKeyPayment")
  public static let id3MetadataKeyPerformerSortOrder = AVMetadataKey(rawValue: "id3MetadataKeyPerformerSortOrder")
  public static let id3MetadataKeyPlayCounter = AVMetadataKey(rawValue: "id3MetadataKeyPlayCounter")
  public static let id3MetadataKeyPlaylistDelay = AVMetadataKey(rawValue: "id3MetadataKeyPlaylistDelay")
  public static let id3MetadataKeyPopularimeter = AVMetadataKey(rawValue: "id3MetadataKeyPopularimeter")
  public static let id3MetadataKeyPositionSynchronization = AVMetadataKey(rawValue: "id3MetadataKeyPositionSynchronization")
  public static let id3MetadataKeyPrivate = AVMetadataKey(rawValue: "id3MetadataKeyPrivate")
  public static let id3MetadataKeyProducedNotice = AVMetadataKey(rawValue: "id3MetadataKeyProducedNotice")
  public static let id3MetadataKeyPublisher = AVMetadataKey(rawValue: "id3MetadataKeyPublisher")
  public static let id3MetadataKeyRecommendedBufferSize = AVMetadataKey(rawValue: "id3MetadataKeyRecommendedBufferSize")
  public static let id3MetadataKeyRecordingDates = AVMetadataKey(rawValue: "id3MetadataKeyRecordingDates")
  public static let id3MetadataKeyRecordingTime = AVMetadataKey(rawValue: "id3MetadataKeyRecordingTime")
  public static let id3MetadataKeyRelativeVolumeAdjustment = AVMetadataKey(rawValue: "id3MetadataKeyRelativeVolumeAdjustment")
  public static let id3MetadataKeyRelativeVolumeAdjustment2 = AVMetadataKey(rawValue: "id3MetadataKeyRelativeVolumeAdjustment2")
  public static let id3MetadataKeyReleaseTime = AVMetadataKey(rawValue: "id3MetadataKeyReleaseTime")
  public static let id3MetadataKeyReverb = AVMetadataKey(rawValue: "id3MetadataKeyReverb")
  public static let id3MetadataKeySeek = AVMetadataKey(rawValue: "id3MetadataKeySeek")
  public static let id3MetadataKeySetSubtitle = AVMetadataKey(rawValue: "id3MetadataKeySetSubtitle")
  public static let id3MetadataKeySignature = AVMetadataKey(rawValue: "id3MetadataKeySignature")
  public static let id3MetadataKeySize = AVMetadataKey(rawValue: "id3MetadataKeySize")
  public static let id3MetadataKeySubTitle = AVMetadataKey(rawValue: "id3MetadataKeySubTitle")
  public static let id3MetadataKeySynchronizedLyric = AVMetadataKey(rawValue: "id3MetadataKeySynchronizedLyric")
  public static let id3MetadataKeySynchronizedTempoCodes = AVMetadataKey(rawValue: "id3MetadataKeySynchronizedTempoCodes")
  public static let id3MetadataKeyTaggingTime = AVMetadataKey(rawValue: "id3MetadataKeyTaggingTime")
  public static let id3MetadataKeyTermsOfUse = AVMetadataKey(rawValue: "id3MetadataKeyTermsOfUse")
  public static let id3MetadataKeyTime = AVMetadataKey(rawValue: "id3MetadataKeyTime")
  public static let id3MetadataKeyTitleDescription = AVMetadataKey(rawValue: "id3MetadataKeyTitleDescription")
  public static let id3MetadataKeyTitleSortOrder = AVMetadataKey(rawValue: "id3MetadataKeyTitleSortOrder")
  public static let id3MetadataKeyTrackNumber = AVMetadataKey(rawValue: "id3MetadataKeyTrackNumber")
  public static let id3MetadataKeyUniqueFileIdentifier = AVMetadataKey(rawValue: "id3MetadataKeyUniqueFileIdentifier")
  public static let id3MetadataKeyUnsynchronizedLyric = AVMetadataKey(rawValue: "id3MetadataKeyUnsynchronizedLyric")
  public static let id3MetadataKeyUserText = AVMetadataKey(rawValue: "id3MetadataKeyUserText")
  public static let id3MetadataKeyUserURL = AVMetadataKey(rawValue: "id3MetadataKeyUserURL")
  public static let id3MetadataKeyYear = AVMetadataKey(rawValue: "id3MetadataKeyYear")
  public static let id3MetadataKeyCommerical = AVMetadataKey(rawValue: "id3MetadataKeyCommerical")
  public static let metadata3GPUserDataKeyAlbumAndTrack = AVMetadataKey(rawValue: "metadata3GPUserDataKeyAlbumAndTrack")
  public static let metadata3GPUserDataKeyAuthor = AVMetadataKey(rawValue: "metadata3GPUserDataKeyAuthor")
  public static let metadata3GPUserDataKeyCollection = AVMetadataKey(rawValue: "metadata3GPUserDataKeyCollection")
  public static let metadata3GPUserDataKeyCopyright = AVMetadataKey(rawValue: "metadata3GPUserDataKeyCopyright")
  public static let metadata3GPUserDataKeyDescription = AVMetadataKey(rawValue: "metadata3GPUserDataKeyDescription")
  public static let metadata3GPUserDataKeyGenre = AVMetadataKey(rawValue: "metadata3GPUserDataKeyGenre")
  public static let metadata3GPUserDataKeyKeywordList = AVMetadataKey(rawValue: "metadata3GPUserDataKeyKeywordList")
  public static let metadata3GPUserDataKeyLocation = AVMetadataKey(rawValue: "metadata3GPUserDataKeyLocation")
  public static let metadata3GPUserDataKeyMediaClassification = AVMetadataKey(rawValue: "metadata3GPUserDataKeyMediaClassification")
  public static let metadata3GPUserDataKeyMediaRating = AVMetadataKey(rawValue: "metadata3GPUserDataKeyMediaRating")
  public static let metadata3GPUserDataKeyPerformer = AVMetadataKey(rawValue: "metadata3GPUserDataKeyPerformer")
  public static let metadata3GPUserDataKeyRecordingYear = AVMetadataKey(rawValue: "metadata3GPUserDataKeyRecordingYear")
  public static let metadata3GPUserDataKeyThumbnail = AVMetadataKey(rawValue: "metadata3GPUserDataKeyThumbnail")
  public static let metadata3GPUserDataKeyTitle = AVMetadataKey(rawValue: "metadata3GPUserDataKeyTitle")
  public static let metadata3GPUserDataKeyUserRating = AVMetadataKey(rawValue: "metadata3GPUserDataKeyUserRating")
  public static let isoUserDataKeyAccessibilityDescription = AVMetadataKey(rawValue: "isoUserDataKeyAccessibilityDescription")
  public static let isoUserDataKeyCopyright = AVMetadataKey(rawValue: "isoUserDataKeyCopyright")
  public static let isoUserDataKeyDate = AVMetadataKey(rawValue: "isoUserDataKeyDate")
  public static let isoUserDataKeyTaggedCharacteristic = AVMetadataKey(rawValue: "isoUserDataKeyTaggedCharacteristic")
  public static let icyMetadataKeyStreamTitle = AVMetadataKey(rawValue: "icyMetadataKeyStreamTitle")
  public static let icyMetadataKeyStreamURL = AVMetadataKey(rawValue: "icyMetadataKeyStreamURL")
}
extension AVMetadataKeySpace {
  public static let audioFile = AVMetadataKeySpace(rawValue: "audioFile")
  public static let hlsDateRange = AVMetadataKeySpace(rawValue: "hlsDateRange")
  public static let icy = AVMetadataKeySpace(rawValue: "icy")
  public static let isoUserData = AVMetadataKeySpace(rawValue: "isoUserData")
  public static let quickTimeUserData = AVMetadataKeySpace(rawValue: "quickTimeUserData")
}
extension AVAssetExportSession {
  public var allowsParallelizedExport: Bool { get { _simKept(self, "allowsParallelizedExport") ?? false } set { _simKeep(self, "allowsParallelizedExport", newValue) } }
  public var canPerformMultiplePassesOverSourceMediaData: Bool { get { _simKept(self, "canPerformMultiplePassesOverSourceMediaData") ?? false } set { _simKeep(self, "canPerformMultiplePassesOverSourceMediaData", newValue) } }
  public var directoryForTemporaryFiles: URL? { get { _simKept(self, "directoryForTemporaryFiles") ?? nil } set { _simKeep(self, "directoryForTemporaryFiles", newValue) } }
  public var metadataItemFilter: AVMetadataItemFilter? { get { _simKept(self, "metadataItemFilter") ?? nil } set { _simKeep(self, "metadataItemFilter", newValue) } }
  public var videoComposition: AVVideoComposition? { get { _simKept(self, "videoComposition") ?? nil } set { _simKeep(self, "videoComposition", newValue) } }
  public var customVideoCompositor: (any AVVideoCompositing)? { get { _simKept(self, "customVideoCompositor") ?? nil } set { _simKeep(self, "customVideoCompositor", newValue) } }
  public var audioTrackGroupHandling: AVAssetTrackGroupOutputHandling { get { _simKept(self, "audioTrackGroupHandling") ?? [] } set { _simKeep(self, "audioTrackGroupHandling", newValue) } }
  public var audioMix: AVAudioMix? { get { _simKept(self, "audioMix") ?? nil } set { _simKeep(self, "audioMix", newValue) } }
  public var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm { get { _simKept(self, "audioTimePitchAlgorithm") ?? _missing() } set { _simKeep(self, "audioTimePitchAlgorithm", newValue) } }
  public var estimatedOutputFileLength: Int64 { get { _simKept(self, "estimatedOutputFileLength") ?? 0 } set { _simKeep(self, "estimatedOutputFileLength", newValue) } }
  public var maxDuration: CMTime { get { _simKept(self, "maxDuration") ?? .invalid } set { _simKeep(self, "maxDuration", newValue) } }
}
extension AVAssetImageGenerator {
  public var dynamicRangePolicy: AVAssetImageGenerator.DynamicRangePolicy { get { _simKept(self, "dynamicRangePolicy") ?? _missing() } set { _simKeep(self, "dynamicRangePolicy", newValue) } }
  public var videoComposition: AVVideoComposition? { get { _simKept(self, "videoComposition") ?? nil } set { _simKeep(self, "videoComposition", newValue) } }
  public var customVideoCompositor: (any AVVideoCompositing)? { get { _simKept(self, "customVideoCompositor") ?? nil } set { _simKeep(self, "customVideoCompositor", newValue) } }
}
extension AVVideoCodecType {
  public static let JPEGXL = AVVideoCodecType(rawValue: "JPEGXL")
  public static let proResRAW = AVVideoCodecType(rawValue: "proResRAW")
  public static let proResRAWHQ = AVVideoCodecType(rawValue: "proResRAWHQ")
  public static let appleProRes4444XQ = AVVideoCodecType(rawValue: "appleProRes4444XQ")
}
extension AVAssetReaderSampleReferenceOutput {
  public var track: AVAssetTrack { get { _simKept(self, "track") ?? _missing() } set { _simKeep(self, "track", newValue) } }
}
extension AVAssetReaderOutputMetadataAdaptor {
  public var assetReaderTrackOutput: AVAssetReaderTrackOutput { get { _simKept(self, "assetReaderTrackOutput") ?? _missing() } set { _simKeep(self, "assetReaderTrackOutput", newValue) } }
}
extension AVAssetWriter {
  public var inputGroups: [AVAssetWriterInputGroup] { get { _simKept(self, "inputGroups") ?? [] } set { _simKeep(self, "inputGroups", newValue) } }
  public var initialMovieFragmentSequenceNumber: Int { get { _simKept(self, "initialMovieFragmentSequenceNumber") ?? 0 } set { _simKeep(self, "initialMovieFragmentSequenceNumber", newValue) } }
  public var delegate: (any AVAssetWriterDelegate)? { get { _simKept(self, "delegate") ?? nil } set { _simKeep(self, "delegate", newValue, weak: true) } }
  public var preferredOutputSegmentInterval: CMTime { get { _simKept(self, "preferredOutputSegmentInterval") ?? .invalid } set { _simKeep(self, "preferredOutputSegmentInterval", newValue) } }
  public var initialSegmentStartTime: CMTime { get { _simKept(self, "initialSegmentStartTime") ?? .invalid } set { _simKeep(self, "initialSegmentStartTime", newValue) } }
  public var outputFileTypeProfile: AVFileTypeProfile? { get { _simKept(self, "outputFileTypeProfile") ?? nil } set { _simKeep(self, "outputFileTypeProfile", newValue) } }
  public var isProVideoStorageSupported: Bool { get { _simKept(self, "isProVideoStorageSupported") ?? false } set { _simKeep(self, "isProVideoStorageSupported", newValue) } }
  public var usesProVideoStorage: Bool { get { _simKept(self, "usesProVideoStorage") ?? false } set { _simKeep(self, "usesProVideoStorage", newValue) } }
}
extension AVAssetWriterInput {
  public var preferredMediaChunkAlignment: Int { get { _simKept(self, "preferredMediaChunkAlignment") ?? 0 } set { _simKeep(self, "preferredMediaChunkAlignment", newValue) } }
  public var sampleReferenceBaseURL: URL? { get { _simKept(self, "sampleReferenceBaseURL") ?? nil } set { _simKeep(self, "sampleReferenceBaseURL", newValue) } }
  public var currentPassDescription: AVAssetWriterInputPassDescription? { get { _simKept(self, "currentPassDescription") ?? nil } set { _simKeep(self, "currentPassDescription", newValue) } }
}
extension AVAssetWriterInputTaggedPixelBufferGroupAdaptor {
  public var assetWriterInput: AVAssetWriterInput { get { _simKept(self, "assetWriterInput") ?? _missing() } set { _simKeep(self, "assetWriterInput", newValue) } }
}
extension AVAssetWriterInputMetadataAdaptor {
  public var assetWriterInput: AVAssetWriterInput { get { _simKept(self, "assetWriterInput") ?? _missing() } set { _simKeep(self, "assetWriterInput", newValue) } }
}
extension AVAssetReaderOutputCaptionAdaptor {
  public var assetReaderTrackOutput: AVAssetReaderTrackOutput { get { _simKept(self, "assetReaderTrackOutput") ?? _missing() } set { _simKeep(self, "assetReaderTrackOutput", newValue) } }
}
extension AVAssetWriterInputCaptionAdaptor {
  public var assetWriterInput: AVAssetWriterInput { get { _simKept(self, "assetWriterInput") ?? _missing() } set { _simKeep(self, "assetWriterInput", newValue) } }
}
extension AVMediaType {
  public static let auxiliaryPicture = AVMediaType(rawValue: "auxiliaryPicture")
  public static let metadataObject = AVMediaType(rawValue: "metadataObject")
}
extension AVMediaCharacteristic {
  public static let containsAlphaChannel = AVMediaCharacteristic(rawValue: "containsAlphaChannel")
  public static let frameBased = AVMediaCharacteristic(rawValue: "frameBased")
  public static let usesWideGamutColorSpace = AVMediaCharacteristic(rawValue: "usesWideGamutColorSpace")
  public static let containsStereoMultiviewVideo = AVMediaCharacteristic(rawValue: "containsStereoMultiviewVideo")
  public static let carriesVideoStereoMetadata = AVMediaCharacteristic(rawValue: "carriesVideoStereoMetadata")
  public static let indicatesHorizontalFieldOfView = AVMediaCharacteristic(rawValue: "indicatesHorizontalFieldOfView")
  public static let indicatesNonRectilinearProjection = AVMediaCharacteristic(rawValue: "indicatesNonRectilinearProjection")
  public static let dubbedTranslation = AVMediaCharacteristic(rawValue: "dubbedTranslation")
  public static let voiceOverTranslation = AVMediaCharacteristic(rawValue: "voiceOverTranslation")
  public static let enhancesSpeechIntelligibility = AVMediaCharacteristic(rawValue: "enhancesSpeechIntelligibility")
  public static let describesMusicAndSoundForAccessibility = AVMediaCharacteristic(rawValue: "describesMusicAndSoundForAccessibility")
  public static let tactileMinimal = AVMediaCharacteristic(rawValue: "tactileMinimal")
  public static let easyToRead = AVMediaCharacteristic(rawValue: "easyToRead")
  public static let describesVideoForAccessibility = AVMediaCharacteristic(rawValue: "describesVideoForAccessibility")
  public static let containsOnlyForcedSubtitles = AVMediaCharacteristic(rawValue: "containsOnlyForcedSubtitles")
  public static let languageTranslation = AVMediaCharacteristic(rawValue: "languageTranslation")
  public static let transcribesSpokenDialogForAccessibility = AVMediaCharacteristic(rawValue: "transcribesSpokenDialogForAccessibility")
  public static let isOriginalContent = AVMediaCharacteristic(rawValue: "isOriginalContent")
  public static let isMainProgramContent = AVMediaCharacteristic(rawValue: "isMainProgramContent")
  public static let isAuxiliaryContent = AVMediaCharacteristic(rawValue: "isAuxiliaryContent")
  public static let machineGenerated = AVMediaCharacteristic(rawValue: "machineGenerated")
  public static let signLanguageInterpretationForAccessibility = AVMediaCharacteristic(rawValue: "signLanguageInterpretationForAccessibility")
}
extension AVFileType {
  public static let AHAP = AVFileType(rawValue: "AHAP")
  public static let SCC = AVFileType(rawValue: "SCC")
  public static let ac3 = AVFileType(rawValue: "ac3")
  public static let amr = AVFileType(rawValue: "amr")
  public static let appleiTT = AVFileType(rawValue: "appleiTT")
  public static let avci = AVFileType(rawValue: "avci")
  public static let dcm = AVFileType(rawValue: "dcm")
  public static let eac3 = AVFileType(rawValue: "eac3")
  public static let mobile3GPP2 = AVFileType(rawValue: "mobile3GPP2")
  public static let qta = AVFileType(rawValue: "qta")
}
extension AVPlayer {
  public var videoOutput: AVPlayerVideoOutput? { get { _simKept(self, "videoOutput") ?? nil } set { _simKeep(self, "videoOutput", newValue) } }
  public var audioOutputSuppressedDueToNonMixableAudioRoute: Bool { get { _simKept(self, "audioOutputSuppressedDueToNonMixableAudioRoute") ?? false } set { _simKeep(self, "audioOutputSuppressedDueToNonMixableAudioRoute", newValue) } }
  public var externalPlaybackVideoGravity: AVLayerVideoGravity { get { _simKept(self, "externalPlaybackVideoGravity") ?? _missing() } set { _simKeep(self, "externalPlaybackVideoGravity", newValue) } }
  public var playbackCoordinator: AVPlayerPlaybackCoordinator { get { _simKept(self, "playbackCoordinator") ?? _missing() } set { _simKeep(self, "playbackCoordinator", newValue) } }
  public var sourceClock: CMClock? { get { _simKept(self, "sourceClock") ?? nil } set { _simKeep(self, "sourceClock", newValue) } }
  public var masterClock: CMClock? { get { _simKept(self, "masterClock") ?? nil } set { _simKeep(self, "masterClock", newValue) } }
  public var preventsAutomaticBackgroundingDuringVideoPlayback: Bool { get { _simKept(self, "preventsAutomaticBackgroundingDuringVideoPlayback") ?? false } set { _simKeep(self, "preventsAutomaticBackgroundingDuringVideoPlayback", newValue) } }
  public var isOutputObscuredDueToInsufficientExternalProtection: Bool { get { _simKept(self, "isOutputObscuredDueToInsufficientExternalProtection") ?? false } set { _simKeep(self, "isOutputObscuredDueToInsufficientExternalProtection", newValue) } }
  public var audioOutputDeviceUniqueID: String? { get { _simKept(self, "audioOutputDeviceUniqueID") ?? nil } set { _simKeep(self, "audioOutputDeviceUniqueID", newValue) } }
  public var preferredVideoDecoderGPURegistryID: UInt64 { get { _simKept(self, "preferredVideoDecoderGPURegistryID") ?? 0 } set { _simKeep(self, "preferredVideoDecoderGPURegistryID", newValue) } }
  public var networkResourcePriority: AVPlayer.NetworkResourcePriority { get { _simKept(self, "networkResourcePriority") ?? .`default` } set { _simKeep(self, "networkResourcePriority", newValue) } }
  public var allowsAirPlayVideo: Bool { get { _simKept(self, "allowsAirPlayVideo") ?? false } set { _simKeep(self, "allowsAirPlayVideo", newValue) } }
  public var isAirPlayVideoActive: Bool { get { _simKept(self, "isAirPlayVideoActive") ?? false } set { _simKeep(self, "isAirPlayVideoActive", newValue) } }
  public var usesAirPlayVideoWhileAirPlayScreenIsActive: Bool { get { _simKept(self, "usesAirPlayVideoWhileAirPlayScreenIsActive") ?? false } set { _simKeep(self, "usesAirPlayVideoWhileAirPlayScreenIsActive", newValue) } }
  public var isClosedCaptionDisplayEnabled: Bool { get { _simKept(self, "isClosedCaptionDisplayEnabled") ?? false } set { _simKeep(self, "isClosedCaptionDisplayEnabled", newValue) } }
  public var allowsCaptureOfClearKeyVideo: Bool { get { _simKept(self, "allowsCaptureOfClearKeyVideo") ?? false } set { _simKeep(self, "allowsCaptureOfClearKeyVideo", newValue) } }
  public var disconnectedFromSystemAudio: Bool { get { _simKept(self, "disconnectedFromSystemAudio") ?? false } set { _simKeep(self, "disconnectedFromSystemAudio", newValue) } }
  public func setDisconnectedFromSystemAudio(_ a: Bool, completionHandler: (() -> Void)? = nil) { completionHandler?() }
  public func setDisconnectedFromSystemAudio(_ a: Bool) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in setDisconnectedFromSystemAudio(a, completionHandler: { done.resume(returning: ()) }) } }
}
extension AVPlayer.WaitingReason {
}
extension AVPlayerItem {
  public var allowedAudioSpatializationFormats: AVAudioSpatializationFormats { get { _simKept(self, "allowedAudioSpatializationFormats") ?? [] } set { _simKeep(self, "allowedAudioSpatializationFormats", newValue) } }
  public var isAudioSpatializationAllowed: Bool { get { _simKept(self, "isAudioSpatializationAllowed") ?? false } set { _simKeep(self, "isAudioSpatializationAllowed", newValue) } }
  public var canPlayFastReverse: Bool { get { _simKept(self, "canPlayFastReverse") ?? false } set { _simKeep(self, "canPlayFastReverse", newValue) } }
  public var canPlaySlowForward: Bool { get { _simKept(self, "canPlaySlowForward") ?? false } set { _simKeep(self, "canPlaySlowForward", newValue) } }
  public var canPlaySlowReverse: Bool { get { _simKept(self, "canPlaySlowReverse") ?? false } set { _simKeep(self, "canPlaySlowReverse", newValue) } }
  public var canStepForward: Bool { get { _simKept(self, "canStepForward") ?? false } set { _simKeep(self, "canStepForward", newValue) } }
  public var canStepBackward: Bool { get { _simKept(self, "canStepBackward") ?? false } set { _simKeep(self, "canStepBackward", newValue) } }
  public var preferredCustomMediaSelectionSchemes: [AVCustomMediaSelectionScheme] { get { _simKept(self, "preferredCustomMediaSelectionSchemes") ?? [] } set { _simKeep(self, "preferredCustomMediaSelectionSchemes", newValue) } }
  public var currentMediaSelection: AVMediaSelection { get { _simKept(self, "currentMediaSelection") ?? _missing() } set { _simKeep(self, "currentMediaSelection", newValue) } }
  public var variantPreferences: AVVariantPreferences { get { _simKept(self, "variantPreferences") ?? [] } set { _simKeep(self, "variantPreferences", newValue) } }
  public var startsOnFirstEligibleVariant: Bool { get { _simKept(self, "startsOnFirstEligibleVariant") ?? false } set { _simKeep(self, "startsOnFirstEligibleVariant", newValue) } }
  public var integratedTimeline: AVPlayerItemIntegratedTimeline { get { _simKept(self, "integratedTimeline") ?? _missing() } set { _simKeep(self, "integratedTimeline", newValue) } }
  public var automaticallyHandlesInterstitialEvents: Bool { get { _simKept(self, "automaticallyHandlesInterstitialEvents") ?? false } set { _simKeep(self, "automaticallyHandlesInterstitialEvents", newValue) } }
  public var translatesPlayerInterstitialEvents: Bool { get { _simKept(self, "translatesPlayerInterstitialEvents") ?? false } set { _simKeep(self, "translatesPlayerInterstitialEvents", newValue) } }
  public var template: AVPlayerItem? { get { _simKept(self, "template") ?? nil } set { _simKeep(self, "template", newValue) } }
  public var timebase: CMTimebase? { get { _simKept(self, "timebase") ?? nil } set { _simKeep(self, "timebase", newValue) } }
  public var preferredMaximumResolutionForExpensiveNetworks: CGSize { get { _simKept(self, "preferredMaximumResolutionForExpensiveNetworks") ?? .zero } set { _simKeep(self, "preferredMaximumResolutionForExpensiveNetworks", newValue) } }
  public var textStyleRules: [AVTextStyleRule]? { get { _simKept(self, "textStyleRules") ?? nil } set { _simKeep(self, "textStyleRules", newValue) } }
  public var recommendedTimeOffsetFromLive: CMTime { get { _simKept(self, "recommendedTimeOffsetFromLive") ?? .invalid } set { _simKeep(self, "recommendedTimeOffsetFromLive", newValue) } }
  public var configuredTimeOffsetFromLive: CMTime { get { _simKept(self, "configuredTimeOffsetFromLive") ?? .invalid } set { _simKeep(self, "configuredTimeOffsetFromLive", newValue) } }
  public var videoApertureMode: AVVideoApertureMode { get { _simKept(self, "videoApertureMode") ?? _missing() } set { _simKeep(self, "videoApertureMode", newValue) } }
  public var nowPlayingInfo: [String : Any]? { get { _simKept(self, "nowPlayingInfo") ?? nil } set { _simKeep(self, "nowPlayingInfo", newValue) } }
  public var appliesPerFrameHDRDisplayMetadata: Bool { get { _simKept(self, "appliesPerFrameHDRDisplayMetadata") ?? false } set { _simKeep(self, "appliesPerFrameHDRDisplayMetadata", newValue) } }
  public var videoComposition: AVVideoComposition? { get { _simKept(self, "videoComposition") ?? nil } set { _simKeep(self, "videoComposition", newValue) } }
  public var customVideoCompositor: (any AVVideoCompositing)? { get { _simKept(self, "customVideoCompositor") ?? nil } set { _simKeep(self, "customVideoCompositor", newValue) } }
  public var seekingWaitsForVideoCompositionRendering: Bool { get { _simKept(self, "seekingWaitsForVideoCompositionRendering") ?? false } set { _simKeep(self, "seekingWaitsForVideoCompositionRendering", newValue) } }
  public var audioMix: AVAudioMix? { get { _simKept(self, "audioMix") ?? nil } set { _simKeep(self, "audioMix", newValue) } }
  public var outputs: [AVPlayerItemOutput] { get { _simKept(self, "outputs") ?? [] } set { _simKeep(self, "outputs", newValue) } }
  public var mediaDataCollectors: [AVPlayerItemMediaDataCollector] { get { _simKept(self, "mediaDataCollectors") ?? [] } set { _simKeep(self, "mediaDataCollectors", newValue) } }
  public var isContentAuthorizedForPlayback: Bool { get { _simKept(self, "isContentAuthorizedForPlayback") ?? false } set { _simKeep(self, "isContentAuthorizedForPlayback", newValue) } }
  public var isAuthorizationRequiredForPlayback: Bool { get { _simKept(self, "isAuthorizationRequiredForPlayback") ?? false } set { _simKeep(self, "isAuthorizationRequiredForPlayback", newValue) } }
  public var isApplicationAuthorizedForPlayback: Bool { get { _simKept(self, "isApplicationAuthorizedForPlayback") ?? false } set { _simKeep(self, "isApplicationAuthorizedForPlayback", newValue) } }
  public var contentAuthorizationRequestStatus: AVContentAuthorizationStatus { get { _simKept(self, "contentAuthorizationRequestStatus") ?? .unknown } set { _simKeep(self, "contentAuthorizationRequestStatus", newValue) } }
  public var timedMetadata: [AVMetadataItem]? { get { _simKept(self, "timedMetadata") ?? nil } set { _simKeep(self, "timedMetadata", newValue) } }
  public var interstitialEventIdentifier: String? { get { _simKept(self, "interstitialEventIdentifier") ?? nil } set { _simKeep(self, "interstitialEventIdentifier", newValue) } }
}
extension AVPlayerItemTrack {
  public var currentVideoFrameRate: Float { get { _simKept(self, "currentVideoFrameRate") ?? 0 } set { _simKeep(self, "currentVideoFrameRate", newValue) } }
  public var videoFieldMode: String? { get { _simKept(self, "videoFieldMode") ?? nil } set { _simKeep(self, "videoFieldMode", newValue) } }
}
extension AVPlayerItemIntegratedTimeline {
  public func seek(to: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  public func seek(to: Date, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  @discardableResult public func seek(to: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in seek(to: to, toleranceBefore: toleranceBefore, toleranceAfter: toleranceAfter, completionHandler: { x in done.resume(returning: x) }) } }
  @discardableResult public func seek(to: Date) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in seek(to: to, completionHandler: { x in done.resume(returning: x) }) } }
}
extension AVAssetDownloadTask {
  public var urlAsset: AVURLAsset { get { _simKept(self, "urlAsset") ?? _missing() } set { _simKeep(self, "urlAsset", newValue) } }
}
extension AVAggregateAssetDownloadTask {
  public var urlAsset: AVURLAsset { get { _simKept(self, "urlAsset") ?? _missing() } set { _simKeep(self, "urlAsset", newValue) } }
}
extension AVAssetResourceLoader {
  public var sendsCommonMediaClientDataAsHTTPHeaders: Bool { get { _simKept(self, "sendsCommonMediaClientDataAsHTTPHeaders") ?? false } set { _simKeep(self, "sendsCommonMediaClientDataAsHTTPHeaders", newValue) } }
}
extension AVAssetResourceLoadingRequest {
  public var requestor: AVAssetResourceLoadingRequestor { get { _simKept(self, "requestor") ?? _missing() } set { _simKeep(self, "requestor", newValue) } }
}
extension AVAssetResourceLoadingContentInformationRequest {
  public var isEntireLengthAvailableOnDemand: Bool { get { _simKept(self, "isEntireLengthAvailableOnDemand") ?? false } set { _simKeep(self, "isEntireLengthAvailableOnDemand", newValue) } }
}
extension AVSampleBufferRenderSynchronizer {
  public func removeRenderer(_ a: any AVQueuedSampleBufferRendering, at: CMTime, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  @discardableResult public func removeRenderer(_ a: any AVQueuedSampleBufferRendering, at: CMTime) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in removeRenderer(a, at: at, completionHandler: { x in done.resume(returning: x) }) } }
}
extension AVSampleBufferDisplayLayer {
  public var isOutputObscuredDueToInsufficientExternalProtection: Bool { get { _simKept(self, "isOutputObscuredDueToInsufficientExternalProtection") ?? false } set { _simKeep(self, "isOutputObscuredDueToInsufficientExternalProtection", newValue) } }
}
extension AVSampleBufferVideoRenderer {
  public var presentationTimeExpectation: AVSampleBufferVideoRenderer.PresentationTimeExpectation { get { _simKept(self, "presentationTimeExpectation") ?? .none } set { _simKeep(self, "presentationTimeExpectation", newValue) } }
  public var recommendedPixelBufferAttributes: CVPixelBufferAttributes { get { _simKept(self, "recommendedPixelBufferAttributes") ?? _missing() } set { _simKeep(self, "recommendedPixelBufferAttributes", newValue) } }
}
extension AVAudioTimePitchAlgorithm {
  public static let lowQualityZeroLatency = AVAudioTimePitchAlgorithm(rawValue: "lowQualityZeroLatency")
}
extension AVCaptureSession {
  public var connections: [AVCaptureConnection] { get { _simKept(self, "connections") ?? [] } set { _simKeep(self, "connections", newValue) } }
  public var isManualDeferredStartSupported: Bool { get { _simKept(self, "isManualDeferredStartSupported") ?? false } set { _simKeep(self, "isManualDeferredStartSupported", newValue) } }
  public var automaticallyRunsDeferredStart: Bool { get { _simKept(self, "automaticallyRunsDeferredStart") ?? false } set { _simKeep(self, "automaticallyRunsDeferredStart", newValue) } }
  public var deferredStartDelegate: (any AVCaptureSessionDeferredStartDelegate)? { get { _simKept(self, "deferredStartDelegate") ?? nil } set { _simKeep(self, "deferredStartDelegate", newValue) } }
  public var supportsControls: Bool { get { _simKept(self, "supportsControls") ?? false } set { _simKeep(self, "supportsControls", newValue) } }
  public var maxControlsCount: Int { get { _simKept(self, "maxControlsCount") ?? 0 } set { _simKeep(self, "maxControlsCount", newValue) } }
  public var controls: [AVCaptureControl] { get { _simKept(self, "controls") ?? [] } set { _simKeep(self, "controls", newValue) } }
  public var controlsDelegate: (any AVCaptureSessionControlsDelegate)? { get { _simKept(self, "controlsDelegate") ?? nil } set { _simKeep(self, "controlsDelegate", newValue) } }
  public var controlsDelegateCallbackQueue: DispatchQueue? { get { _simKept(self, "controlsDelegateCallbackQueue") ?? nil } set { _simKeep(self, "controlsDelegateCallbackQueue", newValue) } }
  public var isInterrupted: Bool { get { _simKept(self, "isInterrupted") ?? false } set { _simKeep(self, "isInterrupted", newValue) } }
  public var isMultitaskingCameraAccessSupported: Bool { get { _simKept(self, "isMultitaskingCameraAccessSupported") ?? false } set { _simKeep(self, "isMultitaskingCameraAccessSupported", newValue) } }
  public var isMultitaskingCameraAccessEnabled: Bool { get { _simKept(self, "isMultitaskingCameraAccessEnabled") ?? false } set { _simKeep(self, "isMultitaskingCameraAccessEnabled", newValue) } }
  public var usesApplicationAudioSession: Bool { get { _simKept(self, "usesApplicationAudioSession") ?? false } set { _simKeep(self, "usesApplicationAudioSession", newValue) } }
  public var configuresApplicationAudioSessionToMixWithOthers: Bool { get { _simKept(self, "configuresApplicationAudioSessionToMixWithOthers") ?? false } set { _simKeep(self, "configuresApplicationAudioSessionToMixWithOthers", newValue) } }
  public var configuresApplicationAudioSessionForBluetoothHighQualityRecording: Bool { get { _simKept(self, "configuresApplicationAudioSessionForBluetoothHighQualityRecording") ?? false } set { _simKeep(self, "configuresApplicationAudioSessionForBluetoothHighQualityRecording", newValue) } }
  public var automaticallyConfiguresCaptureDeviceForWideColor: Bool { get { _simKept(self, "automaticallyConfiguresCaptureDeviceForWideColor") ?? false } set { _simKeep(self, "automaticallyConfiguresCaptureDeviceForWideColor", newValue) } }
  public var synchronizationClock: CMClock? { get { _simKept(self, "synchronizationClock") ?? nil } set { _simKeep(self, "synchronizationClock", newValue) } }
  public var masterClock: CMClock? { get { _simKept(self, "masterClock") ?? nil } set { _simKeep(self, "masterClock", newValue) } }
}
extension AVCaptureSession.Preset {
}
extension AVCaptureInput {
  public var ports: [AVCaptureInput.Port] { get { _simKept(self, "ports") ?? [] } set { _simKeep(self, "ports", newValue) } }
}
extension AVCaptureOutput {
  public var isDeferredStartEnabled: Bool { get { _simKept(self, "isDeferredStartEnabled") ?? false } set { _simKeep(self, "isDeferredStartEnabled", newValue) } }
  public var isDeferredStartSupported: Bool { get { _simKept(self, "isDeferredStartSupported") ?? false } set { _simKeep(self, "isDeferredStartSupported", newValue) } }
}
extension AVCaptureConnection {
  public var isActive: Bool { get { _simKept(self, "isActive") ?? false } set { _simKeep(self, "isActive", newValue) } }
  public var inputPorts: [AVCaptureInput.Port] { get { _simKept(self, "inputPorts") ?? [] } set { _simKeep(self, "inputPorts", newValue) } }
  public var output: AVCaptureOutput? { get { _simKept(self, "output") ?? nil } set { _simKeep(self, "output", newValue) } }
  public var videoPreviewLayer: AVCaptureVideoPreviewLayer? { get { _simKept(self, "videoPreviewLayer") ?? nil } set { _simKeep(self, "videoPreviewLayer", newValue) } }
  public var audioChannels: [AVCaptureAudioChannel] { get { _simKept(self, "audioChannels") ?? [] } set { _simKeep(self, "audioChannels", newValue) } }
  public var isVideoStabilizationSupported: Bool { get { _simKept(self, "isVideoStabilizationSupported") ?? false } set { _simKeep(self, "isVideoStabilizationSupported", newValue) } }
  public var activeVideoStabilizationMode: AVCaptureVideoStabilizationMode { get { _simKept(self, "activeVideoStabilizationMode") ?? .off } set { _simKeep(self, "activeVideoStabilizationMode", newValue) } }
  public var preferredVideoStabilizationMode: AVCaptureVideoStabilizationMode { get { _simKept(self, "preferredVideoStabilizationMode") ?? .off } set { _simKeep(self, "preferredVideoStabilizationMode", newValue) } }
  public var isCameraIntrinsicMatrixDeliverySupported: Bool { get { _simKept(self, "isCameraIntrinsicMatrixDeliverySupported") ?? false } set { _simKeep(self, "isCameraIntrinsicMatrixDeliverySupported", newValue) } }
  public var isCameraIntrinsicMatrixDeliveryEnabled: Bool { get { _simKept(self, "isCameraIntrinsicMatrixDeliveryEnabled") ?? false } set { _simKeep(self, "isCameraIntrinsicMatrixDeliveryEnabled", newValue) } }
  public var isVideoMinFrameDurationSupported: Bool { get { _simKept(self, "isVideoMinFrameDurationSupported") ?? false } set { _simKeep(self, "isVideoMinFrameDurationSupported", newValue) } }
  public var videoMinFrameDuration: CMTime { get { _simKept(self, "videoMinFrameDuration") ?? .invalid } set { _simKeep(self, "videoMinFrameDuration", newValue) } }
  public var isVideoMaxFrameDurationSupported: Bool { get { _simKept(self, "isVideoMaxFrameDurationSupported") ?? false } set { _simKeep(self, "isVideoMaxFrameDurationSupported", newValue) } }
  public var videoMaxFrameDuration: CMTime { get { _simKept(self, "videoMaxFrameDuration") ?? .invalid } set { _simKeep(self, "videoMaxFrameDuration", newValue) } }
  public var videoMaxScaleAndCropFactor: CGFloat { get { _simKept(self, "videoMaxScaleAndCropFactor") ?? 0 } set { _simKeep(self, "videoMaxScaleAndCropFactor", newValue) } }
  public var videoScaleAndCropFactor: CGFloat { get { _simKept(self, "videoScaleAndCropFactor") ?? 0 } set { _simKeep(self, "videoScaleAndCropFactor", newValue) } }
  public var isVideoFieldModeSupported: Bool { get { _simKept(self, "isVideoFieldModeSupported") ?? false } set { _simKeep(self, "isVideoFieldModeSupported", newValue) } }
  public var videoFieldMode: AVVideoFieldMode { get { _simKept(self, "videoFieldMode") ?? .both } set { _simKeep(self, "videoFieldMode", newValue) } }
  public var isVideoStabilizationEnabled: Bool { get { _simKept(self, "isVideoStabilizationEnabled") ?? false } set { _simKeep(self, "isVideoStabilizationEnabled", newValue) } }
  public var enablesVideoStabilizationWhenAvailable: Bool { get { _simKept(self, "enablesVideoStabilizationWhenAvailable") ?? false } set { _simKeep(self, "enablesVideoStabilizationWhenAvailable", newValue) } }
  public var automaticallyEnablesLowLightVideoNoiseReduction: Bool { get { _simKept(self, "automaticallyEnablesLowLightVideoNoiseReduction") ?? false } set { _simKeep(self, "automaticallyEnablesLowLightVideoNoiseReduction", newValue) } }
  public var isLowLightVideoNoiseReductionEnabled: Bool { get { _simKept(self, "isLowLightVideoNoiseReductionEnabled") ?? false } set { _simKeep(self, "isLowLightVideoNoiseReductionEnabled", newValue) } }
  public var isLowLightVideoNoiseReductionSupported: Bool { get { _simKept(self, "isLowLightVideoNoiseReductionSupported") ?? false } set { _simKeep(self, "isLowLightVideoNoiseReductionSupported", newValue) } }
}
extension AVCaptureDevice {
  public var modelID: String { get { _simKept(self, "modelID") ?? "" } set { _simKeep(self, "modelID", newValue) } }
  public var manufacturer: String { get { _simKept(self, "manufacturer") ?? "" } set { _simKeep(self, "manufacturer", newValue) } }
  public var isConnected: Bool { get { _simKept(self, "isConnected") ?? false } set { _simKeep(self, "isConnected", newValue) } }
  public var isSuspended: Bool { get { _simKept(self, "isSuspended") ?? false } set { _simKeep(self, "isSuspended", newValue) } }
  public var isInUseByAnotherApplication: Bool { get { _simKept(self, "isInUseByAnotherApplication") ?? false } set { _simKeep(self, "isInUseByAnotherApplication", newValue) } }
  public var transportType: Int32 { get { _simKept(self, "transportType") ?? 0 } set { _simKeep(self, "transportType", newValue) } }
  public var activeDepthDataFormat: AVCaptureDevice.Format? { get { _simKept(self, "activeDepthDataFormat") ?? nil } set { _simKeep(self, "activeDepthDataFormat", newValue) } }
  public var activeDepthDataMinFrameDuration: CMTime { get { _simKept(self, "activeDepthDataMinFrameDuration") ?? .invalid } set { _simKeep(self, "activeDepthDataMinFrameDuration", newValue) } }
  public var isSmoothAutoFocusSupported: Bool { get { _simKept(self, "isSmoothAutoFocusSupported") ?? false } set { _simKeep(self, "isSmoothAutoFocusSupported", newValue) } }
  public var isSmoothAutoFocusEnabled: Bool { get { _simKept(self, "isSmoothAutoFocusEnabled") ?? false } set { _simKeep(self, "isSmoothAutoFocusEnabled", newValue) } }
  public var isFaceDrivenAutoFocusEnabled: Bool { get { _simKept(self, "isFaceDrivenAutoFocusEnabled") ?? false } set { _simKeep(self, "isFaceDrivenAutoFocusEnabled", newValue) } }
  public var automaticallyAdjustsFaceDrivenAutoFocusEnabled: Bool { get { _simKept(self, "automaticallyAdjustsFaceDrivenAutoFocusEnabled") ?? false } set { _simKeep(self, "automaticallyAdjustsFaceDrivenAutoFocusEnabled", newValue) } }
  public var isAutoFocusRangeRestrictionSupported: Bool { get { _simKept(self, "isAutoFocusRangeRestrictionSupported") ?? false } set { _simKeep(self, "isAutoFocusRangeRestrictionSupported", newValue) } }
  public var autoFocusRangeRestriction: AVCaptureDevice.AutoFocusRangeRestriction { get { _simKept(self, "autoFocusRangeRestriction") ?? .none } set { _simKeep(self, "autoFocusRangeRestriction", newValue) } }
  public var isFocusRectOfInterestSupported: Bool { get { _simKept(self, "isFocusRectOfInterestSupported") ?? false } set { _simKeep(self, "isFocusRectOfInterestSupported", newValue) } }
  public var focusRectOfInterest: CGRect { get { _simKept(self, "focusRectOfInterest") ?? .zero } set { _simKeep(self, "focusRectOfInterest", newValue) } }
  public var minFocusRectOfInterestSize: CGSize { get { _simKept(self, "minFocusRectOfInterestSize") ?? .zero } set { _simKeep(self, "minFocusRectOfInterestSize", newValue) } }
  public var isAdjustingFocus: Bool { get { _simKept(self, "isAdjustingFocus") ?? false } set { _simKeep(self, "isAdjustingFocus", newValue) } }
  public var isLockingFocusWithCustomLensPositionSupported: Bool { get { _simKept(self, "isLockingFocusWithCustomLensPositionSupported") ?? false } set { _simKeep(self, "isLockingFocusWithCustomLensPositionSupported", newValue) } }
  public var lensPosition: Float { get { _simKept(self, "lensPosition") ?? 0 } set { _simKeep(self, "lensPosition", newValue) } }
  public var isExposureRectOfInterestSupported: Bool { get { _simKept(self, "isExposureRectOfInterestSupported") ?? false } set { _simKeep(self, "isExposureRectOfInterestSupported", newValue) } }
  public var exposureRectOfInterest: CGRect { get { _simKept(self, "exposureRectOfInterest") ?? .zero } set { _simKeep(self, "exposureRectOfInterest", newValue) } }
  public var minExposureRectOfInterestSize: CGSize { get { _simKept(self, "minExposureRectOfInterestSize") ?? .zero } set { _simKeep(self, "minExposureRectOfInterestSize", newValue) } }
  public var isFaceDrivenAutoExposureEnabled: Bool { get { _simKept(self, "isFaceDrivenAutoExposureEnabled") ?? false } set { _simKeep(self, "isFaceDrivenAutoExposureEnabled", newValue) } }
  public var automaticallyAdjustsFaceDrivenAutoExposureEnabled: Bool { get { _simKept(self, "automaticallyAdjustsFaceDrivenAutoExposureEnabled") ?? false } set { _simKeep(self, "automaticallyAdjustsFaceDrivenAutoExposureEnabled", newValue) } }
  public var isAdjustingExposure: Bool { get { _simKept(self, "isAdjustingExposure") ?? false } set { _simKeep(self, "isAdjustingExposure", newValue) } }
  public var exposureTargetOffset: Float { get { _simKept(self, "exposureTargetOffset") ?? 0 } set { _simKeep(self, "exposureTargetOffset", newValue) } }
  public var exposureTargetBias: Float { get { _simKept(self, "exposureTargetBias") ?? 0 } set { _simKeep(self, "exposureTargetBias", newValue) } }
  public var minExposureTargetBias: Float { get { _simKept(self, "minExposureTargetBias") ?? 0 } set { _simKeep(self, "minExposureTargetBias", newValue) } }
  public var maxExposureTargetBias: Float { get { _simKept(self, "maxExposureTargetBias") ?? 0 } set { _simKeep(self, "maxExposureTargetBias", newValue) } }
  public var exposureDuration: CMTime { get { _simKept(self, "exposureDuration") ?? .invalid } set { _simKeep(self, "exposureDuration", newValue) } }
  public var iso: Float { get { _simKept(self, "iso") ?? 0 } set { _simKeep(self, "iso", newValue) } }
  public var lensAperture: Float { get { _simKept(self, "lensAperture") ?? 0 } set { _simKeep(self, "lensAperture", newValue) } }
  public var activeMaxExposureDuration: CMTime { get { _simKept(self, "activeMaxExposureDuration") ?? .invalid } set { _simKeep(self, "activeMaxExposureDuration", newValue) } }
  public var automaticallyAdjustsExposureDuration: Bool { get { _simKept(self, "automaticallyAdjustsExposureDuration") ?? false } set { _simKeep(self, "automaticallyAdjustsExposureDuration", newValue) } }
  public var automaticallyAdjustsISO: Bool { get { _simKept(self, "automaticallyAdjustsISO") ?? false } set { _simKeep(self, "automaticallyAdjustsISO", newValue) } }
  public var automaticallyAdjustsLensAperture: Bool { get { _simKept(self, "automaticallyAdjustsLensAperture") ?? false } set { _simKeep(self, "automaticallyAdjustsLensAperture", newValue) } }
  public var autoExposureLensApertureRateLimit: Float { get { _simKept(self, "autoExposureLensApertureRateLimit") ?? 0 } set { _simKeep(self, "autoExposureLensApertureRateLimit", newValue) } }
  public var activeExposureSignals: Set<AVCaptureDeviceExposureSignal> { get { _simKept(self, "activeExposureSignals") ?? [] } set { _simKeep(self, "activeExposureSignals", newValue) } }
  public var enabledExposureSignals: Set<AVCaptureDeviceExposureSignal> { get { _simKept(self, "enabledExposureSignals") ?? [] } set { _simKeep(self, "enabledExposureSignals", newValue) } }
  public var supportedExposureSignals: Set<AVCaptureDeviceExposureSignal> { get { _simKept(self, "supportedExposureSignals") ?? [] } set { _simKeep(self, "supportedExposureSignals", newValue) } }
  public var automaticallyEnablesExposureSignals: Bool { get { _simKept(self, "automaticallyEnablesExposureSignals") ?? false } set { _simKeep(self, "automaticallyEnablesExposureSignals", newValue) } }
  public var isAdjustingWhiteBalance: Bool { get { _simKept(self, "isAdjustingWhiteBalance") ?? false } set { _simKeep(self, "isAdjustingWhiteBalance", newValue) } }
  public var grayWorldDeviceWhiteBalanceGains: AVCaptureDevice.WhiteBalanceGains { get { _simKept(self, "grayWorldDeviceWhiteBalanceGains") ?? _missing() } set { _simKeep(self, "grayWorldDeviceWhiteBalanceGains", newValue) } }
  public var maxWhiteBalanceGain: Float { get { _simKept(self, "maxWhiteBalanceGain") ?? 0 } set { _simKeep(self, "maxWhiteBalanceGain", newValue) } }
  public var isLockingWhiteBalanceWithCustomDeviceGainsSupported: Bool { get { _simKept(self, "isLockingWhiteBalanceWithCustomDeviceGainsSupported") ?? false } set { _simKeep(self, "isLockingWhiteBalanceWithCustomDeviceGainsSupported", newValue) } }
  public var isFlashAvailable: Bool { get { _simKept(self, "isFlashAvailable") ?? false } set { _simKeep(self, "isFlashAvailable", newValue) } }
  public var isFlashActive: Bool { get { _simKept(self, "isFlashActive") ?? false } set { _simKeep(self, "isFlashActive", newValue) } }
  public var flashMode: AVCaptureDevice.FlashMode { get { _simKept(self, "flashMode") ?? .off } set { _simKeep(self, "flashMode", newValue) } }
  public var isTorchActive: Bool { get { _simKept(self, "isTorchActive") ?? false } set { _simKeep(self, "isTorchActive", newValue) } }
  public var torchLevel: Float { get { _simKept(self, "torchLevel") ?? 0 } set { _simKeep(self, "torchLevel", newValue) } }
  public var isLowLightBoostSupported: Bool { get { _simKept(self, "isLowLightBoostSupported") ?? false } set { _simKeep(self, "isLowLightBoostSupported", newValue) } }
  public var isLowLightBoostEnabled: Bool { get { _simKept(self, "isLowLightBoostEnabled") ?? false } set { _simKeep(self, "isLowLightBoostEnabled", newValue) } }
  public var automaticallyEnablesLowLightBoostWhenAvailable: Bool { get { _simKept(self, "automaticallyEnablesLowLightBoostWhenAvailable") ?? false } set { _simKeep(self, "automaticallyEnablesLowLightBoostWhenAvailable", newValue) } }
  public var automaticallyAdjustsVideoHDREnabled: Bool { get { _simKept(self, "automaticallyAdjustsVideoHDREnabled") ?? false } set { _simKeep(self, "automaticallyAdjustsVideoHDREnabled", newValue) } }
  public var isVideoHDREnabled: Bool { get { _simKept(self, "isVideoHDREnabled") ?? false } set { _simKeep(self, "isVideoHDREnabled", newValue) } }
  public var isGlobalToneMappingEnabled: Bool { get { _simKept(self, "isGlobalToneMappingEnabled") ?? false } set { _simKeep(self, "isGlobalToneMappingEnabled", newValue) } }
  public var activeColorSpace: AVCaptureColorSpace { get { _simKept(self, "activeColorSpace") ?? .sRGB } set { _simKeep(self, "activeColorSpace", newValue) } }
  public var isRampingVideoZoom: Bool { get { _simKept(self, "isRampingVideoZoom") ?? false } set { _simKeep(self, "isRampingVideoZoom", newValue) } }
  public var dualCameraSwitchOverVideoZoomFactor: CGFloat { get { _simKept(self, "dualCameraSwitchOverVideoZoomFactor") ?? 0 } set { _simKeep(self, "dualCameraSwitchOverVideoZoomFactor", newValue) } }
  public var displayVideoZoomFactorMultiplier: CGFloat { get { _simKept(self, "displayVideoZoomFactorMultiplier") ?? 0 } set { _simKeep(self, "displayVideoZoomFactorMultiplier", newValue) } }
  public var isGeometricDistortionCorrectionSupported: Bool { get { _simKept(self, "isGeometricDistortionCorrectionSupported") ?? false } set { _simKeep(self, "isGeometricDistortionCorrectionSupported", newValue) } }
  public var isGeometricDistortionCorrectionEnabled: Bool { get { _simKept(self, "isGeometricDistortionCorrectionEnabled") ?? false } set { _simKeep(self, "isGeometricDistortionCorrectionEnabled", newValue) } }
  public var cinematicVideoCaptureSceneMonitoringStatuses: Set<AVCaptureSceneMonitoringStatus> { get { _simKept(self, "cinematicVideoCaptureSceneMonitoringStatuses") ?? [] } set { _simKeep(self, "cinematicVideoCaptureSceneMonitoringStatuses", newValue) } }
  public var smartFramingMonitor: AVCaptureSmartFramingMonitor? { get { _simKept(self, "smartFramingMonitor") ?? nil } set { _simKeep(self, "smartFramingMonitor", newValue) } }
  public var dynamicAspectRatio: AVCaptureDevice.AspectRatio? { get { _simKept(self, "dynamicAspectRatio") ?? nil } set { _simKeep(self, "dynamicAspectRatio", newValue) } }
  public var dynamicDimensions: CMVideoDimensions { get { _simKept(self, "dynamicDimensions") ?? _missing() } set { _simKeep(self, "dynamicDimensions", newValue) } }
  public var isAutoVideoFrameRateEnabled: Bool { get { _simKept(self, "isAutoVideoFrameRateEnabled") ?? false } set { _simKeep(self, "isAutoVideoFrameRateEnabled", newValue) } }
  public var spatialCaptureDiscomfortReasons: Set<AVSpatialCaptureDiscomfortReason> { get { _simKept(self, "spatialCaptureDiscomfortReasons") ?? [] } set { _simKeep(self, "spatialCaptureDiscomfortReasons", newValue) } }
  public var isContinuityCamera: Bool { get { _simKept(self, "isContinuityCamera") ?? false } set { _simKeep(self, "isContinuityCamera", newValue) } }
  public var companionDeskViewCamera: AVCaptureDevice? { get { _simKept(self, "companionDeskViewCamera") ?? nil } set { _simKeep(self, "companionDeskViewCamera", newValue) } }
  public var canPerformReactionEffects: Bool { get { _simKept(self, "canPerformReactionEffects") ?? false } set { _simKeep(self, "canPerformReactionEffects", newValue) } }
  public var availableReactionTypes: Set<AVCaptureReactionType> { get { _simKept(self, "availableReactionTypes") ?? [] } set { _simKeep(self, "availableReactionTypes", newValue) } }
  public var reactionEffectsInProgress: [AVCaptureReactionEffectState] { get { _simKept(self, "reactionEffectsInProgress") ?? [] } set { _simKeep(self, "reactionEffectsInProgress", newValue) } }
  public var isCenterStageActive: Bool { get { _simKept(self, "isCenterStageActive") ?? false } set { _simKeep(self, "isCenterStageActive", newValue) } }
  public var centerStageRectOfInterest: CGRect { get { _simKept(self, "centerStageRectOfInterest") ?? .zero } set { _simKeep(self, "centerStageRectOfInterest", newValue) } }
  public var isStudioLightActive: Bool { get { _simKept(self, "isStudioLightActive") ?? false } set { _simKeep(self, "isStudioLightActive", newValue) } }
  public var isPortraitEffectActive: Bool { get { _simKept(self, "isPortraitEffectActive") ?? false } set { _simKeep(self, "isPortraitEffectActive", newValue) } }
  public var isBackgroundReplacementActive: Bool { get { _simKept(self, "isBackgroundReplacementActive") ?? false } set { _simKeep(self, "isBackgroundReplacementActive", newValue) } }
  public var systemPressureState: AVCaptureDevice.SystemPressureState { get { _simKept(self, "systemPressureState") ?? _missing() } set { _simKeep(self, "systemPressureState", newValue) } }
  public var primaryConstituentDeviceSwitchingBehavior: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior { get { _simKept(self, "primaryConstituentDeviceSwitchingBehavior") ?? .unsupported } set { _simKeep(self, "primaryConstituentDeviceSwitchingBehavior", newValue) } }
  public var primaryConstituentDeviceRestrictedSwitchingBehaviorConditions: AVCaptureDevice.PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions { get { _simKept(self, "primaryConstituentDeviceRestrictedSwitchingBehaviorConditions") ?? [] } set { _simKeep(self, "primaryConstituentDeviceRestrictedSwitchingBehaviorConditions", newValue) } }
  public var activePrimaryConstituentDeviceSwitchingBehavior: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior { get { _simKept(self, "activePrimaryConstituentDeviceSwitchingBehavior") ?? .unsupported } set { _simKeep(self, "activePrimaryConstituentDeviceSwitchingBehavior", newValue) } }
  public var activePrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions: AVCaptureDevice.PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions { get { _simKept(self, "activePrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions") ?? [] } set { _simKeep(self, "activePrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions", newValue) } }
  public var activePrimaryConstituent: AVCaptureDevice? { get { _simKept(self, "activePrimaryConstituent") ?? nil } set { _simKeep(self, "activePrimaryConstituent", newValue) } }
  public var supportedFallbackPrimaryConstituentDevices: [AVCaptureDevice] { get { _simKept(self, "supportedFallbackPrimaryConstituentDevices") ?? [] } set { _simKeep(self, "supportedFallbackPrimaryConstituentDevices", newValue) } }
  public var fallbackPrimaryConstituentDevices: [AVCaptureDevice] { get { _simKept(self, "fallbackPrimaryConstituentDevices") ?? [] } set { _simKeep(self, "fallbackPrimaryConstituentDevices", newValue) } }
  public var transportControlsSupported: Bool { get { _simKept(self, "transportControlsSupported") ?? false } set { _simKeep(self, "transportControlsSupported", newValue) } }
  public var transportControlsPlaybackMode: AVCaptureDevice.TransportControlsPlaybackMode { get { _simKept(self, "transportControlsPlaybackMode") ?? .notPlaying } set { _simKeep(self, "transportControlsPlaybackMode", newValue) } }
  public var inputSources: [AVCaptureDevice.InputSource] { get { _simKept(self, "inputSources") ?? [] } set { _simKeep(self, "inputSources", newValue) } }
  public var activeInputSource: AVCaptureDevice.InputSource? { get { _simKept(self, "activeInputSource") ?? nil } set { _simKeep(self, "activeInputSource", newValue) } }
  public var linkedDevices: [AVCaptureDevice] { get { _simKept(self, "linkedDevices") ?? [] } set { _simKeep(self, "linkedDevices", newValue) } }
  public var nominalFocalLengthIn35mmFilm: Float { get { _simKept(self, "nominalFocalLengthIn35mmFilm") ?? 0 } set { _simKeep(self, "nominalFocalLengthIn35mmFilm", newValue) } }
  public var isCameraLensSmudgeDetectionEnabled: Bool { get { _simKept(self, "isCameraLensSmudgeDetectionEnabled") ?? false } set { _simKeep(self, "isCameraLensSmudgeDetectionEnabled", newValue) } }
  public var cameraLensSmudgeDetectionInterval: CMTime { get { _simKept(self, "cameraLensSmudgeDetectionInterval") ?? .invalid } set { _simKeep(self, "cameraLensSmudgeDetectionInterval", newValue) } }
  public var cameraLensSmudgeDetectionStatus: AVCaptureCameraLensSmudgeDetectionStatus { get { _simKept(self, "cameraLensSmudgeDetectionStatus") ?? .unknown } set { _simKeep(self, "cameraLensSmudgeDetectionStatus", newValue) } }
  public var isFollowingExternalSyncDevice: Bool { get { _simKept(self, "isFollowingExternalSyncDevice") ?? false } set { _simKeep(self, "isFollowingExternalSyncDevice", newValue) } }
  public var minSupportedExternalSyncFrameDuration: CMTime { get { _simKept(self, "minSupportedExternalSyncFrameDuration") ?? .invalid } set { _simKeep(self, "minSupportedExternalSyncFrameDuration", newValue) } }
  public var isVideoFrameDurationLocked: Bool { get { _simKept(self, "isVideoFrameDurationLocked") ?? false } set { _simKeep(self, "isVideoFrameDurationLocked", newValue) } }
  public var minSupportedLockedVideoFrameDuration: CMTime { get { _simKept(self, "minSupportedLockedVideoFrameDuration") ?? .invalid } set { _simKeep(self, "minSupportedLockedVideoFrameDuration", newValue) } }
  public var continuousAutoFocusTrackingLensPositionBias: Float { get { _simKept(self, "continuousAutoFocusTrackingLensPositionBias") ?? 0 } set { _simKeep(self, "continuousAutoFocusTrackingLensPositionBias", newValue) } }
  public var isAdjustingSignalCompensationDelayWhileRunningSupported: Bool { get { _simKept(self, "isAdjustingSignalCompensationDelayWhileRunningSupported") ?? false } set { _simKeep(self, "isAdjustingSignalCompensationDelayWhileRunningSupported", newValue) } }
  public var isContinuousAutoFocusTrackingEnabled: Bool { get { _simKept(self, "isContinuousAutoFocusTrackingEnabled") ?? false } set { _simKeep(self, "isContinuousAutoFocusTrackingEnabled", newValue) } }
  public var isContinuousAutoFocusTrackingSubjectAcquired: Bool { get { _simKept(self, "isContinuousAutoFocusTrackingSubjectAcquired") ?? false } set { _simKeep(self, "isContinuousAutoFocusTrackingSubjectAcquired", newValue) } }
  public var isPrimaryConstituentDeviceSwitchingBehaviorLockedWithDeviceSupported: Bool { get { _simKept(self, "isPrimaryConstituentDeviceSwitchingBehaviorLockedWithDeviceSupported") ?? false } set { _simKeep(self, "isPrimaryConstituentDeviceSwitchingBehaviorLockedWithDeviceSupported", newValue) } }
  public func setFocusModeLocked(lensPosition: Float, completionHandler: ((CMTime) -> Void)? = nil) { completionHandler?(.invalid) }
  public func setExposureTargetBias(_ a: Float, completionHandler: ((CMTime) -> Void)? = nil) { completionHandler?(.invalid) }
  public func setExposureModeCustom(duration: CMTime, iso: Float, completionHandler: ((CMTime) -> Void)? = nil) { completionHandler?(.invalid) }
  public func setExposureModeCustom(lensAperture: Float, duration: CMTime, iso: Float, completionHandler: ((CMTime) -> Void)? = nil) { completionHandler?(.invalid) }
  public func setWhiteBalanceModeLocked(with: AVCaptureDevice.WhiteBalanceGains, completionHandler: ((CMTime) -> Void)? = nil) { completionHandler?(.invalid) }
  public func setWhiteBalanceModeLocked(whiteBalanceTemperatureAndTintValues: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues, handler: ((CMTime) -> Void)? = nil) { handler?(.invalid) }
  public func setDynamicAspectRatio(_ a: AVCaptureDevice.AspectRatio, completionHandler: ((CMTime, (any Error)?) -> Void)? = nil) { completionHandler?(.invalid, _unavailable()) }
  public func setFocusModeLocked(lensPosition: Float) async -> CMTime { await withCheckedContinuation { (done: CheckedContinuation<CMTime, Never>) in setFocusModeLocked(lensPosition: lensPosition, completionHandler: { x in done.resume(returning: x) }) } }
  public func setExposureTargetBias(_ a: Float) async -> CMTime { await withCheckedContinuation { (done: CheckedContinuation<CMTime, Never>) in setExposureTargetBias(a, completionHandler: { x in done.resume(returning: x) }) } }
  public func setExposureModeCustom(duration: CMTime, iso: Float) async -> CMTime { await withCheckedContinuation { (done: CheckedContinuation<CMTime, Never>) in setExposureModeCustom(duration: duration, iso: iso, completionHandler: { x in done.resume(returning: x) }) } }
  public func setExposureModeCustom(lensAperture: Float, duration: CMTime, iso: Float) async -> CMTime { await withCheckedContinuation { (done: CheckedContinuation<CMTime, Never>) in setExposureModeCustom(lensAperture: lensAperture, duration: duration, iso: iso, completionHandler: { x in done.resume(returning: x) }) } }
  public func setWhiteBalanceModeLocked(with: AVCaptureDevice.WhiteBalanceGains) async -> CMTime { await withCheckedContinuation { (done: CheckedContinuation<CMTime, Never>) in setWhiteBalanceModeLocked(with: with, completionHandler: { x in done.resume(returning: x) }) } }
  public func setWhiteBalanceModeLocked(whiteBalanceTemperatureAndTintValues: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues) async -> CMTime { await withCheckedContinuation { (done: CheckedContinuation<CMTime, Never>) in setWhiteBalanceModeLocked(whiteBalanceTemperatureAndTintValues: whiteBalanceTemperatureAndTintValues, handler: { x in done.resume(returning: x) }) } }
  public func setDynamicAspectRatio(_ a: AVCaptureDevice.AspectRatio) async throws -> CMTime { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CMTime, any Error>) in setDynamicAspectRatio(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
extension AVCaptureDevice.DiscoverySession {
  public var supportedMultiCamDeviceSets: [Set<AVCaptureDevice>] { get { _simKept(self, "supportedMultiCamDeviceSets") ?? [] } set { _simKeep(self, "supportedMultiCamDeviceSets", newValue) } }
}
extension AVCaptureDevice.DeviceType {
}
extension AVCaptureDevice.Format {
  public var isSpatialVideoCaptureSupported: Bool { get { _simKept(self, "isSpatialVideoCaptureSupported") ?? false } set { _simKeep(self, "isSpatialVideoCaptureSupported", newValue) } }
  public var isBackgroundReplacementSupported: Bool { get { _simKept(self, "isBackgroundReplacementSupported") ?? false } set { _simKeep(self, "isBackgroundReplacementSupported", newValue) } }
  public var videoFrameRateRangeForBackgroundReplacement: AVFrameRateRange? { get { _simKept(self, "videoFrameRateRangeForBackgroundReplacement") ?? nil } set { _simKeep(self, "videoFrameRateRangeForBackgroundReplacement", newValue) } }
  public var isAutoVideoFrameRateSupported: Bool { get { _simKept(self, "isAutoVideoFrameRateSupported") ?? false } set { _simKeep(self, "isAutoVideoFrameRateSupported", newValue) } }
  public var isVideoBinned: Bool { get { _simKept(self, "isVideoBinned") ?? false } set { _simKeep(self, "isVideoBinned", newValue) } }
  public var isVideoHDRSupported: Bool { get { _simKept(self, "isVideoHDRSupported") ?? false } set { _simKeep(self, "isVideoHDRSupported", newValue) } }
  public var isMultiCamSupported: Bool { get { _simKept(self, "isMultiCamSupported") ?? false } set { _simKeep(self, "isMultiCamSupported", newValue) } }
  public var reactionEffectsSupported: Bool { get { _simKept(self, "reactionEffectsSupported") ?? false } set { _simKeep(self, "reactionEffectsSupported", newValue) } }
  public var videoFrameRateRangeForReactionEffectsInProgress: AVFrameRateRange? { get { _simKept(self, "videoFrameRateRangeForReactionEffectsInProgress") ?? nil } set { _simKeep(self, "videoFrameRateRangeForReactionEffectsInProgress", newValue) } }
  public var mediaType: AVMediaType { get { _simKept(self, "mediaType") ?? _missing() } set { _simKeep(self, "mediaType", newValue) } }
  public var unsupportedCaptureOutputClasses: [AnyClass] { get { _simKept(self, "unsupportedCaptureOutputClasses") ?? [] } set { _simKeep(self, "unsupportedCaptureOutputClasses", newValue) } }
  public var geometricDistortionCorrectedVideoFieldOfView: Float { get { _simKept(self, "geometricDistortionCorrectedVideoFieldOfView") ?? 0 } set { _simKeep(self, "geometricDistortionCorrectedVideoFieldOfView", newValue) } }
  public var supportedMaxPhotoDimensions: [CMVideoDimensions] { get { _simKept(self, "supportedMaxPhotoDimensions") ?? [] } set { _simKeep(self, "supportedMaxPhotoDimensions", newValue) } }
  public var isHighPhotoQualitySupported: Bool { get { _simKept(self, "isHighPhotoQualitySupported") ?? false } set { _simKeep(self, "isHighPhotoQualitySupported", newValue) } }
  public var isHighestPhotoQualitySupported: Bool { get { _simKept(self, "isHighestPhotoQualitySupported") ?? false } set { _simKeep(self, "isHighestPhotoQualitySupported", newValue) } }
  public var isGlobalToneMappingSupported: Bool { get { _simKept(self, "isGlobalToneMappingSupported") ?? false } set { _simKeep(self, "isGlobalToneMappingSupported", newValue) } }
  public var supportedColorSpaces: [AVCaptureColorSpace] { get { _simKept(self, "supportedColorSpaces") ?? [] } set { _simKeep(self, "supportedColorSpaces", newValue) } }
  public var systemRecommendedExposureBiasRange: ClosedRange<Float>? { get { _simKept(self, "systemRecommendedExposureBiasRange") ?? nil } set { _simKeep(self, "systemRecommendedExposureBiasRange", newValue) } }
  public var minExposureDuration: CMTime { get { _simKept(self, "minExposureDuration") ?? .invalid } set { _simKeep(self, "minExposureDuration", newValue) } }
  public var maxExposureDuration: CMTime { get { _simKept(self, "maxExposureDuration") ?? .invalid } set { _simKeep(self, "maxExposureDuration", newValue) } }
  public var systemRecommendedVideoZoomRange: ClosedRange<CGFloat>? { get { _simKept(self, "systemRecommendedVideoZoomRange") ?? nil } set { _simKeep(self, "systemRecommendedVideoZoomRange", newValue) } }
  public var videoZoomFactorUpscaleThreshold: CGFloat { get { _simKept(self, "videoZoomFactorUpscaleThreshold") ?? 0 } set { _simKeep(self, "videoZoomFactorUpscaleThreshold", newValue) } }
  public var secondaryNativeResolutionZoomFactors: [CGFloat] { get { _simKept(self, "secondaryNativeResolutionZoomFactors") ?? [] } set { _simKeep(self, "secondaryNativeResolutionZoomFactors", newValue) } }
  public var supportedVideoZoomRangesForDepthDataDelivery: [ClosedRange<CGFloat>] { get { _simKept(self, "supportedVideoZoomRangesForDepthDataDelivery") ?? [] } set { _simKeep(self, "supportedVideoZoomRangesForDepthDataDelivery", newValue) } }
  public var zoomFactorsOutsideOfVideoZoomRangesForDepthDeliverySupported: Bool { get { _simKept(self, "zoomFactorsOutsideOfVideoZoomRangesForDepthDeliverySupported") ?? false } set { _simKeep(self, "zoomFactorsOutsideOfVideoZoomRangesForDepthDeliverySupported", newValue) } }
  public var autoFocusSystem: AVCaptureDevice.Format.AutoFocusSystem { get { _simKept(self, "autoFocusSystem") ?? .none } set { _simKeep(self, "autoFocusSystem", newValue) } }
  public var isCinematicVideoCaptureSupported: Bool { get { _simKept(self, "isCinematicVideoCaptureSupported") ?? false } set { _simKeep(self, "isCinematicVideoCaptureSupported", newValue) } }
  public var defaultSimulatedAperture: Float { get { _simKept(self, "defaultSimulatedAperture") ?? 0 } set { _simKeep(self, "defaultSimulatedAperture", newValue) } }
  public var minSimulatedAperture: Float { get { _simKept(self, "minSimulatedAperture") ?? 0 } set { _simKeep(self, "minSimulatedAperture", newValue) } }
  public var maxSimulatedAperture: Float { get { _simKept(self, "maxSimulatedAperture") ?? 0 } set { _simKeep(self, "maxSimulatedAperture", newValue) } }
  public var videoMaxZoomFactorForCinematicVideo: CGFloat { get { _simKept(self, "videoMaxZoomFactorForCinematicVideo") ?? 0 } set { _simKeep(self, "videoMaxZoomFactorForCinematicVideo", newValue) } }
  public var videoMinZoomFactorForCinematicVideo: CGFloat { get { _simKept(self, "videoMinZoomFactorForCinematicVideo") ?? 0 } set { _simKeep(self, "videoMinZoomFactorForCinematicVideo", newValue) } }
  public var videoFrameRateRangeForCinematicVideo: AVFrameRateRange? { get { _simKept(self, "videoFrameRateRangeForCinematicVideo") ?? nil } set { _simKeep(self, "videoFrameRateRangeForCinematicVideo", newValue) } }
  public var isCameraLensSmudgeDetectionSupported: Bool { get { _simKept(self, "isCameraLensSmudgeDetectionSupported") ?? false } set { _simKeep(self, "isCameraLensSmudgeDetectionSupported", newValue) } }
  public var isSmartFramingSupported: Bool { get { _simKept(self, "isSmartFramingSupported") ?? false } set { _simKeep(self, "isSmartFramingSupported", newValue) } }
  public var supportedDynamicAspectRatios: [AVCaptureDevice.AspectRatio] { get { _simKept(self, "supportedDynamicAspectRatios") ?? [] } set { _simKeep(self, "supportedDynamicAspectRatios", newValue) } }
  public var isCenterStageSupported: Bool { get { _simKept(self, "isCenterStageSupported") ?? false } set { _simKeep(self, "isCenterStageSupported", newValue) } }
  public var videoFrameRateRangeForCenterStage: AVFrameRateRange? { get { _simKept(self, "videoFrameRateRangeForCenterStage") ?? nil } set { _simKeep(self, "videoFrameRateRangeForCenterStage", newValue) } }
  public var videoMinZoomFactorForCenterStage: CGFloat { get { _simKept(self, "videoMinZoomFactorForCenterStage") ?? 0 } set { _simKeep(self, "videoMinZoomFactorForCenterStage", newValue) } }
  public var videoMaxZoomFactorForCenterStage: CGFloat { get { _simKept(self, "videoMaxZoomFactorForCenterStage") ?? 0 } set { _simKeep(self, "videoMaxZoomFactorForCenterStage", newValue) } }
  public var isPortraitEffectSupported: Bool { get { _simKept(self, "isPortraitEffectSupported") ?? false } set { _simKeep(self, "isPortraitEffectSupported", newValue) } }
  public var isPortraitEffectsMatteStillImageDeliverySupported: Bool { get { _simKept(self, "isPortraitEffectsMatteStillImageDeliverySupported") ?? false } set { _simKeep(self, "isPortraitEffectsMatteStillImageDeliverySupported", newValue) } }
  public var videoFrameRateRangeForPortraitEffect: AVFrameRateRange? { get { _simKept(self, "videoFrameRateRangeForPortraitEffect") ?? nil } set { _simKeep(self, "videoFrameRateRangeForPortraitEffect", newValue) } }
  public var isStudioLightSupported: Bool { get { _simKept(self, "isStudioLightSupported") ?? false } set { _simKeep(self, "isStudioLightSupported", newValue) } }
  public var videoFrameRateRangeForStudioLight: AVFrameRateRange? { get { _simKept(self, "videoFrameRateRangeForStudioLight") ?? nil } set { _simKeep(self, "videoFrameRateRangeForStudioLight", newValue) } }
  public var supportedDepthDataFormats: [AVCaptureDevice.Format] { get { _simKept(self, "supportedDepthDataFormats") ?? [] } set { _simKeep(self, "supportedDepthDataFormats", newValue) } }
  public var supportedVideoZoomFactorsForDepthDataDelivery: [CGFloat] { get { _simKept(self, "supportedVideoZoomFactorsForDepthDataDelivery") ?? [] } set { _simKeep(self, "supportedVideoZoomFactorsForDepthDataDelivery", newValue) } }
  public var isVideoStabilizationSupported: Bool { get { _simKept(self, "isVideoStabilizationSupported") ?? false } set { _simKeep(self, "isVideoStabilizationSupported", newValue) } }
  public var highResolutionStillImageDimensions: CMVideoDimensions { get { _simKept(self, "highResolutionStillImageDimensions") ?? _missing() } set { _simKeep(self, "highResolutionStillImageDimensions", newValue) } }
  public var videoMinZoomFactorForDepthDataDelivery: CGFloat { get { _simKept(self, "videoMinZoomFactorForDepthDataDelivery") ?? 0 } set { _simKeep(self, "videoMinZoomFactorForDepthDataDelivery", newValue) } }
  public var videoMaxZoomFactorForDepthDataDelivery: CGFloat { get { _simKept(self, "videoMaxZoomFactorForDepthDataDelivery") ?? 0 } set { _simKeep(self, "videoMaxZoomFactorForDepthDataDelivery", newValue) } }
  public var defaultLensAperture: Float { get { _simKept(self, "defaultLensAperture") ?? 0 } set { _simKeep(self, "defaultLensAperture", newValue) } }
  public var isCinematicVideoMetadataCaptureSupported: Bool { get { _simKept(self, "isCinematicVideoMetadataCaptureSupported") ?? false } set { _simKeep(self, "isCinematicVideoMetadataCaptureSupported", newValue) } }
  public var isContinuousAutoFocusTrackingSupported: Bool { get { _simKept(self, "isContinuousAutoFocusTrackingSupported") ?? false } set { _simKeep(self, "isContinuousAutoFocusTrackingSupported", newValue) } }
  public var isEdgeLightSupported: Bool { get { _simKept(self, "isEdgeLightSupported") ?? false } set { _simKeep(self, "isEdgeLightSupported", newValue) } }
  public var isLowLightVideoNoiseReductionSupported: Bool { get { _simKept(self, "isLowLightVideoNoiseReductionSupported") ?? false } set { _simKeep(self, "isLowLightVideoNoiseReductionSupported", newValue) } }
  public var maxLensAperture: Float { get { _simKept(self, "maxLensAperture") ?? 0 } set { _simKeep(self, "maxLensAperture", newValue) } }
  public var minLensAperture: Float { get { _simKept(self, "minLensAperture") ?? 0 } set { _simKeep(self, "minLensAperture", newValue) } }
  public var recommendedLensApertureStops: [Float] { get { _simKept(self, "recommendedLensApertureStops") ?? [] } set { _simKeep(self, "recommendedLensApertureStops", newValue) } }
}
extension AVFrameRateRange {
  public var maxFrameDuration: CMTime { get { _simKept(self, "maxFrameDuration") ?? .invalid } set { _simKeep(self, "maxFrameDuration", newValue) } }
  public var minFrameDuration: CMTime { get { _simKept(self, "minFrameDuration") ?? .invalid } set { _simKeep(self, "minFrameDuration", newValue) } }
}
extension AVCaptureDeviceInput {
  public var unifiedAutoExposureDefaultsEnabled: Bool { get { _simKept(self, "unifiedAutoExposureDefaultsEnabled") ?? false } set { _simKeep(self, "unifiedAutoExposureDefaultsEnabled", newValue) } }
  public var videoMinFrameDurationOverride: CMTime { get { _simKept(self, "videoMinFrameDurationOverride") ?? .invalid } set { _simKeep(self, "videoMinFrameDurationOverride", newValue) } }
  public var multichannelAudioMode: AVCaptureMultichannelAudioMode { get { _simKept(self, "multichannelAudioMode") ?? .none } set { _simKeep(self, "multichannelAudioMode", newValue) } }
  public var isWindNoiseRemovalSupported: Bool { get { _simKept(self, "isWindNoiseRemovalSupported") ?? false } set { _simKeep(self, "isWindNoiseRemovalSupported", newValue) } }
  public var isWindNoiseRemovalEnabled: Bool { get { _simKept(self, "isWindNoiseRemovalEnabled") ?? false } set { _simKeep(self, "isWindNoiseRemovalEnabled", newValue) } }
  public var isCinematicVideoCaptureSupported: Bool { get { _simKept(self, "isCinematicVideoCaptureSupported") ?? false } set { _simKeep(self, "isCinematicVideoCaptureSupported", newValue) } }
  public var isCinematicVideoCaptureEnabled: Bool { get { _simKept(self, "isCinematicVideoCaptureEnabled") ?? false } set { _simKeep(self, "isCinematicVideoCaptureEnabled", newValue) } }
  public var simulatedAperture: Float { get { _simKept(self, "simulatedAperture") ?? 0 } set { _simKeep(self, "simulatedAperture", newValue) } }
  public var activeLockedVideoFrameDuration: CMTime { get { _simKept(self, "activeLockedVideoFrameDuration") ?? .invalid } set { _simKeep(self, "activeLockedVideoFrameDuration", newValue) } }
  public var isLockedVideoFrameDurationSupported: Bool { get { _simKept(self, "isLockedVideoFrameDurationSupported") ?? false } set { _simKeep(self, "isLockedVideoFrameDurationSupported", newValue) } }
  public var isExternalSyncSupported: Bool { get { _simKept(self, "isExternalSyncSupported") ?? false } set { _simKeep(self, "isExternalSyncSupported", newValue) } }
  public var activeExternalSyncVideoFrameDuration: CMTime { get { _simKept(self, "activeExternalSyncVideoFrameDuration") ?? .invalid } set { _simKeep(self, "activeExternalSyncVideoFrameDuration", newValue) } }
  public var externalSyncDevice: AVExternalSyncDevice? { get { _simKept(self, "externalSyncDevice") ?? nil } set { _simKeep(self, "externalSyncDevice", newValue) } }
  public var isAudioZoomEnabled: Bool { get { _simKept(self, "isAudioZoomEnabled") ?? false } set { _simKeep(self, "isAudioZoomEnabled", newValue) } }
  public var isAudioZoomSupported: Bool { get { _simKept(self, "isAudioZoomSupported") ?? false } set { _simKeep(self, "isAudioZoomSupported", newValue) } }
}
extension AVCaptureVideoPreviewLayer {
  public var isPreviewing: Bool { get { _simKept(self, "isPreviewing") ?? false } set { _simKeep(self, "isPreviewing", newValue) } }
  public var isDeferredStartSupported: Bool { get { _simKept(self, "isDeferredStartSupported") ?? false } set { _simKeep(self, "isDeferredStartSupported", newValue) } }
  public var isDeferredStartEnabled: Bool { get { _simKept(self, "isDeferredStartEnabled") ?? false } set { _simKeep(self, "isDeferredStartEnabled", newValue) } }
}
extension AVCaptureDeskViewApplication {
  public func present(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public func present(launchConfiguration: AVCaptureDeskViewApplication.LaunchConfiguration, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public func present() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in present(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public func present(launchConfiguration: AVCaptureDeskViewApplication.LaunchConfiguration) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in present(launchConfiguration: launchConfiguration, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension AVProVideoStorage {
  public func replenishCapacity(completionHandler: ((Int, (any Error)?) -> Void)? = nil) { completionHandler?(0, _unavailable()) }
  public func replenishCapacity() async throws -> Int { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Int, any Error>) in replenishCapacity(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
extension AVCapturePhoto {
  public var resolvedSettings: AVCaptureResolvedPhotoSettings { get { _simKept(self, "resolvedSettings") ?? _missing() } set { _simKeep(self, "resolvedSettings", newValue) } }
  public var photoCount: Int { get { _simKept(self, "photoCount") ?? 0 } set { _simKeep(self, "photoCount", newValue) } }
  public var timestamp: CMTime { get { _simKept(self, "timestamp") ?? .invalid } set { _simKeep(self, "timestamp", newValue) } }
  public var isRawPhoto: Bool { get { _simKept(self, "isRawPhoto") ?? false } set { _simKeep(self, "isRawPhoto", newValue) } }
  public var pixelBuffer: CVPixelBuffer? { get { _simKept(self, "pixelBuffer") ?? nil } set { _simKeep(self, "pixelBuffer", newValue) } }
  public var embeddedThumbnailPhotoFormat: [String : Any]? { get { _simKept(self, "embeddedThumbnailPhotoFormat") ?? nil } set { _simKeep(self, "embeddedThumbnailPhotoFormat", newValue) } }
  public var previewPixelBuffer: CVPixelBuffer? { get { _simKept(self, "previewPixelBuffer") ?? nil } set { _simKeep(self, "previewPixelBuffer", newValue) } }
  public var depthData: AVDepthData? { get { _simKept(self, "depthData") ?? nil } set { _simKeep(self, "depthData", newValue) } }
  public var cameraCalibrationData: AVCameraCalibrationData? { get { _simKept(self, "cameraCalibrationData") ?? nil } set { _simKeep(self, "cameraCalibrationData", newValue) } }
  public var sourceDeviceType: AVCaptureDevice.DeviceType? { get { _simKept(self, "sourceDeviceType") ?? nil } set { _simKeep(self, "sourceDeviceType", newValue) } }
  public var metadata: [String : Any] { get { _simKept(self, "metadata") ?? [:] } set { _simKeep(self, "metadata", newValue) } }
  public var portraitEffectsMatte: AVPortraitEffectsMatte? { get { _simKept(self, "portraitEffectsMatte") ?? nil } set { _simKeep(self, "portraitEffectsMatte", newValue) } }
  public var constantColorCenterWeightedMeanConfidenceLevel: Float { get { _simKept(self, "constantColorCenterWeightedMeanConfidenceLevel") ?? 0 } set { _simKeep(self, "constantColorCenterWeightedMeanConfidenceLevel", newValue) } }
  public var constantColorConfidenceMap: CVPixelBuffer? { get { _simKept(self, "constantColorConfidenceMap") ?? nil } set { _simKeep(self, "constantColorConfidenceMap", newValue) } }
  public var isConstantColorFallbackPhoto: Bool { get { _simKept(self, "isConstantColorFallbackPhoto") ?? false } set { _simKeep(self, "isConstantColorFallbackPhoto", newValue) } }
  public var bracketSettings: AVCaptureBracketedStillImageSettings? { get { _simKept(self, "bracketSettings") ?? nil } set { _simKeep(self, "bracketSettings", newValue) } }
  public var sequenceCount: Int { get { _simKept(self, "sequenceCount") ?? 0 } set { _simKeep(self, "sequenceCount", newValue) } }
  public var lensStabilizationStatus: AVCaptureDevice.LensStabilizationStatus { get { _simKept(self, "lensStabilizationStatus") ?? .unsupported } set { _simKeep(self, "lensStabilizationStatus", newValue) } }
}
extension AVCapturePhotoOutput {
  public var captureReadiness: AVCapturePhotoOutput.CaptureReadiness { get { _simKept(self, "captureReadiness") ?? .sessionNotRunning } set { _simKeep(self, "captureReadiness", newValue) } }
  public var isAutoDeferredPhotoDeliveryEnabled: Bool { get { _simKept(self, "isAutoDeferredPhotoDeliveryEnabled") ?? false } set { _simKeep(self, "isAutoDeferredPhotoDeliveryEnabled", newValue) } }
  public var isAutoDeferredPhotoDeliverySupported: Bool { get { _simKept(self, "isAutoDeferredPhotoDeliverySupported") ?? false } set { _simKeep(self, "isAutoDeferredPhotoDeliverySupported", newValue) } }
  public var isFastCapturePrioritizationSupported: Bool { get { _simKept(self, "isFastCapturePrioritizationSupported") ?? false } set { _simKeep(self, "isFastCapturePrioritizationSupported", newValue) } }
  public var isFastCapturePrioritizationEnabled: Bool { get { _simKept(self, "isFastCapturePrioritizationEnabled") ?? false } set { _simKeep(self, "isFastCapturePrioritizationEnabled", newValue) } }
  public var isResponsiveCaptureSupported: Bool { get { _simKept(self, "isResponsiveCaptureSupported") ?? false } set { _simKeep(self, "isResponsiveCaptureSupported", newValue) } }
  public var isResponsiveCaptureEnabled: Bool { get { _simKept(self, "isResponsiveCaptureEnabled") ?? false } set { _simKeep(self, "isResponsiveCaptureEnabled", newValue) } }
  public var isZeroShutterLagSupported: Bool { get { _simKept(self, "isZeroShutterLagSupported") ?? false } set { _simKeep(self, "isZeroShutterLagSupported", newValue) } }
  public var isZeroShutterLagEnabled: Bool { get { _simKept(self, "isZeroShutterLagEnabled") ?? false } set { _simKeep(self, "isZeroShutterLagEnabled", newValue) } }
  public var availablePhotoPixelFormatTypes: [OSType] { get { _simKept(self, "availablePhotoPixelFormatTypes") ?? [] } set { _simKeep(self, "availablePhotoPixelFormatTypes", newValue) } }
  public var availableRawPhotoPixelFormatTypes: [OSType] { get { _simKept(self, "availableRawPhotoPixelFormatTypes") ?? [] } set { _simKeep(self, "availableRawPhotoPixelFormatTypes", newValue) } }
  public var availablePhotoFileTypes: [AVFileType] { get { _simKept(self, "availablePhotoFileTypes") ?? [] } set { _simKeep(self, "availablePhotoFileTypes", newValue) } }
  public var availableRawPhotoFileTypes: [AVFileType] { get { _simKept(self, "availableRawPhotoFileTypes") ?? [] } set { _simKeep(self, "availableRawPhotoFileTypes", newValue) } }
  public var isShutterSoundSuppressionSupported: Bool { get { _simKept(self, "isShutterSoundSuppressionSupported") ?? false } set { _simKeep(self, "isShutterSoundSuppressionSupported", newValue) } }
  public var isAppleProRAWSupported: Bool { get { _simKept(self, "isAppleProRAWSupported") ?? false } set { _simKeep(self, "isAppleProRAWSupported", newValue) } }
  public var isAppleProRAWEnabled: Bool { get { _simKept(self, "isAppleProRAWEnabled") ?? false } set { _simKeep(self, "isAppleProRAWEnabled", newValue) } }
  public var isContentAwareDistortionCorrectionSupported: Bool { get { _simKept(self, "isContentAwareDistortionCorrectionSupported") ?? false } set { _simKeep(self, "isContentAwareDistortionCorrectionSupported", newValue) } }
  public var isContentAwareDistortionCorrectionEnabled: Bool { get { _simKept(self, "isContentAwareDistortionCorrectionEnabled") ?? false } set { _simKeep(self, "isContentAwareDistortionCorrectionEnabled", newValue) } }
  public var isLensStabilizationDuringBracketedCaptureSupported: Bool { get { _simKept(self, "isLensStabilizationDuringBracketedCaptureSupported") ?? false } set { _simKeep(self, "isLensStabilizationDuringBracketedCaptureSupported", newValue) } }
  public var maxBracketedCapturePhotoCount: Int { get { _simKept(self, "maxBracketedCapturePhotoCount") ?? 0 } set { _simKeep(self, "maxBracketedCapturePhotoCount", newValue) } }
  public var isAutoRedEyeReductionSupported: Bool { get { _simKept(self, "isAutoRedEyeReductionSupported") ?? false } set { _simKeep(self, "isAutoRedEyeReductionSupported", newValue) } }
  public var isFlashScene: Bool { get { _simKept(self, "isFlashScene") ?? false } set { _simKeep(self, "isFlashScene", newValue) } }
  public var photoSettingsForSceneMonitoring: AVCapturePhotoSettings? { get { _simKept(self, "photoSettingsForSceneMonitoring") ?? nil } set { _simKeep(self, "photoSettingsForSceneMonitoring", newValue) } }
  public var maxPhotoDimensions: CMVideoDimensions { get { _simKept(self, "maxPhotoDimensions") ?? _missing() } set { _simKeep(self, "maxPhotoDimensions", newValue) } }
  public var isLivePhotoCaptureSuspended: Bool { get { _simKept(self, "isLivePhotoCaptureSuspended") ?? false } set { _simKeep(self, "isLivePhotoCaptureSuspended", newValue) } }
  public var preservesLivePhotoCaptureSuspendedOnSessionStop: Bool { get { _simKept(self, "preservesLivePhotoCaptureSuspendedOnSessionStop") ?? false } set { _simKeep(self, "preservesLivePhotoCaptureSuspendedOnSessionStop", newValue) } }
  public var isLivePhotoAutoTrimmingEnabled: Bool { get { _simKept(self, "isLivePhotoAutoTrimmingEnabled") ?? false } set { _simKeep(self, "isLivePhotoAutoTrimmingEnabled", newValue) } }
  public var availableLivePhotoVideoCodecTypes: [AVVideoCodecType] { get { _simKept(self, "availableLivePhotoVideoCodecTypes") ?? [] } set { _simKeep(self, "availableLivePhotoVideoCodecTypes", newValue) } }
  public var isDepthDataDeliverySupported: Bool { get { _simKept(self, "isDepthDataDeliverySupported") ?? false } set { _simKeep(self, "isDepthDataDeliverySupported", newValue) } }
  public var isDepthDataDeliveryEnabled: Bool { get { _simKept(self, "isDepthDataDeliveryEnabled") ?? false } set { _simKeep(self, "isDepthDataDeliveryEnabled", newValue) } }
  public var isPortraitEffectsMatteDeliveryEnabled: Bool { get { _simKept(self, "isPortraitEffectsMatteDeliveryEnabled") ?? false } set { _simKeep(self, "isPortraitEffectsMatteDeliveryEnabled", newValue) } }
  public var isPortraitEffectsMatteDeliverySupported: Bool { get { _simKept(self, "isPortraitEffectsMatteDeliverySupported") ?? false } set { _simKeep(self, "isPortraitEffectsMatteDeliverySupported", newValue) } }
  public var isConstantColorSupported: Bool { get { _simKept(self, "isConstantColorSupported") ?? false } set { _simKeep(self, "isConstantColorSupported", newValue) } }
  public var isConstantColorEnabled: Bool { get { _simKept(self, "isConstantColorEnabled") ?? false } set { _simKeep(self, "isConstantColorEnabled", newValue) } }
  public var isCameraSensorOrientationCompensationSupported: Bool { get { _simKept(self, "isCameraSensorOrientationCompensationSupported") ?? false } set { _simKeep(self, "isCameraSensorOrientationCompensationSupported", newValue) } }
  public var isCameraSensorOrientationCompensationEnabled: Bool { get { _simKept(self, "isCameraSensorOrientationCompensationEnabled") ?? false } set { _simKeep(self, "isCameraSensorOrientationCompensationEnabled", newValue) } }
  public var isVirtualDeviceFusionSupported: Bool { get { _simKept(self, "isVirtualDeviceFusionSupported") ?? false } set { _simKeep(self, "isVirtualDeviceFusionSupported", newValue) } }
  public var isVirtualDeviceConstituentPhotoDeliverySupported: Bool { get { _simKept(self, "isVirtualDeviceConstituentPhotoDeliverySupported") ?? false } set { _simKeep(self, "isVirtualDeviceConstituentPhotoDeliverySupported", newValue) } }
  public var isVirtualDeviceConstituentPhotoDeliveryEnabled: Bool { get { _simKept(self, "isVirtualDeviceConstituentPhotoDeliveryEnabled") ?? false } set { _simKeep(self, "isVirtualDeviceConstituentPhotoDeliveryEnabled", newValue) } }
  public var preparedPhotoSettingsArray: [AVCapturePhotoSettings] { get { _simKept(self, "preparedPhotoSettingsArray") ?? [] } set { _simKeep(self, "preparedPhotoSettingsArray", newValue) } }
  public var availableSemanticSegmentationMatteTypes: [AVSemanticSegmentationMatte.MatteType] { get { _simKept(self, "availableSemanticSegmentationMatteTypes") ?? [] } set { _simKeep(self, "availableSemanticSegmentationMatteTypes", newValue) } }
  public var enabledSemanticSegmentationMatteTypes: [AVSemanticSegmentationMatte.MatteType] { get { _simKept(self, "enabledSemanticSegmentationMatteTypes") ?? [] } set { _simKeep(self, "enabledSemanticSegmentationMatteTypes", newValue) } }
  public var maxPhotoQualityPrioritization: AVCapturePhotoOutput.QualityPrioritization { get { _simKept(self, "maxPhotoQualityPrioritization") ?? .speed } set { _simKeep(self, "maxPhotoQualityPrioritization", newValue) } }
  public var isCameraCalibrationDataDeliverySupported: Bool { get { _simKept(self, "isCameraCalibrationDataDeliverySupported") ?? false } set { _simKeep(self, "isCameraCalibrationDataDeliverySupported", newValue) } }
  public var isDualCameraFusionSupported: Bool { get { _simKept(self, "isDualCameraFusionSupported") ?? false } set { _simKeep(self, "isDualCameraFusionSupported", newValue) } }
  public var isDualCameraDualPhotoDeliverySupported: Bool { get { _simKept(self, "isDualCameraDualPhotoDeliverySupported") ?? false } set { _simKeep(self, "isDualCameraDualPhotoDeliverySupported", newValue) } }
  public var isDualCameraDualPhotoDeliveryEnabled: Bool { get { _simKept(self, "isDualCameraDualPhotoDeliveryEnabled") ?? false } set { _simKeep(self, "isDualCameraDualPhotoDeliveryEnabled", newValue) } }
  public var isStillImageStabilizationScene: Bool { get { _simKept(self, "isStillImageStabilizationScene") ?? false } set { _simKeep(self, "isStillImageStabilizationScene", newValue) } }
  public var isStillImageStabilizationSupported: Bool { get { _simKept(self, "isStillImageStabilizationSupported") ?? false } set { _simKeep(self, "isStillImageStabilizationSupported", newValue) } }
  public var availableRawPhotoCodecTypes: [AVVideoCodecType] { get { _simKept(self, "availableRawPhotoCodecTypes") ?? [] } set { _simKeep(self, "availableRawPhotoCodecTypes", newValue) } }
  public func setPreparedPhotoSettingsArray(_ a: [AVCapturePhotoSettings], completionHandler: ((Bool, (any Error)?) -> Void)? = nil) { completionHandler?(false, _unavailable()) }
  @discardableResult public func setPreparedPhotoSettingsArray(_ a: [AVCapturePhotoSettings]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in setPreparedPhotoSettingsArray(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
extension AVCapturePhotoSettings {
  public var processedFileType: AVFileType? { get { _simKept(self, "processedFileType") ?? nil } set { _simKeep(self, "processedFileType", newValue) } }
  public var rawFileType: AVFileType? { get { _simKept(self, "rawFileType") ?? nil } set { _simKeep(self, "rawFileType", newValue) } }
  public var rawPhotoPixelFormatType: OSType { get { _simKept(self, "rawPhotoPixelFormatType") ?? _missing() } set { _simKeep(self, "rawPhotoPixelFormatType", newValue) } }
  public var isAutoRedEyeReductionEnabled: Bool { get { _simKept(self, "isAutoRedEyeReductionEnabled") ?? false } set { _simKeep(self, "isAutoRedEyeReductionEnabled", newValue) } }
  public var maxPhotoDimensions: CMVideoDimensions { get { _simKept(self, "maxPhotoDimensions") ?? _missing() } set { _simKeep(self, "maxPhotoDimensions", newValue) } }
  public var photoQualityPrioritization: AVCapturePhotoOutput.QualityPrioritization { get { _simKept(self, "photoQualityPrioritization") ?? .speed } set { _simKeep(self, "photoQualityPrioritization", newValue) } }
  public var isCameraCalibrationDataDeliveryEnabled: Bool { get { _simKept(self, "isCameraCalibrationDataDeliveryEnabled") ?? false } set { _simKeep(self, "isCameraCalibrationDataDeliveryEnabled", newValue) } }
  public var isAutoContentAwareDistortionCorrectionEnabled: Bool { get { _simKept(self, "isAutoContentAwareDistortionCorrectionEnabled") ?? false } set { _simKeep(self, "isAutoContentAwareDistortionCorrectionEnabled", newValue) } }
  public var isAutoVirtualDeviceFusionEnabled: Bool { get { _simKept(self, "isAutoVirtualDeviceFusionEnabled") ?? false } set { _simKeep(self, "isAutoVirtualDeviceFusionEnabled", newValue) } }
  public var virtualDeviceConstituentPhotoDeliveryEnabledDevices: [AVCaptureDevice] { get { _simKept(self, "virtualDeviceConstituentPhotoDeliveryEnabledDevices") ?? [] } set { _simKeep(self, "virtualDeviceConstituentPhotoDeliveryEnabledDevices", newValue) } }
  public var isDualCameraDualPhotoDeliveryEnabled: Bool { get { _simKept(self, "isDualCameraDualPhotoDeliveryEnabled") ?? false } set { _simKeep(self, "isDualCameraDualPhotoDeliveryEnabled", newValue) } }
  public var isAutoDualCameraFusionEnabled: Bool { get { _simKept(self, "isAutoDualCameraFusionEnabled") ?? false } set { _simKeep(self, "isAutoDualCameraFusionEnabled", newValue) } }
  public var isAutoStillImageStabilizationEnabled: Bool { get { _simKept(self, "isAutoStillImageStabilizationEnabled") ?? false } set { _simKeep(self, "isAutoStillImageStabilizationEnabled", newValue) } }
  public var isShutterSoundSuppressionEnabled: Bool { get { _simKept(self, "isShutterSoundSuppressionEnabled") ?? false } set { _simKeep(self, "isShutterSoundSuppressionEnabled", newValue) } }
  public var previewPhotoFormat: [String : Any]? { get { _simKept(self, "previewPhotoFormat") ?? nil } set { _simKeep(self, "previewPhotoFormat", newValue) } }
  public var availablePreviewPhotoPixelFormatTypes: [OSType] { get { _simKept(self, "availablePreviewPhotoPixelFormatTypes") ?? [] } set { _simKeep(self, "availablePreviewPhotoPixelFormatTypes", newValue) } }
  public var embeddedThumbnailPhotoFormat: [String : Any]? { get { _simKept(self, "embeddedThumbnailPhotoFormat") ?? nil } set { _simKeep(self, "embeddedThumbnailPhotoFormat", newValue) } }
  public var availableRawEmbeddedThumbnailPhotoCodecTypes: [AVVideoCodecType] { get { _simKept(self, "availableRawEmbeddedThumbnailPhotoCodecTypes") ?? [] } set { _simKeep(self, "availableRawEmbeddedThumbnailPhotoCodecTypes", newValue) } }
  public var rawEmbeddedThumbnailPhotoFormat: [String : Any]? { get { _simKept(self, "rawEmbeddedThumbnailPhotoFormat") ?? nil } set { _simKeep(self, "rawEmbeddedThumbnailPhotoFormat", newValue) } }
  public var availableEmbeddedThumbnailPhotoCodecTypes: [AVVideoCodecType] { get { _simKept(self, "availableEmbeddedThumbnailPhotoCodecTypes") ?? [] } set { _simKeep(self, "availableEmbeddedThumbnailPhotoCodecTypes", newValue) } }
  public var livePhotoMovieFileURL: URL? { get { _simKept(self, "livePhotoMovieFileURL") ?? nil } set { _simKeep(self, "livePhotoMovieFileURL", newValue) } }
  public var livePhotoMovieMetadata: [AVMetadataItem]! { get { _simKept(self, "livePhotoMovieMetadata") ?? nil } set { _simKeep(self, "livePhotoMovieMetadata", newValue) } }
  public var livePhotoVideoCodecType: AVVideoCodecType { get { _simKept(self, "livePhotoVideoCodecType") ?? _missing() } set { _simKeep(self, "livePhotoVideoCodecType", newValue) } }
  public var isConstantColorEnabled: Bool { get { _simKept(self, "isConstantColorEnabled") ?? false } set { _simKeep(self, "isConstantColorEnabled", newValue) } }
  public var isConstantColorFallbackPhotoDeliveryEnabled: Bool { get { _simKept(self, "isConstantColorFallbackPhotoDeliveryEnabled") ?? false } set { _simKeep(self, "isConstantColorFallbackPhotoDeliveryEnabled", newValue) } }
  public var isDepthDataDeliveryEnabled: Bool { get { _simKept(self, "isDepthDataDeliveryEnabled") ?? false } set { _simKeep(self, "isDepthDataDeliveryEnabled", newValue) } }
  public var embedsDepthDataInPhoto: Bool { get { _simKept(self, "embedsDepthDataInPhoto") ?? false } set { _simKeep(self, "embedsDepthDataInPhoto", newValue) } }
  public var isDepthDataFiltered: Bool { get { _simKept(self, "isDepthDataFiltered") ?? false } set { _simKeep(self, "isDepthDataFiltered", newValue) } }
  public var isPortraitEffectsMatteDeliveryEnabled: Bool { get { _simKept(self, "isPortraitEffectsMatteDeliveryEnabled") ?? false } set { _simKeep(self, "isPortraitEffectsMatteDeliveryEnabled", newValue) } }
  public var embedsPortraitEffectsMatteInPhoto: Bool { get { _simKept(self, "embedsPortraitEffectsMatteInPhoto") ?? false } set { _simKeep(self, "embedsPortraitEffectsMatteInPhoto", newValue) } }
  public var embedsSemanticSegmentationMattesInPhoto: Bool { get { _simKept(self, "embedsSemanticSegmentationMattesInPhoto") ?? false } set { _simKeep(self, "embedsSemanticSegmentationMattesInPhoto", newValue) } }
  public var enabledSemanticSegmentationMatteTypes: [AVSemanticSegmentationMatte.MatteType] { get { _simKept(self, "enabledSemanticSegmentationMatteTypes") ?? [] } set { _simKeep(self, "enabledSemanticSegmentationMatteTypes", newValue) } }
  public var metadata: [String : Any] { get { _simKept(self, "metadata") ?? [:] } set { _simKeep(self, "metadata", newValue) } }
  public var rawFileFormat: [String : Any]? { get { _simKept(self, "rawFileFormat") ?? nil } set { _simKeep(self, "rawFileFormat", newValue) } }
}
extension AVCaptureResolvedPhotoSettings {
  public var isRedEyeReductionEnabled: Bool { get { _simKept(self, "isRedEyeReductionEnabled") ?? false } set { _simKeep(self, "isRedEyeReductionEnabled", newValue) } }
  public var isVirtualDeviceFusionEnabled: Bool { get { _simKept(self, "isVirtualDeviceFusionEnabled") ?? false } set { _simKeep(self, "isVirtualDeviceFusionEnabled", newValue) } }
  public var isFastCapturePrioritizationEnabled: Bool { get { _simKept(self, "isFastCapturePrioritizationEnabled") ?? false } set { _simKeep(self, "isFastCapturePrioritizationEnabled", newValue) } }
  public var isContentAwareDistortionCorrectionEnabled: Bool { get { _simKept(self, "isContentAwareDistortionCorrectionEnabled") ?? false } set { _simKeep(self, "isContentAwareDistortionCorrectionEnabled", newValue) } }
  public var isStillImageStabilizationEnabled: Bool { get { _simKept(self, "isStillImageStabilizationEnabled") ?? false } set { _simKeep(self, "isStillImageStabilizationEnabled", newValue) } }
  public var isDualCameraFusionEnabled: Bool { get { _simKept(self, "isDualCameraFusionEnabled") ?? false } set { _simKeep(self, "isDualCameraFusionEnabled", newValue) } }
  public var deferredPhotoProxyDimensions: CMVideoDimensions { get { _simKept(self, "deferredPhotoProxyDimensions") ?? _missing() } set { _simKeep(self, "deferredPhotoProxyDimensions", newValue) } }
  public var rawPhotoDimensions: CMVideoDimensions { get { _simKept(self, "rawPhotoDimensions") ?? _missing() } set { _simKeep(self, "rawPhotoDimensions", newValue) } }
  public var previewDimensions: CMVideoDimensions { get { _simKept(self, "previewDimensions") ?? _missing() } set { _simKeep(self, "previewDimensions", newValue) } }
  public var embeddedThumbnailDimensions: CMVideoDimensions { get { _simKept(self, "embeddedThumbnailDimensions") ?? _missing() } set { _simKeep(self, "embeddedThumbnailDimensions", newValue) } }
  public var rawEmbeddedThumbnailDimensions: CMVideoDimensions { get { _simKept(self, "rawEmbeddedThumbnailDimensions") ?? _missing() } set { _simKeep(self, "rawEmbeddedThumbnailDimensions", newValue) } }
  public var livePhotoMovieDimensions: CMVideoDimensions { get { _simKept(self, "livePhotoMovieDimensions") ?? _missing() } set { _simKeep(self, "livePhotoMovieDimensions", newValue) } }
  public var portraitEffectsMatteDimensions: CMVideoDimensions { get { _simKept(self, "portraitEffectsMatteDimensions") ?? _missing() } set { _simKeep(self, "portraitEffectsMatteDimensions", newValue) } }
  public var photoProcessingTimeRange: CMTimeRange { get { _simKept(self, "photoProcessingTimeRange") ?? _missing() } set { _simKeep(self, "photoProcessingTimeRange", newValue) } }
}
extension AVCaptureMovieFileOutput {
  public var isSpatialVideoCaptureSupported: Bool { get { _simKept(self, "isSpatialVideoCaptureSupported") ?? false } set { _simKeep(self, "isSpatialVideoCaptureSupported", newValue) } }
  public var isSpatialVideoCaptureEnabled: Bool { get { _simKept(self, "isSpatialVideoCaptureEnabled") ?? false } set { _simKeep(self, "isSpatialVideoCaptureEnabled", newValue) } }
  public var isPrimaryConstituentDeviceSwitchingBehaviorForRecordingEnabled: Bool { get { _simKept(self, "isPrimaryConstituentDeviceSwitchingBehaviorForRecordingEnabled") ?? false } set { _simKeep(self, "isPrimaryConstituentDeviceSwitchingBehaviorForRecordingEnabled", newValue) } }
  public var primaryConstituentDeviceSwitchingBehaviorForRecording: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior { get { _simKept(self, "primaryConstituentDeviceSwitchingBehaviorForRecording") ?? .unsupported } set { _simKeep(self, "primaryConstituentDeviceSwitchingBehaviorForRecording", newValue) } }
  public var primaryConstituentDeviceRestrictedSwitchingBehaviorConditionsForRecording: AVCaptureDevice.PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions { get { _simKept(self, "primaryConstituentDeviceRestrictedSwitchingBehaviorConditionsForRecording") ?? [] } set { _simKeep(self, "primaryConstituentDeviceRestrictedSwitchingBehaviorConditionsForRecording", newValue) } }
  public var automaticallyAdjustsCinematicVideoMetadataCaptureEnabled: Bool { get { _simKept(self, "automaticallyAdjustsCinematicVideoMetadataCaptureEnabled") ?? false } set { _simKeep(self, "automaticallyAdjustsCinematicVideoMetadataCaptureEnabled", newValue) } }
  public var isCinematicVideoMetadataCaptureEnabled: Bool { get { _simKept(self, "isCinematicVideoMetadataCaptureEnabled") ?? false } set { _simKeep(self, "isCinematicVideoMetadataCaptureEnabled", newValue) } }
  public var isCinematicVideoMetadataCaptureSupported: Bool { get { _simKept(self, "isCinematicVideoMetadataCaptureSupported") ?? false } set { _simKeep(self, "isCinematicVideoMetadataCaptureSupported", newValue) } }
  public var isProVideoStorageSupported: Bool { get { _simKept(self, "isProVideoStorageSupported") ?? false } set { _simKeep(self, "isProVideoStorageSupported", newValue) } }
  public var usesProVideoStorage: Bool { get { _simKept(self, "usesProVideoStorage") ?? false } set { _simKeep(self, "usesProVideoStorage", newValue) } }
}
extension AVCaptureVideoDataOutput {
  public var automaticallyConfiguresOutputBufferDimensions: Bool { get { _simKept(self, "automaticallyConfiguresOutputBufferDimensions") ?? false } set { _simKeep(self, "automaticallyConfiguresOutputBufferDimensions", newValue) } }
  public var deliversPreviewSizedOutputBuffers: Bool { get { _simKept(self, "deliversPreviewSizedOutputBuffers") ?? false } set { _simKeep(self, "deliversPreviewSizedOutputBuffers", newValue) } }
  public var preparesCellularRadioForNetworkConnection: Bool { get { _simKept(self, "preparesCellularRadioForNetworkConnection") ?? false } set { _simKeep(self, "preparesCellularRadioForNetworkConnection", newValue) } }
  public var preservesDynamicHDRMetadata: Bool { get { _simKept(self, "preservesDynamicHDRMetadata") ?? false } set { _simKeep(self, "preservesDynamicHDRMetadata", newValue) } }
  public var recommendedMediaTimeScaleForAssetWriter: CMTimeScale { get { _simKept(self, "recommendedMediaTimeScaleForAssetWriter") ?? _missing() } set { _simKeep(self, "recommendedMediaTimeScaleForAssetWriter", newValue) } }
  public var availableVideoCodecTypes: [AVVideoCodecType] { get { _simKept(self, "availableVideoCodecTypes") ?? [] } set { _simKeep(self, "availableVideoCodecTypes", newValue) } }
  public var sampleBufferCallbackQueue: DispatchQueue? { get { _simKept(self, "sampleBufferCallbackQueue") ?? nil } set { _simKeep(self, "sampleBufferCallbackQueue", newValue) } }
}
extension AVCaptureAudioDataOutput {
  public var spatialAudioChannelLayoutTag: AudioChannelLayoutTag { get { _simKept(self, "spatialAudioChannelLayoutTag") ?? _missing() } set { _simKeep(self, "spatialAudioChannelLayoutTag", newValue) } }
}
extension AVCameraCalibrationData {
  public var intrinsicMatrix: matrix_float3x3 { get { _simKept(self, "intrinsicMatrix") ?? _missing() } set { _simKeep(self, "intrinsicMatrix", newValue) } }
  public var intrinsicMatrixReferenceDimensions: CGSize { get { _simKept(self, "intrinsicMatrixReferenceDimensions") ?? .zero } set { _simKeep(self, "intrinsicMatrixReferenceDimensions", newValue) } }
  public var extrinsicMatrix: matrix_float4x3 { get { _simKept(self, "extrinsicMatrix") ?? _missing() } set { _simKeep(self, "extrinsicMatrix", newValue) } }
  public var pixelSize: Float { get { _simKept(self, "pixelSize") ?? 0 } set { _simKeep(self, "pixelSize", newValue) } }
  public var lensDistortionLookupTable: Data? { get { _simKept(self, "lensDistortionLookupTable") ?? nil } set { _simKeep(self, "lensDistortionLookupTable", newValue) } }
  public var inverseLensDistortionLookupTable: Data? { get { _simKept(self, "inverseLensDistortionLookupTable") ?? nil } set { _simKeep(self, "inverseLensDistortionLookupTable", newValue) } }
  public var lensDistortionCenter: CGPoint { get { _simKept(self, "lensDistortionCenter") ?? .zero } set { _simKeep(self, "lensDistortionCenter", newValue) } }
}
extension AVCaptureMetadataOutput {
  public var requiredMetadataObjectTypesForCinematicVideoCapture: [AVMetadataObject.ObjectType] { get { _simKept(self, "requiredMetadataObjectTypesForCinematicVideoCapture") ?? [] } set { _simKeep(self, "requiredMetadataObjectTypesForCinematicVideoCapture", newValue) } }
}
extension AVMetadataObject {
  public var isFixedFocus: Bool { get { _simKept(self, "isFixedFocus") ?? false } set { _simKeep(self, "isFixedFocus", newValue) } }
  public var cinematicVideoFocusMode: AVCaptureDevice.CinematicVideoFocusMode { get { _simKept(self, "cinematicVideoFocusMode") ?? .none } set { _simKeep(self, "cinematicVideoFocusMode", newValue) } }
  public var groupID: Int { get { _simKept(self, "groupID") ?? 0 } set { _simKeep(self, "groupID", newValue) } }
  public var objectID: Int { get { _simKept(self, "objectID") ?? 0 } set { _simKeep(self, "objectID", newValue) } }
}
extension AVMetadataObject.ObjectType {
}
extension AVMetadataMachineReadableCodeObject {
  public var descriptor: CIBarcodeDescriptor? { get { _simKept(self, "descriptor") ?? nil } set { _simKeep(self, "descriptor", newValue) } }
}
extension AVAudioMix {
  public var inputParameters: [AVAudioMixInputParameters] { get { _simKept(self, "inputParameters") ?? [] } set { _simKeep(self, "inputParameters", newValue) } }
}
extension AVError {
}
