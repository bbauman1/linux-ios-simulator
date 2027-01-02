import CoreNFC
import CryptoTokenKit
import Foundation

@MainActor final class Hearer: NSObject, @preconcurrency NFCNDEFReaderSessionDelegate {
  var log: [String] = [], messages: [NFCNDEFMessage] = []
  func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) { log.append("active") }
  func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs found: [NFCNDEFMessage]) { log.append("found"); messages += found }
  func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: any Error) { log.append("over \((error as! NFCReaderError).code.rawValue)") }
}
@MainActor final class Hand: NSObject, @preconcurrency NFCTagReaderSessionDelegate {
  var log: [String] = [], tag: NFCTag?
  func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) { log.append("active") }
  func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) { log.append("found"); tag = tags.first }
  func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: any Error) { log.append("over \((error as! NFCReaderError).code.rawValue)") }
}
@main struct NFCTests {
  @MainActor static func wait(_ until: () -> Bool) async { for _ in 0..<100 where !until() { try? await Task.sleep(nanoseconds: 20_000_000) } }
  @MainActor static func main() async throws {
    // Messages. The bytes are the well-known example of the NFC Forum's rules
    let link = NFCNDEFPayload.wellKnownTypeURIPayload(string: "https://www.example.com/a")!, words = NFCNDEFPayload.wellKnownTypeTextPayload(string: "Grüße", locale: Locale(identifier: "de_DE"))!
    same([UInt8](NFCNDEFMessage(records: [link])._bytes), [0xd1, 1, 14, 0x55, 2] + Array("example.com/a".utf8), "bytes of an address"); same(NFCNDEFMessage(records: [link]).length, 18, "length")
    same(link.wellKnownTypeURIPayload()?.absoluteString, "https://www.example.com/a", "address"); same(words.wellKnownTypeTextPayload().0, "Grüße", "words"); same(words.wellKnownTypeTextPayload().1?.identifier(.bcp47), "de-DE", "language"); check(words.wellKnownTypeURIPayload() == nil && link.wellKnownTypeTextPayload().0 == nil, "not mixed up")
    same(NFCNDEFPayload.wellKnownTypeURIPayload(string: "my.example.com/x")?.payload.first, 0, "no known start"); same(NFCNDEFPayload.wellKnownTypeURIPayload(url: URL(string: "tel:123")!)?.payload.first, 5, "phone number")
    let big = NFCNDEFPayload(format: .media, type: Data("a/b".utf8), identifier: Data("id".utf8), payload: Data(repeating: 7, count: 700)), cut = NFCNDEFPayload(format: .nfcExternal, type: Data("x.com:y".utf8), identifier: Data(), payload: Data((0..<100).map { $0 }), chunkSize: 30)
    let all = NFCNDEFMessage(records: [link, big, cut, words]), back = NFCNDEFMessage(data: all._bytes)!; same(back.records.count, 4, "records"); check(back.isEqual(all), "the same after writing and reading, long and in chunks")
    check(NFCNDEFMessage(data: Data([1, 2, 3])) == nil && NFCNDEFMessage(data: all._bytes.dropLast()) == nil, "not a message")
    // A phone without a reader
    if ProcessInfo.processInfo.environment["SIM_NFC"] == nil {
      check(!NFCNDEFReaderSession.readingAvailable, "no reader"); let ear = Hearer(), session = NFCNDEFReaderSession(delegate: ear, queue: nil, invalidateAfterFirstRead: true); session.begin(); await wait { !ear.log.isEmpty }; same(ear.log, ["over 1"], "it says so")
      finish("NFC without a reader"); return
    }
    let ear = Hearer(), session = NFCNDEFReaderSession(delegate: ear, queue: nil, invalidateAfterFirstRead: true); check(NFCNDEFReaderSession.readingAvailable, "a reader")
    session.begin(); check(session.isReady, "ready"); await wait { ear.log.count == 3 }; same(ear.log, ["active", "found", "over 204"], "reads once and ends"); check(!session.isReady, "over"); same(ear.messages.first?.records.first?.wellKnownTypeURIPayload()?.absoluteString, "https://example.com/tag", "what SIM_NFC says")
    // Tags
    let hand = Hand(), tags = NFCTagReaderSession(pollingOption: [.iso14443], delegate: hand)!; tags.begin(); await wait { hand.tag != nil }; same(hand.log, ["active", "found"], "found")
    guard case .miFare(let tag)? = hand.tag else { check(false, "a sticker"); finish("NFC") }
    same(tag.mifareFamily, .ultralight, "family"); same(tag.identifier.count, 7, "identifier")
    do { _ = try await tag.readNDEF(); check(false, "not connected yet") } catch { same((error as? NFCReaderError)?.code, .readerTransceiveErrorTagNotConnected, "not connected yet") }
    try await tags.connect(to: hand.tag!); let (status, room) = try await tag.queryNDEFStatus(); same(status, .readWrite, "may be written"); check(room > 800, "room")
    try await tag.writeNDEF(NFCNDEFMessage(records: [words])); let read = try await tag.readNDEF(); same(read.records.first?.wellKnownTypeTextPayload().0, "Grüße", "written and read")
    do { try await tag.writeNDEF(NFCNDEFMessage(records: [NFCNDEFPayload(format: .media, type: Data(), identifier: Data(), payload: Data(count: 2000))])); check(false, "too much") } catch { same((error as? NFCReaderError)?.code, .ndefReaderSessionErrorTagSizeTooSmall, "too much") }
    let raw = try await tag.sendMiFareCommand(commandPacket: Data([0x30, 3])); same([UInt8](raw.prefix(4)), [0xe1, 0x10, 111, 0], "what kind of tag, in its memory"); same(raw[4], 3, "then the message"); let ack = try await tag.sendMiFareCommand(commandPacket: Data([0xa2, 40, 1, 2, 3, 4])); same([UInt8](ack), [10], "a page written")
    let page = try await tag.sendMiFareCommand(commandPacket: Data([0x3a, 40, 40])); same([UInt8](page), [1, 2, 3, 4], "and read"); do { _ = try await tag.sendMiFareCommand(commandPacket: Data([0x99])); check(false, "unknown") } catch { check(true, "unknown") }
    try await tag.writeLock(); let (locked, _) = try await tag.queryNDEFStatus(); same(locked, .readOnly, "locked"); do { try await tag.writeNDEF(read); check(false, "read only") } catch { same((error as? NFCReaderError)?.code, .ndefReaderSessionErrorTagNotWritable, "read only") }
    hand.log = []; tags.restartPolling(); await wait { !hand.log.isEmpty }; same(hand.log, ["found"], "again"); hand.log = []; tags.invalidate(); await wait { !hand.log.isEmpty }; same(hand.log, ["over 200"], "ended by the app"); check(!tag.isAvailable, "gone")
    // What a passport sends are records, which need no reader
    let inner = TKBERTLVRecord(tag: 0x86, value: Data(repeating: 7, count: 200)), outer = TKBERTLVRecord(tag: 0x7f49, records: [TKBERTLVRecord(tag: 6, value: Data([1, 2])), inner])
    same([UInt8](outer.data.prefix(10)), [0x7f, 0x49, 0x81, 207, 6, 2, 1, 2, 0x86, 0x81], "a tag of two bytes, a long length")
    let found = TKBERTLVRecord(from: outer.data + [9]); same(found?.tag, 0x7f49, "tag"); same(found?.data, outer.data, "ends where its length says")
    same(TKBERTLVRecord.sequenceOfRecords(from: found?.value ?? Data())?.map(\.tag), [6, 0x86], "what is inside"); same(TKBERTLVRecord.sequenceOfRecords(from: found?.value.dropFirst(4) ?? Data())?.first?.value, inner.value, "from a part of other data")
    check(TKBERTLVRecord(from: Data([4, 3, 1, 2])) == nil && TKBERTLVRecord(from: Data([0x1f, 0x81])) == nil && TKBERTLVRecord.sequenceOfRecords(from: Data([4, 1, 1, 4])) == nil, "cut off")
    same(TKSimpleTLVRecord(from: TKSimpleTLVRecord(tag: 5, value: Data(count: 300)).data)?.value.count, 300, "the simple kind"); same(TKCompactTLVRecord(from: Data([0x31, 0x80]))?.tag, 3, "the compact kind")
    finish("NFC")
  }
}
