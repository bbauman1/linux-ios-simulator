import SwiftUI

@main
struct GlassApp: App {
    /// The page comes from the launch argument `-page grays-on-materials|controls|merge|bars|search|find|expand|toolbar|toolbar-animated|flip|turned|faded|masked|bar-picker|accent|bar-tint|bar-tint-search|bar-stack|press|filled|glass-menus|solid|tinted|sheet-colors|menu-places|flow|flow-offset|bar-scheme|shapes|extension|extension-side|hero|index|index-plain`.
    private let page = UserDefaults.standard.string(forKey: "page") ?? "controls"

    var body: some Scene {
        WindowGroup {
            switch page {
            case "merge": MergePage()
            case "bars": BarsPage()
            case "search": SearchPage()
            case "find": FindPage()
            case "expand": ExpandPage()
            case "toolbar": ToolbarPage()
            case "toolbar-animated": ToolbarPage(animation: .default)
            case "flip": FlipPage()
            case "turned": TurnedPage()
            case "tilted": TiltedPage()
            case "controls-on-glass": ControlsOnGlassPage()
            case "grays-on-materials": GraysOnMaterialsPage()
            case "texts-on-materials": TextsOnMaterialsPage()
            case "texts-on-other-materials": TextsOnMaterialsPage(materials: [.thinMaterial, .ultraThickMaterial, .bar])
            case "wide-symbols": WideSymbolsPage()
            case "tall-buttons": TallButtonsPage()
            case "scheme-tint": SchemeTintPage()
            case "between-tints": BetweenTintsPage()
            case "inline-large": InlineLargePage()
            case "gradients": GradientsPage()
            case "prominent-tab": if #available(iOS 27.0, *) { ProminentTabPage() }
            case "beyond-safe-area": BeyondSafeAreaPage()
            case "light-tints": LightTintsPage()
            case "faded": FadedPage()
            case "masked": MaskedPage()
            case "bar-picker": BarPickerPage()
            case "accent": AccentPage()
            case "bar-tint": BarTintPage()
            case "bar-tint-search": BarTintSearchPage()
            case "bar-stack": BarStackPage()
            case "press": PressPage()
            case "filled": FilledPage()
            case "solid": SolidPage()
            case "tinted": TintedPage()
            case "sheet-colors": SheetColorsPage()
            case "menu-places": MenuPlacesPage()
            case "flow": FlowPage()
            case "flow-offset": FlowOffsetPage()
            case "bar-scheme": BarSchemePage()
            case "shapes": ShapesPage()
            case "extension": ExtensionPage()
            case "extension-side": ExtensionPage(hasSide: true)
            case "hero": HeroPage()
            case "hero-under": HeroPage(goesUnder: true)
            case "index": IndexPage()
            case "index-plain": IndexPage(isPlain: true)
            case "glass-menus": GlassMenusPage()
            default: ControlsPage()
            }
        }
    }
}

/// Colored stripes, 60 points tall, with a number on each: something for the glass to bend and blur.
struct Stripes: View {
    private static let colors: [Color] = [.red, .yellow, .green, .blue, .purple, .white, .black]
    let count: Int
    /// Shows only the stripes whose number contains this.
    var containing = ""

    var body: some View {
        VStack(spacing: 0) {
            ForEach((0..<count).filter { containing.isEmpty || "\($0)".contains(containing) }, id: \.self) { index in
                Text("  Stripe \(index)")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(index % 7 == 5 ? .black : .white)
                    .frame(maxWidth: .infinity, minHeight: 60, maxHeight: 60, alignment: .leading)
                    .background(Self.colors[index % Self.colors.count])
            }
        }
    }
}

/// Puts content at fixed points over the stripes, measured from the top left corner of the screen.
struct StripedPage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            Stripes(count: 15)
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea()
    }
}
