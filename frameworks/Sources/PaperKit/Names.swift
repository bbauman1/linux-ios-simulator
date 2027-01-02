// PaperKit: paper with strokes, shapes, texts and pictures on it, which people change with their fingers. The declarations follow
// Apple's public documentation; how it looks and how it keeps its data are our own.
@_exported import CoreGraphics
@_exported import Foundation
@_exported import PencilKit
@_exported import UIKit

public enum MarkupError: Error, Hashable, Sendable { case incorrectFormat, malformedData, incompatibleFormatTooNew }

public struct FeatureSet: Equatable, Sendable {
  public enum Feature: CaseIterable, Hashable, Sendable { case images, stickers, loupes, links, shapeFills, shapeStrokes, shapeOpacity, text, drawing }
  public enum ContentVersion: Int, Hashable, Sendable { case version1 = 1; public static var latest: Self { .version1 }; public var pencilKitContentVersion: PKContentVersion { .version4 } }
  public struct LineMarkerPositions: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let plain = Self(rawValue: 1), single = Self(rawValue: 2), double = Self(rawValue: 4), all: Self = [.plain, .single, .double]
  }
  public var features: Set<Feature>, shapes: Set<ShapeConfiguration.Shape>, inks: Set<PKInkingTool.InkType>, contentVersion: ContentVersion = .version1, lineMarkerPositions: LineMarkerPositions, colorMaximumLinearExposure: CGFloat = 1
  public static var version1: FeatureSet { FeatureSet(features: Set(Feature.allCases), shapes: Set(ShapeConfiguration.Shape.allCases), inks: Set(PKInkingTool.InkType.allCases), lineMarkerPositions: .all) }
  public static var latest: FeatureSet { version1 }
  public static var empty: FeatureSet { FeatureSet(features: [], shapes: [], inks: [], lineMarkerPositions: []) }
  public func contains(_ feature: Feature) -> Bool { features.contains(feature) }
  public func isSubset(of other: FeatureSet) -> Bool { features.isSubset(of: other.features) && shapes.isSubset(of: other.shapes) && inks.isSubset(of: other.inks) && lineMarkerPositions.isSubset(of: other.lineMarkerPositions) && contentVersion.rawValue <= other.contentVersion.rawValue }
  public mutating func insert(_ newFeature: Feature) { features.insert(newFeature) }
  public mutating func remove(_ feature: Feature) { features.remove(feature) }
  mutating func join(_ other: FeatureSet) { features.formUnion(other.features); shapes.formUnion(other.shapes); inks.formUnion(other.inks); lineMarkerPositions.formUnion(other.lineMarkerPositions) }
}

public struct ShapeConfiguration: @unchecked Sendable {
  public enum Shape: CaseIterable, Hashable, Sendable { case rectangle, ellipse, line, chatBubble, roundedRectangle, regularPolygon, star, arrowShape }
  public var type: Shape, fillColor: CGColor?, strokeColor: CGColor?, lineWidth: CGFloat
  public init(type: Shape, fillColor: CGColor? = CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), strokeColor: CGColor? = nil, lineWidth: CGFloat = 0) { self.type = type; self.fillColor = fillColor; self.strokeColor = strokeColor; self.lineWidth = lineWidth }
}

public struct RenderingOptions: Equatable, Sendable {
  public var darkUserInterfaceStyle: Bool, rightToLeftLayoutDirection: Bool
  public init(darkUserInterfaceStyle: Bool = false, layoutRightToLeft: Bool = false) { self.darkUserInterfaceStyle = darkUserInterfaceStyle; rightToLeftLayoutDirection = layoutRightToLeft }
  public init(traitCollection: UITraitCollection) { self.init(darkUserInterfaceStyle: traitCollection.userInterfaceStyle == .dark, layoutRightToLeft: traitCollection.layoutDirection == .rightToLeft) }
}
public struct MarkupAutoresizing: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let flexibleHeight = Self(rawValue: 1), flexibleWidth = Self(rawValue: 2)
}
public struct MarkupInteractions: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let rotate = Self(rawValue: 1), resize = Self(rawValue: 2), move = Self(rawValue: 4), delete = Self(rawValue: 8), style = Self(rawValue: 16), select = Self(rawValue: 32), all: Self = [.rotate, .resize, .move, .delete, .style, .select], readOnly: Self = []
}

public struct MarkupID<Element>: RawRepresentable, Hashable, Codable, Sendable {
  public let rawValue: UUID
  public init(rawValue: UUID) { self.rawValue = rawValue }
  public init() where Element: Markup { rawValue = UUID() }
}
extension MarkupID where Element == PaperMarkup { init(new: Void) { self.init(rawValue: UUID()) } }

/// Something on the paper
public protocol Markup: Sendable {
  var frame: CGRect { get set }
  var rotation: CGFloat { get set }
  var renderFrame: CGRect { get }
  mutating func applyTransform(_ transform: CGAffineTransform)
  typealias MarkupInteractions = PaperKit.MarkupInteractions
  var allowedInteractions: MarkupInteractions { get set }
  var featureSet: FeatureSet { get }
  /// False when nothing of it is left
  @discardableResult mutating func removeContentUnsupported(by featureSet: FeatureSet) -> Bool
  var elementID: MarkupOrderedSet.ElementID { get }
}
extension Markup {
  /// Moves, scales and turns the element; a skew is left out.
  public mutating func applyTransform(_ t: CGAffineTransform) {
    let middle = CGPoint(x: frame.midX, y: frame.midY).applying(t), wide = frame.width * hypot(t.a, t.b), high = frame.height * hypot(t.c, t.d)
    rotation += atan2(t.b, t.a); frame = CGRect(x: middle.x - wide / 2, y: middle.y - high / 2, width: wide, height: high)
  }
  var center: CGPoint { CGPoint(x: frame.midX, y: frame.midY) }
  /// From the paper to the element before it was turned
  func unturned(_ p: CGPoint) -> CGPoint { rotation == 0 ? p : p.applying(CGAffineTransform(translationX: center.x, y: center.y).rotated(by: -rotation).translatedBy(x: -center.x, y: -center.y)) }
  func turned(_ p: CGPoint) -> CGPoint { rotation == 0 ? p : p.applying(CGAffineTransform(translationX: center.x, y: center.y).rotated(by: rotation).translatedBy(x: -center.x, y: -center.y)) }
  /// The box around it on the paper
  var outline: CGRect { let r = renderFrame; guard rotation != 0 else { return r }; let all = [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)].map(turned); let x = all.map(\.x), y = all.map(\.y); return CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!) }
}
extension PKStroke: Markup {
  public var frame: CGRect {
    get { renderBounds }
    set { let old = renderBounds; guard old != newValue, old.width > 0, old.height > 0 else { return }; applyTransform(CGAffineTransform(translationX: newValue.minX, y: newValue.minY).scaledBy(x: newValue.width / old.width, y: newValue.height / old.height).translatedBy(x: -old.minX, y: -old.minY)) }
  }
  /// A stroke takes its turn into its points.
  public var rotation: CGFloat { get { 0 } set { let c = center; applyTransform(CGAffineTransform(translationX: c.x, y: c.y).rotated(by: newValue).translatedBy(x: -c.x, y: -c.y)) } }
  public var renderFrame: CGRect { renderBounds }
  public mutating func applyTransform(_ t: CGAffineTransform) { var one = PKDrawing(strokes: [self]); one.transform(using: t); self = one.strokes[0] }
  public var allowedInteractions: PaperKit.MarkupInteractions { get { .all } set {} }
  public var featureSet: FeatureSet { var all = FeatureSet.empty; all.features = [.drawing]; all.inks = [ink.inkType]; return all }
  @discardableResult public mutating func removeContentUnsupported(by featureSet: FeatureSet) -> Bool { featureSet.contains(.drawing) && featureSet.inks.contains(ink.inkType) }
  public var elementID: MarkupOrderedSet.ElementID { .stroke(id) }
}

/// The elements from the lowest to the highest, each once
public struct MarkupOrderedSet: RandomAccessCollection, Sendable {
  public typealias Element = any Markup
  public typealias Index = Int
  public enum ElementID: Hashable, Sendable, Codable, RawRepresentable {
    case shape(MarkupID<ShapeMarkup>), image(MarkupID<ImageMarkup>), link(MarkupID<LinkMarkup>), loupe(MarkupID<LoupeMarkup>), stroke(UUID)
    public init<T: Markup>(_ id: MarkupID<T>) {
      switch T.self { case is ShapeMarkup.Type: self = .shape(.init(rawValue: id.rawValue)); case is ImageMarkup.Type: self = .image(.init(rawValue: id.rawValue)); case is LinkMarkup.Type: self = .link(.init(rawValue: id.rawValue)); case is LoupeMarkup.Type: self = .loupe(.init(rawValue: id.rawValue)); default: self = .stroke(id.rawValue) }
    }
    public init(_ id: UUID) { self = .stroke(id) }
    public var rawValue: String { switch self { case .shape(let id): "shape-\(id.rawValue)"; case .image(let id): "image-\(id.rawValue)"; case .link(let id): "link-\(id.rawValue)"; case .loupe(let id): "loupe-\(id.rawValue)"; case .stroke(let id): "stroke-\(id)" } }
    public init?(rawValue: String) {
      guard let cut = rawValue.firstIndex(of: "-"), let id = UUID(uuidString: String(rawValue[rawValue.index(after: cut)...])) else { return nil }
      switch rawValue[..<cut] { case "shape": self = .shape(.init(rawValue: id)); case "image": self = .image(.init(rawValue: id)); case "link": self = .link(.init(rawValue: id)); case "loupe": self = .loupe(.init(rawValue: id)); case "stroke": self = .stroke(id); default: return nil }
    }
  }
  public struct ElementIDs: RandomAccessCollection, Sendable { let all: [ElementID]; public var startIndex: Int { 0 }; public var endIndex: Int { all.count }; public func index(after i: Int) -> Int { i + 1 }; public subscript(position: Int) -> ElementID { all[position] } }
  public struct Iterator: IteratorProtocol { var rest: ArraySlice<any Markup>; public mutating func next() -> (any Markup)? { rest.popFirst() } }
  var all: [any Markup] = []
  public init() {}
  public var ids: ElementIDs { ElementIDs(all: all.map(\.elementID)) }
  public var strokes: [PKStroke] { all.compactMap { $0 as? PKStroke } }
  public var count: Int { all.count }
  public var startIndex: Int { 0 }
  public var endIndex: Int { all.count }
  public func index(after i: Int) -> Int { i + 1 }
  public subscript(index: Int) -> any Markup { all[index] }
  public func makeIterator() -> Iterator { Iterator(rest: all[...]) }
  private func place(_ id: ElementID) -> Int? { all.firstIndex { $0.elementID == id } }
  @discardableResult public mutating func append(_ item: any Markup) -> (inserted: Bool, index: Int) { insert(item, at: all.count) }
  public mutating func append(contentsOf elements: some Sequence<any Markup>) { for one in elements { append(one) } }
  @discardableResult public mutating func insert(_ item: any Markup, at index: Int) -> (inserted: Bool, index: Int) { if let old = place(item.elementID) { return (false, old) }; all.insert(item, at: index); return (true, index) }
  @discardableResult public mutating func updateOrAppend(_ item: any Markup) -> (any Markup)? { guard let i = place(item.elementID) else { all.append(item); return nil }; defer { all[i] = item }; return all[i] }
  public subscript(id: ElementID) -> (any Markup)? { get { place(id).map { all[$0] } } set { if let newValue { updateOrAppend(newValue) } else { removeElement(for: id) } } }
  public subscript(id: UUID) -> PKStroke? { get { self[.stroke(id)] as? PKStroke } set { self[.stroke(id)] = newValue } }
  public subscript<T: Markup>(id: MarkupID<T>) -> T? { get { self[ElementID(id)] as? T } set { self[ElementID(id)] = newValue } }
  @discardableResult public mutating func remove(_ member: any Markup) -> (any Markup)? { removeElement(for: member.elementID) }
  @discardableResult public mutating func remove(at index: Int) -> any Markup { all.remove(at: index) }
  public mutating func removeAll(where shouldBeRemoved: (any Markup) throws -> Bool) rethrows { try all.removeAll(where: shouldBeRemoved) }
  @discardableResult public mutating func removeElement<T: Markup>(for id: MarkupID<T>) -> T? { removeElement(for: ElementID(id)) as? T }
  @discardableResult public mutating func removeElement(for id: ElementID) -> (any Markup)? { place(id).map { all.remove(at: $0) } }
  @discardableResult public mutating func removeStroke(for id: UUID) -> PKStroke? { removeElement(for: .stroke(id)) as? PKStroke }
  public func contains(_ element: any Markup) -> Bool { place(element.elementID) != nil }
  public func firstIndex(of element: any Markup) -> Int? { place(element.elementID) }
}
