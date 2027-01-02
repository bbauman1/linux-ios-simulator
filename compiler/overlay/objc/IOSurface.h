#import <Foundation/Foundation.h>
#ifndef __swift__
#import <CoreFoundation/CoreFoundation.h>
#endif
typedef uint32_t IOSurfaceID;
#ifdef __swift__
@class IOSurface;
typedef IOSurface *IOSurfaceRef;
#else
typedef struct __attribute__((objc_bridge(id))) __IOSurface *IOSurfaceRef;
#endif
