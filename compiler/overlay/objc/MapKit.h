// What Objective-C needs of MapKit besides its classes: places and sizes on the map, which Swift takes from here too, so that methods for
// Objective-C can have them. Written from Apple's public documentation.
#import <CoreLocation/CoreLocation.h>

typedef struct MKCoordinateSpan { CLLocationDegrees latitudeDelta, longitudeDelta; } MKCoordinateSpan;
typedef struct MKCoordinateRegion { CLLocationCoordinate2D center; MKCoordinateSpan span; } MKCoordinateRegion;
typedef struct MKMapPoint { double x, y; } MKMapPoint;
typedef struct MKMapSize { double width, height; } MKMapSize;
typedef struct MKMapRect { MKMapPoint origin; MKMapSize size; } MKMapRect;

#ifndef __swift__  // Swift has these from its own module.
static const MKMapSize MKMapSizeWorld = {268435456, 268435456};
static const MKMapRect MKMapRectWorld = {{0, 0}, {268435456, 268435456}}, MKMapRectNull = {{INFINITY, INFINITY}, {0, 0}};
static inline MKCoordinateSpan MKCoordinateSpanMake(CLLocationDegrees latitudeDelta, CLLocationDegrees longitudeDelta) { return (MKCoordinateSpan){latitudeDelta, longitudeDelta}; }
static inline MKCoordinateRegion MKCoordinateRegionMake(CLLocationCoordinate2D center, MKCoordinateSpan span) { return (MKCoordinateRegion){center, span}; }
static inline MKMapPoint MKMapPointMake(double x, double y) { return (MKMapPoint){x, y}; }
static inline MKMapSize MKMapSizeMake(double width, double height) { return (MKMapSize){width, height}; }
static inline MKMapRect MKMapRectMake(double x, double y, double width, double height) { return (MKMapRect){{x, y}, {width, height}}; }
static inline double MKMapRectGetMinX(MKMapRect r) { return r.origin.x; }
static inline double MKMapRectGetMinY(MKMapRect r) { return r.origin.y; }
static inline double MKMapRectGetMidX(MKMapRect r) { return r.origin.x + r.size.width / 2; }
static inline double MKMapRectGetMidY(MKMapRect r) { return r.origin.y + r.size.height / 2; }
static inline double MKMapRectGetMaxX(MKMapRect r) { return r.origin.x + r.size.width; }
static inline double MKMapRectGetMaxY(MKMapRect r) { return r.origin.y + r.size.height; }
static inline double MKMapRectGetWidth(MKMapRect r) { return r.size.width; }
static inline double MKMapRectGetHeight(MKMapRect r) { return r.size.height; }
static inline BOOL MKMapRectIsNull(MKMapRect r) { return isinf(r.origin.x) || isinf(r.origin.y); }
static inline BOOL MKMapRectIsEmpty(MKMapRect r) { return MKMapRectIsNull(r) || r.size.width <= 0 || r.size.height <= 0; }
#endif
