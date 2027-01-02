#ifndef _GNU_SOURCE
#define _GNU_SOURCE  // RTLD_DEFAULT
#endif
#import <CoreGraphics/CGDetails.h>
#include <dlfcn.h>

CFStringRef CGColorSpaceCopyName(CGColorSpaceRef s) { return (__bridge_retained CFStringRef)CGColorSpaceGetName(s); }
/// The Swift half writes it (compiler/overlay/CoreGraphics/Spaces.swift). An app without Swift gets none, and pictures without a profile count as sRGB.
CFDataRef CGColorSpaceCopyICCData(CGColorSpaceRef s) {
  const void *(*copy)(const void *) = (const void *(*)(const void *))dlsym(RTLD_DEFAULT, "SIMColorSpaceCopyProfile");
  return s && copy ? (CFDataRef)copy(s) : NULL;
}
CFTypeRef CGColorSpaceCopyPropertyList(CGColorSpaceRef s) { return CGColorSpaceCopyName(s); }
CFStringRef CGImageGetUTType(CGImageRef i) { return NULL; }
CGColorRenderingIntent CGImageGetRenderingIntent(CGImageRef i) { return kCGRenderingIntentDefault; }
const CGFloat *CGImageGetDecode(CGImageRef i) { return NULL; }
bool CGImageGetShouldInterpolate(CGImageRef i) { return true; }
CGImageByteOrderInfo CGImageGetByteOrderInfo(CGImageRef i) { return CGImageGetBitmapInfo(i) & kCGImageByteOrderMask; }

CGPDFDocumentRef CGPDFDocumentCreateWithProvider(CGDataProviderRef p) { return NULL; }
CGPDFDocumentRef CGPDFDocumentCreateWithURL(CFURLRef u) { return NULL; }
size_t CGPDFDocumentGetNumberOfPages(CGPDFDocumentRef d) { return 0; }
CGPDFPageRef CGPDFDocumentGetPage(CGPDFDocumentRef d, size_t n) { return NULL; }
void CGPDFDocumentRelease(CGPDFDocumentRef d) {}
CGRect CGPDFPageGetBoxRect(CGPDFPageRef p, CGPDFBox b) { return CGRectZero; }
CGAffineTransform CGPDFPageGetDrawingTransform(CGPDFPageRef p, CGPDFBox b, CGRect r, int rotate, bool preserve) { return CGAffineTransformIdentity; }
void CGContextDrawPDFPage(CGContextRef c, CGPDFPageRef p) {}
