#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
typedef uint32_t IOSurfaceID;
#ifdef __swift__
@class IOSurface;
typedef IOSurface *IOSurfaceRef;
#else
typedef struct __attribute__((objc_bridge(id))) __IOSurface *IOSurfaceRef;
#endif
