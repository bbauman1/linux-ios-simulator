// What Objective-C needs of MapKit besides its classes: places and sizes on the map, which Swift takes from here too, so that methods for
// Objective-C can have them. Written from Apple's public documentation.
#import <CoreLocation/CoreLocation.h>

typedef struct MKCoordinateSpan { CLLocationDegrees latitudeDelta, longitudeDelta; } MKCoordinateSpan;
typedef struct MKCoordinateRegion { CLLocationCoordinate2D center; MKCoordinateSpan span; } MKCoordinateRegion;
typedef struct MKMapPoint { double x, y; } MKMapPoint;
typedef struct MKMapSize { double width, height; } MKMapSize;
typedef struct MKMapRect { MKMapPoint origin; MKMapSize size; } MKMapRect;
typedef struct MKTileOverlayPath { NSInteger x, y, z; CGFloat contentScaleFactor; } MKTileOverlayPath;

#ifndef __swift__  // Swift has these from its own module.
typedef CGFloat MKZoomScale;
typedef NSString *MKPointOfInterestCategory;
typedef float MKFeatureDisplayPriority, MKAnnotationViewZPriority;
typedef NS_OPTIONS(NSUInteger, MKDirectionsTransportType) {
  MKDirectionsTransportTypeAutomobile = 1, MKDirectionsTransportTypeWalking = 2, MKDirectionsTransportTypeTransit = 4, MKDirectionsTransportTypeCycling = 8, MKDirectionsTransportTypeAny = 0x0FFFFFFF
};
typedef NS_OPTIONS(NSUInteger, MKLocalSearchResultType) { MKLocalSearchResultTypeAddress = 1, MKLocalSearchResultTypePointOfInterest = 2, MKLocalSearchResultTypePhysicalFeature = 4 };
typedef NS_OPTIONS(NSUInteger, MKLocalSearchCompleterResultType) {
  MKLocalSearchCompleterResultTypeAddress = 1, MKLocalSearchCompleterResultTypePointOfInterest = 2, MKLocalSearchCompleterResultTypeQuery = 4, MKLocalSearchCompleterResultTypePhysicalFeature = 8
};
typedef NS_OPTIONS(NSUInteger, MKAddressFilterOption) {
  MKAddressFilterOptionCountry = 1, MKAddressFilterOptionAdministrativeArea = 2, MKAddressFilterOptionSubAdministrativeArea = 4, MKAddressFilterOptionLocality = 8, MKAddressFilterOptionSubLocality = 16, MKAddressFilterOptionPostalCode = 32
};
typedef NS_OPTIONS(NSInteger, MKMapFeatureOptions) { MKMapFeatureOptionPointsOfInterest = 1, MKMapFeatureOptionTerritories = 2, MKMapFeatureOptionPhysicalFeatures = 4 };
typedef NS_ENUM(NSUInteger, MKErrorCode) { MKErrorUnknown = 1, MKErrorServerFailure, MKErrorLoadingThrottled, MKErrorPlacemarkNotFound, MKErrorDirectionsNotFound, MKErrorDecodingFailed };
typedef NS_ENUM(NSUInteger, MKPinAnnotationColor) { MKPinAnnotationColorRed, MKPinAnnotationColorGreen, MKPinAnnotationColorPurple };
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
static const MKFeatureDisplayPriority MKFeatureDisplayPriorityRequired = 1000, MKFeatureDisplayPriorityDefaultHigh = 750, MKFeatureDisplayPriorityDefaultLow = 250;
static const MKAnnotationViewZPriority MKAnnotationViewZPriorityMax = 1000, MKAnnotationViewZPriorityDefaultSelected = 1000, MKAnnotationViewZPriorityDefaultUnselected = 500, MKAnnotationViewZPriorityMin = 0;
static NSString *const MKPointOfInterestCategoryAirport = @"Airport";
static NSString *const MKPointOfInterestCategoryAmusementPark = @"AmusementPark";
static NSString *const MKPointOfInterestCategoryAquarium = @"Aquarium";
static NSString *const MKPointOfInterestCategoryATM = @"ATM";
static NSString *const MKPointOfInterestCategoryBakery = @"Bakery";
static NSString *const MKPointOfInterestCategoryBank = @"Bank";
static NSString *const MKPointOfInterestCategoryBeach = @"Beach";
static NSString *const MKPointOfInterestCategoryBrewery = @"Brewery";
static NSString *const MKPointOfInterestCategoryCafe = @"Cafe";
static NSString *const MKPointOfInterestCategoryCampground = @"Campground";
static NSString *const MKPointOfInterestCategoryCarRental = @"CarRental";
static NSString *const MKPointOfInterestCategoryEVCharger = @"EVCharger";
static NSString *const MKPointOfInterestCategoryFireStation = @"FireStation";
static NSString *const MKPointOfInterestCategoryFitnessCenter = @"FitnessCenter";
static NSString *const MKPointOfInterestCategoryFoodMarket = @"FoodMarket";
static NSString *const MKPointOfInterestCategoryGasStation = @"GasStation";
static NSString *const MKPointOfInterestCategoryHospital = @"Hospital";
static NSString *const MKPointOfInterestCategoryHotel = @"Hotel";
static NSString *const MKPointOfInterestCategoryLaundry = @"Laundry";
static NSString *const MKPointOfInterestCategoryLibrary = @"Library";
static NSString *const MKPointOfInterestCategoryMarina = @"Marina";
static NSString *const MKPointOfInterestCategoryMovieTheater = @"MovieTheater";
static NSString *const MKPointOfInterestCategoryMuseum = @"Museum";
static NSString *const MKPointOfInterestCategoryNationalPark = @"NationalPark";
static NSString *const MKPointOfInterestCategoryNightlife = @"Nightlife";
static NSString *const MKPointOfInterestCategoryPark = @"Park";
static NSString *const MKPointOfInterestCategoryParking = @"Parking";
static NSString *const MKPointOfInterestCategoryPharmacy = @"Pharmacy";
static NSString *const MKPointOfInterestCategoryPolice = @"Police";
static NSString *const MKPointOfInterestCategoryPostOffice = @"PostOffice";
static NSString *const MKPointOfInterestCategoryPublicTransport = @"PublicTransport";
static NSString *const MKPointOfInterestCategoryRestaurant = @"Restaurant";
static NSString *const MKPointOfInterestCategoryRestroom = @"Restroom";
static NSString *const MKPointOfInterestCategorySchool = @"School";
static NSString *const MKPointOfInterestCategoryStadium = @"Stadium";
static NSString *const MKPointOfInterestCategoryStore = @"Store";
static NSString *const MKPointOfInterestCategoryTheater = @"Theater";
static NSString *const MKPointOfInterestCategoryUniversity = @"University";
static NSString *const MKPointOfInterestCategoryWinery = @"Winery";
static NSString *const MKPointOfInterestCategoryZoo = @"Zoo";
static NSString *const MKPointOfInterestCategoryAnimalService = @"AnimalService";
static NSString *const MKPointOfInterestCategoryAutomotiveRepair = @"AutomotiveRepair";
static NSString *const MKPointOfInterestCategoryBaseball = @"Baseball";
static NSString *const MKPointOfInterestCategoryBasketball = @"Basketball";
static NSString *const MKPointOfInterestCategoryBeauty = @"Beauty";
static NSString *const MKPointOfInterestCategoryBowling = @"Bowling";
static NSString *const MKPointOfInterestCategoryCastle = @"Castle";
static NSString *const MKPointOfInterestCategoryConventionCenter = @"ConventionCenter";
static NSString *const MKPointOfInterestCategoryDistillery = @"Distillery";
static NSString *const MKPointOfInterestCategoryFairground = @"Fairground";
static NSString *const MKPointOfInterestCategoryFishing = @"Fishing";
static NSString *const MKPointOfInterestCategoryFortress = @"Fortress";
static NSString *const MKPointOfInterestCategoryGolf = @"Golf";
static NSString *const MKPointOfInterestCategoryGoKart = @"GoKart";
static NSString *const MKPointOfInterestCategoryHiking = @"Hiking";
static NSString *const MKPointOfInterestCategoryKayaking = @"Kayaking";
static NSString *const MKPointOfInterestCategoryLandmark = @"Landmark";
static NSString *const MKPointOfInterestCategoryMailbox = @"Mailbox";
static NSString *const MKPointOfInterestCategoryMiniGolf = @"MiniGolf";
static NSString *const MKPointOfInterestCategoryMusicVenue = @"MusicVenue";
static NSString *const MKPointOfInterestCategoryNationalMonument = @"NationalMonument";
static NSString *const MKPointOfInterestCategoryPlanetarium = @"Planetarium";
static NSString *const MKPointOfInterestCategoryRockClimbing = @"RockClimbing";
static NSString *const MKPointOfInterestCategoryRVPark = @"RVPark";
static NSString *const MKPointOfInterestCategorySkatePark = @"SkatePark";
static NSString *const MKPointOfInterestCategorySkating = @"Skating";
static NSString *const MKPointOfInterestCategorySkiing = @"Skiing";
static NSString *const MKPointOfInterestCategorySoccer = @"Soccer";
static NSString *const MKPointOfInterestCategorySpa = @"Spa";
static NSString *const MKPointOfInterestCategorySurfing = @"Surfing";
static NSString *const MKPointOfInterestCategorySwimming = @"Swimming";
static NSString *const MKPointOfInterestCategoryTennis = @"Tennis";
static NSString *const MKPointOfInterestCategoryVolleyball = @"Volleyball";
#endif
