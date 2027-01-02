// MapKit from Objective-C, as older map apps use it: regions, markers, shapes, pictures, and classes that build on MapKit's own.
#import <MapKit/MapKit.h>
#import <UserNotifications/UserNotifications.h>

static int failed;
static void check(BOOL ok, NSString *what) { if (!ok) { failed = 1; printf("FAIL %s\n", what.UTF8String); } }
static BOOL near(double a, double b) { return fabs(a - b) < 1e-6 * MAX(1, fabs(b)); }

@interface Cafe : NSObject <MKAnnotation>
@property(nonatomic) CLLocationCoordinate2D coordinate;
@property(nonatomic, copy) NSString *title;
@end
@implementation Cafe
@end
@interface Stop : MKPointAnnotation
@property(nonatomic) int line;
@end
@implementation Stop
- (NSString *)subtitle { return [NSString stringWithFormat:@"Line %d", self.line]; }
@end

@interface CafeView : MKAnnotationView
@property(nonatomic) int reuses, selections;
@end
@implementation CafeView
- (instancetype)initWithAnnotation:(id<MKAnnotation>)annotation reuseIdentifier:(NSString *)identifier {
  if ((self = [super initWithAnnotation:annotation reuseIdentifier:identifier])) { self.frame = CGRectMake(0, 0, 20, 20); self.canShowCallout = YES; self.displayPriority = MKFeatureDisplayPriorityDefaultHigh; }
  return self;
}
- (void)prepareForReuse { [super prepareForReuse]; self.reuses++; }
- (void)setSelected:(BOOL)selected animated:(BOOL)animated { [super setSelected:selected animated:animated]; self.selections++; }
@end

@interface Tiles : MKTileOverlay
@property(nonatomic) int asked;
@end
@implementation Tiles
- (NSURL *)URLForTilePath:(MKTileOverlayPath)path { return [NSURL URLWithString:[NSString stringWithFormat:@"app://%ld/%ld/%ld", (long)path.z, (long)path.x, (long)path.y]]; }
- (void)loadTileAtPath:(MKTileOverlayPath)path result:(void (^)(NSData *, NSError *))result { self.asked++; result(nil, nil); }
@end
@interface Sketch : MKOverlayRenderer
@property int drawn;
@end
@implementation Sketch
- (void)drawMapRect:(MKMapRect)rect zoomScale:(MKZoomScale)scale inContext:(CGContextRef)context {
  self.drawn++; CGContextSetRGBFillColor(context, 1, 0, 0, 1); CGContextFillRect(context, [self rectForMapRect:self.overlay.boundingMapRect]);
}
@end
@interface Ring : MKCircleRenderer
@end
@implementation Ring
- (void)applyStrokePropertiesToContext:(CGContextRef)context atZoomScale:(MKZoomScale)scale { [super applyStrokePropertiesToContext:context atZoomScale:scale]; CGContextSetLineWidth(context, 4 / scale); }
@end

@interface Tracker : NSObject <CLLocationManagerDelegate, UNUserNotificationCenterDelegate>
@property(nonatomic) NSMutableString *heard;
@end
@implementation Tracker
- (void)locationManager:(CLLocationManager *)manager didChangeAuthorizationStatus:(CLAuthorizationStatus)status { if (status == kCLAuthorizationStatusAuthorizedWhenInUse || status == kCLAuthorizationStatusAuthorizedAlways) [self.heard appendString:@"allowed "]; }
- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray<CLLocation *> *)locations { [self.heard appendFormat:@"at %.0f ", locations.lastObject.coordinate.latitude]; }
- (void)locationManager:(CLLocationManager *)manager didEnterRegion:(CLRegion *)region { [self.heard appendFormat:@"in %@ ", region.identifier]; }
- (void)locationManager:(CLLocationManager *)manager didExitRegion:(CLRegion *)region { [self.heard appendFormat:@"left %@ ", region.identifier]; }
- (void)locationManager:(CLLocationManager *)manager didDetermineState:(CLRegionState)state forRegion:(CLRegion *)region { [self.heard appendFormat:@"state %d ", (int)state]; }
- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification withCompletionHandler:(void (^)(UNNotificationPresentationOptions))done { [self.heard appendFormat:@"note %@ ", notification.request.content.title]; done(UNNotificationPresentationOptionBanner); }
@end
@interface Before : NSObject <CLLocationManagerDelegate>   // the way of iOS 5
@property(nonatomic) double latitude;
@end
@implementation Before
- (void)locationManager:(CLLocationManager *)manager didUpdateToLocation:(CLLocation *)new fromLocation:(CLLocation *)old { self.latitude = new.coordinate.latitude; }
@end
@interface Server : MKTileOverlay
@property(nonatomic, copy) NSString *address;
@end
@implementation Server
- (instancetype)initWithAddress:(NSString *)address { if ((self = [self init])) { self.address = address; self.maximumZ = 12; } return self; }
@end
void tapsim_set_location(double latitude, double longitude);

@interface TownMap : MKMapView
@property(nonatomic) int moves;
@end
@implementation TownMap
- (void)setRegion:(MKCoordinateRegion)region animated:(BOOL)animated { self.moves++; [super setRegion:region animated:animated]; }
@end

// As before iOS 7
@interface Spot : MKOverlayView
@property(nonatomic) int drawn;
@end
@implementation Spot
- (void)drawMapRect:(MKMapRect)rect zoomScale:(MKZoomScale)scale inContext:(CGContextRef)context { self.drawn++; CGContextFillRect(context, [self rectForMapRect:self.overlay.boundingMapRect]); }
@end
@interface OldGuide : NSObject <MKMapViewDelegate>
@property(nonatomic) NSUInteger added;
@end
@implementation OldGuide
- (MKOverlayView *)mapView:(MKMapView *)map viewForOverlay:(id<MKOverlay>)overlay {
  if (![overlay isKindOfClass:[MKPolygon class]]) return [[Spot alloc] initWithOverlay:overlay];
  MKPolygonView *view = [[MKPolygonView alloc] initWithPolygon:overlay]; view.fillColor = UIColor.redColor; view.alpha = 0.5; return view;
}
- (void)mapView:(MKMapView *)map didAddOverlayViews:(NSArray *)views { self.added += views.count; }
@end

@interface Guide : NSObject <MKMapViewDelegate>
@property(nonatomic) Sketch *sketch;
@property(nonatomic) int chosen;
@end
@implementation Guide
- (MKAnnotationView *)mapView:(MKMapView *)map viewForAnnotation:(id<MKAnnotation>)annotation {
  if (![annotation isKindOfClass:[Cafe class]]) return nil;
  CafeView *view = (CafeView *)[map dequeueReusableAnnotationViewWithIdentifier:@"cafe"] ?: [[CafeView alloc] initWithAnnotation:annotation reuseIdentifier:@"cafe"];
  view.annotation = annotation; return view;
}
- (MKOverlayRenderer *)mapView:(MKMapView *)map rendererForOverlay:(id<MKOverlay>)overlay {
  if ([overlay isKindOfClass:[MKCircle class]]) { Ring *ring = [[Ring alloc] initWithCircle:overlay]; ring.strokeColor = UIColor.blueColor; return ring; }
  if ([overlay isKindOfClass:[MKTileOverlay class]]) return [[MKTileOverlayRenderer alloc] initWithTileOverlay:overlay];
  if ([overlay isKindOfClass:[MKPolygon class]]) return self.sketch = [[Sketch alloc] initWithOverlay:overlay];
  MKPolylineRenderer *line = [[MKPolylineRenderer alloc] initWithPolyline:overlay];
  line.strokeColor = [UIColor.redColor colorWithAlphaComponent:0.5]; line.lineWidth = 3; line.lineDashPattern = @[@2, @4]; line.lineCap = kCGLineCapRound; return line;
}
- (void)mapView:(MKMapView *)map didSelectAnnotationView:(MKAnnotationView *)view { self.chosen++; }
@end
static void spin(BOOL (^done)(void)) { NSDate *end = [NSDate dateWithTimeIntervalSinceNow:20]; while (!done() && end.timeIntervalSinceNow > 0) [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]]; }

int main(void) {
  @autoreleasepool {
    CLLocationCoordinate2D paris = CLLocationCoordinate2DMake(48.8566, 2.3522), lyon = CLLocationCoordinate2DMake(45.764, 4.8357), both[] = {paris, lyon, CLLocationCoordinate2DMake(47, 1)};
    MKCoordinateRegion region = MKCoordinateRegionMakeWithDistance(paris, 2000, 1000);
    check(region.span.latitudeDelta > 0.0179 && region.span.latitudeDelta < 0.0181 && region.center.latitude == paris.latitude, @"a region by meters");
    MKMapPoint p = MKMapPointForCoordinate(paris); CLLocationCoordinate2D back = MKCoordinateForMapPoint(p);
    check(near(back.latitude, paris.latitude) && near(back.longitude, paris.longitude), @"map points and back");
    check(fabs(MKMetersBetweenMapPoints(p, MKMapPointForCoordinate(lyon)) - 391500) < 1500, @"distance");
    MKMapRect r = MKMapRectUnion(MKMapRectMake(0, 0, 10, 10), MKMapRectMake(20, 20, 10, 10));
    check(MKMapRectGetMaxX(r) == 30 && MKMapRectContainsPoint(r, MKMapPointMake(15, 15)) && MKMapRectEqualToRect(MKMapRectInset(r, 5, 5), MKMapRectMake(5, 5, 20, 20)) && MKMapRectIsNull(MKMapRectIntersection(MKMapRectMake(0, 0, 1, 1), MKMapRectMake(5, 5, 1, 1))), @"rectangles");

    MKPolyline *line = [MKPolyline polylineWithCoordinates:both count:2]; CLLocationCoordinate2D read[2]; [line getCoordinates:read range:NSMakeRange(0, 2)];
    check(line.pointCount == 2 && near(read[1].latitude, lyon.latitude) && near(line.points[0].x, p.x), @"a line");
    MKGeodesicPolyline *way = [MKGeodesicPolyline polylineWithCoordinates:both count:2]; check([way isKindOfClass:[MKGeodesicPolyline class]] && way.pointCount >= 2, @"the shortest way");
    MKPolygon *area = [MKPolygon polygonWithCoordinates:both count:3 interiorPolygons:@[[MKPolygon polygonWithCoordinates:both count:3]]]; area.title = @"Area"; check(area.interiorPolygons.count == 1 && [area.title isEqual:@"Area"], @"an area");
    MKCircle *circle = [MKCircle circleWithCenterCoordinate:paris radius:5000]; check(circle.radius == 5000 && fabs([MKCircle circleWithMapRect:circle.boundingMapRect].radius - 5000) < 50, @"a circle");

    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 300, 400)]; TownMap *map = [[TownMap alloc] initWithFrame:window.bounds]; Guide *guide = [Guide new];
    map.delegate = guide; map.mapType = MKMapTypeStandard; map.zoomEnabled = NO; map.pitchEnabled = NO; map.showsUserLocation = NO; map.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    check(!map.isZoomEnabled && !map.pitchEnabled && map.scrollEnabled && map.delegate == guide, @"switches");
    [window addSubview:map]; [window makeKeyAndVisible];
    [map setRegion:[map regionThatFits:MKCoordinateRegionMakeWithDistance(paris, 20000, 20000)] animated:NO];
    check(fabs(map.centerCoordinate.latitude - paris.latitude) < 1e-4 && map.region.span.latitudeDelta > 0.17 && map.moves == 1, @"the map's region");
    CGPoint middle = [map convertCoordinate:paris toPointToView:map]; check(fabs(middle.x - 150) < 1 && fabs(middle.y - 200) < 1, @"a place on the screen");
    check(fabs([map convertPoint:middle toCoordinateFromView:map].longitude - paris.longitude) < 1e-4, @"and back");

    Cafe *cafe = [Cafe new]; cafe.coordinate = paris; cafe.title = @"Cafe"; Stop *stop = [Stop new]; stop.coordinate = CLLocationCoordinate2DMake(48.87, 2.36); stop.title = @"Stop"; stop.line = 7;
    [map addAnnotations:@[cafe, stop]]; Tiles *tiles = [[Tiles alloc] initWithURLTemplate:nil]; tiles.canReplaceMapContent = YES; tiles.maximumZ = 15;
    check(tiles.canReplaceMapContent && [[tiles URLForTilePath:(MKTileOverlayPath){1, 2, 3, 1}].absoluteString isEqual:@"app://3/1/2"], @"own tiles");
    [map addOverlay:tiles level:MKOverlayLevelAboveRoads]; [map addOverlays:@[line, area, circle]]; [window layoutIfNeeded];
    spin(^BOOL { return [map viewForAnnotation:cafe] != nil; });
    UIGraphicsBeginImageContextWithOptions(map.bounds.size, YES, 1); [map.layer renderInContext:UIGraphicsGetCurrentContext()]; UIGraphicsEndImageContext();
    CafeView *view = (CafeView *)[map viewForAnnotation:cafe];
    check([view isKindOfClass:[CafeView class]] && view.annotation == cafe && view.displayPriority == 750 && [view.reuseIdentifier isEqual:@"cafe"], @"an own marker");
    check([[map viewForAnnotation:stop] isKindOfClass:[MKMarkerAnnotationView class]] && [stop.subtitle isEqual:@"Line 7"], @"the standard marker");
    check(guide.sketch.drawn > 0, @"an own renderer draws"); check(tiles.asked > 0, @"own tiles are asked for");
    check([[map rendererForOverlay:circle] isKindOfClass:[Ring class]] && map.overlays.count == 4 && [map overlaysInLevel:MKOverlayLevelAboveRoads].count == 1, @"overlays");
    [map selectAnnotation:cafe animated:NO]; check(view.selected && view.selections == 1 && guide.chosen == 1 && map.selectedAnnotations.firstObject == cafe, @"select"); map.selectedAnnotations = @[]; check(!view.selected && view.selections == 2, @"select nothing");
    [map removeAnnotation:cafe]; [map addAnnotation:cafe]; spin(^BOOL { return [map viewForAnnotation:cafe] != nil; }); check([map viewForAnnotation:cafe] == view && view.reuses == 1, @"reuse");
    [map registerClass:[CafeView class] forAnnotationViewWithReuseIdentifier:@"made"]; check([[map dequeueReusableAnnotationViewWithIdentifier:@"made" forAnnotation:cafe] isKindOfClass:[CafeView class]], @"the map makes an own marker");
    [map exchangeOverlayAtIndex:1 withOverlayAtIndex:2]; [map removeOverlays:map.overlays]; [map removeAnnotations:map.annotations]; check(map.overlays.count == 0 && map.annotations.count == 0, @"remove");
    OldGuide *old = [OldGuide new]; map.delegate = old; [map addOverlays:@[area, circle]]; [window layoutIfNeeded];
    UIGraphicsBeginImageContextWithOptions(map.bounds.size, YES, 1); [map.layer renderInContext:UIGraphicsGetCurrentContext()]; UIGraphicsEndImageContext();
    Spot *spotView = (Spot *)[map viewForOverlay:circle]; MKPolygonView *areaView = (MKPolygonView *)[map viewForOverlay:area];
    check(old.added == 2 && [spotView isKindOfClass:[Spot class]] && spotView.drawn > 0 && [areaView isKindOfClass:[MKPolygonView class]] && areaView.polygon == area && areaView.fillColor == UIColor.redColor, @"views for overlays");
    [map removeOverlays:map.overlays]; map.delegate = guide;
    NSValue *kept = [NSValue valueWithMKCoordinate:lyon]; check(near(kept.MKCoordinateValue.longitude, lyon.longitude) && near([NSValue valueWithMKCoordinateSpan:region.span].MKCoordinateSpanValue.latitudeDelta, region.span.latitudeDelta), @"places in values");
    MKMapCamera *camera = [MKMapCamera cameraLookingAtCenterCoordinate:lyon fromDistance:5000 pitch:0 heading:90]; map.camera = camera; check(fabs(map.camera.heading - 90) < 0.01 && fabs(map.centerCoordinate.latitude - lyon.latitude) < 1e-3, @"camera");

    MKMapSnapshotOptions *options = [MKMapSnapshotOptions new]; options.region = region; options.size = CGSizeMake(120, 80); options.scale = 2;
    __block MKMapSnapshot *picture; MKMapSnapshotter *snapshotter = [[MKMapSnapshotter alloc] initWithOptions:options];
    [snapshotter startWithQueue:dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0) completionHandler:^(MKMapSnapshot *made, NSError *error) { picture = made; }];
    spin(^BOOL { return picture != nil; }); CGPoint spot = [picture pointForCoordinate:paris];
    check(picture.image.size.width == 120 && picture.image.scale == 2 && fabs(spot.x - 60) < 0.5 && fabs(spot.y - 40) < 0.5, @"a picture of a map");

    MKPlacemark *mark = [[MKPlacemark alloc] initWithCoordinate:lyon addressDictionary:nil]; MKMapItem *item = [[MKMapItem alloc] initWithPlacemark:mark]; item.name = @"Lyon";
    MKDirectionsRequest *request = [MKDirectionsRequest new]; request.source = [MKMapItem mapItemForCurrentLocation]; request.destination = item; request.transportType = MKDirectionsTransportTypeWalking; request.requestsAlternateRoutes = YES;
    MKDirections *directions = [[MKDirections alloc] initWithRequest:request]; check(!directions.calculating && request.transportType == 2 && near(item.placemark.coordinate.latitude, lyon.latitude), @"directions");
    MKLocalSearchRequest *search = [MKLocalSearchRequest new]; search.naturalLanguageQuery = @"Lyon"; search.region = region; search.resultTypes = MKLocalSearchResultTypeAddress;
    __block BOOL answered = NO; MKLocalSearch *look = [[MKLocalSearch alloc] initWithRequest:search]; [look startWithCompletionHandler:^(MKLocalSearchResponse *response, NSError *error) { answered = response.mapItems.count > 0 || [error.domain isEqual:MKErrorDomain]; }];
    spin(^BOOL { return answered; }); check(answered && !look.searching, @"search");
    MKDistanceFormatter *format = [MKDistanceFormatter new]; format.units = MKDistanceFormatterUnitsMetric; format.unitStyle = MKDistanceFormatterUnitStyleAbbreviated; check([[format stringFromDistance:5000] isEqual:@"5 km"], @"distances as text");
    MKPointOfInterestFilter *filter = [[MKPointOfInterestFilter alloc] initIncludingCategories:@[MKPointOfInterestCategoryCafe]]; check([filter includesCategory:MKPointOfInterestCategoryCafe] && [filter excludesCategory:MKPointOfInterestCategoryATM], @"filter");
    check([[Server alloc] initWithAddress:@"a"].maximumZ == 12, @"a tile overlay without a template");
    Server *server = [[Server alloc] initWithAddress:@"a"]; [map addOverlay:server]; check([map.overlays containsObject:server] && !server.canReplaceMapContent, @"it goes over the map"); [map removeOverlay:server];
    MKMapView *flat = [MKMapView new]; flat.region = region; check(near([flat convertPoint:CGPointMake(60, 0) toCoordinateFromView:flat].longitude, flat.centerCoordinate.longitude), @"no scale without a size");
    check([[MKPinAnnotationView alloc] initWithAnnotation:nil reuseIdentifier:nil].image.size.height > 20, @"a pin has a picture");

    Tracker *tracker = [Tracker new]; tracker.heard = [NSMutableString string]; Before *before = [Before new]; CLLocationManager *manager = [CLLocationManager new], *older = [CLLocationManager new];
    manager.delegate = tracker; older.delegate = before; [manager requestAlwaysAuthorization]; [manager startUpdatingLocation]; [older startUpdatingLocation];
    CLCircularRegion *town = [[CLCircularRegion alloc] initWithCenter:lyon radius:500 identifier:@"town"]; check([CLLocationManager isMonitoringAvailableForClass:[CLCircularRegion class]], @"places to watch");
    [manager startMonitoringForRegion:town]; tapsim_set_location(lyon.latitude, lyon.longitude); [manager requestStateForRegion:town]; tapsim_set_location(paris.latitude, paris.longitude);
    spin(^BOOL { return [tracker.heard hasSuffix:@"left town "]; });
    for (NSString *word in @[@"allowed ", @"at 46 ", @"in town ", @"state 1 ", @"at 49 ", @"left town "]) check([tracker.heard containsString:word], [NSString stringWithFormat:@"%@in: %@", word, tracker.heard]);
    check(near(before.latitude, paris.latitude), @"a delegate of old"); [manager stopMonitoringForRegion:town]; check(manager.monitoredRegions.count == 0, @"stopped");
    check([kCLErrorDomain isEqual:@"kCLErrorDomain"] && kCLErrorDenied == 1 && kCLErrorGeocodeCanceled == 10, @"errors of places");

    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter; center.delegate = tracker; check(center.delegate == tracker, @"the delegate for notifications");
    UNMutableNotificationContent *content = [UNMutableNotificationContent new]; content.title = @"Hello"; content.sound = UNNotificationSound.defaultSound;
    [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert completionHandler:^(BOOL granted, NSError *error) { [center addNotificationRequest:[UNNotificationRequest requestWithIdentifier:@"a" content:content trigger:nil] withCompletionHandler:nil]; }];
    spin(^BOOL { return [tracker.heard containsString:@"note Hello"]; }); check([tracker.heard containsString:@"note Hello"], @"a notification while the app is open");
    if (!failed) puts("ok MapKit from Objective-C");
  }
  return failed;
}
