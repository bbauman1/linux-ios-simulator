// The Objective-C header, for headers that Swift reads through another module. Its classes are the ones of the Swift module, so that
// a camera session from an Objective-C library is the AVCaptureSession that Swift code knows.
#import <Foundation/Foundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <QuartzCore/QuartzCore.h>
// Without Swift's names, the types that belong to a class don't stand beside those of the Swift module: AVCaptureDevicePosition, not
// AVCaptureDevice.Position.
#pragma push_macro("NS_SWIFT_NAME")
#undef NS_SWIFT_NAME
#define NS_SWIFT_NAME(...)
#pragma clang attribute push(__attribute__((external_source_symbol(language="Swift", defined_in="AVFoundation", generated_declaration))), apply_to = any(objc_interface))
#include_next <AVFoundation/AVFoundation.h>
#pragma clang attribute pop
#pragma pop_macro("NS_SWIFT_NAME")
