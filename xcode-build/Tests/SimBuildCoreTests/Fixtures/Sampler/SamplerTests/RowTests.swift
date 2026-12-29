import Foundation
import Testing
@testable import Sampler

@Suite struct RowTests {
    @Test(arguments: [1, 2]) func hasATitle(_ number: Int) {
        #expect(!RowView().title.isEmpty)
    }

    @MainActor @Test func mainActorIsTheMainThread() async {
        #expect(Thread.isMainThread)
        await Task.yield()
        #expect(Thread.isMainThread)
    }
}
