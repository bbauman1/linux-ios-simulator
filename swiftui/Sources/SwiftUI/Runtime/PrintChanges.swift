extension View {
    /// Says in the log that the view's body runs. Apple's version also names the properties that changed, which isn't known here.
    public static func _printChanges() { print("\(Self.self): body runs.") }
    public static func _logChanges() { _printChanges() }
}
