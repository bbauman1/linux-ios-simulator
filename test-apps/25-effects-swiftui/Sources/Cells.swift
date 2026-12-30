import SwiftUI

/// Effects that play once for each change of a value.
struct OnceCell: View {
    let index: Int
    let plays: Int

    var body: some View {
        switch index {
        case 0: Image(systemName: "square.fill").symbolEffect(.bounce, value: plays)
        case 1: Image(systemName: "square.fill").symbolEffect(.bounce.down, value: plays)
        case 2: Image(systemName: "square.stack.3d.up.fill").symbolEffect(.bounce.byLayer, value: plays)
        case 3: Image(systemName: "square.stack.3d.up.fill").symbolEffect(.bounce.wholeSymbol, value: plays)
        case 4: Image(systemName: "square.fill").symbolEffect(.wiggle, value: plays)
        case 5: Image(systemName: "square.fill").symbolEffect(.wiggle.left, value: plays)
        case 6: Image(systemName: "square.fill").symbolEffect(.wiggle.clockwise, value: plays)
        case 7: Image(systemName: "square.fill").symbolEffect(.wiggle.custom(angle: .degrees(30)), value: plays)
        case 8: Image(systemName: "square.fill").symbolEffect(.rotate, value: plays)
        case 9: Image(systemName: "square.fill").symbolEffect(.rotate.counterClockwise, value: plays)
        case 10: Image(systemName: "square.fill").symbolEffect(.breathe, value: plays)
        default: Image(systemName: "square.fill").symbolEffect(.pulse, value: plays)
        }
    }
}

/// Effects that last for as long as they are switched on.
struct LoopCell: View {
    let index: Int
    let isOn: Bool

    var body: some View {
        switch index {
        case 0: Image(systemName: "wifi").symbolEffect(.variableColor.iterative, isActive: isOn)
        case 1: Image(systemName: "wifi").symbolEffect(.variableColor.cumulative, isActive: isOn)
        case 2: Image(systemName: "wifi").symbolEffect(.variableColor.iterative.reversing, isActive: isOn)
        case 3: Image(systemName: "wifi").symbolEffect(.variableColor.cumulative.hideInactiveLayers, isActive: isOn)
        case 4: Image(systemName: "square.fill").symbolEffect(.pulse, isActive: isOn)
        case 5: Image(systemName: "square.fill").symbolEffect(.breathe, isActive: isOn)
        case 6: Image(systemName: "square.fill").symbolEffect(.breathe.plain, isActive: isOn)
        case 7: Image(systemName: "square.fill").symbolEffect(.rotate, isActive: isOn)
        case 8: Image(systemName: "square.fill").symbolEffect(.scale.up, isActive: isOn)
        case 9: Image(systemName: "square.fill").symbolEffect(.scale.down, isActive: isOn)
        case 10: Image(systemName: "square.fill").symbolEffect(.bounce, options: .repeat(.periodic(2, delay: 0.5)), value: isOn)
        default: Image(systemName: "square.fill").symbolEffect(.wiggle, options: .repeat(2), value: isOn)
        }
    }
}

/// Symbols that replace each other, come and go.
struct ChangeCell: View {
    let index: Int
    let isOn: Bool

    var body: some View {
        switch index {
        case 0: Image(systemName: isOn ? "circle.fill" : "square.fill").contentTransition(.symbolEffect(.replace.downUp))
        case 1: Image(systemName: isOn ? "circle.fill" : "square.fill").contentTransition(.symbolEffect(.replace.upUp))
        case 2: Image(systemName: isOn ? "circle.fill" : "square.fill").contentTransition(.symbolEffect(.replace.offUp))
        case 3: Image(systemName: isOn ? "pause.fill" : "play.fill").contentTransition(.symbolEffect(.replace))
        case 4: Image(systemName: isOn ? "bell.slash" : "bell").contentTransition(.symbolEffect(.replace))
        case 5: Image(systemName: isOn ? "person.badge.plus" : "person.badge.minus").contentTransition(.symbolEffect(.replace))
        case 6: Image(systemName: "square.fill").symbolEffect(.disappear, isActive: isOn)
        case 7: Image(systemName: "square.fill").symbolEffect(.disappear.up, isActive: isOn)
        case 8: Image(systemName: "square.stack.3d.up.fill").symbolEffect(.disappear.wholeSymbol, isActive: isOn)
        case 9: Image(systemName: "square.fill").symbolEffect(.disappear, isActive: !isOn)
        case 10: Image(systemName: "square.stack.3d.up.fill").symbolEffect(.disappear.byLayer, isActive: !isOn)
        default: Image(systemName: isOn ? "circle.fill" : "square.fill").contentTransition(.symbolEffect(.replace.downUp, options: .speed(2)))
        }
    }
}

/// Symbols that are drawn like a line. New in iOS 26.
struct DrawCell: View {
    let index: Int
    let isOn: Bool

    var body: some View {
        if #available(iOS 26.0, *) {
            switch index {
            case 0: Image(systemName: "square").symbolEffect(.drawOn, isActive: !isOn)
            case 1: Image(systemName: "wifi").symbolEffect(.drawOn.byLayer, isActive: !isOn)
            case 2: Image(systemName: "wifi").symbolEffect(.drawOn.individually, isActive: !isOn)
            case 3: Image(systemName: "wifi").symbolEffect(.drawOn.wholeSymbol, isActive: !isOn)
            case 4: Image(systemName: "square").symbolEffect(.drawOff, isActive: isOn)
            case 5: Image(systemName: "square").symbolEffect(.drawOff.reversed, isActive: isOn)
            case 6: Image(systemName: "wifi").symbolEffect(.drawOff.byLayer, isActive: isOn)
            case 7: Image(systemName: "wifi").symbolEffect(.drawOff.wholeSymbol, isActive: isOn)
            case 8: Image(systemName: "checkmark.circle").symbolEffect(.drawOn, isActive: !isOn)
            case 9: Image(systemName: "arrow.right").symbolEffect(.drawOn, isActive: !isOn)
            case 10: Image(systemName: "heart.fill").symbolEffect(.drawOn, isActive: !isOn)
            default: Image(systemName: "wifi").symbolEffect(.drawOff.individually, isActive: isOn)
            }
        } else {
            Image(systemName: "xmark")
        }
    }
}
