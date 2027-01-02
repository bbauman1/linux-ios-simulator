// Undo, and documents that read and write files. Swift apps use the undo manager and file wrappers of Swift's
// Foundation, so UIDocument is written here again. uikit/ has the one for Objective-C.
import Foundation
import FoundationAdditions
import SimObjC

@MainActor private var _undoManagers: [UnsafeMutableRawPointer: UndoManager] = [:]
@MainActor private var _undoAsked: Set<UnsafeMutableRawPointer> = []
@MainActor private var _undoTargets: [UnsafeMutableRawPointer: NSObject] = [:]
@MainActor private var _typedInto: Set<ObjectIdentifier> = []
extension UIResponder {
    /// Up the responder chain to the window, which has one. A view that answers with the manager of a text view inside it
    /// gets that text view's own, as the question would go round in circles.
    @MainActor static func _undoManager(of r: UIResponder) -> UndoManager? {
        guard r is UIWindow else {
            let object = r._o
            if !_undoAsked.insert(object).inserted {
                if let box = so_attached(object) { return Unmanaged<UndoManager>.fromOpaque(so_box_context(box)).takeUnretainedValue() }
                let own = UndoManager()
                so_attach(object, so_box(Unmanaged.passRetained(own).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() })
                return own
            }
            defer { _undoAsked.remove(object) }
            return r.next?.undoManager
        }
        if let m = _undoManagers[r._o] { return m }
        let m = UndoManager()
        _undoManagers[r._o] = m
        return m
    }
}
private final class _UndoBlock: @unchecked Sendable {
    let p: _P
    init(_ p: _P) { self.p = so_copy(p)! }
    deinit { so_release(p) }
    func run() { unsafeBitCast(p.load(fromByteOffset: 16, as: _P.self), to: (@convention(c) (_P) -> Void).self)(p) }
}
/// Text fields and text views, which are written in Objective-C, reach the app's undo manager through this.
@MainActor func _useSwiftUndo() {
    let step: @convention(c) (_P, _P, Int, _P?, _P?) -> UInt8 = { o, _, step, name, run in
        guard let r = _wrap(o) as? UIResponder else { return 0 }
        nonisolated(unsafe) let responder = r, object = o
        let block = run.map { _UndoBlock($0) }, title = name.map { _string($0) } ?? ""
        return MainActor.assumeIsolated {
            guard let m = responder.undoManager else { return 0 }
            switch step {
            case 0:
                // The Swift object of a text view may be gone soon, so another object stands for it.
                let target = _undoTargets[object] ?? NSObject()
                _undoTargets[object] = target
                _typedInto.insert(ObjectIdentifier(m))
                m.registerUndo(withTarget: target) { _ in block?.run() }
                if !m.isUndoing, !m.isRedoing { m.setActionName(title) }
            case 1: if let target = _undoTargets.removeValue(forKey: object) { m.removeAllActions(withTarget: target) }
            case 2: guard m.canUndo else { return 0 }; m.undo()
            default: guard m.canRedo else { return 0 }; m.redo()
            }
            return 1
        }
    }
    so_add_method(so_class("UIResponder")!, so_sel("simUndo:name:run:"), unsafeBitCast(step, to: _P.self), "C@:q@@", nil)
    // The keyboard keeps its own undo and redo keys up to date, for which it asks after each step. That sends a checkpoint,
    // and apps with buttons of their own wait for it.
    for name in [Notification.Name.NSUndoManagerDidUndoChange, .NSUndoManagerDidRedoChange] {
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { note in
            nonisolated(unsafe) let m = note.object as? UndoManager
            DispatchQueue.main.async { MainActor.assumeIsolated { if let m, _typedInto.contains(ObjectIdentifier(m)) { _ = m.canRedo } } }
        }
    }
}

@preconcurrency @MainActor
open class UIDocument: NSObject, NSFilePresenter {
    public enum ChangeKind: Int, Sendable { case done, undone, redone, cleared }
    public enum SaveOperation: Int, Sendable { case forCreating, forOverwriting }
    public struct State: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let normal: State = [], closed = State(rawValue: 1), inConflict = State(rawValue: 2), savingError = State(rawValue: 4)
        public static let editingDisabled = State(rawValue: 8), progressAvailable = State(rawValue: 16)
    }
    public nonisolated static let stateChangedNotification = Notification.Name("UIDocumentStateChangedNotification")

    public private(set) var fileURL: URL { didSet { let url = fileURL; placeLock.withLock { place = url } } }
    private nonisolated(unsafe) var place: URL?
    private nonisolated let placeLock = NSLock()
    open var fileModificationDate: Date?
    public private(set) var documentState: State = .closed {
        didSet { if documentState != oldValue { NotificationCenter.default.post(name: Self.stateChangedNotification, object: self) } }
    }
    public var progress: Progress? { nil }  // files are never fetched from elsewhere
    private let files = DispatchQueue(label: "UIDocument File Access")
    /// Every state that undo and redo can reach, by number, which of them is current, and which the file has.
    private var states = [0], at = 0, saved = 0, made = 0, waits = 0
    private nonisolated(unsafe) var watching: [any NSObjectProtocol] = [], leaving: [any NSObjectProtocol] = []

    public init(fileURL url: URL) {
        (fileURL, place) = (url, url)
        super.init()
        leaving = [UIApplication.willResignActiveNotification, UIApplication.didEnterBackgroundNotification, UIApplication.willTerminateNotification].map {
            NotificationCenter.default.addObserver(forName: $0, object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.saveIfNeeded() } }
        }
    }
    deinit { for w in watching + leaving { NotificationCenter.default.removeObserver(w) } }

    open var localizedName: String { fileURL.deletingPathExtension().lastPathComponent }
    open var fileType: String? { _fileType(fileURL.pathExtension, false) }
    open var savingFileType: String? { fileType }
    open func fileNameExtension(forType type: String?, saveOperation: SaveOperation) -> String {
        type == fileType ? fileURL.pathExtension : type.flatMap { _fileType($0, true) } ?? fileURL.pathExtension
    }

    // MARK: Changes
    private var ownUndo: UndoManager?
    open var undoManager: UndoManager! {
        get { if ownUndo == nil { watch(UndoManager()) }; return ownUndo }
        set { watch(newValue) }
    }
    private func watch(_ m: UndoManager?) {
        for w in watching { NotificationCenter.default.removeObserver(w) }
        ownUndo = m
        guard let m else { watching = []; return }
        let kinds: [(Notification.Name, ChangeKind)] = [(.NSUndoManagerDidCloseUndoGroup, .done), (.NSUndoManagerDidUndoChange, .undone), (.NSUndoManagerDidRedoChange, .redone)]
        watching = kinds.map { name, kind in
            NotificationCenter.default.addObserver(forName: name, object: m, queue: nil) { [weak self, weak m] _ in
                MainActor.assumeIsolated { if kind != .done || m?.groupingLevel == 0 { self?.updateChangeCount(kind) } }
            }
        }
    }
    open var hasUnsavedChanges: Bool { states[at] != saved }
    private func markSaved() { saved = states[at]; _endTypingSteps() }
    /// The file has another name or place now.
    /// As a file presenter, which only tells of changes that go through a file coordinator of this app.
    open nonisolated var presentedItemURL: URL? { placeLock.withLock { place } }
    open nonisolated var presentedItemOperationQueue: OperationQueue { .main }
    open nonisolated func presentedItemDidChange() {}
    open nonisolated func presentedSubitemDidChange(at url: URL) {}
    open nonisolated func savePresentedItemChanges(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { completionHandler(nil) }
    open nonisolated func accommodatePresentedItemDeletion(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { completionHandler(nil) }
    open nonisolated func presentedItemDidMove(to newURL: URL) {
        let move: @MainActor @Sendable () -> Void = { self.fileURL = newURL }
        if Thread.isMainThread { MainActor.assumeIsolated(move) } else { DispatchQueue.main.sync(execute: move) }
    }
    open func updateChangeCount(_ change: ChangeKind) {
        func new() -> Int { made += 1; return made }
        switch change {
        case .cleared: markSaved()
        case .undone: if at > 0 { at -= 1 } else { states.insert(new(), at: 0) }
        case .redone:
            at += 1
            if at == states.count { states.append(new()) }
        case .done:  // what was undone can't come back
            states.removeSubrange((at + 1)...)
            states.append(new())
            at += 1
        }
        if hasUnsavedChanges { saveSoon() }
    }
    open func changeCountToken(for saveOperation: SaveOperation) -> Any { states[at] }
    open func updateChangeCount(withToken token: Any, for saveOperation: SaveOperation) {
        if let state = token as? Int { saved = state }
        if hasUnsavedChanges { saveSoon() }
    }
    // The delay is from memory.
    private func saveSoon() {
        waits += 1
        let turn = waits
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in if let self, self.waits == turn { self.saveIfNeeded() } }
    }
    private func saveIfNeeded() { if !documentState.contains(.closed), hasUnsavedChanges { autosave(completionHandler: nil) } }
    open func disableEditing() {}
    open func enableEditing() {}

    // MARK: Reading
    open func load(fromContents contents: Any, ofType typeName: String?) throws {}
    open func contents(forType typeName: String) throws -> Any { throw CocoaError(.featureUnsupported) }
    public nonisolated func performAsynchronousFileAccess(_ block: @escaping @Sendable () -> Void) { files.async(execute: block) }
    /// Runs in the background; the contents are loaded on the main thread.
    open nonisolated func read(from url: URL) throws {
        var folder = ObjCBool(false)
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &folder) else { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: url.path, NSURLErrorKey: url]) }
        nonisolated(unsafe) let contents: Any = folder.boolValue ? try FileWrapper(url: url) as Any : try Data(contentsOf: url) as Any
        let date = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
        let load: @MainActor @Sendable () throws -> Void = { try self.load(fromContents: contents, ofType: self.fileType); self.fileModificationDate = date }
        if Thread.isMainThread { try MainActor.assumeIsolated(load) } else { try DispatchQueue.main.sync(execute: load) }
    }
    private func read(_ url: URL, _ done: @escaping @MainActor @Sendable (Bool) -> Void) {
        performAsynchronousFileAccess {
            let result = Result { try self.read(from: url) }
            DispatchQueue.main.async {
                if case .failure(let error) = result { self.handleError(error, userInteractionPermitted: true); done(false) } else { done(true) }
            }
        }
    }
    @preconcurrency open func open(completionHandler: (@Sendable (Bool) -> Void)? = nil) {
        read(fileURL) { ok in
            if ok { self.markSaved(); self.ownUndo?.removeAllActions(); self.documentState = .normal }
            completionHandler?(ok)
        }
    }
    @discardableResult public func open() async -> Bool { await withCheckedContinuation { c in open { c.resume(returning: $0) } } }
    @preconcurrency open func revert(toContentsOf url: URL, completionHandler: (@Sendable (Bool) -> Void)? = nil) {
        disableEditing()
        documentState.insert(.editingDisabled)
        read(url) { ok in
            if ok { self.markSaved(); self.ownUndo?.removeAllActions() }
            self.documentState.remove(.editingDisabled)
            self.enableEditing()
            completionHandler?(ok)
        }
    }
    @discardableResult public func revert(toContentsOf url: URL) async -> Bool { await withCheckedContinuation { c in revert(toContentsOf: url) { c.resume(returning: $0) } } }

    // MARK: Writing
    open func fileAttributesToWrite(to url: URL, for saveOperation: SaveOperation) throws -> [AnyHashable: Any] { [:] }
    open nonisolated func writeContents(_ contents: Any, to url: URL, for saveOperation: SaveOperation, originalContentsURL: URL?) throws {
        if let data = contents as? Data { try data.write(to: url, options: .atomic) }
        else if let folder = contents as? FileWrapper { try folder.write(to: url, options: .atomic, originalContentsURL: originalContentsURL) }
        else { throw CocoaError(.fileWriteUnknown, userInfo: [NSURLErrorKey: url]) }
    }
    open nonisolated func writeContents(_ contents: Any, andAttributes attributes: [AnyHashable: Any]? = nil, safelyTo url: URL, for saveOperation: SaveOperation) throws {
        try writeContents(contents, to: url, for: saveOperation, originalContentsURL: FileManager.default.fileExists(atPath: url.path) ? url : nil)
        let known = Dictionary((attributes ?? [:]).compactMap { k, v in (k as? FileAttributeKey).map { ($0, v) } }) { a, _ in a }
        if !known.isEmpty { try? FileManager.default.setAttributes(known, ofItemAtPath: url.path) }
    }
    @preconcurrency open func save(to url: URL, for saveOperation: SaveOperation, completionHandler: (@Sendable (Bool) -> Void)? = nil) {
        nonisolated(unsafe) let made = Result { (try contents(forType: savingFileType ?? "public.data"), try fileAttributesToWrite(to: url, for: saveOperation)) }
        nonisolated(unsafe) let token = changeCountToken(for: saveOperation)
        _endTypingSteps()
        performAsynchronousFileAccess {
            let result = Result {
                let (contents, attributes) = try made.get()
                try self.writeContents(contents, andAttributes: attributes, safelyTo: url, for: saveOperation)
                return (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
            }
            DispatchQueue.main.async {
                switch result {
                case .success(let date):
                    self.fileURL = url
                    self.fileModificationDate = date
                    self.updateChangeCount(withToken: token, for: saveOperation)
                    self.documentState.subtract(saveOperation == .forCreating ? [.savingError, .closed] : .savingError)
                    completionHandler?(true)
                case .failure(let error):
                    self.documentState.insert(.savingError)
                    self.handleError(error, userInteractionPermitted: true)
                    completionHandler?(false)
                }
            }
        }
    }
    @discardableResult public func save(to url: URL, for saveOperation: SaveOperation) async -> Bool { await withCheckedContinuation { c in save(to: url, for: saveOperation) { c.resume(returning: $0) } } }
    @preconcurrency open func autosave(completionHandler: (@Sendable (Bool) -> Void)? = nil) {
        guard hasUnsavedChanges else { DispatchQueue.main.async { completionHandler?(true) }; return }
        save(to: fileURL, for: .forOverwriting, completionHandler: completionHandler)
    }
    @discardableResult public func autosave() async -> Bool { await withCheckedContinuation { c in autosave { c.resume(returning: $0) } } }
    @preconcurrency open func close(completionHandler: (@Sendable (Bool) -> Void)? = nil) {
        autosave { ok in
            if ok { self.documentState.insert(.closed) }
            completionHandler?(ok)
        }
    }
    @discardableResult public func close() async -> Bool { await withCheckedContinuation { c in close { c.resume(returning: $0) } } }

    // MARK: Errors
    open func handleError(_ error: Error, userInteractionPermitted: Bool) {
        NSLog("UIDocument: %@", "\(error)")
        finishedHandlingError(error, recovered: false)
    }
    open func finishedHandlingError(_ error: Error, recovered: Bool) {}
    open func userInteractionNoLongerPermitted(forError error: Error) {}
}
/// What is typed after this is an undo step, and so a change, of its own.
private func _endTypingSteps() { unsafeBitCast(_symbol("SIMEndTypingSteps")!, to: (@convention(c) () -> Void).self)() }
/// The type of a file name's extension, or the extension of a type.
private func _fileType(_ key: String, _ back: Bool) -> String? {
    unsafeBitCast(_symbol("SIMFileType")!, to: (@convention(c) (_P, UInt8) -> _P?).self)(_ns(key), back ? 1 : 0).map { _string($0) }
}
