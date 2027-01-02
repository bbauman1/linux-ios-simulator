import AuthenticationServices
import SwiftUI

/// Small rules of layout and drawing that are easiest to measure one by one. The page comes from the launch argument `-page <name>`.
@main struct DetailsApp: App {
    var body: some Scene {
        WindowGroup {
            switch UserDefaults.standard.string(forKey: "page") ?? "wrap" {
            case "cards": Cards()
            case "lone-spacers": LoneSpacersPage()
            case "wrap-widths": WrapWidthsPage()
            case "shadows": ShadowsPage()
            case "symbols": SymbolsPage(font: .body)
            case "symbols-large": SymbolsPage(font: .system(size: 22, weight: .semibold))
            case "palette": PalettePage()
            case "disabled": DisabledPage()
            case "apple-buttons": AppleButtonsPage()
            case "inset": EdgePage(kind: "inset")
            case "edge-bar": EdgePage(kind: "bar")
            case "edge-hard": EdgePage(kind: "hard")
            case "edge-top": EdgePage(kind: "top")
            case "edge-soft": EdgeSoftPage()
            case "edge-chips": EdgeChipsPage()
            case "glass-off": GlassOffPage()
            case "edge-heights": EdgeHeightsPage(height: UserDefaults.standard.double(forKey: "bar"))
            case "limits": LimitsPage()
            case "order": OrderPage()
            case "behind": BehindPage(kind: "fixed")
            case "behind-filled": BehindPage(kind: "filled")
            case "accent": AccentPage()
            case "styles": StylesPage()
            case "tables": TablesPage()
            case "wrap-short": WrapShortPage()
            case "wrap-long": WrapLongPage()
            case "wrap-kinds": WrapKindsPage()
            case "wrap-sizes": WrapSizesPage()
            case "wrap-share": WrapSharePage()
            case "wrap-pairs": WrapPairsPage()
            case "button-lines": ButtonLinesPage()
            case "button-corners": ButtonCornersPage()
            case "overflowing": OverflowingPage()
            case "edges": EdgesPage()
            case "grids": GridsPage()
            case "spacing": SpacingPage()
            case "spacing-inside": SpacingInsidePage()
            case "image-paint": ImagePaintPage()
            case "text-renderer": TextRendererPage()
            case "sliders": SlidersPage()
            case "section-margins": SectionMarginsPage()
            case "concentric": ConcentricPage()
            case "control-rows": ControlRowsPage()
            case "bar-title-aside": BarTitlePage(back: "Cupcake Corner", title: "Delivery details")
            case "bar-title-back": BarTitlePage(back: "All of the cupcakes", title: "Delivery details for Anna")
            case "bar-title-cut": BarTitlePage(back: "All of the cupcakes", title: "A title that is far too long for one bar")
            case "bar-title-buttons": BarTitlePage(back: "Cupcakes", title: "Delivery details", hasButtons: true)
            case "held-row": HeldRowPage()
            case "held-row-plain": HeldRowPage().listStyle(.plain)
            case "ignoring": IgnoringPage()
            case "ignoring-tabs": TabView { IgnoringPage().tabItem { Label("One", systemImage: "star") } }.ignoresSafeArea()
            case "underlines": UnderlinesPage()
            case "segments": SegmentsPage()
            case "list-below-large": ListBelowPage(isLarge: true, hasHeader: false)
            case "list-below-large-header": ListBelowPage(isLarge: true, hasHeader: true)
            case "list-below-small": ListBelowPage(isLarge: false, hasHeader: false)
            case "list-below-small-header": ListBelowPage(isLarge: false, hasHeader: true)
            case "list-below-bare": ListsInStackPage()
            case "edit-refresh": EditRefreshPage()
            case "badges": BadgesPage()
            case "subtitle": SubtitlePage(mode: .large, isOwn: false)
            case "subtitle-inline": SubtitlePage(mode: .inline, isOwn: false)
            case "subtitle-views": SubtitlePage(mode: .large, isOwn: true)
            case "subtitle-views-inline": SubtitlePage(mode: .inline, isOwn: true)
            case "tilted": TiltedPage()
            case "layout-stacks": LayoutStacksPage()
            case "layout-guides": LayoutGuidesPage()
            case "layout-grids": LayoutGridsPage()
            case "layout-fits": LayoutFitsPage()
            case "layout-safe": LayoutSafePage()
            case "layout-scrolls": LayoutScrollsPage()
            case "layout-texts": LayoutTextsPage()
            case "layout-forms": LayoutFormsPage()
            case "bar-edit": BarEditPage()
            case "bar-toggles": BarTogglesPage()
            case "split-set": SplitSetPage()
            case "split-column": SplitColumnPage()
            case "group-boxes": GroupBoxesPage()
            case "big-text": BigTextPage()
            case "named": NamedPage()
            case "status-text": StatusPage(kind: 0)
            case "status-pair": StatusPage(kind: 1)
            case "status-between": StatusPage(kind: 2)
            case "status-button": StatusPage(kind: 3)
            case "renderer-cuts": RendererCutsPage()
            case "phases": PhasesPage()
            case "spaces": SpacesPage()
            case "bar-places": BarPlacesPage()
            case "spinners": SpinnersPage()
            case "field-rows": FieldRowsPage()
            case "levels": LevelsPage()
            case "tall-page": TallPage()
            case "offers": OffersPage()
            case "offers-lazy": OffersPage(kind: "lazy")
            case "offers-list": OffersPage(kind: "list")
            case "mirrored": MirroredPage()
            case "corners": CornersPage()
            case "corners-sheet": Color.clear.sheet(isPresented: .constant(true)) { CornersPage().presentationDetents([.medium]) }
            case "title-views": TitleViewsPage(mode: .inline)
            case "title-views-large": TitleViewsPage(mode: .large)
            case "tab-off": TabOffPage()
            case "bordered-fields": BorderedFieldsPage()
            case "text-scale": TextScalePage()
            case "search-button": SearchButtonPage()
            default: WrapPage()
            }
        }
    }
}

// MARK: Where the last line gets a second word

struct WrapPage: View {
    private let texts = ["A quiet song for a long evening", "Tomorrow we leave early", "Green hills and rivers beyond", "One two three four five six seven eight", "Slow trains cross extraordinary landscapes"]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach([110.0, 150.0, 200.0], id: \.self) { width in
                HStack(alignment: .top, spacing: 10) {
                    ForEach(texts.prefix(width > 180 ? 1 : 2), id: \.self) { Text($0).frame(width: width, alignment: .leading).background(Color.yellow.opacity(0.3)) }
                }
            }
            ForEach(texts, id: \.self) { Text($0).font(.system(size: 32, weight: .heavy)).multilineTextAlignment(.center).frame(width: 346).background(Color.green.opacity(0.2)) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
/// The same text in ever wider frames shows at which width a word moves.
struct WrapWidthsPage: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ForEach(["Keep the old songs together", "Small islands everywhere"], id: \.self) { text in
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(0..<15) { Text(text).font(.system(size: 14)).frame(width: 90 + 6 * CGFloat($0), alignment: .leading).background(Color.yellow.opacity(0.3)) }
                }
                .frame(width: 180, alignment: .leading)
            }
        }
    }
}

// MARK: What casts a shadow

struct ShadowsPage: View {
    private func tile<V: View>(_ name: String, @ViewBuilder _ content: () -> V) -> some View { VStack(spacing: 24) { content(); Text(name).font(.caption2) } }
    private var symbol: some View { Image(systemName: "star.fill").font(.system(size: 44)).foregroundStyle(.white) }
    var body: some View {
        Grid(horizontalSpacing: 36, verticalSpacing: 26) {
            GridRow {
                tile("solid background") { symbol.frame(width: 90, height: 90).background(Color.green).shadow(color: .black, radius: 8, y: 6) }
                tile("clear background") { symbol.frame(width: 90, height: 90).background(Color.green.opacity(0.5)).shadow(color: .black, radius: 8, y: 6) }
                tile("composited") { symbol.frame(width: 90, height: 90).background(Color.green.opacity(0.5)).compositingGroup().shadow(color: .black, radius: 8, y: 6) }
            }
            GridRow {
                tile("stack") { ZStack { Color.green; symbol }.frame(width: 90, height: 90).shadow(color: .black, radius: 8, y: 6) }
                tile("clipped") { ZStack { Color.green; symbol }.frame(width: 90, height: 90).clipShape(RoundedRectangle(cornerRadius: 20)).shadow(color: .black, radius: 8, y: 6) }
                tile("faded") { ZStack { Color.green; symbol }.frame(width: 90, height: 90).opacity(0.7).shadow(color: .black, radius: 8, y: 6) }
            }
            GridRow {
                tile("gradient") { symbol.frame(width: 90, height: 90).background(LinearGradient(colors: [.green, .teal], startPoint: .top, endPoint: .bottom)).shadow(color: .black, radius: 8, y: 6) }
                tile("clear edge") { ZStack { Color.green; symbol }.frame(width: 90, height: 90).padding(6).background(Color.gray.opacity(0.3)).shadow(color: .black, radius: 8, y: 6) }
                tile("two shapes") { ZStack { Circle().fill(.green).offset(x: -15); Circle().fill(.orange).offset(x: 15) }.frame(width: 60, height: 60).frame(width: 90, height: 90).shadow(color: .black, radius: 8, y: 6) }
            }
            GridRow {
                tile("twice") { symbol.shadow(color: .black, radius: 8, y: 6).frame(width: 90, height: 90).background(Color.green).shadow(color: .red, radius: 8, y: 6) }
                tile("rotated") { ZStack { Color.green; symbol }.frame(width: 90, height: 90).rotationEffect(.degrees(20)).shadow(color: .black, radius: 8, y: 6) }
                tile("material") { symbol.frame(width: 90, height: 90).background(.thinMaterial).shadow(color: .black, radius: 8, y: 6) }
            }
        }
    }
}

// MARK: How much room symbols take

/// Shows its content with the size it was given, which also ends up in the accessibility tree.
struct Measured<Content: View>: View {
    let name: String
    @ViewBuilder let content: Content
    @State private var size = CGSize.zero
    var body: some View {
        HStack(spacing: 8) {
            content.background(Color.yellow.opacity(0.3)).onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }
            Spacer()
            Text(verbatim: "\(name) \(String(format: "%.2f x %.2f", size.width, size.height))").font(.system(size: 11, design: .monospaced))
        }
    }
}
struct SymbolsPage: View {
    let font: Font
    var body: some View {
        VStack(spacing: 6) {
            ForEach(["circle", "circle.fill", "checkmark.circle.fill", "xmark.circle", "square", "checkmark.square.fill", "star", "star.fill", "heart.fill", "checkmark", "chevron.right", "plus", "gear", "trash", "person.crop.circle", "bell"], id: \.self) { name in
                Measured(name: name) { Image(systemName: name).font(font) }
            }
            Measured(name: "small circle") { Image(systemName: "circle.fill").font(font).imageScale(.small) }
            Measured(name: "large circle") { Image(systemName: "circle.fill").font(font).imageScale(.large) }
            Measured(name: "row") { HStack { Image(systemName: "circle").font(font); Text("Text").font(font) } }
            Measured(name: "label") { Label("Text", systemImage: "checkmark.circle.fill").font(font) }
            Measured(name: "caption label") { Label("Text", systemImage: "checkmark.circle.fill").font(.caption) }
        }
        .padding(.horizontal)
    }
}
struct PalettePage: View {
    private let names = ["star.circle.fill", "xmark.circle.fill", "checkmark.square.fill", "plus.circle", "bell.badge.fill", "person.crop.circle.badge.plus"]
    private func row<V: View>(_ name: String, @ViewBuilder _ style: @escaping (Image) -> V) -> some View {
        VStack(spacing: 6) { HStack(spacing: 14) { ForEach(names, id: \.self) { style(Image(systemName: $0)) } }.font(.system(size: 38)); Text(name).font(.caption2) }
    }
    var body: some View {
        VStack(spacing: 18) {
            row("plain") { $0.foregroundStyle(.blue) }
            row("two styles") { $0.foregroundStyle(.white, .green) }
            row("three styles") { $0.foregroundStyle(.white, .green, .orange) }
            row("hierarchical") { $0.symbolRenderingMode(.hierarchical).foregroundStyle(.blue) }
            row("palette, one style") { $0.symbolRenderingMode(.palette).foregroundStyle(.blue) }
            row("multicolor") { $0.symbolRenderingMode(.multicolor) }
            VStack { Text("Primary"); Text("Secondary").foregroundStyle(.secondary); Text("Tertiary").foregroundStyle(.tertiary) }.foregroundStyle(.red)
            VStack { Text("Primary"); Text("Secondary").foregroundStyle(.secondary); Text("Tertiary").foregroundStyle(.tertiary) }.foregroundStyle(.red, .green, .blue)
            Button {} label: { HStack { Text("Button"); Text("Secondary").foregroundStyle(.secondary) } }
            HStack { Text("Nested"); HStack { Text("Secondary").foregroundStyle(.secondary) }.foregroundStyle(.secondary) }
        }
    }
}

// MARK: Disabled controls and the system's button

struct DisabledPage: View {
    private var label: some View { HStack { Image(systemName: "arrow.up").foregroundStyle(.white).frame(width: 34, height: 34).background(Color.red, in: Circle()); Text("Send"); Text("Gray").foregroundStyle(.secondary) } }
    var body: some View {
        HStack(spacing: 30) {
            ForEach([false, true], id: \.self) { isDisabled in
                VStack(spacing: 22) {
                    Button {} label: { label }
                    Button {} label: { label }.buttonStyle(.plain)
                    Button {} label: { label }.buttonStyle(.borderless)
                    Button {} label: { label }.buttonStyle(.bordered)
                    Button {} label: { label }.buttonStyle(.borderedProminent)
                    label
                    Toggle("Switch", isOn: .constant(true))
                    Slider(value: .constant(0.5))
                    TextField("Name", text: .constant("Text")).textFieldStyle(.roundedBorder)
                    Stepper("Step", value: .constant(1))
                }
                .disabled(isDisabled)
            }
        }
        .padding()
    }
}
struct AppleButtonsPage: View {
    var body: some View {
        VStack(spacing: 14) {
            SignInWithAppleButton(.continue) { _ in } onCompletion: { _ in }.frame(height: 30)
            SignInWithAppleButton(.continue) { _ in } onCompletion: { _ in }.frame(height: 44)
            SignInWithAppleButton(.continue) { _ in } onCompletion: { _ in }.frame(height: 56)
            SignInWithAppleButton(.signIn) { _ in } onCompletion: { _ in }.frame(width: 200, height: 44)
            SignInWithAppleButton(.signUp) { _ in } onCompletion: { _ in }.signInWithAppleButtonStyle(.white).frame(height: 50)
            SignInWithAppleButton(.signIn) { _ in } onCompletion: { _ in }.signInWithAppleButtonStyle(.whiteOutline).frame(height: 50)
            SignInWithAppleButton(.continue) { _ in } onCompletion: { _ in }.frame(width: 140, height: 50)
        }
        .padding(24).background(Color.gray.opacity(0.4))
    }
}

// MARK: Content under bars

struct EdgePage: View {
    let kind: String
    private var rows: some View {
        ScrollView {
            VStack(spacing: 0) { ForEach(0..<40) { Text("Row \($0) of text").frame(maxWidth: .infinity, minHeight: 40).background($0 % 2 == 0 ? Color.orange : Color.blue) } }
        }
    }
    private var bar: some View { Text("Bar").frame(maxWidth: .infinity, minHeight: 100).border(Color.red) }
    var body: some View {
        if kind == "inset" {
            rows.safeAreaInset(edge: .bottom) { bar }.safeAreaInset(edge: .top) { bar }
        } else if #available(iOS 26, *) {
            switch kind {
            case "hard": rows.scrollEdgeEffectStyle(.hard, for: .all).safeAreaBar(edge: .bottom) { bar }
            case "top": rows.safeAreaBar(edge: .top) { bar }
            default: rows.safeAreaBar(edge: .bottom) { bar }
            }
        } else { Text("Needs iOS 26") }
    }
}

/// Light text on black shows how blurred it is at each height.
struct EdgeSoftPage: View {
    private var bar: some View { Text("Bar").foregroundStyle(.white).frame(width: 60, height: 160).border(Color.red) }
    var body: some View {
        if #available(iOS 26, *) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(0..<60) { Text("Row \($0) of quite some text").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 24, alignment: .leading).padding(.leading, 8).background($0 % 6 == 0 ? Color.green : Color.black) }
                }
            }
            .scrollEdgeEffectStyle(.soft, for: .all)
            .safeAreaBar(edge: .bottom) { bar }
            .safeAreaBar(edge: .top) { bar }
            .background(.black)
        } else { Text("Needs iOS 26") }
    }
}

/// Soft edges under bars of any height, `-bar <points>`. The even column shows how strong the content still is, the lines how blurred.
struct EdgeHeightsPage: View {
    let height: CGFloat
    private var bar: some View { Color.clear.frame(width: 60, height: height).border(Color.red) }
    var body: some View {
        if #available(iOS 26, *) {
            ScrollView {
                HStack(spacing: 0) {
                    Color.white.frame(width: 100)
                    Color.clear.frame(width: 100)
                    VStack(spacing: 0) {
                        ForEach(0..<360, id: \.self) { Color.white.opacity($0.isMultiple(of: 2) ? 1 : 0).frame(height: 4) }
                    }
                    .frame(width: 80)
                    VStack(spacing: 0) {
                        ForEach(0..<48, id: \.self) { Text("Row \($0)").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 30) }
                    }
                }
                .frame(height: 1440)
            }
            .scrollEdgeEffectStyle(.soft, for: .all)
            .safeAreaBar(edge: .bottom) { bar }
            .safeAreaBar(edge: .top) { bar }
            .background(.black)
        } else { Text("Needs iOS 26") }
    }
}

/// Gray capsules that run under a soft bottom bar, with a disabled glass button. A tap on a capsule fills the bar with a row above the
/// button and enables it.
struct EdgeChipsPage: View {
    @State private var chosen = false
    private func chip(_ text: String, _ color: Color, _ ink: Color) -> some View {
        Text(text).font(.system(size: 17, weight: .semibold)).foregroundStyle(ink).padding(.horizontal, 18).frame(height: 38).background(color, in: Capsule())
    }
    @ViewBuilder private var bar: some View {
        if #available(iOS 26, *) {
            VStack(spacing: 12) {
                if chosen {
                    HStack(spacing: 8) { chip("First", .white, .black); chip("Second", .white, .black); Spacer() }
                }
                Button { } label: { Text("Next").frame(maxWidth: .infinity) }
                    .buttonStyle(.glassProminent).tint(.red).buttonBorderShape(.capsule).controlSize(.large)
                    .font(.system(size: 17, weight: .semibold))
                    .disabled(!chosen)
            }
            .padding(.horizontal).padding(.top, 12).padding(.bottom, 8)
        }
    }
    var body: some View {
        if #available(iOS 26, *) {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(0..<30, id: \.self) { row in
                        HStack(spacing: 8) { ForEach(["Grey", "Longer grey", "Row \(row)"], id: \.self) { chip($0, Color(white: 0.16), .white) } }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal)
                .contentShape(Rectangle()).onTapGesture { chosen = true }
            }
            .scrollEdgeEffectStyle(.soft, for: .bottom)
            .safeAreaBar(edge: .bottom) { bar }
            .background(.black)
            .environment(\.colorScheme, .dark)
        } else { Text("Needs iOS 26") }
    }
}

/// Disabled prominent glass buttons with several tints over black, gray and white, and two in a bar. The last column is plain glass.
struct GlassOffPage: View {
    private let tints: [Color?] = [nil, .red, .green, .yellow, .white, .black]
    var body: some View {
        if #available(iOS 26, *) {
            VStack(spacing: 0) {
                ForEach([0.0, 0.25, 0.5, 1.0], id: \.self) { white in
                    VStack(spacing: 20) {
                        HStack(spacing: 8) {
                            ForEach(0..<6, id: \.self) { i in Button { } label: { Text(" ").frame(width: 26) }.buttonStyle(.glassProminent).tint(tints[i]) }
                        }
                        HStack(spacing: 8) {
                            Button { } label: { Text(" ").frame(width: 26) }.buttonStyle(.glass)
                            Button { } label: { Text(" ").frame(width: 260) }.buttonStyle(.glassProminent).tint(.red)
                        }
                    }
                    .frame(maxWidth: .infinity).frame(height: 160).background(Color(white: white))
                }
                Color.black
            }
            .ignoresSafeArea()
            .safeAreaBar(edge: .bottom) {
                HStack {
                    Button { } label: { Text(" ").frame(maxWidth: .infinity) }.buttonStyle(.glassProminent)
                    Button { } label: { Text(" ").frame(maxWidth: .infinity) }.buttonStyle(.glassProminent).tint(.red)
                }
                .controlSize(.large).padding(.horizontal)
            }
            .disabled(true)
        } else { Text("Needs iOS 26") }
    }
}

// MARK: Limits without a proposal, and rows with too little room

struct LimitsPage: View {
    private func count(_ symbol: String, _ number: String) -> some View {
        Button { } label: {
            HStack(spacing: 2) { Image(systemName: symbol); Text(number).font(.footnote).lineLimit(1).minimumScaleFactor(0.6) }.padding(.vertical, 6).padding(.horizontal, 8)
        }
        .buttonStyle(.plain).background(Color.yellow.opacity(0.4))
    }
    private func row(_ width: CGFloat) -> some View {
        HStack {
            count("star", "34"); count("heart", "8"); count("circle", "1500")
            HStack { Image(systemName: "square").padding(.horizontal, 8); Spacer() }.background(Color.green.opacity(0.3))
            Image(systemName: "ellipsis").background(Color.blue.opacity(0.3))
        }
        .frame(width: width).border(Color.gray)
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "square.fill").resizable().aspectRatio(contentMode: .fit).frame(maxHeight: 50).border(Color.red)
                Image(systemName: "square.fill").resizable().frame(maxHeight: 30).border(Color.red)
                Color.orange.frame(maxHeight: 40).border(Color.red)
                Color.orange.frame(minHeight: 24, maxHeight: 40).border(Color.red)
                Text("One two three four five six seven eight nine ten eleven twelve").frame(maxWidth: 140, maxHeight: 40).border(Color.red)
                Text("One two three four five six seven eight nine ten").frame(maxWidth: 140).fixedSize().border(Color.red)
                ForEach([230.0, 250, 270, 290, 320], id: \.self) { row($0) }
            }
            .padding(.top, 20)
        }
    }
}

// MARK: How short the line above may get when its last word moves down

struct WrapShortPage: View {
    private let starts = ["nnn", "nnnn", "nnnnn", "nnnnnn", "nnnnnnn", "nnnnnnnn", "nnnnnnnnn", "nnnnnnnnnn", "nnnnnnnnnnn", "nnnnnnnnnnnn"]
    private func column(_ end: String, _ width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(starts, id: \.self) { Text($0 + " " + end).frame(width: width, alignment: .leading).background(Color.yellow.opacity(0.4)) }
        }
        .font(.system(size: 14))
    }
    var body: some View {
        HStack(alignment: .top, spacing: 8) { column("nnnnnnnn nnnnnn", 126); column("nnnnn nnnnnnnn", 126); column("nnnnnnnnnn nnn", 126) }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Longer sentences: does the last word still take the one before it along, and does a comma matter?
struct WrapLongPage: View {
    private func column(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(0..<18) { Text(text).frame(width: 116 + 3.5 * CGFloat($0), alignment: .leading).background(Color.yellow.opacity(0.4)) }
        }
        .font(.system(size: 11)).frame(width: 180, alignment: .leading)
    }
    var body: some View {
        HStack(alignment: .top, spacing: 8) { column("Find articles, sources, people, and categories."); column("Find the articles of most people and categories") }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
/// The same sentence with the things that libraries add to it.
struct WrapKindsPage: View {
    private let text = Text("Find articles, sources, people, and categories.")
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach([235, 250, 265, 280], id: \.self) { (width: CGFloat) in
                VStack(alignment: .leading, spacing: 4) {
                    text
                    text.fixedSize(horizontal: false, vertical: true)
                    text.lineSpacing(3)
                    text.lineLimit(2).minimumScaleFactor(0.9)
                }
                .background(Color.yellow.opacity(0.4)).frame(width: width, alignment: .leading)
            }
        }
        .font(.subheadline).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The same again in many sizes, as plain sizes and as text styles, each with the same room for its size.
struct WrapSizesPage: View {
    private func long(_ font: Font, _ size: CGFloat, inStack: Bool = false) -> some View {
        let text = Text("Find articles, sources, people, and categories.").font(font), width = size * 17.4
        return Group { if inStack { VStack(alignment: .leading) { text; Color.red.frame(width: 20, height: 2) }.frame(width: width, alignment: .leading) } else { text.frame(width: width, alignment: .leading) } }
            .background(Color.yellow.opacity(0.4))
    }
    private func short(_ font: Font, _ size: CGFloat) -> some View {
        Text("Keep the old songs together").font(font).frame(width: size * 10, alignment: .leading).background(Color.green.opacity(0.3))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach([11, 12, 13, 14, 15, 16, 17], id: \.self) { (size: CGFloat) in long(.system(size: size), size) }
            long(.caption2, 11); long(.footnote, 13); long(.subheadline, 15); long(.body, 17)
            long(.system(size: 11), 11, inStack: true); long(.system(size: 15), 15, inStack: true)
            HStack { short(.system(size: 11), 11); short(.system(size: 17), 17) }
            HStack { short(.caption2, 11); short(.body, 17) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Ever more words before the last two, in a frame that holds all but the last one. Letters of one width, so that lengths are exact.
struct WrapSharePage: View {
    private func block(_ end: String, _ last: String) -> some View {
        ForEach(1..<10) { (count: Int) in
            let start = Array(repeating: "nnnn", count: count).joined(separator: " ") + " " + end
            Text(start + " " + last).frame(width: (CGFloat(start.count) + 1.5) * 9 * 0.605, alignment: .leading).background(Color.yellow.opacity(0.4))
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            block("nnnnn", "nnnnnnnn").padding(.bottom, 1)
            block("nnn", "nnnnnnnnnnn").padding(.bottom, 1)
            block("nnnnn", "nnn")
        }
        .font(.system(size: 9, design: .monospaced)).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Is it the length of the last word that counts, or that of the one before it?
struct WrapPairsPage: View {
    private func column(_ last: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(1..<9) { (before: Int) in
                Text("nnnn nnnn nnnn " + String(repeating: "n", count: before) + " " + String(repeating: "n", count: last))
                    .frame(width: (CGFloat(before) + 16.5) * 8 * 0.605, alignment: .leading).background(Color.yellow.opacity(0.4))
            }
        }
        .frame(width: 120, alignment: .leading)
    }
    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 6) { column(3); column(8); column(11) }
            HStack(spacing: 6) { column(5); column(9); column(13) }
        }
        .font(.system(size: 8, design: .monospaced)).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// On which side the lines of a button's text start when nothing says so, for every style and other things that act like buttons.
struct ButtonLinesPage: View {
    private struct Own: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.background(Color.yellow.opacity(0.4)) } }
    private struct OwnPrimitive: PrimitiveButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.background(Color.yellow.opacity(0.4)) } }
    private func label(_ name: String) -> some View { Text("\(name)\nis a second, longer line") }
    private var left: some View {
        VStack(spacing: 10) {
            Button {} label: { label("automatic") }
            Button {} label: { label("plain") }.buttonStyle(.plain)
            Button {} label: { label("borderless") }.buttonStyle(.borderless)
            Button {} label: { label("bordered") }.buttonStyle(.bordered)
            Button {} label: { label("prominent") }.buttonStyle(.borderedProminent)
            Button {} label: { label("own style") }.buttonStyle(Own())
            Button {} label: { label("own primitive") }.buttonStyle(OwnPrimitive())
            VStack { Button {} label: { label("leading outside") } }.multilineTextAlignment(.leading)
            VStack { Button {} label: { label("trailing outside") } }.multilineTextAlignment(.trailing)
        }
    }
    private var right: some View {
        VStack(spacing: 10) {
            NavigationLink { Text("page") } label: { label("link to a page") }
            NavigationLink { Text("page") } label: { label("link, plain") }.buttonStyle(.plain)
            Link(destination: URL(string: "https://example.com")!) { label("link") }
            Menu { Button("one") {} } label: { label("menu") }
            Menu { Button("one") {} } label: { label("menu, bordered") }.buttonStyle(.bordered)
            Toggle(isOn: .constant(true)) { label("toggle") }.toggleStyle(.button)
            ShareLink(item: "text") { label("share") }
            Toggle(isOn: .constant(true)) { label("switch") }.frame(width: 190)
        }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 6) { left; right }.font(.caption).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                List {
                    Button {} label: { label("in a list") }
                    Button {} label: { label("in a list, bordered") }.buttonStyle(.bordered)
                    NavigationLink { Text("page") } label: { label("link in a list") }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

/// How round filled buttons are, by the height of their label, the size of the control and the font.
struct ButtonCornersPage: View {
    private func column(_ size: ControlSize, _ heights: [CGFloat]) -> some View {
        VStack(spacing: 6) {
            ForEach(heights, id: \.self) { height in
                Button {} label: { Color.clear.frame(width: 50, height: height) }.buttonStyle(.borderedProminent)
            }
        }
        .controlSize(size)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                column(.mini, [10, 20, 40, 80])
                column(.small, [10, 20, 40, 80])
                column(.regular, [10, 14, 20, 30, 40, 80])
                column(.large, [10, 20, 40, 80])
            }
            HStack(alignment: .top, spacing: 8) {
                VStack(spacing: 6) {
                    Button("caption") {}.font(.caption)
                    Button("body") {}
                    Button("title") {}.font(.title)
                    Button("two\nlines") {}
                }
                .buttonStyle(.borderedProminent)
                VStack(spacing: 6) {
                    Button("caption") {}.font(.caption)
                    Button("body") {}
                    Button("title") {}.font(.title)
                    Button("two\nlines") {}
                }
                .buttonStyle(.bordered)
                VStack(spacing: 6) {
                    Button("shape") {}.buttonBorderShape(.roundedRectangle)
                    Button("two\nlines") {}.buttonBorderShape(.roundedRectangle)
                    Button("small") {}.controlSize(.small)
                    Button("two\nlines") {}.controlSize(.small)
                    Button("mini") {}.controlSize(.mini)
                }
                .buttonStyle(.borderedProminent)
                VStack(spacing: 6) {
                    Toggle("one", isOn: .constant(true))
                    Toggle("two\nlines", isOn: .constant(true))
                    Toggle("large", isOn: .constant(true)).controlSize(.large)
                    Toggle("small", isOn: .constant(true)).controlSize(.small)
                }
                .toggleStyle(.button)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

// MARK: Where a background goes that is larger than the screen, without and with the keyboard

struct BehindPage: View {
    let kind: String
    @State private var text = ""
    /// Rings around the middle show where it is.
    private var rings: some View {
        ZStack { Color.orange; ForEach(0..<6) { Circle().strokeBorder(.blue, lineWidth: 2).frame(width: 40 + 100 * CGFloat($0), height: 40 + 100 * CGFloat($0)) } }
    }
    private static let square = Image(size: CGSize(width: 100, height: 100)) { context in
        context.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 100)), with: .color(.green))
        context.fill(Path(ellipseIn: CGRect(x: 40, y: 40, width: 20, height: 20)), with: .color(.blue))
    }
    var body: some View {
        VStack { TextField("Name", text: $text).textFieldStyle(.roundedBorder).accessibilityIdentifier("name"); Spacer(); Text("Bottom") }
            .padding()
            .background { if kind == "fixed" { rings.frame(width: 560, height: 1000).ignoresSafeArea() } else { Self.square.resizable().scaledToFill().ignoresSafeArea() } }
    }
}

// MARK: What an accent color and a tint change

struct AccentPage: View {
    @State private var isOn = true
    private var controls: some View {
        VStack(spacing: 8) {
            HStack { Button("Bordered") {}.buttonStyle(.bordered); Button("Prominent") {}.buttonStyle(.borderedProminent); Button("Plain") {} }
            HStack { Toggle("On", isOn: $isOn).fixedSize(); ProgressView(value: 0.5).frame(width: 80); Image(systemName: "star.fill").foregroundStyle(.tint); Circle().fill(Color.accentColor).frame(width: 20, height: 20) }
        }
    }
    var body: some View {
        VStack(spacing: 18) {
            controls
            controls.accentColor(.red)
            controls.tint(.red)
            List {
                Label("Label", systemImage: "star")
                Label("Primary", systemImage: "star").foregroundStyle(.primary)
                Label("Green", systemImage: "star").foregroundStyle(.green)
                Label("Item tint", systemImage: "star").listItemTint(.purple)
                Label("Fixed", systemImage: "star").listItemTint(.fixed(.orange))
                Label("Monochrome", systemImage: "star").listItemTint(.monochrome)
            }
            .accentColor(.red)
        }
    }
}

// MARK: Styles that cast shadows and blend

struct StylesPage: View {
    var body: some View {
        VStack(spacing: 26) {
            HStack(spacing: 26) {
                Circle().fill(.white.shadow(.drop(radius: 6))).frame(width: 80, height: 80)
                Circle().fill(.white.shadow(.inner(radius: 6))).frame(width: 80, height: 80)
                Circle().fill(.yellow.shadow(.inner(color: .red, radius: 4, x: 6, y: 6)).shadow(.drop(color: .blue, radius: 2, y: 8))).frame(width: 80, height: 80)
            }
            Text("Drop").font(.system(size: 60, weight: .heavy)).foregroundStyle(.orange.shadow(.drop(color: .black.opacity(0.5), radius: 3, y: 4)))
            Text("Inner").font(.system(size: 60, weight: .heavy)).foregroundStyle(.orange.shadow(.inner(color: .black, radius: 3, y: 4)))
            HStack(spacing: 26) {
                Image(systemName: "star.fill").font(.system(size: 60)).foregroundStyle(.yellow.shadow(.drop(radius: 4, y: 4)))
                Text("Padded").padding().background(.regularMaterial.shadow(.drop(radius: 8)), in: Capsule())
                Text("Only").padding().background(.shadow(.drop(radius: 8)), in: Capsule())
            }
            ZStack {
                HStack(spacing: 0) { Color.red; Color.white; Color.black; Color.blue }
                VStack(spacing: 4) {
                    Rectangle().fill(.gray.blendMode(.multiply)); Rectangle().fill(.gray.blendMode(.screen)); Rectangle().fill(.gray.blendMode(.plusLighter)); Rectangle().fill(.gray.blendMode(.plusDarker))
                }
                .padding(8)
            }
            .frame(width: 320, height: 160)
            VStack { Text("Half"); Text("Second").foregroundStyle(.secondary) }.foregroundStyle(HierarchicalShapeStyle.primary.opacity(0.5))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(white: 0.85))
    }
}

// MARK: Tables

struct TablesPage: View {
    struct Fruit: Identifiable { let id: Int, name: String, weight: Int }
    private let fruits = [Fruit(id: 1, name: "Apple", weight: 5), Fruit(id: 2, name: "Pear", weight: 3), Fruit(id: 3, name: "Plum", weight: 2)]
    @State private var order = [KeyPathComparator(\Fruit.name)]
    @State private var chosen = Set<Int>()
    var body: some View {
        VStack {
            Table(fruits, selection: $chosen, sortOrder: $order) {
                TableColumn("Name", value: \.name)
                TableColumn("Weight", value: \.weight) { Text("\($0.weight) kg") }
            }
            Table(of: Fruit.self) {
                TableColumn("Name") { fruit in VStack(alignment: .leading) { Text(fruit.name); Text("\(fruit.weight) kg").font(.caption).foregroundStyle(.secondary) } }
                TableColumn("Weight") { Text("\($0.weight) kg") }
            } rows: {
                Section("First") { ForEach(fruits) { TableRow($0) } }
                Section("Second") { TableRow(Fruit(id: 9, name: "Fig", weight: 1)) }
            }
            .tableStyle(.inset)
        }
    }
}

// MARK: In which order appearances, changes and disappearances run

struct OrderPage: View {
    @Observable final class Model { var filter = "home" }
    @MainActor static var log: [String] = []
    static func note(_ text: String) { if log.count < 60 { log.append(text) } }
    struct Inner: View {
        @Binding var filter: String
        @State private var model = Model()
        var body: some View {
            VStack {
                Color.red.onAppear { OrderPage.note("first child appears") }.onDisappear { OrderPage.note("first child goes") }
                Color.blue.onAppear { OrderPage.note("second child appears") }.onDisappear { OrderPage.note("second child goes") }
            }
            .task { OrderPage.note("inner task") }
            .onAppear { OrderPage.note("inner appears, \(filter)"); model.filter = filter }
            .onDisappear { OrderPage.note("inner goes") }
            .onChange(of: filter) { old, new in OrderPage.note("filter \(old) > \(new)"); model.filter = new }
            .onChange(of: model.filter) { old, new in OrderPage.note("model \(old) > \(new)"); if filter != new, OrderPage.log.count < 60 { filter = new } }
        }
    }
    struct Watched: View {
        let account: Int, name: String
        var body: some View { Color.green.onChange(of: account) { OrderPage.note("\(name) sees the change") } }
    }
    @State private var filter = "trending"
    @State private var account = 0
    @State private var shown: [String] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack { Watched(account: account, name: "before"); Inner(filter: $filter).id(account); Watched(account: account, name: "after") }.frame(height: 20)
                .onChange(of: account) { Self.note("account changed"); filter = "home" }
                .onAppear { Self.note("outer appears") }
            HStack { Button("Change") { Self.note("-- a new account"); account = 1 }.accessibilityIdentifier("change"); Button("Show") { shown = Self.log }.accessibilityIdentifier("show") }
            ForEach(Array(shown.enumerated()), id: \.offset) { Text("\($0 + 1). \($1)").font(.system(size: 11)) }
            Spacer()
        }
        .padding(.horizontal)
    }
}

// MARK: Room around scenes, shapes of containers, and titles in the accent color

struct EdgesPage: View {
    private func box(_ name: String, _ color: Color) -> some View { color.opacity(0.4).frame(height: 24).accessibilityElement().accessibilityLabel(name) }
    var body: some View {
        VStack(spacing: 10) {
            box("scene", .red).scenePadding(.horizontal)
            box("scene minimum", .orange).scenePadding(.minimum, edges: .horizontal)
            box("scene vertical", .green).scenePadding(.vertical).background(.gray.opacity(0.2))
            box("padding", .blue).padding(.horizontal)
            box("safe area", .purple).safeAreaPadding(.horizontal)
            HStack {
                Button("Accent") {}.buttonStyle(.borderedProminent).foregroundColor(.accentColor).tint(.white)
                Button("Green") {}.buttonStyle(.borderedProminent).foregroundStyle(.green).tint(.black)
                Button("Bordered") {}.buttonStyle(.bordered).foregroundStyle(.green).tint(.red)
            }
            .padding(8).background(.gray)
            HStack(spacing: 12) {
                VStack { Text("Plain").padding(20) }.frame(width: 110, height: 90).background()
                VStack { Text("Clip").frame(width: 90, height: 70).background(.yellow).clipShape(ContainerRelativeShape()) }.frame(width: 110, height: 90).background(.white, in: ContainerRelativeShape())
                VStack { Text("In").frame(width: 60, height: 40).background(.mint, in: .containerRelative) }.frame(width: 110, height: 90).background(.background)
            }
            .padding(8).background(.gray).containerShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            HStack(spacing: 20) {
                ForEach(["person.badge.plus", "person.badge.minus", "folder.badge.plus", "wifi.exclamationmark", "bell.badge.fill", "checkmark.square.fill"], id: \.self) { Image(systemName: $0).symbolRenderingMode(.multicolor) }
            }
            .font(.title)
            Rectangle().fill(Gradient(colors: [.orange, .pink])).frame(height: 30)
            Gauge(value: 0.6) { Text("Supply") }.tint(Gradient(colors: [.cyan, .blue])).padding(.horizontal)
        }
    }
}

// MARK: Columns of grids that don't fit, and backgrounds in a container

struct GridsPage: View {
    private func grid(_ name: String, _ width: CGFloat, _ items: [GridItem]) -> some View {
        LazyVGrid(columns: items) { ForEach(0..<items.count * 4, id: \.self) { i in Color.blue.opacity(0.4).frame(height: 14).overlay { Text("\(i)").font(.caption2) }.accessibilityElement().accessibilityLabel("\(name) \(i)") } }
            .frame(width: width).border(.red)
    }
    var body: some View {
        VStack(spacing: 10) {
            grid("too wide", 300, [.init(.adaptive(minimum: 400))])
            grid("with a limit", 300, [.init(.adaptive(minimum: 80, maximum: 90))])
            grid("two", 300, [.init(.adaptive(minimum: 60)), .init(.adaptive(minimum: 100))])
            grid("fixed and adaptive", 300, [.init(.fixed(100)), .init(.adaptive(minimum: 50))])
            grid("flexible too wide", 300, [.init(.flexible(minimum: 200)), .init(.flexible(minimum: 200))])
            HStack {
                Text("Name").padding(8).background().padding(8).frame(width: 110, height: 70, alignment: .topLeading).background(.orange).containerShape(.rect(cornerRadius: 20))
                Text("Style").frame(width: 90, height: 70).background(.fill.tertiary).containerShape(.circle)
                Text("View").frame(width: 90, height: 70).background { Color.green }.containerShape(.rect(cornerRadius: 20))
            }
            HStack {
                Text("Over").frame(width: 90, height: 50).overlay(.red.opacity(0.3)).containerShape(.rect(cornerRadius: 20))
                Text("Fill").frame(width: 90, height: 50).background(Color.yellow).containerShape(.rect(cornerRadius: 20))
                Text("Bar").frame(width: 90, height: 50).background(.regularMaterial).containerShape(.capsule)
            }
        }
    }
}

// MARK: The usual distance between texts and other things

struct SpacingPage: View {
    private let fonts: [(String, Font)] = [
        ("largeTitle", .largeTitle), ("title", .title), ("title2", .title2), ("title3", .title3), ("headline", .headline), ("body", .body),
        ("callout", .callout), ("subheadline", .subheadline), ("footnote", .footnote), ("caption", .caption), ("caption2", .caption2), ("system 40", .system(size: 40)),
    ]
    private func box(_ name: String) -> some View { Color.red.frame(width: 16, height: 6).accessibilityElement().accessibilityLabel(name) }
    private func column(_ name: String, _ font: Font) -> some View {
        VStack {
            box("\(name) top")
            Text("Ag").border(.blue)
            box("\(name) middle")
            Image(systemName: "star").border(.green)
            Text("Hy").border(.blue)
            Text("Xx").border(.blue)
            box("\(name) bottom")
        }
        .font(font).frame(maxWidth: .infinity)
    }
    private func row(_ name: String, _ font: Font) -> some View {
        HStack {
            box("\(name) start")
            Text("Ag").border(.blue)
            Text("Hy").border(.blue)
            Image(systemName: "star").border(.green)
            Image(systemName: "star").border(.green)
            Text("Xx").border(.blue)
            box("\(name) end")
        }
        .font(font)
    }
    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 0) { ForEach(0..<6, id: \.self) { column(fonts[$0].0, fonts[$0].1) } }
            HStack(alignment: .top, spacing: 0) { ForEach(6..<12, id: \.self) { column(fonts[$0].0, fonts[$0].1) } }
            row("row title", .title)
            row("row body", .body)
            row("row caption2", .caption2)
        }
    }
}

/// Which distance a view keeps that has a text or symbol somewhere inside.
struct SpacingInsidePage: View {
    @State private var isOn = true
    @State private var name = "Name"
    private func box(_ name: String) -> some View { Color.red.frame(width: 16, height: 6).accessibilityElement().accessibilityLabel(name) }
    private func cell(_ name: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack {
            box("\(name) top")
            content().border(.blue)
            box("\(name) bottom")
        }
        .frame(maxWidth: .infinity)
    }
    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 0) {
                cell("padding") { Text("Ag").padding(4) }
                cell("padding bottom") { Text("Ag").padding(.bottom, 4) }
                cell("padding sides") { Text("Ag").padding(.horizontal, 4) }
                cell("frame") { Text("Ag").frame(height: 40) }
                cell("symbol") { Image(systemName: "star") }
                cell("resizable") { Image(systemName: "star").resizable().frame(width: 20, height: 20) }
            }
            HStack(alignment: .top, spacing: 0) {
                cell("in VStack") { VStack { Text("Ag") } }
                cell("in HStack") { HStack { Text("Ag") } }
                cell("in ZStack") { ZStack { Text("Ag") } }
                cell("two in HStack") { HStack(spacing: 2) { Text("Ag").font(.title); Text("Ag") } }
                cell("tall in HStack") { HStack(spacing: 2) { Text("Ag"); Color.green.frame(width: 6, height: 40) } }
                cell("low in HStack") { HStack(spacing: 2) { Text("Ag"); Color.green.frame(width: 6, height: 4) } }
            }
            HStack(alignment: .top, spacing: 0) {
                cell("button") { Button("Ag") {} }
                cell("bordered") { Button("Ag") {}.buttonStyle(.bordered) }
                cell("label") { Label("Ag", systemImage: "star") }
                cell("toggle") { Toggle("Ag", isOn: $isOn).labelsHidden() }
                cell("field") { TextField("Name", text: $name).frame(width: 50) }
                cell("divider") { Divider().frame(width: 40) }
            }
            HStack(alignment: .top, spacing: 0) {
                cell("large small") { VStack { Text("Ag").font(.title); Text("Ag").font(.caption) } }
                cell("small large") { VStack { Text("Ag").font(.caption); Text("Ag").font(.title) } }
                cell("symbol after") { VStack { Text("Ag"); Image(systemName: "star") } }
                cell("symbols") { VStack { Image(systemName: "star"); Image(systemName: "star") } }
                cell("padded pair") { VStack { Text("Ag").padding(4).border(.green); Text("Ag").padding(4).border(.green) } }
                cell("lines") { VStack { HStack { Text("Ag") }; HStack { Text("Ag") } } }
            }
            HStack(alignment: .top, spacing: 0) {
                cell("spacer") { HStack(spacing: 0) { Text("Ag"); Spacer(minLength: 0) } }
                cell("bold") { Text("Ag").bold() }
                cell("serif") { Text("Ag").font(.system(.body, design: .serif)) }
                cell("rounded") { Text("Ag").font(.system(.body, design: .rounded)) }
                cell("line spacing") { Text("A\ng").lineSpacing(10) }
                cell("overlay") { Color.yellow.frame(width: 30, height: 20).overlay { Text("Ag") } }
            }
        }
    }
}

/// Images as paint. The symbol has a frame of its own, so that the start of the tiles shows.
struct ImagePaintPage: View {
    private let half = CGRect(x: 0, y: 0, width: 0.5, height: 1)
    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                Rectangle().fill(ImagePaint(image: Image(systemName: "star"))).frame(width: 100, height: 70).border(.blue)
                Circle().fill(.image(Image(systemName: "star"))).frame(width: 70, height: 70).border(.blue)
                Rectangle().fill(.image(Image(systemName: "star"), scale: 0.5)).frame(width: 100, height: 70).border(.blue)
            }
            HStack(spacing: 14) {
                Rectangle().fill(.image(Image(systemName: "star"), sourceRect: half)).frame(width: 100, height: 70).border(.blue)
                Rectangle().fill(.image(Image(systemName: "star.fill"), sourceRect: half, scale: 2)).frame(width: 100, height: 70).border(.blue)
                Rectangle().fill(.image(Image(systemName: "star"))).font(.title).foregroundStyle(.red).frame(width: 100, height: 70).border(.blue)
            }
            Text("Wide").font(.system(size: 90, weight: .black)).foregroundStyle(.image(Image(systemName: "circle.fill"), scale: 0.4)).border(.blue)
            Rectangle().stroke(.image(Image(systemName: "square.fill"), scale: 0.5), lineWidth: 16).frame(width: 200, height: 70).border(.blue)
            RoundedRectangle(cornerRadius: 20).strokeBorder(.image(Image(systemName: "heart.fill"), scale: 0.5), lineWidth: 16).frame(width: 200, height: 70).border(.blue)
            Color.clear.frame(width: 200, height: 40).background(.image(Image(systemName: "leaf"))).border(.blue)
            Color.clear.frame(width: 200, height: 40).border(.image(Image(systemName: "circle.fill"), scale: 0.5), width: 10)
            Rectangle().fill(.image(Image(systemName: "star")).opacity(0.3)).frame(width: 200, height: 40).border(.blue)
        }
    }
}

struct MarkedText: TextAttribute {}
/// Shows the boxes of a text's lines, runs or letters, and moves marked letters up and down.
struct BoxRenderer: TextRenderer {
    enum Part { case lines, runs, letters }
    let part: Part
    var displayPadding: EdgeInsets { EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10) }
    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            if part == .lines { context.stroke(Path(line.typographicBounds.rect), with: .color(.red), lineWidth: 1) }
            for run in line {
                if part == .runs { context.stroke(Path(run.typographicBounds.rect), with: .color(.green), lineWidth: 1) }
                guard run[MarkedText.self] != nil else { context.draw(run); continue }
                for (index, slice) in run.enumerated() {
                    if part == .letters { context.stroke(Path(slice.typographicBounds.rect), with: .color(.blue), lineWidth: 1) }
                    var copy = context
                    copy.translateBy(x: 0, y: index.isMultiple(of: 2) ? -4 : 4)
                    copy.opacity = index.isMultiple(of: 3) ? 0.4 : 1
                    copy.draw(slice)
                }
            }
        }
    }
}
struct TextRendererPage: View {
    private var text: Text { Text("Plain words, then \(Text("marked").customAttribute(MarkedText()).foregroundStyle(.orange).bold()) ones, and enough of them for several lines.") }
    var body: some View {
        VStack(spacing: 24) {
            text.border(.gray)
            text.textRenderer(BoxRenderer(part: .lines)).border(.gray)
            text.textRenderer(BoxRenderer(part: .runs)).border(.gray)
            text.textRenderer(BoxRenderer(part: .letters)).border(.gray)
            text.lineLimit(1).textRenderer(BoxRenderer(part: .runs)).border(.gray)
            Text("Big \(Text("letters").customAttribute(MarkedText()))").font(.largeTitle).textRenderer(BoxRenderer(part: .letters)).border(.gray)
        }
        .frame(width: 260)
    }
}

/// Where ticks go, how they look, and what a step alone draws.
struct SlidersPage: View {
    @State private var a = 0.3
    @State private var b = 0.5
    @State private var c = 0.75
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Plain")
            Slider(value: $a)
            Text("Step of a quarter")
            Slider(value: $b, in: 0...1, step: 0.25)
            if #available(iOS 26, *) {
                Text("Three ticks")
                Slider(value: $a, in: 0...1) { Text("Level") } ticks: { SliderTick(0.0); SliderTick(0.5); SliderTick(1.0) }
                Text("Ticks with names")
                Slider(value: $c, in: 0...1, step: 0.25) { Text("Level") } tick: { value in SliderTick(value) { Text("\(Int(value * 100))") } }
                Text("Filled from the middle")
                Slider(value: $c, in: 0...1, neutralValue: 0.5) { Text("Level") } currentValueLabel: { Text("Now") }
                Text("Limited to 0.2 ... 0.6")
                Slider(value: $a, in: 0...1, enabledBounds: 0.2...0.6) { Text("Level") } currentValueLabel: { Text("Now") }
                Text("Without a thumb")
                Slider(value: $c).sliderThumbVisibility(.hidden)
            }
        }
        .padding()
    }
}
struct SectionMarginsPage: View {
    var body: some View {
        if #available(iOS 26, *) {
            List {
                Section("Usual") { Text("Row") }
                Section("No sides") { Text("Row") }.listSectionMargins(.horizontal, 0)
                Section("Wide sides") { Text("Row") }.listSectionMargins(.horizontal, 60)
                Section("Top 0") { Text("Row") }.listSectionMargins(.top, 0)
                Section { Text("Row") } header: { Text("Bottom 40") } footer: { Text("Footer") }.listSectionMargins(.bottom, 40)
                Section { Text("Row") } header: { Text("All 30") } footer: { Text("Footer") }.listSectionMargins(.all, 30)
                Section("Last") { Text("Row") }
            }
        }
    }
}
struct ConcentricPage: View {
    var body: some View {
        if #available(iOS 26, *) {
            VStack(spacing: 16) {
                ConcentricRectangle().fill(.orange).padding(12).frame(height: 120).background(.blue).containerShape(.rect(cornerRadius: 40)).clipShape(.rect(cornerRadius: 40))
                VStack { ConcentricRectangle().fill(.orange).frame(width: 120, height: 60); Spacer() }.frame(maxWidth: .infinity, alignment: .leading).padding(12).frame(height: 120).background(.blue).containerShape(.rect(cornerRadius: 40)).clipShape(.rect(cornerRadius: 40))
                VStack { ConcentricRectangle(corners: .concentric(minimum: 12)).fill(.orange).frame(width: 120, height: 60); Spacer() }.frame(maxWidth: .infinity, alignment: .leading).padding(12).frame(height: 120).background(.blue).containerShape(.rect(cornerRadius: 40)).clipShape(.rect(cornerRadius: 40))
                VStack { ConcentricRectangle(corners: .concentric, isUniform: true).fill(.orange).frame(width: 120, height: 60); Spacer() }.frame(maxWidth: .infinity, alignment: .leading).padding(12).frame(height: 120).background(.blue).containerShape(.rect(cornerRadius: 40)).clipShape(.rect(cornerRadius: 40))
                Spacer()
                ConcentricRectangle().fill(.green).frame(height: 160)
            }
            .padding(16)
            .ignoresSafeArea(edges: .bottom)
        }
    }
}

/// How high rows are whose controls stand below or beside texts.
struct ControlRowsPage: View {
    @State private var date = Date(timeIntervalSince1970: 1_700_000_000)
    @State private var count = 3
    @State private var isOn = true
    @State private var choice = 1
    @State private var value = 0.5
    var body: some View {
        Form {
            VStack(alignment: .leading, spacing: 0) {
                Text("Date below").font(.headline)
                DatePicker("Date", selection: $date, displayedComponents: .hourAndMinute).labelsHidden()
            }
            VStack(alignment: .leading, spacing: 0) { Text("Stepper below").font(.headline); Stepper("Count: \(count)", value: $count) }
            VStack(alignment: .leading, spacing: 0) { Text("Switch below").font(.headline); Toggle("Switch", isOn: $isOn) }
            VStack(alignment: .leading) { Toggle("First", isOn: $isOn); Toggle("Second", isOn: $isOn) }
            VStack(alignment: .leading, spacing: 0) {
                Text("Segments below").font(.headline)
                Picker("Segments", selection: $choice) { Text("One").tag(1); Text("Two").tag(2) }.pickerStyle(.segmented)
            }
            HStack { Text("Beside"); DatePicker("Date", selection: $date, displayedComponents: .date).labelsHidden(); Toggle("Switch", isOn: $isOn).labelsHidden() }
            VStack(alignment: .leading, spacing: 0) { Text("Slider below").font(.headline); Slider(value: $value) }
            Text("As wide as the container").lineLimit(1).containerRelativeFrame(.horizontal).background(.yellow)
            VStack(alignment: .leading, spacing: 0) { Text("Button below").font(.headline); Button("Bordered") {}.buttonStyle(.bordered) }
        }
    }
}
/// How wide segmented pickers are when they take only their own width.
struct SegmentsPage: View {
    @State private var choice = 0
    private func picker(_ titles: [String]) -> some View {
        Picker("Segments", selection: $choice) { ForEach(titles.indices, id: \.self) { Text(titles[$0]).tag($0) } }.pickerStyle(.segmented)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            picker(["One", "Two"]).fixedSize().border(.red)
            picker(["One", "Two", "Three"]).fixedSize(horizontal: true, vertical: false).border(.red)
            picker(["A", "A much longer one"]).fixedSize().border(.red)
            picker(["Only"]).fixedSize().border(.red)
            picker(["i", "i", "i", "i"]).fixedSize().border(.red)
            Picker("Symbols", selection: $choice) { Image(systemName: "circle").tag(0); Image(systemName: "square").tag(1); Text("Mixed").tag(2) }.pickerStyle(.segmented).fixedSize().border(.red)
            HStack { picker(["One", "Two"]); Text("Beside a text") }.border(.green)
            HStack { picker(["One", "Two"]); Spacer() }.border(.green)
            ViewThatFits(in: .horizontal) { picker(["First", "Second", "Third"]).fixedSize(); Text("Too narrow") }.frame(width: 200).border(.blue)
            ViewThatFits(in: .horizontal) { picker(["First one", "Second one", "Third one"]).fixedSize(); Text("Too narrow") }.frame(width: 240).border(.blue)
            picker(["A long first title", "Two", "3"]).frame(width: 200).border(.blue)
            Spacer()
        }
        .padding()
    }
}
/// Where the title goes when the back button is long.
struct BarTitlePage: View {
    let back: String, title: String
    var hasButtons = false
    @State private var path = [1]
    var body: some View {
        NavigationStack(path: $path) {
            Text("First").navigationTitle(back).navigationDestination(for: Int.self) { _ in
                Text("Second").navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                    .toolbar { if hasButtons { Button("Star", systemImage: "star") {}; Button("Edit") {} } }
            }
        }
    }
}
/// What is lifted when a menu belongs to a part of a list row.
struct HeldRowPage: View {
    var body: some View {
        List {
            Text("First row")
            HStack { Image(systemName: "star"); Text("Held") }.contextMenu { Button("Rename") {}; Button("Copy") {} }.accessibilityIdentifier("held")
            Text("Last row")
        }
    }
}
/// Whether bars stay clear of the status bar when the app ignores the safe area around them.
struct IgnoringPage: View {
    var body: some View {
        NavigationStack { List(1..<30) { Text("Row \($0)") }.navigationTitle("Title") }.ignoresSafeArea()
    }
}
struct LevelsPage: View {
    private var row: some View {
        HStack(spacing: 0) {
            Rectangle().fill(.primary); Rectangle().fill(.secondary); Rectangle().fill(.tertiary); Rectangle().fill(.quaternary); Rectangle().fill(.quinary)
        }
        .frame(height: 60)
    }
    var body: some View { VStack(spacing: 20) { row; row.foregroundStyle(.red); row.foregroundStyle(.blue.opacity(0.5)) } }
}
/// A page higher than the screen, which nothing scrolls.
struct TallPage: View {
    var body: some View {
        NavigationStack {
            VStack { ForEach(0..<3, id: \.self) { Text("\($0)").frame(maxWidth: .infinity).frame(height: 284).background(.blue) } }
                .navigationTitle("Tall").navigationBarTitleDisplayMode(.inline)
        }
    }
}
/// Lines under and through text, in each pattern and in a color.
/// Badges of rows in all prominences, and how high texts are that end in a line break.
struct BadgesPage: View {
    private let sizes: [CGFloat] = [11, 14, 17, 22, 34]
    var body: some View {
        NavigationStack {
            List {
                Section("Badges") {
                    Text("Decreased").badge(3).badgeProminence(.decreased)
                    Text("Standard").badge(3)
                    Text("Increased").badge(3).badgeProminence(.increased)
                    Text("Many").badge(1234).badgeProminence(.increased)
                    Text("Words").badge("New").badgeProminence(.increased)
                    NavigationLink("Link") { Text("There") }.badge(8).badgeProminence(.increased)
                }
                Section("Line breaks") {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(sizes, id: \.self) { size in
                            Text("a\n").font(.system(size: size)).border(.red).accessibilityIdentifier("break \(Int(size))")
                        }
                        ForEach(sizes, id: \.self) { size in
                            Text("a").font(.system(size: size)).border(.blue).accessibilityIdentifier("one \(Int(size))")
                        }
                    }
                }
            }
        }
    }
}
struct UnderlinesPage: View {
    private let patterns: [(String, Text.LineStyle.Pattern)] = [("Solid", .solid), ("Dot", .dot), ("Dash", .dash), ("DashDot", .dashDot), ("DashDotDot", .dashDotDot)]
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(patterns, id: \.0) { name, pattern in
                HStack(spacing: 20) {
                    Text("\(name) gypsum").underline(pattern: pattern)
                    Text("\(name) red").strikethrough(pattern: pattern, color: .red)
                }
            }
            Text("Large gypsum").font(.largeTitle).underline(color: .orange)
            Text("Both of them").underline(color: .green).strikethrough(color: .blue)
        }
    }
}
/// Lists when an app learns that it comes to the front.
struct PhasesPage: View {
    @MainActor final class Log { var lines: [String] = [] }
    @Environment(\.scenePhase) private var phase
    @State private var log = Log()
    @State private var shown: [String] = []
    private func note(_ text: String) { log.lines.append("\(log.lines.count + 1). \(text)") }
    private func body(_ phase: ScenePhase) -> some View {
        if log.lines.isEmpty { note("first body, \(phase)") }
        return VStack(alignment: .leading, spacing: 8) { ForEach(shown, id: \.self) { Text($0) } }
    }
    var body: some View {
        body(phase)
            .onAppear { note("appears, \(phase)") }
            .task { note("task, \(phase)"); try? await Task.sleep(for: .milliseconds(300)); shown = log.lines }
            .onChange(of: phase, initial: true) { old, new in note("phase \(old) to \(new)") }
    }
}
/// How wide spaces are at the start and end of texts, and in texts of nothing else.
struct SpacesPage: View {
    private let texts: [(String, String)] = [("none", ""), ("one", " "), ("two", "  "), ("after", "a "), ("before", " a"), ("both", " a "), ("many after", "a    "), ("line", "\n"), ("space, line", " \n"), ("line after", "a\n"), ("no-break", "\u{a0}"), ("tab", "\t")]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(texts, id: \.0) { name, text in
                HStack(spacing: 12) {
                    Text(name).font(.caption).frame(width: 80, alignment: .leading)
                    HStack(spacing: 0) { Color.red.frame(width: 4, height: 10).accessibilityElement().accessibilityLabel("\(name) start"); Text(text).border(.blue); Color.red.frame(width: 4, height: 10).accessibilityElement().accessibilityLabel("\(name) end") }
                }
            }
            // As apps do that move each letter by itself.
            HStack(spacing: 0) { ForEach(Array("Is it so".enumerated()), id: \.offset) { Text(String($0.element)) } }
        }
    }
}
/// Where a sheet's bar puts a destructive button, and how far symbols are from each other.
struct BarPlacesPage: View {
    var body: some View {
        NavigationStack {
            Text("Inside").navigationTitle("Places").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .destructiveAction) { Button("Discard", role: .destructive) {} }
                    ToolbarItem(placement: .topBarTrailing) { Button("Star", systemImage: "star") {} }
                    ToolbarItem(placement: .topBarTrailing) { Button("Heart", systemImage: "heart") {} }
                    ToolbarItem(placement: .topBarLeading) { Button("Add", systemImage: "plus") {} }
                    ToolbarItem(placement: .topBarLeading) { Button("Left") {} }
                }
        }
    }
}

/// Loading views. What is measured are sizes, distances and the color of the labels. The spokes turn, so they differ.
struct SpinnersPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 20) {
                ProgressView().border(.red)
                ProgressView().controlSize(.mini).border(.red)
                ProgressView().controlSize(.small).border(.red)
                ProgressView().controlSize(.large).border(.red)
                ProgressView().controlSize(.extraLarge).border(.red)
                ProgressView().tint(.green).border(.red)
            }
            ProgressView("Loading").border(.red)
            ProgressView("Loading").controlSize(.large).border(.red)
            ProgressView("Loading").tint(.green).font(.title).border(.red)
            ProgressView(value: 0.3).progressViewStyle(.circular).border(.red)
            ProgressView("Of three", value: 1, total: 3).progressViewStyle(.circular).border(.red)
            ProgressView("Copying", value: 0.4).border(.red)
            ProgressView(value: 0.4) { Text("Copying") } currentValueLabel: { Text("40 of 100") }.tint(.green).border(.red)
            Button {} label: { HStack { ProgressView(); Text("Wait") } }.buttonStyle(.borderedProminent).border(.red)
        }
        .padding()
    }
}

/// Text fields between texts, to measure their heights and the distances around them.
struct FieldRowsPage: View {
    @State private var name = "Some name"
    @State private var note = "A short note"
    @State private var empty = ""
    private func rows(_ spacing: CGFloat?) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            TextField("Name", text: $name).font(.subheadline)
            Text("Between two fields").font(.subheadline)
            TextField("Note", text: $note).font(.footnote)
        }
        .lineLimit(1).border(.red)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) { rows(6); rows(0); rows(nil) }
            HStack(alignment: .top, spacing: 12) {
                TextField("Title", text: $name).font(.title).border(.blue)
                TextField("Body", text: $name).border(.blue)
                TextField("Caption", text: $name).font(.caption2).border(.blue)
                TextField("Empty", text: $empty).font(.footnote).border(.blue)
            }
            HStack(alignment: .top, spacing: 12) {
                TextField("Semibold", text: $name).font(.subheadline.weight(.semibold)).border(.blue)
                TextField("Two lines", text: $note, axis: .vertical).font(.footnote).border(.blue)
                TextField("Rounded", text: $name).font(.footnote).textFieldStyle(.roundedBorder).border(.blue)
                SecureField("Secret", text: $note).font(.subheadline).border(.blue)
            }
            HStack(spacing: 12) {
                Color.orange.frame(width: 90, height: 90)
                rows(6)
            }
            .padding(12).background(Color(white: 0.9))
            Text("Below").border(.blue)
        }
        .padding()
    }
}

// MARK: What size a stack offers its children when nothing says how tall it should be

struct OffersPage: View {
    var kind = "scroll"
    /// Takes all it is offered, and says how much that was.
    struct Offer: View {
        let name: String
        var body: some View {
            GeometryReader { place in
                Color.yellow.overlay(alignment: .topLeading) { Text("\(name) \(Int(place.size.width.rounded()))x\(Int(place.size.height.rounded()))").font(.system(size: 9)).fixedSize() }
            }
        }
    }
    private func box(_ width: CGFloat, _ height: CGFloat) -> some View { Color.blue.opacity(0.3).frame(width: width, height: height) }
    @ViewBuilder private var rows: some View {
        ZStack { Offer(name: "A"); box(60, 40) }
        ZStack { Offer(name: "B"); box(60, 70) }
        HStack { Offer(name: "C").frame(width: 90); box(60, 40) }
        HStack { Offer(name: "D").frame(width: 90); box(60, 40) }.fixedSize(horizontal: false, vertical: true)
        ZStack { Offer(name: "E"); box(60, 40) }.fixedSize(horizontal: false, vertical: true)
        ZStack(alignment: .leading) { HStack { Offer(name: "F").frame(width: 90); box(40, 20) }; box(200, 50) }
        HStack { ZStack { Offer(name: "G"); box(60, 20) }; box(60, 45) }
        ZStack { Offer(name: "H"); box(60, 40) }.padding(4).border(.red)
        ZStack { Offer(name: "I"); box(60, 40) }.background(.green.opacity(0.2)).cornerRadius(8)
    }
    @ViewBuilder private var more: some View {
        VStack(spacing: 2) { ZStack { Offer(name: "J"); box(60, 20) }; ZStack { Offer(name: "K"); box(60, 50) } }
        ScrollView(.horizontal) {
            HStack { VStack { Offer(name: "L").frame(height: 20); box(120, 10) }; ZStack { Offer(name: "M"); box(90, 30) } }
        }
    }
    var body: some View {
        switch kind {
        case "lazy": ScrollView { LazyVStack(spacing: 6) { rows; more } }
        case "list": List { rows; more }.listStyle(.plain)
        default: ScrollView { VStack(spacing: 6) { rows; more } }
        }
    }
}

/// Turns about each axis, past the edge of the frame, and an image that doesn't exist.
struct TiltedPage: View {
    private var box: some View {
        ZStack {
            Circle().stroke(.orange, lineWidth: 4).frame(width: 60, height: 60)
            Text("AB")
            Circle().fill(.blue).frame(width: 12, height: 12).offset(x: 40)
        }
    }
    var body: some View {
        VStack(spacing: 14) {
            box
            ForEach([20, 60, 120, 180, 300], id: \.self) { degrees in
                HStack(spacing: 50) {
                    box.rotation3DEffect(.degrees(degrees), axis: (x: 1, y: 0, z: 0))
                    box.rotation3DEffect(.degrees(degrees), axis: (x: 0, y: 1, z: 0))
                    box.rotation3DEffect(.degrees(degrees), axis: (x: 1, y: 1, z: 0), perspective: 0.5)
                }
            }
            HStack(spacing: 0) { Text("no"); Image("nothing-here").border(.red); Text("image") }
            Image("nothing-here").resizable().frame(width: 60, height: 30).border(.red)
        }
    }
}

/// Smaller texts under the large and the small title, as text and as views of the app's own. New in iOS 26.
struct SubtitlePage: View {
    let mode: NavigationBarItem.TitleDisplayMode, isOwn: Bool
    var body: some View {
        NavigationStack {
            List(1..<40, id: \.self) { Text("Row \($0)") }
                .navigationTitle("Harbor")
                .navigationBarTitleDisplayMode(mode)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") {} } }
                .modifier(Subtitles(isOwn: isOwn))
        }
    }
    private struct Subtitles: ViewModifier {
        let isOwn: Bool
        func body(content: Content) -> some View {
            if #available(iOS 26.0, *) {
                if isOwn {
                    content.navigationSubtitle("Not shown").toolbar {
                        ToolbarItem(placement: .subtitle) { Text("Own small").border(.red) }
                        ToolbarItem(placement: .largeSubtitle) { HStack { Image(systemName: "circle.fill"); Text("Own large") }.border(.red) }
                    }
                } else { content.navigationSubtitle("12 boats, 3 at sea") }
            } else { content }
        }
    }
}

// MARK: - How containers share out their room

/// A named box, whose frame can be read in the accessibility tree.
private struct Box: View {
    let name: String, color: Color
    init(_ name: String, _ color: Color) { (self.name, self.color) = (name, color) }
    var body: some View { color.opacity(0.6).accessibilityElement().accessibilityLabel(name) }
}
extension View {
    /// A container with a gray background, whose own frame can be read too.
    fileprivate func measured(_ name: String) -> some View { background { Box(name, .gray.opacity(0.4)) } }
}

private struct LayoutStacksPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Box("a limits", .red).frame(minWidth: 50, maxWidth: 80)
                Box("a free", .green)
                Box("a at least", .blue).frame(minWidth: 140)
            }.frame(width: 300, height: 20).measured("a")
            HStack(spacing: 4) {
                Box("b first", .red).frame(minWidth: 20, maxWidth: 200).layoutPriority(1)
                Box("b second", .green).frame(minWidth: 40)
                Box("b third", .blue).frame(minWidth: 10, idealWidth: 60, maxWidth: 60)
            }.frame(width: 300, height: 20).measured("b")
            HStack {
                Text("Short").border(.red)
                Text("Something much longer than the others").border(.green)
                Text("Medium length").border(.blue)
            }.lineLimit(1).frame(width: 300).measured("c")
            HStack {
                Text("Kept whole").layoutPriority(1).border(.red)
                Text("Gives way because it is less important").border(.green)
            }.lineLimit(1).frame(width: 200).measured("d")
            HStack(spacing: 0) {
                Box("e left", .red).frame(width: 100, height: 20)
                Spacer(minLength: 30)
                Box("e right", .blue).frame(width: 100, height: 20)
            }.frame(width: 200).measured("e")
            HStack(spacing: -10) {
                ForEach(0..<4) { Box("f \($0)", $0 % 2 == 0 ? .red : .blue).frame(width: 40, height: 20) }
            }.measured("f")
            HStack {
                Box("g wide", .red).aspectRatio(3, contentMode: .fit)
                Box("g square", .green).aspectRatio(1, contentMode: .fit)
                Box("g free", .blue)
            }.frame(width: 300, height: 40).measured("g")
            HStack {
                Box("h fill", .red).aspectRatio(2, contentMode: .fill)
                Box("h free", .blue)
            }.frame(width: 300, height: 30).measured("h")
            HStack { Divider(); Text("Beside a line"); Divider() }.fixedSize().measured("i")
            VStack(spacing: 4) {
                Box("j top", .red).frame(maxHeight: 15)
                Box("j middle", .green).frame(minHeight: 30)
                Spacer(minLength: 5)
                Box("j bottom", .blue)
            }.frame(width: 120, height: 90).measured("j")
            HStack { EmptyView(); Box("k only", .red).frame(width: 30, height: 10); if false { Text("no") } }.measured("k")
            HStack(alignment: .firstTextBaseline) {
                Text("Large").font(.largeTitle).border(.red)
                Text("two\nlines").border(.green)
                Box("l box", .blue).frame(width: 20, height: 20)
            }.measured("l")
        }.padding()
    }
}

extension HorizontalAlignment {
    private enum Mark: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d[HorizontalAlignment.center] } }
    fileprivate static let mark = HorizontalAlignment(Mark.self)
}
private struct LayoutGuidesPage: View {
    private func dot(_ name: String) -> some View { Box(name, .red).frame(width: 10, height: 10) }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: .topLeading) {
                Box("a big", .green).frame(width: 100, height: 40)
                Box("a moved", .blue).frame(width: 40, height: 20).alignmentGuide(.leading) { _ in -30 }.alignmentGuide(.top) { _ in 5 }
            }.measured("a").overlay(alignment: .topLeading) { dot("a dot") }
            ZStack(alignment: .bottomTrailing) {
                Box("b big", .green).frame(width: 100, height: 40)
                Box("b moved", .blue).frame(width: 40, height: 20).alignmentGuide(.trailing) { $0.width + 15 }.alignmentGuide(.bottom) { $0[.top] }
            }.measured("b").overlay(alignment: .bottomTrailing) { dot("b dot") }
            HStack(alignment: .center) {
                Box("c one", .green).frame(width: 40, height: 40)
                Box("c two", .blue).frame(width: 40, height: 20).alignmentGuide(VerticalAlignment.center) { _ in 0 }
            }.measured("c").overlay(alignment: .center) { dot("c dot") }
            HStack(alignment: .top) {
                Box("d one", .green).frame(width: 40, height: 30)
                Box("d two", .blue).frame(width: 40, height: 20).alignmentGuide(.top) { _ in 12 }
            }.measured("d").overlay(alignment: .top) { dot("d dot") }
            HStack(alignment: .bottom) {
                Box("e one", .green).frame(width: 40, height: 30)
                Box("e two", .blue).frame(width: 40, height: 20).alignmentGuide(.bottom) { _ in 8 }
            }.measured("e").overlay(alignment: .bottom) { dot("e dot") }
            VStack(alignment: .trailing, spacing: 2) {
                Box("f one", .green).frame(width: 90, height: 14)
                Box("f two", .blue).frame(width: 40, height: 14).alignmentGuide(.trailing) { _ in 60 }
            }.measured("f").overlay(alignment: .trailing) { dot("f dot") }
            VStack(alignment: .mark, spacing: 2) {
                Box("g one", .green).frame(width: 90, height: 14).alignmentGuide(.mark) { _ in 10 }
                Box("g two", .blue).frame(width: 40, height: 14).alignmentGuide(.mark) { _ in 40 }
                Box("g three", .orange).frame(width: 60, height: 14)
            }.measured("g").overlay(alignment: Alignment(horizontal: .mark, vertical: .center)) { dot("g dot") }
            // Two children that disagree about a guide the container doesn't align by.
            VStack(alignment: .leading, spacing: 2) {
                Box("h one", .green).frame(width: 90, height: 14).alignmentGuide(.mark) { _ in 10 }
                Box("h two", .blue).frame(width: 40, height: 14).alignmentGuide(.mark) { _ in 40 }
            }.measured("h").overlay(alignment: Alignment(horizontal: .mark, vertical: .center)) { dot("h dot") }
            Text("Padded").padding(20).measured("i").overlay(alignment: .topLeading) { Text("on the baseline").font(.caption).alignmentGuide(.top) { $0[.firstTextBaseline] }.border(.red) }
            HStack(alignment: .lastTextBaseline) {
                Text("one\ntwo").border(.red).background(alignment: .bottom) { dot("j dot") }
                Text("Large").font(.title).border(.green)
            }.measured("j")
        }.padding(.horizontal)
    }
}

private struct LayoutGridsPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Grid {
                GridRow { Box("a1", .red).frame(width: 40, height: 20); Box("a2", .green).frame(width: 80, height: 10); Box("a3", .blue).frame(width: 20, height: 30) }
                GridRow { Box("b1", .red).frame(width: 60, height: 20); Box("b2", .green).frame(width: 30, height: 20).gridCellColumns(2) }
                GridRow(alignment: .bottom) { Box("c1", .red).frame(width: 20, height: 10).gridColumnAlignment(.trailing); Box("c2", .green).frame(width: 20, height: 30); Box("c3", .blue).frame(width: 20, height: 10).gridCellAnchor(.topTrailing) }
            }.measured("first")
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 3) {
                GridRow { Text("Name"); Text("A longer value here") }
                Divider()
                GridRow { Text("Total"); Text("12").gridColumnAlignment(.trailing) }
                Divider().gridCellUnsizedAxes(.horizontal)
                GridRow { Color.clear.gridCellUnsizedAxes([.horizontal, .vertical]); Text("under") }
            }.measured("second")
            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                GridRow { Box("free 1", .red); Box("free 2", .green); Box("free 3", .blue).frame(width: 50) }
                GridRow { Box("free 4", .orange).gridCellColumns(3) }
                GridRow { Box("free 5", .purple).frame(maxWidth: 40); Box("free 6", .yellow).gridCellColumns(2) }
            }.frame(width: 300, height: 120).measured("third")
            Grid {
                GridRow { Text("One"); Text("Two"); Text("Three") }
                GridRow { Text("Spans two, and is wide").gridCellColumns(2).border(.red); Text("x") }
                GridRow { Text("y"); Text("z") }
            }.measured("fourth")
            Grid(alignment: .topLeading) {
                GridRow { Text("Wraps because there is a lot of it to read").border(.red); Text("Short").border(.green) }
                GridRow { Text("x").border(.red); Text("Also wraps, being long as well").border(.green) }
            }.frame(width: 220).measured("fifth")
        }.padding(.horizontal)
    }
}

private struct LayoutFitsPage: View {
    private func choice(_ name: String, _ width: CGFloat) -> some View {
        ViewThatFits {
            HStack { Text("A long title for wide places"); Text("and more") }.measured(name + " long")
            Text("A shorter title").measured(name + " short")
            Text("Tiny").measured(name + " tiny")
        }.frame(width: width).border(.red)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            choice("a", 340); choice("b", 150); choice("c", 60); choice("d", 20)
            ViewThatFits(in: .vertical) {
                Text("This one has several lines when the room is narrow").measured("e lines")
                Text("One line").measured("e one")
            }.frame(width: 120, height: 45).border(.red)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    Box("f half", .red).containerRelativeFrame(.horizontal, count: 2, spacing: 10).frame(height: 20)
                    Box("f two of three", .green).containerRelativeFrame(.horizontal, count: 3, span: 2, spacing: 10).frame(height: 20)
                    Box("f own", .blue).containerRelativeFrame(.horizontal) { length, _ in length * 0.25 }.frame(height: 20)
                }
            }.contentMargins(.horizontal, 16, for: .scrollContent).frame(width: 300).measured("f")
            HStack { Text("Next to"); GeometryReader { Box("g reader \(Int($0.size.width))", .red).frame(width: 30, height: 10) }.measured("g reader") }.frame(width: 200, height: 24)
            HStack {
                Box("h ideal", .red).frame(minWidth: 20, idealWidth: 70, maxWidth: 200, idealHeight: 16).fixedSize()
                Box("h default", .green).fixedSize()
                Text("Never wraps although it is long").fixedSize(horizontal: true, vertical: false).frame(width: 60).border(.blue)
            }.measured("h")
            Box("i negative", .red).frame(width: 60, height: 20).padding(-6).measured("i")
            Box("j moved", .red).frame(width: 30, height: 10).position(x: 50, y: 5).frame(width: 100, height: 20).measured("j")
            HStack {
                Box("k fit", .red).aspectRatio(CGSize(width: 4, height: 3), contentMode: .fit).frame(width: 80, height: 30).border(.black)
                Box("k fill", .green).aspectRatio(CGSize(width: 4, height: 3), contentMode: .fill).frame(width: 80, height: 30).border(.black)
                Box("k any", .blue).aspectRatio(contentMode: .fit).frame(width: 80, height: 30).border(.black)
            }.padding(.vertical, 20).measured("k")
            HStack { Box("l low", .red).frame(width: 30, height: 60).frame(height: 20, alignment: .bottom); Box("l wide", .blue).frame(width: 60).frame(width: 30, height: 20, alignment: .trailing) }.measured("l").padding(.top, 40)
            Text("Three words here").frame(minWidth: 0, maxWidth: 70).measured("m")
            Text("No more room").frame(maxWidth: .infinity, alignment: .trailing).measured("n")
        }.padding(.horizontal)
    }
}

private struct LayoutSafePage: View {
    var body: some View {
        ZStack {
            Box("whole", .yellow).ignoresSafeArea()
            Box("top only", .orange).frame(width: 60).ignoresSafeArea(edges: .top).frame(maxWidth: .infinity, alignment: .leading)
            Box("bottom only", .orange).frame(width: 60).ignoresSafeArea(edges: .bottom).frame(maxWidth: .infinity, alignment: .trailing)
            VStack(spacing: 6) {
                Box("inside", .green)
                    .safeAreaInset(edge: .top, spacing: 4) { Box("inset top", .red).frame(height: 30) }
                    .safeAreaInset(edge: .bottom) { Box("inset bottom", .blue).frame(height: 24) }
                    .safeAreaInset(edge: .leading, spacing: 0) { Box("inset leading", .purple).frame(width: 20) }
                    .frame(width: 220, height: 150)
                Box("reaches out", .green).ignoresSafeArea()
                    .safeAreaInset(edge: .top) { Box("over it", .red).frame(height: 30) }
                    .frame(width: 220, height: 100)
                Box("padded", .green).safeAreaPadding(12).frame(width: 220, height: 60)
                ZStack { Box("padded, out", .gray).ignoresSafeArea(); Box("padded, in", .green) }.safeAreaPadding(.horizontal, 30).frame(width: 220, height: 60)
                ScrollView { Box("in a scroll view", .green).frame(height: 300) }.safeAreaPadding(.vertical, 20).frame(width: 220, height: 80)
                ScrollView { Box("with an inset", .green).frame(height: 300) }.safeAreaInset(edge: .bottom) { Box("its inset", .red).frame(height: 20) }.frame(width: 220, height: 80)
                GeometryReader { space in
                    Box("insets \(Int(space.safeAreaInsets.top.rounded())) \(Int(space.safeAreaInsets.bottom.rounded()))", .blue)
                }.frame(width: 220, height: 20)
            }
        }
        .safeAreaInset(edge: .bottom) { GeometryReader { Box("bar \(Int($0.safeAreaInsets.bottom.rounded()))", .red) }.frame(height: 40) }
    }
}

private struct LayoutScrollsPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal) { HStack { ForEach(0..<8) { Box("a \($0)", .red).frame(width: 60, height: 24) } } }.measured("a")
            ScrollView(.horizontal) { LazyHStack { ForEach(0..<8) { Box("b \($0)", .green).frame(width: 60, height: 24) } } }.frame(height: 40).measured("b")
            ScrollView(.horizontal) { HStack { Box("c short", .blue).frame(width: 60, height: 24) } }.measured("c")
            ScrollView { Box("d short", .blue).frame(width: 60, height: 14) }.frame(height: 40).measured("d")
            ScrollView(.horizontal) { HStack(spacing: 0) { ForEach(0..<6) { Box("e \($0)", $0 % 2 == 0 ? .red : .blue).frame(width: 100, height: 20) } } }.defaultScrollAnchor(.trailing).measured("e")
            ScrollView(.horizontal) { HStack(spacing: 0) { ForEach(0..<6) { Box("f \($0)", $0 % 2 == 0 ? .red : .blue).frame(width: 100, height: 20) } } }.defaultScrollAnchor(.center).measured("f")
            ScrollView { VStack { ForEach(0..<9) { Box("g \($0)", $0 % 2 == 0 ? .green : .orange).frame(width: 100, height: 20) } } }.contentMargins(.top, 16, for: .scrollContent).frame(width: 160, height: 70).measured("g")
            ScrollView { VStack(alignment: .leading) { Text("Texts in a scroll view wrap at its width").border(.red); Box("h free", .blue).frame(height: 10) } }.frame(width: 150, height: 60).measured("h")
            ScrollView([.horizontal, .vertical]) { Text("Along both axes a text has all the room that it wants").border(.red) }.frame(width: 150, height: 40).measured("i")
            ScrollView([.horizontal, .vertical]) { Box("j small", .blue).frame(width: 40, height: 10) }.frame(width: 150, height: 40).measured("j")
            HStack {
                LazyVStack(alignment: .leading) { Text("k lazy").border(.red); Text("k").border(.red) }.measured("k")
                VStack(alignment: .leading) { Text("l not lazy").border(.red); Text("l").border(.red) }.measured("l")
            }
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(maximum: 60)), GridItem(.adaptive(minimum: 50), spacing: 4)], spacing: 4) {
                ForEach(0..<7) { Box("m \($0)", .purple).frame(width: $0 == 0 ? 20 : nil, height: 14) }
            }.measured("m")
            LazyHGrid(rows: [GridItem(.fixed(14)), GridItem(.flexible(minimum: 10, maximum: 20))], spacing: 6) { ForEach(0..<5) { Box("n \($0)", .orange).frame(width: 30) } }.frame(height: 60).measured("n")
        }.padding(.horizontal)
    }
}

private struct LayoutTextsPage: View {
    private let long = "The quick brown fox jumps over the lazy dog"
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(long).lineLimit(1).truncationMode(.head).frame(width: 200).measured("a")
            Text(long).lineLimit(1).truncationMode(.middle).frame(width: 200).measured("b")
            Text(long).lineLimit(1).minimumScaleFactor(0.5).frame(width: 260).measured("c")
            Text(long).lineLimit(1).minimumScaleFactor(0.9).frame(width: 260).measured("d")
            Text("Short").lineLimit(3, reservesSpace: true).measured("e")
            Text(long).lineLimit(2...3).frame(width: 120).measured("f")
            Text("Short").lineLimit(2...3).measured("g")
            Text(long).multilineTextAlignment(.trailing).lineSpacing(6).frame(width: 200).measured("h")
            HStack(alignment: .firstTextBaseline) { Text("Kerned").kerning(3).border(.red); Text("Tracked").tracking(3).border(.red); Text("Raised").baselineOffset(6).border(.red); Text("Low").baselineOffset(-6).border(.red) }.measured("i")
            (Text("One ").font(.caption) + Text("text ").font(.title).bold() + Text("of three").italic()).measured("j")
            Text("With \(Image(systemName: "star.fill")) a star").measured("k")
            HStack { Text("AV").allowsTightening(true).border(.red); Text("Upper").textCase(.uppercase).border(.red); Text("small Caps").font(.body.smallCaps()).border(.red); Text("1:11").monospacedDigit().border(.red) }.measured("l")
            HStack { Text("Rounded").fontDesign(.rounded).border(.red); Text("Serif").fontDesign(.serif).border(.red); Text("Mono").fontDesign(.monospaced).border(.red) }.measured("m")
            HStack { Text("Tight").font(.body.leading(.tight)).border(.red); Text("Loose\nleading").font(.body.leading(.loose)).border(.red); Text("Tight\nleading").font(.body.leading(.tight)).border(.red) }.measured("n")
            Text("**Bold**, *slanted*, `code` and [a link](https://example.com)").measured("o")
            Text("Trailing space   ").measured("p")
            Text(verbatim: "").measured("q")
            Text(" ").measured("r")
        }.padding(.horizontal)
    }
}

private struct LayoutFormsPage: View {
    @State private var name = ""
    @State private var isOn = true
    @State private var amount = 3
    @State private var level = 0.4
    @State private var choice = 1
    var body: some View {
        Form {
            Section {
                LabeledContent("Labeled", value: "Value")
                LabeledContent("A label that is so long that it has to wrap", value: "And a long value too")
                LabeledContent { Text("Own value") } label: { Text("Title"); Text("Subtitle") }
                TextField("Placeholder", text: $name)
                Toggle(isOn: $isOn) { Text("Toggle"); Text("With a second line") }
                Stepper("Amount \(amount)", value: $amount)
            } header: { Text("Header") } footer: { Text("A footer that is long enough to need a second line on a phone's screen.") }
            Section("Second") {
                Picker("Picker", selection: $choice) { Text("One").tag(1); Text("Two").tag(2) }
                Slider(value: $level) { Text("Level") } minimumValueLabel: { Text("0") } maximumValueLabel: { Text("1") }
                Button("Button") {}
                Label("Label", systemImage: "star")
                HStack { Text("Left"); Spacer(); Text("Right").foregroundStyle(.secondary) }
                ProgressView(value: 0.3)
            }
        }
    }
}

// MARK: - From apps that others made

/// A page with a way back, a title and two buttons, one of which gets longer.
private struct BarEditPage: View {
    @State private var path = [1]
    @State private var rows = ["One", "Two", "Three"]
    var body: some View {
        NavigationStack(path: $path) {
            Text("Root").navigationTitle("Notebooks")
                .navigationDestination(for: Int.self) { _ in
                    List { ForEach(rows, id: \.self) { Text($0) }.onDelete { rows.remove(atOffsets: $0) } }
                        .navigationTitle("Observations of the day").navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) { EditButton() }
                            ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") {} }
                        }
                }
        }
    }
}
/// Switches in bars.
private struct BarTogglesPage: View {
    @State private var isOn = true
    @State private var isOff = false
    var body: some View {
        NavigationStack {
            Text("Switches in bars")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Toggle("Words", isOn: $isOn) }
                    ToolbarItem(placement: .topBarTrailing) { Toggle(isOn: $isOn) { Label("Star", systemImage: "star") } }
                    ToolbarItem(placement: .topBarTrailing) { Toggle(isOn: $isOff) { Label("Bell", systemImage: "bell") } }
                    ToolbarItemGroup(placement: .bottomBar) {
                        Toggle(isOn: $isOn) { Label("Bold", systemImage: "bold") }
                        Spacer()
                        Toggle(isOn: $isOff) { Label("Italic", systemImage: "italic") }
                        Spacer()
                        Toggle("Words below", isOn: $isOn)
                    }
                }
        }
    }
}
/// Does a row that is chosen into a set open the next column on a phone?
private struct SplitSetPage: View {
    @State private var many: Set<Int> = []
    var body: some View {
        NavigationSplitView {
            List(0..<5, id: \.self, selection: $many) { Text("Row \($0)") }
        } detail: {
            Text("Chosen \(many.sorted().map(String.init).joined(separator: ","))")
        }
    }
}
/// A column that is asked for while a choice opens another one.
private struct SplitColumnPage: View {
    @State private var column = NavigationSplitViewColumn.sidebar
    @State private var one: Int?
    var body: some View {
        NavigationSplitView(preferredCompactColumn: $column) {
            List(0..<3, id: \.self, selection: $one) { Text("Row \($0)") }
                .onChange(of: one) { _, new in if new == 2 { column = .detail } }
        } content: {
            Text("Content \(one ?? -1)")
        } detail: {
            Text("Detail \(one ?? -1)")
        }
    }
}
private struct GroupBoxesPage: View {
    var body: some View {
        VStack(spacing: 20) {
            GroupBox("Plain") { Text("Default") }
            GroupBox("Styled") { Text("Red box") }.backgroundStyle(.red)
            GroupBox { Text("Without a title") }
            GroupBox("Outer") { GroupBox("Inner") { Text("In two boxes") } }
            VStack { GroupBox("Grouped") { Text("On a gray page") } }
                .padding().background(Color(white: 0.95))
            List(0..<0, id: \.self) { Text("Row \($0)") }.frame(height: 60).border(.red)
        }
        .padding()
    }
}
/// Started with a very large text size.
private struct BigTextPage: View {
    @State private var isOn = true
    var body: some View {
        NavigationStack {
            Form {
                LabeledContent("Scare level", value: "High")
                LabeledContent("Scare level", value: "A value that is rather long")
                LabeledContent { Text("Own value") } label: { Text("Title"); Text("Subtitle") }
                Toggle("Notifications", isOn: $isOn)
            }
            .navigationTitle("The Lantern Walk").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close") {} }
                ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") {} }
                ToolbarItem(placement: .bottomBar) { Button("Start walking") {} }
            }
        }
    }
}
/// Where items with the placement `status` go in the bar at the bottom, beside others.
private struct StatusPage: View {
    let kind: Int
    var body: some View {
        NavigationStack {
            List(0..<4) { Text("Row \($0)") }.navigationTitle("Status").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if kind == 2 { ToolbarItem(placement: .bottomBar) { Button("Left") {} } }
                    ToolbarItem(placement: .status) { Text("Updated now") }
                    if kind == 1 { ToolbarItem(placement: .status) { Button("Stop", systemImage: "stop") {} } }
                    if kind == 2 { ToolbarItem(placement: .bottomBar) { Button("Right", systemImage: "square.and.pencil") {} } }
                    if kind == 3 { ToolbarItem(placement: .bottomBar) { Button("Left") {} } }
                }
        }
    }
}
/// What a screen reader gets for pictures, colors and shapes.
private struct NamedPage: View {
    private var picture: Image {
        let drawn = ImageRenderer(content: Color.teal.frame(width: 40, height: 40))
        #if canImport(UIKit)
        return Image(uiImage: drawn.uiImage!)
        #else
        return Image(decorative: drawn.cgImage!, scale: 1)
        #endif
    }
    var body: some View {
        VStack(spacing: 8) {
            picture
            picture.accessibilityLabel("Named picture")
            picture.accessibilityIdentifier("picture-id")
            Image(decorative: "none").accessibilityLabel("Named decoration")
            Color.orange.frame(width: 40, height: 20)
            Color.orange.frame(width: 40, height: 20).accessibilityLabel("Named color")
            Circle().fill(.green).frame(width: 40, height: 20).accessibilityLabel("Named circle")
            Rectangle().fill(.green).frame(width: 40, height: 20).accessibilityIdentifier("shape-id")
            Button {} label: { picture }
            Button {} label: { Color.purple.frame(width: 40, height: 20) }
            Button {} label: { Color.purple.frame(width: 40, height: 20) }.accessibilityLabel("Named button")
            HStack { ForEach(["flame.fill", "bell.fill", "star", "wand.and.stars", "figure.walk"], id: \.self) { Image(systemName: $0) } }
        }
    }
}
/// Shortened texts, plain and through a renderer that only passes them on. Each pair looks the same.
private struct RendererCutsPage: View {
    private struct PassOn: TextRenderer { func draw(layout: Text.Layout, in context: inout GraphicsContext) { for line in layout { for run in line { for slice in run { context.draw(slice) } } } } }
    private let words = "The quick brown fox jumps over the lazy dog again"
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach([Text.TruncationMode.head, .middle, .tail], id: \.self) { mode in
                VStack(alignment: .leading, spacing: 2) {
                    Text(words).lineLimit(1).truncationMode(mode)
                    Text(words).lineLimit(1).truncationMode(mode).textRenderer(PassOn())
                    Text(words).lineLimit(2).truncationMode(mode).frame(width: 160)
                    Text(words).lineLimit(2).truncationMode(mode).textRenderer(PassOn()).frame(width: 160)
                }
            }
        }.frame(width: 240)
    }
}

/// Shapes where text runs from right to left, beside the same ones from left to right. Apple turns a shape's path around, unless the shape says otherwise.
struct MirroredPage: View {
    struct Flag: Shape {
        nonisolated func path(in rect: CGRect) -> Path {
            Path { $0.move(to: rect.origin); $0.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height / 4)); $0.addLine(to: CGPoint(x: rect.minX, y: rect.midY)); $0.addLine(to: CGPoint(x: rect.minX, y: rect.maxY)) }
        }
    }
    struct Still: Shape {
        nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
        nonisolated func path(in rect: CGRect) -> Path { Flag().path(in: rect) }
    }
    private func shape(_ view: some View) -> some View { view.frame(width: 60, height: 40) }
    private var shapes: some View {
        VStack(spacing: 14) {
            shape(Flag().fill(.red)); shape(Flag().stroke(.red, lineWidth: 3)); shape(Still().fill(.blue)); shape(AnyShape(Flag()).fill(.green))
            shape(Circle().trim(from: 0, to: 0.3).stroke(.purple, lineWidth: 6))
            shape(Circle().trim(from: 0, to: 0.3).stroke(.purple, lineWidth: 6).rotationEffect(.degrees(-90)))
            shape(Circle().trim(from: 0, to: 0.3).rotation(.degrees(-90)).stroke(.purple, lineWidth: 6))
            shape(UnevenRoundedRectangle(topLeadingRadius: 20).fill(.orange)); shape(Color.teal.clipShape(Flag())); shape(Color.teal.mask { Flag() })
            shape(Path { $0.addRect(CGRect(x: 0, y: 0, width: 20, height: 40)) }.fill(.brown))
            shape(LinearGradient(colors: [.black, .yellow], startPoint: .leading, endPoint: .trailing))
        }
    }
    var body: some View { HStack(spacing: 60) { shapes.environment(\.layoutDirection, .leftToRight); shapes.environment(\.layoutDirection, .rightToLeft) } }
}
/// What the corners of the screen and of a sheet take away, in numbers and as views in them.
struct CornersPage: View {
    private func text(_ size: CGSize) -> String { "\(size.width) x \(size.height)" }
    var body: some View {
        if #available(iOS 26.0, *) {
            GeometryReader { proxy in
                let all = proxy.containerCornerInsets, safe = proxy.safeAreaInsets
                ZStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: "top leading \(text(all.topLeading))"); Text(verbatim: "top trailing \(text(all.topTrailing))")
                        Text(verbatim: "bottom leading \(text(all.bottomLeading))"); Text(verbatim: "bottom trailing \(text(all.bottomTrailing))")
                        Text(verbatim: "safe \(safe.top) \(safe.leading) \(safe.bottom) \(safe.trailing)")
                        if #available(iOS 27.1, *) { let m = proxy.contentMargins(for: .container); Text(verbatim: "margins \(m.top) \(m.leading) \(m.bottom) \(m.trailing)") }
                    }
                    .font(.system(size: 13).monospaced())
                    Color.clear.overlay(alignment: .topLeading) { Color.red.frame(width: 40, height: 20).containerCornerOffset(.horizontal) }
                        .overlay(alignment: .topTrailing) { Color.green.frame(width: 40, height: 20).containerCornerOffset(.top) }
                        .overlay(alignment: .bottomLeading) { Color.blue.frame(width: 40, height: 20).containerCornerOffset(.all) }
                        .overlay(alignment: .bottom) { Color.orange.frame(height: 10).containerCornerOffset(.horizontal, sizeToFit: true) }
                }
            }
            .ignoresSafeArea()
        }
    }
}
/// A view in place of the small title, and the menu that a document on the screen gets.
struct TitleViewsPage: View {
    let mode: NavigationBarItem.TitleDisplayMode
    var body: some View {
        NavigationStack {
            List(0..<30) { Text("Row \($0)") }.navigationTitle("Notes").navigationBarTitleDisplayMode(mode)
                .navigationDocument(URL(fileURLWithPath: NSTemporaryDirectory() + "Notes.txt"))
                .toolbar { if mode == .large { ToolbarItem(placement: .title) { Text("Own title").foregroundStyle(.red) } } }
        }
        .onAppear { try? Data("Some notes.".utf8).write(to: URL(fileURLWithPath: NSTemporaryDirectory() + "Notes.txt")) }
    }
}
/// A tab that is turned off.
struct TabOffPage: View {
    var body: some View {
        if #available(iOS 18.4, *) { TabView { Tab("One", systemImage: "star") { Text("one") }; Tab("Two", systemImage: "heart") { Text("two") }.disabled(true); Tab("Three", systemImage: "bolt") { Text("three") } } }
    }
}
/// Borders of text fields in the shapes that iOS 27 has.
struct BorderedFieldsPage: View {
    @State private var text = "Some text"
    var body: some View {
        if #available(iOS 27.0, *) {
            VStack(spacing: 20) {
                TextField("Name", text: $text).textFieldStyle(.bordered); TextField("Name", text: $text).textFieldStyle(.bordered).textInputBorderShape(.capsule)
                TextField("Name", text: .constant("")).textFieldStyle(.bordered).textInputBorderShape(.capsule); TextField("Name", text: $text, axis: .vertical).textFieldStyle(.bordered).textInputBorderShape(.capsule)
            }
            .padding(30)
        }
    }
}
/// How much smaller a secondary scale makes text.
/// Stacks that hold nothing but a spacer, each in a gray box of its own size. Do they fill the line?
struct LoneSpacersPage: View {
    var body: some View {
        VStack(spacing: 10) {
            row("HStack, Spacer") { HStack { Spacer() } }
            row("HStack, minLength 0") { HStack { Spacer(minLength: 0) } }
            row("HStack, 3 views") { HStack { EmptyView(); Spacer(minLength: 0); EmptyView() } }
            row("HStack, generic") { Ends(leading: EmptyView(), trailing: EmptyView()) }
            row("HStack, one text") { Ends(leading: Text("A"), trailing: EmptyView()) }
            row("HStack, two") { HStack { Spacer(); Spacer() } }
            row("HStack, if") { HStack { if Bool.random() || true { Spacer() } } }
            row("HStack, padded") { HStack { Spacer().padding(1) } }
            row("Spacer") { Spacer() }
            row("VStack, Spacer") { VStack { Spacer() } }
            VStack { HStack { Spacer() }; Text("In a VStack") }.background(.yellow)
            VStack { HStack { Spacer(minLength: 0) }; Text("In a VStack, 0") }.background(.orange)
        }
        .font(.footnote).padding(.horizontal, 30)
    }
    private struct Ends<A: View, B: View>: View {
        let leading: A, trailing: B
        var body: some View { HStack { leading; Spacer(minLength: 0); trailing } }
    }
    private func row(_ name: String, @ViewBuilder _ content: () -> some View) -> some View {
        ZStack { Text(name); content() }.padding(6).background(.gray.opacity(0.4)).frame(height: 40)
    }
}
struct TextScalePage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach([Font.body, .title, .largeTitle, .caption, .system(size: 40)], id: \.self) { font in
                HStack(alignment: .firstTextBaseline) { Text("Hxg 123").border(.red); Text("Hxg 123").textScale(.secondary).border(.blue); Text("\(Text("12"))\(Text("PM").textScale(.secondary))").border(.green) }.font(font)
            }
        }
    }
}
/// A search field that is only a button until someone searches.
struct SearchButtonPage: View {
    @State private var text = ""
    var body: some View {
        NavigationStack { search(List(0..<30) { Text("Row \($0)") }.navigationTitle("Recipes").searchable(text: $text, prompt: "Find a recipe")) }
    }
    @ViewBuilder private func search(_ view: some View) -> some View { if #available(iOS 26.0, *) { view.searchToolbarBehavior(.minimize) } else { view } }
}

/// Cards of a material with a shadow over a colorful page, in the ways that apps write them.
struct Cards: View {
    private let shape = RoundedRectangle(cornerRadius: 20)
    private func card(_ name: String) -> some View { Text(name).frame(width: 300, height: 80) }
    var body: some View {
        VStack(spacing: 24) {
            card("background in shape").background(.ultraThinMaterial, in: shape).shadow(radius: 5, y: 10)
            card("background, clip").background(.ultraThinMaterial).clipShape(shape).shadow(radius: 5, y: 10)
            shape.fill(.ultraThinMaterial).frame(width: 300, height: 80).clipShape(shape).shadow(radius: 5, y: -10)
            card("half visible").background(.ultraThinMaterial).clipShape(shape).shadow(radius: 5, y: 10).opacity(0.5)
            card("group").background(.ultraThinMaterial).clipShape(shape).compositingGroup().shadow(radius: 5, y: 10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [.red, .yellow, .green, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}
/// How far below its top edge does a list start that is not directly under the bar?
private struct ListBelowPage: View {
    let isLarge: Bool, hasHeader: Bool
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading) {
                Text("Above the list").padding(.horizontal).background(.yellow)
                List {
                    if hasHeader { Section("Header") { Text("Row 1"); Text("Row 2") } } else { Text("Row 1"); Text("Row 2") }
                }
            }
            .navigationTitle("Below").navigationBarTitleDisplayMode(isLarge ? .large : .inline)
        }
    }
}
/// Lists without a bar, one of them empty.
private struct ListsInStackPage: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("Automatic").background(.yellow)
            List { Text("Row 1") }
            Text("With a header").background(.yellow)
            List { Section("Header") { Text("Row 1") } }
            Text("Plain").background(.yellow)
            List { Text("Row 1") }.listStyle(.plain)
            Text("Empty").background(.yellow)
            List { ForEach(0..<0, id: \.self) { Text("Row \($0)") } }
        }
    }
}
/// For a clip: the list starts and ends editing, then it is pulled down.
private struct EditRefreshPage: View {
    @State private var rows = Array(1..<9)
    @State private var refreshes = 0
    var body: some View {
        NavigationStack {
            List {
                ForEach(rows, id: \.self) { Text("Row \($0)") }.onDelete { rows.remove(atOffsets: $0) }.onMove { rows.move(fromOffsets: $0, toOffset: $1) }
                Text("Refreshed \(refreshes) times")
            }
            .refreshable { try? await Task.sleep(for: .seconds(1)); refreshes += 1 }
            .navigationTitle("Rows").navigationBarTitleDisplayMode(.inline).toolbar { EditButton() }
        }
    }
}

// MARK: Views of many heights that ignore the safe area

private struct OverflowingPage: View {
    @State private var text = ""
    private func column(_ content: some View) -> some View { Color.clear.frame(width: 28).overlay { content.ignoresSafeArea() } }
    var body: some View {
        HStack(spacing: 2) {
            column(Box("free", .gray))
            ForEach([400, 500, 600, 700, 800, 900, 1000], id: \.self) { height in column(Box("fixed \(height)", .red).frame(height: CGFloat(height))) }
            ForEach([500, 800, 1000], id: \.self) { height in column(Box("fill \(height)", .blue).aspectRatio(28 / CGFloat(height), contentMode: .fill)) }
        }
        .frame(maxWidth: .infinity)
        .overlay { TextField("Name", text: $text).textFieldStyle(.roundedBorder).accessibilityIdentifier("name").frame(width: 200) }
    }
}
