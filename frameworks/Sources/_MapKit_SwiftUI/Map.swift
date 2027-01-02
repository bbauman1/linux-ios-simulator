import Combine
@_spi(SwiftUI) import MapKit
@_spi(Builders) import SwiftUI
import UIKit

// `Map`: MapKit's picture of the ground, and the app's own content as SwiftUI views on it.

// MARK: Where the map looks

public struct MapCamera: Hashable, Sendable {
  public var centerCoordinate: CLLocationCoordinate2D, distance: Double, heading: Double, pitch: Double
  public init(centerCoordinate: CLLocationCoordinate2D, distance: Double, heading: Double = 0, pitch: Double = 0) {
    self.centerCoordinate = centerCoordinate; self.distance = distance; self.heading = heading; self.pitch = pitch
  }
  public init(_ camera: MKMapCamera) { self.init(centerCoordinate: camera.centerCoordinate, distance: camera.centerCoordinateDistance, heading: camera.heading, pitch: camera.pitch) }
  init(_ seen: Projection) { self.init(centerCoordinate: seen.center.coordinate, distance: seen.meters, heading: seen.heading, pitch: seen.pitch) }
  init(_ rect: MKMapRect, in size: CGSize) { self.init(Projection(rect, in: size.height > 0 ? size : CGSize(width: 1, height: 1))) }
  public static func == (a: Self, b: Self) -> Bool {
    a.centerCoordinate.latitude == b.centerCoordinate.latitude && a.centerCoordinate.longitude == b.centerCoordinate.longitude
      && a.distance == b.distance && a.heading == b.heading && a.pitch == b.pitch
  }
  public func hash(into hasher: inout Hasher) { hasher.combine(centerCoordinate.latitude); hasher.combine(centerCoordinate.longitude); hasher.combine(distance); hasher.combine(heading); hasher.combine(pitch) }
}

public struct MapCameraPosition: Equatable, @unchecked Sendable {
  indirect enum Kind { case automatic, region(MKCoordinateRegion), rect(MKMapRect), camera(MapCamera), item(MKMapItem)
    /// Where fingers moved the map. An app only learns that they did, as with Apple.
    case moved(MKCoordinateRegion), user(follows: Bool, fallback: MapCameraPosition) }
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

  public static func == (a: Self, b: Self) -> Bool {
    guard a.positionedByUser == b.positionedByUser else { return false }
    switch (a.kind, b.kind) {
    case (.automatic, .automatic), (.moved, .moved): return true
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
  let limits: MKMapRect?, nearest: Double?, farthest: Double?
  public init(centerCoordinateBounds: MKCoordinateRegion, minimumDistance: Double? = nil, maximumDistance: Double? = nil) { self.init(centerCoordinateBounds: centerCoordinateBounds.mapRect, minimumDistance: minimumDistance, maximumDistance: maximumDistance) }
  public init(centerCoordinateBounds: MKMapRect, minimumDistance: Double? = nil, maximumDistance: Double? = nil) { limits = centerCoordinateBounds.isNull ? nil : centerCoordinateBounds; nearest = minimumDistance; farthest = maximumDistance }
  public init(minimumDistance: Double? = nil, maximumDistance: Double? = nil) { limits = nil; nearest = minimumDistance; farthest = maximumDistance }
  func holding(_ seen: Projection) -> Projection {
    var seen = seen
    let meters = seen.meters
    if let nearest, meters < nearest { seen.scale *= nearest / meters }
    if let farthest, meters > farthest { seen.scale *= farthest / meters }
    if let limits { seen.center.x = min(max(seen.center.x, limits.minX), limits.maxX); seen.center.y = min(max(seen.center.y, limits.minY), limits.maxY) }
    return seen
  }
}

// MARK: The map

/// What a map keeps while it is on the screen. Controls and proxies ask it too.
@MainActor final class MapModel: ObservableObject {
  let objectWillChange = ObservableObjectPublisher()
  /// Where the map is going, and where it was last drawn.
  private(set) var goal: Projection?
  var shown: Projection?, insets = EdgeInsets()
  private(set) var turn = 0.0, isMoved = false
  let feed = PictureFeed()
  var location: CLLocation?, heading: CLHeading?, ground: Image?, names: Image?, whole: Image?, drawn: Picture?
  private var position: MapCameraPosition?, content = MKMapRect.null, wrote: MKCoordinateRegion?, there: CLLocation?, looked: Double?, locations: Locations?, isWaiting = false, changes = 0
  var write: ((MapCameraPosition) -> Void)?, bounds: MapCameraBounds?, tell: ((Projection, Bool) -> Void)?

  init() { feed.onChange = { [weak self] in self?.pictureCame() } }
  private static var scoped: [Namespace.ID: MapModel] = [:]
  static func of(_ scope: Namespace.ID?) -> MapModel {
    guard let scope else { return MapModel() }
    if let model = scoped[scope] { return model }
    let model = MapModel(); scoped[scope] = model; return model
  }

  private final class Locations: NSObject, CLLocationManagerDelegate {
    let manager = CLLocationManager(), found: (CLLocation?) -> Void
    var turned: ((CLHeading) -> Void)?
    init(_ found: @escaping (CLLocation?) -> Void) { self.found = found; super.init(); manager.delegate = self; manager.startUpdatingLocation(); manager.startUpdatingHeading() }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) { turned?(newHeading) }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { found(manager.location) }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) { found(locations.last) }
  }
  func locate() {
    guard locations == nil else { return }
    location = CLLocationManager().location
    locations = Locations { [weak self] place in MainActor.assumeIsolated { guard let self, let place else { return }; self.location = place; self.changed() } }
    locations?.turned = { [weak self] heading in MainActor.assumeIsolated { self?.heading = heading; self?.changed() } }
  }
  /// Views are told once per turn of the run loop, and never while they are being made.
  func changed() {
    guard !isWaiting else { return }
    isWaiting = true
    DispatchQueue.main.async { MainActor.assumeIsolated { self.isWaiting = false; self.objectWillChange.send() } }
  }
  /// Where markers stand. Nil for those that travel over the map: each step would draw it again, so names leave them no room.
  var places: [AnyHashable: SIMD2<Double>?] = [:]
  private func pictureCame() {
    guard let picture = feed.picture, picture !== drawn else { return }
    drawn = picture
    ground = Image(decorative: picture.ground, scale: picture.scene.pixels); names = picture.names.map { Image(decorative: $0, scale: picture.scene.pixels) }
    whole = picture.whole.map { Image(decorative: $0, scale: picture.scene.pixels) }
    changed()
  }

  private func target(_ position: MapCameraPosition, _ size: CGSize) -> Projection? {
    func fit(_ rect: MKMapRect) -> Projection { .fitting(rect, in: size, top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing) }
    switch position.kind {
    case .automatic:
      if content.isNull { return fit(MKCoordinateRegion(center: .init(latitude: 39.5, longitude: -98.35), span: .init(latitudeDelta: 50, longitudeDelta: 60)).mapRect) }
      return fit(.around([content.origin.coordinate, MKMapPoint(x: content.maxX, y: content.maxY).coordinate]))
    case .region(let region), .moved(let region): return fit(Projection.rect(around: region))
    case .rect(let rect): return fit(rect)
    case .camera(let camera): return Projection(lookingAt: camera.centerCoordinate, from: camera.distance, in: size, heading: camera.heading, pitch: camera.pitch).inside(top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing)
    case .item(let item): return fit(.around([item.placemark.coordinate]))
    case .user(let turns, let fallback):
      locate()
      guard let location else { return target(fallback, size) }
      var seen = fit(.around([location.coordinate]))
      if turns, let heading { let place = seen.point(location.coordinate); seen.set(heading: heading.magneticHeading, pitch: 0); seen = seen.dragged(from: seen.point(location.coordinate), to: place) }
      return seen
    }
  }
  /// Where the map should be now. It stays where it is until the app asks for something new.
  func aim(_ new: MapCameraPosition, _ marks: [_MapMark], _ size: CGSize) -> Projection {
    var bounds = MKMapRect.null
    for mark in marks { bounds = bounds.union(mark.bounds) }
    var isNew = goal == nil || new != position
    if isNew, case .moved = new.kind, goal != nil { isNew = false }
    if isNew, let wrote, case .region(let region) = new.kind, region.mapRect == wrote.mapRect { isNew = false }
    if isNew { isMoved = false }
    if !isMoved {
      if case .automatic = new.kind, bounds != content { isNew = true }
      if new.followsUserLocation, location?.coordinate.latitude != there?.coordinate.latitude || location?.coordinate.longitude != there?.coordinate.longitude { isNew = true }
      if case .user(true, _) = new.kind, heading?.magneticHeading != looked { isNew = true }
    }
    position = new; content = bounds
    if !isNew, let goal {
      if goal.size == size { return goal }
      if isMoved { set(Projection(center: goal.center, scale: goal.scale, size: size, heading: goal.heading, pitch: goal.pitch)); return self.goal! }
    }
    let next = target(new, size)!
    there = location; looked = heading?.magneticHeading
    set(self.bounds?.holding(next) ?? next)
    return goal!
  }
  private func set(_ new: Projection) {
    // The short way round
    turn += remainder(new.heading - turn, 360)
    goal = new
  }
  /// Moved by a finger or a control.
  func move(to new: Projection) {
    player?.invalidate(); player = nil
    let new = bounds?.holding(new) ?? new
    set(new); isMoved = true
    let region = inner(new).region
    wrote = region
    write?(.init(kind: .moved(region), positionedByUser: true))
    objectWillChange.send()
  }
  private var player: Timer?
  /// Moves the camera along keyframes, until a finger or a control moves the map.
  func play(_ path: (MapCamera) -> (duration: Double, camera: (Double) -> MapCamera)) {
    guard let from = goal else { return }
    let steps = path(MapCamera(inner(from))), start = Date()
    player?.invalidate()
    player = Timer.scheduledTimer(withTimeInterval: 1 / 60, repeats: true) { [weak self] timer in MainActor.assumeIsolated {
      guard let self, let goal = self.goal else { return timer.invalidate() }
      let time = min(Date().timeIntervalSince(start), steps.duration), camera = steps.camera(time)
      self.set(self.target(.camera(camera), goal.size)!); self.isMoved = true
      if time >= steps.duration { timer.invalidate(); self.player = nil; self.write?(.camera(camera)) }
      self.objectWillChange.send()
    } }
  }
  /// Without what bars cover.
  func inner(_ seen: Projection) -> Projection {
    var new = seen
    new.size = CGSize(width: max(seen.size.width - insets.leading - insets.trailing, 1), height: max(seen.size.height - insets.top - insets.bottom, 1)); new.eye = seen.eye
    new.center = seen.mapPoint(CGPoint(x: insets.leading + new.size.width / 2, y: insets.top + new.size.height / 2))
    return new
  }
  func noticed(_ seen: Projection) {
    tell?(inner(seen), false)
    changes += 1
    let change = changes
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { MainActor.assumeIsolated { if change == self.changes { self.tell?(self.inner(seen), true) } } }
  }
}

public struct Map<Content: View>: View {
  let position: Binding<MapCameraPosition>?, initial: MapCameraPosition
  let modes: MapInteractionModes, bounds: MapCameraBounds?, marks: [_MapMark]
  let selected: AnyHashable?, select: ((AnyHashable?) -> Void)?, takesFeatures: Bool
  /// The older kind of map stays inside the safe area.
  var isOld = false
  @StateObject private var model: MapModel
  @Environment(\.mapLook) private var look
  @Environment(\.mapFeatureIsDisabled) private var isDisabled

  init(position: Binding<MapCameraPosition>?, initial: MapCameraPosition, bounds: MapCameraBounds?, modes: MapInteractionModes, scope: Namespace.ID? = nil, selected: AnyHashable? = nil, select: ((AnyHashable?) -> Void)? = nil, takesFeatures: Bool = false, marks: [_MapMark]) {
    self.position = position; self.initial = initial; self.bounds = bounds; self.modes = modes; self.selected = selected; self.select = select; self.takesFeatures = takesFeatures; self.marks = marks
    _model = StateObject(wrappedValue: MapModel.of(scope))
  }
  public var body: some View {
    GeometryReader { geometry in
      let edges = isOld ? EdgeInsets() : geometry.safeAreaInsets
      let size = CGSize(width: geometry.size.width + edges.leading + edges.trailing, height: geometry.size.height + edges.top + edges.bottom)
      if geometry.size.width > 0, geometry.size.height > 0 {
        let goal = prepare(size, edges)
        MapStage(numbers: .init(goal, model.turn), size: size, insets: edges, modes: modes, marks: marks, selected: selected, select: select, takesFeatures: takesFeatures, model: model)
          .frame(width: size.width, height: size.height)
          .offset(x: -edges.leading, y: -edges.top)
          .onChange(of: look.play?.count ?? 0) { if let play = look.play { model.play(play.path) } }
      }
    }
  }
  private func prepare(_ size: CGSize, _ edges: EdgeInsets) -> Projection {
    model.insets = edges; model.bounds = bounds
    model.write = position.map { position in { position.wrappedValue = $0 } }
    model.tell = look.onChange.map { change in { seen, ended in if ended != change.0 { change.1(.init(camera: .init(seen), region: seen.region, rect: seen.bounds)) } } }
    look.link?.model = model
    return model.aim(position?.wrappedValue ?? initial, marks, size)
  }
}

/// What SwiftUI animates when the camera moves.
struct MapNumbers: VectorArithmetic {
  var x = 0.0, y = 0.0, level = 0.0, heading = 0.0, pitch = 0.0
  init(_ seen: Projection, _ turn: Double) { x = seen.center.x; y = seen.center.y; level = log2(seen.scale); heading = turn; pitch = seen.pitch }
  private init(_ x: Double, _ y: Double, _ level: Double, _ heading: Double, _ pitch: Double) { self.x = x; self.y = y; self.level = level; self.heading = heading; self.pitch = pitch }
  static let zero = Self(0, 0, 0, 0, 0)
  static func + (a: Self, b: Self) -> Self { .init(a.x + b.x, a.y + b.y, a.level + b.level, a.heading + b.heading, a.pitch + b.pitch) }
  static func - (a: Self, b: Self) -> Self { .init(a.x - b.x, a.y - b.y, a.level - b.level, a.heading - b.heading, a.pitch - b.pitch) }
  mutating func scale(by k: Double) { x *= k; y *= k; level *= k; heading *= k; pitch *= k }
  var magnitudeSquared: Double { x * x + y * y + level * level + heading * heading + pitch * pitch }
  func projection(_ size: CGSize) -> Projection { .init(center: .init(x: x, y: y), scale: pow(2, level), size: size, heading: heading, pitch: pitch) }
}

struct MapStage: View, Animatable {
  var numbers: MapNumbers
  let size: CGSize, insets: EdgeInsets, modes: MapInteractionModes, marks: [_MapMark], selected: AnyHashable?, select: ((AnyHashable?) -> Void)?, takesFeatures: Bool
  @ObservedObject var model: MapModel
  @State private var start: Projection?
  /// The map when two fingers came down, and whether they tilt it, once that is clear.
  @State private var pinched: (from: Projection, tilts: Bool?)?
  @State private var found: (key: AnyHashable, item: MKMapItem)?
  @State private var asked: AnyHashable?
  @Environment(\.mapFeatureAccessory) private var featureAccessory
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.displayScale) private var pixels
  @Environment(\.mapLook) private var look
  @Environment(\.mapFeatureIsDisabled) private var isDisabled
  nonisolated var animatableData: MapNumbers { get { numbers } set { numbers = newValue } }

  init(numbers: MapNumbers, size: CGSize, insets: EdgeInsets, modes: MapInteractionModes, marks: [_MapMark], selected: AnyHashable?, select: ((AnyHashable?) -> Void)?, takesFeatures: Bool, model: MapModel) {
    self.numbers = numbers; self.size = size; self.insets = insets; self.modes = modes; self.marks = marks; self.selected = selected; self.select = select; self.takesFeatures = takesFeatures; self.model = model
  }

  var body: some View {
    let projection = show()
    ZStack(alignment: .topLeading) {
      ZStack {
        Color(red: colorScheme == .dark ? 0.15 : 0.97, green: colorScheme == .dark ? 0.16 : 0.96, blue: colorScheme == .dark ? 0.18 : 0.93)
        let low = shapes(.aboveRoads)
        if low.isEmpty, let whole = model.whole { layer(whole, projection) } else {
          layer(model.ground, projection)
          ForEach(low) { outline($0, projection) }
          layer(model.names, projection)
        }
        ForEach(shapes(.aboveLabels)) { outline($0, projection) }
      }
      .frame(width: size.width, height: size.height)
      .contentShape(Rectangle())
      .modifier(SelectingFeature(action: select.map { select in { p in
        let spot = takesFeatures ? model.feed.spot(at: p, in: projection) : nil, feature = spot.map(MapFeature.init).flatMap { isDisabled($0) ? nil : $0 }
        if feature != nil || selected != nil { select(feature.map { AnyHashable($0) }) }
      } }))
      let pins = pins, titled = titled(pins, projection)
      ForEach(pins) { pin in view(pin, hasTitle: titled.contains(pin.id)).position(projection.point(pin.place)) }
      if let card, !needsSheet(card.style) { bubble(card.item, card.style).position(projection.point(card.item.placemark.coordinate)) }
    }
    .frame(width: size.width, height: size.height)
    .overlay(alignment: .bottomLeading) {
      Text(verbatim: model.drawn?.credit ?? "").font(.system(size: 8.5)).foregroundStyle(isDark ? Color.white.opacity(0.6) : Color.black.opacity(0.45)).lineLimit(1)
        .padding(.leading, insets.leading + 8).padding(.bottom, max(insets.bottom, 4)).allowsHitTesting(false)
    }
    .overlay(alignment: .topTrailing) { look.controls.environment(\.mapModel, model).environment(\.isOnMap, true).padding(8).padding(.top, insets.top).padding(.trailing, insets.trailing) }
    .overlayPreferenceValue(ScaleKey.self, alignment: .topLeading) { scale in
      if let scale { MapScaleView(anchorEdge: scale.edge, scope: scale.scope).environment(\.mapModel, model).padding(8).padding(.top, insets.top).padding(.leading, insets.leading) }
    }
    .clipped()
    .sheet(isPresented: Binding(get: { card.map { needsSheet($0.style) } ?? false }, set: { if !$0 { select?(nil) } })) { CardPage(item: card?.item, displaysMap: false) { select?(nil) } }
    .onChange(of: selected) { _, new in look(up: new) }
    .onAppear { look(up: selected) }
    .contentShape(Rectangle())
    .gesture(DragGesture(minimumDistance: 4).onChanged { drag in
      let base = start ?? model.shown ?? projection
      if start == nil { start = base }
      model.move(to: base.dragged(from: drag.startLocation, to: drag.location))
    }.onEnded { drag in
      let base = start ?? projection, dx = drag.predictedEndLocation.x - drag.location.x, dy = drag.predictedEndLocation.y - drag.location.y, way = hypot(dx, dy)
      start = nil
      if way > 20 {
        let less = min(0.4, 1200 / way), end = CGPoint(x: drag.location.x + dx * less, y: drag.location.y + dy * less)
         // It stops sooner than a scroll view.
        withAnimation(.timingCurve(0.16, 0.8, 0.3, 1, duration: min(0.4 + way / 1000, 1.2))) { model.move(to: base.dragged(from: drag.startLocation, to: end)) }
      }
    }, isEnabled: modes.contains(.pan))
    .simultaneousGesture(_TwoFingerGesture().onChanged { fingers in
      let base = pinched?.from ?? model.shown ?? projection
      if pinched == nil { pinched = (base, nil); start = nil }
      follow(fingers, from: base)
    }.onEnded { _ in
      // A map that is almost straight snaps to north.
      if modes.contains(.rotate), pinched?.tilts == false, let now = model.goal, case let off = remainder(now.heading, 360), off != 0, abs(off) < 6 { withAnimation(.easeOut(duration: 0.25)) { var straight = now; straight.set(heading: 0, pitch: now.pitch); model.move(to: straight) } }
      pinched = nil
    }, isEnabled: !modes.isDisjoint(with: [.zoom, .rotate, .pitch]))
    .onAppear { model.noticed(projection) }
    .onChange(of: projection) { _, new in model.noticed(new) }
    .accessibilityElement(children: .contain)
  }
  // MARK: Cards

  private var card: (item: MKMapItem, style: MapItemDetailSelectionAccessoryStyle)? {
    guard let selected else { return nil }
    if selected.base is MapFeature { return featureAccessory.flatMap { style in found.flatMap { $0.key == selected ? ($0.item, style) : nil } } }
    return marks.first { $0.tag == selected && $0.item != nil }.flatMap { mark in mark.accessory.map { (mark.item!, $0) } }
  }
  /// The map's own places have only a name until they are looked up.
  private func look(up selected: AnyHashable?) {
    asked = selected
    guard featureAccessory != nil, let selected, let feature = selected.base as? MapFeature else { return }
    MKMapItemRequest(feature: feature).getMapItem { item, _ in MainActor.assumeIsolated { if asked == selected { found = item.map { (selected, $0) } } } }
  }
  /// Small maps have no room for a bubble.
  private func needsSheet(_ style: MapItemDetailSelectionAccessoryStyle) -> Bool { switch style.kind { case .sheet: true; case .automatic: size.width < 280 || size.height < 280; default: false } }
  @ViewBuilder private func bubble(_ item: MKMapItem, _ style: MapItemDetailSelectionAccessoryStyle) -> some View {
    switch style.kind {
    case .caption: Color.clear.frame(width: 0, height: 0).overlay(alignment: .top) { Button("Open in Maps") { item.openInMaps() }.font(.system(size: 11)).buttonStyle(.borderless).fixedSize().offset(y: 18) }
    case .callout(let callout): Color.clear.frame(width: 0, height: 0).overlay(alignment: .bottom) { CardBubble(item: item, style: callout, isLarge: size.height > 500).fixedSize().offset(y: -56) }
    default: Color.clear.frame(width: 0, height: 0).overlay(alignment: .bottom) { CardBubble(item: item, style: .automatic, isLarge: size.height > 500).fixedSize().offset(y: -56) }
    }
  }

  private func follow(_ fingers: _TwoFingerGesture.Value, from base: Projection) {
    let up = -fingers.moved.height, turned = fingers.rotation.degrees
    if pinched?.tilts == nil {
      // Fingers report one after the other, so moving both looks like a small turn at first.
      if abs(fingers.scale - 1) > 0.1 || abs(turned) > 9 { pinched?.tilts = false }
      else if abs(up) > 12, abs(up) > 1.5 * abs(fingers.moved.width) { pinched?.tilts = modes.contains(.pitch) }
      else { return }
    }
    if pinched?.tilts == true {
      var new = base
      new.set(heading: base.heading, pitch: min(max(base.pitch + up * 0.35, 0), 65))
      model.move(to: new)
    } else {
      let new = base.zoomed(by: modes.contains(.zoom) ? fingers.scale : 1, turnedBy: modes.contains(.rotate) ? -turned : 0, at: fingers.start)
      model.move(to: modes.contains(.pan) ? new.dragged(from: fingers.start, to: CGPoint(x: fingers.start.x + fingers.moved.width, y: fingers.start.y + fingers.moved.height)) : new)
    }
  }
  private var isDark: Bool { colorScheme == .dark || look.style.type != .standard }
  /// Asks for a picture of what shows now.
  private func show() -> Projection {
    let projection = numbers.projection(size), style = look.style
    model.shown = projection
    if marks.contains(where: { if case .user = $0.kind { true } else { false } }) { model.locate() }
    var scene = MKMapView.scene(projection, pixels: pixels, dark: colorScheme == .dark, type: style.type == .standard && style.isMuted ? .mutedStandard : style.type, buildings: true, places: true, filter: style.filter)
    scene.markers = markers
    model.feed.isJoined = !marks.contains { if case .shape = $0.kind { $0.level == .aboveRoads } else { false } }
    model.feed.want(scene)
    return projection
  }
  /// Where names of the map leave room.
  private var markers: [MapKit.Scene.Marker] {
    guard marks.count <= MapKit.Scene.mostMarkers else { return [] }
    var places: [AnyHashable: SIMD2<Double>?] = [:]
    defer { model.places = places }
    return marks.compactMap { mark in
      guard case .view(let place, let anchor, _) = mark.kind else { return nil }
      // How large an app's own view is isn't known here, so only its middle counts.
      var box = CGRect(x: -24 * anchor.x, y: -24 * anchor.y, width: 24, height: 24)
      if mark.title != nil {
        if anchor == .bottom { box = CGRect(x: -14, y: -34, width: 28, height: 34) }  // both shapes
        if !mark.hidesTitle { let room = Self.room(mark.words); box = box.union(CGRect(x: -room.width / 2, y: Self.titleGap(anchor), width: room.width, height: room.height + (anchor == .bottom ? 0 : 16))) }
      }
      let marker = MapKit.Scene.Marker(place, box)
      if let before = model.places[mark.id], before != marker.at { places[mark.id] = .some(nil); return nil }
      places[mark.id] = marker.at
      return marker
    }
  }
  @ViewBuilder private func layer(_ image: Image?, _ projection: Projection) -> some View {
    if let image, let scene = model.drawn?.scene {
      let old = scene.projection, move = projection.transform(from: old, pixels: scene.pixels), c = CGPoint(x: old.size.width / 2, y: old.size.height / 2)
      image.transformEffect(CGAffineTransform(translationX: -c.x, y: -c.y).concatenating(move).concatenating(CGAffineTransform(translationX: c.x, y: c.y)))
        .frame(width: size.width, height: size.height).allowsHitTesting(false)
    }
  }
  private func outline(_ item: Outline, _ projection: Projection) -> some View {
    let path = item.path(projection)
    return ZStack {
      if item.closed { path.fill(item.mark.fill ?? AnyShapeStyle(Color.blue.opacity(0.3)), style: FillStyle(eoFill: true)) }
      if let stroke = item.mark.stroke ?? (item.closed ? nil : item.mark.fill ?? AnyShapeStyle(Color.blue)) { path.stroke(stroke, style: item.closed || item.mark.stroke != nil ? item.mark.strokeStyle : StrokeStyle(lineWidth: 3)) }
    }
    .allowsHitTesting(false)
  }

  private struct Pin: Identifiable { let id: AnyHashable, mark: _MapMark, place: CLLocationCoordinate2D, anchor: UnitPoint, content: AnyView }
  private struct Outline: Identifiable { let id: AnyHashable, mark: _MapMark, closed: Bool, path: (Projection) -> Path }
  private var pins: [Pin] {
    let chosen = selected?.base as? MapFeature
    return (marks + (chosen.map { look.chosen?($0) ?? Self.marks($0) } ?? [])).compactMap {
      switch $0.kind {
      case .view(let place, let anchor, let content): Pin(id: $0.id, mark: $0, place: place, anchor: anchor, content: content)
      case .user(let anchor, let content): model.location.map { [mark = $0] in Pin(id: mark.id, mark: mark, place: $0.coordinate, anchor: anchor, content: content(.init(heading: model.heading, location: $0))) }
      case .shape: nil
      }
    }
  }
  /// The balloon over a place of the map that was tapped.
  private static func marks(_ feature: MapFeature) -> [_MapMark] {
    Marker(coordinate: feature.coordinate) { if let image = feature.image { image } else { PinGlyph() } }._marks.map { var mark = $0; mark.id = AnyHashable(feature); mark.title = feature.title.map { Text(verbatim: $0) }; mark.tag = AnyHashable(feature); mark.tint = feature.backgroundColor ?? .red; return mark }
  }
  private func shapes(_ level: MKOverlayLevel) -> [Outline] { marks.compactMap { if $0.level == level, case .shape(_, let closed, let path) = $0.kind { Outline(id: $0.id, mark: $0, closed: closed, path: path) } else { nil } } }

  private static var rooms: [String: CGSize] = [:]
  /// On up to two lines
  /// Titles stand lower under the round markers.
  private static func titleGap(_ anchor: UnitPoint) -> CGFloat { RoundMarker.isUsed && anchor == .bottom ? 2 + 1 + RoundMarker.titleGap : 2 }
  private static func room(_ words: String) -> CGSize {
    if let known = rooms[words] { return known }
    let size = NSAttributedString(string: words, attributes: [.font: UIFont.systemFont(ofSize: 11, weight: .semibold)]).boundingRect(with: CGSize(width: 120, height: 30), options: [.usesLineFragmentOrigin], context: nil).size
    if rooms.count > 5000 { rooms = [:] }
    rooms[words] = CGSize(width: size.width.rounded(.up), height: min(size.height.rounded(.up), 28))
    return rooms[words]!
  }
  /// The pins whose titles have room. The selected one comes first, then those further down, which stand in front.
  private func titled(_ pins: [Pin], _ projection: Projection) -> Set<AnyHashable> {
    let whole = CGRect(origin: .zero, size: size).insetBy(dx: -60, dy: -60)
    let seen = pins.map { ($0, projection.point($0.place)) }.filter { whole.contains($0.1) }
    let balloons = seen.map { pin, p in pin.anchor == .bottom ? CGRect(x: p.x - 12, y: p.y - 32, width: 24, height: 28) : CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8) }
    var taken: [CGRect] = [], result: Set<AnyHashable> = []
    func isChosen(_ pin: Pin) -> Bool { pin.mark.tag != nil && pin.mark.tag == selected }
    for i in seen.indices.sorted(by: { isChosen(seen[$0].0) != isChosen(seen[$1].0) ? isChosen(seen[$0].0) : seen[$0].1.y > seen[$1].1.y }) {
      let (pin, p) = seen[i]
      guard pin.mark.title != nil, !pin.mark.hidesTitle else { continue }
      let room = Self.room(pin.mark.words), box = CGRect(x: p.x - room.width / 2, y: p.y + Self.titleGap(pin.anchor), width: room.width, height: room.height)
      guard isChosen(pin) || !taken.contains(where: { $0.intersects(box) }) && !balloons.indices.contains(where: { $0 != i && balloons[$0].intersects(box) }) else { continue }
      taken.append(box); result.insert(pin.id)
    }
    return result
  }
  /// The content hangs on a point without a size, so that its anchor lies on the place whatever its size is.
  private func view(_ pin: Pin, hasTitle: Bool) -> some View {
    let anchor = Alignment(horizontal: pin.anchor.x < 0.25 ? .leading : pin.anchor.x > 0.75 ? .trailing : .center,
                           vertical: pin.anchor.y < 0.25 ? .top : pin.anchor.y > 0.75 ? .bottom : .center)
    let tag = pin.mark.tag, halo = isDark ? Color.black.opacity(0.7) : Color.white
    return Color.clear.frame(width: 0, height: 0).overlay(alignment: anchor) {
      pin.content
        .environment(\.markColor, pin.mark.tint.map { AnyShapeStyle($0) })
        .environment(\.markIsSelected, tag != nil && tag == selected)
        .modifier(Spoken(title: pin.mark.spoken, isButton: tag != nil && select != nil, isSelected: tag != nil && tag == selected))
        .overlay(alignment: .bottom) {
          if let title = pin.mark.title, hasTitle {
            title.font(.system(size: 11, weight: .semibold)).foregroundStyle(isDark ? Color.white : Color.black).shadow(color: halo, radius: 1).shadow(color: halo, radius: 1)
              .multilineTextAlignment(.center).lineLimit(2).frame(width: pin.mark.words.isEmpty ? nil : Self.room(pin.mark.words).width + 2).fixedSize().frame(height: 0, alignment: .top).offset(y: Self.titleGap(pin.anchor)).allowsHitTesting(false).accessibilityHidden(true)
          }
        }
        .fixedSize()
        .modifier(Selecting(action: tag == nil ? nil : select.map { select in { select(tag) } }))
    }
  }
}
private struct SelectingFeature: ViewModifier {
  let action: ((CGPoint) -> Void)?
  func body(content: Content) -> some View { if let action { content.contentShape(Rectangle()).onTapGesture(coordinateSpace: .local) { action($0) } } else { content } }
}
/// A marker with a name is one element, as large as its pin. Others are what their views are.
private struct Spoken: ViewModifier {
  let title: Text?, isButton: Bool, isSelected: Bool
  func body(content: Content) -> some View {
    if let title {
      content.accessibilityElement(children: .combine).accessibilityLabel(title)
        .accessibilityAddTraits(isButton ? isSelected ? [.isButton, .isSelected] : .isButton : [])
    } else { content }
  }
}
private struct Selecting: ViewModifier {
  let action: (() -> Void)?
  func body(content: Content) -> some View { if let action { content.contentShape(Rectangle()).onTapGesture(perform: action) } else { content } }
}

extension Map where Content == EmptyView {
  public init(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil) {
    self.init(position: nil, initial: initialPosition, bounds: bounds, modes: interactionModes, scope: scope, marks: [])
  }
  public init<C: MapContent>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil,
                             @MapContentBuilder content: () -> C) {
    self.init(position: nil, initial: initialPosition, bounds: bounds, modes: interactionModes, scope: scope, marks: content()._marks)
  }
  public init<V: Hashable, C: MapContent>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>,
                                          scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) {
    self.init(position: nil, initial: initialPosition, bounds: bounds, modes: interactionModes, scope: scope, selected: selection.wrappedValue.map(_key),
              select: { selection.wrappedValue = $0.flatMap(_value) }, takesFeatures: V.self == MapFeature.self || V.self is any _FeatureSelecting.Type, marks: _tagged(content()._marks, for: V.self))
  }
  public init<V: Hashable>(initialPosition: MapCameraPosition = .automatic, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>, scope: Namespace.ID? = nil) {
    self.init(initialPosition: initialPosition, bounds: bounds, interactionModes: interactionModes, selection: selection, scope: scope) { _MapMarks([]) }
  }
  public init<V: Hashable>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>, scope: Namespace.ID? = nil) {
    self.init(position: position, bounds: bounds, interactionModes: interactionModes, selection: selection, scope: scope) { _MapMarks([]) }
  }
  public init(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil) {
    self.init(position: position, initial: .automatic, bounds: bounds, modes: interactionModes, scope: scope, marks: [])
  }
  public init<C: MapContent>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, scope: Namespace.ID? = nil,
                             @MapContentBuilder content: () -> C) {
    self.init(position: position, initial: .automatic, bounds: bounds, modes: interactionModes, scope: scope, marks: content()._marks)
  }
  public init<V: Hashable, C: MapContent>(position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil, interactionModes: MapInteractionModes = .all, selection: Binding<V?>,
                                          scope: Namespace.ID? = nil, @MapContentBuilder content: () -> C) {
    self.init(position: position, initial: .automatic, bounds: bounds, modes: interactionModes, scope: scope, selected: selection.wrappedValue.map(_key),
              select: { selection.wrappedValue = $0.flatMap(_value) }, takesFeatures: V.self == MapFeature.self || V.self is any _FeatureSelecting.Type, marks: _tagged(content()._marks, for: V.self))
  }
}

// MARK: The interface before iOS 17

public enum MapUserTrackingMode: Sendable { case none, follow }
@MainActor @preconcurrency public protocol MapAnnotationProtocol { var _annotationData: _MapAnnotationData { get } }
/// What an annotation puts on the map. Apps carry it over when they wrap annotations of several kinds in a type of their own.
public struct _MapAnnotationData { let marks: [_MapMark] }
public struct MapPin: MapAnnotationProtocol {
  public let _annotationData: _MapAnnotationData
  public init(coordinate: CLLocationCoordinate2D, tint: Color? = nil) { _annotationData = .init(marks: Marker(coordinate: coordinate) { Circle().fill(Color.white).frame(width: 9, height: 9) }.tint(tint)._marks) }
}
public struct MapMarker: MapAnnotationProtocol {
  public let _annotationData: _MapAnnotationData
  public init(coordinate: CLLocationCoordinate2D, tint: Color? = nil) { _annotationData = .init(marks: Marker(coordinate: coordinate) { PinGlyph() }.tint(tint)._marks) }
}
public struct MapAnnotation<Content: View>: MapAnnotationProtocol {
  public let _annotationData: _MapAnnotationData
  public init(coordinate: CLLocationCoordinate2D, anchorPoint: CGPoint = CGPoint(x: 0.5, y: 0.5), @ViewBuilder content: () -> Content) {
    _annotationData = .init(marks: Annotation(coordinate: coordinate, anchor: UnitPoint(x: anchorPoint.x, y: anchorPoint.y), content: content, label: { EmptyView() })._marks)
  }
}
extension Map where Content == EmptyView {
  private init(_ position: Binding<MapCameraPosition>, _ modes: MapInteractionModes, _ showsUser: Bool, _ marks: [_MapMark]) {
    self.init(position: position, initial: .automatic, bounds: nil, modes: modes, marks: marks + (showsUser ? UserAnnotation()._marks : []))
    isOld = true
  }
  private static func position(_ region: Binding<MKCoordinateRegion>) -> Binding<MapCameraPosition> {
    .init(get: { .region(region.wrappedValue) }, set: { if case .moved(let new) = $0.kind { region.wrappedValue = new } })
  }
  private static func position(_ rect: Binding<MKMapRect>) -> Binding<MapCameraPosition> {
    .init(get: { .rect(rect.wrappedValue) }, set: { if case .moved(let new) = $0.kind { rect.wrappedValue = new.mapRect } })
  }
  private static func marks<Items: RandomAccessCollection, A: MapAnnotationProtocol>(_ items: Items, _ content: (Items.Element) -> A) -> [_MapMark] where Items.Element: Identifiable {
    items.flatMap { item in content(item)._annotationData.marks.map { var mark = $0; mark.id = AnyHashable(item.id); return mark } }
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
  var type = MKMapType.standard, isMuted = false, filter: MKPointOfInterestFilter?
  public static var standard: Self { .init() }
  public static var imagery: Self { .init(type: .satellite) }
  public static var hybrid: Self { .init(type: .hybrid) }
  public static func standard(elevation: Elevation = .automatic, emphasis: StandardEmphasis = .automatic, pointsOfInterest: PointOfInterestCategories = .all, showsTraffic: Bool = false) -> Self { .init(isMuted: emphasis == .muted, filter: pointsOfInterest.filter) }
  public static func imagery(elevation: Elevation = .automatic) -> Self { .imagery }
  public static func hybrid(elevation: Elevation = .automatic, pointsOfInterest: PointOfInterestCategories = .all, showsTraffic: Bool = false) -> Self { .init(type: .hybrid, filter: pointsOfInterest.filter) }
}
public struct PointOfInterestCategories: Sendable {
  var filter: MKPointOfInterestFilter?
  public static let all = Self(), excludingAll = Self(filter: .excludingAll)
  public static func including(_ categories: [MKPointOfInterestCategory]) -> Self { .init(filter: .init(including: categories)) }
  public static func excluding(_ categories: [MKPointOfInterestCategory]) -> Self { .init(filter: .init(excluding: categories)) }
}
public struct MapCameraUpdateContext: Sendable { public let camera: MapCamera, region: MKCoordinateRegion, rect: MKMapRect }
public enum MapCameraUpdateFrequency: Sendable { case continuous, onEnd }

struct MapSurroundings {
  var style = MapStyle.standard, controls = AnyView(MapCompass()), onChange: (Bool, (MapCameraUpdateContext) -> Void)?, link: MapLink?, chosen: ((MapFeature) -> [_MapMark])?
  /// The camera's keyframes, and how often their trigger has changed.
  var play: (count: Int, path: (MapCamera) -> (duration: Double, camera: (Double) -> MapCamera))?
}
private struct MapLookKey: EnvironmentKey { static var defaultValue: MapSurroundings { MainActor.assumeIsolated { .init() } } }
private struct CameraPlay<Trigger: Equatable, Path: Keyframes<MapCamera>>: ViewModifier {
  let trigger: Trigger, keyframes: (MapCamera) -> Path
  @State private var count = 0
  func body(content: Content) -> some View {
    content.transformEnvironment(\.mapLook) {
      $0.play = (count, { camera in let line = KeyframeTimeline(initialValue: camera, content: { keyframes(camera) }); return (line.duration, { line.value(time: $0) }) })
    }
    .onChange(of: trigger) { count += 1 }
  }
}
extension EnvironmentValues { var mapLook: MapSurroundings { get { self[MapLookKey.self] } set { self[MapLookKey.self] = newValue } } }
extension View {
  /// What a map shows where a place of its own is selected, in place of the balloon.
  public func mapFeatureSelectionContent<C: MapContent>(@MapContentBuilder content: @escaping (MapFeature) -> C) -> some View {
    transformEnvironment(\.mapLook) {
      $0.chosen = { feature in content(feature)._marks.map { var mark = $0; mark.id = AnyHashable([AnyHashable(feature), mark.id]); if mark.tag == nil { mark.tag = AnyHashable(feature) }; return mark } }
    }
  }
  public func mapStyle(_ style: MapStyle) -> some View { transformEnvironment(\.mapLook) { $0.style = style } }
  public func mapControls<Controls: View>(@ViewBuilder _ controls: () -> Controls) -> some View {
    let all = AnyView(ControlStack { controls() })
    return transformEnvironment(\.mapLook) { $0.controls = all }
  }
  public func mapControlVisibility(_ visibility: Visibility) -> some View { transformEnvironment(\.mapLook) { if visibility == .hidden { $0.controls = AnyView(EmptyView()) } } }
  public func onMapCameraChange(frequency: MapCameraUpdateFrequency = .onEnd, _ action: @escaping (MapCameraUpdateContext) -> Void) -> some View {
    transformEnvironment(\.mapLook) { $0.onChange = (frequency == .continuous, action) }
  }
  public func onMapCameraChange(frequency: MapCameraUpdateFrequency = .onEnd, _ action: @escaping () -> Void) -> some View { onMapCameraChange(frequency: frequency) { _ in action() } }
  /// Moves the camera along keyframes each time the trigger changes.
  public func mapCameraKeyframeAnimator(trigger: some Equatable, @KeyframesBuilder<MapCamera> keyframes: @escaping (MapCamera) -> some Keyframes<MapCamera>) -> some View {
    modifier(CameraPlay(trigger: trigger, keyframes: keyframes))
  }
  /// Controls outside of a map find it by its scope.
  public func mapScope(_ scope: Namespace.ID) -> some View { environment(\.mapModel, MapModel.of(scope)) }
  public func lookAroundViewer(isPresented: Binding<Bool>, initialScene: MKLookAroundScene?, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, onDismiss: (() -> Void)? = nil) -> some View {
    fullScreenCover(isPresented: isPresented, onDismiss: onDismiss) { LookAroundPage() }
  }
  public func lookAroundViewer(isPresented: Binding<Bool>, scene: Binding<MKLookAroundScene?>, allowsNavigation: Bool = true, showsRoadLabels: Bool = true, pointsOfInterest: PointOfInterestCategories = .all, onDismiss: (() -> Void)? = nil) -> some View {
    lookAroundViewer(isPresented: isPresented, initialScene: scene.wrappedValue, onDismiss: onDismiss)
  }
}

private struct MapModelKey: EnvironmentKey { static var defaultValue: MapModel? { nil } }
extension EnvironmentValues { var mapModel: MapModel? { get { self[MapModelKey.self] } set { self[MapModelKey.self] = newValue } } }
/// On a map, the scale is at the leading edge and everything else at the trailing one. So the scale among the controls only tells that it is wanted.
private struct IsOnMapKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isOnMap: Bool { get { self[IsOnMapKey.self] } set { self[IsOnMapKey.self] = newValue } } }
private struct ScaleKey: PreferenceKey {
  /// Not the view itself: nothing can tell that two views are the same, and a value that seems new each time never comes to rest.
  struct Wish: Equatable { let edge: HorizontalEdge, scope: Namespace.ID? }
  static var defaultValue: Wish? { nil }
  static func reduce(value: inout Wish?, nextValue: () -> Wish?) { value = value ?? nextValue() }
}
/// Controls below each other, with no gap for those that show nothing.
private struct ControlStack: Layout {
  private func sizes(_ views: Subviews) -> [CGSize] { views.map { $0.sizeThatFits(.unspecified) } }
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let seen = sizes(subviews).filter { $0.height > 0 }
    return CGSize(width: seen.map(\.width).max() ?? 0, height: seen.map(\.height).reduce(0, +) + 8 * CGFloat(max(seen.count - 1, 0)))
  }
  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    var y = bounds.minY
    for (view, size) in zip(subviews, sizes(subviews)) {
      view.place(at: CGPoint(x: bounds.midX, y: y), anchor: .top, proposal: ProposedViewSize(size))
      if size.height > 0 { y += size.height + 8 }
    }
  }
}
/// A control, with the map that it belongs to.
private struct Controlling<Control: View>: View {
  let scope: Namespace.ID?, control: (MapModel, Projection) -> Control
  init(scope: Namespace.ID?, @ViewBuilder control: @escaping (MapModel, Projection) -> Control) { self.scope = scope; self.control = control }
  @Environment(\.mapModel) private var around
  private struct Watching: View {
    @ObservedObject var model: MapModel
    let control: (MapModel, Projection) -> Control
    var body: some View { if let seen = model.goal { control(model, seen) } }
  }
  var body: some View { if let model = scope.map({ MapModel.of($0) }) ?? around { Watching(model: model, control: control) } }
}
private struct ControlLook: ViewModifier {
  @Environment(\.colorScheme) private var colorScheme
  func body(content: Content) -> some View {
    content.foregroundStyle(.tint).frame(width: 44, height: 44)
      .background(Color(white: colorScheme == .dark ? 0.17 : 1).opacity(0.93), in: RoundedRectangle(cornerRadius: 8)).shadow(color: .black.opacity(0.12), radius: 4)
  }
}
/// Shows once the map is turned. A tap turns it back.
public struct MapCompass: View {
  let scope: Namespace.ID?
  @Environment(\.colorScheme) private var colorScheme
  public init(scope: Namespace.ID? = nil) { self.scope = scope }
  public var body: some View {
    Controlling(scope: scope) { model, seen in
      if seen.heading != 0 {
        Button { withAnimation { var new = seen; new.set(heading: 0, pitch: new.pitch); model.move(to: new) } } label: {
          ZStack {
            Circle().fill(Color(white: colorScheme == .dark ? 0.17 : 1).opacity(0.93)).shadow(color: .black.opacity(0.12), radius: 4)
            Path { $0.addLines([CGPoint(x: 22, y: 3), CGPoint(x: 26, y: 10), CGPoint(x: 18, y: 10)]); $0.closeSubpath() }.fill(Color.red)
            Text(verbatim: "N").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.primary)
          }
          .frame(width: 44, height: 44).rotationEffect(.degrees(-model.turn))
        }
        .buttonStyle(.plain).accessibilityLabel(Text(verbatim: "Compass"))
      }
    }
  }
}
public struct MapScaleView: View {
  let scope: Namespace.ID?, edge: HorizontalEdge
  public init(anchorEdge: HorizontalEdge = .leading, scope: Namespace.ID? = nil) { self.scope = scope; edge = anchorEdge }
  @Environment(\.isOnMap) private var isOnMap
  public var body: some View {
    if isOnMap { Color.clear.frame(width: 0, height: 0).preference(key: ScaleKey.self, value: .init(edge: edge, scope: scope)) } else { scale }
  }
  private var scale: some View {
    Controlling(scope: scope) { _, seen in
      let bar = scaleBar(seen, most: 100)
      VStack(alignment: edge == .leading ? .leading : .trailing, spacing: 1) {
        HStack(spacing: 0) { Text(verbatim: "0"); Spacer(minLength: 4); Text(verbatim: bar.text).fixedSize() }.font(.system(size: 10, weight: .medium)).frame(width: bar.width + 24)
        Capsule().fill(Color.primary.opacity(0.75)).frame(width: bar.width, height: 4).padding(.horizontal, 4)
      }
      .accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: "Scale")).accessibilityValue(Text(verbatim: bar.text))
    }
  }
}
/// Leans the map back, and lays it flat again.
public struct MapPitchToggle: View {
  let scope: Namespace.ID?
  public init(scope: Namespace.ID? = nil) { self.scope = scope }
  public var body: some View {
    Controlling(scope: scope) { model, seen in
      Button { withAnimation { var new = seen; new.set(heading: new.heading, pitch: new.pitch > 0 ? 0 : 55); model.move(to: new) } } label: {
        Text(verbatim: seen.pitch > 0 ? "2D" : "3D").font(.system(size: 16, weight: .medium)).modifier(ControlLook())
      }
      .buttonStyle(.plain)
    }
  }
}
/// The name it had first.
public typealias MapPitchButton = MapPitchToggle
public struct MapPitchSlider: View { public init(scope: Namespace.ID? = nil) {}; public var body: some View { EmptyView() } }
public struct MapZoomStepper: View { public init(scope: Namespace.ID? = nil) {}; public var body: some View { EmptyView() } }
public struct MapUserLocationButton: View {
  let scope: Namespace.ID?
  public init(scope: Namespace.ID? = nil) { self.scope = scope }
  public var body: some View {
    Controlling(scope: scope) { model, seen in
      Button {
        model.locate()
        if let place = model.location { withAnimation { model.move(to: Projection.fitting(.around([place.coordinate]), in: seen.size, top: model.insets.top, left: 0, bottom: model.insets.bottom, right: 0)) } }
      } label: { Image(systemName: "location").font(.system(size: 17)).modifier(ControlLook()) }
      .buttonStyle(.plain).accessibilityLabel(Text(verbatim: "Tracking"))
    }
  }
}

/// Lets a proxy ask the map around it, or inside it, about places.
final class MapLink { weak var model: MapModel? }
@preconcurrency @MainActor public struct MapProxy {
  let link: MapLink, frame: (CoordinateSpace) -> CGRect
  /// The map can begin outside of the proxy's own frame, below a bar.
  private func origin(_ space: some CoordinateSpaceProtocol) -> CGPoint {
    let origin = space.coordinateSpace == .local ? .zero : frame(space.coordinateSpace).origin, insets = link.model?.insets ?? EdgeInsets()
    return CGPoint(x: origin.x - insets.leading, y: origin.y - insets.top)
  }
  public func convert(_ point: CGPoint, from space: some CoordinateSpaceProtocol) -> CLLocationCoordinate2D? {
    let origin = origin(space)
    return (link.model?.shown ?? link.model?.goal)?.coordinate(CGPoint(x: point.x - origin.x, y: point.y - origin.y))
  }
  public func convert(_ coordinate: CLLocationCoordinate2D, to space: some CoordinateSpaceProtocol) -> CGPoint? {
    let origin = origin(space)
    return (link.model?.shown ?? link.model?.goal).map { let p = $0.point(coordinate); return CGPoint(x: p.x + origin.x, y: p.y + origin.y) }
  }
  public func camera(framing region: MKCoordinateRegion) -> MapCamera? { camera(framing: region.mapRect) }
  public func camera(framing rect: MKMapRect) -> MapCamera? { link.model?.goal.map { .init(rect, in: $0.size) } }
  public func camera(framing item: MKMapItem, allowPitch: Bool = true) -> MapCamera? { camera(framing: MKMapRect.around([item.placemark.coordinate])) }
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

/// The page has a button, so that nobody is stuck on it.
private struct LookAroundPage: View {
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    LookAroundPreview(initialScene: nil).ignoresSafeArea()
      .overlay(alignment: .topTrailing) { Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title).foregroundStyle(.secondary) }.accessibilityLabel("Close").padding() }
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
