// Names of CoreAudioTypes that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreAudioTypes: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreAudioTypes: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension AudioBuffer {
}
extension AudioBufferList {
}
extension AudioChannelDescription {
}
extension AudioChannelFlags {
}
extension AudioChannelLayout {
  public static func allocate(maximumDescriptions: Int) -> AudioChannelLayout.UnsafeMutablePointer { _idle(); return AudioChannelLayout.UnsafeMutablePointer() }
}
extension AudioChannelBitmap {
}
extension AudioChannelLayout { public struct UnsafeMutablePointer: @unchecked Sendable {
  public var count: Int = 0
  init() {}
} }
extension AudioChannelLayout { public struct UnsafePointer: @unchecked Sendable {
  public var count: Int = 0
  init() {}
} }
extension AudioClassDescription {
}
extension AudioTimeStamp {
}
extension AudioTimeStampFlags {
}
extension SMPTETime {
}
extension SMPTETimeFlags {
}
extension AudioValueRange {
}
extension AudioValueTranslation {
}
extension AudioStreamBasicDescription {
}
extension AudioStreamPacketDescription {
}
extension AudioFormatListItem {
}
extension AudioStreamPacketDependencyDescription {
}
// let kAudioChannelLabel_Ambisonic_W: AudioChannelLabel
// let kAudioChannelLabel_Ambisonic_X: AudioChannelLabel
// let kAudioChannelLabel_Ambisonic_Y: AudioChannelLabel
// let kAudioChannelLabel_Ambisonic_Z: AudioChannelLabel
// let kAudioChannelLabel_BeginReserved: AudioChannelLabel
// let kAudioChannelLabel_BinauralLeft: AudioChannelLabel
// let kAudioChannelLabel_BinauralRight: AudioChannelLabel
// let kAudioChannelLabel_Center: AudioChannelLabel
// let kAudioChannelLabel_CenterBottom: AudioChannelLabel
// let kAudioChannelLabel_CenterSurround: AudioChannelLabel
// let kAudioChannelLabel_CenterSurroundDirect: AudioChannelLabel
// let kAudioChannelLabel_CenterTopFront: AudioChannelLabel
// let kAudioChannelLabel_CenterTopMiddle: AudioChannelLabel
// let kAudioChannelLabel_CenterTopRear: AudioChannelLabel
// let kAudioChannelLabel_ClickTrack: AudioChannelLabel
// let kAudioChannelLabel_DialogCentricMix: AudioChannelLabel
// let kAudioChannelLabel_Discrete: AudioChannelLabel
// let kAudioChannelLabel_Discrete_0: AudioChannelLabel
// let kAudioChannelLabel_Discrete_1: AudioChannelLabel
// let kAudioChannelLabel_Discrete_10: AudioChannelLabel
// let kAudioChannelLabel_Discrete_11: AudioChannelLabel
// let kAudioChannelLabel_Discrete_12: AudioChannelLabel
// let kAudioChannelLabel_Discrete_13: AudioChannelLabel
// let kAudioChannelLabel_Discrete_14: AudioChannelLabel
// let kAudioChannelLabel_Discrete_15: AudioChannelLabel
// let kAudioChannelLabel_Discrete_2: AudioChannelLabel
// let kAudioChannelLabel_Discrete_3: AudioChannelLabel
// let kAudioChannelLabel_Discrete_4: AudioChannelLabel
// let kAudioChannelLabel_Discrete_5: AudioChannelLabel
// let kAudioChannelLabel_Discrete_6: AudioChannelLabel
// let kAudioChannelLabel_Discrete_65535: AudioChannelLabel
// let kAudioChannelLabel_Discrete_7: AudioChannelLabel
// let kAudioChannelLabel_Discrete_8: AudioChannelLabel
// let kAudioChannelLabel_Discrete_9: AudioChannelLabel
// let kAudioChannelLabel_EndReserved: AudioChannelLabel
// let kAudioChannelLabel_ForeignLanguage: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_0: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_1: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_10: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_11: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_12: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_13: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_14: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_15: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_2: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_3: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_4: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_5: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_6: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_65024: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_7: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_8: AudioChannelLabel
// let kAudioChannelLabel_HOA_ACN_9: AudioChannelLabel
// let kAudioChannelLabel_HOA_N3D: AudioChannelLabel
// let kAudioChannelLabel_HOA_SN3D: AudioChannelLabel
// let kAudioChannelLabel_Haptic: AudioChannelLabel
// let kAudioChannelLabel_HeadphonesLeft: AudioChannelLabel
// let kAudioChannelLabel_HeadphonesRight: AudioChannelLabel
// let kAudioChannelLabel_HearingImpaired: AudioChannelLabel
// let kAudioChannelLabel_LFE2: AudioChannelLabel
// let kAudioChannelLabel_LFE3: AudioChannelLabel
// let kAudioChannelLabel_LFEScreen: AudioChannelLabel
// let kAudioChannelLabel_Left: AudioChannelLabel
// let kAudioChannelLabel_LeftBackSurround: AudioChannelLabel
// let kAudioChannelLabel_LeftBottom: AudioChannelLabel
// let kAudioChannelLabel_LeftCenter: AudioChannelLabel
// let kAudioChannelLabel_LeftEdgeOfScreen: AudioChannelLabel
// let kAudioChannelLabel_LeftSideSurround: AudioChannelLabel
// let kAudioChannelLabel_LeftSurround: AudioChannelLabel
// let kAudioChannelLabel_LeftSurroundDirect: AudioChannelLabel
// let kAudioChannelLabel_LeftTopFront: AudioChannelLabel
// let kAudioChannelLabel_LeftTopMiddle: AudioChannelLabel
// let kAudioChannelLabel_LeftTopRear: AudioChannelLabel
// let kAudioChannelLabel_LeftTopSurround: AudioChannelLabel
// let kAudioChannelLabel_LeftTotal: AudioChannelLabel
// let kAudioChannelLabel_LeftWide: AudioChannelLabel
// let kAudioChannelLabel_MS_Mid: AudioChannelLabel
// let kAudioChannelLabel_MS_Side: AudioChannelLabel
// let kAudioChannelLabel_Mono: AudioChannelLabel
// let kAudioChannelLabel_Narration: AudioChannelLabel
// let kAudioChannelLabel_Object: AudioChannelLabel
// let kAudioChannelLabel_RearSurroundLeft: AudioChannelLabel
// let kAudioChannelLabel_RearSurroundRight: AudioChannelLabel
// let kAudioChannelLabel_Right: AudioChannelLabel
// let kAudioChannelLabel_RightBackSurround: AudioChannelLabel
// let kAudioChannelLabel_RightBottom: AudioChannelLabel
// let kAudioChannelLabel_RightCenter: AudioChannelLabel
// let kAudioChannelLabel_RightEdgeOfScreen: AudioChannelLabel
// let kAudioChannelLabel_RightSideSurround: AudioChannelLabel
// let kAudioChannelLabel_RightSurround: AudioChannelLabel
// let kAudioChannelLabel_RightSurroundDirect: AudioChannelLabel
// let kAudioChannelLabel_RightTopFront: AudioChannelLabel
// let kAudioChannelLabel_RightTopMiddle: AudioChannelLabel
// let kAudioChannelLabel_RightTopRear: AudioChannelLabel
// let kAudioChannelLabel_RightTopSurround: AudioChannelLabel
// let kAudioChannelLabel_RightTotal: AudioChannelLabel
// let kAudioChannelLabel_RightWide: AudioChannelLabel
// let kAudioChannelLabel_TopBackCenter: AudioChannelLabel
// let kAudioChannelLabel_TopBackLeft: AudioChannelLabel
// let kAudioChannelLabel_TopBackRight: AudioChannelLabel
// let kAudioChannelLabel_TopCenterSurround: AudioChannelLabel
// let kAudioChannelLabel_Unknown: AudioChannelLabel
// let kAudioChannelLabel_Unused: AudioChannelLabel
// let kAudioChannelLabel_UseCoordinates: AudioChannelLabel
// let kAudioChannelLabel_VerticalHeightCenter: AudioChannelLabel
// let kAudioChannelLabel_VerticalHeightLeft: AudioChannelLabel
// let kAudioChannelLabel_VerticalHeightRight: AudioChannelLabel
// let kAudioChannelLabel_XY_X: AudioChannelLabel
// let kAudioChannelLabel_XY_Y: AudioChannelLabel
// let kAudioChannelLayoutTag_UseChannelDescriptions: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_UseChannelBitmap: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Mono: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Stereo: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_StereoHeadphones: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MatrixStereo: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MidSide: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_XY: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Binaural: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Ambisonic_B_Format: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Quadraphonic: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Pentagonal: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Hexagonal: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Octagonal: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Cube: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Atmos_5_1_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Atmos_5_1_4: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Atmos_7_1_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Atmos_7_1_4: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Atmos_9_1_6: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_1_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_2_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_3_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_3_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_4_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_4_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_0_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_0_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_0_E: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_1_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_5_1_E: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_6_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_6_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_7_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_7_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_7_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_MPEG_7_1_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Emagic_Default_7_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_SMPTE_DTV: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_3: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_4: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_5: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_6: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_7: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_9: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_10: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_11: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_12: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_13: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_14: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_15: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_16: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_17: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_18: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_19: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_CICP_20: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_1_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_2_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_2_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_2_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_3_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_3_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_3_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_3_2_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_ITU_3_4_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_3: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_4: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_5: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_6: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_7: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_8: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_9: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_10: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_11: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_12: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_13: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_14: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_15: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_16: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_17: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_18: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_19: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DVD_20: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_4: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_5: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_6: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_8: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_5_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_6_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_7_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_7_0_Front: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_5_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_6_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_7_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AudioUnit_7_1_Front: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_TMH_10_2_std: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_TMH_10_2_full: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_3_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_Quadraphonic: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_4_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_5_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_5_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_6_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_6_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_7_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_7_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_7_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_7_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AAC_Octagonal: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AC3_1_0_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AC3_3_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AC3_3_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AC3_3_0_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AC3_2_1_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_AC3_3_1_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC_6_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC_7_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_6_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_6_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_6_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_E: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_F: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_G: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EAC3_7_1_H: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_3_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_4_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_6_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_6_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_6_0_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_6_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_6_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_6_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_6_1_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_7_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_7_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_8_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_8_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_8_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DTS_8_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_HOA_ACN_N3D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_HOA_ACN_SN3D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_DiscreteInOrder: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Unknown: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_BeginReserved: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_EndReserved: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_2_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_3_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_4_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_4_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_5_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_5_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_5_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_5_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_6_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_WAVE_7_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_4_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_4_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_4_0_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_0_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_0_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_5_1_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_6_0_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_6_0_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_6_0_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_6_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_6_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_6_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_6_1_D: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_7_1_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_7_1_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_7_1_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_7_1_SDDS_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_7_1_SDDS_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_7_1_SDDS_C: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Atmos_5_1_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Atmos_5_1_4: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Atmos_7_1_2: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Atmos_7_1_4_A: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Atmos_7_1_4_B: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Atmos_7_1_6: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Mono: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Quadraphonic: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Logic_Stereo: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Ogg_3_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Ogg_4_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Ogg_5_0: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Ogg_5_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Ogg_6_1: AudioChannelLayoutTag
// let kAudioChannelLayoutTag_Ogg_7_1: AudioChannelLayoutTag
// let kAppleLosslessFormatFlag_16BitSourceData: AudioFormatFlags
// let kAppleLosslessFormatFlag_20BitSourceData: AudioFormatFlags
// let kAppleLosslessFormatFlag_24BitSourceData: AudioFormatFlags
// let kAppleLosslessFormatFlag_32BitSourceData: AudioFormatFlags
// let kAudioFormatFlagIsAlignedHigh: AudioFormatFlags
// let kAudioFormatFlagIsBigEndian: AudioFormatFlags
// let kAudioFormatFlagIsFloat: AudioFormatFlags
// let kAudioFormatFlagIsNonInterleaved: AudioFormatFlags
// let kAudioFormatFlagIsNonMixable: AudioFormatFlags
// let kAudioFormatFlagIsPacked: AudioFormatFlags
// let kAudioFormatFlagIsSignedInteger: AudioFormatFlags
// let kAudioFormatFlagsAreAllClear: AudioFormatFlags
// let kAudioFormatFlagsNativeEndian: AudioFormatFlags
// let kAudioFormatFlagsNativeFloatPacked: AudioFormatFlags
// let kLinearPCMFormatFlagIsAlignedHigh: AudioFormatFlags
// let kLinearPCMFormatFlagIsBigEndian: AudioFormatFlags
// let kLinearPCMFormatFlagIsFloat: AudioFormatFlags
// let kLinearPCMFormatFlagIsNonInterleaved: AudioFormatFlags
// let kLinearPCMFormatFlagIsNonMixable: AudioFormatFlags
// let kLinearPCMFormatFlagIsPacked: AudioFormatFlags
// let kLinearPCMFormatFlagIsSignedInteger: AudioFormatFlags
// let kLinearPCMFormatFlagsAreAllClear: AudioFormatFlags
// let kLinearPCMFormatFlagsSampleFractionMask: AudioFormatFlags
// let kLinearPCMFormatFlagsSampleFractionShift: AudioFormatFlags
// let kAudioFormatFlagsAudioUnitCanonical: AudioFormatFlags
// let kAudioFormatFlagsCanonical: AudioFormatFlags
// let kAudioFormat60958AC3: AudioFormatID
// let kAudioFormatAC3: AudioFormatID
// let kAudioFormatAES3: AudioFormatID
// let kAudioFormatALaw: AudioFormatID
// let kAudioFormatAMR: AudioFormatID
// let kAudioFormatAMR_WB: AudioFormatID
// let kAudioFormatAppleIMA4: AudioFormatID
// let kAudioFormatAppleLossless: AudioFormatID
// let kAudioFormatAudible: AudioFormatID
// let kAudioFormatDVIIntelIMA: AudioFormatID
// let kAudioFormatEnhancedAC3: AudioFormatID
// let kAudioFormatFLAC: AudioFormatID
// let kAudioFormatLinearPCM: AudioFormatID
// let kAudioFormatMACE3: AudioFormatID
// let kAudioFormatMACE6: AudioFormatID
// let kAudioFormatMIDIStream: AudioFormatID
// let kAudioFormatMPEG4AAC: AudioFormatID
// let kAudioFormatMPEG4AAC_ELD: AudioFormatID
// let kAudioFormatMPEG4AAC_ELD_SBR: AudioFormatID
// let kAudioFormatMPEG4AAC_ELD_V2: AudioFormatID
// let kAudioFormatMPEG4AAC_HE: AudioFormatID
// let kAudioFormatMPEG4AAC_HE_V2: AudioFormatID
// let kAudioFormatMPEG4AAC_LD: AudioFormatID
// let kAudioFormatMPEG4AAC_Spatial: AudioFormatID
// let kAudioFormatMPEG4CELP: AudioFormatID
// let kAudioFormatMPEG4HVXC: AudioFormatID
// let kAudioFormatMPEG4TwinVQ: AudioFormatID
// let kAudioFormatMPEGD_USAC: AudioFormatID
// let kAudioFormatMPEGLayer1: AudioFormatID
// let kAudioFormatMPEGLayer2: AudioFormatID
// let kAudioFormatMPEGLayer3: AudioFormatID
// let kAudioFormatMicrosoftGSM: AudioFormatID
// let kAudioFormatOpus: AudioFormatID
// let kAudioFormatParameterValueStream: AudioFormatID
// let kAudioFormatQDesign: AudioFormatID
// let kAudioFormatQDesign2: AudioFormatID
// let kAudioFormatQUALCOMM: AudioFormatID
// let kAudioFormatTimeCode: AudioFormatID
// let kAudioFormatULaw: AudioFormatID
// let kAudioFormatiLBC: AudioFormatID
// let kAudioStreamAnyRate: Float64
public let COREAUDIOTYPES_VERSION: Int32 = 0
public let CA_PREFER_FIXED_POINT: Int32 = 0
// let kAudioFormatAPAC: AudioFormatID
