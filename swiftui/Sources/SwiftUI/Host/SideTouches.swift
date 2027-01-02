import Foundation

/// A gesture added with `simultaneousGesture`. It follows the finger by itself, next to whatever else the touch does.
@MainActor final class SideTouch {
    let interaction: Interaction, node: Int
    /// The scroll views that it is in.
    let around: Set<Int>
    private(set) var isDragging = false, isHeld = false
    private var isOver = false
    init(_ interaction: Interaction, _ node: Int, around: Set<Int>) { (self.interaction, self.node, self.around) = (interaction, node, around)
        if interaction.onLongPress != nil { isPressing = true; interaction.onPress?(true) }
    }
    /// Whether a long press was told that the finger is down.
    private var isPressing = false
    private func release() { if isPressing { isPressing = false; interaction.onPress?(false) } }

    /// Whether the finger drags it, now that it has come this far.
    func drags(after distance: CGFloat) -> Bool { isDragging || !isOver && (interaction.endOfPress == nil || isHeld) && interaction.drag.map { distance >= $0.minimumDistance } == true }
    var waitsForPress: Bool { interaction.onLongPress != nil && !isHeld && !isDragging && !isOver }
    func moved(_ point: DragPoint, _ origin: @autoclosure () -> CGPoint, slop: CGFloat) {
        let distance = hypot(point.location.x - point.start.x, point.location.y - point.start.y)
        if let drag = interaction.drag, !isDragging, !isOver, distance >= drag.minimumDistance, interaction.endOfPress == nil || isHeld { isDragging = true }
        if isDragging { interaction.drag?.changed(point, origin()) } else if distance > (interaction.onLongPress != nil ? interaction.longPressDistance : slop), !isHeld { isOver = isOver || interaction.drag == nil || interaction.endOfPress != nil; hasMoved = true; release() }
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
    /// Something else has taken the finger.
    func stop(_ point: DragPoint, _ origin: CGPoint) {
        guard !isOver else { return }
        if isDragging { interaction.drag?.ended(point, origin) }
        (isDragging, isOver, hasMoved) = (false, true, true)
        release()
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
