/// The parts of a person's name. Objective-C has the class NSPersonNameComponents for it.
public struct PersonNameComponents: Hashable, Codable, Sendable {
  public var namePrefix, givenName, middleName, familyName, nameSuffix, nickname: String?
  /// A list, because a value can't contain another of its own type
  private var phonetic: [PersonNameComponents] = []
  public var phoneticRepresentation: PersonNameComponents? { get { phonetic.first } set { phonetic = newValue.map { [$0] } ?? [] } }
  public init() {}
  public init(namePrefix: String? = nil, givenName: String? = nil, middleName: String? = nil, familyName: String? = nil, nameSuffix: String? = nil, nickname: String? = nil,
              phoneticRepresentation: PersonNameComponents? = nil) {
    self.namePrefix = namePrefix; self.givenName = givenName; self.middleName = middleName; self.familyName = familyName; self.nameSuffix = nameSuffix; self.nickname = nickname
    self.phoneticRepresentation = phoneticRepresentation
  }
  private enum CodingKeys: String, CodingKey { case namePrefix, givenName, middleName, familyName, nameSuffix, nickname, phoneticRepresentation }
  public init(from decoder: any Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    func text(_ key: CodingKeys) throws -> String? { try c.decodeIfPresent(String.self, forKey: key) }
    self.init(namePrefix: try text(.namePrefix), givenName: try text(.givenName), middleName: try text(.middleName), familyName: try text(.familyName), nameSuffix: try text(.nameSuffix),
              nickname: try text(.nickname), phoneticRepresentation: try c.decodeIfPresent(PersonNameComponents.self, forKey: .phoneticRepresentation))
  }
  public func encode(to encoder: any Encoder) throws {
    var c = encoder.container(keyedBy: CodingKeys.self)
    try c.encodeIfPresent(namePrefix, forKey: .namePrefix); try c.encodeIfPresent(givenName, forKey: .givenName); try c.encodeIfPresent(middleName, forKey: .middleName)
    try c.encodeIfPresent(familyName, forKey: .familyName); try c.encodeIfPresent(nameSuffix, forKey: .nameSuffix); try c.encodeIfPresent(nickname, forKey: .nickname)
    try c.encodeIfPresent(phoneticRepresentation, forKey: .phoneticRepresentation)
  }
}
extension PersonNameComponents: _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSPersonNameComponents {
    let o = NSPersonNameComponents()
    o.namePrefix = namePrefix; o.givenName = givenName; o.middleName = middleName; o.familyName = familyName; o.nameSuffix = nameSuffix; o.nickname = nickname
    o.phoneticRepresentation = phoneticRepresentation?._bridgeToObjectiveC()
    return o
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ o: NSPersonNameComponents?) -> Self {
    guard let o else { return Self() }
    return Self(namePrefix: o.namePrefix, givenName: o.givenName, middleName: o.middleName, familyName: o.familyName, nameSuffix: o.nameSuffix, nickname: o.nickname,
                phoneticRepresentation: o.phoneticRepresentation.map { _unconditionallyBridgeFromObjectiveC($0) })
  }
  public static func _forceBridgeFromObjectiveC(_ o: NSPersonNameComponents, result: inout Self?) { result = _unconditionallyBridgeFromObjectiveC(o) }
  public static func _conditionallyBridgeFromObjectiveC(_ o: NSPersonNameComponents, result: inout Self?) -> Bool { _forceBridgeFromObjectiveC(o, result: &result); return true }
}
extension NSPersonNameComponents: _HasCustomAnyHashableRepresentation {
  public func _toCustomAnyHashable() -> AnyHashable? { AnyHashable(PersonNameComponents._unconditionallyBridgeFromObjectiveC(self)) }
}
