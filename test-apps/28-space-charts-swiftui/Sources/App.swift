import Charts
import Spatial
import SwiftUI

// Charts in space, new in iOS 26. `-page 0` to `5` choose what is shown, `-pose` where it is seen from.
struct Spot: Identifiable { let id: Int; var x: Double { Double(id * 37 % 50) / 10 }; var y: Double { Double(id * 23 % 41) }; var z: Double { Double(id * 11 % 30) - 15 }; var kind: String { ["Oak", "Elm", "Fir"][id % 3] } }
let spots = (0..<45).map { Spot(id: $0) }
let wave: (Double, Double) -> Double = { x, z in sin(4 * x) * cos(4 * z) / 2 }
let poses: [(String, Chart3DPose)] = [("default", .default), ("front", .front), ("back", .back), ("left", .left), ("right", .right), ("top", .top), ("bottom", .bottom)]

@main struct SpaceCharts: App { var body: some Scene { WindowGroup { Pages() } } }

struct Pages: View {
  @State private var pose = poses.first { $0.0 == UserDefaults.standard.string(forKey: "pose") }?.1 ?? .default
  var body: some View {
    VStack(spacing: 24) {
      switch UserDefaults.standard.integer(forKey: "page") {
      case 0:
        // Everything left as it is, and the pose as numbers.
        Chart3D(spots) { PointMark(x: .value("Width", $0.x), y: .value("Height", $0.y), z: .value("Depth", $0.z)) }.chart3DPose($pose)
        Text(String(format: "%.1f %.1f", pose.azimuth.degrees, pose.inclination.degrees)).monospacedDigit()
        ForEach(poses, id: \.0) { Text(String(format: "\($0.0) %.1f %.1f", $0.1.azimuth.degrees, $0.1.inclination.degrees)).font(.caption).monospacedDigit() }
      case 1:
        Chart3D { SurfacePlot(x: "X", y: "Y", z: "Z", function: wave) }.chart3DPose($pose)
        Chart3D { SurfacePlot(x: "X", y: "Y", z: "Z", function: wave).foregroundStyle(.heightBased) }.chart3DPose($pose)
      case 2:
        Chart3D { SurfacePlot(x: "X", y: "Y", z: "Z", function: wave).foregroundStyle(.normalBased) }.chart3DPose($pose)
        Chart3D { SurfacePlot(x: "X", y: "Y", z: "Z", function: wave).foregroundStyle(LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)).roughness(0) }
          .chart3DPose($pose).chartYScale(domain: -1...1).chartXScale(domain: -2...2).chartZScale(domain: -2...2).chart3DCameraProjection(.perspective)
      case 3:
        Chart3D(spots) { PointMark(x: .value("Width", $0.x), y: .value("Height", $0.y), z: .value("Depth", $0.z)).foregroundStyle(by: .value("Tree", $0.kind)) }.chart3DPose($pose)
          .chartXAxisLabel("Wide").chartYAxisLabel("High").chartZAxisLabel("Deep")
        Chart3D(spots) { PointMark(x: .value("Width", $0.x), y: .value("Height", $0.y), z: .value("Depth", $0.z)).symbol(.cube).symbolSize(0.08).foregroundStyle(.orange) }.chart3DPose($pose)
          .chartXScale(domain: 0...5, range: -0.5...0.5).chartYScale(domain: 0...50, range: -0.25...0.25).chartZScale(domain: -20...20, range: -0.5...0.5)
      case 4:
        Chart3D {
          PointMark(x: .value("X", 1), y: .value("Y", 1), z: .value("Z", 1)).symbol(.sphere).symbolSize(0.2).foregroundStyle(.red)
          PointMark(x: .value("X", 2), y: .value("Y", 1), z: .value("Z", 1)).symbol(.cube).symbolSize(0.2).foregroundStyle(.green)
          PointMark(x: .value("X", 3), y: .value("Y", 1), z: .value("Z", 1)).symbol(.cone).symbolSize(0.2).foregroundStyle(.blue)
          PointMark(x: .value("X", 2), y: .value("Y", 2), z: .value("Z", 2)).symbol(.cylinder).symbolSize(0.2).symbolRotation(Rotation3D(angle: .degrees(45), axis: .z)).foregroundStyle(.purple)
        }.chart3DPose($pose).chartXScale(domain: 0...4).chartYScale(domain: 0...3).chartZScale(domain: 0...3)
      default:
        Chart3D {
          RuleMark(x: .value("X", 0..<10), y: .value("Y", 5), z: .value("Z", 5)).foregroundStyle(.red)
          RuleMark(x: .value("X", 5), y: .value("Y", 0..<10), z: .value("Z", 5)).foregroundStyle(.green)
          RuleMark(x: .value("X", 5), y: .value("Y", 5), z: .value("Z", 0..<10)).foregroundStyle(.blue)
          RectangleMark(x: .value("X", 2..<8), y: .value("Y", 5), z: .value("Z", 2..<8)).foregroundStyle(.orange.opacity(0.5))
        }.chart3DPose($pose)
      }
    }
    .padding()
  }
}
