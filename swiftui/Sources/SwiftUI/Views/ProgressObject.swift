import Foundation

extension Color: CustomStringConvertible {
    /// "red" for the system's colors, and "#RRGGBBAA" for a color made from numbers, which apps read the parts from.
    public var description: String {
        if case .fixed(let color) = provider {
            return "#" + [color.red, color.green, color.blue, color.opacity].map { String(format: "%02X", Int((min(max($0, 0), 1) * 255).rounded())) }.joined()
        }
        if let name = Self.names[self] { return name }
        return switch provider {
        case .opacity(let base, let opacity): "\(Int((opacity * 100).rounded()))% \(base)"
        case .named(let name): "NamedColor(name: \"\(BundledName.split(name).name)\", bundle: nil)"
        case .accent: "accentColor"
        default: "\(provider)"
        }
    }
    private static let names: [Color: String] = [
        .red: "red", .orange: "orange", .yellow: "yellow", .green: "green", .mint: "mint", .teal: "teal", .cyan: "cyan", .blue: "blue", .indigo: "indigo",
        .purple: "purple", .pink: "pink", .brown: "brown", .gray: "gray", .primary: "primary", .secondary: "secondary",
    ]
}

/// Follows a `Progress`. Foundation here does not tell when one changes, so this looks ten times a second.
struct FollowedProgress: View {
    let progress: Progress
    @State private var fraction: Double?
    var body: some View {
        ProgressView(value: fraction ?? progress.fractionCompleted, total: 1, label: { EmptyView() }, currentValueLabel: { EmptyView() })
            .task(id: ObjectIdentifier(progress)) { @MainActor in
                fraction = nil
                while !Task.isCancelled {
                    let new = progress.fractionCompleted
                    if new != fraction { fraction = new }
                    if progress.isFinished { break }
                    try? await Task.sleep(nanoseconds: 100_000_000)
                }
            }
    }
}
extension ProgressView where Label == EmptyView, CurrentValueLabel == EmptyView {
    public init(_ progress: Progress) { self.init(value: nil, total: 1, label: EmptyView(), currentValueLabel: EmptyView()); self.progress = progress }
}
