#if canImport(MetalKit)
import MetalKit
#endif
import SwiftUI
import UIKit

// Cases that are hard to do fast, for comparing simulators. `-page` picks one:
//   shader                         a full-screen SwiftUI colorEffect that never rests
//   metal                          the same picture from an MTKView, where there is MetalKit
//   list, stack, table             5,000 rows in a List, a LazyVStack and a UITableView
// The list pages time themselves: "open" from the tap to the frame after the rows are there, "end" the same for a jump to
// the last row. The numbers are the main thread's share, in milliseconds. With `-started <seconds since 1970>` they also show
// "launch", the time from then until the first page was there.

let rowCount = 5000

func value(of name: String) -> String? {
    let all = ProcessInfo.processInfo.arguments
    return all.firstIndex(of: name).flatMap { $0 + 1 < all.count ? all[$0 + 1] : nil }
}

@main struct SpeedProbeApp: App {
    var body: some Scene {
        WindowGroup {
            switch value(of: "-page") ?? "list" {
            case "shader": Shaded().ignoresSafeArea()
            #if canImport(MetalKit)
            case "metal": SmokeView().ignoresSafeArea()
            #endif
            case let kind: Lists(kind: kind)
            }
        }
    }
}

/// Time from now until the second display refresh from here, by when the first one's work is done.
final class Stopwatch: NSObject {
    private var link: CADisplayLink?, start = 0.0, ticks = 0, done: (Int) -> Void = { _ in }
    func run(_ done: @escaping (Int) -> Void) {
        link?.invalidate()
        (start, ticks, self.done) = (ProcessInfo.processInfo.systemUptime, 0, done)
        link = CADisplayLink(target: self, selector: #selector(tick))
        link?.add(to: .main, forMode: .common)
    }
    @objc private func tick() {
        ticks += 1
        guard ticks == 2 else { return }
        link?.invalidate()
        done(Int((ProcessInfo.processInfo.systemUptime - start) * 1000))
    }
}

struct Lists: View {
    let kind: String
    @State private var isOpen = false
    @State private var target: Int?
    @State private var opened = "-"
    @State private var ended = "-"
    @State private var launched = "-"
    @State private var watch = Stopwatch()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Open") { watch.run { opened = "\($0)" }; isOpen = true }.accessibilityIdentifier("open")
                Button("End") { watch.run { ended = "\($0)" }; target = rowCount - 1 }.accessibilityIdentifier("end")
                Text("launch \(launched) open \(opened) end \(ended)").accessibilityIdentifier("result")
            }
            .frame(height: 44)
            if isOpen { rows } else { Color.clear }
        }
        .onAppear {
            guard let started = value(of: "-started").flatMap(Double.init) else { return }
            watch.run { _ in launched = "\(Int((Date().timeIntervalSince1970 - started) * 1000))" }
        }
    }
    @ViewBuilder private var rows: some View {
        if kind == "table" {
            Table(target: target)
        } else {
            ScrollViewReader { reader in
                Group {
                    if kind == "stack" {
                        ScrollView { LazyVStack(spacing: 0) { ForEach(0..<rowCount, id: \.self) { Row(index: $0).padding(.horizontal, 16).padding(.vertical, 8) } } }
                    } else {
                        List(0..<rowCount, id: \.self) { Row(index: $0) }.listStyle(.plain)
                    }
                }
                .onChange(of: target) { _, row in if let row { reader.scrollTo(row, anchor: .bottom) } }
            }
        }
    }
}

struct Row: View {
    let index: Int
    var body: some View {
        HStack(spacing: 12) {
            Circle().fill(Color(hue: Double(index % 20) / 20, saturation: 0.6, brightness: 0.9)).frame(width: 36, height: 36)
            VStack(alignment: .leading) {
                Text("Row \(index)")
                Text(index % 3 == 0 ? "A second line that says a little more" : "Short").font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}

struct Table: UIViewRepresentable {
    let target: Int?
    func makeCoordinator() -> Rows { Rows() }
    func makeUIView(context: Context) -> UITableView {
        let table = UITableView()
        table.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        table.dataSource = context.coordinator
        return table
    }
    func updateUIView(_ table: UITableView, context: Context) {
        guard let target, context.coordinator.shown != target else { return }
        context.coordinator.shown = target
        table.scrollToRow(at: IndexPath(row: target, section: 0), at: .bottom, animated: false)
    }
    final class Rows: NSObject, UITableViewDataSource {
        var shown = -1
        func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rowCount }
        func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
            let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
            var content = UIListContentConfiguration.subtitleCell()
            content.text = "Row \(indexPath.row)"
            content.secondaryText = indexPath.row % 3 == 0 ? "A second line that says a little more" : "Short"
            cell.contentConfiguration = content
            return cell
        }
    }
}

struct Shaded: View {
    private let start = Date()
    var body: some View {
        TimelineView(.animation) { context in
            GeometryReader { area in
                Rectangle().colorEffect(ShaderLibrary.smokeEffect(.float2(area.size), .float(context.date.timeIntervalSince(start))))
            }
        }
    }
}

#if canImport(MetalKit)
struct SmokeView: UIViewRepresentable {
    func makeCoordinator() -> Smoke { Smoke() }
    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: context.coordinator.device)
        view.delegate = context.coordinator
        view.preferredFramesPerSecond = 60
        context.coordinator.prepare(view.colorPixelFormat)
        return view
    }
    func updateUIView(_ view: MTKView, context: Context) {}

    final class Smoke: NSObject, MTKViewDelegate {
        let device = MTLCreateSystemDefaultDevice()!
        private lazy var queue = device.makeCommandQueue()!
        private var pipeline: MTLRenderPipelineState!
        private let start = ProcessInfo.processInfo.systemUptime

        func prepare(_ format: MTLPixelFormat) {
            let library = device.makeDefaultLibrary()!, description = MTLRenderPipelineDescriptor()
            description.vertexFunction = library.makeFunction(name: "cornerOf")
            description.fragmentFunction = library.makeFunction(name: "smoke")
            description.colorAttachments[0].pixelFormat = format
            pipeline = try! device.makeRenderPipelineState(descriptor: description)
        }
        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}
        func draw(in view: MTKView) {
            guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable, let buffer = queue.makeCommandBuffer(),
                  let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
            var size = SIMD2(Float(view.drawableSize.width), Float(view.drawableSize.height)), time = Float(ProcessInfo.processInfo.systemUptime - start)
            encoder.setRenderPipelineState(pipeline)
            encoder.setFragmentBytes(&size, length: MemoryLayout.size(ofValue: size), index: 0)
            encoder.setFragmentBytes(&time, length: MemoryLayout.size(ofValue: time), index: 1)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()
            buffer.present(drawable)
            buffer.commit()
        }
    }
}
#endif
