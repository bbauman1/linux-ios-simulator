import SwiftUI
@main struct ShaderApp: App { var body: some Scene { WindowGroup { ContentView() } } }
struct ContentView: View {
    var body: some View {
        VStack(spacing: 24) {
            Text("Checkers").font(.system(size: 60, weight: .heavy)).foregroundStyle(.blue).colorEffect(ShaderLibrary.checkers(.float(6), .color(.orange)))
            Text("Wave").font(.system(size: 60, weight: .heavy)).distortionEffect(ShaderLibrary.wave(.float(1), .boundingRect), maxSampleOffset: CGSize(width: 0, height: 6))
            Text("Split").font(.system(size: 60, weight: .heavy)).foregroundStyle(.white).padding().background(.black).layerEffect(ShaderLibrary.split(.float(4)), maxSampleOffset: CGSize(width: 4, height: 0))
            Circle().fill(ShaderLibrary.rings(.boundingRect, .colorArray([.red, .yellow, .green]))).frame(width: 160, height: 160)
            RoundedRectangle(cornerRadius: 20).stroke(ShaderLibrary.rings(.boundingRect, .colorArray([.purple, .cyan])), lineWidth: 16).frame(width: 200, height: 80)
            Color.gray.frame(width: 200, height: 60).visualEffect { $0.colorEffect(ShaderLibrary.checkers(.float($1.size.width / 10), .color(.primary))) }
            Text("Missing").colorEffect(ShaderLibrary.nothing()).rotationEffect(.degrees(20))
        }
    }
}
