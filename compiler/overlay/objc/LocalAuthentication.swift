// Objective-C reads the error from a pointer that Swift's method doesn't take.
extension LAContext {
  @objc(canEvaluatePolicy:error:) public dynamic func _canEvaluatePolicy(_ policy: LAPolicy, _ error: NSErrorPointer) -> Bool {
    var problem: NSError?
    let can = canEvaluatePolicy(policy, error: &problem)
    if let problem { error?.pointee = problem }
    return can
  }
}
