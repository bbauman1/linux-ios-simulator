import Foundation

// The color well and the panel it opens: a grid, a spectrum and sliders, as on iOS. The panel's measures are guesses.

/// Hue, saturation and brightness, which keep their values where red, green and blue lose them, as in black.
private struct Shade: Equatable {
    var hue = 0.0, saturation = 0.0, brightness = 0.0, opacity = 1.0
    init(hue: Double, saturation: Double, brightness: Double, opacity: Double = 1) { (self.hue, self.saturation, self.brightness, self.opacity) = (hue, saturation, brightness, opacity) }
    init(_ c: Color.Resolved) {
        let (r, g, b) = (Double(c.red), Double(c.green), Double(c.blue)), high = max(r, g, b), span = high - min(r, g, b)
        brightness = high; opacity = Double(c.opacity)
        guard span > 0, high > 0 else { return }
        saturation = span / high
        let turn = high == r ? (g - b) / span : high == g ? 2 + (b - r) / span : 4 + (r - g) / span
        hue = (turn < 0 ? turn + 6 : turn) / 6
    }
    var color: Color { Color(hue: hue, saturation: saturation, brightness: brightness, opacity: opacity) }
    var solid: Color { Color(hue: hue, saturation: saturation, brightness: brightness) }
    func isNear(_ other: Shade) -> Bool {
        abs(brightness - other.brightness) < 0.01 && abs(saturation - other.saturation) < 0.01 && (saturation < 0.01 || abs(hue - other.hue) < 0.01)
    }
}

public struct ColorPicker<Label: View>: View {
    let label: Label, selection: Binding<Color>, supportsOpacity: Bool
    @Environment(\.labelsAreHidden) private var isBare
    @State private var isShown = false
    public init(selection: Binding<Color>, supportsOpacity: Bool = true, @ViewBuilder label: () -> Label) { (self.label, self.selection, self.supportsOpacity) = (label(), selection, supportsOpacity) }
    public var body: some View {
        HStack {
            if !isBare { label; Spacer() }
            Button { isShown = true } label: {
                ZStack {
                    Circle().strokeBorder(AngularGradient(colors: [.red, .purple, .blue, .cyan, .green, .yellow, .orange, .red], center: .center), lineWidth: 3)
                    Circle().fill(selection.wrappedValue).padding(5)
                }
                .frame(width: 28, height: 28).contentShape(Circle())
            }
            .buttonStyle(.plainRow)
        }
        .sheet(isPresented: $isShown) { ColorPanel(selection: selection, supportsOpacity: supportsOpacity) }
    }
}
#if canImport(CoreGraphics)
extension ColorPicker {
    public init(selection: Binding<CGColor>, supportsOpacity: Bool = true, @ViewBuilder label: () -> Label) { self.init(selection: selection.asColor, supportsOpacity: supportsOpacity, label: label) }
}
private extension Binding<CGColor> {
    var asColor: Binding<Color> { Binding<Color> { Color(cgColor: wrappedValue) } set: { let c = $0.resolve(in: EnvironmentValues()); wrappedValue = c.cgColor } }
}
extension ColorPicker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<CGColor>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<CGColor>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(title) } }
}
#endif
extension ColorPicker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(title) } }
}

private struct ColorPanel: View {
    let selection: Binding<Color>, supportsOpacity: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.self) private var environment
    @State private var page = 0
    /// Kept while a finger moves, since the color alone forgets the hue of grays.
    @State private var shade: Shade?

    var body: some View {
        let shade = shade ?? Shade(selection.wrappedValue.resolve(in: environment))
        VStack(spacing: 16) {
            ZStack {
                Text("Colors").font(.headline)
                HStack { Spacer(); Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 28)).foregroundStyle(.tertiary) }.buttonStyle(.plain).accessibilityLabel("Close") }
            }
            Picker("Colors", selection: $page) { Text("Grid").tag(0); Text("Spectrum").tag(1); Text("Sliders").tag(2) }.pickerStyle(.segmented)
            Group {
                switch page {
                case 0: grid(shade)
                case 1: spectrum(shade)
                default: sliders(shade)
                }
            }
            .frame(height: 300)
            if supportsOpacity {
                ColorSlider(name: "Opacity", colors: [shade.solid.opacity(0), shade.solid], knob: shade.color, isChecked: true, value: shade.opacity, unit: { "\(Int(($0 * 100).rounded()))%" }) { var new = shade; new.opacity = $0; pick(new) }
            }
            Divider()
            HStack {
                RoundedRectangle(cornerRadius: 10).fill(shade.color).background { Checkers().clipShape(RoundedRectangle(cornerRadius: 10)) }.frame(width: 76, height: 76)
                Spacer()
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .presentationDetents([.height(supportsOpacity ? 640 : 560), .large])
    }
    private func pick(_ new: Shade) {
        shade = new
        selection.wrappedValue = new.color
    }

    /// A row of grays over nine rows from dark to light.
    private static let shades: [[Shade]] = {
        let hues: [Double] = [194, 218, 254, 281, 338, 5, 19, 37, 45, 55, 66, 94]
        var rows: [[Shade]] = [(0..<12).map { (column: Int) -> Shade in Shade(hue: 0, saturation: 0, brightness: 1 - Double(column) / 11) }]
        for row in 0..<9 {
            let saturation: Double = row < 5 ? 1 : 1 - Double(row - 4) * 0.2
            let brightness: Double = row < 5 ? 0.3 + Double(row) * 0.175 : 1
            rows.append(hues.map { (hue: Double) -> Shade in Shade(hue: hue / 360, saturation: saturation, brightness: brightness) })
        }
        return rows
    }()
    private func grid(_ shade: Shade) -> some View {
        GeometryReader { space in
            let size = CGSize(width: space.size.width / 12, height: space.size.height / 10)
            ZStack(alignment: .topLeading) {
                ForEach(0..<10, id: \.self) { row in
                    ForEach(0..<12, id: \.self) { column in
                        Self.shades[row][column].color.frame(width: size.width + 0.3, height: size.height + 0.3).offset(x: CGFloat(column) * size.width, y: CGFloat(row) * size.height)
                    }
                }
            }
            .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .environment(\.layoutDirection, .leftToRight)  // the finger's place counts from the left
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                var new = Self.shades[min(max(Int(drag.location.y / size.height), 0), 9)][min(max(Int(drag.location.x / size.width), 0), 11)]
                new.opacity = shade.opacity
                pick(new)
            })
            if let row = Self.shades.firstIndex(where: { $0.contains { $0.isNear(shade) } }), let column = Self.shades[row].firstIndex(where: { $0.isNear(shade) }) {
                RoundedRectangle(cornerRadius: 2).strokeBorder(.white, lineWidth: 3).shadow(radius: 1).frame(width: size.width, height: size.height).offset(x: CGFloat(column) * size.width, y: CGFloat(row) * size.height).allowsHitTesting(false)
            }
        }
        // The colors keep their order in right-to-left languages, and so do the touches.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore).accessibilityLabel("Color grid")
    }
    /// Hues from left to right, white at the top and black at the bottom.
    private func spectrum(_ shade: Shade) -> some View {
        GeometryReader { space in
            let place = CGPoint(x: shade.hue * space.size.width, y: (shade.brightness < 1 ? 1 - shade.brightness / 2 : shade.saturation / 2) * space.size.height)
            ZStack {
                LinearGradient(colors: (0...12).map { Color(hue: Double($0) / 12, saturation: 1, brightness: 1) }, startPoint: .leading, endPoint: .trailing)
                LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white.opacity(0), location: 0.5), .init(color: .black.opacity(0), location: 0.5), .init(color: .black, location: 1)], startPoint: .top, endPoint: .bottom)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8)).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let x = min(max(drag.location.x / space.size.width, 0), 1), y = min(max(drag.location.y / space.size.height, 0), 1)
                pick(Shade(hue: x, saturation: min(y * 2, 1), brightness: min(2 - y * 2, 1), opacity: shade.opacity))
            })
            Circle().fill(shade.solid).overlay { Circle().strokeBorder(.white, lineWidth: 3) }.shadow(radius: 2).frame(width: 34, height: 34).offset(x: place.x - 17, y: place.y - 17).allowsHitTesting(false)
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("Color spectrum")
    }
    private func sliders(_ shade: Shade) -> some View {
        let now = shade.solid.resolve(in: environment)
        func part(_ name: String, _ key: WritableKeyPath<Color.Resolved, Float>) -> some View {
            var low = now, high = now
            (low[keyPath: key], high[keyPath: key]) = (0, 1)
            return ColorSlider(name: name, colors: [Color(low), Color(high)], knob: shade.solid, value: Double(now[keyPath: key]), unit: { "\(Int(($0 * 255).rounded()))" }) {
                var new = now
                new[keyPath: key] = Float($0)
                new.opacity = Float(shade.opacity)
                pick(Shade(new))
            }
        }
        return VStack(spacing: 24) { part("Red", \.red); part("Green", \.green); part("Blue", \.blue); Spacer() }
    }
}

private struct ColorSlider: View {
    let name: String, colors: [Color], knob: Color
    var isChecked = false
    let value: Double, unit: (Double) -> String, change: (Double) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: name.uppercased()).font(.footnote).fontWeight(.semibold).foregroundStyle(.secondary).accessibilityHidden(true)
            HStack(spacing: 16) {
                GeometryReader { space in
                    let room = max(space.size.width - 34, 1)
                    ZStack(alignment: .leading) {
                        if isChecked { Checkers().clipShape(Capsule()) }
                        Capsule().fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                        Circle().fill(knob).overlay { Circle().strokeBorder(.white, lineWidth: 3) }.shadow(radius: 1).frame(width: 30, height: 30).offset(x: 2 + value * room)
                    }
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { change(min(max(($0.location.x - 17) / room, 0), 1)) })
                }
                .frame(height: 34)
                Text(verbatim: unit(value)).font(.body).monospacedDigit().frame(width: 76, height: 36).background(Color(white: 0.5, opacity: 0.12), in: RoundedRectangle(cornerRadius: 8)).accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: name)).accessibilityValue(Text(verbatim: unit(value)))
    }
}
/// What shows through colors that are not solid.
private struct Checkers: View {
    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            var path = Path()
            for row in 0...Int(size.height / 8) { for column in 0...Int(size.width / 8) where (row + column) % 2 == 1 { path.addRect(CGRect(x: column * 8, y: row * 8, width: 8, height: 8)) } }
            context.fill(path, with: .color(Color(white: 0.8)))
        }
    }
}
