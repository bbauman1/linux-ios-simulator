typedef MTLRenderPipelineReflection *__autoreleasing MTLAutoreleasedRenderPipelineReflection;
typedef MTLComputePipelineReflection *__autoreleasing MTLAutoreleasedComputePipelineReflection;
typedef MTLArgument *__autoreleasing MTLAutoreleasedArgument;
typedef void (^MTLNewLibraryCompletionHandler)(id<MTLLibrary> library, NSError *error);
typedef void (^MTLNewRenderPipelineStateCompletionHandler)(id<MTLRenderPipelineState> state, NSError *error);
typedef void (^MTLNewRenderPipelineStateWithReflectionCompletionHandler)(id<MTLRenderPipelineState> state, MTLRenderPipelineReflection *reflection, NSError *error);
typedef void (^MTLNewComputePipelineStateCompletionHandler)(id<MTLComputePipelineState> state, NSError *error);
typedef void (^MTLNewComputePipelineStateWithReflectionCompletionHandler)(id<MTLComputePipelineState> state, MTLComputePipelineReflection *reflection, NSError *error);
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
#define MTLBufferLayoutStrideDynamic NSUIntegerMax
#define MTLAttributeStrideStatic NSUIntegerMax
