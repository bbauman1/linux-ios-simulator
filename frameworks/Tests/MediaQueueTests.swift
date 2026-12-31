import CoreMedia

@main struct MediaQueueTests {
  static func buffer(_ at: Double, _ length: Double = 1, bytes: Int = 10) -> CMSampleBuffer {
    try! CMSampleBuffer(dataBuffer: CMBlockBuffer(copying: Data(count: bytes)), formatDescription: nil, numSamples: 1, sampleTimings: [.init(duration: CMTime(seconds: length, preferredTimescale: 100), presentationTimeStamp: CMTime(seconds: at, preferredTimescale: 100), decodeTimeStamp: .invalid)], sampleSizes: [bytes])
  }
  static func code(_ body: () throws -> Void) -> Int { do { try body(); return 0 } catch { return (error as NSError).code } }

  static func main() throws {
    let queue = try CMBufferQueue(capacity: 3, handlers: .outputPTSSortedSampleBuffers); same(queue.isEmpty, true, "empty"); check(queue.dequeue() == nil && queue.head == nil && !queue.firstPresentationTimeStamp.isValid && !queue.isAtEndOfData, "nothing"); same(queue.duration, .zero, "no time")
    nonisolated(unsafe) var calls: [String] = []
    let full = try queue.installTrigger(condition: .whenBufferCountBecomesGreaterThan(1)) { _ in calls.append("two") }, low = try queue.installTrigger(condition: .whenDurationBecomesLessThan(CMTime(value: 2, timescale: 1))) { _ in calls.append("low") }
    _ = try queue.installTrigger(condition: .whenEndOfDataReached) { _ in calls.append("end") }; _ = try queue.installTrigger(condition: .whenReset) { _ in calls.append("reset") }; same(queue.testTrigger(low), true, "true already"); same(calls, [], "but it hasn't become so")
    for t in [3.0, 1, 2] { try queue.enqueue(buffer(t, t)) }; same(queue.buffers.map { ($0 as! CMSampleBuffer).presentationTimeStamp.seconds }, [1, 2, 3], "sorted by time"); same(calls, ["two"], "two in it")
    same(queue.bufferCount, 3, "three"); same(queue.duration.seconds, 6, "lengths together"); same(queue.totalSize, 30, "bytes"); same(queue.minPresentationTimeStamp.seconds, 1, "first time"); same(queue.maxPresentationTimeStamp.seconds, 3, "last time"); same(queue.endPresentationTimeStamp.seconds, 6, "end")
    same(code { try queue.enqueue(buffer(9)) }, -12764, "full"); try queue.markEndOfData(); same(code { try queue.enqueue(buffer(9)) }, -12763, "closed"); same(queue.containsEndOfData, true, "will end"); same(queue.isAtEndOfData, false, "not yet")
    same((queue.dequeue() as! CMSampleBuffer?)?.presentationTimeStamp.seconds, 1, "the first comes out"); same(calls, ["two"], "five seconds left"); _ = queue.dequeue(); _ = queue.dequeue(); same(calls, ["two", "low", "end"], "low, then at the end"); same(queue.isAtEndOfData, true, "over")
    try queue.reset(); same(calls.last, "reset", "reset"); same(queue.containsEndOfData, false, "open again"); try queue.removeTrigger(full); same(code { try queue.removeTrigger(full) }, -12768, "gone already"); same(code { _ = try queue.installTrigger(condition: .whenDurationBecomesLessThan(.invalid)) }, -12765, "no time")
    queue.setValidationHandler { _, one in if (one as! CMSampleBuffer).duration.seconds > 5 { throw CMBufferQueue.Error.invalidBuffer } }; same(code { try queue.enqueue(buffer(1, 6)) }, -12769, "refused"); same(queue.isEmpty, true, "and not kept")

    // In C, for things of the app's own
    final class Thing { let time: Int64; var ready: Bool; init(_ time: Int64, _ ready: Bool) { self.time = time; self.ready = ready } }
    var calls2 = CMBufferCallbacks(version: 0, refcon: nil, getDecodeTimeStamp: nil, getPresentationTimeStamp: { a, _ in CMTime(value: (a as! Thing).time, timescale: 1) }, getDuration: { _, _ in CMTime(value: 1, timescale: 1) }, isDataReady: { a, _ in (a as! Thing).ready }, compare: nil, dataBecameReadyNotification: nil, getSize: nil)
    var made: CMBufferQueue?; same(CMBufferQueueCreate(allocator: nil, capacity: 0, callbacks: &calls2, queueOut: &made), 0, "in C"); let own = made!, thing = Thing(5, false); same(CMBufferQueueEnqueue(own, buffer: thing), 0, "in"); same(CMBufferQueueEnqueue(own, buffer: Thing(2, true)), 0, "unsorted")
    check(CMBufferQueueDequeueIfDataReady(own) == nil, "not ready"); same(CMBufferQueueGetFirstPresentationTimeStamp(own).value, 5, "first"); same(CMBufferQueueGetMinPresentationTimeStamp(own).value, 2, "earliest"); thing.ready = true; check(CMBufferQueueDequeueIfDataReady(own) === thing, "ready"); same(CMBufferQueueGetBufferCount(own), 1, "one left")
    for h in [CMBufferQueueGetCallbacksForUnsortedSampleBuffers(), CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS()] { same(h.pointee.getDuration(buffer(1, 4), nil).seconds, 4, "what it knows of samples") }

    let ring = try CMSimpleQueue(capacity: 2), memory = UnsafeMutableRawPointer.allocate(byteCount: 3, alignment: 1); defer { memory.deallocate() }
    for round in 0..<3 { try ring.enqueue(memory); try ring.enqueue(memory + 1); same(code { try ring.enqueue(memory + 2) }, -12773, "full \(round)"); same(ring.fullness, 1, "all of it"); same(ring.head, UnsafeRawPointer(memory), "head"); same(ring.dequeue(), UnsafeRawPointer(memory), "first"); same(ring.dequeue(), UnsafeRawPointer(memory + 1), "second"); check(ring.dequeue() == nil, "none") }

    // Notes on single samples
    var frame = buffer(0); same(frame.sampleAttachments.count, 1, "one sample"); check(frame.sampleAttachments[0][.notSync] == nil, "no note"); frame.sampleAttachments[0][.notSync] = true; same(frame.sampleAttachments[0][.notSync] as? Bool, true, "kept")
    let list = CMSampleBufferGetSampleAttachmentsArray(frame, createIfNecessary: false)!; same(((list[0] as! NSDictionary)[kCMSampleAttachmentKey_NotSync as String] as? NSNumber)?.boolValue, true, "the same in C"); frame.sampleAttachments[0][.notSync] = nil; check(frame.sampleAttachments[0][.notSync] == nil, "taken away"); _ = frame
    same(frame.dataReadiness, .ready, "ready"); try frame.setDataReadiness(.failed(-5)); same(frame.dataReadiness, .failed(-5), "failed"); same(CMSampleBufferDataIsReady(frame), false, "in C too")

    // What a format says
    var format: CMFormatDescription?; let atoms: NSDictionary = ["avcC": Data([1, 2])]
    same(CMVideoFormatDescriptionCreate(allocator: nil, codecType: kCMVideoCodecType_H264, width: 640, height: 360, extensions: [kCMFormatDescriptionExtension_TransferFunction as String: kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG as String, kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms as String: atoms] as NSDictionary, formatDescriptionOut: &format), 0, "format")
    same(format!.extensions[kCMFormatDescriptionExtension_TransferFunction] as? String, kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG as String, "as text"); same((format!.extensions[kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms] as? NSDictionary)?["avcC"] as? Data, Data([1, 2]), "atoms")
    check(format!.extensions[kCMFormatDescriptionExtension_YCbCrMatrix] == nil, "nothing about the matrix"); same(format!.extensions.count, 2, "two"); same(format!.extensions[.init(rawValue: kCMFormatDescriptionExtension_TransferFunction)]?.propertyListRepresentation as? String, kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG as String, "by key")
    finish("Media queues")
  }
}
