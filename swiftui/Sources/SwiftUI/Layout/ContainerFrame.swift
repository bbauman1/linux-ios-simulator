import Foundation

/// The size of the scroll view or screen around a view, known once that was laid out.
@MainActor final class ContainerSize {
    let size = StateLocation<CGSize?>(nil)
    nonisolated init() {}
    func report(_ new: CGSize, _ host: ViewHost) {
        guard size.current != new else { return }
        host.scheduleAfterLayout { [size] in size.set(new, transaction: Transaction()) }
    }
}
private struct ContainerSizeKey: EnvironmentKey { static var defaultValue: ContainerSize? { nil } }
extension EnvironmentValues { var containerSize: ContainerSize? { get { self[ContainerSizeKey.self] } set { self[ContainerSizeKey.self] = newValue } } }
private struct ContainerFrame<Content: View>: View {
    let content: Content, axes: Axis.Set, alignment: Alignment, length: (CGFloat, Axis) -> CGFloat
    @Environment(\.containerSize) private var container
    var body: some View {
        let size = container?.size.get()
        content.frame(width: axes.contains(.horizontal) ? size.map { max(length($0.width, .horizontal), 0) } : nil,
                      height: axes.contains(.vertical) ? size.map { max(length($0.height, .vertical), 0) } : nil, alignment: alignment)
    }
}
extension View {
    nonisolated public func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center) -> some View { ContainerFrame(content: self, axes: axes, alignment: alignment) { length, _ in length } }
    nonisolated public func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center, _ length: @escaping (CGFloat, Axis) -> CGFloat) -> some View { ContainerFrame(content: self, axes: axes, alignment: alignment, length: length) }
    nonisolated public func containerRelativeFrame(_ axes: Axis.Set, count: Int, span: Int = 1, spacing: CGFloat, alignment: Alignment = .center) -> some View {
        ContainerFrame(content: self, axes: axes, alignment: alignment) { length, _ in
            let one = (length - spacing * CGFloat(count - 1)) / CGFloat(max(count, 1))
            return one * CGFloat(span) + spacing * CGFloat(span - 1)
        }
    }
}
