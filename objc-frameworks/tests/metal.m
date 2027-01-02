// The stand-in Metal: memory, copies, clearing, presenting and MTKView.
#import <SIMFoundation.h>
#import <MetalKit/MetalKit.h>
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#import <SIMHost.h>
static int checks, failures;
#define CHECK(c) do { checks++; if (!(c)) { failures++; printf("metal.m:%d: %s\n", __LINE__, #c); } } while (0)
static uint32_t At(id<MTLTexture> t, NSUInteger x, NSUInteger y) { uint8_t p[4]; [t getBytes:p bytesPerRow:4 fromRegion:MTLRegionMake2D(x, y, 1, 1) mipmapLevel:0]; return (uint32_t)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }

@interface Drawer : NSObject <MTKViewDelegate> { @public int _draws; CGSize _size; id<MTLCommandQueue> _queue; }
@end
@implementation Drawer
- (void)mtkView:(MTKView *)v drawableSizeWillChange:(CGSize)s { _size = s; }
- (void)drawInMTKView:(MTKView *)v {
  _draws++;
  id<MTLCommandBuffer> b = [_queue commandBuffer];
  [[b renderCommandEncoderWithDescriptor:v.currentRenderPassDescriptor] endEncoding];
  [b presentDrawable:v.currentDrawable];
  [b commit];
}
@end

@interface NSObject (LiveContents)
- (uint64_t)simChanges;
- (CGImageRef)simCopyImageIn:(CGRect)unit;
@end
int main(void) {
  @autoreleasepool {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    CHECK(device && device == MTLCreateSystemDefaultDevice() && [device supportsFamily:MTLGPUFamilyApple3] && ![device supportsFamily:MTLGPUFamilyApple9]);
    // Textures, with levels
    MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:8 height:4 mipmapped:YES];
    CHECK(d.mipmapLevelCount == 4);
    id<MTLTexture> a = [device newTextureWithDescriptor:d], b = [device newTextureWithDescriptor:d];
    d.width = 99;
    CHECK(a.width == 8 && a.device == device);
    uint32_t px[2] = {0x44332211, 0x88776655}, back[2] = {0};
    [a replaceRegion:MTLRegionMake2D(3, 1, 2, 1) mipmapLevel:0 withBytes:px bytesPerRow:8];
    [a replaceRegion:MTLRegionMake2D(2, 1, 2, 1) mipmapLevel:1 withBytes:px bytesPerRow:8];
    [a getBytes:back bytesPerRow:8 fromRegion:MTLRegionMake2D(2, 1, 2, 1) mipmapLevel:1];
    CHECK(!memcmp(px, back, 8) && At(a, 3, 1) == 0x11223344 && At(a, 4, 1) == 0x55667788 && At(a, 5, 1) == 0);
    CHECK(![device newTextureWithDescriptor:[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatInvalid width:8 height:4 mipmapped:NO]]);
    // Work happens at commit, in order, and handlers come before waitUntilCompleted returns.
    id<MTLCommandQueue> queue = [device newCommandQueue];
    id<MTLCommandBuffer> c = [queue commandBuffer];
    id<MTLBuffer> buffer = [device newBufferWithLength:64 options:0];
    id<MTLBlitCommandEncoder> blit = [c blitCommandEncoder];
    [blit copyFromTexture:a toTexture:b];
    [blit copyFromTexture:b sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(3, 1, 0) sourceSize:MTLSizeMake(2, 1, 1) toBuffer:buffer destinationOffset:4 destinationBytesPerRow:8 destinationBytesPerImage:8];
    [blit endEncoding];
    __block int called = 0;
    [c addCompletedHandler:^(id<MTLCommandBuffer> done) { called = done.status == MTLCommandBufferStatusCompleted; }];
    CHECK(At(b, 3, 1) == 0 && c.status == MTLCommandBufferStatusNotEnqueued);
    [c commit]; [c waitUntilCompleted];
    CHECK(At(b, 3, 1) == 0x11223344 && !memcmp((char *)buffer.contents + 4, px, 8) && called == 1 && !c.error);
    // Clearing
    MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture = a; pass.colorAttachments[0].loadAction = MTLLoadActionClear; pass.colorAttachments[0].clearColor = MTLClearColorMake(1, 0.5, 0, 0.2);
    d.width = 4; d.pixelFormat = MTLPixelFormatRGBA16Float;
    id<MTLTexture> deep = [device newTextureWithDescriptor:d];
    pass.colorAttachments[1].texture = deep; pass.colorAttachments[1].loadAction = MTLLoadActionClear; pass.colorAttachments[1].clearColor = MTLClearColorMake(1, -2, 0.1, 0);
    c = [queue commandBuffer];
    id<MTLRenderCommandEncoder> r = [c renderCommandEncoderWithDescriptor:pass];
    [r drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
    [r endEncoding]; [c commit];
    uint16_t half[4];
    [deep getBytes:half bytesPerRow:8 fromRegion:MTLRegionMake2D(3, 3, 1, 1) mipmapLevel:0];
    CHECK(At(a, 7, 3) == 0xFF800033 && half[0] == 0x3C00 && half[1] == 0xC000 && half[2] == 0x2E66 && half[3] == 0);
    // Memory shared with a surface and a buffer
    NSDictionary *p = @{(__bridge NSString *)kIOSurfaceWidth : @10, (__bridge NSString *)kIOSurfaceHeight : @5, (__bridge NSString *)kIOSurfaceBytesPerElement : @4};
    IOSurfaceRef s = IOSurfaceCreate((__bridge CFDictionaryRef)p);
    d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:10 height:5 mipmapped:NO];
    id<MTLTexture> shared = [device newTextureWithDescriptor:d iosurface:s plane:0];
    [shared replaceRegion:MTLRegionMake2D(1, 2, 1, 1) mipmapLevel:0 withBytes:px bytesPerRow:4];
    CHECK(!memcmp((char *)IOSurfaceGetBaseAddress(s) + 2 * IOSurfaceGetBytesPerRow(s) + 4, px, 4) && shared.iosurface == s && CFGetTypeID(s) == IOSurfaceGetTypeID());
    CFRelease(s);
    CHECK(At(shared, 1, 2) == 0x11223344);  // the texture keeps the surface
    CHECK(![buffer newTextureWithDescriptor:d offset:0 bytesPerRow:40]);  // too small
    // Pipelines
    NSError *e = nil;
    MTLRenderPipelineDescriptor *pd = [MTLRenderPipelineDescriptor new];
    CHECK(![device newRenderPipelineStateWithDescriptor:pd error:&e] && e);
    pd.vertexFunction = [[device newDefaultLibraryWithBundle:NSBundle.mainBundle error:NULL] newFunctionWithName:@"v"];
    pd.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
    CHECK([device newRenderPipelineStateWithDescriptor:pd error:NULL] && [pd copy] != pd && [[pd copy] colorAttachments][0].pixelFormat == MTLPixelFormatBGRA8Unorm);
    CHECK(![device newRenderPipelineStateWithDescriptor:pd options:MTLPipelineOptionFailOnBinaryArchiveMiss reflection:nil error:NULL]);
    // Layer
    CAMetalLayer *layer = [CAMetalLayer layer];
    layer.bounds = CGRectMake(0, 0, 6, 3); layer.contentsScale = 2;
    CHECK([layer nextDrawable] && !layer.device);  // of the default device
    layer.device = device;
    id<CAMetalDrawable> drawable = [layer nextDrawable];
    CHECK(drawable.texture.width == 12 && drawable.texture.height == 6 && drawable.layer == layer);
    pass = [MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture = drawable.texture; pass.colorAttachments[0].loadAction = MTLLoadActionClear; pass.colorAttachments[0].clearColor = MTLClearColorMake(1, 0, 0, 1);
    c = [queue commandBuffer];
    [[c renderCommandEncoderWithDescriptor:pass] endEncoding];
    [c presentDrawable:drawable]; [c commit];
    CGImageRef shown = (__bridge CGImageRef)layer.contents;
    NSData *seen = CGDataProviderCopyNSData(CGImageGetDataProvider(shown));
    const uint8_t *q = seen.bytes;
    CHECK(CGImageGetWidth(shown) == 12 && q[0] == 255 && q[2] == 0 && q[3] == 255);
    // A surface that Metal draws into, as a layer's contents
    IOSurfaceRef surface = IOSurfaceCreate((__bridge CFDictionaryRef)@{(__bridge NSString *)kIOSurfaceWidth : @8, (__bridge NSString *)kIOSurfaceHeight : @4, (__bridge NSString *)kIOSurfaceBytesPerElement : @4, (__bridge NSString *)kIOSurfacePixelFormat : @((uint32_t)'BGRA')});
    MTLTextureDescriptor *onSurface = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:8 height:4 mipmapped:NO];
    onSurface.usage = MTLTextureUsageRenderTarget;
    pass = [MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture = [device newTextureWithDescriptor:onSurface iosurface:surface plane:0]; pass.colorAttachments[0].loadAction = MTLLoadActionClear; pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 1, 1);
    id live = (__bridge id)surface;
    uint64_t before = [live simChanges];
    c = [queue commandBuffer]; [[c renderCommandEncoderWithDescriptor:pass] endEncoding]; [c commit]; [c waitUntilCompleted];
    CGImageRef part = [live simCopyImageIn:CGRectMake(0.5, 0, 0.5, 1)];
    NSData *partly = CGDataProviderCopyNSData(CGImageGetDataProvider(part));
    CHECK([live simChanges] != before && CGImageGetWidth(part) == 4 && CGImageGetHeight(part) == 4 && ((const uint8_t *)partly.bytes)[0] == 0 && ((const uint8_t *)partly.bytes)[2] == 255);
    CGImageRelease(part); CFRelease(surface);
    // MetalKit
    MTKTextureLoader *loader = [[MTKTextureLoader alloc] initWithDevice:device];
    id<MTLTexture> loaded = [loader newTextureWithCGImage:shown options:@{MTKTextureLoaderOptionSRGB : @NO} error:NULL];
    CHECK(loaded.pixelFormat == MTLPixelFormatRGBA8Unorm && At(loaded, 11, 5) == 0xFF0000FF);
    e = nil;
    CHECK(![loader newTextureWithData:[NSData data] options:nil error:&e] && e);
    MTKView *view = [[MTKView alloc] initWithFrame:CGRectMake(0, 0, 20, 10) device:device];
    Drawer *drawer = [Drawer new];
    drawer->_queue = queue; view.delegate = drawer; view.clearColor = MTLClearColorMake(0, 1, 0, 1);
    [view layoutIfNeeded]; [view draw];
    CHECK(drawer->_draws == 1 && drawer->_size.width == 20 * view.layer.contentsScale && CGImageGetWidth((__bridge CGImageRef)view.layer.contents) == (size_t)drawer->_size.width);
    // Metal Performance Shaders
    MTLTextureDescriptor *gray = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatR8Unorm width:8 height:4 mipmapped:NO];
    gray.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
    id<MTLTexture> steps = [device newTextureWithDescriptor:gray], smooth = [device newTextureWithDescriptor:gray];
    uint8_t dots[32], got[32];
    for (int i = 0; i < 32; i++) dots[i] = i % 8 < 4 ? 0 : 255;
    [steps replaceRegion:MTLRegionMake2D(0, 0, 8, 4) mipmapLevel:0 withBytes:dots bytesPerRow:8];
    MPSImageHistogramInfo info = {.numberOfHistogramEntries = 16, .maxPixelValue = {1, 1, 1, 1}};
    MPSImageHistogram *histogram = [[MPSImageHistogram alloc] initWithDevice:device histogramInfo:&info];
    CHECK([histogram histogramSizeForSourceFormat:MTLPixelFormatR8Unorm] == 64 && [histogram histogramSizeForSourceFormat:MTLPixelFormatRGBA8Unorm] == 192);
    id<MTLBuffer> bins = [device newBufferWithLength:128 options:0];
    memset(bins.contents, 7, 128);
    MPSImageGaussianBlur *blur = [[MPSImageGaussianBlur alloc] initWithDevice:device sigma:1];
    blur.edgeMode = MPSImageEdgeModeClamp;
    gray.width = 4, gray.height = 2;
    id<MTLTexture> little = [device newTextureWithDescriptor:gray];
    c = [queue commandBuffer];
    [histogram encodeToCommandBuffer:c sourceTexture:steps histogram:bins histogramOffset:64];
    [blur encodeToCommandBuffer:c sourceTexture:steps destinationTexture:smooth];
    [[[MPSImageBilinearScale alloc] initWithDevice:device] encodeToCommandBuffer:c sourceTexture:steps destinationTexture:little];
    [c commit]; [c waitUntilCompleted];
    uint32_t *count = (uint32_t *)((uint8_t *)bins.contents + 64);
    CHECK(count[0] == 16 && count[15] == 16 && count[7] == 0 && ((uint8_t *)bins.contents)[63] == 7);
    [smooth getBytes:got bytesPerRow:8 fromRegion:MTLRegionMake2D(0, 0, 8, 4) mipmapLevel:0];
    CHECK(got[0] == 0 && got[7] == 255 && got[3] > 60 && got[3] < 90 && got[3] + got[4] == 255 && got[27] == got[3]);
    [little getBytes:got bytesPerRow:4 fromRegion:MTLRegionMake2D(0, 0, 4, 2) mipmapLevel:0];
    CHECK(got[0] == 0 && got[3] == 255 && got[1] < 60 && got[2] > 195);
  }
  printf("%d checks, %d failed\n", checks, failures);
  return failures != 0;
}
