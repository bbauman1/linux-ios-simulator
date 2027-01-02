import Foundation
import Testing
@testable import SimBuildCore

@Suite struct MachineLearningModelTests {
    /// A field of a protocol buffer that holds bytes.
    private func field(_ number: UInt8, _ bytes: [UInt8]) -> [UInt8] {
        let tag = Int(number) << 3 | 2
        return (tag < 128 ? [UInt8(tag)] : [UInt8(tag & 127 | 128), UInt8(tag >> 7)]) + [UInt8(bytes.count)] + bytes
    }
    private func feature(_ name: String, _ type: [UInt8]) -> [UInt8] { field(1, Array(name.utf8)) + field(3, type) }
    private let optional: [UInt8] = [0xc0, 0x3e, 1]

    private func write(_ about: [UInt8], _ name: String) throws -> String {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/\(name)").path
        try Files.writeIfChanged(Data([8, 1] + field(2, about)), to: MachineLearningModel.file(path))
        return path
    }

    @Test func readsInputsAndOutputs() throws {
        let about = field(1, feature("cups of coffee", field(2, []))) + field(1, feature("restrict", field(1, []) + optional))
            + field(10, feature("sleep", field(2, []))) + field(10, feature("odds", field(6, field(2, []))))
        for name in ["2 Sleep.mlmodel", "2 Sleep.mlpackage"] {
            let model = try MachineLearningModel(write(about, name))
            #expect(model.inputs.map(\.name) == ["cups of coffee", "restrict"])
            #expect(model.inputs.map(\.isOptional) == [false, true])
            let source = model.swiftSource(name: "2 Sleep", isPackage: false)
            #expect(source.contains("class _2_Sleep: @unchecked Sendable"))
            #expect(source.contains("func prediction(`cups_of_coffee`: Double, `restrict_`: Int64? = nil) throws -> _2_SleepOutput"))
            #expect(source.contains("featureName == \"cups of coffee\""))
            #expect(source.contains("var `odds`: [String: Double]"))
            #expect(source.contains("featureName == \"restrict\"") && source.contains("convenience init() {"))
            #expect(source.contains("forResource: \"2 Sleep\""))
        }
        #expect(MachineLearningModel.destination("/a/Sleep.mlpackage") == "Sleep.mlmodelc/model.mlmodel")
    }

    @Test func refusesOtherFiles() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/a.mlmodel").path
        try Files.writeIfChanged("version https://git-lfs", to: path)
        #expect(throws: SimBuildError.self) { try MachineLearningModel(path) }
    }
}
