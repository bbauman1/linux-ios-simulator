// What Objective-C needs of CoreLocation besides its classes: one structure, which Swift takes from here too, and names for numbers.
#import <Foundation/Foundation.h>

typedef struct CLLocationCoordinate2D { double latitude, longitude; } CLLocationCoordinate2D;

#ifndef __swift__  // Swift has these from its own module.
typedef double CLLocationDegrees, CLLocationDistance, CLLocationAccuracy, CLLocationSpeed, CLLocationSpeedAccuracy, CLLocationDirection, CLLocationDirectionAccuracy, CLHeadingComponentValue;
static const CLLocationDistance CLLocationDistanceMax = 0x1.fffffffffffffp+1023;
static const NSTimeInterval CLTimeIntervalMax = 0x1.fffffffffffffp+1023;
static const CLLocationCoordinate2D kCLLocationCoordinate2DInvalid = {-180, -180};
static inline CLLocationCoordinate2D CLLocationCoordinate2DMake(CLLocationDegrees latitude, CLLocationDegrees longitude) { return (CLLocationCoordinate2D){latitude, longitude}; }
static inline BOOL CLLocationCoordinate2DIsValid(CLLocationCoordinate2D c) { return c.latitude >= -90 && c.latitude <= 90 && c.longitude >= -180 && c.longitude <= 180; }
#endif
