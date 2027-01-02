NS_ASSUME_NONNULL_BEGIN
typedef MTLRenderPipelineReflection *__autoreleasing MTLAutoreleasedRenderPipelineReflection;
typedef MTLComputePipelineReflection *__autoreleasing MTLAutoreleasedComputePipelineReflection;
typedef MTLArgument *__autoreleasing MTLAutoreleasedArgument;
typedef void (^MTLNewLibraryCompletionHandler)(id<MTLLibrary> _Nullable library, NSError *_Nullable error);
typedef void (^MTLNewRenderPipelineStateCompletionHandler)(id<MTLRenderPipelineState> _Nullable state, NSError *_Nullable error);
typedef void (^MTLNewRenderPipelineStateWithReflectionCompletionHandler)(id<MTLRenderPipelineState> _Nullable state, MTLRenderPipelineReflection *_Nullable reflection, NSError *_Nullable error);
typedef void (^MTLNewComputePipelineStateCompletionHandler)(id<MTLComputePipelineState> _Nullable state, NSError *_Nullable error);
typedef void (^MTLNewComputePipelineStateWithReflectionCompletionHandler)(id<MTLComputePipelineState> _Nullable state, MTLComputePipelineReflection *_Nullable reflection, NSError *_Nullable error);
typedef void (^MTLCommandBufferHandler)(id<MTLCommandBuffer> buffer);
typedef void (^MTLDrawablePresentedHandler)(id<MTLDrawable> drawable);
typedef void (^MTLSharedEventNotificationBlock)(id<MTLSharedEvent> event, uint64_t value);
typedef _MTLPackedFloat3 MTLPackedFloat3;
typedef _MTLPackedFloat4x3 MTLPackedFloat4x3;
typedef MTLSamplePosition MTLCoordinate2D;
typedef uint64_t MTLGPUAddress, MTLTimestamp;
typedef NS_ENUM(NSUInteger, MTLLibraryError) { MTLLibraryErrorUnsupported = 1, MTLLibraryErrorInternal, MTLLibraryErrorCompileFailure, MTLLibraryErrorCompileWarning, MTLLibraryErrorFunctionNotFound, MTLLibraryErrorFileNotFound };
typedef NS_ENUM(NSUInteger, MTLCommandBufferError) {
  MTLCommandBufferErrorNone = 0, MTLCommandBufferErrorInternal = 1, MTLCommandBufferErrorTimeout = 2, MTLCommandBufferErrorPageFault = 3, MTLCommandBufferErrorAccessRevoked = 4,
  MTLCommandBufferErrorNotPermitted = 7, MTLCommandBufferErrorOutOfMemory = 8, MTLCommandBufferErrorInvalidResource = 9, MTLCommandBufferErrorMemoryless = 10,
  MTLCommandBufferErrorDeviceRemoved = 11, MTLCommandBufferErrorStackOverflow = 12,
};
// Option sets' names for nothing, which Swift writes as []
#define MTLColorWriteMaskNone ((MTLColorWriteMask)0)
#define MTLPipelineOptionNone ((MTLPipelineOption)0)
#define MTLResourceCPUCacheModeDefaultCache ((MTLResourceOptions)0)
#define MTL_EXTERN FOUNDATION_EXPORT
#define MTL_INLINE static inline __attribute__((always_inline))
#define MTLBufferLayoutStrideDynamic NSUIntegerMax
#define MTLAttributeStrideStatic NSUIntegerMax
NS_ASSUME_NONNULL_END
// The layer, which Apple's Metal.h brings through Core Animation. It's in a module of its own here, which a module that it builds on can't bring to Swift.
#ifdef __swift__
@class CAMetalLayer;
@protocol CAMetalDrawable;
#elif __has_include(<_Metal_UIKit/_Metal_UIKitForMetal.h>)
#import <_Metal_UIKit/_Metal_UIKitForMetal.h>
#endif
