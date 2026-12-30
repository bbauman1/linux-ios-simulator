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
  public static let commonIdentifierAccessibilityDescription = AVMetadataIdentifier(rawValue: "common/accessibilityDescription")
  public static let commonIdentifierAssetIdentifier = AVMetadataIdentifier(rawValue: "common/identifier")
  public static let commonIdentifierAuthor = AVMetadataIdentifier(rawValue: "common/author")
  public static let commonIdentifierContributor = AVMetadataIdentifier(rawValue: "common/contributor")
  public static let commonIdentifierCopyrights = AVMetadataIdentifier(rawValue: "common/copyrights")
  public static let commonIdentifierCreator = AVMetadataIdentifier(rawValue: "common/creator")
  public static let commonIdentifierFormat = AVMetadataIdentifier(rawValue: "common/format")
  public static let commonIdentifierLanguage = AVMetadataIdentifier(rawValue: "common/language")
  public static let commonIdentifierLastModifiedDate = AVMetadataIdentifier(rawValue: "common/lastModifiedDate")
  public static let commonIdentifierLocation = AVMetadataIdentifier(rawValue: "common/location")
  public static let commonIdentifierMake = AVMetadataIdentifier(rawValue: "common/make")
  public static let commonIdentifierModel = AVMetadataIdentifier(rawValue: "common/model")
  public static let commonIdentifierPublisher = AVMetadataIdentifier(rawValue: "common/publisher")
  public static let commonIdentifierRelation = AVMetadataIdentifier(rawValue: "common/relation")
  public static let commonIdentifierSoftware = AVMetadataIdentifier(rawValue: "common/software")
  public static let commonIdentifierSource = AVMetadataIdentifier(rawValue: "common/source")
  public static let commonIdentifierSubject = AVMetadataIdentifier(rawValue: "common/subject")
  public static let commonIdentifierType = AVMetadataIdentifier(rawValue: "common/type")
  public static let iTunesMetadataAccountKind = AVMetadataIdentifier(rawValue: "itsk/akID")
  public static let iTunesMetadataAcknowledgement = AVMetadataIdentifier(rawValue: "itsk/%A9cak")
  public static let iTunesMetadataAlbum = AVMetadataIdentifier(rawValue: "itsk/%A9alb")
  public static let iTunesMetadataAlbumArtist = AVMetadataIdentifier(rawValue: "itsk/aART")
  public static let iTunesMetadataAppleID = AVMetadataIdentifier(rawValue: "itsk/apID")
  public static let iTunesMetadataArranger = AVMetadataIdentifier(rawValue: "itsk/%A9arg")
  public static let iTunesMetadataArtDirector = AVMetadataIdentifier(rawValue: "itsk/%A9ard")
  public static let iTunesMetadataArtist = AVMetadataIdentifier(rawValue: "itsk/%A9ART")
  public static let iTunesMetadataArtistID = AVMetadataIdentifier(rawValue: "itsk/atID")
  public static let iTunesMetadataAuthor = AVMetadataIdentifier(rawValue: "itsk/%A9aut")
  public static let iTunesMetadataBeatsPerMin = AVMetadataIdentifier(rawValue: "itsk/tmpo")
  public static let iTunesMetadataComposer = AVMetadataIdentifier(rawValue: "itsk/%A9wrt")
  public static let iTunesMetadataConductor = AVMetadataIdentifier(rawValue: "itsk/%A9con")
  public static let iTunesMetadataContentRating = AVMetadataIdentifier(rawValue: "itsk/rtng")
  public static let iTunesMetadataCopyright = AVMetadataIdentifier(rawValue: "itsk/cprt")
  public static let iTunesMetadataCoverArt = AVMetadataIdentifier(rawValue: "itsk/covr")
  public static let iTunesMetadataCredits = AVMetadataIdentifier(rawValue: "itsk/%A9src")
  public static let iTunesMetadataDescription = AVMetadataIdentifier(rawValue: "itsk/%A9des")
  public static let iTunesMetadataDirector = AVMetadataIdentifier(rawValue: "itsk/%A9dir")
  public static let iTunesMetadataDiscCompilation = AVMetadataIdentifier(rawValue: "itsk/cpil")
  public static let iTunesMetadataDiscNumber = AVMetadataIdentifier(rawValue: "itsk/disk")
  public static let iTunesMetadataEncodedBy = AVMetadataIdentifier(rawValue: "itsk/%A9enc")
  public static let iTunesMetadataEncodingTool = AVMetadataIdentifier(rawValue: "itsk/%A9too")
  public static let iTunesMetadataEQ = AVMetadataIdentifier(rawValue: "itsk/%A9equ")
  public static let iTunesMetadataExecProducer = AVMetadataIdentifier(rawValue: "itsk/%A9xpd")
  public static let iTunesMetadataGenreID = AVMetadataIdentifier(rawValue: "itsk/geID")
  public static let iTunesMetadataGrouping = AVMetadataIdentifier(rawValue: "itsk/grup")
  public static let iTunesMetadataLinerNotes = AVMetadataIdentifier(rawValue: "itsk/%A9lnt")
  public static let iTunesMetadataLyrics = AVMetadataIdentifier(rawValue: "itsk/%A9lyr")
  public static let iTunesMetadataOnlineExtras = AVMetadataIdentifier(rawValue: "itsk/%A9url")
  public static let iTunesMetadataOriginalArtist = AVMetadataIdentifier(rawValue: "itsk/%A9ope")
  public static let iTunesMetadataPerformer = AVMetadataIdentifier(rawValue: "itsk/%A9prf")
  public static let iTunesMetadataPhonogramRights = AVMetadataIdentifier(rawValue: "itsk/%A9phg")
  public static let iTunesMetadataPlaylistID = AVMetadataIdentifier(rawValue: "itsk/plID")
  public static let iTunesMetadataPredefinedGenre = AVMetadataIdentifier(rawValue: "itsk/gnre")
  public static let iTunesMetadataProducer = AVMetadataIdentifier(rawValue: "itsk/%A9prd")
  public static let iTunesMetadataPublisher = AVMetadataIdentifier(rawValue: "itsk/%A9pub")
  public static let iTunesMetadataRecordCompany = AVMetadataIdentifier(rawValue: "itsk/%A9mak")
  public static let iTunesMetadataReleaseDate = AVMetadataIdentifier(rawValue: "itsk/%A9day")
  public static let iTunesMetadataSoloist = AVMetadataIdentifier(rawValue: "itsk/%A9sol")
  public static let iTunesMetadataSongID = AVMetadataIdentifier(rawValue: "itsk/cnID")
  public static let iTunesMetadataSongName = AVMetadataIdentifier(rawValue: "itsk/%A9nam")
  public static let iTunesMetadataSoundEngineer = AVMetadataIdentifier(rawValue: "itsk/%A9sne")
  public static let iTunesMetadataThanks = AVMetadataIdentifier(rawValue: "itsk/%A9thx")
  public static let iTunesMetadataTrackNumber = AVMetadataIdentifier(rawValue: "itsk/trkn")
  public static let iTunesMetadataUserComment = AVMetadataIdentifier(rawValue: "itsk/%A9cmt")
  public static let iTunesMetadataUserGenre = AVMetadataIdentifier(rawValue: "itsk/%A9gen")
  public static let quickTimeMetadataAIMEData = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.aime-data")
  public static let quickTimeMetadataAccessibilityDescription = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.accessibility.description")
  public static let quickTimeMetadataAlbum = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.album")
  public static let quickTimeMetadataArranger = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.arranger")
  public static let quickTimeMetadataArtist = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.artist")
  public static let quickTimeMetadataArtwork = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.artwork")
  public static let quickTimeMetadataAuthor = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.author")
  public static let quickTimeMetadataAutoLivePhoto = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.live-photo.auto")
  public static let quickTimeMetadataCameraFocalLength35mmEquivalent = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.camera.focal_length.35mm_equivalent")
  public static let quickTimeMetadataCameraFrameReadoutTime = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.camera.framereadouttimeinmicroseconds")
  public static let quickTimeMetadataCameraISOSensitivity = AVMetadataIdentifier(rawValue: "mdta/org.smpte.rdd18.camera.isosensitivity")
  public static let quickTimeMetadataCameraIdentifier = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.camera.identifier")
  public static let quickTimeMetadataCameraLensIrisFNumber = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.camera.lens_irisfnumber")
  public static let quickTimeMetadataCameraLensModel = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.camera.lens_model")
  public static let quickTimeMetadataCameraShutterSpeedAngle = AVMetadataIdentifier(rawValue: "mdta/org.smpte.rdd18.camera.shutterspeed_angle")
  public static let quickTimeMetadataCameraShutterSpeedTime = AVMetadataIdentifier(rawValue: "mdta/org.smpte.rdd18.camera.shutterspeed_time")
  public static let quickTimeMetadataCameraWhiteBalance = AVMetadataIdentifier(rawValue: "mdta/org.smpte.rdd18.camera.whitebalance")
  public static let quickTimeMetadataCinematicVideoIntent = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.cinematic-video-intent")
  public static let quickTimeMetadataCollectionUser = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.collection.user")
  public static let quickTimeMetadataComment = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.comment")
  public static let quickTimeMetadataComposer = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.composer")
  public static let quickTimeMetadataContentIdentifier = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.content.identifier")
  public static let quickTimeMetadataCopyright = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.copyright")
  public static let quickTimeMetadataCreationDate = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.creationdate")
  public static let quickTimeMetadataCredits = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.credits")
  public static let quickTimeMetadataDescription = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.description")
  public static let quickTimeMetadataDetectedCatBody = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.detected-cat-body")
  public static let quickTimeMetadataDetectedDogBody = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.detected-dog-body")
  public static let quickTimeMetadataDetectedFace = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.detected-face")
  public static let quickTimeMetadataDetectedHumanBody = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.detected-human-body")
  public static let quickTimeMetadataDetectedSalientObject = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.detected-salient-object")
  public static let quickTimeMetadataDirectionFacing = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.direction.facing")
  public static let quickTimeMetadataDirectionMotion = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.direction.motion")
  public static let quickTimeMetadataDirector = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.director")
  public static let quickTimeMetadataDisplayName = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.displayname")
  public static let quickTimeMetadataEncodedBy = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.encodedby")
  public static let quickTimeMetadataFullFrameRatePlaybackIntent = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.full-frame-rate-playback-intent")
  public static let quickTimeMetadataInformation = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.information")
  public static let quickTimeMetadataIsMontage = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.is-montage")
  public static let quickTimeMetadataKeywords = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.keywords")
  public static let quickTimeMetadataLivePhotoVitalityScore = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.live-photo.vitality-score")
  public static let quickTimeMetadataLivePhotoVitalityScoringVersion = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.live-photo.vitality-scoring-version")
  public static let quickTimeMetadataLocationBody = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.location.body")
  public static let quickTimeMetadataLocationDate = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.location.date")
  public static let quickTimeMetadataLocationHorizontalAccuracyInMeters = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.location.accuracy.horizontal")
  public static let quickTimeMetadataLocationName = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.location.name")
  public static let quickTimeMetadataLocationNote = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.location.note")
  public static let quickTimeMetadataLocationRole = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.location.role")
  public static let quickTimeMetadataMake = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.make")
  public static let quickTimeMetadataModel = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.model")
  public static let quickTimeMetadataOriginalArtist = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.originalartist")
  public static let quickTimeMetadataPerformer = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.performer")
  public static let quickTimeMetadataPhonogramRights = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.phonogramrights")
  public static let quickTimeMetadataPreferredAffineTransform = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.preferred-affine-transform")
  public static let quickTimeMetadataPresentationImmersiveMedia = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.video.presentation.immersive-media")
  public static let quickTimeMetadataProducer = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.producer")
  public static let quickTimeMetadataPublisher = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.publisher")
  public static let quickTimeMetadataRatingUser = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.rating.user")
  public static let quickTimeMetadataSoftware = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.software")
  public static let quickTimeMetadataSpatialOverCaptureQualityScore = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.spatial-overcapture.quality-score")
  public static let quickTimeMetadataSpatialOverCaptureQualityScoringVersion = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.spatial-overcapture.quality-scoring-version")
  public static let quickTimeMetadataTitle = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.title")
  public static let quickTimeMetadataVideoOrientation = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.video-orientation")
  public static let quickTimeMetadataWhiteBalanceByCCTColorMatrices = AVMetadataIdentifier(rawValue: "mdta/com.apple.proresraw.whitebalance.bycct.colormatrices")
  public static let quickTimeMetadataWhiteBalanceByCCTWhiteBalanceFactors = AVMetadataIdentifier(rawValue: "mdta/com.apple.proresraw.whitebalance.bycct.whitebalancefactors")
  public static let quickTimeMetadataYear = AVMetadataIdentifier(rawValue: "mdta/com.apple.quicktime.year")
  public static let quickTimeMetadataiXML = AVMetadataIdentifier(rawValue: "mdta/info.ixml.xml")
  public static let quickTimeUserDataAccessibilityDescription = AVMetadataIdentifier(rawValue: "udta/%A9ade")
  public static let quickTimeUserDataAlbum = AVMetadataIdentifier(rawValue: "udta/%A9alb")
  public static let quickTimeUserDataArranger = AVMetadataIdentifier(rawValue: "udta/%A9arg")
  public static let quickTimeUserDataArtist = AVMetadataIdentifier(rawValue: "udta/%A9ART")
  public static let quickTimeUserDataAuthor = AVMetadataIdentifier(rawValue: "udta/%A9aut")
  public static let quickTimeUserDataChapter = AVMetadataIdentifier(rawValue: "udta/%A9chp")
  public static let quickTimeUserDataComment = AVMetadataIdentifier(rawValue: "udta/%A9cmt")
  public static let quickTimeUserDataComposer = AVMetadataIdentifier(rawValue: "udta/%A9com")
  public static let quickTimeUserDataCopyright = AVMetadataIdentifier(rawValue: "udta/%A9cpy")
  public static let quickTimeUserDataCreationDate = AVMetadataIdentifier(rawValue: "udta/%A9day")
  public static let quickTimeUserDataCredits = AVMetadataIdentifier(rawValue: "udta/%A9src")
  public static let quickTimeUserDataDescription = AVMetadataIdentifier(rawValue: "udta/%A9des")
  public static let quickTimeUserDataDirector = AVMetadataIdentifier(rawValue: "udta/%A9dir")
  public static let quickTimeUserDataDisclaimer = AVMetadataIdentifier(rawValue: "udta/%A9dis")
  public static let quickTimeUserDataEncodedBy = AVMetadataIdentifier(rawValue: "udta/%A9enc")
  public static let quickTimeUserDataFullName = AVMetadataIdentifier(rawValue: "udta/%A9nam")
  public static let quickTimeUserDataGenre = AVMetadataIdentifier(rawValue: "udta/%A9gen")
  public static let quickTimeUserDataHostComputer = AVMetadataIdentifier(rawValue: "udta/%A9hst")
  public static let quickTimeUserDataInformation = AVMetadataIdentifier(rawValue: "udta/%A9inf")
  public static let quickTimeUserDataKeywords = AVMetadataIdentifier(rawValue: "udta/%A9key")
  public static let quickTimeUserDataLocationISO6709 = AVMetadataIdentifier(rawValue: "udta/%A9xyz")
  public static let quickTimeUserDataMake = AVMetadataIdentifier(rawValue: "udta/%A9mak")
  public static let quickTimeUserDataModel = AVMetadataIdentifier(rawValue: "udta/%A9mod")
  public static let quickTimeUserDataOriginalArtist = AVMetadataIdentifier(rawValue: "udta/%A9ope")
  public static let quickTimeUserDataOriginalFormat = AVMetadataIdentifier(rawValue: "udta/%A9fmt")
  public static let quickTimeUserDataOriginalSource = AVMetadataIdentifier(rawValue: "udta/%A9src")
  public static let quickTimeUserDataPerformers = AVMetadataIdentifier(rawValue: "udta/%A9prf")
  public static let quickTimeUserDataPhonogramRights = AVMetadataIdentifier(rawValue: "udta/%A9phg")
  public static let quickTimeUserDataProducer = AVMetadataIdentifier(rawValue: "udta/%A9prd")
  public static let quickTimeUserDataProduct = AVMetadataIdentifier(rawValue: "udta/%A9PRD")
  public static let quickTimeUserDataPublisher = AVMetadataIdentifier(rawValue: "udta/%A9pub")
  public static let quickTimeUserDataSoftware = AVMetadataIdentifier(rawValue: "udta/%A9swr")
  public static let quickTimeUserDataSpecialPlaybackRequirements = AVMetadataIdentifier(rawValue: "udta/%A9req")
  public static let quickTimeUserDataTaggedCharacteristic = AVMetadataIdentifier(rawValue: "udta/tagc")
  public static let quickTimeUserDataTrackName = AVMetadataIdentifier(rawValue: "udta/tnam")
  public static let quickTimeUserDataTrack = AVMetadataIdentifier(rawValue: "udta/%A9trk")
  public static let quickTimeUserDataURLLink = AVMetadataIdentifier(rawValue: "udta/%A9url")
  public static let quickTimeUserDataWarning = AVMetadataIdentifier(rawValue: "udta/%A9wrn")
  public static let quickTimeUserDataWriter = AVMetadataIdentifier(rawValue: "udta/%A9wrt")
  public static let id3MetadataAlbumSortOrder = AVMetadataIdentifier(rawValue: "id3/TSOA")
  public static let id3MetadataAlbumTitle = AVMetadataIdentifier(rawValue: "id3/TALB")
  public static let id3MetadataAttachedPicture = AVMetadataIdentifier(rawValue: "id3/APIC")
  public static let id3MetadataAudioEncryption = AVMetadataIdentifier(rawValue: "id3/AENC")
  public static let id3MetadataAudioSeekPointIndex = AVMetadataIdentifier(rawValue: "id3/ASPI")
  public static let id3MetadataBand = AVMetadataIdentifier(rawValue: "id3/TPE2")
  public static let id3MetadataBeatsPerMinute = AVMetadataIdentifier(rawValue: "id3/TBPM")
  public static let id3MetadataComments = AVMetadataIdentifier(rawValue: "id3/COMM")
  public static let id3MetadataCommercial = AVMetadataIdentifier(rawValue: "id3/COMR")
  public static let id3MetadataCommercialInformation = AVMetadataIdentifier(rawValue: "id3/WCOM")
  public static let id3MetadataComposer = AVMetadataIdentifier(rawValue: "id3/TCOM")
  public static let id3MetadataConductor = AVMetadataIdentifier(rawValue: "id3/TPE3")
  public static let id3MetadataContentGroupDescription = AVMetadataIdentifier(rawValue: "id3/TIT1")
  public static let id3MetadataContentType = AVMetadataIdentifier(rawValue: "id3/TCON")
  public static let id3MetadataCopyright = AVMetadataIdentifier(rawValue: "id3/TCOP")
  public static let id3MetadataCopyrightInformation = AVMetadataIdentifier(rawValue: "id3/WCOP")
  public static let id3MetadataDate = AVMetadataIdentifier(rawValue: "id3/TDAT")
  public static let id3MetadataEncodedBy = AVMetadataIdentifier(rawValue: "id3/TENC")
  public static let id3MetadataEncodedWith = AVMetadataIdentifier(rawValue: "id3/TSSE")
  public static let id3MetadataEncodingTime = AVMetadataIdentifier(rawValue: "id3/TDEN")
  public static let id3MetadataEncryption = AVMetadataIdentifier(rawValue: "id3/ENCR")
  public static let id3MetadataEqualization = AVMetadataIdentifier(rawValue: "id3/EQUA")
  public static let id3MetadataEqualization2 = AVMetadataIdentifier(rawValue: "id3/EQU2")
  public static let id3MetadataEventTimingCodes = AVMetadataIdentifier(rawValue: "id3/ETCO")
  public static let id3MetadataFileOwner = AVMetadataIdentifier(rawValue: "id3/TOWN")
  public static let id3MetadataFileType = AVMetadataIdentifier(rawValue: "id3/TFLT")
  public static let id3MetadataGeneralEncapsulatedObject = AVMetadataIdentifier(rawValue: "id3/GEOB")
  public static let id3MetadataGroupIdentifier = AVMetadataIdentifier(rawValue: "id3/GRID")
  public static let id3MetadataInitialKey = AVMetadataIdentifier(rawValue: "id3/TKEY")
  public static let id3MetadataInternationalStandardRecordingCode = AVMetadataIdentifier(rawValue: "id3/TSRC")
  public static let id3MetadataInternetRadioStationName = AVMetadataIdentifier(rawValue: "id3/TRSN")
  public static let id3MetadataInternetRadioStationOwner = AVMetadataIdentifier(rawValue: "id3/TRSO")
  public static let id3MetadataInvolvedPeopleList_v23 = AVMetadataIdentifier(rawValue: "id3/IPLS")
  public static let id3MetadataInvolvedPeopleList_v24 = AVMetadataIdentifier(rawValue: "id3/TIPL")
  public static let id3MetadataLanguage = AVMetadataIdentifier(rawValue: "id3/TLAN")
  public static let id3MetadataLeadPerformer = AVMetadataIdentifier(rawValue: "id3/TPE1")
  public static let id3MetadataLength = AVMetadataIdentifier(rawValue: "id3/TLEN")
  public static let id3MetadataLink = AVMetadataIdentifier(rawValue: "id3/LINK")
  public static let id3MetadataLyricist = AVMetadataIdentifier(rawValue: "id3/TEXT")
  public static let id3MetadataMediaType = AVMetadataIdentifier(rawValue: "id3/TMED")
  public static let id3MetadataModifiedBy = AVMetadataIdentifier(rawValue: "id3/TPE4")
  public static let id3MetadataMood = AVMetadataIdentifier(rawValue: "id3/TMOO")
  public static let id3MetadataMPEGLocationLookupTable = AVMetadataIdentifier(rawValue: "id3/MLLT")
  public static let id3MetadataMusicCDIdentifier = AVMetadataIdentifier(rawValue: "id3/MCDI")
  public static let id3MetadataMusicianCreditsList = AVMetadataIdentifier(rawValue: "id3/TMCL")
  public static let id3MetadataOfficialArtistWebpage = AVMetadataIdentifier(rawValue: "id3/WOAR")
  public static let id3MetadataOfficialAudioFileWebpage = AVMetadataIdentifier(rawValue: "id3/WOAF")
  public static let id3MetadataOfficialAudioSourceWebpage = AVMetadataIdentifier(rawValue: "id3/WOAS")
  public static let id3MetadataOfficialInternetRadioStationHomepage = AVMetadataIdentifier(rawValue: "id3/WORS")
  public static let id3MetadataOfficialPublisherWebpage = AVMetadataIdentifier(rawValue: "id3/WPUB")
  public static let id3MetadataOriginalAlbumTitle = AVMetadataIdentifier(rawValue: "id3/TOAL")
  public static let id3MetadataOriginalArtist = AVMetadataIdentifier(rawValue: "id3/TOPE")
  public static let id3MetadataOriginalFilename = AVMetadataIdentifier(rawValue: "id3/TOFN")
  public static let id3MetadataOriginalLyricist = AVMetadataIdentifier(rawValue: "id3/TOLY")
  public static let id3MetadataOriginalReleaseTime = AVMetadataIdentifier(rawValue: "id3/TDOR")
  public static let id3MetadataOriginalReleaseYear = AVMetadataIdentifier(rawValue: "id3/TORY")
  public static let id3MetadataOwnership = AVMetadataIdentifier(rawValue: "id3/OWNE")
  public static let id3MetadataPartOfASet = AVMetadataIdentifier(rawValue: "id3/TPOS")
  public static let id3MetadataPayment = AVMetadataIdentifier(rawValue: "id3/WPAY")
  public static let id3MetadataPerformerSortOrder = AVMetadataIdentifier(rawValue: "id3/TSOP")
  public static let id3MetadataPlayCounter = AVMetadataIdentifier(rawValue: "id3/PCNT")
  public static let id3MetadataPlaylistDelay = AVMetadataIdentifier(rawValue: "id3/TDLY")
  public static let id3MetadataPopularimeter = AVMetadataIdentifier(rawValue: "id3/POPM")
  public static let id3MetadataPositionSynchronization = AVMetadataIdentifier(rawValue: "id3/POSS")
  public static let id3MetadataPrivate = AVMetadataIdentifier(rawValue: "id3/PRIV")
  public static let id3MetadataProducedNotice = AVMetadataIdentifier(rawValue: "id3/TPRO")
  public static let id3MetadataPublisher = AVMetadataIdentifier(rawValue: "id3/TPUB")
  public static let id3MetadataRecommendedBufferSize = AVMetadataIdentifier(rawValue: "id3/RBUF")
  public static let id3MetadataRecordingDates = AVMetadataIdentifier(rawValue: "id3/TRDA")
  public static let id3MetadataRecordingTime = AVMetadataIdentifier(rawValue: "id3/TDRC")
  public static let id3MetadataRelativeVolumeAdjustment = AVMetadataIdentifier(rawValue: "id3/RVAD")
  public static let id3MetadataRelativeVolumeAdjustment2 = AVMetadataIdentifier(rawValue: "id3/RVA2")
  public static let id3MetadataReleaseTime = AVMetadataIdentifier(rawValue: "id3/TDRL")
  public static let id3MetadataReverb = AVMetadataIdentifier(rawValue: "id3/RVRB")
  public static let id3MetadataSeek = AVMetadataIdentifier(rawValue: "id3/SEEK")
  public static let id3MetadataSetSubtitle = AVMetadataIdentifier(rawValue: "id3/TSST")
  public static let id3MetadataSignature = AVMetadataIdentifier(rawValue: "id3/SIGN")
  public static let id3MetadataSize = AVMetadataIdentifier(rawValue: "id3/TSIZ")
  public static let id3MetadataSubTitle = AVMetadataIdentifier(rawValue: "id3/TIT3")
  public static let id3MetadataSynchronizedLyric = AVMetadataIdentifier(rawValue: "id3/SYLT")
  public static let id3MetadataSynchronizedTempoCodes = AVMetadataIdentifier(rawValue: "id3/SYTC")
  public static let id3MetadataTaggingTime = AVMetadataIdentifier(rawValue: "id3/TDTG")
  public static let id3MetadataTermsOfUse = AVMetadataIdentifier(rawValue: "id3/USER")
  public static let id3MetadataTime = AVMetadataIdentifier(rawValue: "id3/TIME")
  public static let id3MetadataTitleDescription = AVMetadataIdentifier(rawValue: "id3/TIT2")
  public static let id3MetadataTitleSortOrder = AVMetadataIdentifier(rawValue: "id3/TSOT")
  public static let id3MetadataTrackNumber = AVMetadataIdentifier(rawValue: "id3/TRCK")
  public static let id3MetadataUniqueFileIdentifier = AVMetadataIdentifier(rawValue: "id3/UFID")
  public static let id3MetadataUnsynchronizedLyric = AVMetadataIdentifier(rawValue: "id3/USLT")
  public static let id3MetadataUserText = AVMetadataIdentifier(rawValue: "id3/TXXX")
  public static let id3MetadataUserURL = AVMetadataIdentifier(rawValue: "id3/WXXX")
  public static let id3MetadataYear = AVMetadataIdentifier(rawValue: "id3/TYER")
  public static let id3MetadataCommerical = AVMetadataIdentifier(rawValue: "id3/COMR")
  public static let identifier3GPUserDataAlbumAndTrack = AVMetadataIdentifier(rawValue: "uiso/albm")
  public static let identifier3GPUserDataAuthor = AVMetadataIdentifier(rawValue: "uiso/auth")
  public static let identifier3GPUserDataCollection = AVMetadataIdentifier(rawValue: "uiso/coll")
  public static let identifier3GPUserDataCopyright = AVMetadataIdentifier(rawValue: "uiso/cprt")
  public static let identifier3GPUserDataDescription = AVMetadataIdentifier(rawValue: "uiso/dscp")
  public static let identifier3GPUserDataGenre = AVMetadataIdentifier(rawValue: "uiso/gnre")
  public static let identifier3GPUserDataKeywordList = AVMetadataIdentifier(rawValue: "uiso/kywd")
  public static let identifier3GPUserDataLocation = AVMetadataIdentifier(rawValue: "uiso/loci")
  public static let identifier3GPUserDataMediaClassification = AVMetadataIdentifier(rawValue: "uiso/clsf")
  public static let identifier3GPUserDataMediaRating = AVMetadataIdentifier(rawValue: "uiso/rtng")
  public static let identifier3GPUserDataPerformer = AVMetadataIdentifier(rawValue: "uiso/perf")
  public static let identifier3GPUserDataRecordingYear = AVMetadataIdentifier(rawValue: "uiso/yrrc")
  public static let identifier3GPUserDataThumbnail = AVMetadataIdentifier(rawValue: "uiso/thmb")
  public static let identifier3GPUserDataTitle = AVMetadataIdentifier(rawValue: "uiso/titl")
  public static let identifier3GPUserDataUserRating = AVMetadataIdentifier(rawValue: "uiso/urat")
  public static let isoUserDataAccessibilityDescription = AVMetadataIdentifier(rawValue: "uiso/ades")
  public static let isoUserDataCopyright = AVMetadataIdentifier(rawValue: "uiso/cprt")
  public static let isoUserDataDate = AVMetadataIdentifier(rawValue: "uiso/date")
  public static let isoUserDataTaggedCharacteristic = AVMetadataIdentifier(rawValue: "uiso/tagc")
  public static let icyMetadataStreamTitle = AVMetadataIdentifier(rawValue: "icy/StreamTitle")
  public static let icyMetadataStreamURL = AVMetadataIdentifier(rawValue: "icy/StreamUrl")
  public static let isoUserDataAudioStreamLoudness = AVMetadataIdentifier(rawValue: "isoUserDataAudioStreamLoudness")
  public static let isoUserDataContentTypeForLoudnessControl = AVMetadataIdentifier(rawValue: "isoUserDataContentTypeForLoudnessControl")
  public static let quickTimeUserDataAudioStreamLoudness = AVMetadataIdentifier(rawValue: "quickTimeUserDataAudioStreamLoudness")
  public static let quickTimeUserDataContentTypeForLoudnessControl = AVMetadataIdentifier(rawValue: "quickTimeUserDataContentTypeForLoudnessControl")
}
extension AVMetadataKey {
  public static let commonKeyAccessibilityDescription = AVMetadataKey(rawValue: "accessibilityDescription")
  public static let commonKeyContributor = AVMetadataKey(rawValue: "contributor")
  public static let commonKeyCopyrights = AVMetadataKey(rawValue: "copyrights")
  public static let commonKeyCreator = AVMetadataKey(rawValue: "creator")
  public static let commonKeyFormat = AVMetadataKey(rawValue: "format")
  public static let commonKeyIdentifier = AVMetadataKey(rawValue: "identifier")
  public static let commonKeyLanguage = AVMetadataKey(rawValue: "language")
  public static let commonKeyLastModifiedDate = AVMetadataKey(rawValue: "lastModifiedDate")
  public static let commonKeyMake = AVMetadataKey(rawValue: "make")
  public static let commonKeyModel = AVMetadataKey(rawValue: "model")
  public static let commonKeyPublisher = AVMetadataKey(rawValue: "publisher")
  public static let commonKeyRelation = AVMetadataKey(rawValue: "relation")
  public static let commonKeySoftware = AVMetadataKey(rawValue: "software")
  public static let commonKeySource = AVMetadataKey(rawValue: "source")
  public static let commonKeySubject = AVMetadataKey(rawValue: "subject")
  public static let iTunesMetadataKeyAccountKind = AVMetadataKey(rawValue: "akID")
  public static let iTunesMetadataKeyAcknowledgement = AVMetadataKey(rawValue: "@cak")
  public static let iTunesMetadataKeyAlbum = AVMetadataKey(rawValue: "@alb")
  public static let iTunesMetadataKeyAlbumArtist = AVMetadataKey(rawValue: "aART")
  public static let iTunesMetadataKeyAppleID = AVMetadataKey(rawValue: "apID")
  public static let iTunesMetadataKeyArranger = AVMetadataKey(rawValue: "@arg")
  public static let iTunesMetadataKeyArtDirector = AVMetadataKey(rawValue: "@ard")
  public static let iTunesMetadataKeyArtist = AVMetadataKey(rawValue: "@ART")
  public static let iTunesMetadataKeyArtistID = AVMetadataKey(rawValue: "atID")
  public static let iTunesMetadataKeyAuthor = AVMetadataKey(rawValue: "@aut")
  public static let iTunesMetadataKeyBeatsPerMin = AVMetadataKey(rawValue: "tmpo")
  public static let iTunesMetadataKeyComposer = AVMetadataKey(rawValue: "@wrt")
  public static let iTunesMetadataKeyConductor = AVMetadataKey(rawValue: "@con")
  public static let iTunesMetadataKeyContentRating = AVMetadataKey(rawValue: "rtng")
  public static let iTunesMetadataKeyCopyright = AVMetadataKey(rawValue: "cprt")
  public static let iTunesMetadataKeyCoverArt = AVMetadataKey(rawValue: "covr")
  public static let iTunesMetadataKeyCredits = AVMetadataKey(rawValue: "@src")
  public static let iTunesMetadataKeyDescription = AVMetadataKey(rawValue: "@des")
  public static let iTunesMetadataKeyDirector = AVMetadataKey(rawValue: "@dir")
  public static let iTunesMetadataKeyDiscCompilation = AVMetadataKey(rawValue: "cpil")
  public static let iTunesMetadataKeyDiscNumber = AVMetadataKey(rawValue: "disk")
  public static let iTunesMetadataKeyEncodedBy = AVMetadataKey(rawValue: "@enc")
  public static let iTunesMetadataKeyEncodingTool = AVMetadataKey(rawValue: "@too")
  public static let iTunesMetadataKeyEQ = AVMetadataKey(rawValue: "@equ")
  public static let iTunesMetadataKeyExecProducer = AVMetadataKey(rawValue: "@xpd")
  public static let iTunesMetadataKeyGenreID = AVMetadataKey(rawValue: "geID")
  public static let iTunesMetadataKeyGrouping = AVMetadataKey(rawValue: "grup")
  public static let iTunesMetadataKeyLinerNotes = AVMetadataKey(rawValue: "@lnt")
  public static let iTunesMetadataKeyLyrics = AVMetadataKey(rawValue: "@lyr")
  public static let iTunesMetadataKeyOnlineExtras = AVMetadataKey(rawValue: "@url")
  public static let iTunesMetadataKeyOriginalArtist = AVMetadataKey(rawValue: "@ope")
  public static let iTunesMetadataKeyPerformer = AVMetadataKey(rawValue: "@prf")
  public static let iTunesMetadataKeyPhonogramRights = AVMetadataKey(rawValue: "@phg")
  public static let iTunesMetadataKeyPlaylistID = AVMetadataKey(rawValue: "plID")
  public static let iTunesMetadataKeyPredefinedGenre = AVMetadataKey(rawValue: "gnre")
  public static let iTunesMetadataKeyProducer = AVMetadataKey(rawValue: "@prd")
  public static let iTunesMetadataKeyPublisher = AVMetadataKey(rawValue: "@pub")
  public static let iTunesMetadataKeyRecordCompany = AVMetadataKey(rawValue: "@mak")
  public static let iTunesMetadataKeyReleaseDate = AVMetadataKey(rawValue: "@day")
  public static let iTunesMetadataKeySoloist = AVMetadataKey(rawValue: "@sol")
  public static let iTunesMetadataKeySongID = AVMetadataKey(rawValue: "cnID")
  public static let iTunesMetadataKeySongName = AVMetadataKey(rawValue: "@nam")
  public static let iTunesMetadataKeySoundEngineer = AVMetadataKey(rawValue: "@sne")
  public static let iTunesMetadataKeyThanks = AVMetadataKey(rawValue: "@thx")
  public static let iTunesMetadataKeyTrackNumber = AVMetadataKey(rawValue: "trkn")
  public static let iTunesMetadataKeyTrackSubTitle = AVMetadataKey(rawValue: "@st3")
  public static let iTunesMetadataKeyUserComment = AVMetadataKey(rawValue: "@cmt")
  public static let iTunesMetadataKeyUserGenre = AVMetadataKey(rawValue: "@gen")
  public static let quickTimeMetadataKeyAccessibilityDescription = AVMetadataKey(rawValue: "com.apple.quicktime.accessibility.description")
  public static let quickTimeMetadataKeyAlbum = AVMetadataKey(rawValue: "com.apple.quicktime.album")
  public static let quickTimeMetadataKeyArranger = AVMetadataKey(rawValue: "com.apple.quicktime.arranger")
  public static let quickTimeMetadataKeyArtist = AVMetadataKey(rawValue: "com.apple.quicktime.artist")
  public static let quickTimeMetadataKeyArtwork = AVMetadataKey(rawValue: "com.apple.quicktime.artwork")
  public static let quickTimeMetadataKeyAuthor = AVMetadataKey(rawValue: "com.apple.quicktime.author")
  public static let quickTimeMetadataKeyCameraFocalLength35mmEquivalent = AVMetadataKey(rawValue: "com.apple.quicktime.camera.focal_length.35mm_equivalent")
  public static let quickTimeMetadataKeyCameraFrameReadoutTime = AVMetadataKey(rawValue: "com.apple.quicktime.camera.framereadouttimeinmicroseconds")
  public static let quickTimeMetadataKeyCameraISOSensitivity = AVMetadataKey(rawValue: "org.smpte.rdd18.camera.isosensitivity")
  public static let quickTimeMetadataKeyCameraIdentifier = AVMetadataKey(rawValue: "com.apple.quicktime.camera.identifier")
  public static let quickTimeMetadataKeyCameraLensIrisFNumber = AVMetadataKey(rawValue: "com.apple.quicktime.camera.lens_irisfnumber")
  public static let quickTimeMetadataKeyCameraLensModel = AVMetadataKey(rawValue: "com.apple.quicktime.camera.lens_model")
  public static let quickTimeMetadataKeyCameraShutterSpeedAngle = AVMetadataKey(rawValue: "org.smpte.rdd18.camera.shutterspeed_angle")
  public static let quickTimeMetadataKeyCameraShutterSpeedTime = AVMetadataKey(rawValue: "org.smpte.rdd18.camera.shutterspeed_time")
  public static let quickTimeMetadataKeyCameraWhiteBalance = AVMetadataKey(rawValue: "org.smpte.rdd18.camera.whitebalance")
  public static let quickTimeMetadataKeyCinematicVideoIntent = AVMetadataKey(rawValue: "com.apple.quicktime.cinematic-video-intent")
  public static let quickTimeMetadataKeyCollectionUser = AVMetadataKey(rawValue: "com.apple.quicktime.collection.user")
  public static let quickTimeMetadataKeyComment = AVMetadataKey(rawValue: "com.apple.quicktime.comment")
  public static let quickTimeMetadataKeyComposer = AVMetadataKey(rawValue: "com.apple.quicktime.composer")
  public static let quickTimeMetadataKeyContentIdentifier = AVMetadataKey(rawValue: "com.apple.quicktime.content.identifier")
  public static let quickTimeMetadataKeyCopyright = AVMetadataKey(rawValue: "com.apple.quicktime.copyright")
  public static let quickTimeMetadataKeyCreationDate = AVMetadataKey(rawValue: "com.apple.quicktime.creationdate")
  public static let quickTimeMetadataKeyCredits = AVMetadataKey(rawValue: "com.apple.quicktime.credits")
  public static let quickTimeMetadataKeyDescription = AVMetadataKey(rawValue: "com.apple.quicktime.description")
  public static let quickTimeMetadataKeyDirectionFacing = AVMetadataKey(rawValue: "com.apple.quicktime.direction.facing")
  public static let quickTimeMetadataKeyDirectionMotion = AVMetadataKey(rawValue: "com.apple.quicktime.direction.motion")
  public static let quickTimeMetadataKeyDirector = AVMetadataKey(rawValue: "com.apple.quicktime.director")
  public static let quickTimeMetadataKeyDisplayName = AVMetadataKey(rawValue: "com.apple.quicktime.displayname")
  public static let quickTimeMetadataKeyEncodedBy = AVMetadataKey(rawValue: "com.apple.quicktime.encodedby")
  public static let quickTimeMetadataKeyFullFrameRatePlaybackIntent = AVMetadataKey(rawValue: "com.apple.quicktime.full-frame-rate-playback-intent")
  public static let quickTimeMetadataKeyGenre = AVMetadataKey(rawValue: "com.apple.quicktime.genre")
  public static let quickTimeMetadataKeyInformation = AVMetadataKey(rawValue: "com.apple.quicktime.information")
  public static let quickTimeMetadataKeyIsMontage = AVMetadataKey(rawValue: "com.apple.quicktime.is-montage")
  public static let quickTimeMetadataKeyKeywords = AVMetadataKey(rawValue: "com.apple.quicktime.keywords")
  public static let quickTimeMetadataKeyLocationBody = AVMetadataKey(rawValue: "com.apple.quicktime.location.body")
  public static let quickTimeMetadataKeyLocationDate = AVMetadataKey(rawValue: "com.apple.quicktime.location.date")
  public static let quickTimeMetadataKeyLocationISO6709 = AVMetadataKey(rawValue: "com.apple.quicktime.location.ISO6709")
  public static let quickTimeMetadataKeyLocationName = AVMetadataKey(rawValue: "com.apple.quicktime.location.name")
  public static let quickTimeMetadataKeyLocationNote = AVMetadataKey(rawValue: "com.apple.quicktime.location.note")
  public static let quickTimeMetadataKeyLocationRole = AVMetadataKey(rawValue: "com.apple.quicktime.location.role")
  public static let quickTimeMetadataKeyMake = AVMetadataKey(rawValue: "com.apple.quicktime.make")
  public static let quickTimeMetadataKeyModel = AVMetadataKey(rawValue: "com.apple.quicktime.model")
  public static let quickTimeMetadataKeyOriginalArtist = AVMetadataKey(rawValue: "com.apple.quicktime.originalartist")
  public static let quickTimeMetadataKeyPerformer = AVMetadataKey(rawValue: "com.apple.quicktime.performer")
  public static let quickTimeMetadataKeyPhonogramRights = AVMetadataKey(rawValue: "com.apple.quicktime.phonogramrights")
  public static let quickTimeMetadataKeyProducer = AVMetadataKey(rawValue: "com.apple.quicktime.producer")
  public static let quickTimeMetadataKeyPublisher = AVMetadataKey(rawValue: "com.apple.quicktime.publisher")
  public static let quickTimeMetadataKeyRatingUser = AVMetadataKey(rawValue: "com.apple.quicktime.rating.user")
  public static let quickTimeMetadataKeySoftware = AVMetadataKey(rawValue: "com.apple.quicktime.software")
  public static let quickTimeMetadataKeyTitle = AVMetadataKey(rawValue: "com.apple.quicktime.title")
  public static let quickTimeMetadataKeyWhiteBalanceByCCTColorMatrices = AVMetadataKey(rawValue: "com.apple.proresraw.whitebalance.bycct.colormatrices")
  public static let quickTimeMetadataKeyWhiteBalanceByCCTWhiteBalanceFactors = AVMetadataKey(rawValue: "com.apple.proresraw.whitebalance.bycct.whitebalancefactors")
  public static let quickTimeMetadataKeyYear = AVMetadataKey(rawValue: "com.apple.quicktime.year")
  public static let quickTimeMetadataKeyiXML = AVMetadataKey(rawValue: "info.ixml.xml")
  public static let quickTimeUserDataKeyAccessibilityDescription = AVMetadataKey(rawValue: "@ade")
  public static let quickTimeUserDataKeyAlbum = AVMetadataKey(rawValue: "@alb")
  public static let quickTimeUserDataKeyArranger = AVMetadataKey(rawValue: "@arg")
  public static let quickTimeUserDataKeyArtist = AVMetadataKey(rawValue: "@ART")
  public static let quickTimeUserDataKeyAuthor = AVMetadataKey(rawValue: "@aut")
  public static let quickTimeUserDataKeyChapter = AVMetadataKey(rawValue: "@chp")
  public static let quickTimeUserDataKeyComment = AVMetadataKey(rawValue: "@cmt")
  public static let quickTimeUserDataKeyComposer = AVMetadataKey(rawValue: "@com")
  public static let quickTimeUserDataKeyCopyright = AVMetadataKey(rawValue: "@cpy")
  public static let quickTimeUserDataKeyCreationDate = AVMetadataKey(rawValue: "@day")
  public static let quickTimeUserDataKeyCredits = AVMetadataKey(rawValue: "@src")
  public static let quickTimeUserDataKeyDescription = AVMetadataKey(rawValue: "@des")
  public static let quickTimeUserDataKeyDirector = AVMetadataKey(rawValue: "@dir")
  public static let quickTimeUserDataKeyDisclaimer = AVMetadataKey(rawValue: "@dis")
  public static let quickTimeUserDataKeyEncodedBy = AVMetadataKey(rawValue: "@enc")
  public static let quickTimeUserDataKeyFullName = AVMetadataKey(rawValue: "@nam")
  public static let quickTimeUserDataKeyGenre = AVMetadataKey(rawValue: "@gen")
  public static let quickTimeUserDataKeyHostComputer = AVMetadataKey(rawValue: "@hst")
  public static let quickTimeUserDataKeyInformation = AVMetadataKey(rawValue: "@inf")
  public static let quickTimeUserDataKeyKeywords = AVMetadataKey(rawValue: "@key")
  public static let quickTimeUserDataKeyLocationISO6709 = AVMetadataKey(rawValue: "@xyz")
  public static let quickTimeUserDataKeyMake = AVMetadataKey(rawValue: "@mak")
  public static let quickTimeUserDataKeyModel = AVMetadataKey(rawValue: "@mod")
  public static let quickTimeUserDataKeyOriginalArtist = AVMetadataKey(rawValue: "@ope")
  public static let quickTimeUserDataKeyOriginalFormat = AVMetadataKey(rawValue: "@fmt")
  public static let quickTimeUserDataKeyOriginalSource = AVMetadataKey(rawValue: "@src")
  public static let quickTimeUserDataKeyPerformers = AVMetadataKey(rawValue: "@prf")
  public static let quickTimeUserDataKeyPhonogramRights = AVMetadataKey(rawValue: "@phg")
  public static let quickTimeUserDataKeyProducer = AVMetadataKey(rawValue: "@prd")
  public static let quickTimeUserDataKeyProduct = AVMetadataKey(rawValue: "@PRD")
  public static let quickTimeUserDataKeyPublisher = AVMetadataKey(rawValue: "@pub")
  public static let quickTimeUserDataKeySoftware = AVMetadataKey(rawValue: "@swr")
  public static let quickTimeUserDataKeySpecialPlaybackRequirements = AVMetadataKey(rawValue: "@req")
  public static let quickTimeUserDataKeyTaggedCharacteristic = AVMetadataKey(rawValue: "tagc")
  public static let quickTimeUserDataKeyTrack = AVMetadataKey(rawValue: "@trk")
  public static let quickTimeUserDataKeyTrackName = AVMetadataKey(rawValue: "tnam")
  public static let quickTimeUserDataKeyURLLink = AVMetadataKey(rawValue: "@url")
  public static let quickTimeUserDataKeyWarning = AVMetadataKey(rawValue: "@wrn")
  public static let quickTimeUserDataKeyWriter = AVMetadataKey(rawValue: "@wrt")
  public static let id3MetadataKeyAlbumSortOrder = AVMetadataKey(rawValue: "TSOA")
  public static let id3MetadataKeyAlbumTitle = AVMetadataKey(rawValue: "TALB")
  public static let id3MetadataKeyAttachedPicture = AVMetadataKey(rawValue: "APIC")
  public static let id3MetadataKeyAudioEncryption = AVMetadataKey(rawValue: "AENC")
  public static let id3MetadataKeyAudioSeekPointIndex = AVMetadataKey(rawValue: "ASPI")
  public static let id3MetadataKeyBand = AVMetadataKey(rawValue: "TPE2")
  public static let id3MetadataKeyBeatsPerMinute = AVMetadataKey(rawValue: "TBPM")
  public static let id3MetadataKeyComments = AVMetadataKey(rawValue: "COMM")
  public static let id3MetadataKeyCommercial = AVMetadataKey(rawValue: "COMR")
  public static let id3MetadataKeyCommercialInformation = AVMetadataKey(rawValue: "WCOM")
  public static let id3MetadataKeyComposer = AVMetadataKey(rawValue: "TCOM")
  public static let id3MetadataKeyConductor = AVMetadataKey(rawValue: "TPE3")
  public static let id3MetadataKeyContentGroupDescription = AVMetadataKey(rawValue: "TIT1")
  public static let id3MetadataKeyContentType = AVMetadataKey(rawValue: "TCON")
  public static let id3MetadataKeyCopyright = AVMetadataKey(rawValue: "TCOP")
  public static let id3MetadataKeyCopyrightInformation = AVMetadataKey(rawValue: "WCOP")
  public static let id3MetadataKeyDate = AVMetadataKey(rawValue: "TDAT")
  public static let id3MetadataKeyEncodedBy = AVMetadataKey(rawValue: "TENC")
  public static let id3MetadataKeyEncodedWith = AVMetadataKey(rawValue: "TSSE")
  public static let id3MetadataKeyEncodingTime = AVMetadataKey(rawValue: "TDEN")
  public static let id3MetadataKeyEncryption = AVMetadataKey(rawValue: "ENCR")
  public static let id3MetadataKeyEqualization = AVMetadataKey(rawValue: "EQUA")
  public static let id3MetadataKeyEqualization2 = AVMetadataKey(rawValue: "EQU2")
  public static let id3MetadataKeyEventTimingCodes = AVMetadataKey(rawValue: "ETCO")
  public static let id3MetadataKeyFileOwner = AVMetadataKey(rawValue: "TOWN")
  public static let id3MetadataKeyFileType = AVMetadataKey(rawValue: "TFLT")
  public static let id3MetadataKeyGeneralEncapsulatedObject = AVMetadataKey(rawValue: "GEOB")
  public static let id3MetadataKeyGroupIdentifier = AVMetadataKey(rawValue: "GRID")
  public static let id3MetadataKeyInitialKey = AVMetadataKey(rawValue: "TKEY")
  public static let id3MetadataKeyInternationalStandardRecordingCode = AVMetadataKey(rawValue: "TSRC")
  public static let id3MetadataKeyInternetRadioStationName = AVMetadataKey(rawValue: "TRSN")
  public static let id3MetadataKeyInternetRadioStationOwner = AVMetadataKey(rawValue: "TRSO")
  public static let id3MetadataKeyInvolvedPeopleList_v23 = AVMetadataKey(rawValue: "IPLS")
  public static let id3MetadataKeyInvolvedPeopleList_v24 = AVMetadataKey(rawValue: "TIPL")
  public static let id3MetadataKeyLanguage = AVMetadataKey(rawValue: "TLAN")
  public static let id3MetadataKeyLeadPerformer = AVMetadataKey(rawValue: "TPE1")
  public static let id3MetadataKeyLength = AVMetadataKey(rawValue: "TLEN")
  public static let id3MetadataKeyLink = AVMetadataKey(rawValue: "LINK")
  public static let id3MetadataKeyLyricist = AVMetadataKey(rawValue: "TEXT")
  public static let id3MetadataKeyMediaType = AVMetadataKey(rawValue: "TMED")
  public static let id3MetadataKeyModifiedBy = AVMetadataKey(rawValue: "TPE4")
  public static let id3MetadataKeyMood = AVMetadataKey(rawValue: "TMOO")
  public static let id3MetadataKeyMPEGLocationLookupTable = AVMetadataKey(rawValue: "MLLT")
  public static let id3MetadataKeyMusicCDIdentifier = AVMetadataKey(rawValue: "MCDI")
  public static let id3MetadataKeyMusicianCreditsList = AVMetadataKey(rawValue: "TMCL")
  public static let id3MetadataKeyOfficialArtistWebpage = AVMetadataKey(rawValue: "WOAR")
  public static let id3MetadataKeyOfficialAudioFileWebpage = AVMetadataKey(rawValue: "WOAF")
  public static let id3MetadataKeyOfficialAudioSourceWebpage = AVMetadataKey(rawValue: "WOAS")
  public static let id3MetadataKeyOfficialInternetRadioStationHomepage = AVMetadataKey(rawValue: "WORS")
  public static let id3MetadataKeyOfficialPublisherWebpage = AVMetadataKey(rawValue: "WPUB")
  public static let id3MetadataKeyOriginalAlbumTitle = AVMetadataKey(rawValue: "TOAL")
  public static let id3MetadataKeyOriginalArtist = AVMetadataKey(rawValue: "TOPE")
  public static let id3MetadataKeyOriginalFilename = AVMetadataKey(rawValue: "TOFN")
  public static let id3MetadataKeyOriginalLyricist = AVMetadataKey(rawValue: "TOLY")
  public static let id3MetadataKeyOriginalReleaseTime = AVMetadataKey(rawValue: "TDOR")
  public static let id3MetadataKeyOriginalReleaseYear = AVMetadataKey(rawValue: "TORY")
  public static let id3MetadataKeyOwnership = AVMetadataKey(rawValue: "OWNE")
  public static let id3MetadataKeyPartOfASet = AVMetadataKey(rawValue: "TPOS")
  public static let id3MetadataKeyPayment = AVMetadataKey(rawValue: "WPAY")
  public static let id3MetadataKeyPerformerSortOrder = AVMetadataKey(rawValue: "TSOP")
  public static let id3MetadataKeyPlayCounter = AVMetadataKey(rawValue: "PCNT")
  public static let id3MetadataKeyPlaylistDelay = AVMetadataKey(rawValue: "TDLY")
  public static let id3MetadataKeyPopularimeter = AVMetadataKey(rawValue: "POPM")
  public static let id3MetadataKeyPositionSynchronization = AVMetadataKey(rawValue: "POSS")
  public static let id3MetadataKeyPrivate = AVMetadataKey(rawValue: "PRIV")
  public static let id3MetadataKeyProducedNotice = AVMetadataKey(rawValue: "TPRO")
  public static let id3MetadataKeyPublisher = AVMetadataKey(rawValue: "TPUB")
  public static let id3MetadataKeyRecommendedBufferSize = AVMetadataKey(rawValue: "RBUF")
  public static let id3MetadataKeyRecordingDates = AVMetadataKey(rawValue: "TRDA")
  public static let id3MetadataKeyRecordingTime = AVMetadataKey(rawValue: "TDRC")
  public static let id3MetadataKeyRelativeVolumeAdjustment = AVMetadataKey(rawValue: "RVAD")
  public static let id3MetadataKeyRelativeVolumeAdjustment2 = AVMetadataKey(rawValue: "RVA2")
  public static let id3MetadataKeyReleaseTime = AVMetadataKey(rawValue: "TDRL")
  public static let id3MetadataKeyReverb = AVMetadataKey(rawValue: "RVRB")
  public static let id3MetadataKeySeek = AVMetadataKey(rawValue: "SEEK")
  public static let id3MetadataKeySetSubtitle = AVMetadataKey(rawValue: "TSST")
  public static let id3MetadataKeySignature = AVMetadataKey(rawValue: "SIGN")
  public static let id3MetadataKeySize = AVMetadataKey(rawValue: "TSIZ")
  public static let id3MetadataKeySubTitle = AVMetadataKey(rawValue: "TIT3")
  public static let id3MetadataKeySynchronizedLyric = AVMetadataKey(rawValue: "SYLT")
  public static let id3MetadataKeySynchronizedTempoCodes = AVMetadataKey(rawValue: "SYTC")
  public static let id3MetadataKeyTaggingTime = AVMetadataKey(rawValue: "TDTG")
  public static let id3MetadataKeyTermsOfUse = AVMetadataKey(rawValue: "USER")
  public static let id3MetadataKeyTime = AVMetadataKey(rawValue: "TIME")
  public static let id3MetadataKeyTitleDescription = AVMetadataKey(rawValue: "TIT2")
  public static let id3MetadataKeyTitleSortOrder = AVMetadataKey(rawValue: "TSOT")
  public static let id3MetadataKeyTrackNumber = AVMetadataKey(rawValue: "TRCK")
  public static let id3MetadataKeyUniqueFileIdentifier = AVMetadataKey(rawValue: "UFID")
  public static let id3MetadataKeyUnsynchronizedLyric = AVMetadataKey(rawValue: "USLT")
  public static let id3MetadataKeyUserText = AVMetadataKey(rawValue: "TXXX")
  public static let id3MetadataKeyUserURL = AVMetadataKey(rawValue: "WXXX")
  public static let id3MetadataKeyYear = AVMetadataKey(rawValue: "TYER")
  public static let id3MetadataKeyCommerical = AVMetadataKey(rawValue: "COMR")
  public static let metadata3GPUserDataKeyAlbumAndTrack = AVMetadataKey(rawValue: "albm")
  public static let metadata3GPUserDataKeyAuthor = AVMetadataKey(rawValue: "auth")
  public static let metadata3GPUserDataKeyCollection = AVMetadataKey(rawValue: "coll")
  public static let metadata3GPUserDataKeyCopyright = AVMetadataKey(rawValue: "cprt")
  public static let metadata3GPUserDataKeyDescription = AVMetadataKey(rawValue: "dscp")
  public static let metadata3GPUserDataKeyGenre = AVMetadataKey(rawValue: "gnre")
  public static let metadata3GPUserDataKeyKeywordList = AVMetadataKey(rawValue: "kywd")
  public static let metadata3GPUserDataKeyLocation = AVMetadataKey(rawValue: "loci")
  public static let metadata3GPUserDataKeyMediaClassification = AVMetadataKey(rawValue: "clsf")
  public static let metadata3GPUserDataKeyMediaRating = AVMetadataKey(rawValue: "rtng")
  public static let metadata3GPUserDataKeyPerformer = AVMetadataKey(rawValue: "perf")
  public static let metadata3GPUserDataKeyRecordingYear = AVMetadataKey(rawValue: "yrrc")
  public static let metadata3GPUserDataKeyThumbnail = AVMetadataKey(rawValue: "thmb")
  public static let metadata3GPUserDataKeyTitle = AVMetadataKey(rawValue: "titl")
  public static let metadata3GPUserDataKeyUserRating = AVMetadataKey(rawValue: "urat")
  public static let isoUserDataKeyAccessibilityDescription = AVMetadataKey(rawValue: "ades")
  public static let isoUserDataKeyCopyright = AVMetadataKey(rawValue: "cprt")
  public static let isoUserDataKeyDate = AVMetadataKey(rawValue: "date")
  public static let isoUserDataKeyTaggedCharacteristic = AVMetadataKey(rawValue: "tagc")
  public static let icyMetadataKeyStreamTitle = AVMetadataKey(rawValue: "StreamTitle")
  public static let icyMetadataKeyStreamURL = AVMetadataKey(rawValue: "StreamUrl")
}
extension AVMetadataKeySpace {
  public static let audioFile = AVMetadataKeySpace(rawValue: "caaf")
  public static let hlsDateRange = AVMetadataKeySpace(rawValue: "lsdr")
  public static let icy = AVMetadataKeySpace(rawValue: "icy")
  public static let isoUserData = AVMetadataKeySpace(rawValue: "uiso")
  public static let quickTimeUserData = AVMetadataKeySpace(rawValue: "udta")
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
  public static let JPEGXL = AVVideoCodecType(rawValue: "jxlc")
  public static let proResRAW = AVVideoCodecType(rawValue: "aprn")
  public static let proResRAWHQ = AVVideoCodecType(rawValue: "aprh")
  public static let appleProRes4444XQ = AVVideoCodecType(rawValue: "ap4x")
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
  public static let auxiliaryPicture = AVMediaType(rawValue: "auxv")
  public static let metadataObject = AVMediaType(rawValue: "mobj")
}
extension AVMediaCharacteristic {
  public static let containsAlphaChannel = AVMediaCharacteristic(rawValue: "public.contains-alpha-channel")
  public static let frameBased = AVMediaCharacteristic(rawValue: "AVMediaCharacteristicFrameBased")
  public static let usesWideGamutColorSpace = AVMediaCharacteristic(rawValue: "public.uses-wide-gamut-color-space")
  public static let containsStereoMultiviewVideo = AVMediaCharacteristic(rawValue: "public.contains-stereo-multiview-video")
  public static let carriesVideoStereoMetadata = AVMediaCharacteristic(rawValue: "com.apple.quicktime.video.stereo-metadata")
  public static let indicatesHorizontalFieldOfView = AVMediaCharacteristic(rawValue: "public.indicates-horizontal-field-of-view")
  public static let indicatesNonRectilinearProjection = AVMediaCharacteristic(rawValue: "public.indicates-non-rectilinear-projection")
  public static let dubbedTranslation = AVMediaCharacteristic(rawValue: "public.translation.dubbed")
  public static let voiceOverTranslation = AVMediaCharacteristic(rawValue: "public.translation.voice-over")
  public static let enhancesSpeechIntelligibility = AVMediaCharacteristic(rawValue: "public.accessibility.enhances-speech-intelligibility")
  public static let describesMusicAndSoundForAccessibility = AVMediaCharacteristic(rawValue: "public.accessibility.describes-music-and-sound")
  public static let tactileMinimal = AVMediaCharacteristic(rawValue: "public.haptics.minimal")
  public static let easyToRead = AVMediaCharacteristic(rawValue: "public.easy-to-read")
  public static let describesVideoForAccessibility = AVMediaCharacteristic(rawValue: "public.accessibility.describes-video")
  public static let containsOnlyForcedSubtitles = AVMediaCharacteristic(rawValue: "public.subtitles.forced-only")
  public static let languageTranslation = AVMediaCharacteristic(rawValue: "public.translation")
  public static let transcribesSpokenDialogForAccessibility = AVMediaCharacteristic(rawValue: "public.accessibility.transcribes-spoken-dialog")
  public static let isOriginalContent = AVMediaCharacteristic(rawValue: "public.original-content")
  public static let isMainProgramContent = AVMediaCharacteristic(rawValue: "public.main-program-content")
  public static let isAuxiliaryContent = AVMediaCharacteristic(rawValue: "public.auxiliary-content")
  public static let machineGenerated = AVMediaCharacteristic(rawValue: "public.machine-generated")
  public static let signLanguageInterpretationForAccessibility = AVMediaCharacteristic(rawValue: "public.accessibility.sign-language-interpretation")
}
extension AVFileType {
  public static let AHAP = AVFileType(rawValue: "public.haptics-content")
  public static let SCC = AVFileType(rawValue: "com.scenarist.closed-caption")
  public static let ac3 = AVFileType(rawValue: "public.ac3-audio")
  public static let amr = AVFileType(rawValue: "org.3gpp.adaptive-multi-rate-audio")
  public static let appleiTT = AVFileType(rawValue: "com.apple.itunes-timed-text")
  public static let avci = AVFileType(rawValue: "public.avci")
  public static let dcm = AVFileType(rawValue: "org.nema.dicom")
  public static let eac3 = AVFileType(rawValue: "public.enhanced-ac3-audio")
  public static let mobile3GPP2 = AVFileType(rawValue: "public.3gpp2")
  public static let qta = AVFileType(rawValue: "com.apple.quicktime-audio")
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
  public static let lowQualityZeroLatency = AVAudioTimePitchAlgorithm(rawValue: "LowQualityZeroLatency")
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
