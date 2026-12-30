#if !SIM_OBJC_RUNTIME // Our compiler's standard library has the real one.
/// Where an Objective-C method leaves an object for its caller.
public struct AutoreleasingUnsafeMutablePointer<Pointee> {
  private let address: UnsafeMutablePointer<Pointee>
  public init(_ address: UnsafeMutablePointer<Pointee>) { self.address = address }
  public init?(_ address: UnsafeMutablePointer<Pointee>?) { guard let address else { return nil }; self.address = address }
  public var pointee: Pointee { get { address.pointee } nonmutating set { address.pointee = newValue } }
}
#endif
