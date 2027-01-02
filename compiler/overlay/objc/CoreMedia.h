#import <Foundation/Foundation.h>
#include <CoreAudioCTypes/CoreAudioCTypes.h>
#ifndef __swift__
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreVideo/CoreVideo.h>
#include <math.h>
#endif
#ifdef __swift__
#define SIM_C __attribute__((swift_private))
#else
#define SIM_C
#endif
typedef int64_t CMTimeValue SIM_C, CMTimeEpoch SIM_C;
typedef int32_t CMTimeScale SIM_C, CMPersistentTrackID SIM_C, CMBufferQueueTriggerCondition SIM_C;
typedef CFIndex CMItemCount SIM_C, CMItemIndex SIM_C;
typedef FourCharCode CMMediaType SIM_C, CMVideoCodecType SIM_C, CMPixelFormatType SIM_C;
typedef uint32_t CMBlockBufferFlags SIM_C, CMAttachmentMode SIM_C, MTAudioProcessingTapFlags SIM_C, MTAudioProcessingTapCreationFlags SIM_C;
typedef struct opaqueCMBufferQueueTriggerToken *CMBufferQueueTriggerToken SIM_C;
#undef SIM_C
// Swift's classes, which Objective-C takes for Core Foundation's
#ifdef __swift__
@class CMSampleBuffer, CMBlockBuffer, CMFormatDescription, CMClock, CMTimebase, CMBufferQueue, CMSimpleQueue, CMMemoryPool, MTAudioProcessingTap;
typedef CMSampleBuffer *CMSampleBufferRef;
typedef CMBlockBuffer *CMBlockBufferRef;
typedef CMFormatDescription *CMFormatDescriptionRef;
typedef CMClock *CMClockRef;
typedef CMTimebase *CMTimebaseRef;
typedef CMBufferQueue *CMBufferQueueRef;
typedef CMSimpleQueue *CMSimpleQueueRef;
typedef CMMemoryPool *CMMemoryPoolRef;
typedef MTAudioProcessingTap *MTAudioProcessingTapRef;
#else
#define SIM_CM __attribute__((objc_bridge(id)))
typedef struct SIM_CM opaqueCMSampleBuffer *CMSampleBufferRef;
typedef struct SIM_CM OpaqueCMBlockBuffer *CMBlockBufferRef;
typedef const struct SIM_CM opaqueCMFormatDescription *CMFormatDescriptionRef;
typedef struct SIM_CM OpaqueCMClock *CMClockRef;
typedef struct SIM_CM OpaqueCMTimebase *CMTimebaseRef;
typedef struct SIM_CM opaqueCMBufferQueue *CMBufferQueueRef;
typedef struct SIM_CM opaqueCMSimpleQueue *CMSimpleQueueRef;
typedef struct SIM_CM OpaqueCMMemoryPool *CMMemoryPoolRef;
typedef const struct SIM_CM opaqueMTAudioProcessingTap *MTAudioProcessingTapRef;
#undef SIM_CM
typedef CFTypeRef CMBufferRef, CMAttachmentBearerRef, CMClockOrTimebaseRef;
#endif
typedef CMFormatDescriptionRef CMVideoFormatDescriptionRef, CMAudioFormatDescriptionRef, CMTextFormatDescriptionRef, CMMetadataFormatDescriptionRef;
