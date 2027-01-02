import Algorithms
import AsyncAlgorithms
import DequeModule
import Foundation
import HTTPTypes
import HTTPTypesFoundation
import Logging
import OrderedCollections
import SwiftUI

@main struct PackagesApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}
struct ContentView: View {
    @State private var results: OrderedDictionary<String, Bool> = [:]
    var body: some View {
        List {
            Text(results.count == 5 && results.values.allSatisfy { $0 } ? "All packages work" : "\(results.count) packages tried")
            ForEach(results.elements, id: \.key) { Text("\($0.key): \($0.value ? "works" : "is wrong")") }
        }
        .task {
            let request = HTTPRequest(method: .post, url: URL(string: "https://example.com/a?b=1")!, headerFields: [.accept: "text/plain"])
            results["HTTP types"] = request.path == "/a?b=1" && URLRequest(httpRequest: request)?.value(forHTTPHeaderField: "Accept") == "text/plain"
            var queue: Deque = [2, 3]; queue.prepend(1)
            results["Collections"] = Array(queue) == [1, 2, 3]
            results["Algorithms"] = [1, 1, 2].uniqued().elementsEqual([1, 2]) && [1, 2, 3].chunks(ofCount: 2).count == 2
            var sum = 0
            for await (a, b) in zip([1, 2].async, [10, 20].async) { sum += a * b }
            results["Async algorithms"] = sum == 50
            let log = Logger(label: "packages"); log.info("A line from swift-log")
            results["Log"] = log.logLevel == .info
        }
    }
}
