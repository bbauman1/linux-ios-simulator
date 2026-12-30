#pragma once
// Names of encoder settings, and pictures out of pixel buffers. Nothing encodes or decodes.
#include <CoreMedia/CoreMedia.h>
CF_EXPORT const CFStringRef kVTProfileLevel_HEVC_Main_AutoLevel, kVTProfileLevel_H264_High_AutoLevel, kVTProfileLevel_H264_Main_AutoLevel;
enum { kVTCouldNotFindVideoEncoderErr = -12908, kVTInvalidSessionErr = -12903 };
typedef struct CF_BRIDGED_TYPE(id) OpaqueVTCompressionSession *VTCompressionSessionRef CF_SWIFT_NAME(VTCompressionSession);
typedef uint32_t VTEncodeInfoFlags;
typedef void (*VTCompressionOutputCallback)(void *_Nullable refcon, void *_Nullable frameRefcon, OSStatus status, VTEncodeInfoFlags flags, CMSampleBufferRef _Nullable sample);
typedef void (^VTCompressionOutputHandler)(OSStatus status, VTEncodeInfoFlags flags, CMSampleBufferRef _Nullable sample);
CF_EXPORT const CFStringRef _Nonnull kVTCompressionPropertyKey_RealTime, kVTCompressionPropertyKey_ExpectedFrameRate, kVTCompressionPropertyKey_MaxKeyFrameInterval, kVTCompressionPropertyKey_AverageBitRate, kVTCompressionPropertyKey_ProfileLevel,
    kVTCompressionPropertyKey_H264EntropyMode;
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
CF_EXPORT OSStatus VTCompressionSessionCompleteFrames(VTCompressionSessionRef _Nonnull s, CMTime until) CF_SWIFT_NAME(VTCompressionSessionCompleteFrames(_:untilPresentationTimeStamp:));
/// Always answers that there is no such encoder.
CF_SWIFT_NAME(VTCopySupportedPropertyDictionaryForEncoder(width:height:codecType:encoderSpecification:encoderIDOut:supportedPropertiesOut:))
CF_EXPORT OSStatus VTCopySupportedPropertyDictionaryForEncoder(int32_t width, int32_t height, CMVideoCodecType codec, CFDictionaryRef _Nullable specification, CF_RETURNS_RETAINED CFStringRef _Nullable *_Nullable encoderID,
    CF_RETURNS_RETAINED CFDictionaryRef _Nullable *_Nullable supported);
CF_EXPORT Boolean VTIsHardwareDecodeSupported(CMVideoCodecType codec);
CF_SWIFT_NAME(VTCreateCGImageFromCVPixelBuffer(_:options:imageOut:))
CF_EXPORT OSStatus VTCreateCGImageFromCVPixelBuffer(CVPixelBufferRef _Nonnull b, CFDictionaryRef _Nullable options, CF_RETURNS_RETAINED CGImageRef _Nullable *_Nonnull out);
