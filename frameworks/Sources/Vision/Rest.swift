// Enumerations and names of Apple's Vision, as its public documentation lists them.
import CoreGraphics
@_exported import Foundation

public enum RequestDescriptor: Codable, Hashable, Sendable {
  case classifyImageRequest(ClassifyImageRequest.Revision)
  case detectLensSmudgeRequest(DetectLensSmudgeRequest.Revision)
  case detectDocumentSegmentationRequest(DetectDocumentSegmentationRequest.Revision)
  case recognizeDocumentsRequest(RecognizeDocumentsRequest.Revision)
  case generatePersonInstanceMaskRequest(GeneratePersonInstanceMaskRequest.Revision)
  case generatePersonSegmentationRequest(GeneratePersonSegmentationRequest.Revision)
  case generateIterativeSegmentationRequest(GenerateIterativeSegmentationRequest.Revision)
  case calculateImageAestheticsScoresRequest(CalculateImageAestheticsScoresRequest.Revision)
  case generateAttentionBasedSaliencyImageRequest(GenerateAttentionBasedSaliencyImageRequest.Revision)
  case generateObjectnessBasedSaliencyImageRequest(GenerateObjectnessBasedSaliencyImageRequest.Revision)
  case trackObjectRequest(TrackObjectRequest.Revision)
  case trackRectangleRequest(TrackRectangleRequest.Revision)
  case detectFaceCaptureQualityRequest(DetectFaceCaptureQualityRequest.Revision)
  case detectFaceLandmarksRequest(DetectFaceLandmarksRequest.Revision)
  case detectFaceRectanglesRequest(DetectFaceRectanglesRequest.Revision)
  case detectHumanRectanglesRequest(DetectHumanRectanglesRequest.Revision)
  case detectHumanBodyPoseRequest(DetectHumanBodyPoseRequest.Revision)
  case detectHumanHandPoseRequest(DetectHumanHandPoseRequest.Revision)
  case detectHumanBodyPose3DRequest(DetectHumanBodyPose3DRequest.Revision)
  case detectAnimalBodyPoseRequest(DetectAnimalBodyPoseRequest.Revision)
  case recognizeAnimalsRequest(RecognizeAnimalsRequest.Revision)
  case detectTextRectanglesRequest(DetectTextRectanglesRequest.Revision)
  case recognizeTextRequest(RecognizeTextRequest.Revision)
  case trackTranslationalImageRegistrationRequest(TrackTranslationalImageRegistrationRequest.Revision)
  case trackHomographicImageRegistrationRequest(TrackHomographicImageRegistrationRequest.Revision)
  case generateForegroundInstanceMaskRequest(GenerateForegroundInstanceMaskRequest.Revision)
  case generateImageFeaturePrintRequest(GenerateImageFeaturePrintRequest.Revision)
  case detectTrajectoriesRequest(DetectTrajectoriesRequest.Revision)
  case detectContoursRequest(DetectContoursRequest.Revision)
  case detectHorizonRequest(DetectHorizonRequest.Revision)
  case trackOpticalFlowRequest(TrackOpticalFlowRequest.Revision)
  case detectRectanglesRequest(DetectRectanglesRequest.Revision)
  case detectBarcodesRequest(DetectBarcodesRequest.Revision)
  case coreMLRequest(CoreMLRequest.Revision)
}
public enum BarcodeSymbology: CaseIterable, Codable, Hashable, Sendable {
  case aztec
  case codabar
  case code128
  case code39
  case code39Checksum
  case code39FullASCII
  case code39FullASCIIChecksum
  case code93
  case code93i
  case dataMatrix
  case ean13
  case ean8
  case gs1DataBar
  case gs1DataBarExpanded
  case gs1DataBarLimited
  case i2of5
  case i2of5Checksum
  case itf14
  case microPDF417
  case microQR
  case msiPlessey
  case pdf417
  case qr
  case upce
}
extension BarcodeObservation { public enum CompositeType: CaseIterable, Codable, Hashable, Sendable {
  case gs1TypeA
  case gs1TypeB
  case gs1TypeC
  case linked
} }
extension DetectBarcodesRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision4
} }
extension DetectDocumentSegmentationRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension DetectTextRectanglesRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension DocumentObservation.Container.List { public enum Marker: CaseIterable, Codable, Hashable, Sendable {
  case bullet
  case compositeDecimal
  case decimal
  case decorativeDecimal
  case hyphen
  case lowercaseLatin
  case uppercaseLatin
} }
extension DocumentObservation.Container.Text { public enum Alignment: CaseIterable, Codable, Hashable, Sendable {
  case center
  case leading
  case trailing
} }
extension RecognizeDocumentsRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension RecognizedTextObservation { public enum Direction: CaseIterable, Codable, Hashable, Sendable {
  case leftToRight
  case rightToLeft
  case topToBottom
} }
extension RecognizeTextRequest { public enum RecognitionLevel: CaseIterable, Codable, Hashable, Sendable {
  case accurate
  case fast
} }
extension RecognizeTextRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision3
} }
extension FaceObservation.Landmarks2D.Region { public enum PointsClassification: CaseIterable, Codable, Hashable, Sendable {
  case closedPath
  case disconnected
  case openPath
} }
extension DetectFaceCaptureQualityRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision3
} }
extension DetectFaceLandmarksRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision3
  case revision4
} }
extension DetectFaceRectanglesRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision3
  case revision4
} }
extension GenerateForegroundInstanceMaskRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension GeneratePersonInstanceMaskRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension GeneratePersonSegmentationRequest { public enum QualityLevel: CaseIterable, Codable, Hashable, Sendable {
  case accurate
  case balanced
  case fast
} }
extension GeneratePersonSegmentationRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension GenerateIterativeSegmentationRequest { public enum QualityLevel: CaseIterable, Codable, Hashable, Sendable {
  case accurate
  case balanced
  case fast
} }
extension GenerateIterativeSegmentationRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension AnimalBodyPoseObservation { public enum JointName: String, CaseIterable, Codable, Hashable, Sendable {
  case leftBackElbow
  case leftBackKnee
  case leftBackPaw
  case leftEarBottom
  case leftEarMiddle
  case leftEarTop
  case leftEye
  case leftFrontElbow
  case leftFrontKnee
  case leftFrontPaw
  case neck
  case nose
  case rightBackElbow
  case rightBackKnee
  case rightBackPaw
  case rightEarBottom
  case rightEarMiddle
  case rightEarTop
  case rightEye
  case rightFrontElbow
  case rightFrontKnee
  case rightFrontPaw
  case tailBottom
  case tailMiddle
  case tailTop
} }
extension AnimalBodyPoseObservation { public enum JointsGroupName: String, CaseIterable, Codable, Hashable, Sendable {
  case forelegs
  case head
  case hindlegs
  case tail
  case trunk
} }
extension DetectAnimalBodyPoseRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension HumanBodyPose3DObservation { public enum EstimationTechnique: CaseIterable, Codable, Hashable, Sendable {
  case measured
  case reference
} }
extension HumanBodyPose3DObservation { public enum JointsGroupName: String, CaseIterable, Codable, Hashable, Sendable {
  case head
  case leftArm
  case leftLeg
  case rightArm
  case rightLeg
  case torso
} }
extension HumanBodyPose3DObservation { public enum JointName: String, CaseIterable, Codable, Hashable, Sendable {
  case centerHead
  case centerShoulder
  case leftAnkle
  case leftElbow
  case leftHip
  case leftKnee
  case leftShoulder
  case leftWrist
  case rightAnkle
  case rightElbow
  case rightHip
  case rightKnee
  case rightShoulder
  case rightWrist
  case root
  case spine
  case topHead
} }
extension DetectHumanBodyPose3DRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension HumanHandPoseObservation { public enum Chirality: CaseIterable, Codable, Hashable, Sendable {
  case left
  case right
} }
extension HumanHandPoseObservation { public enum JointsGroupName: String, CaseIterable, Codable, Hashable, Sendable {
  case indexFinger
  case littleFinger
  case middleFinger
  case ringFinger
  case thumb
} }
extension HumanHandPoseObservation { public enum JointName: String, CaseIterable, Codable, Hashable, Sendable {
  case thumbCMC
  case thumbIP
  case thumbMP
  case thumbTip
  case indexDIP
  case indexMCP
  case indexPIP
  case indexTip
  case middleDIP
  case middleMCP
  case middlePIP
  case middleTip
  case ringDIP
  case ringMCP
  case ringPIP
  case ringTip
  case littleDIP
  case littleMCP
  case littlePIP
  case littleTip
  case wrist
} }
extension HumanBodyPoseObservation { public enum JointsGroupName: String, CaseIterable, Codable, Hashable, Sendable {
  case face
  case leftArm
  case leftLeg
  case rightArm
  case rightLeg
  case torso
} }
extension HumanBodyPoseObservation { public enum JointName: String, CaseIterable, Codable, Hashable, Sendable {
  case leftAnkle
  case leftEar
  case leftElbow
  case leftEye
  case leftHip
  case leftKnee
  case leftShoulder
  case leftWrist
  case neck
  case nose
  case rightAnkle
  case rightEar
  case rightElbow
  case rightEye
  case rightHip
  case rightKnee
  case rightShoulder
  case rightWrist
  case root
} }
extension DetectHumanBodyPoseRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
} }
extension DetectHumanHandPoseRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
public enum Chirality: CaseIterable, Codable, Hashable, Sendable {
  case left
  case right
}
public enum ImageCropAndScaleAction: CaseIterable, Codable, Hashable, Sendable {
  case centerCrop
  case scaleToFit
  case scaleToFill
  case scaleToFitPlus90CCWRotation
  case scaleToFillPlus90CCWRotation
}
extension ClassifyImageRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
} }
extension DetectHumanRectanglesRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
  case revision3
} }
extension RecognizeAnimalsRequest { public enum Animal: String, CaseIterable, Codable, Hashable, Sendable {
  case cat
  case dog
} }
extension RecognizeAnimalsRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
  case revision3
} }
extension RecognizeAnimalsRequest { public enum Identifier: String, CaseIterable, Codable, Hashable, Sendable {
  case cat
  case catHead
  case dog
  case dogHead
} }
extension DetectContoursRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension DetectHorizonRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension DetectRectanglesRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension CalculateImageAestheticsScoresRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension DetectLensSmudgeRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension GenerateAttentionBasedSaliencyImageRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
} }
extension GenerateObjectnessBasedSaliencyImageRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
} }
extension DetectTrajectoriesRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension TrackObjectRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
} }
extension TrackOpticalFlowRequest { public enum ComputationAccuracy: CaseIterable, Codable, Hashable, Sendable {
  case high
  case low
  case medium
  case veryHigh
} }
extension TrackOpticalFlowRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension TrackRectangleRequest { public enum TrackingLevel: CaseIterable, Codable, Hashable, Sendable {
  case accurate
  case fast
} }
extension TrackRectangleRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
public enum ElementType: CaseIterable, Codable, Hashable, Sendable {
  case double
  case float
}
extension GenerateImageFeaturePrintRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision2
} }
extension TrackHomographicImageRegistrationRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
public enum ComputeStage: CaseIterable, Codable, Hashable, Sendable {
  case main
  case postProcessing
}
extension TrackTranslationalImageRegistrationRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
extension CoreMLRequest { public enum Revision: CaseIterable, Codable, Hashable, Sendable {
  case revision1
} }
public enum VisionResult: Sendable {
  case classifyImage(ClassifyImageRequest, [ClassificationObservation])
  case generatePersonInstanceMask(GeneratePersonInstanceMaskRequest, InstanceMaskObservation?)
  case generatePersonSegmentation(GeneratePersonSegmentationRequest, PixelBufferObservation)
  case detectDocumentSegmentation(DetectDocumentSegmentationRequest, DetectedDocumentObservation?)
  case generateIterativeSegmentation(GenerateIterativeSegmentationRequest, PixelBufferObservation?)
  case recognizeDocuments(RecognizeDocumentsRequest, [DocumentObservation])
  case calculateImageAestheticsScores(CalculateImageAestheticsScoresRequest, ImageAestheticsScoresObservation)
  case detectLensSmudge(DetectLensSmudgeRequest, SmudgeObservation)
  case generateObjectnessBasedSaliencyImage(GenerateObjectnessBasedSaliencyImageRequest, SaliencyImageObservation)
  case generateAttentionBasedSaliencyImage(GenerateAttentionBasedSaliencyImageRequest, SaliencyImageObservation)
  case trackRectangle(TrackRectangleRequest, RectangleObservation?)
  case trackObject(TrackObjectRequest, DetectedObjectObservation?)
  case detectFaceCaptureQuality(DetectFaceCaptureQualityRequest, [FaceObservation])
  case detectFaceLandmarks(DetectFaceLandmarksRequest, [FaceObservation])
  case detectFaceRectangles(DetectFaceRectanglesRequest, [FaceObservation])
  case detectHumanRectangles(DetectHumanRectanglesRequest, [HumanObservation])
  case detectHumanBodyPose(DetectHumanBodyPoseRequest, [HumanBodyPoseObservation])
  case detectHumanHandPose(DetectHumanHandPoseRequest, [HumanHandPoseObservation])
  case detectHumanBodyPose3D(DetectHumanBodyPose3DRequest, [HumanBodyPose3DObservation])
  case recognizeAnimals(RecognizeAnimalsRequest, [RecognizedObjectObservation])
  case detectAnimalBodyPose(DetectAnimalBodyPoseRequest, [AnimalBodyPoseObservation])
  case detectTextRectangles(DetectTextRectanglesRequest, [TextObservation])
  case recognizeText(RecognizeTextRequest, [RecognizedTextObservation])
  case trackTranslationalImageRegistration(TrackTranslationalImageRegistrationRequest, ImageTranslationAlignmentObservation)
  case trackHomographicImageRegistration(TrackHomographicImageRegistrationRequest, ImageHomographicAlignmentObservation)
  case generateForegroundInstanceMask(GenerateForegroundInstanceMaskRequest, InstanceMaskObservation?)
  case generateImageFeaturePrint(GenerateImageFeaturePrintRequest, FeaturePrintObservation)
  case detectTrajectories(DetectTrajectoriesRequest, [TrajectoryObservation])
  case detectContours(DetectContoursRequest, ContoursObservation)
  case detectHorizon(DetectHorizonRequest, HorizonObservation?)
  case trackOpticalFlow(TrackOpticalFlowRequest, OpticalFlowObservation?)
  case detectRectangles(DetectRectanglesRequest, [RectangleObservation])
  case detectBarcodes(DetectBarcodesRequest, [BarcodeObservation])
  case coreML(CoreMLRequest, [any VisionObservation])
  case error(any VisionRequest, any Error)
}
public enum CoordinateOrigin: CaseIterable, Codable, Hashable, Sendable {
  case upperLeft
  case lowerLeft
}
public enum VisionError: Swift.Error, Sendable, LocalizedError {
  case internalError(String)
  case ioError(String)
  case operationFailed(String)
  case outOfBoundsError(String)
  case outOfMemory(String)
  case pixelBufferCreationFailed(CVReturn)
  case requestCancelled(String)
  case timeStampNotFound(String)
  case timeout(String)
  case invalidArgument(String)
  case invalidFormat(String)
  case invalidImage(String)
  case invalidModel(String)
  case invalidOperation(String)
  case dataUnavailable(String)
  case unsupportedComputeDevice(String)
  case unsupportedComputeStage(String)
  case unsupportedRequest(String)
  case unsupportedRevision(String)
}
public enum VNElementType: UInt, Sendable {
  case unknown
  case float
  case double
}
extension VNGeneratePersonSegmentationRequest { public enum QualityLevel: UInt, Sendable {
  case accurate
  case balanced
  case fast
} }
public enum VNRequestTrackingLevel: UInt, Sendable {
  case accurate
  case fast
}
public enum VNPointsClassification: Int, Sendable {
  case closedPath
  case disconnected
  case openPath
}
public enum VNRequestFaceLandmarksConstellation: UInt, Sendable {
  case constellationNotDefined
  case constellation65Points
  case constellation76Points
}
extension VNHumanBodyPoseObservation { public struct JointName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointKey
  public init(rawValue: VNRecognizedPointKey) { self.rawValue = rawValue }
  public static let leftEar = JointName(rawValue: .init(rawValue: "leftEar"))
  public static let leftEye = JointName(rawValue: .init(rawValue: "leftEye"))
  public static let rightEar = JointName(rawValue: .init(rawValue: "rightEar"))
  public static let rightEye = JointName(rawValue: .init(rawValue: "rightEye"))
  public static let neck = JointName(rawValue: .init(rawValue: "neck"))
  public static let nose = JointName(rawValue: .init(rawValue: "nose"))
  public static let leftShoulder = JointName(rawValue: .init(rawValue: "leftShoulder"))
  public static let leftElbow = JointName(rawValue: .init(rawValue: "leftElbow"))
  public static let leftWrist = JointName(rawValue: .init(rawValue: "leftWrist"))
  public static let rightShoulder = JointName(rawValue: .init(rawValue: "rightShoulder"))
  public static let rightElbow = JointName(rawValue: .init(rawValue: "rightElbow"))
  public static let rightWrist = JointName(rawValue: .init(rawValue: "rightWrist"))
  public static let root = JointName(rawValue: .init(rawValue: "root"))
  public static let leftHip = JointName(rawValue: .init(rawValue: "leftHip"))
  public static let leftKnee = JointName(rawValue: .init(rawValue: "leftKnee"))
  public static let leftAnkle = JointName(rawValue: .init(rawValue: "leftAnkle"))
  public static let rightHip = JointName(rawValue: .init(rawValue: "rightHip"))
  public static let rightKnee = JointName(rawValue: .init(rawValue: "rightKnee"))
  public static let rightAnkle = JointName(rawValue: .init(rawValue: "rightAnkle"))
} }
extension VNHumanBodyPoseObservation { public struct JointsGroupName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointGroupKey
  public init(rawValue: VNRecognizedPointGroupKey) { self.rawValue = rawValue }
  public static let face = JointsGroupName(rawValue: .init(rawValue: "face"))
  public static let torso = JointsGroupName(rawValue: .init(rawValue: "torso"))
  public static let leftArm = JointsGroupName(rawValue: .init(rawValue: "leftArm"))
  public static let rightArm = JointsGroupName(rawValue: .init(rawValue: "rightArm"))
  public static let leftLeg = JointsGroupName(rawValue: .init(rawValue: "leftLeg"))
  public static let rightLeg = JointsGroupName(rawValue: .init(rawValue: "rightLeg"))
  public static let all = JointsGroupName(rawValue: .init(rawValue: "all"))
} }
extension VNHumanHandPoseObservation { public struct JointName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointKey
  public init(rawValue: VNRecognizedPointKey) { self.rawValue = rawValue }
  public static let thumbTip = JointName(rawValue: .init(rawValue: "thumbTip"))
  public static let thumbIP = JointName(rawValue: .init(rawValue: "thumbIP"))
  public static let thumbMP = JointName(rawValue: .init(rawValue: "thumbMP"))
  public static let thumbCMC = JointName(rawValue: .init(rawValue: "thumbCMC"))
  public static let indexTip = JointName(rawValue: .init(rawValue: "indexTip"))
  public static let indexDIP = JointName(rawValue: .init(rawValue: "indexDIP"))
  public static let indexPIP = JointName(rawValue: .init(rawValue: "indexPIP"))
  public static let indexMCP = JointName(rawValue: .init(rawValue: "indexMCP"))
  public static let middleTip = JointName(rawValue: .init(rawValue: "middleTip"))
  public static let middleDIP = JointName(rawValue: .init(rawValue: "middleDIP"))
  public static let middlePIP = JointName(rawValue: .init(rawValue: "middlePIP"))
  public static let middleMCP = JointName(rawValue: .init(rawValue: "middleMCP"))
  public static let ringTip = JointName(rawValue: .init(rawValue: "ringTip"))
  public static let ringDIP = JointName(rawValue: .init(rawValue: "ringDIP"))
  public static let ringPIP = JointName(rawValue: .init(rawValue: "ringPIP"))
  public static let ringMCP = JointName(rawValue: .init(rawValue: "ringMCP"))
  public static let littleTip = JointName(rawValue: .init(rawValue: "littleTip"))
  public static let littleDIP = JointName(rawValue: .init(rawValue: "littleDIP"))
  public static let littlePIP = JointName(rawValue: .init(rawValue: "littlePIP"))
  public static let littleMCP = JointName(rawValue: .init(rawValue: "littleMCP"))
  public static let wrist = JointName(rawValue: .init(rawValue: "wrist"))
} }
extension VNHumanHandPoseObservation { public struct JointsGroupName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointGroupKey
  public init(rawValue: VNRecognizedPointGroupKey) { self.rawValue = rawValue }
  public static let thumb = JointsGroupName(rawValue: .init(rawValue: "thumb"))
  public static let indexFinger = JointsGroupName(rawValue: .init(rawValue: "indexFinger"))
  public static let littleFinger = JointsGroupName(rawValue: .init(rawValue: "littleFinger"))
  public static let middleFinger = JointsGroupName(rawValue: .init(rawValue: "middleFinger"))
  public static let ringFinger = JointsGroupName(rawValue: .init(rawValue: "ringFinger"))
  public static let all = JointsGroupName(rawValue: .init(rawValue: "all"))
} }
public enum VNChirality: Int, Sendable {
  case left
  case right
  case unknown
}
public struct VNRecognizedPointKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let bodyLandmarkKeyLeftEye = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftEye")
  public static let bodyLandmarkKeyRightEye = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightEye")
  public static let bodyLandmarkKeyLeftEar = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftEar")
  public static let bodyLandmarkKeyRightEar = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightEar")
  public static let bodyLandmarkKeyNose = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyNose")
  public static let bodyLandmarkKeyNeck = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyNeck")
  public static let bodyLandmarkKeyLeftShoulder = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftShoulder")
  public static let bodyLandmarkKeyRightShoulder = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightShoulder")
  public static let bodyLandmarkKeyLeftHip = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftHip")
  public static let bodyLandmarkKeyRightHip = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightHip")
  public static let bodyLandmarkKeyRoot = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRoot")
  public static let bodyLandmarkKeyRightWrist = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightWrist")
  public static let bodyLandmarkKeyRightElbow = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightElbow")
  public static let bodyLandmarkKeyLeftWrist = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftWrist")
  public static let bodyLandmarkKeyLeftElbow = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftElbow")
  public static let bodyLandmarkKeyRightKnee = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightKnee")
  public static let bodyLandmarkKeyRightAnkle = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyRightAnkle")
  public static let bodyLandmarkKeyLeftKnee = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftKnee")
  public static let bodyLandmarkKeyLeftAnkle = VNRecognizedPointKey(rawValue: "bodyLandmarkKeyLeftAnkle")
}
public struct VNRecognizedPointGroupKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let bodyLandmarkRegionKeyFace = VNRecognizedPointGroupKey(rawValue: "bodyLandmarkRegionKeyFace")
  public static let bodyLandmarkRegionKeyTorso = VNRecognizedPointGroupKey(rawValue: "bodyLandmarkRegionKeyTorso")
  public static let bodyLandmarkRegionKeyRightArm = VNRecognizedPointGroupKey(rawValue: "bodyLandmarkRegionKeyRightArm")
  public static let bodyLandmarkRegionKeyLeftArm = VNRecognizedPointGroupKey(rawValue: "bodyLandmarkRegionKeyLeftArm")
  public static let bodyLandmarkRegionKeyRightLeg = VNRecognizedPointGroupKey(rawValue: "bodyLandmarkRegionKeyRightLeg")
  public static let bodyLandmarkRegionKeyLeftLeg = VNRecognizedPointGroupKey(rawValue: "bodyLandmarkRegionKeyLeftLeg")
  public static let all = VNRecognizedPointGroupKey(rawValue: "all")
  public static let point3DGroupKeyAll = VNRecognizedPointGroupKey(rawValue: "point3DGroupKeyAll")
}
extension VNHumanBodyPose3DObservation { public struct JointName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointKey
  public init(rawValue: VNRecognizedPointKey) { self.rawValue = rawValue }
  public static let topHead = JointName(rawValue: .init(rawValue: "topHead"))
  public static let centerHead = JointName(rawValue: .init(rawValue: "centerHead"))
  public static let centerShoulder = JointName(rawValue: .init(rawValue: "centerShoulder"))
  public static let leftShoulder = JointName(rawValue: .init(rawValue: "leftShoulder"))
  public static let rightShoulder = JointName(rawValue: .init(rawValue: "rightShoulder"))
  public static let leftElbow = JointName(rawValue: .init(rawValue: "leftElbow"))
  public static let rightElbow = JointName(rawValue: .init(rawValue: "rightElbow"))
  public static let leftWrist = JointName(rawValue: .init(rawValue: "leftWrist"))
  public static let rightWrist = JointName(rawValue: .init(rawValue: "rightWrist"))
  public static let leftHip = JointName(rawValue: .init(rawValue: "leftHip"))
  public static let rightHip = JointName(rawValue: .init(rawValue: "rightHip"))
  public static let leftKnee = JointName(rawValue: .init(rawValue: "leftKnee"))
  public static let rightKnee = JointName(rawValue: .init(rawValue: "rightKnee"))
  public static let leftAnkle = JointName(rawValue: .init(rawValue: "leftAnkle"))
  public static let rightAnkle = JointName(rawValue: .init(rawValue: "rightAnkle"))
  public static let root = JointName(rawValue: .init(rawValue: "root"))
  public static let spine = JointName(rawValue: .init(rawValue: "spine"))
} }
extension VNHumanBodyPose3DObservation { public struct JointsGroupName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointGroupKey
  public init(rawValue: VNRecognizedPointGroupKey) { self.rawValue = rawValue }
  public static let all = JointsGroupName(rawValue: .init(rawValue: "all"))
  public static let head = JointsGroupName(rawValue: .init(rawValue: "head"))
  public static let leftArm = JointsGroupName(rawValue: .init(rawValue: "leftArm"))
  public static let leftLeg = JointsGroupName(rawValue: .init(rawValue: "leftLeg"))
  public static let rightArm = JointsGroupName(rawValue: .init(rawValue: "rightArm"))
  public static let rightLeg = JointsGroupName(rawValue: .init(rawValue: "rightLeg"))
  public static let torso = JointsGroupName(rawValue: .init(rawValue: "torso"))
} }
extension VNHumanBodyPose3DObservation { public enum HeightEstimation: Int, Sendable {
  case measured
  case reference
} }
public struct VNAnimalIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let cat = VNAnimalIdentifier(rawValue: "cat")
  public static let dog = VNAnimalIdentifier(rawValue: "dog")
}
extension VNAnimalBodyPoseObservation { public struct JointName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointKey
  public init(rawValue: VNRecognizedPointKey) { self.rawValue = rawValue }
  public static let leftEarTop = JointName(rawValue: .init(rawValue: "leftEarTop"))
  public static let leftEarMiddle = JointName(rawValue: .init(rawValue: "leftEarMiddle"))
  public static let leftEarBottom = JointName(rawValue: .init(rawValue: "leftEarBottom"))
  public static let leftEye = JointName(rawValue: .init(rawValue: "leftEye"))
  public static let neck = JointName(rawValue: .init(rawValue: "neck"))
  public static let nose = JointName(rawValue: .init(rawValue: "nose"))
  public static let rightEye = JointName(rawValue: .init(rawValue: "rightEye"))
  public static let rightEarTop = JointName(rawValue: .init(rawValue: "rightEarTop"))
  public static let rightEarMiddle = JointName(rawValue: .init(rawValue: "rightEarMiddle"))
  public static let rightEarBottom = JointName(rawValue: .init(rawValue: "rightEarBottom"))
  public static let leftBackElbow = JointName(rawValue: .init(rawValue: "leftBackElbow"))
  public static let leftFrontElbow = JointName(rawValue: .init(rawValue: "leftFrontElbow"))
  public static let rightFrontElbow = JointName(rawValue: .init(rawValue: "rightFrontElbow"))
  public static let rightBackElbow = JointName(rawValue: .init(rawValue: "rightBackElbow"))
  public static let leftBackKnee = JointName(rawValue: .init(rawValue: "leftBackKnee"))
  public static let leftFrontKnee = JointName(rawValue: .init(rawValue: "leftFrontKnee"))
  public static let rightBackKnee = JointName(rawValue: .init(rawValue: "rightBackKnee"))
  public static let rightFrontKnee = JointName(rawValue: .init(rawValue: "rightFrontKnee"))
  public static let leftBackPaw = JointName(rawValue: .init(rawValue: "leftBackPaw"))
  public static let leftFrontPaw = JointName(rawValue: .init(rawValue: "leftFrontPaw"))
  public static let rightBackPaw = JointName(rawValue: .init(rawValue: "rightBackPaw"))
  public static let rightFrontPaw = JointName(rawValue: .init(rawValue: "rightFrontPaw"))
  public static let tailTop = JointName(rawValue: .init(rawValue: "tailTop"))
  public static let tailMiddle = JointName(rawValue: .init(rawValue: "tailMiddle"))
  public static let tailBottom = JointName(rawValue: .init(rawValue: "tailBottom"))
} }
extension VNAnimalBodyPoseObservation { public struct JointsGroupName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: VNRecognizedPointGroupKey
  public init(rawValue: VNRecognizedPointGroupKey) { self.rawValue = rawValue }
  public static let all = JointsGroupName(rawValue: .init(rawValue: "all"))
  public static let forelegs = JointsGroupName(rawValue: .init(rawValue: "forelegs"))
  public static let head = JointsGroupName(rawValue: .init(rawValue: "head"))
  public static let hindlegs = JointsGroupName(rawValue: .init(rawValue: "hindlegs"))
  public static let tail = JointsGroupName(rawValue: .init(rawValue: "tail"))
  public static let trunk = JointsGroupName(rawValue: .init(rawValue: "trunk"))
} }
extension VNGenerateOpticalFlowRequest { public enum ComputationAccuracy: UInt, Sendable {
  case low
  case medium
  case high
  case veryHigh
} }
extension VNTrackOpticalFlowRequest { public enum ComputationAccuracy: UInt, Sendable {
  case low
  case medium
  case high
  case veryHigh
} }
public enum VNBarcodeCompositeType: Int, Sendable {
  case gs1TypeA
  case gs1TypeB
  case gs1TypeC
  case linked
  case none
}
public struct VNComputeStage: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let main = VNComputeStage(rawValue: "main")
  public static let postProcessing = VNComputeStage(rawValue: "postProcessing")
}
public struct VNVideoProcessingOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let frameCadence = VNVideoProcessingOption(rawValue: "frameCadence")
  public static let timeInterval = VNVideoProcessingOption(rawValue: "timeInterval")
}
public let VNRequestRevisionUnspecified = 0
public let VNDetectRectanglesRequestRevision1 = 1
public let VNTrackRectangleRequestRevision1 = 1
public let VNTrackObjectRequestRevision1 = 1
public let VNDetectFaceRectanglesRequestRevision2 = 2
public let VNDetectFaceRectanglesRequestRevision1 = 1
public let VNDetectFaceLandmarksRequestRevision3 = 3
public let VNDetectFaceLandmarksRequestRevision2 = 2
public let VNDetectFaceLandmarksRequestRevision1 = 1
public let VNRecognizeTextRequestRevision1 = 1
public let VNDetectTextRectanglesRequestRevision1 = 1
public let VNDetectBarcodesRequestRevision1 = 1
public let VNDetectHorizonRequestRevision1 = 1
public let VNTranslationalImageRegistrationRequestRevision1 = 1
public let VNHomographicImageRegistrationRequestRevision1 = 1
public let VNCoreMLRequestRevision1 = 1
public let VNGenerateAttentionBasedSaliencyImageRequestRevision1 = 1
public let VNGenerateObjectnessBasedSaliencyImageRequestRevision1 = 1
public let VNClassifyImageRequestRevision1 = 1
public let VNGenerateImageFeaturePrintRequestRevision1 = 1
public let VNDetectFaceCaptureQualityRequestRevision1 = 1
public let VNDetectHumanRectanglesRequestRevision1 = 1
public let VNGeneratePersonSegmentationRequestRevision1 = 1
public let VNGeneratePersonInstanceMaskRequestRevision1 = 1
public let VNDetectDocumentSegmentationRequestRevision1 = 1
public let VNTrackObjectRequestRevision2 = 2
public let VNDetectFaceCaptureQualityRequestRevision2 = 2
public let VNDetectFaceRectanglesRequestRevision3 = 3
public let VNDetectHumanRectanglesRequestRevision2 = 2
public let VNDetectHumanBodyPoseRequestRevision1 = 1
public let VNDetectHumanHandPoseRequestRevision1 = 1
public let VNRecognizeAnimalsRequestRevision2 = 2
public let VNRecognizeAnimalsRequestRevision1 = 1
public let VNDetectTrajectoriesRequestRevision1 = 1
public let VNDetectContourRequestRevision1 = 1
public let VNGenerateOpticalFlowRequestRevision2 = 2
public let VNGenerateOpticalFlowRequestRevision1 = 1
public let VNDetectBarcodesRequestRevision3 = 3
public let VNDetectBarcodesRequestRevision2 = 2
public let VNRecognizeTextRequestRevision3 = 3
public let VNRecognizeTextRequestRevision2 = 2
public let VNGenerateForegroundInstanceMaskRequestRevision1 = 1
public let VNDetectAnimalBodyPoseRequestRevision1 = 1
public let VNDetectHumanBodyPose3DRequestRevision1 = 1
public let VNTrackHomographicImageRegistrationRequestRevision1 = 1
public let VNTrackTranslationalImageRegistrationRequestRevision1 = 1
public let VNTrackOpticalFlowRequestRevision1 = 1
public let VNClassifyImageRequestRevision2 = 2
public let VNGenerateObjectnessBasedSaliencyImageRequestRevision2 = 2
public let VNGenerateAttentionBasedSaliencyImageRequestRevision2 = 2
public let VNGenerateImageFeaturePrintRequestRevision2 = 2
public let VNDetectFaceCaptureQualityRequestRevision3 = 3
public let VNDetectBarcodesRequestRevision4 = 4
public let VNCalculateImageAestheticsScoresRequestRevision1 = 1
