import CoreMotion
import CoreSpotlight
import Foundation
import FoundationAdditions
import Network
import UniformTypeIdentifiers
import _LinkPresentationCore

let page = """
<!doctype html><html><head><!-- <title>no</title> --><meta charset="utf-8"><title>Plain &amp; simple</title>
<script>if (a < b) { document.write("<title>script</title>") }</script>
<meta property='og:title' content="Caf&eacute; &#8212; the   &quot;best&quot;"/><meta property=og:image content=/pictures/one.png>
<link rel="icon" sizes="32x32" href="/small.png"><link rel="apple-touch-icon" href="touch.png"></head><body><title>late</title></body></html>
"""

@main struct Main {
  /// Answers a few paths over HTTP, each connection once.
  static func serve() async throws -> (NWListener, UInt16) {
    let listener = try NWListener(using: .tcp), queue = DispatchQueue(label: "server")
    listener.newConnectionHandler = { connection in
      connection.start(queue: queue)
      connection.receive(minimumIncompleteLength: 1, maximumLength: 10_000) { data, _, _, _ in
        let path = String(decoding: data ?? Data(), as: UTF8.self).split(separator: " ").dropFirst().first ?? ""
        let (status, type, body): (String, String, Data) = switch path {
        case "/dir/page": ("200 OK", "text/html; charset=utf-8", Data(page.utf8))
        case "/pictures/one.png": ("200 OK", "image/png", Data([1, 2, 3]))
        case "/bare": ("200 OK", "text/html", Data("<title> Only\n this </title>".utf8))
        default: ("404 Not Found", "text/html", Data("<title>Missing</title>".utf8))
        }
        connection.send(content: Data("HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n".utf8) + body, contentContext: .finalMessage, completion: .contentProcessed { _ in connection.cancel() })
      }
    }
    await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in listener.stateUpdateHandler = { if $0 == .ready { c.resume() } }; listener.start(queue: queue) }
    return (listener, listener.port!.rawValue)
  }
  static func main() async throws {
    let (listener, port) = try await serve(), base = "http://127.0.0.1:\(port)"
    let metadata = try await LPMetadataProvider().startFetchingMetadata(for: URL(string: base + "/dir/page")!)
    same(metadata.title, "Café — the \"best\"", "title"); same(metadata.url?.path, "/dir/page", "address")
    let picture: Data? = await withCheckedContinuation { c in _ = metadata.imageProvider!.loadDataRepresentation(forTypeIdentifier: "public.png") { data, _ in c.resume(returning: data) } }
    same(picture, Data([1, 2, 3]), "picture"); check(metadata.imageProvider!.hasItemConformingToTypeIdentifier("public.image"), "kind of picture"); check(metadata.iconProvider != nil, "icon")
    let failed: Data? = await withCheckedContinuation { c in _ = metadata.iconProvider!.loadDataRepresentation(forTypeIdentifier: "public.png") { data, _ in c.resume(returning: data) } }
    same(failed, nil, "a missing icon")
    let bare = LPMetadataProvider(); bare.shouldFetchSubresources = false
    let second = try await bare.startFetchingMetadata(for: URL(string: base + "/bare")!); same(second.title, "Only this", "plain title"); check(second.imageProvider == nil && second.iconProvider == nil, "nothing else asked for")
    do { _ = try await LPMetadataProvider().startFetchingMetadata(for: URL(string: base + "/missing")!); check(false, "404") } catch { same((error as? LPError)?.code, .metadataFetchFailed, "404") }
    let stopped = LPMetadataProvider(); stopped.cancel()
    do { _ = try await stopped.startFetchingMetadata(for: URL(string: base)!); check(false, "cancelled") } catch { same((error as? LPError)?.code, .metadataFetchCancelled, "cancelled") }
    let copied = try NSKeyedUnarchiver.unarchivedObject(ofClass: LPLinkMetadata.self, from: NSKeyedArchiver.archivedData(withRootObject: metadata, requiringSecureCoding: true))
    same(copied?.title, metadata.title, "archived title"); same(copied?.url, metadata.url, "archived address")
    listener.cancel()

    let index = CSSearchableIndex.default()
    func item(_ id: String, _ domain: String, _ title: String, _ words: [String] = []) -> CSSearchableItem { let a = CSSearchableItemAttributeSet(contentType: .text); a.title = title; a.keywords = words; return CSSearchableItem(uniqueIdentifier: id, domainIdentifier: domain, attributeSet: a) }
    func find(_ query: String) async -> [String] {
      await withCheckedContinuation { c in
        let q = CSSearchQuery(queryString: query, attributes: ["title"]); nonisolated(unsafe) var found: [String] = []
        q.foundItemsHandler = { found += $0.map(\.uniqueIdentifier) }; q.completionHandler = { _ in c.resume(returning: found) }; q.start()
      }
    }
    try await index.indexSearchableItems([item("1", "books.old", "Émile"), item("2", "books", "Moby Dick", ["whale"]), item("3", "films", "Jaws", ["shark"])])
    var found = await find("title == \"emile\"cd"); same(found, ["1"], "without accents"); found = await find("** == \"*whal*\"c || title == \"Ja*\""); same(found, ["2", "3"], "keywords, and beginnings"); found = await find("title == \"moby\""); same(found, [], "whole titles only")
    try await index.deleteSearchableItems(withDomainIdentifiers: ["books"]); found = await find("title == \"*\""); same(found, ["3"], "a domain and what is in it")
    index.beginBatch(); index.indexSearchableItems([item("4", "films", "Up")], completionHandler: nil); index.endBatch(withClientState: Data([9]), completionHandler: nil)
    let state: Data? = await withCheckedContinuation { c in index.fetchLastClientState { data, _ in c.resume(returning: data) } }
    same(state, Data([9]), "client state"); found = await find("domainIdentifier == \"films\""); same(found, ["3", "4"], "batch")
    let activity = NSUserActivity(activityType: "a"); activity.contentAttributeSet = CSSearchableItemAttributeSet(contentType: .text); activity.contentAttributeSet?.title = "t"; same(activity.contentAttributeSet?.title, "t", "an activity's attributes")

    check(!CMMotionManager().isDeviceMotionAvailable && !CMPedometer.isStepCountingAvailable(), "no sensors")
    finish("LinkPresentation, CoreSpotlight, CoreMotion")
  }
}
