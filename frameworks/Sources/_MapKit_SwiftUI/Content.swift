@_exported import MapKit
@_spi(SwiftUI) import MapKit
@_spi(Builders) import SwiftUI

// What goes inside `Map { … }`. Everything becomes a list of marks, which the map then draws.

/// One pin, view or shape on the map.
public struct _MapMark {
  enum Kind {
    case view(CLLocationCoordinate2D, UnitPoint, AnyView)
    /// The shape in map points, so that the map can fit it, and how to draw it on the view.
    case shape(MKMapRect, closed: Bool, (Projection) -> Path)
    /// Where the device is, once that is known.
    case user(UnitPoint, (UserLocation) -> AnyView)
  }
  var id: AnyHashable, kind: Kind
  var tag: AnyHashable? = nil
  /// The ids that `ForEach` gave it, the innermost first. One of them stands in for a tag, if it has the type of the selection.
  var ids: [AnyHashable] = []
  var fill: AnyShapeStyle?, stroke: AnyShapeStyle?, strokeStyle = StrokeStyle(lineWidth: 2)
  var tint: Color?, hidesTitle = false
  /// `words` are the title's, to find out how much room it takes.
  /// The place that a card tells more about, and how.
  var item: MKMapItem?, accessory: MapItemDetailSelectionAccessoryStyle?
  /// What the marker is called where it is read out, also while the title doesn't show.
  var spoken: Text? { if case .user = kind { Text(verbatim: "My Location") } else { title } }
  var title: Text?, words = "", level = MKOverlayLevel.aboveRoads
  var bounds: MKMapRect {
    switch kind {
    case .view(let place, _, _): .init(origin: .init(place), size: .init())
    case .shape(let rect, _, _): rect
    case .user: CLLocationManager().location.map { .init(origin: .init($0.coordinate), size: .init()) } ?? .null
    }
  }
}

@MainActor @preconcurrency public protocol MapContent {
  associatedtype MapBody: MapContent
  @MapContentBuilder @MainActor @preconcurrency var body: MapBody { get }
  @MainActor @preconcurrency var _marks: [_MapMark] { get }
}
extension MapContent { public var _marks: [_MapMark] { body._marks } }
extension Never: MapContent {
  public typealias MapBody = Never
  public var _marks: [_MapMark] { [] }
}
/// Marks that are already made.
public struct _MapMarks: MapContent {
  public var _marks: [_MapMark]
  init(_ marks: [_MapMark]) { _marks = marks }
  public nonisolated init() { _marks = [] }
  public var body: Never { return fatalError() }
}
public typealias EmptyMapContent = _MapMarks

@MainActor @preconcurrency @resultBuilder public enum MapContentBuilder {
  /// The place in the builder is part of what identifies a mark.
  private static func join(_ parts: [_MapMarks]) -> _MapMarks {
    .init(parts.enumerated().flatMap { index, part in part._marks.map { var mark = $0; mark.id = AnyHashable([AnyHashable(index), mark.id]); return mark } })
  }
  public static func buildExpression<C: MapContent>(_ content: C) -> _MapMarks { .init(content._marks) }
  public static func buildBlock(_ parts: _MapMarks...) -> _MapMarks { join(parts) }
  public static func buildOptional(_ part: _MapMarks?) -> _MapMarks { part ?? .init([]) }
  public static func buildEither(first: _MapMarks) -> _MapMarks { join([first]) }
  public static func buildEither(second: _MapMarks) -> _MapMarks { join([.init([]), second]) }
  public static func buildLimitedAvailability<C: MapContent>(_ content: C) -> _MapMarks { .init(content._marks) }
}

/// `try? MapPolygon(…)`
extension Optional: MapContent where Wrapped: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError("This content has no body") }
  public var _marks: [_MapMark] { self?._marks ?? [] }
}
extension ForEach: MapContent where Content: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public var _marks: [_MapMark] {
    data.flatMap { element in content(element)._marks.map { var mark = $0; let id = AnyHashable(_id(of: element)); mark.id = AnyHashable([id, mark.id]); mark.ids.append(id); return mark } }
  }
}
extension ForEach where Content: MapContent {
  @_disfavoredOverload public init(_ data: Data, id: KeyPath<Data.Element, ID>, @MapContentBuilder content: @escaping (Data.Element) -> Content) {
    self.init(_data: data, id: { $0[keyPath: id] }, content: content)
  }
  @_disfavoredOverload public init(_ data: Data, @MapContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID {
    self.init(_data: data, id: { $0.id }, content: content)
  }
  @_disfavoredOverload public init(_ data: Range<Int>, @MapContentBuilder content: @escaping (Int) -> Content) where Data == Range<Int>, ID == Int {
    self.init(_data: data, id: { $0 }, content: content)
  }
}
extension Group: MapContent where Content: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public var _marks: [_MapMark] { _content._marks }
}
extension Group where Content: MapContent {
  @_disfavoredOverload public init(@MapContentBuilder content: () -> Content) { self.init(_content: content()) }
}

extension MapContent {
  private func changing(_ change: (inout _MapMark) -> Void) -> _MapMarks { .init(_marks.map { var mark = $0; change(&mark); return mark }) }
  public func tag<V: Hashable>(_ tag: V) -> some MapContent { changing { $0.tag = $0.tag ?? _key(tag) } }
  public func tint(_ tint: Color?) -> some MapContent { changing { $0.tint = $0.tint ?? tint } }
  public func tint<S: ShapeStyle>(_ tint: S) -> some MapContent { changing { $0.tint = $0.tint ?? tint as? Color } }
  public func foregroundStyle<S: ShapeStyle>(_ style: S) -> some MapContent { changing { $0.fill = $0.fill ?? AnyShapeStyle(style) } }
  public func stroke<S: ShapeStyle>(_ style: S, lineWidth: CGFloat = 1) -> some MapContent { stroke(style, style: StrokeStyle(lineWidth: lineWidth)) }
  public func stroke<S: ShapeStyle>(_ style: S, style line: StrokeStyle) -> some MapContent { changing { $0.stroke = AnyShapeStyle(style); $0.strokeStyle = line } }
  public func stroke(lineWidth: CGFloat = 1) -> some MapContent { strokeStyle(style: StrokeStyle(lineWidth: lineWidth)) }
  public func strokeStyle(style: StrokeStyle) -> some MapContent { changing { $0.stroke = $0.stroke ?? $0.fill ?? AnyShapeStyle(TintShapeStyle()); $0.strokeStyle = style } }
  public func annotationTitles(_ visibility: Visibility) -> some MapContent { changing { $0.hidesTitle = visibility == .hidden } }
  public func annotationSubtitles(_ visibility: Visibility) -> some MapContent { changing { _ in } }
  /// For markers made from a map item.
  public func mapItemDetailSelectionAccessory(_ style: MapItemDetailSelectionAccessoryStyle? = .automatic) -> some MapContent { changing { $0.accessory = style } }
  public func mapOverlayLevel(level: MKOverlayLevel) -> some MapContent { changing { $0.level = level } }
}

// MARK: Pins and views

/// On balloons without a sign of their own: a round head on a stick that gets thinner.
struct PinGlyph: View {
  @Environment(\.signColor) private var color
  var body: some View {
    Path { path in
      path.addEllipse(in: CGRect(x: 1, y: 0, width: 8, height: 8))
      path.move(to: CGPoint(x: 3.7, y: 7.5)); path.addLine(to: CGPoint(x: 6.3, y: 7.5)); path.addLine(to: CGPoint(x: 5.7, y: 18)); path.addLine(to: CGPoint(x: 4.3, y: 18)); path.closeSubpath()
    }
    .fill(color).frame(width: 10, height: 18)
  }
}
/// A balloon like Apple's. The tip is at the place.
struct Balloon<Glyph: View>: View {
  let glyph: Glyph
  @Environment(\.markColor) private var color
  @Environment(\.markIsSelected) private var isSelected
  @Environment(\.colorScheme) private var scheme
  @ViewBuilder var body: some View { if RoundMarker.isUsed { round } else { balloon } }
  private var signColor: Color { RoundMarker.isUsed ? Color(cgColor: RoundMarker.signColor(color == nil ? nil : .white, dark: scheme == .dark).cgColor) : .white }
  private var sign: some View { glyph.labelStyle(.iconOnly).font(.system(size: RoundMarker.isUsed ? 13 : 14, weight: .semibold)).foregroundStyle(signColor).environment(\.signColor, signColor).lineLimit(1) }
  private var round: some View {
    let dark = scheme == .dark, plain = RoundMarker.colors(nil, dark: dark).map { Color(cgColor: $0.cgColor) }, box = 2 * RoundMarker.disc
    return ZStack(alignment: .top) {
      Path(RoundMarker.outline(tip: CGPoint(x: 16, y: 35))).fill(Color(cgColor: RoundMarker.rimColor(dark: dark).cgColor)).shadow(color: Color(cgColor: RoundMarker.shadowColor(dark: dark).cgColor), radius: 4.5, y: 5)
      Group {
        if let color {
          Circle().fill(color)
            .overlay(Circle().fill(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0)], startPoint: .top, endPoint: .bottom)))
            .overlay(Circle().fill(LinearGradient(colors: [.black.opacity(0), .black.opacity(0.17)], startPoint: .top, endPoint: .bottom)))
        } else { Circle().fill(LinearGradient(colors: plain, startPoint: .top, endPoint: .bottom)) }
      }
      .frame(width: box, height: box).overlay(sign.frame(width: 24, height: box)).offset(y: 35 + RoundMarker.middle - RoundMarker.disc)
    }
    .frame(width: 32, height: 35, alignment: .top)
    .scaleEffect(isSelected ? 1.4 : 1, anchor: .bottom)
  }
  private var balloon: some View {
    ZStack(alignment: .top) {
      Path { path in
        path.addEllipse(in: CGRect(x: 1, y: 0, width: 28, height: 28))
        path.move(to: CGPoint(x: 22, y: 24)); path.addLine(to: CGPoint(x: 15, y: 33)); path.addLine(to: CGPoint(x: 8, y: 24)); path.closeSubpath()
      }
      .fill(color ?? AnyShapeStyle(Color.red))
      sign.frame(width: 24, height: 28)
    }
    .frame(width: 30, height: 33)
    .scaleEffect(isSelected ? 1.4 : 1, anchor: .bottom)
  }
}
private struct MarkColorKey: EnvironmentKey { static var defaultValue: AnyShapeStyle? { nil } }
private struct SignColorKey: EnvironmentKey { static var defaultValue: Color { .white } }
private struct MarkSelectedKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
  /// Nil for a marker without a tint.
  var markColor: AnyShapeStyle? { get { self[MarkColorKey.self] } set { self[MarkColorKey.self] = newValue } }
  var signColor: Color { get { self[SignColorKey.self] } set { self[SignColorKey.self] = newValue } }
  var markIsSelected: Bool { get { self[MarkSelectedKey.self] } set { self[MarkSelectedKey.self] = newValue } }
}
/// The key itself, which is about as long as its translation.
private func words(_ key: LocalizedStringKey) -> String {
  func all(_ value: Any) -> String { value as? String ?? Mirror(reflecting: value).children.filter { $0.label != "specifier" }.map { ($0.value as? any BinaryInteger).map { "\($0)" } ?? all($0.value) }.joined() }
  return all(key)
}
private func mark(_ place: CLLocationCoordinate2D, _ anchor: UnitPoint, title: Text?, words: String = "", _ view: some View) -> [_MapMark] {
  [.init(id: 0, kind: .view(place, anchor, AnyView(view)), title: title, words: words)]
}

public struct Marker<Label: View>: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public let _marks: [_MapMark]
}
extension Marker {
  public init(coordinate: CLLocationCoordinate2D, @ViewBuilder label: () -> Label) {
    _marks = mark(coordinate, .bottom, title: nil, Balloon(glyph: label()))
  }
}
extension Marker where Label == SwiftUI.Label<Text, Image> {
  private init(_ title: Text, _ words: String, _ image: some View, _ place: CLLocationCoordinate2D, _ item: MKMapItem? = nil) { _marks = mark(place, .bottom, title: title, words: words, Balloon(glyph: image)).map { var mark = $0; mark.item = item; return mark } }
  public init(_ title: LocalizedStringKey, coordinate: CLLocationCoordinate2D) { self.init(Text(title), words(title), PinGlyph(), coordinate) }
  @_disfavoredOverload public init<S: StringProtocol>(_ title: S, coordinate: CLLocationCoordinate2D) { self.init(Text(title), String(title), PinGlyph(), coordinate) }
  public init(_ title: LocalizedStringKey, systemImage: String, coordinate: CLLocationCoordinate2D) { self.init(Text(title), words(title), Image(systemName: systemImage), coordinate) }
  @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage: String, coordinate: CLLocationCoordinate2D) { self.init(Text(title), String(title), Image(systemName: systemImage), coordinate) }
  public init(_ title: LocalizedStringKey, image: String, coordinate: CLLocationCoordinate2D) { self.init(Text(title), words(title), Image(image), coordinate) }
  @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: String, coordinate: CLLocationCoordinate2D) { self.init(Text(title), String(title), Image(image), coordinate) }
  public init(item: MKMapItem) { self.init(Text(verbatim: item.name ?? ""), item.name ?? "", PinGlyph(), item.placemark.coordinate, item) }
}
extension Marker where Label == Text {
  public init(_ title: LocalizedStringKey, monogram: Text, coordinate: CLLocationCoordinate2D) { _marks = mark(coordinate, .bottom, title: Text(title), words: "\(title)", Balloon(glyph: monogram)) }
  @_disfavoredOverload public init<S: StringProtocol>(_ title: S, monogram: Text, coordinate: CLLocationCoordinate2D) { _marks = mark(coordinate, .bottom, title: Text(title), words: "\(title)", Balloon(glyph: monogram)) }
}

public struct Annotation<Label: View, Content: View>: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public let _marks: [_MapMark]
}
extension Annotation where Label == Text {
  public init(_ title: LocalizedStringKey, coordinate: CLLocationCoordinate2D, anchor: UnitPoint = .center, @ViewBuilder content: () -> Content) {
    _marks = mark(coordinate, anchor, title: Text(title), content())
  }
  @_disfavoredOverload public init<S: StringProtocol>(_ title: S, coordinate: CLLocationCoordinate2D, anchor: UnitPoint = .center, @ViewBuilder content: () -> Content) {
    _marks = mark(coordinate, anchor, title: Text(title), content())
  }
}
extension Annotation {
  public init(coordinate: CLLocationCoordinate2D, anchor: UnitPoint = .center, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
    _marks = mark(coordinate, anchor, title: label() as? Text, content())
  }
}

struct UserDot: View {
  var body: some View {
    Circle().fill(Color.white).frame(width: 22, height: 22).shadow(color: .black.opacity(0.25), radius: 3)
      .overlay { Circle().fill(Color.blue).frame(width: 16, height: 16) }
  }
}
/// Shows where the simulated device is, once the app may know.
/// Where the device is, for the content of a UserAnnotation.
public struct UserLocation {
  public let heading: CLHeading?, location: CLLocation?
}
public struct UserAnnotation: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public let _marks: [_MapMark]
  public init() { self.init { UserDot() } }
  public init<Content: View>(anchor: UnitPoint = .center, @ViewBuilder content: () -> Content) {
    let view = AnyView(content())
    _marks = [.init(id: 0, kind: .user(anchor) { _ in view })]
  }
  public init<Content: View>(anchor: UnitPoint = .center, @ViewBuilder content: @escaping (UserLocation) -> Content) {
    _marks = [.init(id: 0, kind: .user(anchor) { AnyView(content($0)) })]
  }
}

// MARK: Shapes

private func shape(_ places: [CLLocationCoordinate2D], closed: Bool, holes: [[CLLocationCoordinate2D]] = []) -> [_MapMark] {
  let bounds = places.map(MKMapPoint.init).reduce(MKMapRect.null) { $0.union(.init(origin: $1, size: .init())) }
  return [.init(id: 0, kind: .shape(bounds, closed: closed) { projection in
    Path { path in
      path.addLines(places.map { projection.point($0) })
      if closed { path.closeSubpath() }
      for hole in holes { path.addLines(hole.map { projection.point($0) }); path.closeSubpath() }
    }
  })]
}
extension MKMultiPoint { var places: [CLLocationCoordinate2D] { UnsafeBufferPointer(start: points(), count: pointCount).map(\.coordinate) } }

public struct MapPolyline: MapContent {
  public enum ContourStyle: Sendable { case straight, geodesic }
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public let _marks: [_MapMark]
  public init(coordinates: [CLLocationCoordinate2D], contourStyle: ContourStyle = .straight) { _marks = shape(contourStyle == .geodesic ? MKGeodesicPolyline(coordinates: coordinates, count: coordinates.count).places : coordinates, closed: false) }
  public init(points: [MKMapPoint], contourStyle: ContourStyle = .straight) { self.init(coordinates: points.map(\.coordinate), contourStyle: contourStyle) }
  public init(_ polyline: MKPolyline) { self.init(coordinates: polyline.places) }
  public init(_ route: MKRoute) { self.init(route.polyline) }
}
public struct MapPolygon: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public let _marks: [_MapMark]
  public init(coordinates: [CLLocationCoordinate2D]) { _marks = shape(coordinates, closed: true) }
  public init(points: [MKMapPoint]) { self.init(coordinates: points.map(\.coordinate)) }
  public init(_ polygon: MKPolygon) { _marks = shape(polygon.places, closed: true, holes: (polygon.interiorPolygons ?? []).map(\.places)) }
}
public struct MapCircle: MapContent {
  public typealias MapBody = Never
  public var body: Never { return fatalError() }
  public let _marks: [_MapMark]
  public init(center: CLLocationCoordinate2D, radius: CLLocationDistance) {
    _marks = [.init(id: 0, kind: .shape(MKCircle(center: center, radius: radius).boundingMapRect, closed: true) { projection in
      let middle = MKMapPoint(center), r = radius * MKMapPointsPerMeterAtLatitude(center.latitude)
      return Path { path in
        path.addLines((0..<72).map { let a = Double($0) * .pi / 36; return projection.point(MKMapPoint(x: middle.x + r * cos(a), y: middle.y + r * sin(a))) })
        path.closeSubpath()
      }
    })]
  }
  public init(mapRect: MKMapRect) { let middle = MKMapPoint(x: mapRect.midX, y: mapRect.midY).coordinate; self.init(center: middle, radius: max(mapRect.width, mapRect.height) / 2 * MKMetersPerMapPointAtLatitude(middle.latitude)) }
  public init(_ circle: MKCircle) { self.init(center: circle.coordinate, radius: circle.radius) }
}
