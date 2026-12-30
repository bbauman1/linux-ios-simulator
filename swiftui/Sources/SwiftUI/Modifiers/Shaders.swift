import Foundation

// Metal shaders cannot run here. Apps that use them build, and what a shader would change stays as it is.

@dynamicMemberLookup public struct ShaderLibrary: Hashable, Sendable {
    public static let `default` = ShaderLibrary()
    public static func bundle(_ bundle: Bundle) -> ShaderLibrary { ShaderLibrary() }
    init() {}
    public init(data: Data) {}
    public init(url: URL) {}
    public static subscript(dynamicMember name: String) -> ShaderFunction { ShaderFunction(library: .default, name: name) }
    public subscript(dynamicMember name: String) -> ShaderFunction { ShaderFunction(library: self, name: name) }
}
@dynamicCallable public struct ShaderFunction: Hashable, Sendable {
    public var library: ShaderLibrary, name: String
    public init(library: ShaderLibrary, name: String) { (self.library, self.name) = (library, name) }
    public func dynamicallyCall(withArguments arguments: [Shader.Argument]) -> Shader { Shader(function: self, arguments: arguments) }
}
public struct Shader: Equatable, Sendable {
    public struct Argument: Equatable, Sendable {
        public static func float<T: BinaryFloatingPoint>(_ x: T) -> Self { .init() }
        public static func float2<T: BinaryFloatingPoint>(_ x: T, _ y: T) -> Self { .init() }
        public static func float2(_ point: CGPoint) -> Self { .init() }
        public static func float2(_ size: CGSize) -> Self { .init() }
        public static func float3<T: BinaryFloatingPoint>(_ x: T, _ y: T, _ z: T) -> Self { .init() }
        public static func float4<T: BinaryFloatingPoint>(_ x: T, _ y: T, _ z: T, _ w: T) -> Self { .init() }
        public static func floatArray(_ array: [Float]) -> Self { .init() }
        public static var boundingRect: Self { .init() }
        public static func color(_ color: Color) -> Self { .init() }
        public static func colorArray(_ array: [Color]) -> Self { .init() }
        public static func image(_ image: Image) -> Self { .init() }
        public static func data(_ data: Data) -> Self { .init() }
    }
    public var function: ShaderFunction, arguments: [Argument], dithersColor = false
    public init(function: ShaderFunction, arguments: [Argument]) { (self.function, self.arguments) = (function, arguments) }
}
extension Shader: PaintableStyle { func paint(in env: EnvironmentValues) -> Paint { .color(Color.clear.resolve(in: env)) } }
extension View {
    public func colorEffect(_ shader: Shader, isEnabled: Bool = true) -> some View { self }
    public func distortionEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some View { self }
    public func layerEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some View { self }
}
extension VisualEffect {
    public func colorEffect(_ shader: Shader, isEnabled: Bool = true) -> some VisualEffect { self }
    public func distortionEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some VisualEffect { self }
    public func layerEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some VisualEffect { self }
}
