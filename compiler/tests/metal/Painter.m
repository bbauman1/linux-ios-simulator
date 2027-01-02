#import "Painter.h"
@implementation Painter
- (instancetype)initWithDevice:(id<MTLDevice>)device {
  if ((self = [super init])) { _device = device; _format = MTLPixelFormatRGBA8Unorm; }
  return self;
}
- (id<MTLTexture>)textureOfSize:(MTLSize)size usage:(MTLTextureUsage)usage error:(NSError **)error {
  if (!size.width) { if (error) *error = [NSError errorWithDomain:@"Painter" code:3 userInfo:nil]; return nil; }
  MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:_format width:size.width height:size.height mipmapped:NO];
  d.usage = usage;
  id<MTLTexture> t = [_device newTextureWithDescriptor:d]; t.label = @"from Objective-C";
  return t;
}
- (void)clear:(id<MTLTexture>)texture completed:(MTLCommandBufferHandler)done {
  MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
  pass.colorAttachments[0].texture = texture; pass.colorAttachments[0].loadAction = MTLLoadActionClear;
  pass.colorAttachments[0].storeAction = MTLStoreActionStore; pass.colorAttachments[0].clearColor = _color;
  id<MTLCommandBuffer> buffer = [[_device newCommandQueue] commandBuffer];
  id<MTLRenderCommandEncoder> encoder = [buffer renderCommandEncoderWithDescriptor:pass];
  id<MTLTexture> both[2] = {texture, nil};
  [encoder setFragmentTextures:both withRange:NSMakeRange(0, 2)];
  [encoder setViewport:(MTLViewport){0, 0, texture.width, texture.height, 0, 1}];
  [encoder endEncoding];
  [buffer addCompletedHandler:done]; [buffer commit]; [buffer waitUntilCompleted];
}
- (NSArray<NSNumber *> *)twice:(NSArray<NSNumber *> *)numbers error:(NSError **)error {
  NSString *source = @"#include <metal_stdlib>\nusing namespace metal; kernel void twice(device float *a [[buffer(0)]], uint i [[thread_position_in_grid]]) { a[i] *= 2; }";
  id<MTLLibrary> library = [_device newLibraryWithSource:source options:nil error:error]; if (!library) return nil;
  id<MTLComputePipelineState> state = [_device newComputePipelineStateWithFunction:[library newFunctionWithName:@"twice"] error:error]; if (!state) return nil;
  id<MTLBuffer> memory = [_device newBufferWithLength:numbers.count * sizeof(float) options:MTLResourceStorageModeShared];
  float *f = memory.contents; for (NSUInteger i = 0; i < numbers.count; i++) f[i] = numbers[i].floatValue;
  id<MTLCommandBuffer> buffer = [[_device newCommandQueue] commandBuffer]; id<MTLComputeCommandEncoder> encoder = [buffer computeCommandEncoder];
  [encoder setComputePipelineState:state]; [encoder setBuffer:memory offset:0 atIndex:0];
  [encoder dispatchThreads:MTLSizeMake(numbers.count, 1, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)];
  [encoder endEncoding]; [buffer commit]; [buffer waitUntilCompleted];
  NSMutableArray *out = [NSMutableArray array]; for (NSUInteger i = 0; i < numbers.count; i++) [out addObject:@(f[i])];
  return out;
}
- (BOOL)refusesBadSource {
  NSError *error; id<MTLLibrary> library = [_device newLibraryWithSource:@"nonsense" options:nil error:&error];
  return !library && [error.domain isEqual:MTLLibraryErrorDomain] && error.code == MTLLibraryErrorCompileFailure;
}
// What a method that starts with new returns belongs to its caller, who frees it once
- (BOOL)letsGo {
  __weak id<MTLTexture> seen;
  @autoreleasepool { id<MTLTexture> t = [self textureOfSize:MTLSizeMake(4, 4, 1) usage:MTLTextureUsageShaderRead error:NULL]; seen = t; if (!seen) return NO; }
  return seen == nil;
}
- (BOOL)drawsOnLayer:(CAMetalLayer *)layer drawable:(id<CAMetalDrawable>)drawable { return drawable.layer == layer && drawable.texture.width == (NSUInteger)layer.drawableSize.width; }
- (id<MTLTexture>)load:(CGImageRef)image options:(NSDictionary<MTKTextureLoaderOption, id> *)options {
  return [[[MTKTextureLoader alloc] initWithDevice:_device] newTextureWithCGImage:image options:options error:NULL];
}
- (void)blur:(id<MTLTexture>)texture into:(id<MTLTexture>)other sigma:(float)sigma {
  MPSImageGaussianBlur *blur = [[MPSImageGaussianBlur alloc] initWithDevice:_device sigma:sigma]; blur.edgeMode = MPSImageEdgeModeClamp;
  id<MTLCommandBuffer> buffer = [[_device newCommandQueue] commandBuffer];
  [blur encodeToCommandBuffer:buffer sourceTexture:texture destinationTexture:other]; [buffer commit]; [buffer waitUntilCompleted];
}
- (int)byteThroughTextureCache {
  CVPixelBufferRef pixels; if (CVPixelBufferCreate(NULL, 8, 8, kCVPixelFormatType_32BGRA, NULL, &pixels)) return -1;
  CVPixelBufferLockBaseAddress(pixels, 0); memset(CVPixelBufferGetBaseAddress(pixels), 77, CVPixelBufferGetBytesPerRow(pixels) * 8); CVPixelBufferUnlockBaseAddress(pixels, 0);
  CVMetalTextureCacheRef cache; if (CVMetalTextureCacheCreate(NULL, NULL, _device, NULL, &cache)) return -2;
  CVMetalTextureRef texture; if (CVMetalTextureCacheCreateTextureFromImage(NULL, cache, pixels, NULL, MTLPixelFormatBGRA8Unorm, 8, 8, 0, &texture)) return -3;
  uint8_t byte[4]; [CVMetalTextureGetTexture(texture) getBytes:byte bytesPerRow:4 fromRegion:MTLRegionMake2D(2, 2, 1, 1) mipmapLevel:0];
  CFRelease(texture); CFRelease(cache); CFRelease(pixels);
  return byte[1];
}
- (CVPixelBufferRef)invert:(CVPixelBufferRef)pixels {
  if (fabs([[CIColor alloc] initWithColor:[UIColor.redColor colorWithAlphaComponent:0.5]].alpha - 0.5) > 0.01) return NULL;  // from UIKit's color
  CIFilter *filter = [CIFilter filterWithName:@"CIColorInvert"]; [filter setValue:[CIImage imageWithCVPixelBuffer:pixels] forKey:kCIInputImageKey];
  NSDictionary *like = @{(id)kCVPixelBufferWidthKey: @(CVPixelBufferGetWidth(pixels)), (id)kCVPixelBufferHeightKey: @(CVPixelBufferGetHeight(pixels)),
    (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA), (id)kCVPixelBufferIOSurfacePropertiesKey: @{}};
  CVPixelBufferPoolRef pool = NULL; CVPixelBufferRef out = NULL;
  if (CVPixelBufferPoolCreate(kCFAllocatorDefault, NULL, (__bridge CFDictionaryRef)like, &pool) || CVPixelBufferPoolCreatePixelBuffer(NULL, pool, &out)) return NULL;
  CVPixelBufferPoolFlush(pool, kCVPixelBufferPoolFlushExcessBuffers); CVPixelBufferPoolRelease(pool);
  CIContext *context = [CIContext contextWithMTLDevice:_device options:@{kCIContextWorkingColorSpace: NSNull.null}];
  [context render:filter.outputImage toCVPixelBuffer:out];
  CVBufferSetAttachment(out, CFSTR("by"), CFSTR("Objective-C"), kCVAttachmentMode_ShouldPropagate);
  return CVPixelBufferGetIOSurface(out) ? out : NULL;
}
- (void)renderer:(id<SCNSceneRenderer>)renderer updateAtTime:(NSTimeInterval)time { _updates += renderer.scene != nil; }  // one of its optional methods
- (id<MTLTexture>)boxIn:(SCNScene *)scene side:(NSUInteger)side {
  SCNNode *box = [SCNNode nodeWithGeometry:[SCNBox boxWithWidth:1 height:1 length:1 chamferRadius:0]], *eye = [SCNNode node];
  box.name = @"box"; box.geometry.firstMaterial.lightingModelName = SCNLightingModelConstant; box.geometry.firstMaterial.diffuse.contents = UIColor.redColor;
  eye.camera = [SCNCamera camera]; eye.position = SCNVector3Make(0, 0, 3); [scene.rootNode addChildNode:box]; [scene.rootNode addChildNode:eye];
  MTLTextureDescriptor *t = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:side height:side mipmapped:NO]; t.usage = MTLTextureUsageRenderTarget;
  MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor]; pass.colorAttachments[0].texture = [_device newTextureWithDescriptor:t]; pass.colorAttachments[0].loadAction = MTLLoadActionClear;
  SCNRenderer *renderer = [SCNRenderer rendererWithDevice:_device options:nil]; renderer.scene = scene; renderer.pointOfView = eye; renderer.delegate = self;
  id<MTLCommandBuffer> buffer = [[_device newCommandQueue] commandBuffer];
  [renderer renderAtTime:0 viewport:CGRectMake(0, 0, side, side) commandBuffer:buffer passDescriptor:pass]; [buffer commit]; [buffer waitUntilCompleted];
  return pass.colorAttachments[0].texture;
}
- (size_t)widthOf:(CVPixelBufferRef)pixels { return pixels ? CVPixelBufferGetWidth(pixels) : 0; }
- (void)drawInMTKView:(MTKView *)view { _drawn++; }
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {}
@end
@implementation PaintFilter
- (CIImage *)outputImage { return [self.inputImage imageByApplyingFilter:@"CIColorControls" withInputParameters:@{kCIInputSaturationKey: self.inputAmount ?: @1}]; }
@end
@implementation PaintView
- (void)drawRect:(CGRect)rect { _painted++; [super drawRect:rect]; }
@end
@implementation PaintLayer
- (id<CAMetalDrawable>)nextDrawable { _asked++; return [super nextDrawable]; }
@end
