@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct AnchorAppearTests {
    private struct HeaderKey: PreferenceKey { static var defaultValue: Anchor<CGRect>? { nil }; static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = nextValue() } }
    private struct Header: View {
        @State var height: CGFloat = 0
        var body: some View {
            ScrollView { Box("first", 50, 20).padding(.top, height) }
                .overlay(alignment: .top) {
                    VStack { Color.red.frame(height: 90) }
                        .anchorPreference(key: HeaderKey.self, value: .bounds) { $0 }
                        .overlayPreferenceValue(HeaderKey.self) { value in
                            GeometryReader { proxy in if let value { Color.clear.onAppear { height = proxy[value].height } } }
                        }
                        .offset(y: height > 500 ? 1 : 0)
                }
        }
    }
    @Test func aHeaderIsMeasuredWhenItAppears() {
        #expect(host(300, 400, Header()).frame("first")![1] == 90)
    }
    @Test func aHeaderInAPageOfATabIsMeasuredWhenItAppears() {
        let host = phone(TabView { Tab("One", systemImage: "star") { NavigationStack { Header().edgesIgnoringSafeArea(.top).toolbar(.hidden, for: .navigationBar) } }; Tab("Two", systemImage: "star") { Text("Two") } })
        print("first at", host.frame("first") as Any)
        #expect(host.frame("first")![1] >= 90)
    }
}
