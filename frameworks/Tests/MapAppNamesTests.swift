// Names that open source map and location apps use
import Accessibility
import AppIntents
import CloudKit
import CoreImage
import CoreLocation
import FoundationAdditions
import MetricKit
import Vision

struct OldShow: DeprecatedAppIntent {
    static let title: LocalizedStringResource = "Old"
    static var deprecation: IntentDeprecation<Show> { IntentDeprecation(replacedBy: Show.self) }
    func perform() async throws -> some IntentResult { .result() }
}
struct Stop: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Stop", defaultQuery = Stops()
    let id: String
    var displayRepresentation: DisplayRepresentation { "\(id)" }
}
struct Stops: EntityQuery { func entities(for identifiers: [String]) async throws -> [Stop] { identifiers.map { Stop(id: $0) } } }
struct Nearby: IntentValueQuery { func values(for input: Int) async throws -> [Stop] { (0..<input).map { Stop(id: "\($0)") } } }
struct Card: SnippetIntent {
    static let title: LocalizedStringResource = "Card"
    @Parameter(title: "Stop") var key: String
    init() {}
    init(key: String) { self.key = key }
    func perform() async throws -> some IntentResult { .result() }
}
struct Show: AppIntent {
    static let title: LocalizedStringResource = "Show"
    func perform() async throws -> some IntentResult & ShowsSnippetIntent { .result(snippetIntent: Card(key: "one")) }
}

@main struct Tests {
    @MainActor static func main() async throws {
        // Beacons
        let id = UUID(), one = CLBeaconIdentityConstraint(uuid: id, major: 1, minor: 2)
        same(one, CLBeaconIdentityConstraint(uuid: id, major: 1, minor: 2), "same beacons"); check(one != CLBeaconIdentityConstraint(uuid: id, major: 1), "any minor is another")
        let region = CLBeaconRegion(beaconIdentityConstraint: one, identifier: "shop")
        same(region.major, 1, "major"); same(region.minor, 2, "minor"); same(region.beaconIdentityConstraint, one, "back again")
        same(CLBeaconRegion(beaconIdentityConstraint: .init(uuid: id), identifier: "all").beaconIdentityConstraint, .init(uuid: id), "without numbers")

        // Text in another script
        same("Ελλάδα".applyingTransform(.toLatin, reverse: false), "Elláda", "Greek"); same("café"[...].applyingTransform(.stripDiacritics, reverse: false), "cafe", "part of a text")

        // Files by their name
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("tracks-\(UUID())"); defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in ["a.gpx", "b.gpx", "c.txt"] { try Data("x".utf8).write(to: folder.appendingPathComponent(name)) }
        let query = NSMetadataQuery(); check(!query.start(), "needs a predicate")
        query.predicate = NSPredicate(format: "%K LIKE '*.gpx'", NSMetadataItemFSNameKey); query.searchScopes = [folder]
        let finished = NotificationCenter.default.notifications(named: .NSMetadataQueryDidFinishGathering, object: query).makeAsyncIterator()
        check(query.start(), "starts"); check(query.isGathering, "gathers")
        var iterator = finished; _ = await iterator.next()
        same(Set((0..<query.resultCount).compactMap { query.value(ofAttribute: NSMetadataItemFSNameKey, forResultAt: $0) as? String }), ["a.gpx", "b.gpx"], "found")

        // Vision for Swift
        let filter = CIFilter(name: "CIQRCodeGenerator")!; filter.setValue(Data("tapsim".utf8), forKey: "inputMessage")
        let code = filter.outputImage!.transformed(by: CGAffineTransform(scaleX: 8, y: 8)), white = CIImage(color: .white).cropped(to: code.extent.insetBy(dx: -40, dy: -40))
        let picture = CIContext().createCGImage(code.composited(over: white), from: white.extent)!
        let codes = try await DetectBarcodesRequest().perform(on: picture)
        same(codes.map(\.payloadString), ["tapsim"], "a QR code"); check(codes.first.map { $0.boundingBox.width > 0.3 && $0.boundingBox.width < 1 } ?? false, "its place")
        let (texts, again) = try await ImageRequestHandler(picture).perform(RecognizeTextRequest(), DetectBarcodesRequest())
        same(texts.count, 0, "text isn't read"); same(again.count, 1, "two requests at once")
        do { _ = try await DetectBarcodesRequest().perform(on: Data("no".utf8)); check(false, "not a picture") } catch { check(error is VisionError, "not a picture") }
        same(NormalizedRect(x: 0.25, y: 0, width: 0.5, height: 0.25).toImageCoordinates(CGSize(width: 100, height: 200), origin: .upperLeft), CGRect(x: 25, y: 150, width: 50, height: 50), "in pixels")

        // Intents
        same(try await Nearby().values(for: 2).map(\.id), ["0", "1"], "values")
        same(((try await Show().perform()) as? IntentResultContainer<Never, Never, Card, IntentDialog>)?.snippetIntent.flatMap { ($0 as? Card)?.key }, "one", "a card")
        let activity = NSUserActivity(activityType: "stop"); check(activity.appEntityIdentifier == nil, "none yet")
        activity.appEntityIdentifier = EntityIdentifier(for: Stop.self, identifier: "7"); same(activity.appEntityIdentifier?.identifier, "7", "the entity"); activity.appEntityIdentifier = nil; check(activity.appEntityIdentifier == nil, "gone")

        // A report's launch times, of which there are none
        let launch = MXAppLaunchMetric().histogrammedTimeToFirstDraw; same(launch.totalBucketCount, 0, "no launches"); check(launch.bucketEnumerator.nextObject() as? MXHistogramBucket<UnitDuration> == nil, "nothing to go through")

        // An announcement
        var said = AttributedString("Tracking"); said.accessibilitySpeechAnnouncementPriority = .high; same(said.accessibilitySpeechAnnouncementPriority, .high, "priority")
        AccessibilityNotification.Announcement(said).post(); same(AccessibilityNotification._lastPosted as? String, "Tracking", "said")

        // A speed whose number and unit are marked, in the order of the language
        let speed = Measurement(value: 5, unit: UnitSpeed.metersPerSecond).formatted(Measurement<UnitSpeed>.FormatStyle(width: .abbreviated, locale: Locale(identifier: "en_GB"), usage: .asProvided).attributed)
        func part(_ kind: AttributeScopes.FoundationAttributes.MeasurementAttribute.Component) -> String { speed.runs.filter { $0.measurement == kind }.map { String(speed[$0.range].characters) }.joined() }
        same(part(.value), "5", "the number"); same(part(.unit), "m/s", "the unit")

        // Errors, queues and clocks
        let inner = NSError(domain: "inner", code: 2), outer = NSError(domain: "outer", code: 1, userInfo: [NSUnderlyingErrorKey: inner])
        same(outer.underlyingErrors.map { ($0 as NSError).domain }, ["inner"], "what an error came from"); check(inner.underlyingErrors.isEmpty, "nothing")
        let queue = DispatchQueue(label: "tiles"), key = DispatchSpecificKey<Int>(); queue.setSpecific(key: key, value: 3)
        same(await Task.detached(executorPreference: queue) { DispatchQueue.getSpecific(key: key) }.value, 3, "a task on a queue")
        check(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) > 0, "a clock")

        // CloudKit
        same(["a", "b"].map(CKRecord.ID.init(recordName:)).map(\.recordName), ["a", "b"], "names of records")
        let near = CKLocationSortDescriptor(key: "place", relativeLocation: CLLocation(latitude: 1, longitude: 2)), search = CKQuery(recordType: "Hike", predicate: NSPredicate(value: true)); search.sortDescriptors = [near]
        same((search.sortDescriptors?.first as? CKLocationSortDescriptor)?.relativeLocation.coordinate.longitude, 2, "nearest first"); same(near.key, "place", "its key")
        same(near.compare(["place": CLLocation(latitude: 1, longitude: 2.1)], to: ["place": CLLocation(latitude: 5, longitude: 2)]), .orderedAscending, "the nearer first")
        check(OldShow.deprecation.replacedBy == Show.self, "an intent's successor")
        finish("Map apps")
    }
}
