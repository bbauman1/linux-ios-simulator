#import <CoreGraphics/CGDetails.h>

CFStringRef CGColorSpaceCopyName(CGColorSpaceRef s) { return (__bridge_retained CFStringRef)CGColorSpaceGetName(s); }
CFStringRef CGImageGetUTType(CGImageRef i) { return NULL; }
CGColorRenderingIntent CGImageGetRenderingIntent(CGImageRef i) { return kCGRenderingIntentDefault; }
const CGFloat *CGImageGetDecode(CGImageRef i) { return NULL; }
bool CGImageGetShouldInterpolate(CGImageRef i) { return true; }
CGImageByteOrderInfo CGImageGetByteOrderInfo(CGImageRef i) { return CGImageGetBitmapInfo(i) & kCGImageByteOrderMask; }

CGDataProviderRef CGDataProviderCreateWithFilename(const char *path) { return path ? CGDataProviderCreateWithNSData([NSData dataWithContentsOfFile:@(path)]) : NULL; }
CGDataProviderRef CGDataProviderCreateWithURL(CFURLRef u) { return u ? CGDataProviderCreateWithNSData([NSData dataWithContentsOfURL:(__bridge NSURL *)u]) : NULL; }

// The bytes of the file, if they begin like a font.
CGFontRef CGFontCreateWithDataProvider(CGDataProviderRef p) {
  NSData *d = p ? CGDataProviderCopyNSData(p) : nil;
  if (d.length < 12) return NULL;
  const char *b = d.bytes;
  BOOL isFont = !memcmp(b, "\0\1\0\0", 4) || !memcmp(b, "OTTO", 4) || !memcmp(b, "true", 4) || !memcmp(b, "ttcf", 4);
  return isFont ? (__bridge_retained CGFontRef)d : NULL;
}
CGFontRef CGFontRetain(CGFontRef f) { if (f) CFRetain((CFTypeRef)f); return f; }
void CGFontRelease(CGFontRef f) { if (f) CFRelease((CFTypeRef)f); }

CGPDFDocumentRef CGPDFDocumentCreateWithProvider(CGDataProviderRef p) { return NULL; }
CGPDFDocumentRef CGPDFDocumentCreateWithURL(CFURLRef u) { return NULL; }
size_t CGPDFDocumentGetNumberOfPages(CGPDFDocumentRef d) { return 0; }
CGPDFPageRef CGPDFDocumentGetPage(CGPDFDocumentRef d, size_t n) { return NULL; }
void CGPDFDocumentRelease(CGPDFDocumentRef d) {}
CGRect CGPDFPageGetBoxRect(CGPDFPageRef p, CGPDFBox b) { return CGRectZero; }
CGAffineTransform CGPDFPageGetDrawingTransform(CGPDFPageRef p, CGPDFBox b, CGRect r, int rotate, bool preserve) { return CGAffineTransformIdentity; }
void CGContextDrawPDFPage(CGContextRef c, CGPDFPageRef p) {}
