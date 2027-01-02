import Foundation

open class GKState: NSObject {
    public fileprivate(set) weak var stateMachine: GKStateMachine?
    open func isValidNextState(_ stateClass: AnyClass) -> Bool { true }
    open func didEnter(from previousState: GKState?) {}
    open func update(deltaTime seconds: TimeInterval) {}
    open func willExit(to nextState: GKState) {}
}

open class GKStateMachine: NSObject {
    public private(set) var currentState: GKState?
    private let states: [ObjectIdentifier: GKState]

    public init(states: [GKState]) {
        self.states = Dictionary(states.map { (ObjectIdentifier(type(of: $0)), $0) }) { $1 }
        super.init()
        for state in states { state.stateMachine = self }
    }
    open func state<T: GKState>(forClass stateClass: T.Type) -> T? { states[ObjectIdentifier(stateClass)] as? T }
    /// The same for a class that is only known while the app runs
    func _state(_ stateClass: AnyClass) -> GKState? { states[ObjectIdentifier(stateClass)] }
    open func canEnterState(_ stateClass: AnyClass) -> Bool { states[ObjectIdentifier(stateClass)] != nil && currentState?.isValidNextState(stateClass) ?? true }
    @discardableResult
    open func enter(_ stateClass: AnyClass) -> Bool {
        guard canEnterState(stateClass), let next = states[ObjectIdentifier(stateClass)] else { return false }
        let previous = currentState
        previous?.willExit(to: next)
        currentState = next
        next.didEnter(from: previous)
        return true
    }
    open func update(deltaTime seconds: TimeInterval) { currentState?.update(deltaTime: seconds) }
}
