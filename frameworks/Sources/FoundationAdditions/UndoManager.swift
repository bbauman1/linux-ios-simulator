import Foundation

/// Keeps what to undo and to redo, in groups.
@preconcurrency @MainActor
open class UndoManager: NSObject {
  public nonisolated static let closeGroupingRunLoopOrdering = 350_000

  private final class Group {
    enum Step { case action(target: () -> AnyObject?, run: () -> Void); case group(Group) }
    var steps: [Step] = []
    var name = "", discardable = false
    func perform() { for step in steps.reversed() { switch step { case .action(_, let run): run(); case .group(let group): group.perform() } } }
    /// Drops the actions whose target is `target`, or is gone.
    func drop(_ target: AnyObject) {
      steps.removeAll { step in
        switch step {
        case .action(let owner, _): let owner = owner(); return owner == nil || owner === target
        case .group(let group): group.drop(target); return group.steps.isEmpty
        }
      }
    }
  }
  private var undoStack: [Group] = [], redoStack: [Group] = [], open: [Group] = []
  private var disabled = 0, closesAtEndOfEvent = false

  public nonisolated override init() { super.init() }

  open var groupsByEvent = true
  open var levelsOfUndo = 0 { didSet { trim() } }
  open var runLoopModes: [RunLoop.Mode] = [.default]
  open private(set) var isUndoing = false
  open private(set) var isRedoing = false
  open var groupingLevel: Int { open.count }
  open var isUndoRegistrationEnabled: Bool { disabled == 0 }
  open func disableUndoRegistration() { disabled += 1 }
  open func enableUndoRegistration() {
    precondition(disabled > 0, "enableUndoRegistration was called more often than disableUndoRegistration")
    disabled -= 1
  }

  // MARK: Groups
  open func beginUndoGrouping() {
    if !isUndoing, !isRedoing { post(.NSUndoManagerCheckpoint) }
    if groupsByEvent, open.isEmpty { openEventGroup() }
    open.append(Group())
    post(.NSUndoManagerDidOpenUndoGroup)
  }
  open func endUndoGrouping() {
    precondition(!open.isEmpty, "endUndoGrouping was called without beginUndoGrouping")
    if !isUndoing, !isRedoing { post(.NSUndoManagerCheckpoint); post(.NSUndoManagerWillCloseUndoGroup) }
    let group = open.removeLast()
    if let outer = open.last {
      if !group.steps.isEmpty { outer.steps.append(.group(group)) }
      if outer.name.isEmpty { outer.name = group.name }
    } else {
      // Like Apple's, this keeps a group with nothing in it.
      if isUndoing { redoStack.append(group) } else { undoStack.append(group); trim() }
    }
    if !isUndoing, !isRedoing { post(.NSUndoManagerDidCloseUndoGroup) }
  }
  private func openEventGroup() {
    open.append(Group())
    guard !closesAtEndOfEvent else { return }
    closesAtEndOfEvent = true
    RunLoop.main.perform { MainActor.assumeIsolated { self.closeEventGroup() } }
  }
  private func closeEventGroup() {
    closesAtEndOfEvent = false
    if groupsByEvent, open.count == 1, !isUndoing, !isRedoing { endUndoGrouping() }
  }
  private func trim() { if levelsOfUndo > 0, undoStack.count > levelsOfUndo { undoStack.removeFirst(undoStack.count - levelsOfUndo) } }

  // MARK: Registering
  open func registerUndo<Target: AnyObject>(withTarget target: Target, handler: @escaping @MainActor (Target) -> Void) {
    __registerUndoWithTarget(target) { handler($0 as! Target) }
  }
  /// The method behind `registerUndo(withTarget:handler:)`, for subclasses that look at every registration.
  open func __registerUndoWithTarget(_ target: Any, handler: @escaping @MainActor (Any) -> Void) {
    let target = target as AnyObject
    guard disabled == 0 else { return }
    if open.isEmpty {
      precondition(groupsByEvent, "registerUndo needs an open undo group")
      openEventGroup()
    }
    if !isUndoing, !isRedoing, !redoStack.isEmpty { redoStack.removeAll() }
    // The manager does not keep its targets alive.
    open.last!.steps.append(.action(target: { [weak target] in target }, run: { [weak target] in if let target { handler(target) } }))
  }
  /// Apple's answer stands in for the target and records the call made on it. Swift can't do that without Objective-C, so a call on
  /// this one is not recorded.
  open func prepare(withInvocationTarget target: Any) -> Any { NSObject() }
  open func removeAllActions() { undoStack.removeAll(); redoStack.removeAll(); open.removeAll(); disabled = 0 }
  open func removeAllActions(withTarget target: Any) {
    let target = target as AnyObject
    for group in undoStack + redoStack + open { group.drop(target) }
    undoStack.removeAll { $0.steps.isEmpty }; redoStack.removeAll { $0.steps.isEmpty }
  }

  // MARK: Undoing
  /// How many groups can be undone and redone
  open var undoCount: Int { undoStack.count + (open.contains { !$0.steps.isEmpty } ? 1 : 0) }
  open var redoCount: Int { redoStack.count }
  open var canUndo: Bool { !undoStack.isEmpty || open.contains { !$0.steps.isEmpty } }
  /// Clients can hand in what they held back first. One that asks while it is being told, as for its Redo button, isn't told again.
  open var canRedo: Bool {
    if !isAsking { isAsking = true; defer { isAsking = false }; post(.NSUndoManagerCheckpoint) }
    return !redoStack.isEmpty
  }
  private var isAsking = false
  open func undo() {
    post(.NSUndoManagerCheckpoint)  // Core Data registers what changed so far, which can open a group
    if open.count == 1, groupsByEvent { endUndoGrouping() }
    precondition(open.isEmpty, "undo was called with an undo group still open")
    undoNestedGroup()
  }
  open func undoNestedGroup() {
    post(.NSUndoManagerCheckpoint)
    let group: Group
    if let last = open.last {
      // Inside a group: the latest finished group within it.
      guard case .group(let inner)? = last.steps.last else { return }
      last.steps.removeLast(); group = inner
    } else { guard let last = undoStack.popLast() else { return }; group = last }
    post(.NSUndoManagerWillUndoChange)
    isUndoing = true
    replay(group)
    isUndoing = false
    post(.NSUndoManagerDidUndoChange)
  }
  open func redo() {
    post(.NSUndoManagerCheckpoint)
    precondition(open.allSatisfy { $0.steps.isEmpty }, "redo was called with an undo group still open")
    guard let group = redoStack.popLast() else { return }
    post(.NSUndoManagerWillRedoChange)
    isRedoing = true
    replay(group)
    isRedoing = false
    post(.NSUndoManagerDidRedoChange)
  }
  /// What the actions register while they run becomes the opposite of the group.
  private func replay(_ group: Group) {
    let outer = open
    let opposite = Group()
    opposite.name = group.name; opposite.discardable = group.discardable
    open = [opposite]
    group.perform()
    while open.count > 1 { endUndoGrouping() }
    endUndoGrouping()
    open = outer
  }

  // MARK: Names
  open func setActionName(_ name: String) { (open.last ?? undoStack.last)?.name = name }
  open var undoActionName: String { (open.last { !$0.name.isEmpty } ?? undoStack.last)?.name ?? "" }
  open var redoActionName: String { redoStack.last?.name ?? "" }
  open var undoMenuItemTitle: String { undoMenuTitle(forUndoActionName: undoActionName) }
  open var redoMenuItemTitle: String { redoMenuTitle(forUndoActionName: redoActionName) }
  open func undoMenuTitle(forUndoActionName name: String) -> String { name.isEmpty ? "Undo" : "Undo \(name)" }
  open func redoMenuTitle(forUndoActionName name: String) -> String { name.isEmpty ? "Redo" : "Redo \(name)" }
  /// Changes that may be lost when a document closes, such as scrolling.
  open func setActionIsDiscardable(_ discardable: Bool) { (open.last ?? undoStack.last)?.discardable = discardable }
  open var undoActionIsDiscardable: Bool { (open.last ?? undoStack.last)?.discardable ?? false }
  open var redoActionIsDiscardable: Bool { redoStack.last?.discardable ?? false }

  private func post(_ name: Notification.Name) { NotificationCenter.default.post(name: name, object: self) }
}
extension Notification.Name {
  public static let NSSystemClockDidChange = Self("NSSystemClockDidChangeNotification")  // Foundation has NSCalendarDayChanged
  public static let NSUndoManagerCheckpoint = Self("NSUndoManagerCheckpointNotification")
  public static let NSUndoManagerWillUndoChange = Self("NSUndoManagerWillUndoChangeNotification")
  public static let NSUndoManagerDidUndoChange = Self("NSUndoManagerDidUndoChangeNotification")
  public static let NSUndoManagerWillRedoChange = Self("NSUndoManagerWillRedoChangeNotification")
  public static let NSUndoManagerDidRedoChange = Self("NSUndoManagerDidRedoChangeNotification")
  public static let NSUndoManagerDidOpenUndoGroup = Self("NSUndoManagerDidOpenUndoGroupNotification")
  public static let NSUndoManagerWillCloseUndoGroup = Self("NSUndoManagerWillCloseUndoGroupNotification")
  public static let NSUndoManagerDidCloseUndoGroup = Self("NSUndoManagerDidCloseUndoGroupNotification")
}
