#pragma once
// Names of encoder settings, and pictures out of pixel buffers. Nothing encodes or decodes.
#include <CoreMedia/CoreMedia.h>
CF_EXPORT const CFStringRef kVTProfileLevel_HEVC_Main_AutoLevel, kVTProfileLevel_H264_High_AutoLevel, kVTProfileLevel_H264_Main_AutoLevel;
CF_EXPORT Boolean VTIsHardwareDecodeSupported(CMVideoCodecType codec);
CF_SWIFT_NAME(VTCreateCGImageFromCVPixelBuffer(_:options:imageOut:))
CF_EXPORT OSStatus VTCreateCGImageFromCVPixelBuffer(CVPixelBufferRef _Nonnull b, CFDictionaryRef _Nullable options, CF_RETURNS_RETAINED CGImageRef _Nullable *_Nonnull out);
