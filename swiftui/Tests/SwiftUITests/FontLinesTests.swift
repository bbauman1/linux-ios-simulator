@_spi(Host) @testable import SwiftUI
import Testing

@MainActor struct FontLinesTests {
    /// As a UIFont made for a text style does, which keeps the style's line distance in proportion to its size.
    @Test func aFixedSizeKeepsTheLinesOfItsStyle() {
        let env = EnvironmentValues()
        let body = Font.body.resolve(in: env), same = Font.system(size: 17).linesLike(.body).resolve(in: env)
        #expect(body.leading > 1 && abs(body.leading - same.leading) < 0.001)
        #expect(abs(Font.system(size: 34).linesLike(.body).resolve(in: env).leading - 2 * body.leading) < 0.001)
        #expect(Font.system(size: 17).resolve(in: env).leading == 0)
    }
}
