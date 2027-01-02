// What the Objective-C Metal knows about a surface
#import <IOSurface/IOSurface.h>
#import <Foundation/Foundation.h>

@interface SIMSurface : NSObject { @public size_t _w, _h, _stride, _bpp; uint32_t _format; void *_bytes; NSMutableDictionary *_values; }
@end
extern _Atomic uint64_t SIMSurfacesDrawn;  // goes up when anything may have been drawn into a surface
static inline SIMSurface *S(IOSurfaceRef s) { return (__bridge SIMSurface *)(void *)s; }
