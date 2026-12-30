@_spi(SwiftUI) import MapKit
import SwiftUI

// `Map`, drawn with SwiftUI. There are no map pictures, so it shows lines of latitude and longitude under the app's own content.

// MARK: Where the map looks

public struct MapCamera: Hashable, Sendable {
  public var centerCoordinate: CLLocationCoordinate2D, distance: Double, heading: Double, pitch: Double
  public init(centerCoordinate: CLLocationCoordinate2D, distance: Double, heading: Double = 0, pitch: Double = 0) {
    self.centerCoordinate = centerCoordinate; self.distance = distance; self.heading = heading; self.pitch = pitch
  }
  public init(_ camera: MKMapCamera) { self.init(centerCoordinate: camera.centerCoordinate, distance: camera.centerCoordinateDistance, heading: camera.heading, pitch: camera.pitch) }
  init(_ rect: MKMapRect) {
    let center = MKMapPoint(x: rect.midX, y: rect.midY).coordinate
    self.init(centerCoordinate: center, distance: rect.height * MKMetersPerMapPointAtLatitude(center.latitude) * 1.86)
  }
  var rect: MKMapRect { MKCoordinateRegion(center: centerCoordinate, latitudinalMeters: distance / 1.86, longitudinalMeters: distance / 1.86).mapRect }
  public static func == (a: Self, b: Self) -> Bool {
    a.centerCoordinate.latitude == b.centerCoordinate.latitude && a.centerCoordinate.longitude == b.centerCoordinate.longitude
      && a.distance == b.distance && a.heading == b.heading && a.pitch == b.pitch
  }
  public func hash(into hasher: inout Hasher) { hasher.combine(centerCoordinate.latitude); hasher.combine(centerCoordinate.longitude); hasher.combine(distance) }
}

public struct MapCameraPosition: Equatable, @unchecked Sendable {
  indirect enum Kind { case automatic, region(MKCoordinateRegion), rect(MKMapRect), camera(MapCamera), item(MKMapItem), user(follows: Bool, fallback: MapCameraPosition) }
  var kind = Kind.automatic
  public var positionedByUser = false
  public static var automatic: Self { .init() }
  public static func region(_ region: MKCoordinateRegion) -> Self { .init(kind: .region(region)) }
  public static func rect(_ rect: MKMapRect) -> Self { .init(kind: .rect(rect)) }
  public static func camera(_ camera: MapCamera) -> Self { .init(kind: .camera(camera)) }
  public static func item(_ item: MKMapItem, allowsAutomaticPitch: Bool = true) -> Self { .init(kind: .item(item)) }
  public static func userLocation(followsHeading: Bool = false, fallback: MapCameraPosition) -> Self { .init(kind: .user(follows: followsHeading, fallback: fallback)) }
  public var region: MKCoordinateRegion? { if case .region(let region) = kind { region } else { nil } }
  public var rect: MKMapRect? { if case .rect(let rect) = kind { rect } else { nil } }
  public var camera: MapCamera? { if case .camera(let camera) = kind { camera } else { nil } }
  public var item: MKMapItem? { if case .item(let item) = kind { item } else { nil } }
  public var fallbackPosition: MapCameraPosition? { if case .user(_, let fallback) = kind { fallback } else { nil } }
  public var followsUserLocation: Bool { if case .user = kind { true } else { false } }
  public var followsUserHeading: Bool { if case .user(let follows, _) = kind { follows } else { false } }

  /// The part of the world to show. Nil means: whatever the content needs.
  var target: MKMapRect? {
    switch kind {
    case .automatic: nil
    case .region(let region): region.mapRect
    case .rect(let rect): rect
    case .camera(let camera): camera.rect
    case .item(let item): .around([item.placemark.coordinate])
    case .user(_, let fallback): CLLocationManager().location.map { .around([$0.coordinate]) } ?? fallback.target
    }
  }
  public static func == (a: Self, b: Self) -> Bool {
    guard a.positionedByUser == b.positionedByUser else { return false }
    switch (a.kind, b.kind) {
    case (.automatic, .automatic): return true
    case (.region(let x), .region(let y)): return x.mapRect == y.mapRect
    case (.rect(let x), .rect(let y)): return x == y
    case (.camera(let x), .camera(let y)): return x == y
    case (.item(let x), .item(let y)): return x === y
    case (.user(let x, let f), .user(let y, let g)): return x == y && f == g
    default: return false
    }
  }
}

public struct MapInteractionModes: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let pan = Self(rawValue: 1), zoom = Self(rawValue: 2), pitch = Self(rawValue: 4), rotate = Self(rawValue: 8), all: Self = [.pan, .zoom, .pitch, .rotate]
}
public struct MapCameraBounds: Sendable {
  let limits: MKMapRect?
  public init(centerCoordinateBounds: MKCoordinateRegion, minimumDistance: Double? = nil, maximumDistance: Double? = nil) { limits = centerCoordinateBounds.mapRect }
  public init(centerCoordinateBounds: MKMapRect, minimumDistance: Double? = nil, maximumDistance: Double? = nil) { limits = centerCoordinateBounds }
  public init(minimumDistance: Double? = nil, maximumDistance: Double? = nil) { limits = nil }
  func holding(_ rect: MKMapRect) -> MKMapRect {
    guard let limits, !limits.isNull else { return rect }
    let x = min(max(rect.midX, limits.minX), limits.maxX), y = min(max(rect.midY, limits.minY), limits.maxY)
    return rect.offsetBy(dx: x - rect.midX, dy: y - rect.midY)
  }
}

// MARK: The map

public struct Map<Content: View>: View {
  private let position: Binding<MapCameraPosition>?, initial: MapCameraPosition
  private let modes: MapInteractionModes, bounds: MapCameraBounds?, marks: [_MapMark]
  private let selected: AnyHashable?, select: ((AnyHashable?) -> Void)?
  /// Where the person moved the map, when the app doesn't keep that itself.
  @State private var moved: MKMapRect?
  @State private var dragStart: MKMapRect?
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.mapLook) private var look

  init(position: Binding<MapCameraPosition>?, initial: MapCameraPosition, bounds: MapCameraBounds?, modes: MapInteractionModes, selected: AnyHashable? = nil, select: ((AnyHashable?) -> Void)? = nil, marks: [_MapMark]) {
    self.position = position; self.initial = initial; self.bounds = bounds; self.modes = modes; self.selected = selected; self.select = select; self.marks = marks
  }

  private var wanted: MKMapRect {
    let position = position?.wrappedValue ?? initial
    if let moved, self.position == nil { return moved }
    if let target = position.target { return target }
    let all = marks.reduce(MKMapRect.null) { $0.union($1.bounds) }
    guard !all.isNull else { return MKCoordinateRegion(center: .init(latitude: 39.5, longitude: -98.35), span: .init(latitudeDelta: 50, longitudeDelta: 60)).mapRect }
    return .around([all.origin.coordinate, MKMapPoint(x: all.maxX, y: all.maxY).coordinate])
  }
  private func move(to rect: MKMapRect) {
    let rect = bounds?.holding(rect) ?? rect
    moved = rect
    if let position {
      var new = MapCameraPosition.region(MKCoordinateRegion(rect))
      new.positionedByUser = true
      position.wrappedValue = new
    }
  }
  private func tell(_ rect: MKMapRect, ended: Bool) {
    guard let (continuous, action) = look.onChange, continuous || ended else { return }
    action(.init(camera: .init(rect), region: .init(rect), rect: rect))
  }

  public var body: some View {
    GeometryReader { geometry in
      let projection = Projection(wanted, in: geometry.size)
      ZStack(alignment: .topLeading) {
        ground(projection)
          .onTapGesture { if selected != nil { select?(nil) } }
        ForEach(shapes) { item in
          let path = item.path(projection)
          ZStack {
            if item.closed { path.fill(item.mark.fill ?? AnyShapeStyle(Color.blue.opacity(0.3))) }
            if let stroke = item.mark.stroke ?? (item.closed ? nil : item.mark.fill ?? AnyShapeStyle(Color.blue)) { path.stroke(stroke, style: item.closed || item.mark.stroke != nil ? item.mark.strokeStyle : StrokeStyle(lineWidth: 3)) }
          }
          .allowsHitTesting(false)
        }
        ForEach(pins) { pin in
          view(pin).position(projection.point(pin.place))
        }
      }
      .frame(width: geometry.size.width, height: geometry.size.height)
      .overlay(alignment: .topTrailing) { look.controls.padding(8) }
      .clipped()
      .contentShape(Rectangle())
      .gesture(DragGesture().onChanged { drag in
        let start = dragStart ?? projection.rect
        if dragStart == nil { dragStart = start }
        let rect = Projection(start, in: geometry.size).moved(by: drag.translation)
        move(to: rect); tell(rect, ended: false)
      }.onEnded { _ in
        dragStart = nil
        tell(moved ?? projection.rect, ended: true)
      }, isEnabled: modes.contains(.pan))
      .onAppear { look.link?.projection = projection; tell(projection.rect, ended: true) }
      .onChange(of: projection.rect) { look.link?.projection = projection }
    }
  }

  private func ground(_ projection: Projection) -> some View {
    Canvas { context, size in
      let land = MapLook.land(dark: colorScheme == .dark, look.style.type), line = MapLook.line(dark: colorScheme == .dark, look.style.type), grid = projection.grid()
      context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: land.0, green: land.1, blue: land.2)))
      let lines = Path { path in
        for x in grid.vertical { path.addRect(CGRect(x: x, y: 0, width: 1, height: size.height)) }
        for y in grid.horizontal { path.addRect(CGRect(x: 0, y: y, width: size.width, height: 1)) }
      }
      context.fill(lines, with: .color(Color(red: line.0, green: line.1, blue: line.2)))
    }
  }

  private struct Pin: Identifiable { let id: AnyHashable, mark: _MapMark, place: CLLocationCoordinate2D, anchor: UnitPoint, content: AnyView }
  private struct Outline: Identifiable { let id: AnyHashable, mark: _MapMark, closed: Bool, path: (Projection) -> Path }
  private var pins: [Pin] { marks.compactMap { if case .view(let place, let anchor, let content) = $0.kind { Pin(id: $0.id, mark: $0, place: place, anchor: anchor, content: content) } else { nil } } }
  private var shapes: [Outline] { marks.compactMap { if case .shape(_, let closed, let path) = $0.kind { Outline(id: $0.id, mark: $0, closed: closed, path: path) } else { nil } } }

  /// The content hangs on a point without a size, so that its anchor lies on the place whatever its size is.
  private func view(_ pin: Pin) -> some View {
    let anchor = Alignment(horizontal: pin.anchor.x < 0.25 ? .leading : pin.anchor.x > 0.75 ? .trailing : .center,
                           vertical: pin.anchor.y < 0.25 ? .top : pin.anchor.y > 0.75 ? .bottom : .center)
    let tag = pin.mark.tag
    return Color.clear.frame(width: 0, height: 0).overlay(alignment: anchor) {
      pin.content
        .environment(\.markColor, pin.mark.tint.map { AnyShapeStyle($0) } ?? AnyShapeStyle(Color.red))
        .environment(\.markIsSelected, tag != nil && tag == selected)
        .overlay(alignment: .bottom) {
          if let title = pin.mark.title, !pin.mark.hidesTitle {
            title.font(.system(size: 11, weight: .semibold)).multilineTextAlignment(.center).fixedSize().frame(height: 0, alignment: .top).offset(y: 2).allowsHitTesting(false)
          }
        }
        .fixedSize()
        .modifier(Selecting(action: tag == nil ? nil : select.map { select in { select(tag) } }))
    }
  }
}
private struct Selecting: ViewModifier {
  let action: (() -> Void)?
  func body(content: Content) -> some View { if let action { content.contentShape(Rectangle()).onTapGesture(perform: action) } else { content } }
}

extension Map where Content == EmptyView {
  public init(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil) {
    self.init(position: nil, initial: initialPosition, bounds: bounds, modes: interactionModes, marks: [])
  }
  public init<C: MapContent>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil,
                             @MapContentBuilder content: () -> C) {
    self.init(position: nil, initial: initialPosition, bounds: bounds, modes: interactionModes, marks: content()._marks)
  }
  public init<V: Hashable, C: MapContent>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>,
                                          scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) {
    self.init(position: nil, initial: initialPosition, bounds: bounds, modes: interactionModes, selected: selection.wrappedValue.map { AnyHashable($0) },
              select: { selection.wrappedValue = $0?.base as? V }, marks: content()._marks)
  }
  public init(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil) {
    self.init(position: position, initial: .automatic, bounds: bounds, modes: interactionModes, marks: [])
  }
  public init<C: MapContent>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil,
                             @MapContentBuilder content: () -> C) {
    self.init(position: position, initial: .automatic, bounds: bounds, modes: interactionModes, marks: content()._marks)
  }
  public init<V: Hashable, C: MapContent>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>,
                                          scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) {
    self.init(position: position, initial: .automatic, bounds: bounds, modes: interactionModes, selected: selection.wrappedValue.map { AnyHashable($0) },
              select: { selection.wrappedValue = $0?.base as? V }, marks: content()._marks)
  }
}

// MARK: The interface before iOS 17

public enum MapUserTrackingMode: Sendable { case none, follow }
@MainActor @preconcurrency public protocol MapAnnotationProtocol { var _marks: [_MapMark] { get } }
public struct MapPin: MapAnnotationProtocol {
  public let _marks: [_MapMark]
  public init(coordinate: CLLocationCoordinate2D, tint: Color? = nil) { _marks = Marker(coordinate: coordinate) { Circle().fill(Color.white).frame(width: 9, height: 9) }.tint(tint)._marks }
}
public struct MapMarker: MapAnnotationProtocol {
  public let _marks: [_MapMark]
  public init(coordinate: CLLocationCoordinate2D, tint: Color? = nil) { _marks = Marker(coordinate: coordinate) { Image(systemName: "mappin") }.tint(tint)._marks }
}
public struct MapAnnotation<Content: View>: MapAnnotationProtocol {
  public let _marks: [_MapMark]
  public init(coordinate: CLLocationCoordinate2D, anchorPoint: CGPoint = CGPoint(x: 0.5, y: 0.5), @ViewBuilder content: () -> Content) {
    _marks = Annotation(coordinate: coordinate, anchor: UnitPoint(x: anchorPoint.x, y: anchorPoint.y), content: content, label: { EmptyView() })._marks
  }
}
extension Map where Content == EmptyView {
  private init(_ position: Binding<MapCameraPosition>, _ modes: MapInteractionModes, _ showsUser: Bool, _ marks: [_MapMark]) {
    self.init(position: position, initial: .automatic, bounds: nil, modes: modes, marks: marks + (showsUser ? UserAnnotation()._marks : []))
  }
  private static func position(_ region: Binding<MKCoordinateRegion>) -> Binding<MapCameraPosition> {
    .init(get: { .region(region.wrappedValue) }, set: { if let new = $0.region { region.wrappedValue = new } })
  }
  private static func position(_ rect: Binding<MKMapRect>) -> Binding<MapCameraPosition> {
    .init(get: { .rect(rect.wrappedValue) }, set: { if let new = $0.region { rect.wrappedValue = new.mapRect } })
  }
  private static func marks<Items: RandomAccessCollection, A: MapAnnotationProtocol>(_ items: Items, _ content: (Items.Element) -> A) -> [_MapMark] where Items.Element: Identifiable {
    items.flatMap { item in content(item)._marks.map { var mark = $0; mark.id = AnyHashable(item.id); return mark } }
  }
  public init(coordinateRegion: Binding<MKCoordinateRegion>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false, userTrackingMode: Binding<MapUserTrackingMode>? = nil) {
    self.init(Self.position(coordinateRegion), interactionModes, showsUserLocation, [])
  }
  public init<Items: RandomAccessCollection, A: MapAnnotationProtocol>(coordinateRegion: Binding<MKCoordinateRegion>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false,
      userTrackingMode: Binding<MapUserTrackingMode>? = nil, annotationItems: Items, annotationContent: @escaping (Items.Element) -> A) where Items.Element: Identifiable {
    self.init(Self.position(coordinateRegion), interactionModes, showsUserLocation, Self.marks(annotationItems, annotationContent))
  }
  public init(mapRect: Binding<MKMapRect>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false, userTrackingMode: Binding<MapUserTrackingMode>? = nil) {
    self.init(Self.position(mapRect), interactionModes, showsUserLocation, [])
  }
  public init<Items: RandomAccessCollection, A: MapAnnotationProtocol>(mapRect: Binding<MKMapRect>, interactionModes: MapInteractionModes = .all, showsUserLocation: Bool = false,
      userTrackingMode: Binding<MapUserTrackingMode>? = nil, annotationItems: Items, annotationContent: @escaping (Items.Element) -> A) where Items.Element: Identifiable {
    self.init(Self.position(mapRect), interactionModes, showsUserLocation, Self.marks(annotationItems, annotationContent))
  }
}

// MARK: Style, controls and what the map reports

public struct MapStyle: Sendable {
  public enum Elevation: Sendable { case automatic, flat, realistic }
  public enum StandardEmphasis: Sendable { case automatic, muted }
  var type = MKMapType.standard
  public static var standard: Self { .init() }
  public static var imagery: Self { .init(type: .satellite) }
  public static var hybrid: Self { .init(type: .hybrid) }
  public static func standard(elevation: Elevation = .automatic, emphasis: StandardEmphasis = .automatic, pointsOfInterest: PointOfInterestCategories = .all, showsTraffic: Bool = false) -> Self { .standard }
  public static func imagery(elevation: Elevation = .automatic) -> Self { .imagery }
  public static func hybrid(elevation: Elevation = .automatic, pointsOfInterest: PointOfInterestCategories = .all, showsTraffic: Bool = false) -> Self { .hybrid }
}
public struct PointOfInterestCategories: Sendable {
  public static let all = Self(), excludingAll = Self()
  public static func including(_ categories: [MKPointOfInterestCategory]) -> Self { .init() }
  public static func excluding(_ categories: [MKPointOfInterestCategory]) -> Self { .init() }
}
public struct MapCameraUpdateContext: Sendable { public let camera: MapCamera, region: MKCoordinateRegion, rect: MKMapRect }
public enum MapCameraUpdateFrequency: Sendable { case continuous, onEnd }

struct MapSurroundings {
  var style = MapStyle.standard, controls = AnyView(EmptyView()), onChange: (Bool, (MapCameraUpdateContext) -> Void)?, link: MapLink?
}
private struct MapLookKey: EnvironmentKey { static var defaultValue: MapSurroundings { MainActor.assumeIsolated { .init() } } }
extension EnvironmentValues { var mapLook: MapSurroundings { get { self[MapLookKey.self] } set { self[MapLookKey.self] = newValue } } }
extension View {
  public func mapStyle(_ style: MapStyle) -> some View { transformEnvironment(\.mapLook) { $0.style = style } }
  public func mapControls<Controls: View>(@ViewBuilder _ controls: () -> Controls) -> some View {
    let all = AnyView(VStack(spacing: 8) { controls() })
    return transformEnvironment(\.mapLook) { $0.controls = all }
  }
  public func mapControlVisibility(_ visibility: Visibility) -> some View { transformEnvironment(\.mapLook) { if visibility == .hidden { $0.controls = AnyView(EmptyView()) } } }
  public func onMapCameraChange(frequency: MapCameraUpdateFrequency = .onEnd, _ action: @escaping (MapCameraUpdateContext) -> Void) -> some View {
    transformEnvironment(\.mapLook) { $0.onChange = (frequency == .continuous, action) }
  }
  public func onMapCameraChange(frequency: MapCameraUpdateFrequency = .onEnd, _ action: @escaping () -> Void) -> some View { onMapCameraChange(frequency: frequency) { _ in action() } }
  public func mapScope(_ scope: Namespace.ID) -> some View { self }
  public func lookAroundViewer(isPresented: Binding<Bool>, initialScene: MKLookAroundScene?, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, onDismiss: (() -> Void)? = nil) -> some View { self }
}

/// Apple shows the compass only while the map is turned, and the scale only while it zooms. Neither happens here.
public struct MapCompass: View { public init(scope: Namespace.ID? = nil) {}; public var body: some View { EmptyView() } }
public struct MapScaleView: View { public init(anchorEdge: HorizontalEdge = .leading, scope: Namespace.ID? = nil) {}; public var body: some View { EmptyView() } }
public struct MapPitchToggle: View { public init(scope: Namespace.ID? = nil) {}; public var body: some View { EmptyView() } }
public struct MapPitchSlider: View { public init(scope: Namespace.ID? = nil) {}; public var body: some View { EmptyView() } }
public struct MapZoomStepper: View { public init(scope: Namespace.ID? = nil) {}; public var body: some View { EmptyView() } }
public struct MapUserLocationButton: View {
  public init(scope: Namespace.ID? = nil) {}
  public var body: some View {
    Image(systemName: "location").font(.system(size: 17)).foregroundStyle(Color.accentColor).frame(width: 44, height: 44)
      .background(Color(white: 1).opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
  }
}

/// Lets a proxy ask the map around it, or inside it, about places.
final class MapLink { var projection: Projection? }
public struct MapProxy {
  let link: MapLink, frame: (CoordinateSpace) -> CGRect
  public func convert(_ point: CGPoint, from space: some CoordinateSpaceProtocol) -> CLLocationCoordinate2D? {
    let origin = frame(space.coordinateSpace).origin
    return link.projection?.coordinate(CGPoint(x: point.x - origin.x, y: point.y - origin.y))
  }
  public func convert(_ coordinate: CLLocationCoordinate2D, to space: some CoordinateSpaceProtocol) -> CGPoint? {
    let origin = frame(space.coordinateSpace).origin
    return link.projection.map { let p = $0.point(coordinate); return CGPoint(x: p.x + origin.x, y: p.y + origin.y) }
  }
  public func camera(framing region: MKCoordinateRegion) -> MapCamera? { .init(region.mapRect) }
  public func camera(framing rect: MKMapRect) -> MapCamera? { .init(rect) }
}
public struct MapReader<Content: View>: View {
  private let content: (MapProxy) -> Content
  @State private var link = MapLink()
  public init(@ViewBuilder content: @escaping (MapProxy) -> Content) { self.content = content }
  public var body: some View {
    GeometryReader { geometry in
      content(MapProxy(link: link) { geometry.frame(in: $0) }).transformEnvironment(\.mapLook) { $0.link = link }
        .frame(width: geometry.size.width, height: geometry.size.height)
    }
  }
}

/// Street pictures come from Apple's servers, so this says what Apple's says where it has none.
public struct LookAroundPreview: View {
  public init(scene: Binding<MKLookAroundScene?>, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, badgePosition: MKLookAroundBadgePosition = .topLeading) {}
  public init(initialScene: MKLookAroundScene?, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, badgePosition: MKLookAroundBadgePosition = .topLeading) {}
  public var body: some View {
    ZStack { Color.gray.opacity(0.25); Text("No Look Around Available").font(.footnote).foregroundStyle(.secondary) }
  }
}
