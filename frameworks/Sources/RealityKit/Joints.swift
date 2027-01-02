import SceneKit

// Bones and facial shapes of a mesh, and what an entity does with them.

// MARK: What a mesh knows
extension MeshResource {
  /// Joints, each before those that hang from it
  public struct Skeleton: Identifiable, @unchecked Sendable {
    public struct Joint: @unchecked Sendable {
      public var name: String, parentIndex: Int?, inverseBindPoseMatrix: simd_float4x4, restPoseTransform: Transform
      public init(name: String, parentIndex: Int?, inverseBindPoseMatrix: simd_float4x4, restPoseTransform: Transform) { self.name = name; self.parentIndex = parentIndex; self.inverseBindPoseMatrix = inverseBindPoseMatrix; self.restPoseTransform = restPoseTransform }
    }
    public let id: String
    public var joints: [Joint]
    public init(id: String, joints: [Joint]) { self.id = id; self.joints = joints }
    /// Without parents, a joint named "root/hips" hangs from "root". Without a pose of their own, joints rest as the model was made.
    public init?(id: String, jointNames names: [String], inverseBindPoseMatrices bind: [simd_float4x4], restPoseTransforms rest: [Transform]? = nil, parentIndices: [Int?]? = nil) {
      guard names.count == bind.count, rest?.count ?? names.count == names.count, parentIndices?.count ?? names.count == names.count, Set(names).count == names.count else { return nil }
      let place = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })
      let parents = parentIndices ?? names.map { name in var up = name; while let cut = up.lastIndex(of: "/") { up = String(up[..<cut]); if let i = place[up] { return i } }; return nil }
      guard parents.enumerated().allSatisfy({ ($1 ?? -1) < $0 }) else { return nil }
      self.init(id: id, joints: names.indices.map { i in Joint(name: names[i], parentIndex: parents[i], inverseBindPoseMatrix: bind[i], restPoseTransform: rest?[i] ?? Transform(matrix: (parents[i].map { bind[$0] } ?? matrix_identity_float4x4) * bind[i].inverse)) })
    }
  }
  /// For each vertex, one after the other, the joints that pull it
  public struct JointInfluences: @unchecked Sendable {
    public var influences: MeshBuffers.JointInfluences, influencesPerVertex: Int
    public init(influences: MeshBuffers.JointInfluences, influencesPerVertex: Int) { self.influences = influences; self.influencesPerVertex = influencesPerVertex }
  }
  /// What the picture needs of them: at most four joints for each vertex
  struct Skin { var skeletons: [Skeleton], bones: [SIMD4<UInt16>], weights: [SIMD4<Float>]; var joints: [Skeleton.Joint] { if skeletons.count == 1 { return skeletons[0].joints }; var all: [Skeleton.Joint] = []; for s in skeletons { let from = all.count; all += s.joints.map { var j = $0; j.parentIndex = j.parentIndex.map { $0 + from }; return j } }; return all } }
  struct Form { var name: String, moves: [SIMD3<Float>], normals: [SIMD3<Float>] }
}
public struct MeshJointInfluence: Hashable, @unchecked Sendable {
  public var jointIndex: Int, weight: Float
  public init() { self.init(jointIndex: 0, weight: 0) }
  public init(jointIndex: Int, weight: Float) { self.jointIndex = jointIndex; self.weight = weight }
}
public typealias MeshSkeletonCollection = MeshCollection<MeshResource.Skeleton>
extension MeshBuffers {
  public typealias JointInfluences = MeshBuffer<MeshJointInfluence>
  public typealias BlendShapeOffsets = MeshBuffer<SIMD3<Float>>
  public static var jointInfluences: Semantic<MeshJointInfluence> { .init("vertexJointInfluences") }
  static let form = "blendShape/"
  public static func blendShapeOffsets(named name: String) -> Semantic<SIMD3<Float>> { .init(form + name) }
}
extension MeshBufferContainer {
  public var blendShapeNames: [String] { _buffers.keys.filter { $0.hasPrefix(MeshBuffers.form) }.map { String($0.dropFirst(MeshBuffers.form.count)) }.sorted() }
  public func blendShapeOffsets(named name: String) -> MeshBuffers.BlendShapeOffsets? { self[MeshBuffers.blendShapeOffsets(named: name)] }
  public mutating func setBlendShapeOffsets(named name: String, buffer: MeshBuffers.BlendShapeOffsets?) { self[MeshBuffers.blendShapeOffsets(named: name)] = buffer }
}

// MARK: Values that move them
public struct JointTransforms: Hashable, RandomAccessCollection, MutableCollection, ExpressibleByArrayLiteral, AnimatableData, @unchecked Sendable {
  var all: [Transform]
  public init() { all = [] }
  public init<S: Sequence>(_ list: S) where S.Element == Transform { all = Array(list) }
  public init(arrayLiteral list: Transform...) { all = list }
  public var startIndex: Int { 0 }
  public var endIndex: Int { all.count }
  public subscript(i: Int) -> Transform { get { all[i] } set { all[i] = newValue } }
  public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { a.count == b.count ? .init(zip(a.all, b.all).map { ._mix($0, $1, t) }) : t < 1 && b.isEmpty ? a : b }
  public static func _add(_ a: Self, _ b: Self) -> Self { a.count == b.count ? .init(zip(a.all, b.all).map { ._add($0, $1) }) : a.isEmpty ? b : a }
  public static var _none: Self { [] }
}
public struct BlendShapeWeights: Hashable, RandomAccessCollection, MutableCollection, ExpressibleByArrayLiteral, AnimatableData, @unchecked Sendable {
  var all: [Float]
  public init() { all = [] }
  public init<S: Sequence>(_ list: S) where S.Element == Float { all = Array(list) }
  public init(arrayLiteral list: Float...) { all = list }
  public var startIndex: Int { 0 }
  public var endIndex: Int { all.count }
  public subscript(i: Int) -> Float { get { all[i] } set { all[i] = newValue } }
  public static func _mix(_ a: Self, _ b: Self, _ t: Float) -> Self { a.count == b.count ? .init(zip(a.all, b.all).map { $0 + ($1 - $0) * t }) : t < 1 && b.isEmpty ? a : b }
  public static func _add(_ a: Self, _ b: Self) -> Self { a.count == b.count ? .init(zip(a.all, b.all).map { $0 + $1 }) : a.isEmpty ? b : a }
  public static var _none: Self { [] }
}
public struct BlendShapeWeightsData: Identifiable, @unchecked Sendable {
  public typealias ID = String
  public let id: String, weightNames: [String]
  public var weights: BlendShapeWeights
  public init(id: ID, weights: [(String, BlendShapeWeights.Element)]) { self.id = id; weightNames = weights.map(\.0); self.weights = .init(weights.map(\.1)) }
}
public struct BlendShapeWeightsSet: RandomAccessCollection, MutableCollection, @unchecked Sendable {
  public typealias Element = BlendShapeWeightsData
  private var all: [Element] = []
  public init() {}
  public var startIndex: Int { 0 }
  public var endIndex: Int { all.count }
  public var `default`: Element? { get { all.first } set { if let newValue { if all.isEmpty { all = [newValue] } else { all[0] = newValue } } else if !all.isEmpty { all.removeFirst() } } }
  public subscript(i: Int) -> Element { get { all[i] } set { all[i] = newValue } }
  public subscript(name: String) -> Element? { all.first { $0.id == name } }
  public func contains(_ name: String) -> Bool { self[name] != nil }
  public func index(of name: String) -> Int? { all.firstIndex { $0.id == name } }
  @discardableResult public mutating func set(_ new: Element) -> Element? { if let i = index(of: new.id) { let old = all[i]; all[i] = new; return old }; all.append(new); return nil }
}
public class BlendShapeWeightsMapping: @unchecked Sendable {
  let names: [(String, [String])]
  public init(blendShapeName: String, weightNames: [String]) { names = [(blendShapeName, weightNames)] }
  @MainActor public init(meshResource: MeshResource) { names = meshResource.forms.isEmpty ? [] : [("blendShape", meshResource.forms.map(\.name))] }
}
/// How far each of the shapes of a mesh is on, by name
public struct BlendShapeWeightsComponent: Component, Visible, @unchecked Sendable {
  public var weightSet = BlendShapeWeightsSet()
  public init(weightsMapping: BlendShapeWeightsMapping) { for (id, names) in weightsMapping.names { weightSet.set(.init(id: id, weights: names.map { ($0, 0) })) } }
  func show(on entity: Entity) { guard let forms = entity.components[ModelComponent.self]?.mesh.forms else { return }; var now = entity.forms; for one in weightSet { for (name, w) in zip(one.weightNames, one.weights) { if let i = forms.firstIndex(where: { $0.name == name }), i < now.count { now[i] = w } } }; entity.forms = now }
  static func hide(on entity: Entity) { entity.forms = entity.forms.map { _ in 0 } }
}
public struct SkeletalPose: Identifiable, @unchecked Sendable {
  public typealias ID = String
  public let id: String, jointNames: [String]
  public var jointTransforms: JointTransforms
  public init(id: ID, joints: [(String, JointTransforms.Element)]) { self.id = id; jointNames = joints.map(\.0); jointTransforms = .init(joints.map(\.1)) }
  public init(id: ID, from skeleton: MeshResource.Skeleton) { self.init(id: id, joints: skeleton.joints.map { ($0.name, $0.restPoseTransform) }) }
  public subscript(joint: String) -> Transform? { get { jointNames.firstIndex(of: joint).map { jointTransforms[$0] } } set { if let newValue, let i = jointNames.firstIndex(of: joint) { jointTransforms[i] = newValue } } }
}
public struct SkeletalPoseSet: RandomAccessCollection, MutableCollection, @unchecked Sendable {
  public typealias Element = SkeletalPose
  private var all: [Element] = []
  public init() {}
  public init(_ list: [SkeletalPose]) { list.forEach { set($0) } }
  public var startIndex: Int { 0 }
  public var endIndex: Int { all.count }
  public var `default`: Element? { get { all.first } set { if let newValue { if all.isEmpty { all = [newValue] } else { all[0] = newValue } } else if !all.isEmpty { all.removeFirst() } } }
  public subscript(i: Int) -> Element { get { all[i] } set { all[i] = newValue } }
  public subscript(name: SkeletalPose.ID) -> Element? { all.first { $0.id == name } }
  public func contains(_ name: SkeletalPose.ID) -> Bool { self[name] != nil }
  public func index(of name: SkeletalPose.ID) -> Int? { all.firstIndex { $0.id == name } }
  @discardableResult public mutating func set(_ new: Element) -> Element? { if let i = index(of: new.id) { let old = all[i]; all[i] = new; return old }; all.append(new); return nil }
}
/// The poses of an entity's skeletons. An entity from a file has one, and its animations change it.
public struct SkeletalPosesComponent: Component, Visible, @unchecked Sendable {
  public var poses: SkeletalPoseSet
  func show(on entity: Entity) { if let p = poses.default { entity.setJoints(p.jointTransforms.all, names: p.jointNames) } }
  static func hide(on entity: Entity) {}
  public init(poses: [SkeletalPose] = []) { self.poses = .init(poses) }
}

// MARK: What an entity does with them
/// The nodes that stand for an entity's joints
@preconcurrency @MainActor final class Bones {
  let mesh: MeshResource, joints: [MeshResource.Skeleton.Joint], nodes: [SCNNode], skinner: SCNSkinner
  var pose: [Transform]
  /// Places of joints by their whole name, and by its last part
  lazy var places: [String: Int] = { var all: [String: Int] = [:]; for (i, j) in joints.enumerated().reversed() { all[String(j.name.split(separator: "/").last ?? "")] = i }; for (i, j) in joints.enumerated() { all[j.name] = i }; return all }()
  init(_ mesh: MeshResource, _ skin: MeshResource.Skin, on entity: Entity) {
    self.mesh = mesh; joints = skin.joints; pose = joints.map(\.restPoseTransform); let n = nodes_(joints, entity.node); nodes = n
    func source(_ d: Data, _ kind: SCNGeometrySource.Semantic, _ floats: Bool, _ size: Int) -> SCNGeometrySource { SCNGeometrySource(data: d, semantic: kind, vectorCount: d.count / size / 4, usesFloatComponents: floats, componentsPerVector: 4, bytesPerComponent: size, dataOffset: 0, dataStride: size * 4) }
    skinner = SCNSkinner(baseGeometry: mesh.geometry, bones: n, boneInverseBindTransforms: joints.map { NSValue(scnMatrix4: SCNMatrix4($0.inverseBindPoseMatrix)) }, boneWeights: source(skin.weights.withUnsafeBytes { Data($0) }, .boneWeights, true, 4), boneIndices: source(skin.bones.withUnsafeBytes { Data($0) }, .boneIndices, false, 2))
    skinner.skeleton = n.first; apply()
  }
  func apply() { for (n, t) in zip(nodes, pose) { n.simdPosition = t.translation; n.simdOrientation = t.rotation; n.simdScale = t.scale } }
  func leave() { for (n, j) in zip(nodes, joints) where j.parentIndex == nil { n.removeFromParentNode() } }
  /// Each joint from the model's origin
  var world: [float4x4] { var all: [float4x4] = []; for (i, j) in joints.enumerated() { let m = pose[i].matrix; all.append(j.parentIndex.map { $0 < i ? all[$0] * m : m } ?? m) }; return all }
}
@MainActor private func nodes_(_ joints: [MeshResource.Skeleton.Joint], _ top: SCNNode) -> [SCNNode] {
  let all = joints.map { let n = SCNNode(); n.name = $0.name; return n }; for (i, j) in joints.enumerated() { (j.parentIndex.map { all[$0] } ?? top).addChildNode(all[i]) }; return all
}
extension Entity {
  /// Joints by name, those of this entity or of the first one below that has most of the names
  func bearer(of names: [String]) -> Entity? {
    func has(_ e: Entity) -> Bool { guard let b = e.bones else { return false }; let n = names.reduce(0) { $0 + (b.places[$1] ?? b.places[String($1.split(separator: "/").last ?? "")] == nil ? 0 : 1) }; return 2 * n >= names.count }
    if has(self) { return self }; for k in kids { if let found = k.bearer(of: names) { return found } }; return nil
  }
  /// Joints of these names where they are now. Without names, all joints
  func joints(_ names: [String]) -> JointTransforms? { guard let bones else { return nil }; if names.isEmpty { return .init(bones.pose) }; return .init(names.map { n in bones.places[n].map { bones.pose[$0] } ?? .identity }) }
  func setJoints(_ new: [Transform], names: [String] = []) {
    guard let bones else { return }; if names.isEmpty { for i in 0..<Swift.min(new.count, bones.pose.count) { bones.pose[i] = new[i] } } else { for (n, t) in zip(names, new) { if let i = bones.places[n] { bones.pose[i] = t } } }
    bones.apply(); if var c = parts[ObjectIdentifier(SkeletalPosesComponent.self)] as? SkeletalPosesComponent, var p = c.poses.default { p.jointTransforms = .init(bones.pose); c.poses.default = p; parts[ObjectIdentifier(SkeletalPosesComponent.self)] = c }; scene?.wake()
  }
}
extension HasModel {
  public var jointNames: [String] { bones?.joints.map(\.name) ?? [] }
  /// Each joint from the one it hangs from
  public var jointTransforms: [Transform] { get { bones?.pose ?? [] } set { setJoints(newValue) } }
  /// How far each shape of the mesh is on, from 0 to 1. RealityKit has a list for each mesh of a model.
  public var blendWeights: [[Float]] { get { forms.isEmpty ? [] : [forms] } set { if let first = newValue.first, !forms.isEmpty { forms = forms.indices.map { $0 < first.count ? first[$0] : forms[$0] } } } }
  public var blendWeightNames: [[String]] { guard let f = model?.mesh.forms, !f.isEmpty else { return [] }; return [f.map(\.name)] }
}
