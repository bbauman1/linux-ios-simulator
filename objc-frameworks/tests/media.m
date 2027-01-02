#include <pthread.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#import <VideoToolbox/VideoToolbox.h>
#import <AVFoundation/AVFoundation.h>
#import <Accelerate/Accelerate.h>
#import <CoreImage/CoreImage.h>
#import <CoreMotion/CoreMotion.h>
#import <Photos/Photos.h>
#import <AssetsLibrary/AssetsLibrary.h>
#include <mach/mach.h>
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <Vision/Vision.h>
static int passed, failed;
#define CHECK(...) ((__VA_ARGS__) ? (void)passed++ : (void)(failed++, printf("FAILED line %d: %s\n", __LINE__, #__VA_ARGS__)))
static BOOL wait(dispatch_semaphore_t s) {
  for (int i = 0; i < 200; i++) {
    if (!dispatch_semaphore_wait(s, DISPATCH_TIME_NOW)) return YES;
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
  }
  return NO;
}
static BOOL near(int a, int b) { return abs(a - b) <= 2; }
static BOOL is(const uint8_t *p, int a, int b, int c, int d) { return near(p[0], a) && near(p[1], b) && near(p[2], c) && near(p[3], d); }

int RunRuntimeTests(void), RunWebKitTests(void);
@interface Listener : NSObject <AVSpeechSynthesizerDelegate>
@property(nonatomic) NSMutableString *log;
@end
@implementation Listener
- (instancetype)init { if (self = [super init]) _log = [NSMutableString new]; return self; }
- (void)speechSynthesizer:(AVSpeechSynthesizer *)s didStartSpeechUtterance:(AVSpeechUtterance *)u { [_log appendFormat:@"start %@, ", u.speechString]; }
- (void)speechSynthesizer:(AVSpeechSynthesizer *)s didFinishSpeechUtterance:(AVSpeechUtterance *)u { [_log appendFormat:@"end %@, ", u.speechString]; }
@end
// Listens the way the viewer does (viewer/PROTOCOL.md, "Sound"): how many frames were not silent, and how often the wave rose through zero.
static _Atomic long earLoud, earTurns;
static void *Hear(void *arg) {
  const int c = accept((int)(intptr_t)arg, NULL, NULL); char path[60]; snprintf(path, sizeof path, "/tmp/media-ear-%d", getpid()); unlink(path);
  static char body[1 << 20]; struct { int64_t time; uint32_t size, kind; } head; int16_t last = 0;
  while (recv(c, &head, sizeof head, MSG_WAITALL) == sizeof head && head.size <= sizeof body && recv(c, body, head.size, MSG_WAITALL) == head.size) {
    if (head.kind) continue;
    for (size_t i = 0; i < head.size / 4; i++) { const int16_t v = ((int16_t *)body)[i * 2]; if (abs(v) > 20 || (last && abs(last) > 20)) earLoud++; if (last < 0 && v >= 0) earTurns++; last = v; }
  }
  return NULL;
}
static void Ear(void) {
  struct sockaddr_un a = {.sun_family = AF_UNIX}; snprintf(a.sun_path, sizeof a.sun_path, "/tmp/media-ear-%d", getpid());
  const int s = socket(AF_UNIX, SOCK_STREAM, 0); bind(s, (struct sockaddr *)&a, sizeof a); listen(s, 1); setenv("SIMLINK_SOUND", a.sun_path, 1);
  pthread_t t; pthread_create(&t, NULL, Hear, (void *)(intptr_t)s);
}
int main(void) {
  @autoreleasepool {
    CHECK(!RunRuntimeTests());
    CHECK(!RunWebKitTests());

    // Pixel buffers and pools
    CVPixelBufferRef b = NULL;
    CHECK(CVPixelBufferCreate(NULL, 5, 4, kCVPixelFormatType_32BGRA, NULL, &b) == kCVReturnSuccess && CVPixelBufferGetBytesPerRow(b) >= 20 && !CVPixelBufferGetPlaneCount(b));
    CVPixelBufferRef yuv = NULL;
    CHECK(CVPixelBufferCreate(NULL, 5, 3, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, NULL, &yuv) == 0 && CVPixelBufferGetPlaneCount(yuv) == 2 && CVPixelBufferGetHeightOfPlane(yuv, 1) == 2);
    // Metal textures on it, attachments, and a buffer in a surface
    CVMetalTextureCacheRef cache = NULL;
    CVMetalTextureRef mt = NULL;
    CHECK(CVMetalTextureCacheCreate(NULL, NULL, MTLCreateSystemDefaultDevice(), NULL, &cache) == 0);
    CVBufferSetAttachment(yuv, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_P3_D65, kCVAttachmentMode_ShouldPropagate);
    CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, yuv, NULL, MTLPixelFormatRG8Unorm, 3, 2, 1, &mt) == 0 && CVBufferGetAttachment(mt, kCVImageBufferColorPrimariesKey, NULL));
    uint8_t two[2] = {7, 9}, *chroma = (uint8_t *)CVPixelBufferGetBaseAddressOfPlane(yuv, 1) + CVPixelBufferGetBytesPerRowOfPlane(yuv, 1) + 4;
    [CVMetalTextureGetTexture(mt) replaceRegion:MTLRegionMake2D(2, 1, 1, 1) mipmapLevel:0 withBytes:two bytesPerRow:2];
    CHECK(chroma[0] == 7 && chroma[1] == 9);
    CVMetalTextureRef no = NULL;
    CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, yuv, NULL, MTLPixelFormatRG8Unorm, 4, 2, 1, &no) && CVMetalTextureCacheCreateTextureFromImage(NULL, cache, yuv, NULL, MTLPixelFormatR8Unorm, 1, 1, 2, &no) && !no);
    CFDictionaryRef colours = CVBufferCopyAttachments(yuv, kCVAttachmentMode_ShouldPropagate);
    CGColorSpaceRef p3 = CVImageBufferCreateColorSpaceFromAttachments(colours);
    CHECK(p3 && CFGetTypeID(yuv) == CVPixelBufferGetTypeID());
    CGColorSpaceRelease(p3); CFRelease(colours);
    CVBufferRemoveAllAttachments(yuv);
    CHECK(!CVBufferCopyAttachments(yuv, kCVAttachmentMode_ShouldPropagate) && !CVPixelBufferGetIOSurface(yuv));
    CVPixelBufferRelease(yuv);
    two[0] = 0;
    [CVMetalTextureGetTexture(mt) getBytes:two bytesPerRow:2 fromRegion:MTLRegionMake2D(2, 1, 1, 1) mipmapLevel:0];
    CHECK(two[0] == 7);  // the texture keeps the buffer
    CFRelease(mt); CFRelease(cache);
    CHECK(CVPixelBufferCreate(NULL, 5, 4, kCVPixelFormatType_64RGBAHalf, (__bridge CFDictionaryRef)@{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}}, &yuv) == 0);
    CHECK(IOSurfaceGetBaseAddress(CVPixelBufferGetIOSurface(yuv)) == CVPixelBufferGetBaseAddress(yuv) && IOSurfaceGetBytesPerElement(CVPixelBufferGetIOSurface(yuv)) == 8);
    CVPixelBufferRelease(yuv);
    CHECK(CVPixelBufferCreate(NULL, 5, 3, 'nope', NULL, &yuv) == kCVReturnInvalidPixelFormat);
    CVPixelBufferPoolRef pool = NULL;
    NSDictionary *kind = @{(id)kCVPixelBufferWidthKey: @8, (id)kCVPixelBufferHeightKey: @8, (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA)}, *one = @{(id)kCVPixelBufferPoolAllocationThresholdKey: @1};
    CHECK(CVPixelBufferPoolCreate(NULL, NULL, (__bridge CFDictionaryRef)kind, &pool) == 0);
    CVPixelBufferRef p1 = NULL, p2 = NULL;
    @autoreleasepool {
      CHECK(CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(NULL, pool, (__bridge CFDictionaryRef)one, &p1) == 0 && CVPixelBufferGetWidth(p1) == 8);
      CHECK(CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(NULL, pool, (__bridge CFDictionaryRef)one, &p2) == kCVReturnWouldExceedAllocationThreshold);
    }
    CVPixelBufferRelease(p1);
    CHECK(CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(NULL, pool, (__bridge CFDictionaryRef)one, &p2) == 0);
    CVPixelBufferRelease(p2);
    CVPixelBufferPoolRelease(pool);

    // Samples
    CMFormatDescriptionRef d = NULL;
    CMSampleBufferRef s = NULL, s2 = NULL;
    CMSampleTimingInfo at = {CMTimeMake(1, 30), CMTimeMake(5, 30), kCMTimeInvalid}, then = {CMTimeMake(1, 30), CMTimeMake(9, 30), kCMTimeInvalid};
    CHECK(CMVideoFormatDescriptionCreateForImageBuffer(NULL, b, &d) == 0 && CMVideoFormatDescriptionGetDimensions(d).width == 5);
    CHECK(CMSampleBufferCreateForImageBuffer(NULL, b, true, NULL, NULL, d, &at, &s) == 0 && CMSampleBufferGetImageBuffer(s) == b);
    CHECK(CMSampleBufferCreateCopyWithNewTiming(NULL, s, 1, &then, &s2) == 0 && CMSampleBufferGetPresentationTimeStamp(s2).value == 9 && CMSampleBufferGetPresentationTimeStamp(s).value == 5);
    CHECK(CMSampleBufferGetSampleTimingInfo(s, 0, &then) == 0 && then.presentationTimeStamp.value == 5 && CMSampleBufferGetSampleTimingInfo(s, 1, &then) != 0);
    CFRelease(s), CFRelease(s2), CFRelease(d);
    const CGFloat three[] = {1, 2, 3};
    CHECK([CIVector vectorWithX:1 Y:2].count == 2 && [CIVector vectorWithCGPoint:CGPointZero].count == 2 && [CIVector vectorWithCGRect:CGRectZero].count == 4 && [CIVector vectorWithValues:three count:3].count == 3);
    CHECK([NSValue valueWithCMTime:CMTimeMake(3, 4)].CMTimeValue.value == 3);

    // Core Image: a red picture with a blue square in its lower left corner, turned and drawn into a buffer
    CIImage *red = [[CIImage imageWithColor:[CIColor colorWithRed:1 green:0 blue:0]] imageByCroppingToRect:CGRectMake(0, 0, 5, 4)];
    CIImage *blue = [[CIImage imageWithColor:[CIColor colorWithRed:0 green:0 blue:1]] imageByCroppingToRect:CGRectMake(0, 0, 2, 2)];
    CIImage *both = [blue imageByCompositingOverImage:red];
    CHECK(CGRectEqualToRect(both.extent, CGRectMake(0, 0, 5, 4)));
    CIContext *context = [CIContext contextWithOptions:nil];
    uint8_t raw[16] = {0};
    [context render:[[CIImage imageWithColor:[CIColor colorWithRed:1 green:0.2 blue:0]] imageByCroppingToRect:CGRectMake(0, 0, 2, 2)] toBitmap:raw rowBytes:8 bounds:CGRectMake(0, 0, 2, 2) format:kCIFormatBGRA8 colorSpace:NULL];
    CHECK(raw[4] == 0 && raw[5] == 51 && raw[6] == 255 && raw[7] == 255);
    [context render:both toCVPixelBuffer:b];
    uint8_t *base = CVPixelBufferGetBaseAddress(b);
    size_t row = CVPixelBufferGetBytesPerRow(b);
    CHECK(is(base, 0, 0, 255, 255) && is(base + 3 * row, 255, 0, 0, 255) && is(base + 3 * row + 16, 0, 0, 255, 255));  // BGRA, first row on top
    // Where the lower left corner of the stored picture (last row, column 0) is seen, counted from the top left. EXIF's numbers say
    // on which sides row 0 and column 0 are seen: 5 is left and top, 6 right and top, 7 right and bottom, 8 left and bottom.
    CGPoint corner[9] = {[1] = {0, 3}, [2] = {4, 3}, [3] = {4, 0}, [4] = {0, 0}, [5] = {3, 0}, [6] = {0, 0}, [7] = {0, 4}, [8] = {3, 4}};
    for (int o = 1; o <= 8; o++) {
      CIImage *turned = [both imageByApplyingOrientation:o];
      CGSize size = o > 4 ? CGSizeMake(4, 5) : CGSizeMake(5, 4);
      CHECK(CGRectEqualToRect(turned.extent, (CGRect){{0, 0}, size}));
      CGImageRef image = [context createCGImage:turned fromRect:turned.extent];
      uint8_t px[5 * 5 * 4] = {0};
      CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
      CGContextRef c = CGBitmapContextCreate(px, size.width, size.height, 8, size.width * 4, rgb, kCGImageAlphaPremultipliedLast);
      CGContextDrawImage(c, (CGRect){{0, 0}, size}, image);
      CGContextRelease(c), CGColorSpaceRelease(rgb), CGImageRelease(image);
      CGPoint seen = corner[o];
      if (!is(px + (int)(seen.y * size.width + seen.x) * 4, 0, 0, 255, 255)) printf("orientation %d\n", o), failed++;
      else passed++;
    }
    CHECK([[CIDetector detectorOfType:CIDetectorTypeFace context:nil options:nil] featuresInImage:both].count == 0);

    // Filters
    void (^dot)(CIImage *, int, int, uint8_t *) = ^(CIImage *i, int x, int y, uint8_t *p) { [context render:i toBitmap:p rowBytes:4 bounds:CGRectMake(x, y, 1, 1) format:kCIFormatRGBA8 colorSpace:NULL]; };
    uint8_t p[4];
    CIImage *(^plain)(CGFloat, CGFloat, CGFloat, CGRect) = ^(CGFloat r, CGFloat g, CGFloat b, CGRect at) { return [[CIImage imageWithColor:[CIColor colorWithRed:r green:g blue:b]] imageByCroppingToRect:at]; };
    CIFilter *code = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    CHECK(!code.outputImage);
    [code setValue:[@"https://example.com" dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    CHECK(CGRectEqualToRect(code.outputImage.extent, CGRectMake(0, 0, 27, 27)));
    dot(code.outputImage, 0, 0, p); CHECK(p[0] == 255 && p[3] == 255);
    dot(code.outputImage, 1, 1, p); CHECK(p[0] == 0 && p[3] == 255);    // two corners below, two above, none at the lower right
    dot(code.outputImage, 25, 25, p); CHECK(p[0] == 0);
    dot(code.outputImage, 2, 24, p); CHECK(p[0] == 255);
    uint32_t bits[27 * 27];
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGContextRef pad = CGBitmapContextCreate(bits, 27, 27, 8, 27 * 4, rgb, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
    CGColorSpaceRelease(rgb);
    [[CIContext contextWithCGContext:pad options:nil] drawImage:code.outputImage inRect:CGRectMake(0, 0, 27, 27) fromRect:code.outputImage.extent];
    CGContextRelease(pad);
    CHECK((bits[0] & 0xffffff) == 0xffffff && (bits[27 + 1] & 0xffffff) == 0 && (bits[2 * 27 + 2] & 0xffffff) == 0xffffff);

    CGRect left = CGRectMake(0, 0, 20, 40), all = CGRectMake(0, 0, 40, 40);
    CIImage *edge = [plain(1, 1, 1, left) imageByCompositingOverImage:plain(0, 0, 0, all)];
    CIImage *soft = [[edge imageByClampingToExtent] imageByApplyingGaussianBlurWithSigma:3];
    dot([soft imageByCroppingToRect:all], 0, 0, p); CHECK(p[0] == 255 && p[3] == 255);
    dot(soft, 19, 20, p); int before = p[0]; dot(soft, 20, 20, p); CHECK(before > 188 && p[0] < 188 && before - p[0] < 25);  // half the light is 188
    CHECK(CGRectEqualToRect([edge imageByApplyingGaussianBlurWithSigma:2].extent, CGRectMake(-6, -6, 52, 52)));
    CIImage *(^named)(NSString *, CIImage *, NSDictionary *) = ^(NSString *n, CIImage *i, NSDictionary *v) { return [i imageByApplyingFilter:n withInputParameters:v]; };
    dot(named(@"CIBlendWithMask", plain(1, 0, 0, all), @{@"inputBackgroundImage": plain(0, 0, 1, all), @"inputMaskImage": edge}), 5, 5, p); CHECK(p[0] == 255 && p[2] == 0);
    dot(named(@"CIBlendWithMask", plain(1, 0, 0, all), @{@"inputBackgroundImage": plain(0, 0, 1, all), @"inputMaskImage": edge}), 30, 5, p); CHECK(p[0] == 0 && p[2] == 255);
    dot(named(@"CISourceAtopCompositing", plain(1, 0, 0, all), @{@"inputBackgroundImage": plain(0, 0, 1, left)}), 30, 5, p); CHECK(p[3] == 0);
    NSValue *aside = [NSValue valueWithCGAffineTransform:CGAffineTransformMakeTranslation(10, 0)];
    dot(named(@"CIAffineClamp", edge, @{}), 25, 5, p); CHECK(p[0] == 0);
    dot(named(@"CIAffineClamp", edge, @{@"inputTransform": aside}), 25, 5, p); CHECK(p[0] == 255);
    dot(named(@"CIColorMatrix", plain(1, 0, 0, all), @{@"inputRVector": [CIVector vectorWithX:0 Y:0 Z:0 W:0], @"inputGVector": [CIVector vectorWithX:1 Y:0 Z:0 W:0]}), 5, 5, p); CHECK(p[0] == 0 && p[1] == 255 && p[3] == 255);
    dot(named(@"CIColorControls", plain(1, 0, 0, all), @{@"inputSaturation": @0}), 5, 5, p); CHECK(p[0] == p[1] && p[1] == p[2] && p[0] > 120 && p[0] < 132);
    dot(named(@"CIMorphologyMaximum", edge, @{@"inputRadius": @2}), 21, 20, p); CHECK(p[0] == 255);
    dot(named(@"CIMorphologyMaximum", edge, @{@"inputRadius": @2}), 22, 20, p); CHECK(p[0] == 0);
    CHECK(CGRectEqualToRect(named(@"CILanczosScaleTransform", edge, @{@"inputScale": @0.5}).extent, CGRectMake(0, 0, 20, 20)));
    CVPixelBufferRelease(b);

    // Accelerate
    uint8_t in[4 * 4 * 4], out[4 * 4 * 4];
    for (int i = 0; i < 16; i++) in[i * 4] = i % 4 < 2 ? 0 : 200, in[i * 4 + 1] = 100, in[i * 4 + 2] = i * 10, in[i * 4 + 3] = 255;
    vImage_Buffer from = {in, 4, 4, 16}, to = {out, 4, 4, 16}, small = {out, 1, 2, 8};
    CHECK(!vImageScale_ARGB8888(&from, &small, NULL, 0) && is(out, 0, 100, 65, 255) && is(out + 4, 200, 100, 85, 255));
    CHECK(!vImageBoxConvolve_ARGB8888(&from, &to, NULL, 0, 0, 1, 3, NULL, kvImageEdgeExtend) && is(out, 0, 100, 3, 255) && is(out + 4, 67, 100, 10, 255));
    CHECK(vImageBoxConvolve_ARGB8888(&from, &to, NULL, 0, 0, 2, 2, NULL, kvImageEdgeExtend) == kvImageInvalidKernelSize);
    int16_t swap[16] = {0, 256, 0, 0, 256, 0, 0, 0, 0, 0, 128, 0, 0, 0, 0, 256};
    CHECK(!vImageMatrixMultiply_ARGB8888(&from, &to, swap, 256, NULL, NULL, 0) && is(out + 8, 100, 200, 10, 255));

    AVAudioSession *sound = AVAudioSession.sharedInstance;
    [sound setCategory:AVAudioSessionCategoryPlayAndRecord error:NULL];
    CHECK([sound.currentRoute.outputs[0].portType isEqual:AVAudioSessionPortBuiltInReceiver]);
    CHECK([sound overrideOutputAudioPort:AVAudioSessionPortOverrideSpeaker error:NULL] && [sound.currentRoute.outputs[0].portType isEqual:AVAudioSessionPortBuiltInSpeaker]);
    [sound overrideOutputAudioPort:AVAudioSessionPortOverrideNone error:NULL];
    [sound setCategory:AVAudioSessionCategorySoloAmbient error:NULL];
    Listener *listener = [Listener new];
    AVSpeechSynthesizer *voice = [AVSpeechSynthesizer new];
    voice.delegate = listener;
    AVSpeechUtterance *quick = [AVSpeechUtterance speechUtteranceWithString:@"hi"], *slow = [AVSpeechUtterance speechUtteranceWithString:@"This one is cut off before its end."];
    quick.voice = [AVSpeechSynthesisVoice voiceWithLanguage:@"en"];
    [voice speakUtterance:quick]; [voice speakUtterance:slow];
    CHECK(voice.isSpeaking && [quick.voice.language isEqual:@"en-US"]);
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.5]];
    CHECK([listener.log isEqual:@"start hi, end hi, start This one is cut off before its end., "]);
    CHECK([voice stopSpeakingAtBoundary:AVSpeechBoundaryImmediate] && !voice.isSpeaking);

    uint8_t grey[9] = {0, 0, 0, 0, 90, 0, 0, 0, 0}, grey2[9], wide[36] = {0};
    vImage_Buffer g = {grey, 3, 3, 3}, g2 = {grey2, 3, 3, 3}, chunky = {wide, 3, 3, 12};
    CHECK(!vImageBoxConvolve_Planar8(&g, &g2, NULL, 0, 0, 3, 3, 0, kvImageEdgeExtend) && grey2[0] == 10 && grey2[4] == 10);
    CHECK(!vImageMax_Planar8(&g, &g2, NULL, 0, 0, 1, 3, 0) && grey2[3] == 90 && grey2[5] == 90 && grey2[1] == 0);
    CHECK(!vImagePremultiplyData_Planar8(&g, &g, &g2, 0) && grey2[4] == 32);
    const vImage_Buffer *planes[2] = {&g, &g}; void *into[2] = {wide + 1, wide + 3};
    CHECK(!vImageConvert_PlanarToChunky8(planes, into, 2, 4, 3, 3, 12, 0) && wide[17] == 90 && wide[19] == 90 && wide[16] == 0);
    vImagePixelCount count[256], *counts[4] = {NULL, count, NULL, NULL};
    CHECK(!vImageHistogramCalculation_ARGB8888(&chunky, counts, 0) && count[90] == 1 && count[0] == 8);
    uint8_t bgra[4] = {255, 0, 132, 7}, bgra2[4]; uint16_t packed = 0;
    vImage_Buffer b1 = {bgra, 1, 1, 4}, b2 = {bgra2, 1, 1, 4}, b16 = {&packed, 1, 1, 2};
    CHECK(!vImageConvert_BGRA8888toRGB565(&b1, &b16, 0) && packed == (16 << 11 | 31) && !vImageConvert_RGB565toBGRA8888(200, &b16, &b2, 0) && bgra2[0] == 255 && bgra2[1] == 0 && bgra2[2] == 132 && bgra2[3] == 200);
    vImage_Buffer made;
    CHECK(!vImageBuffer_Init(&made, 5, 7, 32, 0) && made.rowBytes >= 28 && made.height == 5 && made.width == 7);
    free(made.data);

    float re[8], im[8], loud[8];
    DSPSplitComplex z = {re, im};
    DSPComplex wave[8];
    for (int i = 0; i < 16; i++) ((float *)wave)[i] = 1 + cosf(2 * M_PI * 3 * i / 16) + (i % 2 ? -0.5 : 0.5);
    vDSP_ctoz(wave, 2, &z, 1, 8);
    FFTSetup fft = vDSP_create_fftsetup(5, kFFTRadix2);
    vDSP_fft_zrip(fft, &z, 1, 4, kFFTDirection_Forward);
    vDSP_zvabs(&z, 1, loud, 1, 8);
    CHECK(fabsf(re[0] - 32) < 1e-3 && fabsf(im[0] - 16) < 1e-3 && fabsf(loud[3] - 16) < 1e-3 && loud[2] < 1e-3 && loud[5] < 1e-3);
    vDSP_fft_zrip(fft, &z, 1, 4, kFFTDirection_Inverse);
    CHECK(fabsf(re[0] / 32 - wave[0].real) < 1e-4 && fabsf(im[7] / 32 - wave[7].imag) < 1e-4);
    vDSP_destroy_fftsetup(fft);
    vDSP_hann_window(re, 8, vDSP_HANN_DENORM);
    CHECK(re[0] == 0 && fabsf(re[4] - 1) < 1e-6 && fabsf(re[2] - 0.5) < 1e-6);
    const float five = 5, two[4] = {1, 2, 3, 4}, turn[4] = {0, 1, 1, 0};
    vDSP_vfill(&five, im, 1, 8);
    vDSP_vsub(two, 1, im, 2, loud, 1, 4);
    vDSP_mmul(two, 1, turn, 1, re, 1, 2, 2, 2);
    CHECK(im[7] == 5 && loud[0] == 4 && loud[3] == 1 && re[0] == 2 && re[1] == 1 && re[2] == 4 && re[3] == 3);
    vDSP_rmsqv(im, 1, re, 8), vDSP_maxmgv(loud, 1, re + 1, 4);
    CHECK(re[0] == 5 && re[1] == 4);

    uint8_t half[4] = {128, 100, 50, 0}, back[4];
    vImage_Buffer px = {half, 1, 1, 4}, px2 = {back, 1, 1, 4};
    CHECK(!vImagePremultiplyData_ARGB8888(&px, &px2, 0) && is(back, 128, 50, 25, 0) && !vImageUnpremultiplyData_ARGB8888(&px2, &px2, 0) && is(back, 128, 100, 50, 0));
    // Colors survive the way to video and back, in both ranges. A row of 3 leaves a color for the odd pixel.
    vImage_YpCbCrPixelRange ranges[2] = {{0, 128, 255, 255, 255, 1, 255, 0}, {16, 128, 235, 240, 235, 16, 240, 16}};
    for (int i = 0; i < 2; i++) {
      uint8_t argb[2 * 3 * 4], again[2 * 3 * 4], y[6], c[4], u[2], v[2];
      for (int k = 0; k < 6; k++) memcpy(argb + k * 4, k % 3 == 2 ? (uint8_t[]){255, 255, 255, 255} : (uint8_t[]){255, 200, 30, 90}, 4);
      vImage_Buffer a = {argb, 2, 3, 12}, b2 = {again, 2, 3, 12}, yb = {y, 2, 3, 3}, cb = {c, 1, 2, 4}, ub = {u, 1, 2, 2}, vb = {v, 1, 2, 2};
      vImage_ARGBToYpCbCr to = {0};
      vImage_YpCbCrToARGB fro = {0};
      vImageConvert_ARGBToYpCbCr_GenerateConversion(kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2, &ranges[i], &to, kvImageARGB8888, kvImage420Yp8_CbCr8, 0);
      vImageConvert_YpCbCrToARGB_GenerateConversion(kvImage_YpCbCrToARGBMatrix_ITU_R_709_2, &ranges[i], &fro, kvImage420Yp8_CbCr8, kvImageARGB8888, 0);
      CHECK(!vImageConvert_ARGB8888To420Yp8_CbCr8(&a, &yb, &cb, &to, NULL, 0) && !vImageConvert_420Yp8_CbCr8ToARGB8888(&yb, &cb, &b2, &fro, NULL, 255, 0) && is(again, 255, 200, 30, 90) && is(again + 20, 255, 255, 255, 255));
      CHECK(y[2] == (i ? 235 : 255) && c[2] == 128 && c[3] == 128);
      CHECK(!vImageConvert_ARGB8888To420Yp8_Cb8_Cr8(&a, &yb, &ub, &vb, &to, NULL, 0) && u[0] == c[0] && v[0] == c[1]);
    }

    // No camera, no photos, no motion
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    __block BOOL said = YES;
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) { said = granted, dispatch_semaphore_signal(done); }];
    CHECK(wait(done) && !said && ![AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo]);
    AVAssetExportSession *e = [AVAssetExportSession exportSessionWithAsset:[AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:@"/none.mp4"] options:nil] presetName:AVAssetExportPresetPassthrough];
    [e exportAsynchronouslyWithCompletionHandler:^{ dispatch_semaphore_signal(done); }];
    CHECK(wait(done) && e.status == AVAssetExportSessionStatusFailed && e.error.code == AVErrorUnknown);
    AVMutableComposition *movie = [AVMutableComposition composition];
    AVMutableCompositionTrack *track = [movie addMutableTrackWithMediaType:AVMediaTypeVideo preferredTrackID:kCMPersistentTrackID_Invalid];
    CHECK([track insertTimeRange:CMTimeRangeMake(kCMTimeZero, CMTimeMake(2, 1)) ofTrack:track atTime:CMTimeMake(1, 1) error:nil] && CMTimeGetSeconds(movie.duration) == 3 && track.segments.count == 1);
    AVMutableVideoComposition *v = [AVMutableVideoComposition videoComposition];
    v.renderSize = CGSizeMake(3, 2);
    CHECK([(AVVideoComposition *)[v copy] renderSize].width == 3);
    CHECK(CGRectEqualToRect(AVMakeRectWithAspectRatioInsideRect(CGSizeMake(2, 1), CGRectMake(0, 0, 10, 10)), CGRectMake(0, 2.5, 10, 5)));
    // The photo library: a folder, here an empty one that the app fills
    {
    char temporary[] = "/tmp/photos-XXXXXX";
    setenv("SIM_PHOTOS", mkdtemp(temporary), 1);
    CHECK(![PHAsset fetchAssetsWithOptions:nil].count && ![PHAsset fetchAssetsWithOptions:nil].firstObject);
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(80, 40), YES, 1);
    [UIColor.redColor setFill], UIRectFill(CGRectMake(0, 0, 80, 40));
    UIImage *red = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    PHFetchResult *empty = [PHAsset fetchAssetsWithOptions:nil];
    __block NSString *made;
    [PHPhotoLibrary.sharedPhotoLibrary performChanges:^{ made = [PHAssetChangeRequest creationRequestForAssetFromImage:red].placeholderForCreatedAsset.localIdentifier; } completionHandler:^(BOOL ok, NSError *error) { said = ok && !error, dispatch_semaphore_signal(done); }];
    CHECK(wait(done) && said);
    [NSFileManager.defaultManager createDirectoryAtPath:[@(temporary) stringByAppendingPathComponent:@"Trip"] withIntermediateDirectories:YES attributes:nil error:NULL];
    [UIImagePNGRepresentation(red) writeToFile:[@(temporary) stringByAppendingPathComponent:@"Trip/a.png"] atomically:YES];
    PHFetchResult<PHAsset *> *all = [PHAsset fetchAssetsWithMediaType:PHAssetMediaTypeImage options:nil], *trip;
    CHECK(all.count == 2 && [PHAsset fetchAssetsWithMediaType:PHAssetMediaTypeVideo options:nil].count == 0);
    PHAsset *first = [PHAsset fetchAssetsWithLocalIdentifiers:@[made] options:nil].firstObject;
    CHECK([first.localIdentifier isEqual:made] && first.pixelWidth == 80 && first.pixelHeight == 40 && first.creationDate);
    PHFetchResult<PHAssetCollection *> *albums = [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum subtype:PHAssetCollectionSubtypeAny options:nil];
    CHECK(albums.count == 1 && [albums[0].localizedTitle isEqual:@"Trip"] && (trip = [PHAsset fetchAssetsInAssetCollection:albums[0] options:nil]).count == 1 && [trip[0].localIdentifier isEqual:@"Trip/a.png"]);
    CHECK([PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeSmartAlbum subtype:PHAssetCollectionSubtypeSmartAlbumUserLibrary options:nil].firstObject.estimatedAssetCount == 2);
    PHImageRequestOptions *now = [PHImageRequestOptions new];
    now.synchronous = YES;
    __block CGSize small = CGSizeZero, large = CGSizeZero;
    [PHImageManager.defaultManager requestImageForAsset:first targetSize:CGSizeMake(20, 20) contentMode:PHImageContentModeAspectFit options:now resultHandler:^(UIImage *i, NSDictionary *info) { small = i.size; }];
    [PHImageManager.defaultManager requestImageForAsset:first targetSize:PHImageManagerMaximumSize contentMode:PHImageContentModeAspectFit options:now resultHandler:^(UIImage *i, NSDictionary *info) { large = i.size; }];
    CHECK(CGSizeEqualToSize(small, CGSizeMake(20, 10)) && CGSizeEqualToSize(large, CGSizeMake(80, 40)));
    __block NSString *kind;
    [PHImageManager.defaultManager requestImageDataAndOrientationForAsset:first options:now resultHandler:^(NSData *d, NSString *t, uint32_t turn, NSDictionary *info) { kind = d.length && turn == 1 ? t : nil; }];
    CHECK([kind isEqual:@"public.png"]);
    // The same pictures through the older AssetsLibrary
    ALAssetsLibrary *older = [ALAssetsLibrary new];
    NSMutableArray *names = [NSMutableArray array];
    __block NSInteger counted = 0, ends = 0;
    __block NSURL *url;
    __block ALAsset *found;
    __block BOOL ready = NO;
    [older enumerateGroupsWithTypes:ALAssetsGroupAll usingBlock:^(ALAssetsGroup *group, BOOL *stop) {
      if (!group) { ready = YES; return; }
      [group setAssetsFilter:ALAssetsFilter.allPhotos];
      [names addObject:[group valueForProperty:ALAssetsGroupPropertyName]];
      [group enumerateAssetsUsingBlock:^(ALAsset *a, NSUInteger i, BOOL *s) { if (a) counted++, url = [a valueForProperty:ALAssetPropertyAssetURL]; else ends++; }];
    } failureBlock:nil];
    for (int i = 0; i < 100 && !ready; i++) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.02]];
    CHECK(([names isEqual:@[@"Camera Roll", @"Trip"]]) && counted == 3 && ends == 2);
    [older assetForURL:url resultBlock:^(ALAsset *a) { found = a; } failureBlock:nil];
    for (int i = 0; i < 100 && !found; i++) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.02]];
    CHECK(CGImageGetWidth(found.defaultRepresentation.fullResolutionImage) == 80 && CGImageGetWidth(found.thumbnail) && [found.defaultRepresentation.UTI isEqual:@"public.png"] && found.defaultRepresentation.size > 0);
    PHFetchResultChangeDetails *news = [[PHChange new] changeDetailsForFetchResult:empty];
    CHECK(news.insertedIndexes.count == 2 && !news.removedIndexes.count && news.fetchResultAfterChanges.count == 2);
    CHECK([PHPhotoLibrary.sharedPhotoLibrary performChangesAndWait:^{ [PHAssetChangeRequest deleteAssets:(id)all]; } error:NULL] && ![PHAsset fetchAssetsWithOptions:nil].count);
    [NSFileManager.defaultManager removeItemAtPath:@(temporary) error:NULL];
    }
    CHECK(![CMMotionManager new].deviceMotionAvailable);

    // Types, and what SIMFoundation adds
    CHECK([[UTType typeWithFilenameExtension:@"JPG"] isEqual:UTTypeJPEG] && [UTTypeHEIC conformsToType:UTTypeImage] && ![UTTypeMP3 conformsToType:UTTypeImage]);
    NSString *text = @"See https://example.com/a?b=1. Or www.example.org, or call +1 (555) 010-9999 before 10:30.";
    NSArray<NSTextCheckingResult *> *found = [[NSDataDetector dataDetectorWithTypes:NSTextCheckingTypeLink | NSTextCheckingTypePhoneNumber error:nil] matchesInString:text options:0 range:NSMakeRange(0, text.length)];
    CHECK(found.count == 3 && [found[0].URL.absoluteString isEqual:@"https://example.com/a?b=1"] && [[text substringWithRange:found[1].range] isEqual:@"www.example.org"] && [found.lastObject.phoneNumber isEqual:@"+1 (555) 010-9999"]);
    NSString *escaped = CFBridgingRelease(CFURLCreateStringByAddingPercentEscapes(NULL, CFSTR("a b&é/"), NULL, CFSTR("&"), kCFStringEncodingUTF8));
    CHECK([escaped isEqual:@"a%20b%26%C3%A9/"]);
    CHECK([CFBridgingRelease(CFURLCreateStringByReplacingPercentEscapesUsingEncoding(NULL, (__bridge CFStringRef)escaped, CFSTR(""), kCFStringEncodingUTF8)) isEqual:@"a b&é/"]);
    NSMutableString *words = [NSMutableString stringWithString:@"Žluťoučký Привет"];
    CHECK(CFStringTransform((__bridge CFMutableStringRef)words, NULL, kCFStringTransformToLatin, false) && CFStringTransform((__bridge CFMutableStringRef)words, NULL, kCFStringTransformStripCombiningMarks, false) && [words isEqual:@"Zlutoucky Privet"]);
    NSString *(^split)(NSString *, CFRange, CFOptionFlags) = ^(NSString *text, CFRange range, CFOptionFlags unit) {
      CFStringTokenizerRef t = CFStringTokenizerCreate(kCFAllocatorDefault, (__bridge CFStringRef)text, range, unit, CFLocaleCopyCurrent());
      NSMutableArray *parts = [NSMutableArray array];
      while (CFStringTokenizerAdvanceToNextToken(t) != kCFStringTokenizerTokenNone) {
        CFRange r = CFStringTokenizerGetCurrentTokenRange(t);
        [parts addObject:[text substringWithRange:NSMakeRange(r.location, r.length)]];
      }
      CFRelease(t);
      return [parts componentsJoinedByString:@"|"];
    };
    CHECK([split(@"Hello, wörld! It's 3.5 km", CFRangeMake(0, 25), kCFStringTokenizerUnitWord) isEqual:@"Hello|wörld|It's|3.5|km"]);
    CHECK([split(@"xx one two", CFRangeMake(3, 7), kCFStringTokenizerUnitWord) isEqual:@"one|two"] && [split(@"", CFRangeMake(0, 0), kCFStringTokenizerUnitWord) isEqual:@""]);
    CHECK([split(@"One. Two.", CFRangeMake(0, 9), kCFStringTokenizerUnitSentence) isEqual:@"One. |Two."] && [split(@"a\nb", CFRangeMake(0, 3), kCFStringTokenizerUnitParagraph) isEqual:@"a\n|b"]);
    CFStringTokenizerRef tokens = CFStringTokenizerCreate(NULL, CFSTR("say Привет"), CFRangeMake(0, 10), kCFStringTokenizerUnitWord, NULL);
    CHECK(CFStringTokenizerGoToTokenAtIndex(tokens, 6) != kCFStringTokenizerTokenNone && CFStringTokenizerGetCurrentTokenRange(tokens).location == 4 && [CFBridgingRelease(CFStringTokenizerCopyCurrentTokenAttribute(tokens, kCFStringTokenizerAttributeLatinTranscription)) isEqual:@"Privet"]);
    CFRelease(tokens);
    CHECK(CFBundleGetMainBundle() && !CFBundleGetBundleWithIdentifier(CFSTR("com.example.none")) && !strcmp(CFStringGetCStringPtr(CFSTR("héllo"), kCFStringEncodingUTF8), "héllo") && !CFStringGetCStringPtr(CFSTR("héllo"), kCFStringEncodingASCII));
    // A ring buffer: the same memory twice in a row
    vm_address_t ring = 0, second;
    vm_size_t page = round_page(1);
    CHECK(!vm_allocate(mach_task_self(), &ring, page * 2, VM_FLAGS_ANYWHERE) && !vm_deallocate(mach_task_self(), second = ring + page, page));
    CHECK(!vm_remap(mach_task_self(), &second, page, 0, 0, mach_task_self(), ring, 0, NULL, NULL, VM_INHERIT_DEFAULT) && second == ring + page);
    ((char *)ring)[page + 5] = 'x';
    CHECK(((char *)ring)[5] == 'x');
    NSURL *self_ = [NSURL fileURLWithPath:@"/proc/self/exe"];
    CHECK([[NSURL URLByResolvingBookmarkData:[self_ bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:nil] options:0 relativeToURL:nil bookmarkDataIsStale:NULL error:nil].path isEqual:@"/proc/self/exe"]);
    NSError *error = nil;
    CHECK(![NSData dataWithContentsOfFile:@"/none" options:NSDataReadingMappedIfSafe error:&error] && error);
    // Audio: a WAVE file written and read back, then converted to 16 kHz mono
    AVAudioFormat *stereo = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:48000 channels:2], *mono = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatInt16 sampleRate:16000 channels:1 interleaved:YES];
    CHECK(stereo.standard && !stereo.interleaved && mono.streamDescription->mBytesPerFrame == 2 && ![stereo isEqual:mono] && [[[AVAudioFormat alloc] initWithSettings:mono.settings] isEqual:mono]);
    AVAudioPCMBuffer *tone = [[AVAudioPCMBuffer alloc] initWithPCMFormat:stereo frameCapacity:4800];
    tone.frameLength = 4800;
    for (int i = 0; i < 4800; i++) tone.floatChannelData[0][i] = 0.5 * sin(i * 2 * M_PI * 440 / 48000), tone.floatChannelData[1][i] = 0;
    CHECK(tone.audioBufferList->mNumberBuffers == 2 && tone.audioBufferList->mBuffers[1].mDataByteSize == 19200 && !tone.int16ChannelData);
    NSURL *wav = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"tone-%d.wav", getpid()]]];
    @autoreleasepool {
      AVAudioFile *out = [[AVAudioFile alloc] initForWriting:wav settings:@{ AVFormatIDKey: @(kAudioFormatLinearPCM), AVSampleRateKey: @48000, AVNumberOfChannelsKey: @2, AVLinearPCMBitDepthKey: @16 } error:NULL];
      CHECK([out writeFromBuffer:tone error:NULL] && [out writeFromBuffer:tone error:NULL] && out.length == 9600);
    }
    AVAudioFile *whole = [[AVAudioFile alloc] initForReading:wav error:NULL];
    CHECK(whole.length == 9600 && whole.fileFormat.streamDescription->mBitsPerChannel == 16 && [whole.processingFormat isEqual:stereo]);
    AVAudioConverter *convert = [[AVAudioConverter alloc] initFromFormat:stereo toFormat:mono];
    convert.downmix = YES;
    AVAudioPCMBuffer *piece = [[AVAudioPCMBuffer alloc] initWithPCMFormat:stereo frameCapacity:1000], *converted = [[AVAudioPCMBuffer alloc] initWithPCMFormat:mono frameCapacity:700];
    NSUInteger frames = 0; double worst = 0; AVAudioConverterOutputStatus state;
    while ((state = [convert convertToBuffer:converted error:NULL withInputFromBlock:^AVAudioBuffer *(AVAudioPacketCount n, AVAudioConverterInputStatus *s) {
      if (whole.framePosition >= whole.length) { *s = AVAudioConverterInputStatus_EndOfStream; return nil; }
      [whole readIntoBuffer:piece error:NULL]; *s = AVAudioConverterInputStatus_HaveData; return piece;
    }]) == AVAudioConverterOutputStatus_HaveData)
      for (UInt32 i = 0; i < converted.frameLength; i++, frames++) worst = fmax(worst, fabs(converted.int16ChannelData[0][i] / 32768.0 - 0.25 * sin((frames * 3 % 4800) * 2 * M_PI * 440 / 48000)));
    CHECK(state == AVAudioConverterOutputStatus_EndOfStream && frames == 3200 && worst < 0.001);
    CHECK(![whole readIntoBuffer:piece error:&error] && error);
    AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithContentsOfURL:wav error:NULL];
    CHECK(fabs(player.duration - 0.2) < 1e-6 && [player play] && player.playing);
    AVAudioEngine *engine = [AVAudioEngine new]; AVAudioPlayerNode *node = [AVAudioPlayerNode new];
    [engine attachNode:node]; [engine connect:node to:engine.mainMixerNode format:nil];
    __block _Atomic int played = 0;
    [node scheduleFile:whole atTime:nil completionHandler:^{ played++; }]; [node scheduleBuffer:tone completionHandler:^{ played++; }];
    CHECK([engine startAndReturnError:NULL] && engine.running && node.engine == engine);
    [node play];
    for (NSDate *end = [NSDate dateWithTimeIntervalSinceNow:2]; (player.playing || played < 2) && end.timeIntervalSinceNow > 0;) [NSRunLoop.currentRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
    CHECK(!player.playing && played == 2);
    CHECK(![[AVAudioFile alloc] initForReading:self_ error:&error] && error.code == 1954115647);
    [NSFileManager.defaultManager removeItemAtURL:wav error:NULL];
    // Core Media: clocks, bytes, and pictures that show when their time comes
    CMTime third = CMTimeMake(1, 3);
    CHECK(CMTimeConvertScale(third, 10, kCMTimeRoundingMethod_Default).value == 3 && CMTimeConvertScale(third, 10, kCMTimeRoundingMethod_RoundAwayFromZero).value == 4 && CMTimeConvertScale(CMTimeMake(-1, 2), 1, kCMTimeRoundingMethod_Default).value == -1);
    CMTimebaseRef ticking = NULL;
    CMTimebaseCreateWithSourceClock(NULL, CMClockGetHostTimeClock(), &ticking);
    CMTimebaseSetTime(ticking, CMTimeMake(5, 1));
    usleep(20000);
    CMClockRef output = NULL; CHECK(CMAudioClockCreate(NULL, &output) == noErr && output); CFRelease(output);
    CMTimebaseRef above = NULL; CMTimebaseCreateWithSourceTimebase(NULL, ticking, &above);
    CFTypeRef ofTicking = CMTimebaseCopySource(ticking), ofAbove = CMTimebaseCopySource(above);
    CHECK(ofTicking == CMClockGetHostTimeClock() && ofAbove == ticking);
    CHECK(!CMTimebaseCopySourceTimebase(ticking) && !CMTimebaseCopySourceClock(above));
    CMClockRef last = CMTimebaseCopyUltimateSourceClock(above); CHECK(last == CMClockGetHostTimeClock());
    CFRelease(ofTicking), CFRelease(ofAbove), CFRelease(last), CFRelease(above);
    CHECK(CMTimebaseGetRate(ticking) == 0 && CMTimeGetSeconds(CMTimebaseGetTime(ticking)) == 5);
    CMTimebaseSetRate(ticking, 2);
    usleep(50000);
    double went = CMTimeGetSeconds(CMTimebaseGetTime(ticking)) - 5;
    CHECK(went >= 0.1 && went < 0.6);
    CMTimebaseSetRate(ticking, 0);
    CMBlockBufferRef bytes = NULL; char *memory = malloc(8), copy[4], *inside;
    memcpy(memory, "abcdefgh", 8);
    CHECK(!CMBlockBufferCreateWithMemoryBlock(NULL, memory, 8, NULL, NULL, 2, 6, 0, &bytes) && CMBlockBufferGetDataLength(bytes) == 6);
    CHECK(!CMBlockBufferCopyDataBytes(bytes, 1, 4, copy) && !memcmp(copy, "defg", 4) && CMBlockBufferCopyDataBytes(bytes, 4, 4, copy) == kCMBlockBufferBadLengthParameterErr);
    CHECK(!CMBlockBufferGetDataPointer(bytes, 0, NULL, NULL, &inside) && inside == memory + 2);
    CMBlockBufferRef part = NULL;
    CHECK(!CMBlockBufferCreateWithBufferReference(NULL, bytes, 1, 3, 0, &part) && CMBlockBufferGetDataLength(part) == 3 && !CMBlockBufferCopyDataBytes(part, 0, 3, copy) && !memcmp(copy, "def", 3));
    CHECK(CMBlockBufferCreateWithBufferReference(NULL, bytes, 4, 3, 0, &part) == kCMBlockBufferBadLengthParameterErr);
    CMAudioFormatDescriptionRef heard = NULL; CMSampleBufferRef samples_ = NULL, twin = NULL;
    CMAudioFormatDescriptionCreate(NULL, mono.streamDescription, 0, NULL, 0, NULL, NULL, &heard);
    CHECK(!CMAudioSampleBufferCreateReadyWithPacketDescriptions(NULL, bytes, heard, 3, CMTimeMake(1, 2), NULL, &samples_) && CMSampleBufferGetNumSamples(samples_) == 3 && CMSampleBufferGetDataBuffer(samples_) == bytes);
    CHECK(CMFormatDescriptionGetMediaType(heard) == kCMMediaType_Audio && CMTimeCompare(CMSampleBufferGetDuration(samples_), CMTimeMake(3, 16000)) == 0 && CMSampleBufferGetSampleSize(samples_, 2) == 2);
    CMSetAttachment(samples_, kCMSampleBufferAttachmentKey_DrainAfterDecoding, kCFBooleanTrue, kCMAttachmentMode_ShouldPropagate);
    CMAttachmentMode mode = 0;
    CHECK(!CMSampleBufferCreateCopy(NULL, samples_, &twin) && CMGetAttachment(twin, kCMSampleBufferAttachmentKey_DrainAfterDecoding, &mode) == kCFBooleanTrue && mode == 1);
    CMRemoveAttachment(samples_, kCMSampleBufferAttachmentKey_DrainAfterDecoding);
    CHECK(!CMGetAttachment(samples_, kCMSampleBufferAttachmentKey_DrainAfterDecoding, NULL));
    CFRelease(twin); CFRelease(samples_); CFRelease(heard); CFRelease(bytes);
    CVPixelBufferRef pixels = NULL; CMVideoFormatDescriptionRef shape = NULL;
    CVPixelBufferCreate(NULL, 4, 4, kCVPixelFormatType_32BGRA, NULL, &pixels);
    CMVideoFormatDescriptionCreateForImageBuffer(NULL, pixels, &shape);
    AVSampleBufferDisplayLayer *screen = [AVSampleBufferDisplayLayer new];
    AVSampleBufferRenderSynchronizer *sync = [AVSampleBufferRenderSynchronizer new];
    [sync addRenderer:screen.sampleBufferRenderer];
    __block int given = 0;
    [screen.sampleBufferRenderer requestMediaDataWhenReadyOnQueue:dispatch_get_main_queue() usingBlock:^{
      while (screen.readyForMoreMediaData && given < 40) {
        CMSampleTimingInfo t = {CMTimeMake(1, 20), CMTimeMake(2 + given++, 20), kCMTimeInvalid}; CMSampleBufferRef b = NULL;
        CMSampleBufferCreateReadyWithImageBuffer(NULL, pixels, shape, &t, &b); [screen enqueueSampleBuffer:b]; CFRelease(b);
      }
    }];
    void (^wait)(double) = ^(double s) { for (NSDate *end = [NSDate dateWithTimeIntervalSinceNow:s]; end.timeIntervalSinceNow > 0;) [NSRunLoop.currentRunLoop runMode:NSDefaultRunLoopMode beforeDate:end]; };
    wait(0.15);
    CHECK(given == 12 && !screen.contents);
    [sync setRate:1 time:kCMTimeZero];
    wait(0.4);
    CHECK(screen.contents && given > 12 && given < 40);
    {  // Sound of a renderer is heard at its pitch while the synchronizer runs, and not after.
      Ear();
      AVSampleBufferAudioRenderer *speaker = [AVSampleBufferAudioRenderer new]; AVSampleBufferRenderSynchronizer *beat = [AVSampleBufferRenderSynchronizer new];
      [beat addRenderer:speaker];
      AudioStreamBasicDescription d = {44100, kAudioFormatLinearPCM, kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, 2, 1, 2, 1, 16, 0};
      CMAudioFormatDescriptionRef tone = NULL; CMAudioFormatDescriptionCreate(NULL, &d, 0, NULL, 0, NULL, NULL, &tone);
      for (int part = 0; part < 10; part++) {
        int16_t wave[4410]; for (int i = 0; i < 4410; i++) wave[i] = 8000 * sin(2 * M_PI * 500 * (part * 4410 + i) / 44100);
        CMBlockBufferRef block = NULL; CMSampleBufferRef b = NULL; CMSampleTimingInfo t = {CMTimeMake(1, 44100), CMTimeMake(part * 4410, 44100), kCMTimeInvalid}; const size_t size = 2;
        CMBlockBufferCreateWithMemoryBlock(NULL, NULL, sizeof wave, NULL, NULL, 0, sizeof wave, 0, &block);
        CMBlockBufferReplaceDataBytes(wave, block, 0, sizeof wave);
        CMSampleBufferCreateReady(NULL, block, tone, 4410, 1, &t, 1, &size, &b);
        [speaker enqueueSampleBuffer:b]; CFRelease(b); CFRelease(block);
      }
      wait(0.2);
      CHECK(earLoud == 0);
      [beat setRate:1 time:kCMTimeZero]; wait(0.5); beat.rate = 0; wait(0.1);
      const long loud = earLoud, turns = earTurns;
      CHECK(loud > 48000 * 0.35 && loud < 48000 * 0.65);
      CHECK(fabs(turns / (loud / 48000.0) - 500) < 25);
      wait(0.2);
      CHECK(earLoud == loud);
      // Silence as unsigned numbers, and a quiet sound with its bytes the other way round, which would be loud if read as they stand
      [beat setRate:0 time:kCMTimeZero]; [speaker flush];
      const long before = earLoud;
      for (int kind = 0; kind < 2; kind++) {
        AudioStreamBasicDescription odd = {44100, kAudioFormatLinearPCM, kAudioFormatFlagIsPacked | (kind ? kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsBigEndian : 0), 2, 1, 2, 1, 16, 0};
        CMAudioFormatDescriptionRef format = NULL; CMAudioFormatDescriptionCreate(NULL, &odd, 0, NULL, 0, NULL, NULL, &format);
        uint16_t wave[8820]; for (int i = 0; i < 8820; i++) wave[i] = kind ? __builtin_bswap16(i % 2) : 0x8000;
        CMBlockBufferRef block = NULL; CMSampleBufferRef b = NULL; CMSampleTimingInfo t = {CMTimeMake(1, 44100), CMTimeMake(kind * 8820, 44100), kCMTimeInvalid}; const size_t size = 2;
        CMBlockBufferCreateWithMemoryBlock(NULL, NULL, sizeof wave, NULL, NULL, 0, sizeof wave, 0, &block);
        CMBlockBufferReplaceDataBytes(wave, block, 0, sizeof wave);
        CMSampleBufferCreateReady(NULL, block, format, 8820, 1, &t, 1, &size, &b);
        [speaker enqueueSampleBuffer:b]; CFRelease(b); CFRelease(block); CFRelease(format);
      }
      [beat setRate:1 time:kCMTimeZero]; wait(0.5); beat.rate = 0; wait(0.1);
      CHECK(earLoud < before + 5);  // the listener counts the end of the tone before as one more
      CFRelease(tone);
    }
    for (int kind = 0; kind < 2; kind++) {  // Brightness and color in planes become a picture: pure red in Rec. 601 and 709.
      CVPixelBufferRef planes = NULL; CGImageRef image = NULL; uint8_t dot[4] = {0};
      CVPixelBufferCreate(NULL, 6, 4, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, NULL, &planes);
      if (kind) CVBufferSetAttachment(planes, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2, kCVAttachmentMode_ShouldPropagate);
      CVPixelBufferLockBaseAddress(planes, 0);
      memset(CVPixelBufferGetBaseAddressOfPlane(planes, 0), kind ? 63 : 81, CVPixelBufferGetBytesPerRowOfPlane(planes, 0) * 4);
      uint8_t *c = CVPixelBufferGetBaseAddressOfPlane(planes, 1);
      for (size_t i = 0; i < CVPixelBufferGetBytesPerRowOfPlane(planes, 1) * 2; i += 2) c[i] = kind ? 102 : 90, c[i + 1] = 240;
      CVPixelBufferUnlockBaseAddress(planes, 0);
      CHECK(!VTCreateCGImageFromCVPixelBuffer(planes, NULL, &image) && CGImageGetWidth(image) == 6 && CGImageGetHeight(image) == 4);
      CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
      CGContextRef into = CGBitmapContextCreate(dot, 1, 1, 8, 4, rgb, kCGImageAlphaPremultipliedLast);
      CGContextDrawImage(into, CGRectMake(0, 0, 1, 1), image);
      CHECK(dot[0] > 250 && dot[1] < 5 && dot[2] < 5 && dot[3] == 255);
      CGContextRelease(into); CGColorSpaceRelease(rgb); CGImageRelease(image); CVPixelBufferRelease(planes);
    }
    {  // Compressed samples, here JPEGs, are decoded for a layer and by a session.
    UIImage *red = [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(32, 16)] imageWithActions:^(UIGraphicsImageRendererContext *c) { [UIColor.redColor setFill]; UIRectFill(CGRectMake(0, 0, 32, 16)); }];
    NSData *jpeg = UIImageJPEGRepresentation(red, 1);
    const int wide = (int)CGImageGetWidth(red.CGImage), high = (int)CGImageGetHeight(red.CGImage);
    CMVideoFormatDescriptionRef pressed = NULL; CMBlockBufferRef packed = NULL; CMSampleBufferRef squeezed = NULL; VTDecompressionSessionRef session = NULL;
    CMVideoFormatDescriptionCreate(NULL, kCMVideoCodecType_JPEG, wide, high, NULL, &pressed);
    CMBlockBufferCreateWithMemoryBlock(NULL, NULL, jpeg.length, NULL, NULL, 0, jpeg.length, 0, &packed);
    CMBlockBufferReplaceDataBytes(jpeg.bytes, packed, 0, jpeg.length);
    CMSampleTimingInfo soon = {CMTimeMake(1, 20), CMTimeMake(7, 20), kCMTimeInvalid}; size_t all = jpeg.length;
    CHECK(!CMSampleBufferCreateReady(NULL, packed, pressed, 1, 1, &soon, 1, &all, &squeezed));
    NSDictionary *bgra = @{(__bridge id)kCVPixelBufferPixelFormatTypeKey : @(kCVPixelFormatType_32BGRA)};
    if (!VTDecompressionSessionCreate(NULL, pressed, NULL, (__bridge CFDictionaryRef)bgra, NULL, &session)) {
      __block int got = 0;
      VTDecompressionSessionDecodeFrameWithOutputHandler(session, squeezed, 0, NULL, ^(OSStatus r, VTDecodeInfoFlags f, CVImageBufferRef i, CMTime at, CMTime length) {
        CVPixelBufferLockBaseAddress(i, 0);
        const uint8_t *p = CVPixelBufferGetBaseAddress(i);
        got = !r && CVPixelBufferGetWidth(i) == wide && p[2] > 240 && p[1] < 16 && p[0] < 16 && CMTimeCompare(at, CMTimeMake(7, 20)) == 0;
        CVPixelBufferUnlockBaseAddress(i, 0);
      });
      CHECK(VTDecompressionSessionFinishDelayedFrames(session) == noErr && got && VTDecompressionSessionCanAcceptFormatDescription(session, pressed));
      VTDecompressionSessionInvalidate(session);
      CHECK(VTDecompressionSessionDecodeFrame(session, squeezed, 0, NULL, NULL) == kVTInvalidSessionErr);
      CFRelease(session);
      AVSampleBufferDisplayLayer *direct = [AVSampleBufferDisplayLayer new];
      __block int told = 0;
      id watch = [NSNotificationCenter.defaultCenter addObserverForName:AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification object:direct queue:nil usingBlock:^(NSNotification *n) { told++; }];
      CHECK(!direct.readyForDisplay);
      [direct enqueueSampleBuffer:squeezed]; wait(0.05);
      [NSNotificationCenter.defaultCenter removeObserver:watch];
      CHECK(direct.readyForDisplay && told == 1);
      CHECK(direct.contents && CGImageGetWidth((__bridge CGImageRef)direct.contents) == wide);
    } else printf("no libavcodec: decoding is not tested\n");
    CFRelease(squeezed); CFRelease(packed); CFRelease(pressed);
    }
    [screen stopRequestingMediaData]; [sync removeRenderer:screen.sampleBufferRenderer atTime:kCMTimeInvalid completionHandler:nil];
    CHECK(!sync.renderers.count);
  }
  printf("%d passed, %d failed\n", passed, failed);
  return failed != 0;
}
