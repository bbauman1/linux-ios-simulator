import FoundationAdditions
import FoundationModels
@_spi(IntentsUI) import Intents

@Generable struct Trip {
  @Generable enum Kind { case city, beach }
  @Generable struct Stop { let name: String; var nights: Int }
  @Guide(description: "Where to", .count(5)) let places: [String]
  @Guide(description: "A name") var title: String
  @Guide(.range(1...5)) var stars: Int
  @Guide(.anyOf(["a", "b"])) var letter: String
  let stops: [Stop], kind: Kind, note: String?
}

@main struct Tests {
  static func main() async throws {
    let handle = INPersonHandle(value: "+1555", type: .phoneNumber, label: .mobile)
    var name = PersonNameComponents(); name.givenName = "Ada"; name.familyName = "Lovelace"
    let sender = INPerson(personHandle: handle, nameComponents: name, displayName: nil, image: INImage(imageData: Data([1])), contactIdentifier: nil, customIdentifier: "7")
    same(sender.displayName, "Ada Lovelace", "name"); same(INPerson(personHandle: handle, nameComponents: nil, displayName: nil, image: nil, contactIdentifier: nil, customIdentifier: nil).displayName, "+1555", "no name")
    let intent = INSendMessageIntent(recipients: nil, outgoingMessageType: .outgoingMessageText, content: "Hi", speakableGroupName: INSpeakableString(spokenPhrase: "Friends"), conversationIdentifier: "c", serviceName: nil, sender: sender, attachments: nil)
    let image = INImage(named: "a"); intent.setImage(image, forParameterNamed: \.speakableGroupName)
    check(intent.image(forParameterNamed: \.speakableGroupName) === image && intent.image(forParameterNamed: \.sender) == nil, "its picture")
    let interaction = INInteraction(intent: intent, response: nil); interaction.direction = .incoming; interaction.groupIdentifier = "g"; try await interaction.donate(); try await INInteraction.deleteAll()
    let activity = NSUserActivity(activityType: "open"); activity.suggestedInvocationPhrase = "Open it"; same(activity.suggestedInvocationPhrase, "Open it", "phrase"); activity.suggestedInvocationPhrase = nil; same(activity.suggestedInvocationPhrase, nil, "none")
    check(INShortcut(userActivity: activity).userActivity === activity && INShortcut(intent: intent)?.intent === intent, "shortcuts")
    let one = INVoiceShortcut("Go", INShortcut(userActivity: activity)); INVoiceShortcutCenter.shared.change(adding: one, removing: nil)
    same(try await INVoiceShortcutCenter.shared.allVoiceShortcuts().map(\.invocationPhrase), ["Go"], "added")

    let model = SystemLanguageModel.default
    same(model.availability, .unavailable(.deviceNotEligible), "no model")
    let session = LanguageModelSession(instructions: "Be brief"); same(session.transcript.count, 1, "instructions")
    do { _ = try await session.respond(to: "Hello"); check(false, "answered") } catch LanguageModelSession.GenerationError.assetsUnavailable(let context) { check(!context.debugDescription.isEmpty, "why") }
    do { for try await part in session.streamResponse(to: Prompt("Hello"), options: GenerationOptions(sampling: .greedy)) { _ = part.content }; check(false, "streamed") } catch { check(error is LanguageModelSession.GenerationError, "stream") }
    do { let list: [String] = try await session.respond(generating: [String].self) { "Three names"; if true { "short" } }.content; check(list.isEmpty, "list") } catch { check(error is LanguageModelSession.GenerationError, "typed") }
    do { _ = try await session.respond(to: "A trip", generating: Trip.self).content.stops.first?.nights; check(false, "a trip") } catch { check(error is LanguageModelSession.GenerationError, "own type") }
    var part = Trip.PartiallyGenerated(); part.title = "Rome"; part.stops = [Trip.Stop.PartiallyGenerated(name: "Forum")]; check(part.places == nil && part.stops?.first?.nights == nil && part.note == nil, "unfinished")
    same(Trip(places: [], title: "", stars: 1, letter: "a", stops: [], kind: .beach, note: nil).stars, 1, "whole")
    finish("Intents and language model")
  }
}
