import Foundation

/// What `Mirror` shows of a font. Libraries read its size and style from there, because SwiftUI has no call for that, and expect
/// the names that https://movingparts.io/fonts-in-swiftui describes: `provider`, and in it `base`, which is one of the types below.
/// A change such as italic has the font without it as its own `base`.
extension Font: CustomReflectable {
    private struct ProviderBox { let base: Any }
    private struct TextStyleProvider { let style: TextStyle, design: Design?, weight: Weight? }
    private struct SystemProvider { let size: CGFloat, weight: Weight?, design: Design? }
    private struct NamedProvider { let name: String, size: CGFloat, textStyle: TextStyle? }
    private struct StaticModifierProvider<Modifier> { let base: Font }
    private struct ModifierProvider<Modifier> { let base: Font, modifier: Modifier }
    private enum BoldModifier {}
    private enum ItalicModifier {}
    private enum MonospacedModifier {}
    private enum MonospacedDigitModifier {}
    private struct WeightModifier { let weight: Weight }
    private struct LeadingModifier { let leading: Leading }
    private struct ScalePointSizeModifier { let scaleFactor: CGFloat }
    /// AAT's numbers for small capitals: type 37 for lowercase letters and 38 for uppercase ones.
    private struct FeatureSettingModifier { let type: Int, selector: Int }

    private func without(_ change: (inout Font) -> Void) -> Font { var copy = self; change(&copy); return copy }
    private var provider: Any {
        if factor != 1 { return ModifierProvider(base: without { $0.factor = 1 }, modifier: ScalePointSizeModifier(scaleFactor: factor)) }
        if spacing != .standard { return ModifierProvider(base: without { $0.spacing = .standard }, modifier: LeadingModifier(leading: spacing)) }
        switch capitals {
        case .all: return ModifierProvider(base: without { $0.capitals = .lowercase }, modifier: FeatureSettingModifier(type: 38, selector: 1))
        case .lowercase: return ModifierProvider(base: without { $0.capitals = nil }, modifier: FeatureSettingModifier(type: 37, selector: 1))
        case .uppercase: return ModifierProvider(base: without { $0.capitals = nil }, modifier: FeatureSettingModifier(type: 38, selector: 1))
        case nil: break
        }
        if monospacedDigits { return StaticModifierProvider<MonospacedDigitModifier>(base: without { $0.monospacedDigits = false }) }
        if isItalic { return StaticModifierProvider<ItalicModifier>(base: without { $0.isItalic = false }) }
        switch base {
        case .system(let size): return SystemProvider(size: size, weight: weight, design: design)
        case .style(let style): return TextStyleProvider(style: style, design: design, weight: weight)
        // The text around it decides, which is body text where nobody says more.
        case .inherited: return TextStyleProvider(style: .body, design: design, weight: weight)
        case .custom(let name, let size, let style):
            if let weight { return ModifierProvider(base: without { $0.weight = nil }, modifier: WeightModifier(weight: weight)) }
            if design == .monospaced { return StaticModifierProvider<MonospacedModifier>(base: without { $0.design = .default }) }
            return NamedProvider(name: name, size: size, textStyle: style)
        }
    }
    public var customMirror: Mirror { Mirror(self, children: ["provider": ProviderBox(base: provider)], displayStyle: .struct) }
}

/// `value` is on UIFont.Weight's scale from -1 to 1, so that libraries can hand it on to a font descriptor.
extension Font.Weight: CustomReflectable {
    private static let steps: [CGFloat] = [-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62]
    public var customMirror: Mirror {
        Mirror(self, children: ["value": Self.steps[Int(min(max((value / 100).rounded() - 1, 0), 8))]], displayStyle: .struct)
    }
}
