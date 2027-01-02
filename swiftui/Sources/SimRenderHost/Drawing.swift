import Foundation
@_implementationOnly import SimRender
@_implementationOnly import SimSymbols
@_spi(Host) import SwiftUI

/// Draws the core's render nodes with the rendering engine.
/// What each piece of glass keeps between frames, by node. These are pictures as large as the glass.
final class KeptGlass {
    private var all: [Int: (cache: OpaquePointer, unused: Int)] = [:]
    /// Those of the views that draw the other parts of the same content. A piece can move from one to another.
    var others: () -> [KeptGlass] = { [] }
    func cache(for id: Int) -> OpaquePointer {
        let cache = all[id]?.cache ?? others().lazy.compactMap { $0.all[id]?.cache }.first.map { OpaquePointer(sr_retain(UnsafeMutableRawPointer($0))) } ?? sr_glass_cache_create()!
        all[id] = (cache, 0)
        return cache
    }
    /// Call after each drawing. Lets go of what two in a row didn't ask for: after the first, another view can still take it over.
    func dropUnused() {
        for (id, entry) in all {
            if entry.unused < 2 { all[id]!.unused += 1 } else { sr_release(UnsafeMutableRawPointer(entry.cache)); all[id] = nil }
        }
    }
    var count: Int { all.count }
    deinit { for entry in all.values { sr_release(UnsafeMutableRawPointer(entry.cache)) } }
}

@MainActor final class Drawing {
    let text: RenderTextEngine, assets: AssetCatalog
    private var glass = KeptGlass()
    init(text: RenderTextEngine, assets: AssetCatalog) {
        (self.text, self.assets) = (text, assets)
        OffscreenDrawing.draw = { Self.pixels($0, $1, $2, isOpaque: $3, text, assets) }
    }
    /// A picture of its own, for `ImageRenderer`.
    private static func pixels(_ root: RenderNode, _ size: CGSize, _ scale: CGFloat, isOpaque: Bool, _ text: RenderTextEngine, _ assets: AssetCatalog) -> PixelImage? {
        let width = Int((size.width * scale).rounded(.up)), height = Int((size.height * scale).rounded(.up))
        guard width > 0, height > 0, let context = sr_context_create_bitmap(Int32(width), Int32(height), Double(scale)) else { return nil }
        defer { sr_release(UnsafeMutableRawPointer(context)) }
        if isOpaque {
            sr_context_set_fill_color(context, SrColor(r: 0, g: 0, b: 0, a: 1))
            sr_context_fill_rect(context, SrRect(CGRect(origin: .zero, size: size)))
        }
        Drawing(text: text, assets: assets).draw(root, in: context)
        guard let image = sr_context_copy_image(context) else { return nil }
        defer { sr_release(UnsafeMutableRawPointer(image)) }
        var pixels = Data(count: width * height * 4)
        pixels.withUnsafeMutableBytes { _ = sr_image_read_rgba(image, $0.baseAddress, Int64(width) * 4, true) }
        return PixelImage(width: width, height: height, rgba: pixels)
    }
    private var memory: [UInt8] = []
    /// The last few mesh gradients. One that rests keeps its picture, and what the engine keeps for that picture stays good too.
    private var meshes: [(mesh: Paint.Mesh, width: Int, height: Int, image: OpaquePointer)] = []
    private func picture(of mesh: Paint.Mesh, width: Int, height: Int) -> OpaquePointer? {
        if let known = meshes.firstIndex(where: { $0.width == width && $0.height == height && $0.mesh == mesh }) {
            meshes.append(meshes.remove(at: known))
        } else {
            guard let image = mesh.numbers({ sr_image_create_mesh($0, $1, $2, $3, $4, $5, $6, Int32(width), Int32(height)) }) else { return nil }
            if meshes.count == 6 { sr_release(UnsafeMutableRawPointer(meshes.removeFirst().image)) }
            meshes.append((mesh, width, height, image))
        }
        return meshes.last?.image
    }
    deinit {
        for known in meshes { sr_release(UnsafeMutableRawPointer(known.image)) }
    }

    /// A picture of one frame, drawn the way a running app draws it.
    func image(of root: RenderNode, size: CGSize, scale: CGFloat, background: SrColor, over: ((OpaquePointer) -> Void)? = nil) -> OpaquePointer {
        let width = Int((size.width * scale).rounded()), height = Int((size.height * scale).rounded())
        // Kept between frames, since getting this much memory from the system takes a while.
        if memory.count != width * height * 4 { memory = [UInt8](repeating: 0, count: width * height * 4) }
        return memory.withUnsafeMutableBytes { bytes in
            draw(root, into: bytes.baseAddress!, width: width, height: height, size: size, scale: scale, background: background) { over?($0) }
            return sr_image_create_rgba(bytes.bindMemory(to: UInt8.self).baseAddress!, Int32(width), Int32(height), Int64(width * 4), true, Double(scale))!
        }
    }
    /// On memory of the caller, red, green, blue and alpha in each row without gaps.
    func draw(_ root: RenderNode, into pixels: UnsafeMutableRawPointer, width: Int, height: Int, size: CGSize, scale: CGFloat, background: SrColor, over: (OpaquePointer) -> Void) {
        start(root, into: pixels, width: width, height: height, size: size, scale: scale, background: background, over: over, done: nil, user: nil)
        sr_drawing_wait()
    }
    /// The same, but it only notes down what to draw. The engine draws that on a thread of its own, and calls `done` there.
    /// `sr_drawing_wait` waits for it.
    func start(_ root: RenderNode, into pixels: UnsafeMutableRawPointer, width: Int, height: Int, size: CGSize, scale: CGFloat, background: SrColor, over: (OpaquePointer) -> Void, done: SrDone?, user: UnsafeMutableRawPointer?) {
        guard let context = sr_context_create_later_on(pixels, Int32(width), Int32(height), Int64(width) * 4, Double(scale)) else { return }
        defer { sr_release(UnsafeMutableRawPointer(context)) }
        sr_context_set_fill_color(context, background)
        sr_context_fill_rect(context, SrRect(CGRect(origin: .zero, size: size)))
        draw(root.withoutHidden(in: CGRect(origin: .zero, size: size)), in: context)
        over(context)
        sr_context_draw_start(context, done, user)
    }
    /// Draws one whole frame, or the whole of a view that keeps its glass itself.
    func draw(_ root: RenderNode, in context: OpaquePointer, keeping own: KeptGlass? = nil) {
        let shared = glass
        if let own { glass = own }
        defer { glass = shared }
        draw(root, context)
        glass.dropUnused()
    }

    private func draw(_ node: RenderNode, _ context: OpaquePointer) { draw(node, context, Spread()) }
    private func draw(_ node: RenderNode, _ context: OpaquePointer, _ outer: Spread) {
        // Springs take a while to come to rest. What they still change here is less than one step of a pixel's 255.
        guard node.opacity > 0.0019 else { return }
        var node = node.collectingGlass(), spread = outer
        let ground = self.ground
        defer { self.ground = ground }
        if let dark = node.glassBelow { self.ground = dark }
        if node.blurRadius < 0.03 { node.blurRadius = 0 }
        if node.colors?.changesNothing == true { node.colors = nil }  // a filter at rest, such as brightness(0), needs no layer
        // One that is animated from or to nothing would still cost a layer.
        if let shadow = node.shadow, shadow.color.opacity < 0.001 { node.shadow = nil }
        // Interactive glass has one for growing under a finger.
        node.transforms.removeAll { if case .scale(let x, let y, _) = $0 { x == 1 && y == 1 } else { false } }
        for i in node.transforms.indices { if case .rotation3D(let radians, let axis, let center, let z, let perspective) = node.transforms[i], let flat = Self.flat(radians, axis, center, Double(z), perspective, node.frame.size) { node.transforms[i] = .matrix(flat) } }
        node.transforms.removeAll { if case .matrix(let m) = $0 { m == [1, 0, 0, 0, 1, 0, 0, 0, 1] } else { false } }
        if node.spreadsEffects, spread.canTake(node) { spread.take(from: &node) }
        if node.castsNoShadow { spread.shadows = [] }
        sr_context_save(context)
        defer { sr_context_restore(context) }
        sr_context_translate(context, Double(node.frame.minX), Double(node.frame.minY))
        if !spread.isEmpty {
            // Glass and materials have to see the page also while they grow, so they don't get a layer with a shadow then.
            if !node.transforms.isEmpty, node.transforms.allSatisfy({ if case .scale = $0 { true } else { false } }), hasMaterial(node) {
                var still = node
                still.transforms = []
                if !Spread.joins(still) {
                    node.transforms.reversed().forEach { apply($0, node, context) }
                    node = still
                }
            }
            if !Spread.joins(node) {
                for child in node.children { draw(child, context, spread) }
                return
            }
            if let layers = begin(spread, &node, context) {
                node.frame.origin = .zero
                if layers > 0 { (self.ground, node.glassBelow) = (nil, nil) }
                draw(node, context)
                for _ in 0..<layers { sr_context_end_layer(context) }
                return
            }
        }
        if let index = node.transforms.lastIndex(where: { switch $0 { case .rotation3D, .wheel: true; case .matrix(let m): !Self.isAffine(m); default: false } }) {
            node.transforms[(index + 1)...].reversed().forEach { apply($0, node, context) }
            drawProjected(node, node.transforms[index], rest: Array(node.transforms[..<index]), context)
            return
        }
        // The last modifier is the outermost one.
        node.transforms.reversed().forEach { apply($0, node, context) }
        drawContent(node, context)
    }
    /// Blurs, shadows and opacity on their way to the things that they apply to one by one. Measured on iOS 18.0 with test app 18.
    private struct Spread {
        /// The innermost first.
        var shadows: [ShadowEffect] = [], opacity = 1.0
        /// It goes inside of the shadows.
        var blur: CGFloat = 0, blurIsOpaque = false
        var isEmpty: Bool { shadows.isEmpty && opacity == 1 && blur == 0 }
        /// A shadow inside of a blur is blurred together with what casts it. And a blur of many things is a single one, which takes a lot less time.
        func canTake(_ node: RenderNode) -> Bool { !(blur > 0 && node.shadow != nil) && (node.blurRadius == 0 || node.blurIsOpaque || Self.parts(node, upTo: 25) < 25) }
        private static func parts(_ node: RenderNode, upTo limit: Int) -> Int {
            if case .group = node.content {} else { return 1 }
            var count = 0
            for child in node.children where count < limit { count += parts(child, upTo: limit - count) }
            return count
        }
        mutating func take(from node: inout RenderNode) {
            opacity *= node.opacity
            if let shadow = node.shadow { shadows.insert(shadow, at: 0) }
            blur = hypot(blur, node.blurRadius)
            blurIsOpaque = blurIsOpaque || node.blurIsOpaque
            (node.opacity, node.shadow, node.blurRadius, node.blurIsOpaque) = (1, nil, 0, false)
        }
        /// Whether the effects apply to the node as a whole. Moving things doesn't join them, but turning or scaling does.
        static func joins(_ node: RenderNode) -> Bool {
            if case .group = node.content {} else { return true }
            return !node.transforms.isEmpty || node.clip != nil || node.mask != nil || node.opacity < 1 || node.shadow != nil || node.blurRadius > 0 || node.colors != nil || node.softEdge != nil || !node.shaders.isEmpty
                || node.blendMode.map { $0 != .normal } == true || node.compositing != nil || node.glassBlend != nil
        }
    }
    /// Prepares drawing the node with these effects. Returns how many layers to end afterwards, or nil if the node takes care of the rest.
    private func begin(_ spread: Spread, _ node: inout RenderNode, _ context: OpaquePointer) -> Int? {
        let opacity = spread.opacity
        // A material shows what is behind it, but not its own shadow.
        let sees: Path? = switch node.content {
        case .shape(let path, .material, let drawing) where drawing.stroke == nil: path
        case .glass(let glass): Path { path in for shape in glass.shapes { if let outline = shape.placedOutline { path.addPath(outline) } else { path.addRoundedRect(in: shape.rect, cornerSize: CGSize(width: shape.cornerRadius, height: shape.cornerRadius)) } } }
        default: nil
        }
        if let sees, node.clip == nil, node.mask == nil, node.transforms.isEmpty {
            for shadow in spread.shadows.reversed() { drawShadow(shadow, of: sees, opacity, context) }
            node.opacity *= opacity
            node.blurRadius = hypot(node.blurRadius, spread.blur)
            return nil
        }
        // A card: a material behind other things, cut to a shape or drawn as one group. The shape is what casts the shadow.
        if !spread.shadows.isEmpty, let shape = cardShape(node) {
            // One that fades has its shadow under it too. Measured on iOS 18.0 and 27.2 with the page "cards" of test app 18.
            for shadow in spread.shadows.reversed() { drawShadow(shadow, of: shape, opacity, context, isBelow: opacity < 1) }
            node.opacity *= opacity
            node.blurRadius = hypot(node.blurRadius, spread.blur)
            return nil
        }
        // One thing needs no layer to fade.
        if spread.shadows.isEmpty, spread.blur == 0, node.transforms.isEmpty, node.children.isEmpty, case .shape(let path, let paint, let drawing) = node.content {
            node.content = .shape(path, paint.opacity(opacity), drawing)
            return nil
        }
        if spread.shadows.isEmpty, hasMaterial(node) { node.opacity *= opacity; node.blurRadius = hypot(node.blurRadius, spread.blur); return nil }
        // A layer with a shadow ignores the opacity, so that gets one of its own.
        var layers = beginBlend(&node, context)
        if opacity < 1 {
            sr_context_set_alpha(context, opacity)
            sr_context_begin_layer(context)
            layers += 1
        }
        for shadow in spread.shadows.reversed() {
            sr_context_set_view_shadow(context, SrSize(width: shadow.offset.width, height: shadow.offset.height), Double(shadow.radius) * 2, SrColor(shadow.color))
            sr_context_begin_layer(context)
            layers += 1
        }
        if spread.blur > 0 {
            if spread.blurIsOpaque {
                // As if the edges went on outside: what the blur let through is made solid again.
                let area = SrRect(CGRect(origin: .zero, size: node.frame.size))
                sr_context_clip_rect(context, area)
                sr_context_set_fill_color(context, SrColor(r: 0, g: 0, b: 0, a: 1))
                sr_context_fill_rect(context, area)
                sr_context_begin_filter_layer(context, 0, ColorMatrix.solid.values)
                layers += 1
            }
            sr_context_begin_filter_layer(context, Double(spread.blur), nil)
            layers += 1
        }
        return layers
    }
    /// Mixes with what is behind it outside of all other layers, since inside of one for opacity or a shadow there is nothing to mix with.
    private func beginBlend(_ node: inout RenderNode, _ context: OpaquePointer) -> Int {
        guard let mode = node.blendMode, mode != .normal else { return 0 }
        node.blendMode = nil
        sr_context_set_blend_mode(context, Self.blend(mode))
        sr_context_begin_layer(context)
        return 1
    }
    /// The part of the shadow outside the shape.
    private func drawShadow(_ shadow: ShadowEffect, of path: Path, _ opacity: Double, _ context: OpaquePointer, isBelow: Bool = false) {
        let reach = shadow.radius * 3 + max(abs(shadow.offset.width), abs(shadow.offset.height))
        var outside = Path(path.boundingRect.insetBy(dx: -reach, dy: -reach))
        if !isBelow { outside.addPath(path) }
        sr_context_save(context)
        withPath(outside) { sr_context_clip_path(context, $0, true) }
        // Out of sight, so that only the shadow is drawn.
        let aside = isBelow ? path.boundingRect.width + reach * 2 + 100 : 0, path = isBelow ? path.offsetBy(dx: aside, dy: 0) : path
        sr_context_set_view_shadow(context, SrSize(width: shadow.offset.width - aside, height: shadow.offset.height), Double(shadow.radius) * 2, SrColor({ var color = shadow.color; color.opacity *= Float(opacity); return color }()))
        sr_context_set_fill_color(context, SrColor(r: 0, g: 0, b: 0, a: 1))
        withPath(path) { sr_context_draw_path(context, $0, UInt32(SR_DRAW_FILL)) }
        sr_context_restore(context)
    }
    /// Whether the glass that is being drawn on is dark. Nil where there is none, or where a layer hides it.
    private var ground: Bool?
    /// How much shows of what is drawn on glass while it fades. It has no layer for that, because the glass has to stay in sight.
    private var strength = 1.0
    /// Inside of a layer that lets what is below through.
    private var isBlending = false
    /// Draws something in a system color so that the glass below changes it.
    private func onGlass(_ paint: Paint?, _ area: @autoclosure () -> CGRect, _ context: OpaquePointer, _ content: () -> Void) {
        let gray: SwiftUI.Color.Resolved? = if case .color(let color) = paint, color.materialGray > 1 { color } else { nil }
        guard gray != nil || ground != nil && paint?.followsGlass == true else { return content() }
        let ground = ground, dark = gray.map { $0.red > 0.5 } ?? ground ?? false
        sr_context_save(context)
        // The blend takes a layer as large as the clip.
        sr_context_clip_rect(context, SrRect(area()))
        let isLabel = paint?.isGlassLabel == true
        if let gray {
            let row = gray.materialGray > 3 ? 4 : Int(gray.materialGray - 2) + (gray.materialThickness == 1 ? 5 : Int(gray.materialGray - 2) + (gray.materialThickness == 0 ? 0 : 1))
            sr_context_set_blend_mode(context, SrBlendMode(rawValue: SR_BLEND_MATERIAL_TEXT_LIGHT.rawValue + numericCast(row * 2 + (dark ? 1 : 0))))
        } else { sr_context_set_blend_mode(context, isLabel ? (dark ? SR_BLEND_GLASS_SECOND_DARK : SR_BLEND_GLASS_SECOND_LIGHT) : dark ? SR_BLEND_GLASS_TINT_DARK : SR_BLEND_GLASS_TINT_LIGHT) }
        sr_context_begin_layer(context)
        let strength = strength
        (self.ground, self.strength) = (nil, 1)  // the layer hides it
        if strength < 1 { sr_context_set_alpha(context, strength); sr_context_begin_layer(context) }
        let wasBlending = isBlending
        isBlending = true
        defer { isBlending = wasBlending }
        content()
        if strength < 1 { sr_context_end_layer(context) }
        (self.ground, self.strength) = (ground, strength)
        sr_context_end_layer(context)
        sr_context_restore(context)
    }
    private func drawContent(_ node: RenderNode, _ context: OpaquePointer) {
        var node = node
        if node.glassBlend?.isPanelShadow == true, node.opacity < 1 {
            node.children = node.children.map { var child = $0; child.opacity *= node.opacity; return child }
            node.opacity = 1
        }
        // Text and symbols in a system color fade with what they add to the glass. Others get a layer below.
        let before = strength, isLabel = node.children.isEmpty && (ground != nil && node.isLabelOnGlass || node.isLabelOnMaterial)
        defer { strength = before }
        if isLabel, node.opacity < 1, node.shadow == nil, node.mask == nil, node.blurRadius == 0, node.colors == nil, node.compositing == nil, node.glassBlend == nil, node.shaders.isEmpty, node.softEdge == nil, node.blendMode == nil || node.blendMode == .normal { (strength, node.opacity) = (strength * node.opacity, 1) }
        // Materials and glass see only their own layer, so they fade by themselves instead of with one.
        if node.opacity < 1, node.shadow == nil, node.mask == nil, node.isPlainLabel ? false : hasMaterial(node) {
            let opacity = node.opacity
            node.opacity = 1
            if case .shape(let path, let paint, let drawing) = node.content { node.content = .shape(path, paint.opacity(opacity), drawing) }
            if case .glass(var glass) = node.content { glass.opacity *= opacity; node.content = .glass(glass) }
            node.children = node.children.map { var child = $0; child.opacity *= opacity; return child }
        }
        // The same goes for a blur: glass has one of its own, and materials are blurred enough already.
        if node.blurRadius > 0, node.shadow == nil, node.mask == nil, node.colors == nil, hasMaterial(node) {
            let radius = node.blurRadius
            node.blurRadius = 0
            if case .glass(var glass) = node.content {
                if glass.light == .only { return }
                (glass.light, glass.blur) = (.included, hypot(glass.blur, radius))
                node.content = .glass(glass)
            }
            node.children = node.children.map { var child = $0; child.blurRadius = hypot(child.blurRadius, radius); return child }
        }
        var layers = beginBlend(&node, context)
        if node.opacity < 1 || node.shadow != nil {
            sr_context_set_alpha(context, node.opacity)
            if let shadow = node.shadow {
                sr_context_set_view_shadow(context, SrSize(width: shadow.offset.width, height: shadow.offset.height), Double(shadow.radius) * 2, SrColor(shadow.color))
            }
            sr_context_begin_layer(context)
            layers += 1
        }
        if let blend = node.glassBlend {
            sr_context_set_blend_mode(context, blend.isPanelShadow ? SR_BLEND_MENU_SHADOW : blend.isGlow ? SR_BLEND_COLOR_DODGE : blend.isLabel ? (blend.isDark ? SR_BLEND_GLASS_LABEL_DARK : SR_BLEND_GLASS_LABEL_LIGHT) : blend.isFill ? (blend.isDark ? SR_BLEND_GLASS_FILL_DARK : SR_BLEND_GLASS_FILL_LIGHT) : (blend.isDark ? SR_BLEND_GLASS_TINT_DARK : SR_BLEND_GLASS_TINT_LIGHT))
            sr_context_begin_layer(context)
            layers += 1
        }
        // A material in a group still shows the page behind it.
        if let mode = node.compositing, mode != .group || !hasMaterial(node) {
            sr_context_set_blend_mode(context, Self.blend(mode))
            sr_context_begin_layer(context)
            layers += 1
        }
        if node.blurRadius > 0 || node.colors != nil {
            if let colors = node.colors { colors.values.withUnsafeBufferPointer { sr_context_begin_filter_layer(context, Double(node.blurRadius), $0.baseAddress) } } else { sr_context_begin_filter_layer(context, Double(node.blurRadius), nil) }
            layers += 1
        }
        if let edge = node.softEdge {
            if edge.isSideways { sr_context_begin_side_blur_layer(context, SrRect(edge.area), edge.towardsEnd, Double(edge.fade), edge.blurs.last ?? 0) } else { sr_context_begin_edge_layer(context, SrRect(edge.area), edge.towardsEnd, Double(edge.fade), edge.blurs, edge.strengths, edge.glows, Double(edge.glowRadius), Int32(edge.blurs.count)) }
            layers += 1
        }
        for effect in node.shaders.reversed() {
            withShader(effect.shader, node.frame.size) {
                let kind = switch effect.kind { case .color: SR_SHADER_COLOR; case .distortion: SR_SHADER_DISTORTION; case .layer: SR_SHADER_LAYER }
                sr_context_begin_shader_layer(context, $0, kind, SrRect(CGRect(origin: .zero, size: node.frame.size)), SrSize(width: Double(effect.reach.width), height: Double(effect.reach.height)))
            }
            layers += 1
        }
        if let mask = node.mask {
            var isClip = false
            // One plain shape clips the layer, which saves a second one for the mask.
            if let (shape, at) = Self.plainShape(mask) {
                sr_context_translate(context, Double(at.x), Double(at.y))
                if case .shape(let path, _, let drawing) = shape.content { withPath(path) { sr_context_clip_path(context, $0, drawing.evenOdd) } }
                sr_context_translate(context, -Double(at.x), -Double(at.y))
                node.mask = nil
                isClip = hasMaterial(node)  // which then sees the page
            }
            if !isClip {
                sr_context_begin_layer(context)
                layers += 1
            }
        }
        if let clip = node.clip {
            if let rect = clip.plainRect { sr_context_clip_rect(context, SrRect(rect)) }
            else { withPath(clip) { sr_context_clip_path(context, $0, node.clipsEvenOdd) } }
        }
        let below = ground
        defer { ground = below }
        if layers > 0 { ground = nil }
        switch node.content {
        case .group: break
        case .shape(let path, let paint, let drawing):
            let line = drawing.stroke.map { $0.lineWidth * max(1, $0.miterLimit) } ?? 0
            let paint = drawing.blendsNumbers ? paint : paint.perceptual
            if case .color(let gray) = paint, gray.vibrancy > 0 {
                // On glass, adds or takes the same light from every color below. In a layer of its own the glass is out of reach.
                let isDark = gray.red > 0.5, onMaterial = gray.materialGray > 0, color = Paint.color(isDark && !onMaterial ? .init(red: 1, green: 1, blue: 1, opacity: paint.vibrancy) : .init(red: 0, green: 0, blue: 0, opacity: paint.vibrancy))
                sr_context_save(context)
                sr_context_set_blend_mode(context, onMaterial ? materialBlends[min(Int(gray.materialGray), 3) - 1][isDark ? 1 : 0] : isDark ? SR_BLEND_PLUS_LIGHTER : SR_BLEND_PLUS_DARKER)
                draw(path, color, drawing, size: node.frame.size, context)
                sr_context_restore(context)
                break
            }
            onGlass(paint, path.boundingRect.insetBy(dx: -line - 1, dy: -line - 1), context) { draw(path, paint, drawing, size: node.frame.size, context) }
        case .glass(let glass): draw(glass, id: node.id, context)
        case .text(let string):
            text.draw(string, size: node.frame.size, in: context, onGlass: ground != nil) { [self] paint, content in
                if paint.isSolid { onGlass(paint, CGRect(origin: .zero, size: node.frame.size).insetBy(dx: -20, dy: -20), context, content) } else { cover(paint, node.frame.size, context, content) }
            } drawImage: { [self] image, rect in
                sr_context_save(context)
                sr_context_translate(context, Double(rect.minX), Double(rect.minY))
                draw(image.source, image.drawing, CGRect(origin: .zero, size: rect.size), context)
                sr_context_restore(context)
            }
        case .image(let source, let drawing): draw(source, drawing, CGRect(origin: .zero, size: node.frame.size), context)
        }
        // Glass that goes on into a soft edge has to see the page there without its own other half.
        for strip in node.children where !strip.isPlain {
            guard let faded = strip.children.first, let edge = faded.softEdge, strip.children.count == 1, hasMaterial(faded) else { continue }
            sr_context_keep_page(context, SrRect(edge.area), edge.towardsEnd)
            // And materials in the sharp part look around as well, so that goes on a little. The edge puts the page back.
            if var sharp = node.children[0].clip?.plainRect {
                let more = min(60, edge.area.height)
                if edge.towardsEnd, sharp.maxY == edge.area.minY { sharp.size.height += more } else if !edge.towardsEnd, sharp.minY == edge.area.maxY { sharp.origin.y -= more; sharp.size.height += more }
                node.children[0].clip = Path(sharp)
            }
        }
        for child in node.children {
            // A canvas can have thousands of shapes.
            if child.isPlain, child.opacity == 1, child.clip == nil, case .shape(let path, .color(let color), let drawing) = child.content {
                let origin = child.frame.origin
                if origin != .zero { sr_context_translate(context, Double(origin.x), Double(origin.y)) }
                draw(path, .color(color), drawing, size: child.frame.size, context)
                if origin != .zero { sr_context_translate(context, -Double(origin.x), -Double(origin.y)) }
            } else { draw(child, context) }
        }
        if let mask = node.mask {
            sr_context_save(context)
            sr_context_set_blend_mode(context, SR_BLEND_DESTINATION_IN)
            sr_context_begin_layer(context)
            for child in mask { draw(child, context) }
            sr_context_end_layer(context)
            sr_context_restore(context)
        }
        for _ in 0..<layers { sr_context_end_layer(context) }
    }
    private func draw(_ drawing: GlassDrawing, id: Int, _ context: OpaquePointer) {
        // Typed step by step, because the compiler gives up on one long expression.
        var outlines: [OpaquePointer] = []
        defer { for path in outlines { sr_release(UnsafeMutableRawPointer(path)) } }
        let shapes = drawing.shapes.map { shape -> SrGlassShape in
            let outline = shape.placedOutline.map(renderPath)
            if let outline { outlines.append(outline) }
            let bottom: Double = shape.bottomRadius.map { max(Double($0), 0.01) } ?? 0
            let at = Double(shape.arrow?.at ?? 0), height = Double(shape.arrow?.height ?? 0)
            return SrGlassShape(rect: SrRect(shape.rect), corner_radius: Double(shape.cornerRadius), bottom_radius: bottom,
                                arrow_side: shape.arrow?.side ?? 0, arrow_at: at, arrow_height: height,
                                corner_curve: shape.isEased ? SR_CORNER_CONTINUOUS : SR_CORNER_CIRCULAR, outline: outline)
        }
        let kind = SrGlass(UInt32(drawing.kind.rawValue)), tint: SrColor = drawing.tint.map { SrColor($0) } ?? SrColor(r: 0, g: 0, b: 0, a: 0)
        var style = SrGlassStyle(kind: kind, dark: drawing.isDark, tint: tint, spacing: Double(drawing.spacing), light: SrGlassLight(UInt32(drawing.light.rawValue)), blur: Double(drawing.blur))
        func fill(_ id: Int, _ opacity: Double) {
            sr_context_fill_glass(context, shapes, Int32(shapes.count), &style, opacity, glass.cache(for: id))
        }
        // A tint fades as a layer of its own, over glass that has faded already. Some plain glass below gives the same mix.
        // Measured on iOS 27.2; in UIKit tinted glass fades as a whole.
        if drawing.opacity < 1, style.tint.a > 0 {
            let tint = style.tint
            style.tint.a = 0
            fill(id ^ (1 << 62), drawing.opacity * tint.a)
            style.tint = tint
            // In light mode the tint also gets darker with the glass below it.
            if !drawing.isDark { let k = 0.79 + 0.21 * drawing.opacity; style.tint = SrColor(r: tint.r * k, g: tint.g * k, b: tint.b * k, a: tint.a) }
        }
        fill(id, drawing.opacity)
    }
    private static func blend(_ mode: BlendMode) -> SrBlendMode {
        switch mode {
        case .normal: SR_BLEND_NORMAL
        case .multiply: SR_BLEND_MULTIPLY
        case .screen: SR_BLEND_SCREEN
        case .overlay: SR_BLEND_OVERLAY
        case .darken: SR_BLEND_DARKEN
        case .lighten: SR_BLEND_LIGHTEN
        case .colorDodge: SR_BLEND_COLOR_DODGE
        case .colorBurn: SR_BLEND_COLOR_BURN
        case .softLight: SR_BLEND_SOFT_LIGHT
        case .hardLight: SR_BLEND_HARD_LIGHT
        case .difference: SR_BLEND_DIFFERENCE
        case .exclusion: SR_BLEND_EXCLUSION
        case .hue: SR_BLEND_HUE
        case .saturation: SR_BLEND_SATURATION
        case .color: SR_BLEND_COLOR
        case .luminosity: SR_BLEND_LUMINOSITY
        case .sourceAtop: SR_BLEND_SOURCE_ATOP
        case .destinationOver: SR_BLEND_DESTINATION_OVER
        case .destinationOut: SR_BLEND_DESTINATION_OUT
        case .plusDarker: SR_BLEND_PLUS_DARKER
        case .plusLighter: SR_BLEND_PLUS_LIGHTER
        }
    }
    private static func blend(_ mode: Compositing) -> SrBlendMode {
        switch mode {
        case .group: SR_BLEND_NORMAL
        case .clear: SR_BLEND_CLEAR
        case .copy: SR_BLEND_COPY
        case .sourceIn: SR_BLEND_SOURCE_IN
        case .sourceOut: SR_BLEND_SOURCE_OUT
        case .destinationIn: SR_BLEND_DESTINATION_IN
        case .destinationAtop: SR_BLEND_DESTINATION_ATOP
        case .xor: SR_BLEND_XOR
        }
    }
    /// The only thing drawn, if that is one filled, opaque shape, and where it is.
    private static func plainShape(_ nodes: [RenderNode]) -> (RenderNode, CGPoint)? {
        var nodes = nodes, at = CGPoint.zero
        while nodes.count == 1, let node = nodes.first {
            guard node.opacity == 1, node.transforms.isEmpty, node.clip == nil, node.mask == nil, node.shadow == nil, node.blurRadius == 0, node.colors == nil, node.softEdge == nil,
                  node.shaders.isEmpty, node.glassBlend == nil, node.compositing == nil, node.blendMode == nil || node.blendMode == .normal else { return nil }
            at.x += node.frame.minX
            at.y += node.frame.minY
            switch node.content {
            case .group: nodes = node.children
            case .shape(_, .color(let c), let drawing): return c.opacity == 1 && drawing.stroke == nil && node.children.isEmpty ? (node, at) : nil
            default: return nil
            }
        }
        return nil
    }
    private func hasMaterial(_ node: RenderNode) -> Bool {
        guard node.opacity > 0 else { return false }
        if case .shape(_, .material, _) = node.content { return true }
        if ground != nil, node.drawsWithGlass { return true }
        if node.glassBlend != nil { return true }
        if case .glass = node.content { return true }
        return node.children.contains(where: hasMaterial)
    }
    /// The shape of a material with other things on it, if it is cut to that shape or is the back of a group.
    private func cardShape(_ node: RenderNode, isGroup: Bool = false) -> Path? {
        guard node.opacity == 1, !node.clipsEvenOdd, node.mask == nil, node.transforms.isEmpty, node.blendMode == nil, node.compositing == nil || node.compositing == .group else { return nil }
        if let clip = node.clip { return hasMaterial(node, filling: clip.boundingRect) ? clip : nil }
        guard isGroup || node.compositing != nil else { return nil }
        if case .shape(let path, .material, let drawing) = node.content, drawing.stroke == nil { return path }
        return node.children.lazy.compactMap { child in self.cardShape(child, isGroup: true)?.offsetBy(dx: child.frame.minX, dy: child.frame.minY) }.first
    }
    /// Whether a material lies behind everything in this area, which is in the node's own coordinates.
    private func hasMaterial(_ node: RenderNode, filling area: CGRect) -> Bool {
        if case .shape(let path, .material, let drawing) = node.content, drawing.stroke == nil { return path.boundingRect.insetBy(dx: -0.5, dy: -0.5).contains(area) }
        return node.children.contains { child in
            child.opacity == 1 && child.transforms.isEmpty && child.mask == nil && child.clip.map { $0.boundingRect.insetBy(dx: -0.5, dy: -0.5).contains(area.offsetBy(dx: -child.frame.minX, dy: -child.frame.minY)) } != false
                && hasMaterial(child, filling: area.offsetBy(dx: -child.frame.minX, dy: -child.frame.minY))
        }
    }
    private static func isAffine(_ m: [Double]) -> Bool { m[2] == 0 && m[5] == 0 && m[8] == 1 }
    private func apply(_ transform: RenderTransform, _ node: RenderNode, _ context: OpaquePointer) {
        func around(_ anchor: UnitPoint, _ change: () -> Void) {
            let x = Double(node.frame.width * anchor.x), y = Double(node.frame.height * anchor.y)
            sr_context_translate(context, x, y)
            change()
            sr_context_translate(context, -x, -y)
        }
        switch transform {
        case .scale(let x, let y, let anchor): around(anchor) { sr_context_scale(context, Double(x), Double(y)) }
        case .rotation(let radians, let anchor): around(anchor) { sr_context_rotate(context, radians) }
        case .matrix(let m): sr_context_concat(context, SrAffine(a: m[0], b: m[1], c: m[3], d: m[4], tx: m[6], ty: m[7]))
        case .rotation3D, .wheel: break
        }
    }
    /// The context has no perspective, so the content becomes the picture of a layer that has.
    private func drawProjected(_ node: RenderNode, _ transform: RenderTransform, rest: [RenderTransform], _ context: OpaquePointer) {
        let matrix: [Double], anchor: UnitPoint
        switch transform {
        case .rotation3D(let radians, let axis, let center, let anchorZ, let perspective):
            matrix = Self.rotation(radians, axis, z: Double(anchorZ), distance: Double(max(node.frame.width, node.frame.height)) / max(Double(perspective), 1e-6))
            anchor = center
        case .wheel(let place): (matrix, anchor) = (place.matrix, .center)
        case .matrix(let m): (matrix, anchor) = ([m[0], m[1], 0, m[2], m[3], m[4], 0, m[5], 0, 0, 1, 0, m[6], m[7], 0, m[8]], .topLeading)
        default: return
        }
        var plain = node
        plain.transforms = rest
        plain.frame.origin = .zero
        // Glass has to see the page, so it is drawn right there, between the pictures of what comes before and after it.
        let (ax, ay) = (Double(node.frame.width * anchor.x), Double(node.frame.height * anchor.y))
        let pieces = Self.hasGlass(plain) ? Self.pieces(of: plain) { p in
            let x = Double(p.x) - ax, y = Double(p.y) - ay, w = x * matrix[3] + y * matrix[7] + matrix[15]
            return w < 0.05 ? nil : CGPoint(x: (x * matrix[0] + y * matrix[4] + matrix[12]) / w + ax, y: (x * matrix[1] + y * matrix[5] + matrix[13]) / w + ay)
        } : nil
        for piece in pieces ?? [.content(plain)] {
            switch piece {
            case .glass(let glass, let id): draw(glass, id: id, context)
            case .content(let content): drawProjected(content, matrix, anchor, context)
            }
        }
    }
    private static func hasGlass(_ node: RenderNode) -> Bool {
        if case .glass = node.content { return true }
        return node.children.contains(where: hasGlass)
    }
    private enum Piece { case content(RenderNode), glass(GlassDrawing, id: Int) }
    /// What the node draws, in order, with its glass placed by `place`. Nil if some glass is inside of an effect that it can't be taken out of.
    private static func pieces(of node: RenderNode, _ place: (CGPoint) -> CGPoint?) -> [Piece]? {
        let node = node.collectingGlass()
        var isTaken = false
        func to(_ p: CGPoint) -> CGPoint? {
            var p = p
            for transform in node.transforms {
                switch transform {
                case .scale(let x, let y, let anchor):
                    let at = CGPoint(x: node.frame.width * anchor.x, y: node.frame.height * anchor.y)
                    p = CGPoint(x: at.x + (p.x - at.x) * x, y: at.y + (p.y - at.y) * y)
                case .rotation(let radians, let anchor):
                    let at = CGPoint(x: node.frame.width * anchor.x, y: node.frame.height * anchor.y), (dx, dy) = (p.x - at.x, p.y - at.y)
                    p = CGPoint(x: at.x + dx * cos(radians) - dy * sin(radians), y: at.y + dx * sin(radians) + dy * cos(radians))
                case .matrix(let m) where isAffine(m): p = CGPoint(x: p.x * m[0] + p.y * m[3] + m[6], y: p.x * m[1] + p.y * m[4] + m[7])
                default: return nil
                }
            }
            return place(CGPoint(x: p.x + node.frame.minX, y: p.y + node.frame.minY))
        }
        var shell = node, result: [Piece] = [], waiting: [RenderNode] = []
        shell.content = .group
        shell.children = []
        func finish() {
            guard !waiting.isEmpty || !isTaken && !isGroup(node) else { return }
            var part = isTaken ? shell : node
            (part.children, isTaken) = (waiting, true)
            waiting = []
            result.append(.content(part))
        }
        if case .glass(var glass) = node.content {
            glass.opacity *= node.opacity
            if node.blurRadius > 0 { (glass.light, glass.blur) = (.included, hypot(glass.blur, node.blurRadius)) }
            guard let glass = glass.projected(to) else { return nil }
            result.append(.glass(glass, id: node.id))
            isTaken = true
        }
        var isInside = false
        for child in node.children {
            guard hasGlass(child) else { waiting.append(child); continue }
            isInside = true
            guard let parts = pieces(of: child, to) else { return nil }
            for part in parts {
                switch part {
                case .content(let content): waiting.append(content)
                case .glass(var glass, let id):
                    finish()
                    glass.opacity *= node.opacity
                    if node.blurRadius > 0 { (glass.light, glass.blur) = (.included, hypot(glass.blur, node.blurRadius)) }
                    result.append(.glass(glass, id: id))
                }
            }
        }
        if isInside, node.clip != nil || node.mask != nil || node.softEdge != nil || !node.shaders.isEmpty || node.colors != nil || node.compositing != nil || node.glassBlend != nil { return nil }
        finish()
        return result
    }
    private static func isGroup(_ node: RenderNode) -> Bool { if case .group = node.content { true } else { false } }
    private func drawProjected(_ plain: RenderNode, _ matrix: [Double], _ anchor: UnitPoint, _ context: OpaquePointer) {
        let node = plain
        // Strokes, shadows and moved parts reach over the edge of the frame.
        let around = max(node.frame.width, node.frame.height) + 100
        let area = CGRect(origin: .zero, size: node.frame.size).insetBy(dx: -around, dy: -around)
        let recorder = sr_context_create_recording_rect(SrRect(area))!
        ground = nil
        draw(plain, recorder)
        let picture = sr_context_finish_recording(recorder)
        sr_release(UnsafeMutableRawPointer(recorder))
        let layer = sr_layer_create(SR_LAYER_PLAIN)!, container = sr_layer_create(SR_LAYER_PLAIN)!
        defer { [picture, layer, container].forEach { sr_release(UnsafeMutableRawPointer($0)) } }
        func set(_ layer: OpaquePointer, _ property: SrLayerProperty, _ values: [Double]) { sr_layer_set(layer, property, values, Int32(values.count)) }
        set(container, SR_BOUNDS, [0, 0, Double(node.frame.width), Double(node.frame.height)])
        // A layer cuts its picture off at its bounds. The anchor stays at the same place of the frame.
        set(layer, SR_BOUNDS, [area.minX, area.minY, area.width, area.height].map { Double($0) })
        set(layer, SR_ANCHOR_POINT, [Double((node.frame.width * anchor.x + around) / area.width), Double((node.frame.height * anchor.y + around) / area.height)])
        set(layer, SR_POSITION, [Double(node.frame.width * anchor.x), Double(node.frame.height * anchor.y)])
        set(layer, SR_TRANSFORM, matrix)
        sr_layer_set_picture(layer, picture)
        sr_layer_insert(container, layer, -1)
        sr_layer_render(container, context, 0)
    }
    /// A card that faces the page, at 0 or 180 degrees, is drawn where it is, without a picture of its own.
    private static func flat(_ angle: Double, _ axis: [Double], _ anchor: UnitPoint, _ z: Double, _ perspective: CGFloat, _ size: CGSize) -> [Double]? {
        let isAboutZ = axis[0] == 0 && axis[1] == 0
        guard isAboutZ || abs(sin(angle)) < 1e-6, z == 0 else { return nil }
        let m = rotation(angle, axis, z: 0, distance: Double(max(size.width, size.height)) / max(Double(perspective), 1e-6)).map { abs($0 - $0.rounded()) < 1e-6 ? $0.rounded() : $0 }
        guard m[3] == 0, m[7] == 0, m[15] == 1 else { return nil }
        let x = Double(size.width * anchor.x), y = Double(size.height * anchor.y)
        return [m[0], m[1], 0, m[4], m[5], 0, x - x * m[0] - y * m[4], y - x * m[1] - y * m[5], 1]
    }
    /// Rotation about an axis, then a perspective divide, in CATransform3D's row order.
    private static func rotation(_ angle: Double, _ axis: [Double], z: Double, distance: Double) -> [Double] {
        let length = (axis[0] * axis[0] + axis[1] * axis[1] + axis[2] * axis[2]).squareRoot()
        guard length > 0 else { return [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1] }
        let x = axis[0] / length, y = axis[1] / length, w = axis[2] / length, c = cos(angle), s = sin(angle), t = 1 - c
        let rows = [[c + x * x * t, y * x * t + w * s, w * x * t - y * s],
                    [x * y * t - w * s, c + y * y * t, w * y * t + x * s],
                    [x * w * t + y * s, y * w * t - x * s, c + w * w * t]]
        var m = rows.flatMap { [$0[0], $0[1], $0[2], -$0[2] / distance] }
        m += [-z * rows[2][0], -z * rows[2][1], z - z * rows[2][2], 1 - (z - z * rows[2][2]) / distance]
        return m
    }

    private func withPath(_ path: Path, _ body: (OpaquePointer) -> Void) {
        let result = renderPath(path)
        body(result)
        sr_release(UnsafeMutableRawPointer(result))
    }
    /// The caller releases it.
    private func renderPath(_ path: Path) -> OpaquePointer {
        let result = sr_path_create()!
        for element in path.elements {
            switch element {
            case .move(let p): sr_path_move(result, Double(p.x), Double(p.y))
            case .line(let p): sr_path_line(result, Double(p.x), Double(p.y))
            case .quadCurve(let p, let c): sr_path_quad(result, Double(c.x), Double(c.y), Double(p.x), Double(p.y))
            case .curve(let p, let a, let b): sr_path_cubic(result, Double(a.x), Double(a.y), Double(b.x), Double(b.y), Double(p.x), Double(p.y))
            case .closeSubpath: sr_path_close(result)
            }
        }
        return result
    }
    private func draw(_ path: Path, _ paint: Paint, _ drawing: ShapeDrawing, size: CGSize, _ context: OpaquePointer) {
        withPath(path) { path in
            var path = path, stroked: OpaquePointer?
            defer { sr_release(stroked.map { UnsafeMutableRawPointer($0) }) }
            var solid: SrColor?
            if case .color(let c) = paint { solid = SrColor(c) }
            if case .material(_, let c) = paint { solid = SrColor(c) }
            if let stroke = drawing.stroke {
                let cap = SrLineCap(UInt32(stroke.lineCap.rawValue)), join = SrLineJoin(UInt32(stroke.lineJoin.rawValue)), dash = stroke.dash.map { Double($0) }
                if let solid {
                    sr_context_set_stroke_color(context, solid)
                    sr_context_set_line_width(context, Double(stroke.lineWidth))
                    sr_context_set_line_cap(context, cap)
                    sr_context_set_line_join(context, join)
                    sr_context_set_miter_limit(context, Double(stroke.miterLimit))
                    sr_context_set_line_dash(context, Double(stroke.dashPhase), dash, Int32(dash.count))
                    sr_context_draw_path(context, path, UInt32(SR_DRAW_STROKE))
                    return
                }
                let dashed = dash.isEmpty ? nil : sr_path_copy_dashed(path, Double(stroke.dashPhase), dash, Int32(dash.count))
                stroked = sr_path_copy_stroked(dashed ?? path, Double(stroke.lineWidth), cap, join, Double(stroke.miterLimit))
                sr_release(dashed.map { UnsafeMutableRawPointer($0) })
                path = stroked!
            }
            if case .material(let level, let c) = paint {
                var material = level == 8 ? (c.red < 0.5 ? .darkKeyboard : .keyboard) : sr_material_system(SrMaterialKind(UInt32(level)), c.red < 0.5)
                if level == Int(SR_MATERIAL_SCROLL_EDGE.rawValue) { material.setBackground(Double(c.red)) }
                sr_context_fill_material(context, path, drawing.evenOdd, &material, Double(c.opacity))
                return
            }
            if let solid {
                sr_context_set_fill_color(context, solid)
                sr_context_draw_path(context, path, UInt32(SR_DRAW_FILL | (drawing.evenOdd ? SR_DRAW_EVEN_ODD : 0)))
                return
            }
            sr_context_save(context)
            sr_context_clip_path(context, path, drawing.evenOdd)
            var size = size
            if case .image = paint, stroked != nil {
                // The first tile starts at the outer corner of a line. Measured on iOS 18.0 and 27.2.
                let bounds = sr_path_bounds(path)
                sr_context_translate(context, bounds.origin.x, bounds.origin.y)
                size = CGSize(width: bounds.size.width, height: bounds.size.height)
            }
            gradient(paint, size, context)
            sr_context_restore(context)
        }
    }
    private static var missing: Set<String> = []
    /// Passes nil if there is no such shader.
    private func withShader(_ shader: ResolvedShader, _ size: CGSize, _ body: (OpaquePointer?) -> Void) {
        var arguments: [SrShaderArgument] = []
        // Numbers of one kind next to each other, as the arguments point into this.
        var floats: [Float] = [], places: [(Int, Int)] = []
        func add(_ type: SrShaderArgumentType, _ values: [Float], count: Int) {
            places.append((arguments.count, floats.count * 4))
            floats += values
            arguments.append(SrShaderArgument(type: type, data: nil, count: Int32(count)))
        }
        for value in shader.values {
            switch value {
            case .floats(let v), .array(let v): add(SR_SHADER_FLOATS, v, count: v.count)
            case .boundingRect: add(SR_SHADER_FLOATS, [0, 0, Float(size.width), Float(size.height)], count: 4)
            case .colors(let colors): add(SR_SHADER_COLORS, colors.flatMap { [$0.red * $0.opacity, $0.green * $0.opacity, $0.blue * $0.opacity, $0.opacity] }, count: colors.count)
            case .data(let data):
                var room = [Float](repeating: 0, count: (data.count + 3) / 4)
                room.withUnsafeMutableBytes { _ = data.copyBytes(to: $0) }
                add(SR_SHADER_DATA, room, count: data.count)
            case .image(let source):
                var image: OpaquePointer?
                if case .named(let name)? = source { image = assets.image(name) }
                if case .pixels(let pixels, _)? = source {
                    image = EngineImage.of(pixels)
                }
                arguments.append(SrShaderArgument(type: SR_SHADER_IMAGE, data: image.map { UnsafeRawPointer($0) }, count: 0))
            }
        }
        let made = floats.withUnsafeBytes { bytes in
            for (index, offset) in places { arguments[index].data = bytes.baseAddress.map { $0 + offset } }
            return shader.library.flatMap { sr_shader_create($0, shader.name, arguments, Int32(arguments.count)) }
        }
        if made == nil, Self.missing.insert(shader.name).inserted { print("No compiled shader \(shader.name), so views that use it stay as they are") }
        body(made)
        sr_release(made.map { UnsafeMutableRawPointer($0) })
    }
    /// Draws something in black and then puts a gradient or shader on it, as large as `size`.
    private func cover(_ paint: Paint, _ size: CGSize, _ context: OpaquePointer, _ content: () -> Void) {
        sr_context_begin_layer(context)
        content()
        sr_context_save(context)
        sr_context_set_blend_mode(context, SR_BLEND_SOURCE_IN)
        sr_context_begin_layer(context)
        gradient(paint.perceptual, size, context)
        sr_context_end_layer(context)
        sr_context_restore(context)
        sr_context_end_layer(context)
    }
    /// The engine mixes colors without their opacity, which would turn a color that fades to clear gray on the way.
    /// SwiftUI weighs them by it, so stops in between follow that curve.
    static func premultiplied(_ stops: [Paint.Stop]) -> [Paint.Stop] {
        guard stops.count > 1, zip(stops, stops.dropFirst()).contains(where: { $0.color.opacity != $1.color.opacity }) else { return stops }
        var result = [stops[0]]
        for (a, b) in zip(stops, stops.dropFirst()) {
            let (p, q) = (a.color, b.color)
            if p.opacity != q.opacity, p.red != q.red || p.green != q.green || p.blue != q.blue {
                if p.opacity == 0 { var stop = b; stop.color.opacity = 0; stop.location = a.location; result.append(stop) }
                // A clear end just takes the other color. Otherwise the mix isn't even.
                if p.opacity > 0, q.opacity > 0 {
                    for i in 1..<8 {
                        let t = Float(i) / 8, alpha = p.opacity + (q.opacity - p.opacity) * t
                        func mix(_ x: Float, _ y: Float) -> Float { (x * p.opacity * (1 - t) + y * q.opacity * t) / alpha }
                        var stop = a
                        (stop.color.red, stop.color.green, stop.color.blue, stop.color.opacity) = (mix(p.red, q.red), mix(p.green, q.green), mix(p.blue, q.blue), alpha)
                        stop.location = a.location + (b.location - a.location) * CGFloat(t)
                        result.append(stop)
                    }
                }
                if q.opacity == 0 { var stop = a; stop.color.opacity = 0; stop.location = b.location; result.append(stop) }
            }
            result.append(b)
        }
        return result
    }
    private func gradient(_ paint: Paint, _ size: CGSize, _ context: OpaquePointer) {
        func point(_ p: UnitPoint) -> SrPoint { SrPoint(x: Double(p.x * size.width), y: Double(p.y * size.height)) }
        func draw(_ type: SrGradientType, _ given: [Paint.Stop], _ p0: SrPoint, _ r0: Double, _ p1: SrPoint, _ r1: Double) {
            let stops = Self.premultiplied(given)
            sr_context_draw_gradient(context, type, stops.map { SrColor($0.color) }, stops.map { Double($0.location) }, Int32(stops.count), p0, r0, p1, r1,
                                     UInt32(SR_GRADIENT_DRAW_BEFORE | SR_GRADIENT_DRAW_AFTER))
        }
        switch paint {
        case .linear(let stops, let start, let end): draw(SR_GRADIENT_LINEAR, stops, point(start), 0, point(end), 0)
        case .radial(let stops, let center, let start, let end): draw(SR_GRADIENT_RADIAL, stops, point(center), Double(start), point(center), Double(end))
        case .elliptical(let stops, let center, let start, let end):
            // A circle in a space where the outer radius is one.
            let width = end.width * size.width, height = end.height * size.height
            guard width > 0, height > 0 else { if let last = stops.last { draw(SR_GRADIENT_LINEAR, [last, last], point(.zero), 0, point(.bottomTrailing), 0) }; break }
            sr_context_save(context)
            sr_context_translate(context, Double(center.x * size.width), Double(center.y * size.height))
            sr_context_scale(context, Double(width), Double(height))
            draw(SR_GRADIENT_RADIAL, stops, SrPoint(x: 0, y: 0), Double(start.width / end.width), SrPoint(x: 0, y: 0), 1)
            sr_context_restore(context)
        case .angular(let stops, let center, let start, let end):
            // The engine sweeps a full turn, so a shorter one squeezes the stops together.
            let turn = min(max((end - start) / (2 * .pi), 0), 1)
            draw(SR_GRADIENT_CONIC, stops.map { var s = $0; s.location *= CGFloat(turn); return s }, point(center), start, point(center), 0)
        case .mesh(let mesh):
            // Without a rim inside the view there is no sharp detail, so half the points are enough and the engine smooths the rest.
            let scale = mesh.fillsItsView ? 0.5 : 3, most = mesh.fillsItsView ? 256.0 : 1200
            let width = Int(min(max(size.width * scale, 2), most)), height = Int(min(max(size.height * scale, 2), most))
            guard let image = picture(of: mesh, width: width, height: height) else { break }
            sr_context_draw_image(context, image, SrRect(CGRect(origin: .zero, size: size)))
        case .shader(let shader, let opacity):
            withShader(shader, size) {
                sr_context_set_alpha(context, opacity)
                sr_context_fill_shader(context, $0)
            }
        case .image(let image, let part, let scale, let opacity): tiles(image, part, scale, opacity, size, context)
        case .color, .material: break
        }
    }
    /// Fills the area with copies of a part of an image.
    private func tiles(_ image: ResolvedText.InlineImage, _ part: CGRect, _ scale: CGFloat, _ opacity: Double, _ size: CGSize, _ context: OpaquePointer) {
        let whole = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let tile = CGSize(width: whole.width * part.width, height: whole.height * part.height)
        guard tile.width > 0, tile.height > 0, size.width > 0, size.height > 0 else { return }
        sr_context_save(context)
        defer { sr_context_restore(context) }
        sr_context_set_alpha(context, opacity)
        if case .named(let name) = image.source, image.drawing.tint == nil, let given = assets.image(name) {
            let w = CGFloat(sr_image_pixel_width(given)), h = CGFloat(sr_image_pixel_height(given))
            let pixels = CGRect(x: w * part.minX, y: h * part.minY, width: w * part.width, height: h * part.height)
            let cut = sr_image_create_subimage(given, SrRect(pixels))
            // The engine sets tiles side by side at the image's own size.
            let sized = cut.flatMap { sr_image_copy_with_scale($0, Double(pixels.width / tile.width)) }
            cut.map { sr_release(UnsafeMutableRawPointer($0)) }
            if let sized {
                sr_context_draw_image_nine_tiled(context, sized, 0, 0, 0, 0, SrRect(CGRect(origin: .zero, size: size)))
                sr_release(UnsafeMutableRawPointer(sized))
                return
            }
        }
        let columns = min(Int((size.width / tile.width).rounded(.up)), 200), rows = min(Int((size.height / tile.height).rounded(.up)), 200)
        for row in 0..<rows {
            for column in 0..<columns {
                let place = CGRect(x: CGFloat(column) * tile.width, y: CGFloat(row) * tile.height, width: tile.width, height: tile.height)
                sr_context_save(context)
                if part != CGRect(x: 0, y: 0, width: 1, height: 1) { sr_context_clip_rect(context, SrRect(place)) }
                sr_context_translate(context, Double(place.minX - whole.width * part.minX), Double(place.minY - whole.height * part.minY))
                draw(image.source, image.drawing, CGRect(origin: .zero, size: whole), context)
                sr_context_restore(context)
            }
        }
    }

    private func draw(_ source: ImageSource, _ drawing: ImageDrawing, _ rect: CGRect, _ context: OpaquePointer) {
        if let tint = drawing.tint, !tint.isSolid {
            var black = drawing
            black.tint = .color(.init(red: 0, green: 0, blue: 0))
            return cover(tint, rect.size, context) {
                sr_context_save(context)
                draw(source, black, rect, context)
                sr_context_restore(context)
            }
        }
        if drawing.layers.isEmpty, let tint = drawing.tint, ground != nil && tint.followsGlass || tint.isMaterialLabel, !isBlending {
            return onGlass(drawing.tint, rect.insetBy(dx: -rect.width / 4 - 4, dy: -rect.height / 4 - 4), context) { draw(source, drawing, rect, context) }
        }
        func show(_ image: OpaquePointer) {
            sr_context_set_image_filter(context, drawing.isPixelated ? SR_FILTER_NONE : SR_FILTER_BILINEAR)
            if let tint = drawing.tint {
                sr_context_draw_image_tinted(context, image, SrRect(rect), tint.averageColor)
            } else if drawing.capInsets != nil || drawing.isTiled {
                let c = (drawing.capInsets ?? [0, 0, 0, 0]).map { Double($0) }
                (drawing.isTiled ? sr_context_draw_image_nine_tiled : sr_context_draw_image_nine)(context, image, c[0], c[1], c[2], c[3], SrRect(rect))
            } else {
                sr_context_draw_image(context, image, SrRect(rect))
            }
        }
        switch source {
        case .pixels(let pixels, _):
            // Shown at the screen's scale. Cap insets of such images count in pixels.
            if let image = EngineImage.of(pixels) { show(image) }
        case .named(let name):
            guard let image = assets.image(name) else { return }
            show(image)
        case .system(let request) where !drawing.effectsNow.isEmpty: drawMoving(request, drawing, rect, context)
        case .system(let request) where CustomSymbol.variant(request) != nil:
            let (symbol, times) = CustomSymbol.variant(request)!, ink = symbol.ink
            if drawing.fillsFrame, ink.width > 0, ink.height > 0 {
                sr_context_scale(context, Double(rect.width / ink.width), Double(rect.height / ink.height))
                sr_context_translate(context, Double(-ink.minX), Double(-ink.minY))
            } else {
                let height = ink.height * times + 2 * request.font.size * CustomSymbol.roomAround
                if symbol.width > 0, height > 0 { sr_context_scale(context, Double(rect.width / (symbol.width * times)), Double(rect.height / height)) }
                sr_context_translate(context, 0, Double(ink.height == 0 ? 0 : height / 2 - ink.midY * times))
                sr_context_scale(context, Double(times), Double(times))
            }
            // In one colour the parts are one shape, so that nothing shows where they overlap.
            func draw(_ path: Path, _ paint: Paint?) {
                sr_context_set_fill_color(context, paint?.averageColor ?? SrColor(r: 0, g: 0, b: 0, a: 1))
                withPath(path) { sr_context_draw_path(context, $0, UInt32(SR_DRAW_FILL)) }
            }
            if drawing.layers.isEmpty {
                var all = Path()
                for part in symbol.parts { all.addPath(part.path) }
                draw(all, drawing.tint)
            } else { for part in symbol.parts { draw(part.path, drawing.layers[min(part.level, drawing.layers.count - 1)]) } }
        case .system(let request):
            var symbol = Symbols.lookup(request)
            if let value = request.value { sim_symbol_set_value(&symbol, value) }
            func outline(_ layer: Int32, isOff: Bool = false) -> OpaquePointer {
              let path = sr_path_create()!
              (isOff ? sim_symbol_visit_off : sim_symbol_visit)(&symbol, layer, addToPath, UnsafeMutableRawPointer(path))
              return path
            }
            place(symbol, request, drawing, rect.size, context)
            // The layer behind comes first.
            let count = drawing.layers.isEmpty ? 1 : Int(symbol.layer_count)
            for layer in (0..<count).reversed() {
                let paint = drawing.layers.isEmpty ? drawing.tint : drawing.layers[min(Int(sim_symbol_layer_level(&symbol, Int32(layer))), drawing.layers.count - 1)]
                var color = paint?.averageColor ?? SrColor(r: 0, g: 0, b: 0, a: 1)
                // The parts that a variable value leaves off stay visible faintly.
                for isOff in request.value != nil && symbol.variable_steps > 0 ? [false, true] : [false] {
                    let path = outline(count == 1 ? -1 : Int32(layer), isOff: isOff)
                    if isOff { color.a *= SIM_SYMBOL_OFF_OPACITY }
                    sr_context_set_fill_color(context, color)
                    sr_context_draw_path(context, path, UInt32(SR_DRAW_FILL | SR_DRAW_EVEN_ODD))
                    sr_release(UnsafeMutableRawPointer(path))
                }
            }
            if drawing.hasWhiteSign, !drawing.layers.isEmpty {
                let path = outline(Int32(SIM_SYMBOL_BADGE_SIGN))
                sr_context_set_fill_color(context, SrColor(r: 1, g: 1, b: 1, a: 1))
                sr_context_draw_path(context, path, UInt32(SR_DRAW_FILL | SR_DRAW_EVEN_ODD))
                sr_release(UnsafeMutableRawPointer(path))
            }
        }
    }
    /// A symbol with effects on it, part by part, and the one that it replaces.
    private func drawMoving(_ request: SymbolRequest, _ drawing: ImageDrawing, _ rect: CGRect, _ context: OpaquePointer) {
        typealias Look = (request: SymbolRequest, drawing: ImageDrawing, rect: CGRect)
        let moment = drawing.effectsNow, now: Look = (request, drawing, rect)
        let before = moment.old.first.flatMap { old -> Look? in
            guard case .system(let request) = old.source else { return nil }
            return (request, old.drawing, CGRect(x: rect.midX - old.size.width / 2, y: rect.midY - old.size.height / 2, width: old.size.width, height: old.size.height))
        }
        // An app's own symbol moves as one piece, like a square of its size.
        func symbol(_ look: Look) -> SimSymbol {
            var request = look.request
            if CustomSymbol.variant(request) != nil { request.name = "square.fill" }
            var symbol = Symbols.lookup(request)
            if let value = request.value { sim_symbol_set_value(&symbol, value) }
            return symbol
        }
        let still = SimSymbolMotion(a: 1, b: 0, c: 0, d: 1, x: 0, y: 0, opacity: 1, drawn: 1, from_end: false, ignores_value: false), most = Int(SIM_SYMBOL_MOST_PIECES)
        var new = symbol(now), motions = Array(repeating: still, count: most), isColored = !drawing.layers.isEmpty
        var old = before.map(symbol), oldMotions = motions
        if let before { isColored = isColored && !before.drawing.layers.isEmpty }
        if let before, old != nil, let swap = drawing.swap {
            request.name.withCString { name in
                before.request.name.withCString { oldName in
                    let isOwn = CustomSymbol.variant(request) != nil || CustomSymbol.variant(before.request) != nil
                    var names: [UnsafePointer<CChar>?] = [oldName, name]
                    names.withUnsafeMutableBufferPointer { names in
                        _ = sim_symbol_replace_at(&old!, &new, isColored, swap.keepsCommon && !isOwn ? names.baseAddress : nil, SimSymbolReplaceStyle(swap.style), swap.speed, moment.since, &oldMotions, &motions)
                    }
                }
            }
        }
        for play in moment.plays {
            let p = play.play
            var effect = SimSymbolEffect(kind: SimSymbolEffectKind(p.kind), direction: SimSymbolEffectDirection(p.way), scope: SimSymbolEffectScope(p.scope), angle: p.angle, speed: p.speed, count: p.count,
                                         delay: p.delay, plain: p.plain, cumulative: p.cumulative, reverses: p.reverses, hides_inactive: p.hidesInactive)
            sim_symbol_effect_at(&new, isColored, &effect, play.time, play.stopped ?? -1, &motions)
            if old != nil { sim_symbol_effect_at(&old!, isColored, &effect, play.time, play.stopped ?? -1, &oldMotions) }
        }
        if let before { draw(before, &old!, oldMotions) }
        draw(now, &new, motions)

        func draw(_ look: Look, _ symbol: inout SimSymbol, _ motions: [SimSymbolMotion]) {
            sr_context_save(context)
            defer { sr_context_restore(context) }
            sr_context_translate(context, Double(look.rect.minX), Double(look.rect.minY))
            let size = look.rect.size
            if CustomSymbol.variant(look.request) != nil {
                let m = motions[0]
                guard m.opacity > 0, m.drawn > 0 else { return }
                let p = sim_symbol_piece_middle(&symbol, false, 0)
                sr_context_translate(context, Double(size.width) / 2 + m.a * p.x + m.c * p.y + m.x - p.x, Double(size.height) / 2 + m.b * p.x + m.d * p.y + m.y - p.y)
                sr_context_concat(context, SrAffine(a: m.a, b: m.b, c: m.c, d: m.d, tx: 0, ty: 0))
                sr_context_translate(context, -Double(size.width) / 2, -Double(size.height) / 2)
                var plain = look.drawing.still
                func faded(_ paint: Paint?) -> Paint? { paint.map { $0.opacity(m.opacity) } }
                plain.tint = faded(plain.tint)
                plain.layers = plain.layers.map { faded($0)! }
                self.draw(.system(look.request), plain, CGRect(origin: .zero, size: size), context)
                return
            }
            place(symbol, look.request, look.drawing, size, context)
            let colors = isColored ? look.drawing.layers : [look.drawing.tint ?? look.drawing.layers.first ?? .color(.init(red: 0, green: 0, blue: 0, opacity: 1))]
            let count = sim_symbol_piece_count(&symbol, isColored), isJoined = !isColored && count > 1 && sim_symbol_is_cut(&symbol)
            let whole = sr_path_create()!
            func fill(_ path: OpaquePointer, _ paint: Paint, _ opacity: Double) {
                var color = paint.averageColor
                color.a *= opacity
                sr_context_set_fill_color(context, color)
                sr_context_draw_path(context, path, UInt32(symbol.nonzero ? SR_DRAW_FILL : SR_DRAW_FILL | SR_DRAW_EVEN_ODD))
            }
            var opacity = 1.0
            for index in 0..<count {
                var motion = motions[Int(index)]
                guard motion.opacity > 0, motion.drawn > 0 else { continue }
                let level = isColored ? Int(sim_symbol_layer_level(&symbol, sim_symbol_piece(&symbol, isColored, index).layer)) : 0, paint = colors[min(level, colors.count - 1)]
                if look.request.value != nil, symbol.variable_steps > 0 {
                    // The parts that a variable value leaves off stay visible faintly.
                    let off = sr_path_create()!
                    sim_symbol_visit_moving_off(&symbol, isColored, index, &motion, addToPath, UnsafeMutableRawPointer(off))
                    fill(off, paint, motion.opacity * SIM_SYMBOL_OFF_OPACITY)
                    sr_release(UnsafeMutableRawPointer(off))
                }
                let path = isJoined ? whole : sr_path_create()!
                sim_symbol_visit_moving(&symbol, isColored, index, &motion, addToPath, UnsafeMutableRawPointer(path))
                if isJoined { opacity = motion.opacity; continue }
                fill(path, paint, motion.opacity)
                sr_release(UnsafeMutableRawPointer(path))
            }
            if isJoined { fill(whole, colors[0], opacity) }
            sr_release(UnsafeMutableRawPointer(whole))
            if look.drawing.hasWhiteSign, isColored, motions[0].opacity > 0, motions[0].drawn > 0 {
                let m = motions[0], path = sr_path_create()!
                sim_symbol_visit(&symbol, Int32(SIM_SYMBOL_BADGE_SIGN), addToPath, UnsafeMutableRawPointer(path))
                sr_context_concat(context, SrAffine(a: m.a, b: m.b, c: m.c, d: m.d, tx: m.x, ty: m.y))
                sr_context_set_fill_color(context, SrColor(r: 1, g: 1, b: 1, a: m.opacity))
                sr_context_draw_path(context, path, UInt32(SR_DRAW_FILL | SR_DRAW_EVEN_ODD))
                sr_release(UnsafeMutableRawPointer(path))
            }
        }
    }
    /// From here on, the points of a symbol are where they belong in a frame of this size.
    private func place(_ symbol: SimSymbol, _ request: SymbolRequest, _ drawing: ImageDrawing, _ size: CGSize, _ context: OpaquePointer) {
        var symbol = symbol
        // Resizable symbols stretch to their frame.
        let room = sim_symbol_layout(&symbol, Double(request.font.size)), width = symbol.width - room.left - room.right
        if drawing.fillsFrame, room.ink_width > 0, room.ink_height > 0 {
            sr_context_scale(context, Double(size.width) / room.ink_width, Double(size.height) / room.ink_height)
            sr_context_translate(context, -room.ink_x, -room.ink_y)
        } else if width > 0, symbol.height > 0 {
            sr_context_scale(context, Double(size.width) / width, Double(size.height) / symbol.height)
            sr_context_translate(context, -room.left, 0)
        }
    }
}
extension SrRect {
    init(_ r: CGRect) { self.init(origin: SrPoint(x: Double(r.minX), y: Double(r.minY)), size: SrSize(width: Double(r.width), height: Double(r.height))) }
}

/// Reads images straight from an uncompiled asset catalog, picking the closest scale.
@MainActor final class AssetCatalog {
    /// Whether the screen is an iPad's, which has pictures and colors of its own. Hosts set it before they load any.
    static var isOnPad = false
    private let folder: URL?, scale: CGFloat
    private var cache: [String: OpaquePointer?] = [:]
    /// The catalog that `simbuild` compiled into the app, described in contracts/compiled-assets.md.
    private struct Compiled: Decodable {
        struct Rendition: Decodable { var file: String, scale: Double?, traits: [String: Trait]? }
        struct ImageEntry: Decodable { var renditions: [Rendition] }
        struct ColorEntry: Decodable { var space: String?, components: [Double]?, system: String?, traits: [String: Trait]? }
        /// Trait values are mostly strings. Others only need to be told apart from absent ones.
        struct Trait: Decodable {
            var text: String?
            init(from decoder: Decoder) throws { text = try? decoder.singleValueContainer().decode(String.self) }
        }
        var images: [String: ImageEntry]?, colors: [String: [ColorEntry]]?, accentColor: String?
    }
    private let compiled: Compiled?, compiledFolder: URL, isDark: Bool
    /// The catalogs of packages and frameworks, by the folder of their bundle.
    private var others: [String: AssetCatalog] = [:]
    private let bundle: URL
    init(folder: URL?, scale: CGFloat, isDark: Bool, bundle: URL = Bundle.main.resourceURL ?? Bundle.main.bundleURL) {
        self.bundle = bundle
        (self.folder, self.scale, self.isDark) = (folder, scale, isDark)
        compiledFolder = bundle.appendingPathComponent("Assets.simassets")
        let index = compiledFolder.appendingPathComponent("index.json")
        if let data = try? Data(contentsOf: index) {
            do { compiled = try JSONDecoder().decode(Compiled.self, from: data) } catch { print("Cannot read \(index.path): \(error)"); compiled = nil }
        } else { compiled = nil }
    }
    /// Nil when a trait contradicts the environment, otherwise how many match. What is only for the other kind of device ranks last,
    /// so that an app without a picture for this one still shows something.
    private func rank(_ traits: [String: Compiled.Trait]?, isDark: Bool) -> Int? {
        var matches = 0
        for (name, value) in traits ?? [:] {
            switch name {
            case "luminosity": guard value.text == (isDark ? "dark" : "light") else { return nil }
            case "idiom":
                guard ["iphone", "ipad", "universal"].contains(value.text) else { return nil }
                if value.text == (Self.isOnPad ? "iphone" : "ipad") { matches -= 100 }
            case "highContrast": return nil
            case "gamut": guard value.text != "display-P3" else { continue }
            case "widthClass": guard value.text == (Self.isOnPad ? "regular" : "compact") else { return nil }
            case "heightClass": guard value.text == "regular" else { return nil }
            default: continue
            }
            matches += 1
        }
        return matches
    }
    private func compiledImage(_ name: String) -> OpaquePointer? {
        let choices = (compiled?.images?[name]?.renditions ?? []).compactMap { r in rank(r.traits, isDark: isDark).map { (r, $0) } }
        guard let most = choices.map(\.1).max() else { return nil }
        // Nearest scale from above, else the largest there is.
        let best = choices.filter { $0.1 == most }.map(\.0).min {
            let a = $0.scale ?? 1, b = $1.scale ?? 1, target = Double(scale)
            return (a >= target ? a : 1000 - a) < (b >= target ? b : 1000 - b)
        }!
        guard let data = try? Data(contentsOf: compiledFolder.appendingPathComponent(best.file)) else { return nil }
        return data.withUnsafeBytes { sr_image_create_encoded_soon($0.baseAddress, data.count, best.scale ?? 1) }
    }
    private func other(_ folder: String) -> AssetCatalog {
        if let known = others[folder] { return known }
        let made = AssetCatalog(folder: nil, scale: scale, isDark: isDark, bundle: URL(fileURLWithPath: folder))
        others[folder] = made
        return made
    }
    func color(_ name: String, isDark: Bool) -> SwiftUI.Color.Resolved? {
        if case (let name, let folder?) = BundledName.split(name) { return other(folder).color(name, isDark: isDark) }
        let name = name == SwiftUI.Color.accentName ? compiled?.accentColor ?? "" : name
        let choices = (compiled?.colors?[name] ?? []).compactMap { c in rank(c.traits, isDark: isDark).map { (c, $0) } }
        guard let entry = choices.max(by: { $0.1 < $1.1 })?.0, let c = entry.components, c.count == 4 else { return nil }
        let space: SwiftUI.Color.RGBColorSpace = entry.space == "display-p3" ? .displayP3 : entry.space == "extended-linear-srgb" ? .sRGBLinear : .sRGB
        return SwiftUI.Color(space, red: c[0], green: c[1], blue: c[2], opacity: c[3]).resolve(in: EnvironmentValues())
    }

    private struct Contents: Decodable {
        struct Entry: Decodable { var filename: String?, scale: String? }
        var images: [Entry]?
    }
    func image(_ name: String) -> OpaquePointer? {
        if let known = cache[name] { return known }
        let image = load(name)
        cache[name] = image
        return image
    }
    /// A picture that lies in the bundle as a file of its own
    private func file(_ name: String) -> OpaquePointer? {
        let type = (name as NSString).pathExtension, stem = type.isEmpty ? name : (name as NSString).deletingPathExtension
        for (suffix, times) in [("@\(Int(scale))x", Double(scale)), ("@3x", 3), ("@2x", 2), ("", 1)] {
            for type in type.isEmpty ? ["png", "jpg", "jpeg"] : [type] {
                guard let data = try? Data(contentsOf: bundle.appendingPathComponent("\(stem)\(suffix).\(type)")) else { continue }
                return data.withUnsafeBytes { sr_image_create_encoded_soon($0.baseAddress, data.count, times) }
            }
        }
        return nil
    }
    private func load(_ name: String) -> OpaquePointer? {
        if case (let name, let folder?) = BundledName.split(name) { return other(folder).image(name) }
        if let image = compiledImage(name) ?? file(name) { return image }
        guard let set = folder?.appendingPathComponent(name + ".imageset"),
              let json = try? Data(contentsOf: set.appendingPathComponent("Contents.json")),
              let contents = try? JSONDecoder().decode(Contents.self, from: json) else { return nil }
        let files = (contents.images ?? []).compactMap { entry -> (String, Double)? in
            entry.filename.map { ($0, Double(entry.scale?.dropLast() ?? "1") ?? 1) }
        }
        guard let best = files.min(by: { abs($0.1 - Double(scale)) < abs($1.1 - Double(scale)) }),
              let data = try? Data(contentsOf: set.appendingPathComponent(best.0)) else { return nil }
        return data.withUnsafeBytes { sr_image_create_encoded_soon($0.baseAddress, data.count, best.1) }
    }
    func size(_ name: String) -> CGSize? {
        image(name).map { let s = sr_image_size($0); return CGSize(width: s.width, height: s.height) }
    }
}

/// The project's open icons, found by SF Symbols name.
private func addToPath(_ path: UnsafeMutableRawPointer?, _ element: Int32, _ p: UnsafePointer<SimSymbolPoint>?) {
    let path = OpaquePointer(path)
    switch element {
    case 0: sr_path_move(path, p![0].x, p![0].y)
    case 1: sr_path_line(path, p![0].x, p![0].y)
    case 2: sr_path_quad(path, p![0].x, p![0].y, p![1].x, p![1].y)
    case 3: sr_path_cubic(path, p![0].x, p![0].y, p![1].x, p![1].y, p![2].x, p![2].y)
    default: sr_path_close(path)
    }
}
@MainActor enum Symbols {
    private static var reported: Set<String> = []
    static func lookup(_ request: SymbolRequest) -> SimSymbol {
        var symbol = SimSymbol()
        let match = sim_symbol_lookup(request.name, Double(request.font.size), Int32((request.font.weight / 100).rounded()), SimSymbolScale(UInt32(request.scale)), &symbol)
        if match == SIM_SYMBOL_MISSING, reported.insert(request.name).inserted { print("No icon for symbol \(request.name)") }
        return symbol
    }
    static func exists(_ name: String) -> Bool {
        var symbol = SimSymbol()
        return sim_symbol_lookup(name, 17, 4, SimSymbolScale(2), &symbol) == SIM_SYMBOL_MATCH
    }
    static func metrics(_ request: SymbolRequest, scale: CGFloat) -> SymbolMetrics {
        if let own = CustomSymbol.metrics(request, scale: scale) { return own }
        var symbol = lookup(request)
        let room = sim_symbol_layout(&symbol, Double(request.font.size)), width = symbol.width - room.left - room.right
        func round(_ v: Double) -> CGFloat { (CGFloat(v) * scale).rounded() / scale }
        var metrics = SymbolMetrics(size: CGSize(width: round(width), height: round(symbol.height)), baseline: round(symbol.baseline))
        if width > 0, symbol.height > 0 { metrics.outline = CGRect(x: (room.ink_x - room.left) / width, y: room.ink_y / symbol.height, width: room.ink_width / width, height: room.ink_height / symbol.height) }
        return metrics
    }
}

private extension SrMaterial {
    /// Nearly the same gray over every page, with a little of its color. Measured over white, orange and green on iOS 18.0.
    static let keyboard: SrMaterial = {
        var material = SrMaterial()
        (material.blur_radius, material.chroma) = (30, 0.175)
        let red = 209.0 / 255, green = 212.0 / 255, blue = 217.0 / 255, gray = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        withUnsafeMutableBytes(of: &material.curve) { for i in 0..<9 { $0.bindMemory(to: Double.self)[i] = gray - 0.015 * (1 - Double(i) / 8) } }
        material.tint = (red - gray, green - gray, blue - gray)
        return material
    }()
    /// Darker, and with more of the page's color. Measured over black, orange and green on iOS 18.0.
    static let darkKeyboard: SrMaterial = {
        var material = SrMaterial()
        (material.blur_radius, material.chroma) = (30, 0.44)
        withUnsafeMutableBytes(of: &material.curve) { for i in 0..<9 { $0.bindMemory(to: Double.self)[i] = 43.0 / 255 + 0.241 * Double(i) / 8 } }
        return material
    }()
    /// The veil under bars was measured over white and black screens. It adds its share of the screen's background, so over gray ones it is gray.
    mutating func setBackground(_ level: Double) {
        let measured = level < 0.5 ? 0.0 : 1, shift = (level - measured) * (1 - (curve.8 - curve.0))
        withUnsafeMutableBytes(of: &curve) { for (i, value) in $0.bindMemory(to: Double.self).enumerated() { $0.bindMemory(to: Double.self)[i] = value + shift } }
    }
}

/// The engine's image of some pixels, which lives as long as they do.
private final class EngineImage {
    let image: OpaquePointer?
    private init(_ p: PixelImage) {
        if let ready = p.engineImage?() { image = sr_image_copy_with_scale(OpaquePointer(ready), 1); sr_release(ready); return }
        image = p.rgba.withUnsafeBytes { sr_image_create_rgba($0.baseAddress, Int32(p.width), Int32(p.height), Int64(p.width * 4), true, 1) }
    }
    deinit { sr_release(image.map { UnsafeMutableRawPointer($0) }) }
    static func of(_ pixels: PixelImage) -> OpaquePointer? { pixels.made.value { EngineImage(pixels) }.image }
}
private extension RenderNode {
    /// Text or a picture, without anything over it.
    var isPlainLabel: Bool { if !children.isEmpty { return false }; switch content { case .text, .image: return true; default: return false } }
    var isLabelOnMaterial: Bool {
        switch content {
        case .text(let text): !text.runs.isEmpty && text.runs.allSatisfy { $0.shownPaint?.isMaterialLabel == true }
        case .image(_, let drawing): drawing.layers.isEmpty && drawing.tint?.isMaterialLabel == true
        default: false
        }
    }
    /// Whether all of the text or symbol takes its color from the glass below.
    var isLabelOnGlass: Bool {
        switch content {
        case .text(let text): !text.runs.isEmpty && text.runs.allSatisfy { $0.shownPaint?.followsGlass == true }
        case .image: drawsWithGlass
        default: false
        }
    }
    /// Whether the glass below changes the color of this very thing.
    var drawsWithGlass: Bool {
        switch content {
        case .shape(_, let paint, _): paint.followsGlass
        case .text(let text): text.runs.contains { $0.shownPaint?.followsGlass == true }
        case .image(_, let drawing): drawing.layers.isEmpty && drawing.tint?.followsGlass == true
        default: false
        }
    }
}

private let materialBlends = [[SR_BLEND_MATERIAL_FIRST_LIGHT, SR_BLEND_MATERIAL_FIRST_DARK], [SR_BLEND_MATERIAL_SECOND_LIGHT, SR_BLEND_MATERIAL_SECOND_DARK],
                              [SR_BLEND_MATERIAL_THIRD_LIGHT, SR_BLEND_MATERIAL_THIRD_DARK]]
