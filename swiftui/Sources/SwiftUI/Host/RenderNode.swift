import Foundation

// The boundary between this core and whatever draws it. Everything here is plain values,
// except `Interaction`, which calls back into the view tree.

@_spi(Host) public struct ShapeDrawing: Hashable, Sendable {
    public var evenOdd = false
    /// Nil fills the path.
    public var stroke: StrokeStyle?
}
@_spi(Host) public enum RenderContent {
    case group
    /// A path in the node's own coordinates.
    case shape(Path, Paint, ShapeDrawing)
    case text(ResolvedText)
    case image(ImageSource, ImageDrawing)
}
@_spi(Host) public struct ImageDrawing: Hashable, Sendable {
    /// Draws the image's alpha in this paint.
    public var tint: Paint?
    /// Top, leading, bottom and trailing parts that keep their size, in points.
    public var capInsets: [CGFloat]?
    public var isTiled = false
}
@_spi(Host) public enum ImageSource: Hashable, Sendable {
    case system(String, ResolvedFont)
    case named(String)
}
@_spi(Host) public enum RenderTransform: Hashable, Sendable {
    case scale(x: CGFloat, y: CGFloat, anchor: UnitPoint)
    case rotation(radians: Double, anchor: UnitPoint)
    case rotation3D(radians: Double, axis: [Double], anchor: UnitPoint, anchorZ: CGFloat, perspective: CGFloat)
}
@_spi(Host) public struct ShadowEffect: Hashable, Sendable {
    public var color: Color.Resolved, radius: CGFloat, offset: CGSize
}

/// One element of the drawing, positioned in its parent's coordinates.
@_spi(Host) public struct RenderNode {
    /// Stable while the view keeps its identity, so a renderer can match nodes between frames.
    public let id: Int
    public var frame: CGRect
    public var content: RenderContent = .group
    public var opacity = 1.0
    /// In the node's own coordinates.
    public var clip: Path?
    /// Shows the content only where these are opaque.
    public var mask: [RenderNode]?
    public var transforms: [RenderTransform] = []
    public var shadow: ShadowEffect?
    public var blurRadius: CGFloat = 0
    /// Area that takes touches in addition to visible content.
    public var contentShape: Path?
    public var allowsHitTesting = true
    public var interaction: Interaction?
    public var accessibility: AccessibilityProperties?
    /// Animation to use for changes under this node, from `.animation(_:value:)`.
    public var animation: Animation?
    public var children: [RenderNode] = []
}

/// What a node does with input.
@_spi(Host) @MainActor public final class Interaction {
    public var isEnabled = true
    public var onTap: (() -> Void)?
    public var tapCount = 1
    public var onPress: ((Bool) -> Void)?
    public var onLongPress: (() -> Void)?
    /// Moves the content by a finger movement in points.
    public var onScroll: ((CGSize) -> Void)?
    /// Receives a position along the node's width, 0...1.
    public var onSlide: ((Double) -> Void)?
    public var text: TextInput?
    /// Removes the list row this belongs to, as a full swipe does.
    public var onDelete: (() -> Void)?
    /// Whether a list row passes taps anywhere in the row to this.
    var fillsRow = false
    public struct TextInput {
        public var id: Int
        public var get: () -> String, set: (String) -> Void
        public var submit: () -> Void
        public var focusChanged: (Bool) -> Void
    }
}

@_spi(Host) public struct AccessibilityProperties {
    public enum Element: Sendable { case inherit, ignoreChildren, combineChildren, containChildren }
    public var element = Element.inherit
    public var role: String?
    public var label: String?, value: String?, hint: String?, identifier: String?
    public var isHidden = false
    public var isDisabled = false
}

/// Same fields as the project's shared accessibility JSON.
@_spi(Host) public struct AccessibilityElement: Codable, Equatable, Sendable {
    public var role: String
    public var label: String?, identifier: String?, value: String?
    /// x, y, width and height in window coordinates.
    public var frame: [Double]
    public var enabled: Bool?
    public var children: [AccessibilityElement] = []
}

extension RenderNode {
    /// The elements an assistive client or a test agent sees, in reading order of the view tree.
    @_spi(Host) public func accessibilityElements(origin: CGPoint = .zero) -> [AccessibilityElement] {
        let rect = CGRect(origin: origin + frame.origin, size: frame.size)
        func element(_ role: String, label: String? = nil, value: String? = nil) -> AccessibilityElement {
            AccessibilityElement(role: role, label: label, identifier: nil, value: value, frame: [rect.minX, rect.minY, rect.width, rect.height].map { Double($0) })
        }
        let properties = accessibility
        if properties?.isHidden == true { return [] }
        var result = children.flatMap { $0.accessibilityElements(origin: rect.origin) }
        switch content {
        case .text(let text): result.insert(element("staticText", label: text.string), at: 0)
        case .image(.system(let name, _), _): result.insert(element("image", label: name), at: 0)
        case .image(.named(let name), _): result.insert(element("image", label: name), at: 0)
        case .group, .shape: break
        }
        guard let properties else { return result }
        func joinedLabel() -> String? {
            let labels = result.compactMap(\.label)
            return labels.isEmpty ? nil : labels.joined(separator: ", ")
        }
        switch properties.element {
        case .inherit: break
        case .ignoreChildren: result = [element(properties.role ?? "genericElement")]
        case .combineChildren: result = [element(properties.role ?? "genericElement", label: joinedLabel(), value: result.compactMap(\.value).first)]
        case .containChildren:
            var container = element(properties.role ?? "group")
            container.children = result
            result = [container]
        }
        for index in result.indices {
            if properties.element == .inherit, let role = properties.role { result[index].role = role }
            if let label = properties.label { result[index].label = label }
            if let value = properties.value { result[index].value = value }
            if let identifier = properties.identifier, result[index].identifier == nil { result[index].identifier = identifier }
            if properties.isDisabled { result[index].enabled = false }
        }
        return result
    }

    /// The interactions under a point in the parent's coordinates, innermost first. Nil when
    /// nothing at the point takes touches.
    @MainActor func hitTest(_ point: CGPoint) -> [(interaction: Interaction, unit: CGPoint)]? {
        guard allowsHitTesting, opacity > 0 else { return nil }
        let local = untransformed(point) - frame.origin
        if let clip, !clip.contains(local) { return nil }
        func mine() -> [(interaction: Interaction, unit: CGPoint)] {
            interaction.map { [($0, CGPoint(x: frame.width > 0 ? local.x / frame.width : 0, y: frame.height > 0 ? local.y / frame.height : 0))] } ?? []
        }
        for child in children.reversed() {
            if let hit = child.hitTest(local) { return hit + mine() }
        }
        let bounds = CGRect(origin: .zero, size: frame.size)
        let isInside: Bool
        switch content {
        case .group: isInside = false
        case .shape(let path, _, let drawing): isInside = drawing.stroke == nil && path.contains(local, eoFill: drawing.evenOdd)
        case .text, .image: isInside = bounds.contains(local)
        }
        return isInside || contentShape?.contains(local) == true ? mine() : nil
    }

    private func untransformed(_ point: CGPoint) -> CGPoint {
        transforms.reversed().reduce(point) { point, transform in
            switch transform {
            case .scale(let x, let y, let anchor):
                guard x != 0, y != 0 else { return CGPoint(x: -1e9, y: -1e9) }
                let c = CGPoint(x: frame.minX + frame.width * anchor.x, y: frame.minY + frame.height * anchor.y)
                return CGPoint(x: c.x + (point.x - c.x) / x, y: c.y + (point.y - c.y) / y)
            case .rotation(let angle, let anchor):
                let c = CGPoint(x: frame.minX + frame.width * anchor.x, y: frame.minY + frame.height * anchor.y)
                let d = point - c
                return CGPoint(x: c.x + d.x * cos(angle) + d.y * sin(angle), y: c.y - d.x * sin(angle) + d.y * cos(angle))
            case .rotation3D: return point
            }
        }
    }
}
