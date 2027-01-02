import SwiftUI

/// Small and large glass over one flat gray. A tap on the page goes to the next gray, dark and then bright again, to show where
/// the glass turns from light to dark and back.
struct FlipPage: View {
    private static let grays = [1, 0.8, 0.6, 0.5, 0.4, 0.3, 0.2, 0, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 1]
    @State private var step = 0

    var body: some View {
        NavigationStack {
            ZStack(alignment: .topLeading) {
                Color(white: Self.grays[step % Self.grays.count])
                    .onTapGesture { step += 1 }
                    .accessibilityIdentifier("backdrop")
                Text("Small").frame(width: 120, height: 44).glassEffect().offset(x: 40, y: 200)
                Image(systemName: "heart").frame(width: 62, height: 62).glassEffect(in: .circle).offset(x: 240, y: 190)
                Text("Clear").frame(width: 120, height: 44).glassEffect(.clear).offset(x: 40, y: 280)
                Text("Large").frame(width: 320, height: 200).glassEffect(in: .rect(cornerRadius: 34)).offset(x: 40, y: 360)
            }
            .ignoresSafeArea()
            .navigationTitle("Flip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Share", systemImage: "square.and.arrow.up") {} }
                ToolbarItem(placement: .bottomBar) { Button("Select") {} }
            }
        }
    }
}

/// Glass that is turned, tilted or scaled as a whole.
struct TurnedPage: View {
    var body: some View {
        StripedPage {
            piece("15").rotationEffect(.degrees(15)).offset(x: 40, y: 110)
            piece("45").rotationEffect(.degrees(45)).offset(x: 220, y: 110)
            piece("90").rotationEffect(.degrees(90)).offset(x: 40, y: 310)
            piece("Scaled").scaleEffect(1.4).offset(x: 220, y: 310)
            piece("Tilted").rotation3DEffect(.degrees(40), axis: (x: 0, y: 1, z: 0)).offset(x: 40, y: 510)
            piece("Faded").opacity(0.5).offset(x: 220, y: 510)
        }
    }

    private func piece(_ title: String) -> some View {
        Text(title).frame(width: 140, height: 60).glassEffect()
    }
}

/// Glass at opacities of 1, 0.7, 0.4 and 0.1 on a flat dark green, to show how it fades: plain glass, and buttons that are on and off.
struct FadedPage: View {
    private static let opacities: [Double] = [1, 0.7, 0.4, 0.1]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(red: 0.1, green: 0.25, blue: 0.15)
            ForEach(0..<4, id: \.self) { row(opacity: Self.opacities[$0], y: 110 + CGFloat($0) * 170) }
        }
        .ignoresSafeArea()
    }

    @ViewBuilder private func row(opacity: Double, y: CGFloat) -> some View {
        Text("Glass").frame(width: 160, height: 50).glassEffect().opacity(opacity).offset(x: 25, y: y)
        button("Off", .glassProminent).disabled(true).opacity(opacity).offset(x: 215, y: y)
        button("Prominent", .glassProminent).opacity(opacity).offset(x: 25, y: y + 75)
        button("Button", .glass).opacity(opacity).offset(x: 215, y: y + 75)
    }

    private func button(_ title: String, _ style: some PrimitiveButtonStyle) -> some View {
        Button {} label: { Text(title).frame(width: 120) }.buttonStyle(style).controlSize(.large)
    }
}

/// Tinted glass and controls with another accent than blue: `-accent orange|green|pink|yellow`.
struct AccentPage: View {
    private static let accents: [String: Color] = ["orange": .orange, "green": .green, "pink": .pink, "yellow": .yellow]
    private let accent = accents[UserDefaults.standard.string(forKey: "accent") ?? ""] ?? .orange
    @State private var isOn = true
    @State private var amount = 0.5

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { page }
            Tab("Library", systemImage: "books.vertical") { ScrollingStripes(title: "Library") }
        }
        .tint(accent)
    }

    private var page: some View {
        StripedPage {
            Button("Prominent") {}.buttonStyle(.glassProminent).offset(x: 40, y: 110)
            Button("Glass") {}.buttonStyle(.glass).offset(x: 220, y: 110)
            Text("Tinted").frame(width: 140, height: 60).glassEffect(.regular.tint(accent)).offset(x: 40, y: 190)
            Text("Half").frame(width: 140, height: 60).glassEffect(.regular.tint(accent.opacity(0.5))).offset(x: 220, y: 190)
            Text("Clear").frame(width: 140, height: 60).glassEffect(.clear.tint(accent)).offset(x: 40, y: 290)
            Toggle("Switch", isOn: $isOn).labelsHidden().offset(x: 220, y: 300)
            Slider(value: $amount).frame(width: 320).offset(x: 40, y: 390)
        }
    }
}

/// Glass that reacts to a finger, on a flat gray: small and large pieces, buttons, two pieces that share a container, and one
/// piece that isn't interactive.
struct PressPage: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(white: 0.5)
            Image(systemName: "heart").frame(width: 60, height: 60).glassEffect(.regular.interactive(), in: .circle).offset(x: 40, y: 110)
            Text("Small").frame(width: 160, height: 50).glassEffect(.regular.interactive()).offset(x: 200, y: 115)
            Text("Large").frame(width: 320, height: 160).glassEffect(.regular.interactive(), in: .rect(cornerRadius: 34)).offset(x: 41, y: 230)
            button("Button", .glass).offset(x: 25, y: 450)
            button("Prominent", .glassProminent).offset(x: 215, y: 450)
            GlassEffectContainer(spacing: 24) {
                HStack(spacing: 10) {
                    Text("Left").frame(width: 100, height: 60).glassEffect(.regular.interactive())
                    Text("Right").frame(width: 100, height: 60).glassEffect(.regular.interactive())
                }
            }
            .offset(x: 96, y: 560)
            Text("Plain").frame(width: 160, height: 50).glassEffect().offset(x: 25, y: 700)
            Text("Clear").frame(width: 160, height: 50).glassEffect(.clear.interactive()).offset(x: 215, y: 700)
        }
        .ignoresSafeArea()
    }

    private func button(_ title: String, _ style: some PrimitiveButtonStyle) -> some View {
        Button {} label: { Text(title).frame(width: 120) }.buttonStyle(style).controlSize(.large)
    }
}

/// Ordinary controls on glass and on a material: which of them keep the accent color?
struct ControlsOnGlassPage: View {
    @State private var choice = 1
    @State private var isOn = true

    var body: some View {
        ZStack {
            LinearGradient(colors: [.orange, .purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(spacing: 20) {
                controls.padding().glassEffect(in: .rect(cornerRadius: 24))
                controls.padding().glassEffect(.clear, in: .rect(cornerRadius: 24))
                controls.padding().background(.regularMaterial, in: .rect(cornerRadius: 24))
            }
        }
    }
    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Picker("Size", selection: $choice) { Text("Small").tag(0); Text("Medium").tag(1) }.pickerStyle(.menu)
                Menu("Menu") { Button("One") {} }
                Button("Button") {}
                Link("Link", destination: URL(string: "https://example.com")!)
            }
            HStack {
                Button("Bordered") {}.buttonStyle(.bordered)
                Button("Prominent") {}.buttonStyle(.borderedProminent)
                Button("Tinted") {}.tint(.green)
            }
            Toggle("Switch", isOn: $isOn).frame(width: 200)
            HStack {
                Capsule().fill(.primary.opacity(0.08))
                Capsule().fill(.primary.opacity(0.3))
                Capsule().fill(.secondary.opacity(0.3))
                Capsule().fill(.tertiary)
                Capsule().fill(.quaternary)
                Capsule().fill(.black.opacity(0.08))
                Capsule().fill(Color.primary.opacity(0.08))
            }
            .frame(width: 280, height: 28)
        }
    }
}

/// The system's grays on three materials over columns of different colors. What a gray changes shows next to it, between the rows.
struct GraysOnMaterialsPage: View {
    private let columns: [Color] = [.white, Color(white: 0.5), .black, Color(red: 0.8, green: 0.15, blue: 0.25), Color(red: 0.1, green: 0.25, blue: 0.8), Color(red: 0.95, green: 0.8, blue: 0.1)]

    var body: some View {
        ZStack {
            HStack(spacing: 0) { ForEach(columns.indices, id: \.self) { columns[$0] } }.ignoresSafeArea()
            VStack(spacing: 16) {
                grays.background(.ultraThinMaterial)
                grays.background(.regularMaterial)
                grays.background(.thickMaterial)
            }
        }
    }
    private var grays: some View {
        VStack(spacing: 18) {
            Rectangle().fill(.primary.opacity(0.3))
            Rectangle().fill(.secondary)
            Rectangle().fill(.secondary.opacity(0.3))
            Rectangle().fill(.tertiary)
            Rectangle().fill(.quaternary)
        }
        .frame(height: 5 * 16 + 4 * 18).padding(.vertical, 18)
    }
}

/// The same grays for text and symbols, large enough to read their color.
struct TextsOnMaterialsPage: View {
    var materials: [Material] = [.ultraThinMaterial, .regularMaterial, .thickMaterial]
    private let columns: [Color] = [.white, Color(white: 0.5), .black, Color(red: 0.8, green: 0.15, blue: 0.25), Color(red: 0.1, green: 0.25, blue: 0.8), Color(red: 0.95, green: 0.8, blue: 0.1)]

    var body: some View {
        ZStack {
            HStack(spacing: 0) { ForEach(columns.indices, id: \.self) { columns[$0] } }.ignoresSafeArea()
            VStack(spacing: 16) {
                ForEach(materials.indices, id: \.self) { texts.background(materials[$0]) }
            }
        }
    }
    private var texts: some View {
        VStack(spacing: 6) {
            row.foregroundStyle(.primary)
            row.foregroundStyle(.secondary)
            row.foregroundStyle(.tertiary)
            row.foregroundStyle(.quaternary)
            row.foregroundStyle(Color.secondary)
            row.foregroundStyle(.blue)
        }
        .font(.system(size: 26, weight: .black)).padding(.vertical, 8)
    }
    private var row: some View {
        HStack(spacing: 0) { ForEach(0..<6) { _ in HStack(spacing: 4) { Text("I"); Image(systemName: "square.fill") }.frame(maxWidth: .infinity) } }
    }
}

/// What modifiers that come after `ignoresSafeArea` cover: the view's place inside the safe area, or all that it fills. Each column
/// ends under the status bar and the home indicator, and the numbers are the size and top that a reader behind it gets.
struct BeyondSafeAreaPage: View {
    private let fade = LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.3)], startPoint: .top, endPoint: .bottom)

    var body: some View {
        HStack(spacing: 6) {
            Color.orange.ignoresSafeArea().border(.blue, width: 4)
            Color.orange.ignoresSafeArea().overlay(alignment: .top) { Text("Top").background(.white) }.overlay(alignment: .bottom) { Text("End").background(.white) }
            Color.orange.opacity(0.4).ignoresSafeArea().background(.blue, in: Rectangle())
            Color.orange.ignoresSafeArea().mask(fade)
            Color.orange.ignoresSafeArea().clipShape(RoundedRectangle(cornerRadius: 24))
            Color.orange.ignoresSafeArea().background { GeometryReader { Color.clear.preference(key: Places.self, value: [$0.frame(in: .global)]) } }
            Hosted().ignoresSafeArea().mask(fade)
        }
        .overlayPreferenceValue(Places.self) { places in
            if let place = places.first { Text("\(Int(place.minY)) \(Int(place.height))").padding(8).background(.white) }
        }
    }
    private struct Places: PreferenceKey {
        static let defaultValue: [CGRect] = []
        static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) { value += nextValue() }
    }
    private struct Hosted: UIViewRepresentable {
        func makeUIView(context: Context) -> UIView { let view = UIView(); view.backgroundColor = .systemPurple; return view }
        func updateUIView(_ view: UIView, context: Context) {}
    }
}

/// Prominent buttons in tints from white to black: which color their labels have. The bar's confirm button has the page's tint.
struct LightTintsPage: View {
    @State private var tint = 0
    private let tints: [Color] = [.white, .yellow, Color(red: 0.6, green: 0.9, blue: 0.7), .mint, .orange, Color(white: 0.6), .blue, .black]

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                ForEach(tints.indices, id: \.self) { i in
                    HStack(spacing: 14) {
                        Button("Glass") {}.buttonStyle(.glassProminent)
                        Button("", systemImage: "checkmark") {}.labelStyle(.iconOnly).buttonStyle(.glassProminent)
                        Button("Bordered") {}.buttonStyle(.borderedProminent)
                        Text("Own").padding(8).glassEffect(.regular.tint(tints[i]))
                    }
                    .tint(tints[i])
                }
                Button("Next tint") { tint = (tint + 1) % tints.count }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(red: 0.55, green: 0.6, blue: 0.7))
            .navigationTitle("Tints").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Save") {}.buttonStyle(.glassProminent) }
                ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) {} }
            }
        }
        .tint(tints[tint])
    }
}

/// Glass whose content fills it with a material or a color, to show whether the light on its edge lies above the content.
struct FilledPage: View {
    private let shape = RoundedRectangle(cornerRadius: 28)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(white: 0.3)
            row("Glass").glassEffect(in: shape).offset(x: 16, y: 80)
            row("Thin material").background(.ultraThinMaterial, in: shape).glassEffect(in: shape).offset(x: 16, y: 190)
            row("Material").background(.regularMaterial, in: shape).glassEffect(in: shape).offset(x: 16, y: 300)
            row("Red").background(.red, in: shape).glassEffect(in: shape).offset(x: 16, y: 410)
            row("Light red").background(.red.opacity(0.3), in: shape).glassEffect(in: shape).offset(x: 16, y: 520)
            row("Red, interactive").background(.red, in: shape).glassEffect(.regular.interactive(), in: shape).offset(x: 16, y: 630)
            row("Only material").background(.ultraThinMaterial, in: shape).offset(x: 16, y: 740)
        }
        .ignoresSafeArea()
    }

    private func row(_ title: String) -> some View { Text(title).frame(width: 370, height: 91) }
}

/// Menus whose button is part of a larger piece of glass: a low bar, a card and a panel.
struct GlassMenusPage: View {
    @State private var text = ""

    var body: some View {
        StripedPage {
            HStack { menu("Bar"); TextField("Message", text: $text); Image(systemName: "arrow.up") }
                .padding(.horizontal, 12).frame(width: 370, height: 51).glassEffect().offset(x: 16, y: 110)
            HStack { menu("Card"); Spacer(); Text("Beside it") }
                .padding(.horizontal, 20).frame(width: 370, height: 91).glassEffect(in: .rect(cornerRadius: 28)).offset(x: 16, y: 330)
            VStack { menu("Panel"); Spacer(); Text("Below it") }
                .padding(20).frame(width: 370, height: 240).glassEffect(in: .rect(cornerRadius: 34)).offset(x: 16, y: 560)
        }
    }

    private func menu(_ title: String) -> some View {
        Menu(title) { Button("First") {}; Button("Second") {} }
    }
}

/// Solid colors on glass, which iOS changes in some cases. The page is dark on the left and light on the right.
struct SolidPage: View {
    private let shape = RoundedRectangle(cornerRadius: 20), own = Color(red: 0.9, green: 0.2, blue: 0.25)

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) { Color(white: 0.2); Color(white: 0.9) }
            Group {
                row("System red").background(.red, in: shape).glassEffect(in: shape).offset(x: 16, y: 70)
                row("Own red").background(own, in: shape).glassEffect(in: shape).offset(x: 16, y: 145)
                row("Nearly opaque").background(.red.opacity(0.95), in: shape).glassEffect(in: shape).offset(x: 16, y: 220)
                row("Blue").background(.blue, in: shape).glassEffect(in: shape).offset(x: 16, y: 295)
                row("Gray").background(.gray, in: shape).glassEffect(in: shape).offset(x: 16, y: 370)
                row("White").background(.white, in: shape).glassEffect(in: shape).offset(x: 16, y: 445)
                row("Gradient").background(LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom), in: shape).glassEffect(in: shape).offset(x: 16, y: 520)
            }
            HStack(spacing: 30) {
                Rectangle().fill(.red).frame(width: 60, height: 40)
                Rectangle().fill(own).frame(width: 60, height: 40)
                Text("Red").font(.system(size: 40, weight: .black)).foregroundStyle(.red)
                Image(systemName: "square.fill").font(.system(size: 40)).foregroundStyle(.red)
            }
            .frame(width: 370, height: 60).glassEffect(in: shape).offset(x: 16, y: 595)
            row("Red on clear glass").background(.red, in: shape).glassEffect(.clear, in: shape).offset(x: 16, y: 670)
            row("Red without glass").background(.red, in: shape).offset(x: 16, y: 745)
        }
        .ignoresSafeArea()
    }

    private func row(_ title: String) -> some View { Text(title).frame(width: 370, height: 60) }
}

/// See-through tints. The page is green on the left and gray on the right.
struct TintedPage: View {
    private let tints: [(String, Color?)] = [
        ("No tint", nil), ("White 10%", .white.opacity(0.1)), ("White 30%", .white.opacity(0.3)), ("Black 20%", .black.opacity(0.2)),
        ("Red 20%", Color(red: 0.9, green: 0.2, blue: 0.25).opacity(0.2)), ("Purple 50%", Color(red: 0.5, green: 0.2, blue: 0.8).opacity(0.5)),
        ("Purple", Color(red: 0.5, green: 0.2, blue: 0.8)),
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) { Color(red: 0.25, green: 0.6, blue: 0.4); Color(white: 0.75) }
            ForEach(tints.indices, id: \.self) { index in
                Text(tints[index].0).frame(width: 370, height: 48)
                    .glassEffect(.regular.tint(tints[index].1), in: .rect(cornerRadius: 24)).offset(x: 16, y: 62 + CGFloat(index) * 60)
            }
            ForEach(0..<2) { index in
                Text(tints[index].0).frame(width: 370, height: 165)
                    .glassEffect(.regular.tint(tints[index].1), in: .rect(cornerRadius: 34)).offset(x: 16, y: 486 + CGFloat(index) * 180)
            }
        }
        .ignoresSafeArea()
    }
}

/// Which buttons in bars take an app's tint. `-tint outside|inside|item|style|none` says where it is set: around the navigation
/// stack, on the page in it, on each button, or as the color of the labels.
struct BarTintPage: View {
    private let place = UserDefaults.standard.string(forKey: "tint") ?? "none"
    @State private var isPushed = false
    @State private var isOn = true

    var body: some View {
        if place == "outside" { stack.tint(.orange) } else { stack }
    }

    private var stack: some View {
        NavigationStack {
            page
                .navigationDestination(isPresented: $isPushed) {
                    Text("Second page").navigationTitle("Second").navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem { Button("Edit") {} } }
                }
        }
    }

    @ViewBuilder private var page: some View {
        if place == "inside" { bars.tint(.orange) } else { bars }
    }

    private var bars: some View {
        VStack(spacing: 30) {
            Button("Open") { isPushed = true }
            Button("Glass") {}.buttonStyle(.glass)
            Toggle("Switch", isOn: $isOn).labelsHidden()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Tint")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { own(Button("Text") {}) }
            ToolbarItem { own(Button("Add", systemImage: "plus") {}) }
            ToolbarItem { own(Menu("Theme", systemImage: "circle.lefthalf.filled") { Button("First") {}; Button("Second", systemImage: "star") {} }) }
            ToolbarSpacer(.fixed)
            ToolbarItem(placement: .confirmationAction) { own(Button("Done", systemImage: "checkmark") {}) }
            ToolbarItem(placement: .bottomBar) { own(Button("Share", systemImage: "square.and.arrow.up") {}) }
            ToolbarItem(placement: .bottomBar) { own(Toggle("Like", systemImage: "heart", isOn: $isOn)) }
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) { own(Button("Select") {}) }
        }
    }

    @ViewBuilder private func own(_ item: some View) -> some View {
        switch place {
        case "item": item.tint(.orange)
        case "style": item.foregroundStyle(.orange)
        default: item
        }
    }
}

/// A search field that always shows, over a page with a large title.
struct BarTintSearchPage: View {
    @State private var query = "stripe"

    var body: some View {
        NavigationStack {
            ScrollView { Stripes(count: 20) }
                .navigationTitle("Search")
                .navigationBarTitleDisplayMode(.large)
                .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Find a stripe")
                .toolbar { ToolbarItem { Button("Add", systemImage: "plus") {} } }
        }
        .tint(.orange)
    }
}

/// The system's colors on a medium sheet, in a popover and on plain glass. The page is dark on the left and green on the right.
struct SheetColorsPage: View {
    @State private var showsSheet = false
    @State private var showsPopover = false

    var body: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) { Color(white: 0.2); Color(red: 0.25, green: 0.6, blue: 0.4) }.ignoresSafeArea()
            VStack(spacing: 24) {
                HStack {
                    Button("Sheet") { showsSheet = true }
                    Button("Popover") { showsPopover = true }
                        .popover(isPresented: $showsPopover) { colors.padding(20).presentationCompactAdaptation(.popover) }
                }
                .buttonStyle(.borderedProminent)
                colors.padding(16).glassEffect(in: .rect(cornerRadius: 30))
            }
            .padding(.top, 20)
        }
        .sheet(isPresented: $showsSheet) { colors.padding(.top, 40).frame(maxHeight: .infinity, alignment: .top).presentationDetents([.medium]) }
    }

    private var colors: some View {
        let system: [Color] = [.red, .orange, .yellow, .green, .mint, .teal, .cyan, .blue, .indigo, .purple, .pink, .brown, .gray]
        let grays = [UIColor.systemGray2, .systemGray3, .systemGray4, .systemGray5, .systemGray6, .systemFill, .secondarySystemFill, .separator, .secondaryLabel, .tertiaryLabel, .secondarySystemBackground].map { Color(uiColor: $0) }
        let all = system + grays
        return VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: 10) { ForEach(0..<6, id: \.self) { all[row * 6 + $0].frame(width: 42, height: 30) } }
            }
            HStack(spacing: 14) {
                Text("Red").foregroundStyle(.red); Text("Blue").foregroundStyle(.blue); Text("Gray").foregroundStyle(.gray); Text("Second").foregroundStyle(.secondary)
                Image(systemName: "square.fill").foregroundStyle(.green)
            }
            .font(.system(size: 22, weight: .black))
        }
    }
}

/// Menus from buttons at the sides and at the bottom.
struct MenuPlacesPage: View {
    var body: some View {
        ZStack {
            Stripes(count: 15).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).ignoresSafeArea()
            VStack {
                HStack { Spacer(); menu("Right") }.padding(.top, 120)
                menu("Middle").padding(.top, 60)
                Spacer()
                HStack { menu("Low left"); Spacer(); menu("Low right") }
            }
            .padding(16)
        }
    }

    private func menu(_ title: String) -> some View {
        Menu(title) { Button("First") {}; Button("Second") {}; Button("Third") {} }.buttonStyle(.glass)
    }
}

/// Bars whose items are stacks with room between their parts, as many older apps have them: `-stack two|three|text|wide|group`, or `top` for the title bar.
struct BarStackPage: View {
    private let kind = UserDefaults.standard.string(forKey: "stack") ?? "two"

    var body: some View {
        NavigationStack {
            Stripes(count: 15)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .navigationTitle("Stack")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if kind == "group" {
                        ToolbarItemGroup(placement: .bottomBar) {
                            symbol("folder.badge.plus")
                            Spacer()
                            Text("Updated Just Now").font(.caption2)
                            Spacer()
                            symbol("square.and.pencil")
                        }
                    } else if kind == "top" {
                        ToolbarItem(placement: .topBarTrailing) { HStack { symbol("folder"); symbol("square.and.pencil") } }
                        ToolbarItem(placement: .topBarLeading) { HStack { Button("Today") {}; Button("Inbox") {} } }
                    } else {
                        ToolbarItem(placement: .bottomBar) { stack }
                    }
                }
        }
    }

    @ViewBuilder private var stack: some View {
        switch kind {
        case "three": HStack { symbol("line.3.horizontal"); Spacer(); Text("Updated Just Now").font(.caption2); Spacer(); symbol("square.and.pencil") }
        case "text": HStack { Button("Today") {}; Button("Calendars") {}; Button("Inbox") {} }
        case "wide": Text("Wide").frame(maxWidth: .infinity)
        default: HStack { Image(systemName: "folder.badge.plus"); Spacer(); Image(systemName: "square.and.pencil") }
        }
    }

    private func symbol(_ name: String) -> some View { Button {} label: { Image(systemName: name) } }
}

/// Bars that ask for a dark look over a dark page while the app is light, and prominent buttons with a label of their own color.
struct BarSchemePage: View {
    var body: some View {
        TabView {
            NavigationStack { page("Dark").toolbarColorScheme(.dark, for: .navigationBar, .tabBar) }.tabItem { Label("Dark", systemImage: "moon") }
            NavigationStack { page("Plain") }.tabItem { Label("Plain", systemImage: "sun.max") }
        }
    }

    private func page(_ title: String) -> some View {
        VStack(spacing: 24) {
            Button {} label: { Label("Black", systemImage: "play.fill") }.buttonStyle(.glassProminent).tint(.white).foregroundStyle(.black)
            Button("White") {}.buttonStyle(.glassProminent).tint(.white)
            Button("Yellow") {}.buttonStyle(.borderedProminent).tint(.yellow).foregroundStyle(.black)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.35, green: 0.08, blue: 0.05), ignoresSafeAreaEdges: .all)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button("Star", systemImage: "star") {} }
            ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} }
        }
    }
}

/// Glass that is turned in space, alone and on top of something.
struct TiltedPage: View {
    var body: some View {
        StripedPage {
            card.rotation3DEffect(.degrees(35), axis: (x: 0, y: 1, z: 0)).offset(x: 20, y: 80)
            card.rotation3DEffect(.degrees(-35), axis: (x: 1, y: 0, z: 0), perspective: 0.6).offset(x: 210, y: 80)
            GlassEffectContainer(spacing: 20) {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill").frame(width: 56, height: 56).glassEffect()
                    Image(systemName: "forward.fill").frame(width: 56, height: 56).glassEffect()
                }
            }
            .scaleEffect(1.3)
            .rotation3DEffect(.degrees(50), axis: (x: 0, y: 1, z: 0)).offset(x: 40, y: 370)
            Text("Clear").frame(width: 150, height: 70).glassEffect(.clear, in: .rect(cornerRadius: 20)).opacity(0.7)
                .rotation3DEffect(.degrees(40), axis: (x: 1, y: 1, z: 0)).offset(x: 220, y: 360)
            Button("Button") {}.buttonStyle(.glassProminent).controlSize(.large)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0)).offset(x: 40, y: 500)
            Text("Large").frame(width: 300, height: 190).glassEffect(in: .rect(cornerRadius: 34))
                .rotation3DEffect(.degrees(30), axis: (x: 1, y: 0, z: 0)).offset(x: 50, y: 580)
        }
    }
    /// Glass on top of something in the same tilted view.
    private var card: some View {
        LinearGradient(colors: [.indigo, .orange], startPoint: .top, endPoint: .bottom).frame(width: 170, height: 240).clipShape(.rect(cornerRadius: 24))
            .overlay(alignment: .bottom) { Label("Paris", systemImage: "airplane").padding(12).glassEffect().padding(14) }
    }
}
/// Glass in shapes other than rounded rectangles: regular at the top, clear below, then two that flow together and one out of focus.
struct ShapesPage: View {
    var body: some View {
        StripedPage {
            ForEach(0..<2) { row in
                let glass: Glass = row == 0 ? .regular : .clear, y = 70 + CGFloat(row) * 260
                piece(110, 110).glassEffect(glass, in: Star()).offset(x: 20, y: y)
                piece(110, 110).glassEffect(glass, in: Ring()).offset(x: 146, y: y)
                piece(100, 110).glassEffect(glass, in: .ellipse).offset(x: 276, y: y)
                piece(170, 110).glassEffect(glass, in: Wave()).offset(x: 20, y: y + 130)
                piece(170, 110).glassEffect(glass, in: UnevenRoundedRectangle(topLeadingRadius: 50, bottomTrailingRadius: 50)).offset(x: 206, y: y + 130)
            }
            GlassEffectContainer(spacing: 30) {
                HStack(spacing: 8) {
                    piece(90, 90).glassEffect(in: Star())
                    piece(70, 90).glassEffect(in: .ellipse)
                }
            }
            .offset(x: 20, y: 600)
            piece(160, 90).glassEffect(.clear, in: Wave()).blur(radius: 4).offset(x: 210, y: 600)
        }
    }
    private func piece(_ width: CGFloat, _ height: CGFloat) -> some View { Color.clear.frame(width: width, height: height) }
}
private struct Star: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines((0..<10).map { i in
                let angle = Double(i) * .pi / 5 - .pi / 2, reach = i.isMultiple(of: 2) ? 0.5 : 0.24
                return CGPoint(x: rect.midX + cos(angle) * reach * rect.width, y: rect.midY + sin(angle) * reach * rect.height)
            })
            path.closeSubpath()
        }
    }
}
private struct Ring: Shape {
    func path(in rect: CGRect) -> Path {
        Path { $0.addEllipse(in: rect.insetBy(dx: 12, dy: 12)) }.strokedPath(StrokeStyle(lineWidth: 24))
    }
}
/// A thick line, as in handwriting.
private struct Wave: Shape {
    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: 14, dy: 14)
        return Path { path in
            path.move(to: CGPoint(x: box.minX, y: box.maxY))
            path.addCurve(to: CGPoint(x: box.midX, y: box.midY), control1: CGPoint(x: box.minX + 20, y: box.minY - 50), control2: CGPoint(x: box.midX - 10, y: box.minY - 20))
            path.addCurve(to: CGPoint(x: box.maxX, y: box.minY), control1: CGPoint(x: box.midX + 10, y: box.maxY + 50), control2: CGPoint(x: box.maxX - 10, y: box.maxY + 30))
        }.strokedPath(StrokeStyle(lineWidth: 26, lineCap: .round, lineJoin: .round))
    }
}

/// Glass and materials in views with a mask: a plain rectangle, one that fades, and in a group of its own.
struct MaskedPage: View {
    private let fade = LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.3), .init(color: .black, location: 0.7), .init(color: .clear, location: 1)],
                                      startPoint: .leading, endPoint: .trailing)
    var body: some View {
        ZStack {
            Stripes(count: 15)
            VStack(spacing: 16) {
                row("No mask")
                row("Rectangle").mask { Rectangle().padding(.vertical, -24) }
                row("Fading").mask { fade }
                row("Group").compositingGroup()
                row("Half").opacity(0.5)
                ScrollView {
                    VStack {
                        ForEach(0..<6) { Text("Card \($0)").frame(maxWidth: .infinity, minHeight: 70).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20)) }
                    }
                }
                .frame(height: 220)
                .mask { LinearGradient(colors: [.clear, .black, .black, .clear], startPoint: .top, endPoint: .bottom) }
            }
            .padding(.horizontal, 20)
        }
    }
    private func row(_ name: String) -> some View {
        HStack {
            Text(name).padding(12).glassEffect(.regular)
            Text("Clear").padding(12).glassEffect(.clear)
            Text("Tint").padding(12).glassEffect(.regular.tint(.blue))
            Text("Thin").padding(12).background(.ultraThinMaterial, in: Capsule())
        }
        .frame(maxWidth: .infinity)
    }
}

/// Segmented pickers in the bar: at the start with and without the bar's glass, as the title, and at the bottom.
struct BarPickerPage: View {
    /// From the launch argument `-place own|shared|title|bottom`.
    private let place = UserDefaults.standard.string(forKey: "place") ?? "own"
    @State private var choice = 0
    var body: some View {
        NavigationStack {
            Stripes(count: 15).navigationTitle(place == "title" ? "" : "Home").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    switch place {
                    case "title": ToolbarItem(placement: .principal) { picker }
                    case "bottom": ToolbarItem(placement: .bottomBar) { picker }
                    case "shared": ToolbarItem(placement: .topBarLeading) { picker }
                    default: ToolbarItem(placement: .topBarLeading) { picker }.sharedBackgroundVisibility(.hidden)
                    }
                    ToolbarItem(placement: .topBarTrailing) { Button("Account", systemImage: "person.crop.circle") {} }
                }
        }
    }
    private var picker: some View {
        Picker("Source", selection: $choice) { Text("Music").tag(0); Text("YouTube").tag(1) }.pickerStyle(.segmented).fixedSize()
    }
}

/// A large title in the row of the buttons, before and after scrolling, and on a second page.
struct InlineLargePage: View {
    var body: some View {
        NavigationStack {
            list("Inline Large").navigationDestination(for: Int.self) { _ in list("Second") }
        }
    }
    private func list(_ title: String) -> some View {
        List(0..<40, id: \.self) { NavigationLink("Row \($0)", value: $0) }
            .navigationTitle(title).toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                Button("Search", systemImage: "magnifyingglass") {}
                Button("Bell", systemImage: "bell") {}
            }
    }
}

/// A tab with the prominent role beside two and four others, resting and chosen.
@available(iOS 27.0, *)
struct ProminentTabPage: View {
    @State private var tab = 0
    @State private var hasMore = false

    var body: some View {
        TabView(selection: $tab) {
            Tab("Home", systemImage: "house.fill", value: 0) { Button("More tabs") { hasMore = true } }
            Tab("Budget", systemImage: "chart.pie.fill", value: 1) { Text("Budget") }
            if hasMore {
                Tab("Profile", systemImage: "person.fill", value: 2) { Text("Profile") }
                Tab("Saved", systemImage: "bookmark.fill", value: 3) { Text("Saved") }
            }
            Tab("Add", systemImage: "plus", value: 4, role: .prominent) { Text("Added") }
        }
    }
}

/// How a color's own gradient goes from top to bottom: grays, pale and strong colors, light and dark ones, and the
/// system's.
struct GradientsPage: View {
    private var colors: [Color] {
        let grays = [0, 0.2, 0.4, 0.5, 0.6, 0.7, 0.75, 0.8, 0.9, 1].map { Color(white: $0) }
        let strong = [0.0, 1 / 6.0, 1 / 3.0, 0.5, 2 / 3.0, 5 / 6.0].map { Color(hue: $0, saturation: 1, brightness: 0.8) }
        let pale = [0.0, 1 / 3.0, 2 / 3.0].flatMap { hue in [0.4, 0.9].map { Color(hue: hue, saturation: 0.45, brightness: $0) } }
        return grays + strong + pale + [.blue, .orange, .teal, .indigo, .yellow, .primary, .blue.opacity(0.5), .secondary]
    }

    var body: some View {
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(0..<5) { row in
                GridRow {
                    ForEach(0..<6) { column in Rectangle().fill(colors[row * 6 + column].gradient) }
                }
            }
        }
        .ignoresSafeArea()
    }
}
