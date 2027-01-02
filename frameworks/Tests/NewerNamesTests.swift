import AppIntents
import CoreMotion
import CoreTransferable
import HealthKit
import UniformTypeIdentifiers
import UserNotifications
import _LinkPresentationCore
import _UserNotifications_AppIntents

// Names that open source apps use and that were missing

struct Letter: AppEntity {
  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Letter"
  static let defaultQuery = Letters()
  var id: String
  var displayRepresentation: DisplayRepresentation { "\(id)" }
}
struct Letters: EntityQuery { func entities(for identifiers: [String]) async throws -> [Letter] { identifiers.map { Letter(id: $0) } } }
struct Send: AppIntent {
  static let title: LocalizedStringResource = "Send"
  @Parameter(supportedContentTypes: [.image]) var pictures: [IntentFile]
  @Parameter(supportedContentTypes: [.pdf]) var paper: IntentFile?
  func perform() async throws -> some IntentResult { .result() }
}

@main struct Tests {
  static func main() async throws {
    let send = Send(); same(send.$pictures.supportedContentTypes, [.image], "a parameter without a title"); same(send.paper == nil, true, "an optional one")
    let person = IntentPerson(identifier: .unknown, name: .displayName("Ada"), handle: nil); same(person.isMe, false, "nobody is me by default"); same(person.aliases.isEmpty, true, "no aliases")

    let note = UNMutableNotificationContent(); note.appEntityIdentifiers = [EntityIdentifier(for: Letter(id: "a"))]
    same(((note.copy() as! UNNotificationContent).mutableCopy() as! UNMutableNotificationContent).appEntityIdentifiers.map(\.identifier), ["a"], "what a notification is about")

    CMHeadphoneMotionManager().startDeviceMotionUpdates(to: .main) { _, _ in }

    // A link's metadata as a value
    var link = LinkMetadata(url: URL(string: "https://host.test/a")!); link.title = "A page"; link.setMedia("words", for: .image)
    same(link.containsMedia(.image, exportableAs: String.self), true, "words in it"); same(link.containsMedia(.icon, exportableAs: String.self), false, "no icon")
    same(try await link.media(.image, as: String.self), "words", "the words"); same(try await link.media(.video, as: String.self), nil, "no film")
    for _ in 0..<100 { if try JSONEncoder().encode(link).count > 130 { break }; try await Task.sleep(for: .milliseconds(20)) }
    let again = try JSONDecoder().decode(LinkMetadata.self, from: JSONEncoder().encode(link)); same(again.title, "A page", "stored"); same(try await again.media(.image, as: String.self), "words", "with its words")
    let old = LPLinkMetadata(); same(LinkMetadata(old) == nil, true, "nothing without an address"); let other = LPLinkMetadata(); other.url = URL(fileURLWithPath: "/x/y"); other.title = "t"; same(LinkMetadata(other)?.title, "t", "from the older class")
    let file = try await LinkMetadata(fetching: URL(fileURLWithPath: "/x/page.html")); same(file.title, "page.html", "fetched")
    finish("Newer names")
  }
}
