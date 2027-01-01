import Testing
import Foundation
@_spi(Host) @testable import SwiftUI
#if canImport(CoreTransferable)
import CoreTransferable
import UniformTypeIdentifiers
#endif

@MainActor struct ShareSheetTests {
    @Test func linksInMenusOpenTheShareSheet() {
        let h = phone(VStack { Menu("More") { ShareLink("Send", item: "hello") }; ShareLink("Direct", item: "there").buttonStyle(.borderedProminent) }.tint(.orange))
        h.tap(h.element(label: "More")); h.advance(to: 2)
        h.tap(h.element(label: "Send")); h.advance(to: 4)
        #expect(h.labels.contains("hello") && h.element(label: "Copy") != nil && h.element(label: "Direct")?.covered == true)
        h.tap(h.element(label: "Close")); h.advance(to: 6)
        #expect(!h.labels.contains("hello") && h.labels.contains("Direct"))
        h.tap(h.element(label: "Direct")); h.advance(to: 8)
        #expect(h.labels.contains("there") && (h.element(label: "Close")?.frame[2] ?? 99) < 40)
        h.tap(h.element(label: "Copy")); h.advance(to: 10)
        #expect(!h.labels.contains("there"))
    }
    @Test func linksInSheetsOpenTheShareSheet() {
        struct Page: View { @State var shows = true; var body: some View { Text("page").sheet(isPresented: $shows) { ShareLink("Send", item: "hello") } } }
        let h = phone(Page()); h.advance(to: 2)
        h.tap(h.element(label: "Send")); h.advance(to: 4)
        #expect(h.labels.contains("hello") && h.element(label: "page")?.covered == true && h.element(label: "Send")?.covered == true)
        h.tap(h.element(label: "Close")); h.advance(to: 6)
        #expect(h.element(label: "Send")?.covered == nil && !h.labels.contains("hello"))
    }
    @Test func aTapOnTheGrabberResizesASheet() {
        let h = phone(Text("page").sheet(isPresented: .constant(true)) { Text("in").presentationDetents([.height(190), .medium, .large]) })
        h.advance(to: 2)
        func top() -> Double { h.element(label: "Sheet Grabber")!.frame[1] }
        var tops = [top()]
        for i in 0..<3 { h.tap(h.element(label: "Sheet Grabber")); h.advance(to: 4 + Double(i) * 2); tops.append(top()) }
        #expect(tops[1] < tops[0] - 100 && tops[2] < tops[1] - 100 && abs(tops[3] - tops[0]) < 1, "\(tops)")
    }
    @Test func usablePagesBehindASheetAreNotMarked() {
        let h = phone(Text("page").sheet(isPresented: .constant(true)) { Text("in").presentationDetents([.medium]).presentationBackgroundInteraction(.enabled) })
        h.advance(to: 2)
        #expect(h.element(label: "page")?.covered == nil && h.labels.contains("page") && h.labels.contains("in"))
    }
    #if canImport(CoreTransferable)
    private struct Paper: Transferable {
        static var transferRepresentation: some TransferRepresentation { DataRepresentation(exportedContentType: .pdf) { _ in Data(repeating: 65, count: 5000) }.suggestedFileName("Plan.pdf") }
    }
    @Test func filesCanBeSaved() async throws {
        let h = phone(ShareLink("Send", item: Paper(), preview: SharePreview("The plan")))
        h.tap(h.element(label: "Send")); h.advance(to: 2)
        for _ in 0..<200 where h.element(label: "Save to Files") == nil { try await Task.sleep(for: .milliseconds(10)); h.render() }
        #expect(h.labels.contains("The plan") && h.labels.contains { $0.hasPrefix("PDF Document · 5") }, "\(h.labels)")
        h.tap(h.element(label: "Save to Files")); h.advance(to: 4)
        #expect(h.labels.contains("On My iPhone") && h.labels.contains { $0.contains("Plan.pdf") }, "\(h.labels)")
        h.tap(h.element(label: "Save")); h.advance(to: 6)
        let saved = FileEntry.root.appendingPathComponent("Plan.pdf")
        #expect(FileManager.default.contents(atPath: saved.path)?.count == 5000)
        try? FileManager.default.removeItem(at: saved)
        #expect(!h.labels.contains("The plan"))
    }
    #endif
}
