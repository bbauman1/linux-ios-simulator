import CoreFoundation
import CoreVideo
import Foundation
#if !SIM_OBJC_RUNTIME
import FoundationAdditions
#endif
@_exported import Metal

// Layers and models that the app itself brings, as classes that the model file names

/// The app's own layer in a neural network. Core ML makes one for each place in the model file that names the class.
public protocol MLCustomLayer {
    init(parameters: [String: Any]) throws
    func setWeightData(_ weights: [Data]) throws
    func outputShapes(forInputShapes inputShapes: [[NSNumber]]) throws -> [[NSNumber]]
    func evaluate(inputs: [MLMultiArray], outputs: [MLMultiArray]) throws
    func encode(commandBuffer: any MTLCommandBuffer, inputs: [any MTLTexture], outputs: [any MTLTexture]) throws  // optional at Apple
}
private struct NotEncoded: Error {}
extension MLCustomLayer { public func encode(commandBuffer: any MTLCommandBuffer, inputs: [any MTLTexture], outputs: [any MTLTexture]) throws { throw NotEncoded() } }

/// The app's own kind of model
public protocol MLCustomModel {
    init(modelDescription: MLModelDescription, parameters: [String: Any]) throws
    func prediction(from input: any MLFeatureProvider, options: MLPredictionOptions) throws -> any MLFeatureProvider
    func predictions(from inputBatch: any MLBatchProvider, options: MLPredictionOptions) throws -> any MLBatchProvider
}
extension MLCustomModel {
    public func predictions(from inputBatch: any MLBatchProvider, options: MLPredictionOptions) throws -> any MLBatchProvider {
        MLArrayBatchProvider(array: try (0..<inputBatch.count).map { try prediction(from: inputBatch.features(at: $0), options: options) })
    }
}

private func classes(_ name: String) -> [AnyClass] {
#if SIM_OBJC_RUNTIME
    NSClassFromString(name).map { [$0] } ?? []
#else
    _classes(named: name.split(separator: ".").last.map(String.init) ?? name)
#endif
}
/// The values that the model file has for the class
private func parameters(_ m: Message) throws -> [String: Any] {
    Dictionary(try m.messages(30).map { entry in
        let v = try entry.message(2); let value: Any = if v.has(20) { v.text(20) } else if v.has(30) { Int(Int32(truncatingIfNeeded: v.int(30))) } else if v.has(40) { v.int(40) } else if v.has(50) { v.int(50) != 0 } else { v.double(10) }
        return (entry.text(1), value)
    }) { $1 }
}

extension Network {
    /// The step for a layer of the app's: on the processor, or as the class does it with Metal if that is all it can do
    static func own(_ p: Message, outputs count: Int) throws -> Run {
        let name = p.text(10)
        guard let type = classes(name).lazy.compactMap({ $0 as? any MLCustomLayer.Type }).first else { throw MLModelError(.customLayer, "The app has no class \(name) for a layer of the model. It has to be an MLCustomLayer") }
        let layer = try type.init(parameters: parameters(p)); try layer.setWeightData(p.messages(20).map { w in Data(w.bytes[1]?.last ?? w.bytes[2]?.last ?? w.bytes[31]?.last ?? w.bytes[30]?.last ?? []) })
        nonisolated(unsafe) let own = layer; let turn = NSLock()
        return { x in
            try turn.withLock {
                let given = try x.map { try MLMultiArray($0, .float32) }, shapes = Array(try own.outputShapes(forInputShapes: x.map { $0.shape.map { NSNumber(value: $0) } }).prefix(count))  // some layers hand back a shape for every input
                guard shapes.count == count else { throw MLModelError(.customLayer, "\(name) makes \(shapes.count) results, and the model wants \(count)") }
                let made = try shapes.map { try MLMultiArray(shape: $0, dataType: .float32) }
                do { try own.evaluate(inputs: given, outputs: made) } catch {
                    do { return try encoded(own, x, shapes.map { $0.map(\.intValue) }) } catch is NotEncoded { throw error }
                }
                return made.map(\.tensor)
            }
        }
    }
    /// Metal gets pictures with four channels in each slice.
    private static func encoded(_ layer: any MLCustomLayer, _ x: [Tensor], _ shapes: [[Int]]) throws -> [Tensor] {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(), let buffer = queue.makeCommandBuffer() else { throw NotEncoded() }
        func sizes(_ shape: [Int]) -> (n: Int, c: Int, h: Int, w: Int) { let s = [Int](repeating: 1, count: max(0, 3 - shape.count)) + shape; return (s.dropLast(3).reduce(1, *), s[s.count - 3], s[s.count - 2], s[s.count - 1]) }
        func texture(_ shape: [Int]) throws -> any MTLTexture {
            let (n, c, h, w) = sizes(shape), about = MTLTextureDescriptor(); about.textureType = .type2DArray; about.pixelFormat = .rgba16Float; about.width = w; about.height = h; about.arrayLength = n * ((c + 3) / 4); about.usage = [.shaderRead, .shaderWrite]
            guard let t = device.makeTexture(descriptor: about) else { throw broken("There is no texture for \(shape)") }; return t
        }
        /// Goes over all numbers, as the place in the tensor and that in a slice.
        func each(_ shape: [Int], _ body: (_ slice: Int, _ places: [(Int, Int)]) -> Void) {
            let (n, c, h, w) = sizes(shape), deep = (c + 3) / 4
            for i in 0..<n { for s in 0..<deep { var all: [(Int, Int)] = []; all.reserveCapacity(4 * h * w); for k in 0..<min(4, c - s * 4) { for q in 0..<h * w { all.append((((i * c + s * 4 + k) * h * w + q), q * 4 + k)) } }; body(i * deep + s, all) } }
        }
        let from = try x.map { t in
            let out = try texture(t.shape), (_, _, h, w) = sizes(t.shape)
            each(t.shape) { slice, places in var half = [UInt16](repeating: 0, count: 4 * h * w); for (a, b) in places { half[b] = Float16(t.p[a]).bitPattern }; out.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, slice: slice, withBytes: half, bytesPerRow: w * 8, bytesPerImage: w * h * 8) }
            return out
        }, to = try shapes.map(texture)
        try layer.encode(commandBuffer: buffer, inputs: from, outputs: to); buffer.commit(); buffer.waitUntilCompleted(); if let error = buffer.error { throw error }
        return zip(shapes, to).map { shape, t in
            let out = Tensor(shape), (_, _, h, w) = sizes(shape)
            each(shape) { slice, places in var half = [UInt16](repeating: 0, count: 4 * h * w); t.getBytes(&half, bytesPerRow: w * 8, bytesPerImage: w * h * 8, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, slice: slice); for (a, b) in places { out.p[a] = Float(Float16(bitPattern: half[b])) } }
            return out
        }
    }
}
extension Runner {
    /// A model that is a class of the app's
    static func own(_ p: Message, _ about: MLModelDescription, outputs: [String]) throws -> (Values) throws -> Values {
        let name = p.text(10)
        guard let type = classes(name).lazy.compactMap({ $0 as? any MLCustomModel.Type }).first else { throw MLModelError(.customModel, "The app has no class \(name) for the model. It has to be an MLCustomModel") }
        let model = try type.init(modelDescription: about, parameters: parameters(p))
        return { given in let made = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: given), options: MLPredictionOptions()); return Dictionary(uniqueKeysWithValues: outputs.compactMap { name in made.featureValue(for: name).map { (name, $0) } }) }
    }
}

// MARK: What a model is made of

public enum MLModelStructure: Sendable {
    case neuralNetwork(NeuralNetwork), program(Program), pipeline(Pipeline), unsupported

    public struct NeuralNetwork: Sendable { public struct Layer: Sendable { public let name: String, type: String, inputNames: [String], outputNames: [String] }; public let layers: [Layer] }
    public struct Pipeline: Sendable { public let subModelNames: [String], subModels: [MLModelStructure] }
    public struct Program: Sendable {
        public let functions: [String: Function]
        public struct Function: Sendable { public let inputs: [NamedValueType], block: Block }
        public struct Block: Sendable { public let inputs: [NamedValueType], outputNames: [String], operations: [Operation] }
        public struct Operation: Sendable { public let operatorName: String, inputs: [String: Argument], outputs: [NamedValueType], blocks: [Block] }
        public struct NamedValueType: Sendable { public let name: String, type: ValueType }
        public struct ValueType: Sendable { init() {} }
        public struct Value: Sendable { init() {} }
        public enum Binding: Sendable { case name(String), value(Value) }
        public struct Argument: Sendable { public let bindings: [Binding] }

        /// Operations that Apple names without the version of their set. The others are "ios16.conv" and the like.
        private static let plain: Set = ["const", "concat", "split", "expand_dims", "upsample_nearest_neighbor", "tile", "transpose", "stack", "cond", "while_loop"]
        init(_ code: Code) {
            func named(_ name: String) -> NamedValueType { NamedValueType(name: name, type: ValueType()) }
            func block(_ b: Code.Block, _ version: String) -> Block {
                Block(inputs: b.inputs.map(named), outputNames: b.outputs, operations: b.operations.filter { $0.type != "classify" }.map { o in
                    Operation(operatorName: version.isEmpty || Self.plain.contains(o.type) ? o.type : version + "." + o.type, inputs: (o.type == "const" || o.type.contains("constexpr_") ? [:] : o.inputs).mapValues { Argument(bindings: $0.map { if case .name(let n) = $0 { return .name(n) }; return .value(Value()) }) }, outputs: o.outputs.map { named($0.name) }, blocks: o.blocks.map { block($0, version) })
                })
            }
            functions = Dictionary(uniqueKeysWithValues: code.functions.map { name, b in
                // Set 5 came with iOS 15, 8 with iOS 18 and 9 with iOS 26.
                let set = code.sets[name].flatMap { $0.hasPrefix("CoreML") ? Int($0.dropFirst(6)) : nil }
                return (name, Function(inputs: b.inputs.map(named), block: block(b, set.map { "ios\($0 < 9 ? $0 + 10 : $0 + 17)" } ?? "")))
            })
        }
    }
    /// The names that the format of model files has for the kinds of layers, and a few that Apple calls otherwise
    private static let kinds: [Int: String] = Dictionary("""
        100:convolution 120:pool 130:activation 140:innerProduct 150:embedding 160:batchnorm 165:mvn 170:l2normalize 175:softmax 180:lrn 190:crop 200:padding 210:upsample 211:resizeBilinear 212:cropResize 220:elementwise 230:elementwise
        231:elementwise 240:elementwise 245:scale 250:bias 260:elementwise 261:elementwise 270:elementwise 280:reduce 290:loadConstant 300:reshape 301:flatten 310:permute 320:concat 330:split 340:sequenceRepeat 345:reorganizeData 350:slice 400:simpleRecurrent
        410:gru 420:uniDirectionalLSTM 430:biDirectionalLSTM 500:custom 600:copy 605:branch 615:loop 620:loopBreak 625:loopContinue 635:rangeStatic 640:rangeDynamic 660:clip 665:ceil 670:floor 680:sign 685:round 700:exp2 710:sin
        715:cos 720:tan 730:asin 735:acos 740:atan 750:sinh 755:cosh 760:tanh 770:asinh 775:acosh 780:atanh 790:erf 795:gelu 815:equal 820:notEqual 825:lessThan 827:lessEqual 830:greaterThan 832:greaterEqual 840:logicalOr
        845:logicalXor 850:logicalNot 855:logicalAnd 865:modBroadcastable 870:minBroadcastable 875:maxBroadcastable 880:addBroadcastable 885:powBroadcastable 890:divideBroadcastable 895:floorDivBroadcastable 900:multiplyBroadcastable
        905:subtractBroadcastable 920:tile 925:stack 930:gather 935:scatter 940:gatherND 945:scatterND 950:softmaxND 952:gatherAlongAxis 954:scatterAlongAxis 960:reverse 965:reverseSeq 975:splitND 980:concatND 985:transpose
        995:sliceStatic 1000:sliceDynamic 1005:slidingWindows 1015:topK 1020:argMin 1025:argMax 1040:embeddingND 1045:batchedMatmul 1065:getShape 1070:loadConstantND 1080:fillLike 1085:fillStatic 1090:fillDynamic
        1100:broadcastToLike 1105:broadcastToStatic 1110:broadcastToDynamic 1120:squeeze 1125:expandDims 1130:flattenTo2D 1135:reshapeLike 1140:reshapeStatic 1145:reshapeDynamic 1150:rankPreservingReshape 1155:constantPad
        1170:randomNormalLike 1175:randomNormalStatic 1180:randomNormalDynamic 1190:randomUniformLike 1195:randomUniformStatic 1200:randomUniformDynamic 1210:randomBernoulliLike 1215:randomBernoulliStatic 1220:randomBernoulliDynamic
        1230:categoricalDistribution 1250:reduceL1 1255:reduceL2 1260:reduceMax 1265:reduceMin 1270:reduceSum 1275:reduceProd 1280:reduceMean 1285:reduceLogSum 1290:reduceSumSquare 1295:reduceLogSumExp 1313:whereNonZero
        1315:matrixBandPart 1320:lowerTriangular 1325:upperTriangular 1330:whereBroadcastable 1350:layerNormalization 1400:NonMaximumSuppression 1450:oneHot 1455:cumSum 1460:clampedReLU 1461:argSort 1465:pooling3d 1466:globalPooling3d
        1470:sliceBySize 1471:convolution3d
        """.split { $0 == " " || $0 == "\n" }.map { let pair = $0.split(separator: ":"); return (Int(pair[0])!, String(pair[1])) }) { $1 }

    init(_ model: Message, _ code: Code?, _ weights: @escaping Weights) throws {
        if let code { self = .program(Program(code)) } else if model.has(502) { self = .program(Program(try Code(model.message(502), weights: weights))) } else if let field = [303, 403, 500].first(where: model.has) {
            self = .neuralNetwork(NeuralNetwork(layers: try model.message(field).messages(1).map { l in .init(name: l.text(1), type: l.bytes.keys.first { $0 >= 100 }.flatMap { Self.kinds[$0] } ?? "", inputNames: l.texts(2), outputNames: l.texts(3)) }))
        } else if let field = [200, 201, 202].first(where: model.has) {
            let p = try field == 202 ? model.message(field) : model.message(field).message(1), all = try p.messages(1), names = p.texts(2)
            self = .pipeline(Pipeline(subModelNames: all.indices.map { $0 < names.count ? names[$0] : "model\($0)" }, subModels: try all.map { try MLModelStructure($0, nil, weights) }))
        } else { self = .unsupported }
    }
    public static func load(contentsOf url: URL) async throws -> MLModelStructure { try await load(asset: MLModelAsset(url: url)) }
    public static func load(asset: MLModelAsset) async throws -> MLModelStructure { try asset.runner(nil).structure() }
    @preconcurrency public static func load(contentsOf url: URL, completionHandler: @escaping @Sendable (Result<MLModelStructure, any Error>) -> Void) { DispatchQueue.global().async { completionHandler(Result { try MLModelAsset(url: url).runner(nil).structure() }) } }
}
/// Where the parts of a model run, which is always the processor here
open class MLComputePlan: NSObject, @unchecked Sendable {
    public struct DeviceUsage: Sendable { public let supported: [MLComputeDevice], preferred: MLComputeDevice }
    public struct Cost: Sendable { public let weight: Double }
    public let modelStructure: MLModelStructure
    private init(_ structure: MLModelStructure) { modelStructure = structure }
    public static func load(asset: MLModelAsset, configuration: MLModelConfiguration) async throws -> MLComputePlan { MLComputePlan(try asset.runner(configuration.functionName).structure()) }
    public static func load(contentsOf url: URL, configuration: MLModelConfiguration) async throws -> MLComputePlan { try await load(asset: MLModelAsset(url: url), configuration: configuration) }
    private static let processor = MLComputeDevice.allComputeDevices[0]
    open func deviceUsage(for layer: MLModelStructure.NeuralNetwork.Layer) -> DeviceUsage? { DeviceUsage(supported: [Self.processor], preferred: Self.processor) }
    /// Constants run nowhere.
    open func deviceUsage(for operation: MLModelStructure.Program.Operation) -> DeviceUsage? { operation.operatorName == "const" || operation.operatorName.contains("constexpr_") ? nil : DeviceUsage(supported: [Self.processor], preferred: Self.processor) }
    /// Apple's numbers come from measuring its chips, so there are none here.
    open func estimatedCost(of operation: MLModelStructure.Program.Operation) -> Cost? { nil }
}
