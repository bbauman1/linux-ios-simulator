#pragma once
// Decoding with the system's libavcodec, names of encoder settings, and pictures out of pixel buffers. Nothing encodes.
#include <CoreMedia/CoreMedia.h>
CF_EXPORT const CFStringRef kVTProfileLevel_HEVC_Main_AutoLevel, kVTProfileLevel_H264_High_AutoLevel, kVTProfileLevel_H264_Main_AutoLevel;
enum { kVTCouldNotFindVideoEncoderErr = -12908, kVTInvalidSessionErr = -12903, kVTParameterErr = -12902, kVTPixelTransferNotSupportedErr = -12905, kVTPropertyNotSupportedErr = -12900, kVTVideoEncoderMalfunctionErr = -12912, kVTVideoEncoderNotAvailableNowErr = -12915, kVTCouldNotFindVideoDecoderErr = -12906,
       kVTVideoDecoderBadDataErr = -12909, kVTVideoDecoderMalfunctionErr = -12911 };
typedef struct CF_BRIDGED_TYPE(id) OpaqueVTDecompressionSession *VTDecompressionSessionRef CF_SWIFT_NAME(VTDecompressionSession);
typedef NS_OPTIONS(uint32_t, VTDecodeFrameFlags) { kVTDecodeFrame_EnableAsynchronousDecompression = 1, kVTDecodeFrame_DoNotOutputFrame = 2, kVTDecodeFrame_1xRealTimePlayback = 4, kVTDecodeFrame_EnableTemporalProcessing = 8 };
typedef NS_OPTIONS(uint32_t, VTDecodeInfoFlags) { kVTDecodeInfo_Asynchronous = 1, kVTDecodeInfo_FrameDropped = 2, kVTDecodeInfo_ImageBufferModifiable = 4 };
typedef void (*VTDecompressionOutputCallback)(void *_Nullable refcon, void *_Nullable frameRefcon, OSStatus status, VTDecodeInfoFlags flags, CVImageBufferRef _Nullable image, CMTime time, CMTime duration);
typedef struct VTDecompressionOutputCallbackRecord { VTDecompressionOutputCallback _Nullable decompressionOutputCallback; void *_Nullable decompressionOutputRefCon; } VTDecompressionOutputCallbackRecord;
typedef void (^VTDecompressionOutputHandler)(OSStatus status, VTDecodeInfoFlags flags, CVImageBufferRef _Nullable image, CMTime time, CMTime duration);
CF_EXPORT const CFStringRef _Nonnull kVTDecompressionPropertyKey_RealTime, kVTDecompressionPropertyKey_ThreadCount, kVTVideoDecoderSpecification_EnableHardwareAcceleratedVideoDecoder,
    kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder;
/// H.264, HEVC, MPEG-4, AV1, VP9 and JPEG, into BGRA or 420v/420f. Pictures come out in the order they are shown.
CF_SWIFT_NAME(VTDecompressionSessionCreate(allocator:formatDescription:decoderSpecification:imageBufferAttributes:outputCallback:decompressionSessionOut:))
CF_EXPORT OSStatus VTDecompressionSessionCreate(CFAllocatorRef _Nullable a, CMVideoFormatDescriptionRef _Nonnull format, CFDictionaryRef _Nullable specification, CFDictionaryRef _Nullable attributes,
    const VTDecompressionOutputCallbackRecord *_Nullable callback, CF_RETURNS_RETAINED VTDecompressionSessionRef _Nullable *_Nonnull out);
CF_SWIFT_NAME(VTDecompressionSessionDecodeFrame(_:sampleBuffer:flags:frameRefcon:infoFlagsOut:))
CF_EXPORT OSStatus VTDecompressionSessionDecodeFrame(VTDecompressionSessionRef _Nonnull s, CMSampleBufferRef _Nonnull b, VTDecodeFrameFlags flags, void *_Nullable frame, VTDecodeInfoFlags *_Nullable info);
CF_SWIFT_NAME(VTDecompressionSessionDecodeFrame(_:sampleBuffer:flags:infoFlagsOut:outputHandler:))
CF_EXPORT OSStatus VTDecompressionSessionDecodeFrameWithOutputHandler(VTDecompressionSessionRef _Nonnull s, CMSampleBufferRef _Nonnull b, VTDecodeFrameFlags flags, VTDecodeInfoFlags *_Nullable info, VTDecompressionOutputHandler _Nonnull handler);
CF_EXPORT OSStatus VTDecompressionSessionFinishDelayedFrames(VTDecompressionSessionRef _Nonnull s) CF_SWIFT_NAME(VTDecompressionSessionFinishDelayedFrames(_:));
CF_EXPORT OSStatus VTDecompressionSessionWaitForAsynchronousFrames(VTDecompressionSessionRef _Nonnull s) CF_SWIFT_NAME(VTDecompressionSessionWaitForAsynchronousFrames(_:));
CF_SWIFT_NAME(VTDecompressionSessionCanAcceptFormatDescription(_:formatDescription:))
CF_EXPORT Boolean VTDecompressionSessionCanAcceptFormatDescription(VTDecompressionSessionRef _Nonnull s, CMFormatDescriptionRef _Nonnull f);
CF_EXPORT void VTDecompressionSessionInvalidate(VTDecompressionSessionRef _Nonnull s) CF_SWIFT_NAME(VTDecompressionSessionInvalidate(_:));
typedef struct CF_BRIDGED_TYPE(id) OpaqueVTCompressionSession *VTCompressionSessionRef CF_SWIFT_NAME(VTCompressionSession);
typedef CFTypeRef VTSessionRef;
typedef NS_OPTIONS(uint32_t, VTEncodeInfoFlags) { kVTEncodeInfo_Asynchronous = 1, kVTEncodeInfo_FrameDropped = 2 };
typedef void (*VTCompressionOutputCallback)(void *_Nullable refcon, void *_Nullable frameRefcon, OSStatus status, VTEncodeInfoFlags flags, CMSampleBufferRef _Nullable sample);
typedef void (^VTCompressionOutputHandler)(OSStatus status, VTEncodeInfoFlags flags, CMSampleBufferRef _Nullable sample);
CF_EXPORT const CFStringRef _Nonnull kVTCompressionPropertyKey_RealTime, kVTCompressionPropertyKey_ExpectedFrameRate, kVTCompressionPropertyKey_MaxKeyFrameInterval, kVTCompressionPropertyKey_AverageBitRate, kVTCompressionPropertyKey_ProfileLevel,
    kVTCompressionPropertyKey_H264EntropyMode, kVTCompressionPropertyKey_AllowFrameReordering, kVTCompressionPropertyKey_DataRateLimits, kVTCompressionPropertyKey_MaxFrameDelayCount, kVTCompressionPropertyKey_MaxH264SliceBytes,
    kVTCompressionPropertyKey_MaxKeyFrameIntervalDuration, kVTCompressionPropertyKey_MinAllowedFrameQP, kVTCompressionPropertyKey_MaxAllowedFrameQP, kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder, kVTEncodeFrameOptionKey_ForceKeyFrame,
    kVTVideoEncoderSpecification_EnableHardwareAcceleratedVideoEncoder, kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder;
#define SIM_LEVELS(profile) kVTProfileLevel_H264_##profile##_3_0, kVTProfileLevel_H264_##profile##_3_1, kVTProfileLevel_H264_##profile##_3_2, kVTProfileLevel_H264_##profile##_4_0, kVTProfileLevel_H264_##profile##_4_1, \
    kVTProfileLevel_H264_##profile##_4_2, kVTProfileLevel_H264_##profile##_5_0, kVTProfileLevel_H264_##profile##_5_1, kVTProfileLevel_H264_##profile##_5_2
CF_EXPORT const CFStringRef _Nonnull kVTProfileLevel_H264_Baseline_1_3, kVTProfileLevel_H264_Baseline_AutoLevel, kVTProfileLevel_H264_ConstrainedBaseline_AutoLevel, kVTProfileLevel_H264_ConstrainedHigh_AutoLevel, SIM_LEVELS(Baseline), SIM_LEVELS(Main), SIM_LEVELS(High);
#undef SIM_LEVELS
/// Always answers that there is no encoder, so there never is a session.
CF_SWIFT_NAME(VTCompressionSessionCreate(allocator:width:height:codecType:encoderSpecification:imageBufferAttributes:compressedDataAllocator:outputCallback:refcon:compressionSessionOut:))
CF_EXPORT OSStatus VTCompressionSessionCreate(CFAllocatorRef _Nullable a, int32_t width, int32_t height, CMVideoCodecType codec, CFDictionaryRef _Nullable specification, CFDictionaryRef _Nullable attributes, CFAllocatorRef _Nullable dataAllocator,
    VTCompressionOutputCallback _Nullable callback, void *_Nullable refcon, CF_RETURNS_RETAINED VTCompressionSessionRef _Nullable *_Nonnull out);
CF_EXPORT void VTCompressionSessionInvalidate(VTCompressionSessionRef _Nonnull s) CF_SWIFT_NAME(VTCompressionSessionInvalidate(_:));
CF_EXPORT OSStatus VTCompressionSessionPrepareToEncodeFrames(VTCompressionSessionRef _Nonnull s) CF_SWIFT_NAME(VTCompressionSessionPrepareToEncodeFrames(_:));
CF_EXPORT CF_RETURNS_NOT_RETAINED CVPixelBufferPoolRef _Nullable VTCompressionSessionGetPixelBufferPool(VTCompressionSessionRef _Nonnull s) CF_SWIFT_NAME(VTCompressionSessionGetPixelBufferPool(_:));
CF_EXPORT OSStatus VTSessionSetProperty(CFTypeRef _Nonnull s, CFStringRef _Nonnull key, CFTypeRef _Nullable value) CF_SWIFT_NAME(VTSessionSetProperty(_:key:value:));
CF_SWIFT_NAME(VTCompressionSessionEncodeFrame(_:imageBuffer:presentationTimeStamp:duration:frameProperties:infoFlagsOut:outputHandler:))
CF_EXPORT OSStatus VTCompressionSessionEncodeFrameWithOutputHandler(VTCompressionSessionRef _Nonnull s, CVImageBufferRef _Nonnull b, CMTime time, CMTime duration, CFDictionaryRef _Nullable properties, VTEncodeInfoFlags *_Nullable flags,
    VTCompressionOutputHandler _Nonnull handler);
CF_SWIFT_NAME(VTCompressionSessionEncodeFrame(_:imageBuffer:presentationTimeStamp:duration:frameProperties:sourceFrameRefcon:infoFlagsOut:))
CF_EXPORT OSStatus VTCompressionSessionEncodeFrame(VTCompressionSessionRef _Nonnull s, CVImageBufferRef _Nonnull b, CMTime time, CMTime duration, CFDictionaryRef _Nullable properties, void *_Nullable frame, VTEncodeInfoFlags *_Nullable flags);
CF_EXPORT OSStatus VTSessionCopyProperty(CFTypeRef _Nonnull s, CFStringRef _Nonnull key, CFAllocatorRef _Nullable a, void *_Nullable out) CF_SWIFT_NAME(VTSessionCopyProperty(_:key:allocator:valueOut:));
CF_EXPORT OSStatus VTCompressionSessionCompleteFrames(VTCompressionSessionRef _Nonnull s, CMTime until) CF_SWIFT_NAME(VTCompressionSessionCompleteFrames(_:untilPresentationTimeStamp:));
/// Always answers that there is no such encoder.
CF_SWIFT_NAME(VTCopySupportedPropertyDictionaryForEncoder(width:height:codecType:encoderSpecification:encoderIDOut:supportedPropertiesOut:))
CF_EXPORT OSStatus VTCopySupportedPropertyDictionaryForEncoder(int32_t width, int32_t height, CMVideoCodecType codec, CFDictionaryRef _Nullable specification, CF_RETURNS_RETAINED CFStringRef _Nullable *_Nullable encoderID,
    CF_RETURNS_RETAINED CFDictionaryRef _Nullable *_Nullable supported);
CF_EXPORT Boolean VTIsHardwareDecodeSupported(CMVideoCodecType codec);
CF_SWIFT_NAME(VTCreateCGImageFromCVPixelBuffer(_:options:imageOut:))
CF_EXPORT OSStatus VTCreateCGImageFromCVPixelBuffer(CVPixelBufferRef _Nonnull b, CFDictionaryRef _Nullable options, CF_RETURNS_RETAINED CGImageRef _Nullable *_Nonnull out);
