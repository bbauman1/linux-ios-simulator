import FoundationAdditions
@_spi(IntentsUI) import Intents
import CoreLocation
import Foundation

final class Player: NSObject, INPlayMediaIntentHandling {   // written with callbacks
  func handle(intent: INPlayMediaIntent, completion: @escaping (INPlayMediaIntentResponse) -> Void) { completion(INPlayMediaIntentResponse(code: intent.mediaItems?.isEmpty == false ? .handleInApp : .failureNoUnplayedContent, userActivity: nil)) }
  func resolveMediaItems(for intent: INPlayMediaIntent, with completion: @escaping ([INPlayMediaMediaItemResolutionResult]) -> Void) {
    completion(INPlayMediaMediaItemResolutionResult.successes(with: [INMediaItem(identifier: intent.mediaSearch?.mediaName, title: "Found", type: .song, artwork: nil)]))
  }
}
final class AsyncPlayer: NSObject, INPlayMediaIntentHandling {   // and with async functions
  func handle(intent: INPlayMediaIntent) async -> INPlayMediaIntentResponse { INPlayMediaIntentResponse(code: .success, userActivity: NSUserActivity(activityType: "played")) }
}
final class Payer: NSObject, INRequestPaymentIntentHandling {
  func handle(intent: INRequestPaymentIntent) async -> INRequestPaymentIntentResponse { INRequestPaymentIntentResponse(code: .success, userActivity: nil) }
}
class AppIntent: INIntent, @unchecked Sendable { var plain = 1 }

@main struct Main {
  static func saved<T: NSObject & NSCoding>(_ object: T) -> T? { (try? NSKeyedArchiver.archivedData(withRootObject: object, requiringSecureCoding: true)).flatMap { try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData($0) } as? T }
  static func main() async throws {
    if CommandLine.arguments.contains("again") {   // A second run of the app.
      let all = try await INVoiceShortcutCenter.shared.allVoiceShortcuts()
      let play = all.first?.shortcut.intent as? INPlayMediaIntent, page = all.last?.shortcut.userActivity
      print(all.map(\.invocationPhrase).joined(separator: ","), play?.mediaItems?.first?.title ?? "-", play?.playbackSpeed ?? 0, page?.activityType ?? "-", page?.userInfo?["id"] as? Int ?? 0, page?.suggestedInvocationPhrase ?? "-"); return
    }
    let song = INMediaItem(identifier: "s1", title: "Song", type: .song, artwork: INImage(imageData: Data([1, 2, 3])), artist: "Band")
    let play = INPlayMediaIntent(mediaItems: [song], playShuffled: true, playbackRepeatMode: .all, playbackSpeed: 1.5)
    play.suggestedInvocationPhrase = "Play my song"
    check(play.mediaItems == [song] && play.mediaContainer == nil && play.playShuffled == true && play.resumePlayback == nil && play.playbackRepeatMode == .all && play.playbackQueueLocation == .unknown, "an intent keeps what it is made with")
    let other = play.copy() as! INPlayMediaIntent
    check(other == play && other !== play, "a copy is equal"); other.suggestedInvocationPhrase = "Else"; check(other != play, "until it changes"); check(play.suggestedInvocationPhrase == "Play my song", "and leaves the first alone")
    let back = saved(play)
    check(back?.mediaItems?.first?.title == "Song" && back?.mediaItems?.first?.type == .song && back?.mediaItems?.first?.artwork != nil, "saved items come back")
    check(back?.playbackRepeatMode == .all && back?.playbackSpeed == 1.5 && back?.playShuffled == true && back?.suggestedInvocationPhrase == "Play my song", "saved settings come back")
    check(back == play, "a saved intent equals the first")

    var name = PersonNameComponents(); name.givenName = "Ada"; name.familyName = "Lovelace"
    let person = INPerson(personHandle: INPersonHandle(value: "ada@example.com", type: .emailAddress, label: .home), nameComponents: name, displayName: nil, image: nil, contactIdentifier: nil, customIdentifier: "7", relationship: .sister)
    check(person.displayName == "Ada Lovelace", "a name from its parts: \(person.displayName)"); check(person.relationship == .sister && person.personHandle?.label == .home, "people keep their handles")
    let again = saved(person); check(again?.nameComponents == name && again?.personHandle?.type == .emailAddress && again?.relationship == .sister && again == person, "a saved person")
    let message = INSendMessageIntent(recipients: [person], outgoingMessageType: .outgoingMessageText, content: "Hi", speakableGroupName: INSpeakableString(spokenPhrase: "Friends"), conversationIdentifier: "c", serviceName: nil, sender: person, attachments: nil)
    message.setImage(INImage(named: "face"), forParameterNamed: \INSendMessageIntent.speakableGroupName)
    check(message.image(forParameterNamed: \.speakableGroupName) != nil && message.image(forParameterNamed: \.sender) == nil && message.keyImage() != nil, "pictures of parameters")
    check(saved(message)?.image(forParameterNamed: \INSendMessageIntent.speakableGroupName) == INImage(named: "face"), "are saved too")
    let interaction = INInteraction(intent: message, response: nil), key = INParameter(keyPath: \INSendMessageIntent.recipients)
    check(key?.parameterKeyPath == "recipients", "the name of a key path: \(key?.parameterKeyPath ?? "none")"); check((key.flatMap { interaction.parameterValue(for: $0) } as? [INPerson])?.first == person, "a parameter's value")
    let inner = INParameter(for: INSendMessageIntent.self, keyPath: "recipients.customIdentifier"); inner.setIndex(0, forSubKeyPath: "recipients"); check(interaction.parameterValue(for: inner) as? String == "7", "and one inside a list")

    // Data types that a property list doesn't know
    let range = INDateComponentsRange(start: DateComponents(year: 2026, month: 12, day: 30), end: nil), workout = INStartWorkoutIntent()
    check(saved(range)?.startDateComponents == DateComponents(year: 2026, month: 12, day: 30), "date components"); check(saved(workout) != nil, "an empty intent")
    let money = INCurrencyAmount(amount: NSDecimalNumber(string: "12.34"), currencyCode: "EUR"); check(saved(money)?.amount == NSDecimalNumber(string: "12.34") && saved(money)?.currencyCode == "EUR", "money")
    check(INPriceRange(firstPrice: 9, secondPrice: 3, currencyCode: "USD").minimumPrice == 3, "a range of prices is in order")
    let status = INRideStatus(); status.phase = .confirmed; status.estimatedPickupDate = Date(timeIntervalSince1970: 1000); check(saved(status)?.phase == .confirmed && saved(status)?.estimatedPickupDate == Date(timeIntervalSince1970: 1000), "a ride")
    let car = INCar(carIdentifier: "1", displayName: "Car", year: nil, make: nil, model: nil, color: nil, headUnit: nil, supportedChargingConnectors: [.ccs1, .tesla]); car.setMaximumPower(Measurement(value: 11, unit: .kilowatts), for: .ccs1)
    check(saved(car)?.supportedChargingConnectors == [.ccs1, .tesla] && saved(car)?.maximumPower(for: .ccs1)?.value == 11000, "a car")
    let guest = INRestaurantGuest(nameComponents: name, phoneNumber: "1", emailAddress: nil); check(guest.nameComponents == name && guest.phoneNumber == "1", "a guest is a person")
    let trip = INTrainReservation(itemReference: INSpeakableString(spokenPhrase: "Train"), reservationNumber: "R", bookingTime: nil, reservationStatus: .confirmed, reservationHolderName: "Ada", actions: nil, url: nil, reservedSeat: nil, trainTrip: INTrainTrip())
    check(trip.reservationNumber == "R" && trip.reservationStatus == .confirmed && (trip as INReservation).itemReference.spokenPhrase == "Train", "a reservation")
    let mine = AppIntent(); check(mine.plain == 1 && mine.copy() is AppIntent, "an app's own intent")
    let things = INObjectCollection(items: [INObject(identifier: "a", display: "A"), INObject(identifier: "b", display: "B", subtitle: "s", image: nil)]); check(things.allItems.map(\.displayString) == ["A", "B"] && things.sections.count == 1, "collections")

    // Handlers
    play.mediaSearch = INMediaSearch(mediaType: .song, sortOrder: .best, mediaName: "Wanted", artistName: nil, albumName: nil, genreNames: nil, moodNames: nil, releaseDate: nil, reference: .unknown, mediaIdentifier: nil)
    let old: any INPlayMediaIntentHandling = Player(), new: any INPlayMediaIntentHandling = AsyncPlayer()
    let answer = await old.handle(intent: play), found = await old.resolveMediaItems(for: play), _ = await old.resolvePlayShuffled(for: play), ready = await old.confirm(intent: play)
    check(answer.code == .handleInApp, "await a handler with callbacks"); check(found.count == 1, "its items"); check(ready.code == .ready, "what it leaves out")
    check(INInteraction(intent: play, response: answer).intentHandlingStatus == .deferredToApplication, "the state of an interaction")
    let code = await withCheckedContinuation { done in new.handle(intent: play) { @Sendable in done.resume(returning: ($0.code, $0.userActivity?.activityType)) } }
    check(code == (.success, "played"), "call an async handler with a callback")
    let payer: any INRequestPaymentIntentHandling = Payer(); let paid = await payer.handle(intent: INRequestPaymentIntent(payer: person, currencyAmount: nil, note: nil)); check(paid.code == .success, "a handler with two kinds of answers")

    // Donations and shortcuts
    try await interaction.donate(); interaction.groupIdentifier = "g"; try await interaction.donate()
    let file = URL.libraryDirectory.appending(path: "Intents/donations.plist"); func count() -> Int { ((try? PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil)) as? [Any])?.count ?? -1 }
    check(count() == 1, "donating twice keeps one"); try await INInteraction.delete(with: "g"); check(count() == 0, "deleting a group")
    let page = NSUserActivity(activityType: "com.example.page"); page.userInfo = ["id": 5]; page.suggestedInvocationPhrase = "Open page"
    let center = INVoiceShortcutCenter.shared, first = INVoiceShortcut("Play it", INShortcut(intent: play)!)
    for one in try await center.allVoiceShortcuts() { center.change(adding: nil, removing: one) }
    center.change(adding: first, removing: nil); center.change(adding: INVoiceShortcut("Open", INShortcut(userActivity: page)), removing: nil)
    let same = try await center.voiceShortcut(with: first.identifier); check(same == first, "a shortcut by its identifier")
    do { _ = try await center.voiceShortcut(with: UUID()); check(false, "no such shortcut") } catch { check((error as? INIntentError)?.code == .voiceShortcutGetFailed, "no such shortcut: \(error)") }
    let run = Process(), pipe = Pipe(); run.executableURL = URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath(); run.arguments = ["again"]; run.standardOutput = pipe; try run.run(); run.waitUntilExit()
    let said = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    check(said == "Play it,Open Song 1.5 com.example.page 5 Open page", "shortcuts in the next run: \(said)")
    for one in try await center.allVoiceShortcuts() { center.change(adding: nil, removing: one) }

    setenv("SIM_SIRI", "authorized", 1); setenv("SIM_FOCUS", "on", 1)
    check(INPreferences.siriAuthorizationStatus().rawValue >= 0, "a status"); let focus = await INFocusStatusCenter.default.requestAuthorization(); check(focus == .authorized && INFocusStatusCenter.default.focusStatus.isFocused == true, "a Focus")
    finish("Siri")
  }
}
