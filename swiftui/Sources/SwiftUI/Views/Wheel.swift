import Foundation

/// Where a row of a picker wheel is drawn. The rows lie flat against a drum, one row height apart around it, and are seen from a
/// point in front of the picker's middle. The numbers are those of rendering/src/wheel.cpp, fitted to iOS 18.0.
@_spi(Host) public struct WheelPlace: Hashable, Sendable {
    /// Distance from the front in rows, positive below.
    public var rows: CGFloat
    let rowHeight: CGFloat, pickerHeight: CGFloat
    /// From the middle of the picker to the row's center.
    let x: CGFloat
    private static let eye: CGFloat = 1000
    private var radius: CGFloat { max(20, 20 + 0.348 * pickerHeight) }
    private var angle: CGFloat { min(max(rows * rowHeight / radius, -1.5), 1.5) }
    private var back: CGFloat { radius * (1 - cos(angle)) / Self.eye }

    /// In the order of CATransform3D, for a layer anchored at its center.
    public var matrix: [Double] {
        let s = sin(angle), c = cos(angle)
        return [1, 0, 0, 0, -x * s / Self.eye, c, 0, s / Self.eye, 0, 0, 1, 0, -x * back, radius * s, 0, 1 + back].map { Double($0) }
    }
    func project(_ p: CGPoint) -> CGPoint {
        let s = sin(angle), w = 1 + back + p.y * s / Self.eye
        return CGPoint(x: (p.x - p.y * x * s / Self.eye - x * back) / w, y: (p.y * cos(angle) + radius * s) / w)
    }
    func unproject(_ q: CGPoint) -> CGPoint {
        let s = sin(angle), y = (radius * s - q.y * (1 + back)) / (q.y * s / Self.eye - cos(angle)), w = 1 + back + y * s / Self.eye
        return CGPoint(x: q.x * w + y * x * s / Self.eye + x * back, y: y)
    }
    /// Rows fade a little at first, then quickly.
    var brightness: Double {
        let place = Double(abs(project(.zero).y) / (pickerHeight / 2)), front = 0.157, knee = 0.535, gone = 0.91, dim = 0.89
        if place <= front { return 1 }
        return place <= knee ? 1 - (1 - dim) * (place - front) / (knee - front) : max(0, dim * (gone - place) / (gone - knee))
    }
}

/// The frame of a picker with one or more wheels, in the window. Its columns lean toward its middle.
private final class WheelFrame { nonisolated(unsafe) var rect = CGRect.zero; nonisolated init() {} }
private struct WheelFrameKey: EnvironmentKey { static var defaultValue: WheelFrame? { nil } }
extension EnvironmentValues { fileprivate var wheelFrame: WheelFrame? { get { self[WheelFrameKey.self] } set { self[WheelFrameKey.self] = newValue } } }
private struct WheelPicker<Content: View>: View {
    let content: Content
    @State private var frame = WheelFrame()
    var body: some View { content.environment(\.wheelFrame, frame).modifyItems { [frame] in WheelPickerItem($0, id: $1, env: $2, frame: frame) } }
}
extension View { func wheelPicker() -> some View { WheelPicker(content: self) } }
private final class WheelPickerItem: UnaryItem {
    let frame: WheelFrame
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, frame: WheelFrame) { self.frame = frame; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        frame.rect = rect.offsetBy(dx: context.origin.x, dy: context.origin.y)
        return super.render(in: rect, p, context)
    }
}
final class WheelRowItem: UnaryItem {
    let rows: CGFloat, rowHeight: CGFloat, opacity: Double
    private let frame: WheelFrame?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, rows: CGFloat, rowHeight: CGFloat, opacity: Double) {
        (self.rows, self.rowHeight, self.opacity, frame) = (rows, rowHeight, opacity, env.wheelFrame)
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let picker = frame?.rect ?? CGRect(x: 0, y: 0, width: 0, height: 216)
        let place = WheelPlace(rows: rows, rowHeight: rowHeight, pickerHeight: picker.height, x: context.origin.x + rect.midX - picker.midX)
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: CGRect(origin: .zero, size: rect.size), p, context.moved(by: rect.origin))
        node.transforms = [.wheel(place)]
        node.opacity = opacity * place.brightness
        return [node]
    }
}
