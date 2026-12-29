import Testing
@testable import Sampler

@Suite struct RowTests {
    @Test(arguments: [1, 2]) func hasATitle(_ number: Int) {
        #expect(!RowView().title.isEmpty)
    }
}
