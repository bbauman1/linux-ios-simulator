import Foundation

/// A gesture added with `simultaneousGesture`. It follows the finger by itself, next to whatever else the touch does.
@MainActor final class SideTouch {
    let interaction: Interaction, node: Int
    private(set) var isDragging = false, isHeld = false
    private var isOver = false
    init(_ interaction: Interaction, _ node: Int) { (self.interaction, self.node) = (interaction, node)
        if interaction.onLongPress != nil { isPressing = true; interaction.onPress?(true) }
    }
    /// Whether a long press was told that the finger is down.
    private var isPressing = false
    private func release() { if isPressing { isPressing = false; interaction.onPress?(false) } }

    var waitsForPress: Bool { interaction.onLongPress != nil && !isHeld && !isDragging && !isOver }
    func moved(_ point: DragPoint, _ origin: @autoclosure () -> CGPoint, slop: CGFloat) {
        let distance = hypot(point.location.x - point.start.x, point.location.y - point.start.y)
        if let drag = interaction.drag, !isDragging, !isOver, distance >= drag.minimumDistance, interaction.endOfPress == nil || isHeld { isDragging = true }
        if isDragging { interaction.drag?.changed(point, origin()) } else if distance > slop, !isHeld { isOver = isOver || interaction.drag == nil || interaction.endOfPress != nil; hasMoved = true; release() }
    }
    private var hasMoved = false
    func advanced(_ time: Double) {
        guard waitsForPress, !hasMoved, time >= interaction.longPressDuration else { return }
        isHeld = true
        interaction.onLongPress?()
    }
    /// Returns whether it ended as a tap.
    func ended(_ point: DragPoint, _ origin: CGPoint) -> Bool {
        defer { release() }
        if isDragging { interaction.drag?.ended(point, origin); return false }
        if isHeld { interaction.endOfPress?(); return false }
        return !hasMoved && interaction.onTap != nil
    }
    func cancelled() {
        if isDragging { interaction.drag?.cancelled() } else if isHeld { interaction.endOfPress?() }
        isOver = true
        release()
    }
    func tap(at place: CGPoint, _ origin: CGPoint) {
        interaction.tapPlace = (place, place - origin)
        interaction.onTap?()
        interaction.tapPlace = nil
    }
}
