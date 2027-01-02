import Foundation
import Observation

/// Scanning an object with the camera and the depth sensor, which the simulator doesn't have either. Starting a session fails, and
/// whoever follows its updates hears so.
@MainActor public final class ObjectCaptureSession: Observable, Identifiable {
  public nonisolated static var isSupported: Bool { false }
  private let registrar = ObservationRegistrar()
  private var values = Values(), listeners: [UUID: (Values) -> Void] = [:]
  struct Values {
    var state = CaptureState.initializing, feedback: Set<Feedback> = [], tracking = Tracking.notAvailable, isPaused = false, canRequest = false, shots = 0, completedPass = false
    var configuration = Configuration(), isAuto = true, haptics = true, images = 0
  }
  public nonisolated init() {}
  private func read<T>(_ name: KeyPath<ObjectCaptureSession, T>, _ value: KeyPath<Values, T>) -> T { registrar.access(self, keyPath: name); return values[keyPath: value] }
  private func write<T>(_ name: KeyPath<ObjectCaptureSession, T>, _ value: WritableKeyPath<Values, T>, _ new: T) {
    registrar.withMutation(of: self, keyPath: name) { values[keyPath: value] = new }
    listeners.values.forEach { $0(values) }
  }

  public var state: CaptureState { read(\.state, \.state) }
  public var feedback: Set<Feedback> { read(\.feedback, \.feedback) }
  public var cameraTracking: Tracking { read(\.cameraTracking, \.tracking) }
  public var isPaused: Bool { read(\.isPaused, \.isPaused) }
  public var canRequestImageCapture: Bool { read(\.canRequestImageCapture, \.canRequest) }
  public var numberOfShotsTaken: Int { read(\.numberOfShotsTaken, \.shots) }
  public var userCompletedScanPass: Bool { read(\.userCompletedScanPass, \.completedPass) }
  public var configuration: Configuration { read(\.configuration, \.configuration) }
  public var maximumNumberOfInputImages: Int { read(\.maximumNumberOfInputImages, \.images) }
  public var isAutoCaptureEnabled: Bool { get { read(\.isAutoCaptureEnabled, \.isAuto) } set { write(\.isAutoCaptureEnabled, \.isAuto, newValue) } }
  public var shouldPlayHaptics: Bool { get { read(\.shouldPlayHaptics, \.haptics) } set { write(\.shouldPlayHaptics, \.haptics, newValue) } }

  public func start(imagesDirectory: URL, configuration: Configuration = Configuration()) {
    write(\.configuration, \.configuration, configuration)
    write(\.state, \.state, .failed(Error.sensorFailed))
  }
  public func cancel() { if case .failed = state { return }; write(\.state, \.state, .failed(Error.cancelled)) }
  public func finish() {}
  public func pause() { write(\.isPaused, \.isPaused, true) }
  public func resume() { write(\.isPaused, \.isPaused, false) }
  public func requestImageCapture() {}
  public func startCapturing() {}
  @discardableResult public func startDetecting() -> Bool { false }
  @discardableResult public func resetDetection() -> Bool { false }
  public func beginNewScanPass() {}
  public func beginNewScanPassAfterFlip() {}

  private func updates<T: Equatable & Sendable>(_ value: KeyPath<Values, T>) -> Updates<T> {
    let id = UUID(), (stream, more) = AsyncStream.makeStream(of: T.self)
    var last = values[keyPath: value]
    listeners[id] = { all in let new = all[keyPath: value]; if new != last { last = new; more.yield(new) } }
    more.onTermination = { [weak self] _ in Task { @MainActor in self?.listeners[id] = nil } }
    return Updates(stream: stream)
  }
  public var stateUpdates: Updates<CaptureState> { updates(\.state) }
  public var feedbackUpdates: Updates<Set<Feedback>> { updates(\.feedback) }
  public var cameraTrackingUpdates: Updates<Tracking> { updates(\.tracking) }
  public var isPausedUpdates: Updates<Bool> { updates(\.isPaused) }
  public var canRequestImageCaptureUpdates: Updates<Bool> { updates(\.canRequest) }
  public var numberOfShotsTakenUpdates: Updates<Int> { updates(\.shots) }
  public var userCompletedScanPassUpdates: Updates<Bool> { updates(\.completedPass) }

  /// The changes of one property, from when it is asked for
  public struct Updates<Element: Sendable>: AsyncSequence, Sendable {
    let stream: AsyncStream<Element>
    public struct Iterator: AsyncIteratorProtocol {
      var inner: AsyncStream<Element>.Iterator
      public mutating func next() async -> Element? { await inner.next() }
      public mutating func next(isolation actor: isolated (any Actor)?) async -> Element? { await inner.next(isolation: actor) }
    }
    public func makeAsyncIterator() -> Iterator { Iterator(inner: stream.makeAsyncIterator()) }
  }
  public enum CaptureState: Sendable, Equatable {
    case initializing, ready, detecting, capturing, finishing, completed, failed(any Swift.Error)
    public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  }
}
