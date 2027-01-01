import Foundation

// Shaders are compiled by objc-frameworks/metal/metalc into the app's default.metallib, and the renderer runs them.
// Where a library or function is missing, the view stays as it is.

@dynamicMemberLookup public struct ShaderLibrary: Hashable, Sendable {
    /// Nil if there is none.
    let path: String?
    public static let `default` = ShaderLibrary(path: ProcessInfo.processInfo.environment["SIM_METALLIB"] ?? path(in: .main))
    public static func bundle(_ bundle: Bundle) -> ShaderLibrary { ShaderLibrary(path: path(in: bundle)) }
    private static func path(in bundle: Bundle) -> String? {
        if let url = bundle.url(forResource: "default", withExtension: "metallib") { return url.path }
        let beside = bundle.bundleURL.appendingPathComponent("default.metallib").path
        return FileManager.default.fileExists(atPath: beside) ? beside : nil
    }
    init(path: String?) { self.path = path }
    public init(url: URL) { path = url.path }
    public init(data: Data) {
        // Libraries are loaded from files.
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("tapsim-\(UUID().uuidString).metallib")
        path = (try? data.write(to: file)) == nil ? nil : file.path
    }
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
        enum Value: Equatable, Sendable { case floats([Float]), array([Float]), boundingRect, colors([Color]), image(Image), data(Data) }
        let value: Value
        private static func floats<T: BinaryFloatingPoint>(_ values: T...) -> Self { .init(value: .floats(values.map { Float($0) })) }
        public static func float<T: BinaryFloatingPoint>(_ x: T) -> Self { floats(x) }
        public static func float2<T: BinaryFloatingPoint>(_ x: T, _ y: T) -> Self { floats(x, y) }
        public static func float2(_ point: CGPoint) -> Self { floats(point.x, point.y) }
        public static func float2(_ size: CGSize) -> Self { floats(size.width, size.height) }
        #if canImport(CoreGraphics)
        public static func float2(_ vector: CGVector) -> Self { floats(vector.dx, vector.dy) }
        #endif
        public static func float3<T: BinaryFloatingPoint>(_ x: T, _ y: T, _ z: T) -> Self { floats(x, y, z) }
        public static func float4<T: BinaryFloatingPoint>(_ x: T, _ y: T, _ z: T, _ w: T) -> Self { floats(x, y, z, w) }
        public static func floatArray(_ array: [Float]) -> Self { .init(value: .array(array)) }
        /// The view's rectangle, in its own coordinates.
        public static var boundingRect: Self { .init(value: .boundingRect) }
        public static func color(_ color: Color) -> Self { .init(value: .colors([color])) }
        public static func colorArray(_ array: [Color]) -> Self { .init(value: .colors(array)) }
        public static func image(_ image: Image) -> Self { .init(value: .image(image)) }
        public static func data(_ data: Data) -> Self { .init(value: .data(data)) }
    }
    public var function: ShaderFunction, arguments: [Argument], dithersColor = false
    public init(function: ShaderFunction, arguments: [Argument]) { (self.function, self.arguments) = (function, arguments) }

    public struct UsageType: Hashable, Sendable {
        private let value: Int
        public static let shapeStyle = Self(value: 0), colorEffect = Self(value: 1), distortionEffect = Self(value: 2), layerEffect = Self(value: 3)
    }
    /// Shaders are compiled together with the app here, so there is nothing to wait for.
    public func compile(as type: UsageType) async throws {}

    func resolve(in env: EnvironmentValues) -> ResolvedShader {
        ResolvedShader(library: function.library.path, name: function.name, values: arguments.map {
            switch $0.value {
            case .floats(let v): .floats(v)
            case .array(let v): .array(v)
            case .boundingRect: .boundingRect
            case .colors(let c): .colors(c.map { $0.resolve(in: env) })
            case .data(let d): .data(d)
            case .image(let image):
                switch image.source {
                case .named(let name): .image(.named(name))
                case .pixels(let pixels?, _, _): .image(.pixels(pixels, label: nil))
                case .pixels, .system: .image(nil)  // symbols have no pixels of their own
                }
            }
        })
    }
}
/// A shader and its arguments, ready to run.
@_spi(Host) public struct ResolvedShader: Hashable, Sendable {
    /// An array is a pointer and a count for the shader, and doesn't move in animations as other numbers do.
    public enum Value: Hashable, Sendable { case floats([Float]), array([Float]), boundingRect, colors([Color.Resolved]), image(ImageSource?), data(Data) }
    public var library: String?
    public var name: String, values: [Value]
    init(library: String?, name: String, values: [Value]) { self.library = library; self.name = name; self.values = values }
}
@_spi(Host) public struct ShaderEffect: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case color, distortion, layer }
    public var shader: ResolvedShader, kind: Kind
    /// How far from its own place the shader reads the view.
    public var reach = CGSize.zero
}
extension Shader: PaintableStyle { func paint(in env: EnvironmentValues) -> Paint { .shader(resolve(in: env), opacity: 1) } }
extension View {
    private func shaded(_ shader: Shader, _ kind: ShaderEffect.Kind, _ reach: CGSize, _ isEnabled: Bool) -> some View {
        modifyItems { base, id, env in
            EffectItem(base, id: id, env: env) { if isEnabled { $0.shaders.append(ShaderEffect(shader: shader.resolve(in: env), kind: kind, reach: reach)) } }
        }
    }
    nonisolated public func colorEffect(_ shader: Shader, isEnabled: Bool = true) -> some View { shaded(shader, .color, .zero, isEnabled) }
    nonisolated public func distortionEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some View { shaded(shader, .distortion, maxSampleOffset, isEnabled) }
    nonisolated public func layerEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some View { shaded(shader, .layer, maxSampleOffset, isEnabled) }
}
extension VisualEffect {
    private func shaded(_ shader: Shader, _ kind: ShaderEffect.Kind, _ reach: CGSize, _ isEnabled: Bool) -> some VisualEffect {
        addingInEnvironment { if isEnabled { $0.shaders.append(ShaderEffect(shader: shader.resolve(in: $1), kind: kind, reach: reach)) } }
    }
    public func colorEffect(_ shader: Shader, isEnabled: Bool = true) -> some VisualEffect { shaded(shader, .color, .zero, isEnabled) }
    public func distortionEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some VisualEffect { shaded(shader, .distortion, maxSampleOffset, isEnabled) }
    public func layerEffect(_ shader: Shader, maxSampleOffset: CGSize, isEnabled: Bool = true) -> some VisualEffect { shaded(shader, .layer, maxSampleOffset, isEnabled) }
}
