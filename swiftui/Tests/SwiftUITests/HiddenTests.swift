import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct HiddenTests {
    private let window = CGRect(x: 0, y: 0, width: 402, height: 874)
    private func glass(_ rect: CGRect) -> RenderNode {
        let host = phone(Text("A").frame(width: rect.width - 32, height: rect.height).padding(.horizontal, 16).glassEffect().position(x: rect.midX, y: rect.midY).ignoresSafeArea(), ios: 27)
        return host.render()
    }
    private func solid(_ path: Path, _ opacity: Float = 1) -> RenderNode {
        var node = RenderNode(id: 9_001, frame: CGRect(origin: .zero, size: window.size))
        node.content = .shape(path, .color(Color.Resolved(red: 1, green: 1, blue: 1, opacity: opacity)), ShapeDrawing())
        return node
    }
    private func count(_ node: RenderNode) -> Int {
        var n = node.children.map(count).reduce(0, +)
        if case .glass = node.content { n += 1 }
        return n
    }
    private func left(_ nodes: RenderNode...) -> Int {
        var root = RenderNode(id: 9_000, frame: window)
        root.children = nodes
        return count(root.withoutHidden(in: window))
    }
    @Test func glassBehindASheetIsLeftOut() {
        let bar = glass(CGRect(x: 16, y: 798, width: 370, height: 48)), top = glass(CGRect(x: 16, y: 62, width: 60, height: 44))
        let sheet = Path(roundedRect: CGRect(x: 0, y: 62, width: 402, height: 900), cornerRadius: 38)
        #expect(count(bar) == 1)
        #expect(left(bar, solid(sheet)) == 0)
        #expect(left(solid(sheet), bar) == 1)  // in front of it
        #expect(left(bar, solid(sheet, 0.9)) == 1)
        #expect(left(top, solid(sheet)) == 1)  // shows beside the round corner
        var moving = solid(sheet)
        moving.frame.origin.y = 700
        #expect(left(bar, moving) == 1)
        moving.frame.origin.y = 0
        moving.opacity = 0.5
        #expect(left(bar, moving) == 1)
    }
    @Test func aPageUnderARealSheet() {
        let page = Color.gray.ignoresSafeArea().safeAreaInset(edge: .bottom) { Text("Bar").frame(maxWidth: .infinity, minHeight: 52).glassEffect().padding(.horizontal, 16).padding(.bottom, 8) }
        let root = phone(page.sheet(isPresented: .constant(true)) { Form { Text("Row") } }, ios: 27).render()
        #expect(count(root) == 1 && count(root.withoutHidden(in: window)) == 0)
        let half = phone(page.sheet(isPresented: .constant(true)) { Text("A").presentationDetents([.medium]) }, ios: 27).render()
        #expect(count(half.withoutHidden(in: window)) == count(half))
    }
    private func shapes(_ nodes: RenderNode...) -> [RenderNode] {
        var root = RenderNode(id: 9_000, frame: window)
        root.children = nodes
        return root.withoutHidden(in: window).children
    }
    private func isGone(_ node: RenderNode) -> Bool { if case .group = node.content { node.children.isEmpty } else { false } }
    @Test func plainThingsUnderASheet() {
        let sheet = solid(Path(roundedRect: CGRect(x: 0, y: 62, width: 402, height: 900), cornerRadius: 38))
        // A background never hides itself, and only its upper part shows behind the sheet, with room for what reads around itself.
        let both = shapes(solid(Path(window)), sheet)
        #expect(!isGone(both[0]) && !isGone(both[1]) && both[1].clip == nil)
        let clip = both[0].clip?.boundingRect
        #expect(clip != nil && clip!.minY == 0 && clip!.width == 402 && clip!.height > 170 && clip!.height < 190)
        #expect(shapes(solid(Path(window)))[0].clip == nil)
        #expect(isGone(shapes(solid(Path(CGRect(x: 40, y: 300, width: 200, height: 200))), sheet)[0]))
        #expect(!isGone(shapes(solid(Path(CGRect(x: 40, y: 130, width: 200, height: 200))), sheet)[0]))
        #expect(!isGone(shapes(sheet, solid(Path(CGRect(x: 40, y: 300, width: 200, height: 200))))[1]))
        // A shadow reaches further than what throws it.
        func card(_ radius: CGFloat) -> RenderNode {
            var node = RenderNode(id: 9_002, frame: window)
            node.children = [solid(Path(CGRect(x: 40, y: 300, width: 200, height: 200)))]
            node.shadow = ShadowEffect(color: Color.Resolved(red: 0, green: 0, blue: 0, opacity: 1), radius: radius, offset: .zero)
            return node
        }
        #expect(isGone(shapes(card(20), sheet)[0]))
        #expect(!isGone(shapes(card(60), sheet)[0]))
    }
    @Test func aShaderUnderASheetDrawsOnlyWhatShows() {
        let sheet = solid(Path(roundedRect: CGRect(x: 0, y: 62, width: 402, height: 900), cornerRadius: 38))
        var sky = solid(Path(window))
        sky.shaders = [ShaderEffect(shader: Shader(function: ShaderFunction(library: .default, name: "sky"), arguments: []).resolve(in: EnvironmentValues()), kind: .color)]
        let alone = shapes(sky)[0]
        #expect(alone.shaders.count == 1 && alone.clip == nil)
        let under = shapes(sky, sheet)[0], clip = under.clip?.boundingRect
        #expect(under.shaders.isEmpty && under.children.count == 1 && under.children[0].shaders.count == 1)
        #expect(clip.map { $0.minY == 0 && $0.width == 402 && $0.height > 170 && $0.height < 190 } == true)
        #expect(isGone(shapes(sky, solid(Path(window)))[0]))
        // The page is smaller while it is under the sheet.
        var page = RenderNode(id: 9_003, frame: window)
        page.children = [sky]
        page.transforms = [.scale(x: 0.9, y: 0.9, anchor: .top)]
        let small = shapes(page, sheet)[0]
        #expect(small.transforms == page.transforms && small.children[0].children.count == 1)
        #expect(small.children[0].clip.map { $0.boundingRect.maxY > 190 && $0.boundingRect.maxY < 200 } == true)
        // Nothing in it hides what lies behind it.
        #expect(!isGone(shapes(solid(Path(CGRect(x: 40, y: 300, width: 200, height: 200))), page)[0]))
        page.transforms = [.rotation(radians: 0.1, anchor: .center)]
        #expect(shapes(page, sheet)[0].children[0].shaders.count == 1)
    }
    @Test func whatShowsFurtherOutStays() {
        let sheet = solid(Path(CGRect(x: 0, y: 200, width: 402, height: 674)))
        // The thing that throws the shadow stays, not only the group around it.
        var group = RenderNode(id: 9_002, frame: window)
        group.children = [solid(Path(CGRect(x: 40, y: 300, width: 200, height: 200)))]
        group.shadow = ShadowEffect(color: Color.Resolved(red: 0, green: 0, blue: 0, opacity: 1), radius: 80, offset: .zero)
        #expect(shapes(group, sheet)[0].children.first.map(isGone) == false)
        group.shadow = nil
        group.blurRadius = 150
        #expect(shapes(group, sheet)[0].children.first.map(isGone) == false)
        group.blurRadius = 2
        #expect(shapes(group, sheet)[0].children.first.map(isGone) == true)
        var alone = solid(Path(CGRect(x: 40, y: 300, width: 200, height: 200)))
        alone.blurRadius = 150
        #expect(!isGone(shapes(alone, sheet)[0]))
        alone.clip = Path(CGRect(x: 40, y: 300, width: 200, height: 200))
        #expect(!isGone(shapes(alone, sheet)[0]))
    }
    @Test func aClippedCoverHidesOnlyInsideItsClip() {
        let bar = glass(CGRect(x: 16, y: 798, width: 370, height: 48))
        var cover = solid(Path(window))
        cover.clip = Path(CGRect(x: 0, y: 0, width: 402, height: 820))
        #expect(left(bar, cover) == 1)
        cover.clip = Path(CGRect(x: 0, y: 300, width: 402, height: 574))
        #expect(left(bar, cover) == 0)
        cover.clip = Path(ellipseIn: window)
        #expect(left(bar, cover) == 1)
    }
    @Test func solidPartsLieInside() {
        for path in [Path(ellipseIn: window), Path(roundedRect: window, cornerRadius: 60), Path(roundedRect: window, cornerRadius: 60, style: .circular), Capsule().path(in: CGRect(x: 0, y: 0, width: 300, height: 80))] {
            for part in path.solidParts {
                for x in [part.minX + 0.1, part.midX, part.maxX - 0.1] { for y in [part.minY + 0.1, part.midY, part.maxY - 0.1] { #expect(path.contains(CGPoint(x: x, y: y))) } }
            }
        }
        #expect(Path(roundedRect: window, cornerRadius: 60).solidParts.contains { $0.width == 402 && $0.height > 650 })
        var bow = Path()
        bow.addLines([CGPoint(x: 0, y: 0), CGPoint(x: 400, y: 400), CGPoint(x: 400, y: 0), CGPoint(x: 0, y: 400)])
        bow.closeSubpath()
        #expect(bow.solidParts.isEmpty)
        // Filling closes what is open: half of this is empty.
        var open = Path()
        open.addLines([CGPoint(x: 0, y: 0), CGPoint(x: 400, y: 0), CGPoint(x: 400, y: 400)])
        #expect(open.solidParts.isEmpty)
        open.move(to: .zero)
        #expect(open.solidParts.isEmpty)
        var square = Path()
        square.addLines([CGPoint(x: 0, y: 0), CGPoint(x: 400, y: 0), CGPoint(x: 400, y: 400), CGPoint(x: 0, y: 400)])
        #expect(!square.solidParts.isEmpty)
    }
}
