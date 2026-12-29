import SwiftUI

@main
struct GridsApp: App {
    /// The page comes from the launch argument `-page sections|waterfall|outline`.
    private let page = UserDefaults.standard.string(forKey: "page") ?? "sections"

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                switch page {
                case "waterfall": WaterfallPage()
                case "outline": OutlinePage()
                default: SectionsPage()
                }
            }
        }
    }
}

struct Tile: View {
    private static let colors: [Color] = [.blue, .green, .orange, .purple, .teal]
    let number: Int
    let id: String

    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Self.colors[number % Self.colors.count])
            .overlay {
                Text("\(number)")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("\(id)-\(number)")
            }
    }
}
