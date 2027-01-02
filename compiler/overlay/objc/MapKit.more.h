// Properties whose getters have names of their own. Swift's header has them under the getter's name.
@interface MKMapView (Names)
@property (nonatomic, getter=isZoomEnabled) BOOL zoomEnabled;
@property (nonatomic, getter=isScrollEnabled) BOOL scrollEnabled;
@property (nonatomic, getter=isPitchEnabled) BOOL pitchEnabled;
@property (nonatomic, getter=isRotateEnabled) BOOL rotateEnabled;
@property (nonatomic, getter=isUserLocationVisible, readonly) BOOL userLocationVisible;
@end
@interface MKAnnotationView (Names)
@property (nonatomic, getter=isEnabled) BOOL enabled;
@property (nonatomic, getter=isHighlighted) BOOL highlighted;
@property (nonatomic, getter=isSelected) BOOL selected;
@property (nonatomic, getter=isDraggable) BOOL draggable;
@end
@interface MKTileOverlay (Names)
@property (nonatomic, getter=_canReplaceMapContent) BOOL canReplaceMapContent;
@property (nonatomic, getter=isGeometryFlipped) BOOL geometryFlipped;
@end
@interface MKDirections (Names)
@property (nonatomic, getter=isCalculating, readonly) BOOL calculating;
@end
@interface MKLocalSearch (Names)
@property (nonatomic, getter=isSearching, readonly) BOOL searching;
@end
@interface MKLocalSearchCompleter (Names)
@property (nonatomic, getter=isSearching, readonly) BOOL searching;
@end
@interface MKMapSnapshotter (Names)
@property (nonatomic, getter=isLoading, readonly) BOOL loading;
@end
@interface MKUserLocation (Names)
@property (nonatomic, getter=isUpdating, readonly) BOOL updating;
@end
@interface MKLookAroundViewController (Names)
@property (nonatomic, getter=isNavigationEnabled) BOOL navigationEnabled;
@end
@interface MKGeodesicPolyline (Names)
+ (nonnull instancetype)polylineWithCoordinates:(const CLLocationCoordinate2D *_Nonnull)coordinates count:(NSUInteger)count;
+ (nonnull instancetype)polylineWithPoints:(const MKMapPoint *_Nonnull)points count:(NSUInteger)count;
@end
