import Foundation

// The boundary between this core and whatever draws it. Everything here is plain values,
// except `Interaction`, which calls back into the view tree.

@_spi(Host) public struct ShapeDrawing: Hashable, Sendable {
    public var evenOdd = false
    /// Nil fills the path.
    public var stroke: StrokeStyle?
    /// Whether gradients blend as their numbers do, as in a `Canvas`, and not evenly to the eye.
    public var blendsNumbers = false
}
@_spi(Host) public enum RenderContent {
    case group
    /// A path in the node's own coordinates.
    case shape(Path, Paint, ShapeDrawing)
    indirect case text(ResolvedText)
    indirect case image(ImageSource, ImageDrawing)
    indirect case glass(GlassDrawing)
}
@_spi(Host) public struct ImageDrawing: Hashable, Sendable {
    /// For accessibility, instead of the picture's name
    var label: String?
    /// What iOS calls a symbol that has no label.
    var spokenName: String?
    /// Draws the image's alpha in this paint.
    public var tint: Paint?
    /// Top, leading, bottom and trailing parts that keep their size, in points.
    public var capInsets: [CGFloat]?
    public var isTiled = false
    /// Enlarged pixels keep their edges.
    public var isSharp = false
    /// The part of the picture that accessibility reports, as fractions of its size.
    var outline: CGRect?
    /// A symbol's drawn part reaches the edges, without the room that symbols otherwise have around them.
    public var fillsFrame = false
    /// The colors of a symbol's layers, front first. Empty for all of it in `tint`.
    public var layers: [Paint] = []
    /// The sign on a badge is white. Otherwise what is behind shows through it.
    public var hasWhiteSign = false
    /// From `.symbolEffect`, the outermost first.
    var effects: [SymbolPlay] = []
    /// Set where another symbol in this place replaces the old one step by step.
    public internal(set) var swap: SymbolSwap?
    /// Only in the frames of an animation.
    var moment: SymbolMoment?
}
/// A symbol by name, in the font and scale around it.
@_spi(Host) public struct SymbolRequest: Hashable, Sendable {
    public var name: String, font: ResolvedFont
    /// 1 small, 2 medium, 3 large.
    public var scale: Int
    /// From 0 to 1, how many parts of the symbol are on. The others are drawn faintly.
    public var value: Double? = nil
}
@_spi(Host) public struct SymbolMetrics: Hashable, Sendable {
    /// Baseline is measured up from the bottom edge.
    public var size: CGSize, baseline: CGFloat
    /// The drawn part, as fractions of the size.
    public var outline: CGRect?
    public init(size: CGSize, baseline: CGFloat) { (self.size, self.baseline) = (size, baseline) }
}
/// The name of a picture or colour, together with the bundle it is in unless that is the app's.
@_spi(Host) public enum BundledName {
    static func join(_ name: String, _ bundle: Bundle?) -> String {
        guard let bundle, bundle != .main else { return name }
        return name + "\0" + bundle.bundlePath
    }
    public static func split(_ joined: String) -> (name: String, folder: String?) {
        guard let end = joined.firstIndex(of: "\0") else { return (joined, nil) }
        return (String(joined[..<end]), String(joined[joined.index(after: end)...]))
    }
}
@_spi(Host) public enum ImageSource: Hashable, Sendable {
    case system(SymbolRequest)
    case named(String)
    /// Decorative images have no label.
    case pixels(PixelImage, label: String?)
}
@_spi(Host) public enum RenderTransform: Hashable, Sendable {
    case scale(x: CGFloat, y: CGFloat, anchor: UnitPoint)
    case rotation(radians: Double, anchor: UnitPoint)
    case rotation3D(radians: Double, axis: [Double], anchor: UnitPoint, anchorZ: CGFloat, perspective: CGFloat)
    case wheel(WheelPlace)
    /// The nine values of a `ProjectionTransform`, by rows, from the leading top corner.
    case matrix([Double])
}
@_spi(Host) public struct ShadowEffect: Hashable, Sendable {
    public var color: Color.Resolved, radius: CGFloat, offset: CGSize
}

/// One element of the drawing, positioned in its parent's coordinates.
@_spi(Host) public struct GlassBlend: Hashable, Sendable {
    /// Whether it is the capsule that marks a selection, and not a coloured label.
    public var isFill: Bool, isDark: Bool
    /// Brightens what is below instead, as if lit from behind.
    public var isGlow = false
    /// Darkens what is below in light mode and brightens it in dark mode, for a placeholder.
    public var isLabel = false
    /// The shadow of a floating panel, which changes the colours behind it more than black does.
    public var isPanelShadow = false
}
/// How a node mixes with the layer below it. `group` draws it as one piece first.
@_spi(Host) public enum Compositing: Hashable, Sendable { case group, clear, copy, sourceIn, sourceOut, destinationIn, destinationAtop, xor }
/// A drawing that another one followed before it could be shown, because the changes in it had an animation of their own.
struct DrawingStep {
    let tree: RenderNode, animation: Animation?
}
@_spi(Host) public struct RenderNode {
    /// Stable while the view keeps its identity, so a renderer can match nodes between frames.
    public internal(set) var id: Int
    public var frame: CGRect
    public var content: RenderContent = .group
    public var opacity = 1.0
    /// In the node's own coordinates.
    public var clip: Path?
    public var transforms: [RenderTransform] = []
    public var interaction: Interaction?
    /// Animation to use for changes of this node and under it, from `.animation(_:value:)`.
    public var animation = AnimationScope.inherited
    public var children: [RenderNode] = []
    /// What a canvas has drawn. The nodes inside have no identity, so they change at once and nothing keeps track of them.
    var isDrawing = false
    /// Has only a frame and content.
    public internal(set) var isPlain = false

    /// What few nodes have. A node is copied several times for each picture, and keeping this in one shared place makes
    /// that a lot cheaper. Setting something gives the node a place of its own first.
    private struct Rare {
        var earlier: [DrawingStep] = []
        var ownAnimations: [Int: Animation?] = [:]
        var clipLetsTouchesIn = false
        var match: MatchKey?
        var clipsEvenOdd = false
        var mask: [RenderNode]?
        var shadow: ShadowEffect?
        var spreadsEffects = false
        var castsNoShadow = false
        var blurRadius: CGFloat = 0
        var blurIsOpaque = false
        var colors: ColorMatrix?
        var softEdge: SoftEdge?
        var shaders: [ShaderEffect] = []
        var blendMode: BlendMode?
        var compositing: Compositing?
        var glassBlend: GlassBlend?
        var glassBelow: Bool?
        var glassSpacing: CGFloat?
        var glassRemovals: [Int: [TransitionPart]] = [:]
        var contentShape: Path?
        var allowsHitTesting = true
        var touchArea: CGRect?
        var standsForAnother = false
        var shortcut: KeyboardShortcut?
        var keyExtras: KeyExtras?
        var accessibility: AccessibilityProperties?
        var coveredEdges: EdgeInsets?, veiledEdges: VeiledEdges?
        var resetsAnimation = false
        var transition: NodeTransition?
        var childRemoval: [TransitionPart]?
        var covered: [TransitionPart]?
        var isLeftOut = false
        var cameFrom: CGPoint?
        var morph: ShapeMorph?
        var spoke: Int?
        var barElement: BarElement?
    }
    private final class Shared {
        var values: Rare
        init(_ values: Rare) { self.values = values }
        nonisolated(unsafe) static let none = Shared(Rare())
    }
    private var shared = Shared.none
    private var rare: Rare {
        _read { yield shared.values }
        _modify {
            if !isKnownUniquelyReferenced(&shared) { shared = Shared(shared.values) }
            yield &shared.values
        }
    }

    init(id: Int, frame: CGRect, content: RenderContent = .group, morph: ShapeMorph? = nil) {
        (self.id, self.frame, self.content) = (id, frame, content)
        self.morph = morph
    }

    /// Which spoke of a spinner this is, clockwise from the top. The animator lights them up in turn.
    var spoke: Int? {
        get { rare.spoke }
        set { if newValue == rare.spoke { return }; rare.spoke = newValue }
    }
    /// Only in the root of a drawing: what `Animator.update` takes first.
    var earlier: [DrawingStep] {
        get { rare.earlier }
        set { if newValue.isEmpty && rare.earlier.isEmpty { return }; rare.earlier = newValue }
    }
    /// Only in the root of a drawing: nodes, by id, that change with another animation than the rest. It counts for all inside them.
    var ownAnimations: [Int: Animation?] {
        get { rare.ownAnimations }
        set { if newValue.isEmpty && rare.ownAnimations.isEmpty { return }; rare.ownAnimations = newValue }
    }
    /// The clip only cuts the drawing. What it hides shows elsewhere, so touches still count there.
    var clipLetsTouchesIn: Bool {
        get { rare.clipLetsTouchesIn }
        set { if newValue == rare.clipLetsTouchesIn { return }; rare.clipLetsTouchesIn = newValue }
    }
    /// From `matchedGeometryEffect`.
    public var match: MatchKey? {
        get { rare.match }
        set { if newValue == nil && rare.match == nil { return }; rare.match = newValue }
    }
    public var clipsEvenOdd: Bool {
        get { rare.clipsEvenOdd }
        set { if newValue == rare.clipsEvenOdd { return }; rare.clipsEvenOdd = newValue }
    }
    /// Shows the content only where these are opaque.
    public var mask: [RenderNode]? {
        get { rare.mask }
        set { if newValue == nil && rare.mask == nil { return }; rare.mask = newValue }
    }
    public var shadow: ShadowEffect? {
        get { rare.shadow }
        set { if newValue == nil && rare.shadow == nil { return }; rare.shadow = newValue }
    }
    /// The opacity and the shadow apply to each thing drawn inside by itself, up to nodes that join what is in them, such as
    /// ones with a clip. Otherwise they apply to all of it together.
    public var spreadsEffects: Bool {
        get { rare.spreadsEffects }
        set { if newValue == rare.spreadsEffects { return }; rare.spreadsEffects = newValue }
    }
    /// Whether shadows from further out leave this out: light that falls on something.
    public var castsNoShadow: Bool {
        get { rare.castsNoShadow }
        set { if newValue == rare.castsNoShadow { return }; rare.castsNoShadow = newValue }
    }
    public var blurRadius: CGFloat {
        get { rare.blurRadius }
        set { if newValue == rare.blurRadius { return }; rare.blurRadius = newValue }
    }
    /// The blur ends at the edges of what it blurs, and lets nothing through.
    public var blurIsOpaque: Bool {
        get { rare.blurIsOpaque }
        set { if newValue == rare.blurIsOpaque { return }; rare.blurIsOpaque = newValue }
    }
    public var colors: ColorMatrix? {
        get { rare.colors }
        set { if newValue == nil && rare.colors == nil { return }; rare.colors = newValue }
    }
    public var softEdge: SoftEdge? {
        get { rare.softEdge }
        set { if newValue == nil && rare.softEdge == nil { return }; rare.softEdge = newValue }
    }
    /// The first one gets the content, and the next ones what came out of the one before.
    public var shaders: [ShaderEffect] {
        get { rare.shaders }
        set { if newValue.isEmpty && rare.shaders.isEmpty { return }; rare.shaders = newValue }
    }
    /// How it mixes with what is behind it.
    public var blendMode: BlendMode? {
        get { rare.blendMode }
        set { if newValue == nil && rare.blendMode == nil { return }; rare.blendMode = newValue }
    }
    /// The ways that only drawings in a canvas can ask for.
    public var compositing: Compositing? {
        get { rare.compositing }
        set { if newValue == nil && rare.compositing == nil { return }; rare.compositing = newValue }
    }
    /// How it mixes with the glass it sits on.
    public var glassBlend: GlassBlend? {
        get { rare.glassBlend }
        set { if newValue == nil && rare.glassBlend == nil { return }; rare.glassBlend = newValue }
    }
    /// Set where the content lies on glass: whether that is dark. System colors in here change with it.
    public var glassBelow: Bool? {
        get { rare.glassBelow }
        set { if newValue == nil && rare.glassBelow == nil { return }; rare.glassBelow = newValue }
    }
    /// Draws the glass of everything inside as one piece below the rest. Pieces closer than about half of this flow together.
    public var glassSpacing: CGFloat? {
        get { rare.glassSpacing }
        set { if newValue == nil && rare.glassSpacing == nil { return }; rare.glassSpacing = newValue }
    }
    /// How pieces of glass that are gone now leave, by the view they belonged to.
    var glassRemovals: [Int: [TransitionPart]] {
        get { rare.glassRemovals }
        set { if newValue.isEmpty && rare.glassRemovals.isEmpty { return }; rare.glassRemovals = newValue }
    }
    /// Area that takes touches in addition to visible content.
    public var contentShape: Path? {
        get { rare.contentShape }
        set { if newValue == nil && rare.contentShape == nil { return }; rare.contentShape = newValue }
    }
    public var allowsHitTesting: Bool {
        get { rare.allowsHitTesting }
        set { if newValue == rare.allowsHitTesting { return }; rare.allowsHitTesting = newValue }
    }
    /// Nothing inside takes touches outside of this.
    var touchArea: CGRect? {
        get { rare.touchArea }
        set { if newValue == nil && rare.touchArea == nil { return }; rare.touchArea = newValue }
    }
    /// Isn't drawn, and still has accessibility elements.
    var standsForAnother: Bool {
        get { rare.standsForAnother }
        set { if newValue == rare.standsForAnother { return }; rare.standsForAnother = newValue }
    }
    /// A key that taps the first button inside.
    var shortcut: KeyboardShortcut? {
        get { rare.shortcut }
        set { if newValue == nil && rare.shortcut == nil { return }; rare.shortcut = newValue }
    }
    /// What keys can reach although it isn't on the screen.
    var keyExtras: KeyExtras? {
        get { rare.keyExtras }
        set { if newValue == nil && rare.keyExtras == nil { return }; rare.keyExtras = newValue }
    }
    /// How far bars and cutouts reach over the view. Only from `_tellingCoveredEdges`.
    public var coveredEdges: EdgeInsets? {
        get { rare.coveredEdges }
        set { if newValue == nil && rare.coveredEdges == nil { return }; rare.coveredEdges = newValue }
    }
    /// How far bars that veil what scrolls under them reach over the view. Only from `_tellingCoveredEdges`.
    public var veiledEdges: VeiledEdges? {
        get { rare.veiledEdges }
        set { if newValue == nil && rare.veiledEdges == nil { return }; rare.veiledEdges = newValue }
    }
    public var accessibility: AccessibilityProperties? {
        get { rare.accessibility }
        set { if newValue == nil && rare.accessibility == nil { return }; rare.accessibility = newValue }
    }
    /// Whether the nodes under this one go back to the animation of the transaction.
    public var resetsAnimation: Bool {
        get { rare.resetsAnimation }
        set { if newValue == rare.resetsAnimation { return }; rare.resetsAnimation = newValue }
    }
    /// How the node comes and goes. Nil looks for one further inside.
    public var transition: NodeTransition? {
        get { rare.transition }
        set { if newValue == nil && rare.transition == nil { return }; rare.transition = newValue }
    }
    /// How nodes directly under this one leave, instead of what they said themselves.
    var childRemoval: [TransitionPart]? {
        get { rare.childRemoval }
        set { if newValue == nil && rare.childRemoval == nil { return }; rare.childRemoval = newValue }
    }
    /// Set on a node that something else has fully covered, and which therefore has no children.
    /// Says how it moved out of the way.
    public var covered: [TransitionPart]? {
        get { rare.covered }
        set { if newValue == nil && rare.covered == nil { return }; rare.covered = newValue }
    }
    /// Set on a row that is too far from the visible part to be drawn.
    var isLeftOut: Bool {
        get { rare.isLeftOut }
        set { if newValue == rare.isLeftOut { return }; rare.isLeftOut = newValue }
    }
    /// Where it was before, when it was too far away to be drawn.
    var cameFrom: CGPoint? {
        get { rare.cameFrom }
        set { if newValue == nil && rare.cameFrom == nil { return }; rare.cameFrom = newValue }
    }
    /// What it is in a navigation bar whose parts move on their own.
    var barElement: BarElement? {
        get { rare.barElement }
        set { if newValue == nil && rare.barElement == nil { return }; rare.barElement = newValue }
    }
    /// Draws the node's shape in states between two others.
    public var morph: ShapeMorph? {
        get { rare.morph }
        set { if newValue == nil && rare.morph == nil { return }; rare.morph = newValue }
    }
}

/// How far bars reach over a view from its edges, and the height of the one at the top without what is above it.
@_spi(Host) public struct VeiledEdges: Hashable, Sendable { public var top: CGFloat, bottom: CGFloat, ownTop: CGFloat }

/// Makes content blurrier and fainter from one side of an area to the other. The values are evenly spaced over the fade, and the
/// last ones go on after it. The glows say how much of a second, wider blur is added.
@_spi(Host) public struct SoftEdge: Hashable, Sendable {
    public var area: CGRect, towardsEnd: Bool, fade: CGFloat, blurs: [Double], strengths: [Double], glows: [Double], glowRadius: CGFloat
    /// From left to right (or back) in place of down. The blur then grows evenly from none to the last one, and nothing fades or glows.
    public var isSideways = false
}

/// What a node does with input.
@_spi(Host) @MainActor public final class Interaction {
    public var isEnabled = true
    public var onTap: (() -> Void)?
    /// Where the finger is while `onTap` runs, in the window and in the view. Nil when something else than a finger set it off.
    var tapPlace: (window: CGPoint, view: CGPoint)?
    public var tapCount = 1
    /// What fewer taps than `tapCount` do. Some wait until no further tap comes.
    var fewerTaps: [(count: Int, waits: Bool, action: () -> Void)] = []
    /// Whether the gestures of the views inside are turned off.
    var mutesInside = false
    /// Where the named coordinate spaces around the view start, in the window.
    var spaces: [AnyHashable: CGPoint] = [:]
    /// The start of a space in the window, when the view itself starts at `origin`.
    func start(of space: CoordinateSpace, _ origin: CGPoint) -> CGPoint {
        switch space {
        case .global: .zero
        case .local: origin
        case .named(let name): spaces[name] ?? origin
        }
    }
    /// Stands for a gesture recognizer of UIKit, which gets the touches itself.
    var recognizer: AnyObject?
    public var onPress: ((Bool) -> Void)?
    /// Whether a finger that came down here is still on the screen. It only watches, whoever else takes the touch. Scrolling ends it.
    var onTouch: ((Bool) -> Void)?
    public var onLongPress: (() -> Void)?
    public var longPressDuration = 0.5
    /// How far the finger may move before the press is over.
    var longPressDistance: CGFloat = 10
    /// Whether a finger rests here that may become a long press. It starts a moment after the touch, and ends when it moves on, lifts or has been held long enough.
    var onRest: ((Bool) -> Void)?
    /// Set where a drag may only follow the long press. Runs when the finger lifts without one.
    var endOfPress: (() -> Void)?
    var drag: DragHandler?
    /// Gestures with two fingers.
    var pinches: [PinchHandler] = []
    /// Works next to other gestures, or before those of the views inside.
    var isSimultaneous = false, isHighPriority = false
    /// Pulls a sheet down, once the content under the finger has nothing left to scroll that way.
    var pull: DragHandler?
    /// The sheet can grow too, so `pull` also takes movements up.
    var pullsBothWays = false
    /// Takes the screen along, for a swipe that starts at the leading edge.
    var goBack: DragHandler?
    /// Moves the content by a finger movement in points. The flag says that the finger let go, so
    /// that scrolling can settle on a target.
    public var onScroll: ((CGSize, _ isEnd: Bool) -> Void)?
    var onScrollPhase: ((ScrollPhase) -> Void)?
    /// The directions `onScroll` moves in, and whether it stops only at certain places.
    public var scrollAxes = Axis.Set.vertical, settlesOnTargets = false
    /// Of two axes, a finger moves only the one that it started along.
    var locksAxis = false
    /// Moves the content past its end by some points, without changing the scroll position.
    var onStretch: ((CGSize) -> Void)?
    /// Loads new content, once the finger has pulled far enough and lets go.
    /// Starts to refresh, and says whether it wasn't already.
    var onRefresh: (() -> Bool)?
    /// How far the content comes down with the finger before it resists.
    var freePull: CGFloat = 0
    /// When scrolling closes the keyboard.
    enum KeyboardGoes { case never, atOnce, whenReached }
    var keyboardGoes = KeyboardGoes.never
    var scrollPosition = CGPoint.zero, scrollLimit = CGPoint.zero, isRightToLeft = false
    /// The size of a pixel in a scroll view, whose content moves by whole ones.
    var pixel: CGFloat?
    /// Receives a position along the node's width, 0...1.
    public var onSlide: ((Double) -> Void)?
    public var text: TextInput?
    /// Removes the list row this belongs to, as a full swipe does.
    public var onDelete: (() -> Void)?
    /// Moves a list row aside to show its buttons. The flag says whether it can move in a direction, 1 for right and -1 for left.
    var swipe: (handler: DragHandler, canMove: (CGFloat) -> Bool)?
    var isSwipeButton = false
    /// In the menu over a text, which any other touch closes.
    var isInEditMenu = false
    /// Picks up what the view stands for, once the finger has rested on it. Nil when there is nothing to pick up.
    var lift: (() -> DragPayload?)?
    /// The movable list row that this is, so that content of the row with a payload of its own can still move the row.
    var row: (source: Int, index: Int)?
    /// Moves this row within its `ForEach`, and how far it now stands from its place to make room.
    var moveRow: (@MainActor (IndexSet, Int) -> Void)?, rowShift: CGFloat = 0
    /// Lifts the view around it without waiting, as the handle of a row does.
    var liftsAtOnce = false
    var drop: DropTarget?
    /// What modifiers around a source or a target say about it.
    var dragConfiguration: DragConfiguration?, dropConfiguration: ((DropSession) -> DropConfiguration)?
    var dragUpdated: ((DragSession) -> Void)?, dropUpdated: ((DropSession) -> Void)?
    var dragContainer: DragContainer?, dragSelection: (() -> [AnyHashable])?
    /// The place of an item in a `reorderContainer`, and the one after it.
    var reorderPlaces: (own: ReorderPlace, next: ReorderPlace)?
    /// Whether a list row passes taps anywhere in the row to this.
    var fillsRow = false
    /// What a tap did before it also counted for the other buttons in the row.
    var onOwnTap: (() -> Void)?
    public struct TextInput {
        public var id: Int
        public var get: () -> String, set: (String) -> Void
        public var submit: () -> Void
        public var focusChanged: (Bool) -> Void
        var isInAlert = false
        var traits: () -> KeyboardTraits
        /// The key presses that the app wants to see first.
        var keyHandlers: () -> [KeyHandler] = { [] }
        let geometry: TextGeometry
    }
}

@_spi(Host) public struct AccessibilityProperties {
    public enum Element: Sendable { case inherit, ignoreChildren, combineChildren, containChildren }
    public var element = Element.inherit
    public var role: String?
    public var label: String?, value: String?, hint: String?, identifier: String?
    public var isHidden = false
    /// Elements with these roles become plain texts.
    var removedRoles: Set<String> = []
    public var isDisabled = false
    /// Behind something that has to be closed first.
    var isCovered = false
    /// List rows: a single button or text inside is reported with the row's frame.
    var givesFrameToContent = false
    /// Where the app says that activating the element taps, for a view of a size.
    var activation: ((CGSize) -> CGPoint)?
    /// Other names that a voice can call the element by.
    var inputLabels: [String]?
    /// Elements with a higher one come before others beside them.
    var sortPriority: Double?
    /// Asked only when someone looks at the tree, because some are the buttons of a view.
    var actions: (@MainActor () -> [AccessibilityElement.Action])?
    /// The title of a control whose title isn't drawn. It goes in front of the names of the buttons inside.
    var title: String?
    /// Text fields: how much larger than the text the field looks. Nil reports what is drawn.
    var fieldMargins: EdgeInsets?
    /// Only for UI tests: puts what is inside into an element of this type, such as a navigation bar or a row.
    var container: AccessibilityElement.Details?, containerIdentifier: String?, containerLabel: String?
    /// Only for UI tests: more about the element itself.
    var details: AccessibilityElement.Details?
}

/// Same fields as the project's shared accessibility JSON.
@_spi(Host) public struct AccessibilityElement: Codable, Equatable, Sendable {
    /// What a UI test can ask for beyond that, see viewer/PROTOCOL.md.
    public struct Details: Codable, Equatable, Sendable { public var type: String?, placeholder: String?, selected: Bool?, focused: Bool?, hittable: Bool? }
    /// Whether a UI test started this app. Other apps don't tell more.
    static let isTested = ProcessInfo.processInfo.environment["SIM_TEST_TREE"] == "1"
    public var role: String
    public var label: String?, identifier: String?, value: String?
    /// x, y, width and height in window coordinates.
    public var frame: [Double]
    public var enabled: Bool?
    /// True for elements behind something that has to be closed first. What is inside them doesn't repeat it. Trees for UI tests and for comparing with Apple's leave it out.
    public var covered: Bool?
    public var children: [AccessibilityElement] = []
    public var details: Details?
    /// Where activating the element taps, when that is not its middle. Not part of the JSON.
    public var activationPoint: CGPoint?
    /// What the app says that activating the element does.
    public var hint: String?
    public var inputLabels: [String]?
    var sortPriority = 0.0
    /// What an assistive app can do with the element beyond a tap. The names are those of the app, or `increment`, `decrement`, `escape` and the like.
    public struct Action: Equatable, Sendable {
        public let name: String, perform: @MainActor @Sendable () -> Void
        public static func == (a: Self, b: Self) -> Bool { a.name == b.name }
    }
    public var actions: [Action] = []
    /// By priority, and otherwise as they were.
    static func sorted(_ all: [Self]) -> [Self] {
        if all.allSatisfy({ $0.sortPriority == 0 }) { return all }
        return all.enumerated().sorted { ($1.element.sortPriority, $0.offset) < ($0.element.sortPriority, $1.offset) }.map(\.element)
    }
    /// A picture that the app gave no label. A button with a text is called only by the text.
    var isUnnamedImage = false
    /// The identifier is the name of a symbol, until the app gives one.
    var hasSymbolIdentifier = false
    private enum CodingKeys: String, CodingKey { case role, label, identifier, value, frame, enabled, children }
    func scaled(_ x: Double, _ y: Double, around c: CGPoint) -> Self {
        var copy = self
        copy.frame = [c.x + (frame[0] - c.x) * x, c.y + (frame[1] - c.y) * y, frame[2] * x, frame[3] * y]
        copy.activationPoint = activationPoint.map { CGPoint(x: c.x + ($0.x - c.x) * x, y: c.y + ($0.y - c.y) * y) }
        copy.children = children.map { $0.scaled(x, y, around: c) }
        return copy
    }
    /// The elements the way Apple's simulator was seen to report them to UI tests, where that differs from what a screen reader gets.
    static func forTests(_ all: [Self], inRow: Bool = false) -> [Self] {
        var result = all.map { one in
            var one = one
            let type = one.details?.type
            switch one.role {
            case "button", "link", "radioButton":
                // Only a row's button has its texts as elements of their own.
                one.children = inRow ? forTests(withoutButtons(one.children), inRow: true) : []
                return one
            case "switch" where one.children.isEmpty:
                // The row and the switch in it are both switches.
                if let label = one.label { one.children = [Self(role: "staticText", label: label, frame: one.frame)] }
                let width = min(51, one.frame[2]), height = min(31, one.frame[3])
                var knob = Self(role: "switch", value: one.value, frame: [one.frame[0] + one.frame[2] - width, one.frame[1] + (one.frame[3] - height) / 2, width, height], enabled: one.enabled)
                if one.details?.hittable == false { knob.cover() }
                one.children.append(knob)
                return one
            case "stepper":
                // It has the title as its label. Its buttons go by their pictures on iOS 18.
                let texts = one.children.filter { $0.role == "staticText" }
                if one.label == nil, !texts.isEmpty { one.label = texts.compactMap(\.label).joined(separator: ", ") }
                one.children.removeAll { $0.role == "staticText" }
                for index in one.children.indices where one.children[index].identifier == nil { one.children[index].identifier = ["Increment": "add", "Decrement": "remove"][one.children[index].label ?? ""] }
            default: break
            }
            if type == "collectionView" {
                // A list has no cells for rows that are out of sight.
                let (top, bottom) = (one.frame[1], one.frame[1] + one.frame[3])
                one.children.removeAll { $0.details?.type == "cell" && ($0.frame[1] >= bottom || $0.frame[1] + $0.frame[3] <= top) }
            }
            one.children = forTests(one.children, inRow: inRow || type == "cell")
            return one
        }
        // A bar comes before the page under it.
        if let bar = result.firstIndex(where: { $0.details?.type == "navigationBar" }), bar > 0 {
            let bars = result.filter { $0.details?.type == "navigationBar" }
            result.removeAll { $0.details?.type == "navigationBar" }
            result.insert(contentsOf: bars, at: 0)
        }
        return result
    }
    /// A button in the label of another is no element of its own, only what it shows is.
    private static func withoutButtons(_ all: [Self]) -> [Self] {
        all.flatMap { ["button", "link"].contains($0.role) ? withoutButtons($0.children) : [$0] }
    }
    /// The two buttons carry the title and value of their stepper.
    mutating func nameStepperButtons() {
        let title = children.filter { $0.role != "button" }.compactMap(\.label).joined(separator: ", ")
        for index in children.indices where children[index].role == "button" {
            let name = children[index].label ?? ""
            children[index].label = title.isEmpty ? name : "\(title), \(name)"
            children[index].identifier = name
            children[index].value = value
        }
    }
    /// Something else takes the touches on it.
    mutating func cover() {
        details = details ?? .init()
        details?.hittable = false
        for index in children.indices { children[index].cover() }
    }
}

extension RenderNode {
    /// The elements an assistive client or a test agent sees, in reading order of the view tree.
    @_spi(Host) @MainActor public func accessibilityElements(origin: CGPoint = .zero) -> [AccessibilityElement] {
        let rect = CGRect(origin: origin + frame.origin, size: frame.size)
        func element(_ role: String, label: String? = nil, value: String? = nil) -> AccessibilityElement {
            AccessibilityElement(role: role, label: label, identifier: nil, value: value, frame: [rect.minX, rect.minY, rect.width, rect.height].map { Double($0) })
        }
        let properties = accessibility
        if properties?.isHidden == true || (opacity <= 0 && !standsForAnother) { return [] }
        var result = children.flatMap { $0.accessibilityElements(origin: rect.origin) }
        switch content {
        case .text(let text): result.insert(element("staticText", label: text.spoken), at: 0)
        case .image(.system(let symbol), let drawing):
            var image = element("image", label: drawing.label ?? drawing.spokenName ?? BundledName.split(symbol.name.hasPrefix(CustomSymbol.prefix) ? String(symbol.name.dropFirst()) : symbol.name).name)
            if !symbol.name.hasPrefix(CustomSymbol.prefix) { (image.identifier, image.hasSymbolIdentifier) = (symbol.name, true) }
            if let part = drawing.outline { image.frame = [image.frame[0] + image.frame[2] * part.minX, image.frame[1] + image.frame[3] * part.minY, image.frame[2] * part.width, image.frame[3] * part.height] }
            image.isUnnamedImage = drawing.label == nil
            if drawing.label != "" { result.insert(image, at: 0) }
        case .image(.named(let name), let drawing): 
            var image = element("image", label: drawing.label ?? BundledName.split(name).name)
            image.isUnnamedImage = drawing.label == nil
            if drawing.label != "" { result.insert(image, at: 0) }
        case .image(.pixels(_, let label?), _): result.insert(element("image", label: label), at: 0)
        case .group, .shape, .glass, .image(.pixels, _): break
        }
        // `ignoreChildren` and `combineChildren` work out their own transformed area.
        if properties?.element != .ignoreChildren, properties?.element != .combineChildren {
            for case .scale(let x, let y, let anchor) in transforms {
                let c = CGPoint(x: rect.minX + rect.width * anchor.x, y: rect.minY + rect.height * anchor.y)
                result = result.map { $0.scaled(Double(x), Double(y), around: c) }
            }
        }
        guard let properties else { return result }
        if properties.element == .combineChildren || properties.element == .containChildren { result = AccessibilityElement.sorted(result) }
        if properties.givesFrameToContent, result.count == 1, ["button", "staticText", "genericElement", "textField", "secureTextField"].contains(result[0].role) {
            if result[0].activationPoint == nil, result[0].role != "button" { result[0].activationPoint = firstControl(origin) }
            result[0].frame = [rect.minX, rect.minY, rect.width, rect.height].map { Double($0) }
        }
        func joinedLabel() -> String? {
            let named = properties.role == "button" ? result.filter { !$0.isUnnamedImage && $0.label != nil } : []
            let labels = (named.isEmpty ? result : named).compactMap(\.label)
            return labels.isEmpty ? nil : labels.joined(separator: ", ")
        }
        switch properties.element {
        case .inherit: break
        case .ignoreChildren:
            // Apple reports the area that the content really covers, before clipping.
            let drawn = contentFrame
            var area = (drawn.isNull ? frame : drawn).offsetBy(dx: origin.x, dy: origin.y)
            var single = element(properties.role ?? "genericElement")
            if let m = properties.fieldMargins { area = CGRect(x: rect.minX - m.leading, y: rect.minY - m.top, width: rect.width + m.width, height: rect.height + m.height) }
            single.frame = [area.minX, area.minY, area.width, area.height].map { Double($0) }
            result = [single]
        case .combineChildren:
            // Buttons in the label of a button, link or switch stay elements of their own. Measured on iOS 18.0 and 27.2. Text fields: a guess.
            var inner: [AccessibilityElement] = []
            if [nil, "button", "link", "switch"].contains(properties.role), !AccessibilityElement.isTested {
                let isButton = { (one: AccessibilityElement) in ["button", "link", "textField", "secureTextField"].contains(one.role) }
                if result.contains(where: { !isButton($0) }) { inner = result.filter(isButton); result.removeAll(where: isButton) }
            }
            let parts = result
            // A button is found by the name of its symbol, a switch isn't. Measured on iOS 18.0 and 27.2.
            let named = parts.first { $0.identifier != nil && !$0.hasSymbolIdentifier } ?? (properties.role == "switch" ? nil : parts.first { $0.identifier != nil })
            result = [element(properties.role ?? (inner.isEmpty ? "genericElement" : "button"), label: joinedLabel(), value: result.compactMap(\.value).first)]
            if properties.identifier == nil, let named { (result[0].identifier, result[0].hasSymbolIdentifier) = (named.identifier, named.hasSymbolIdentifier) }
            // Combining keeps what the parts can do.
            result[0].actions = parts.flatMap(\.actions)
            result[0].children = inner
            result[0].hint = parts.lazy.compactMap(\.hint).first
            // A test finds a button by the text in it too.
            if AccessibilityElement.isTested, properties.role == "button" || properties.role == "link" { result[0].children = parts }
            // Apple counts what the content covers, before clipping.
            let drawn = contentFrame.offsetBy(dx: origin.x, dy: origin.y).union(rect)
            result[0].frame = [drawn.minX, drawn.minY, drawn.width, drawn.height].map { Double($0) }
            if drawn != rect, interaction?.onTap != nil { result[0].activationPoint = CGPoint(x: rect.midX, y: rect.midY) }
            if interaction == nil { result[0].activationPoint = firstControl(origin) }
        case .containChildren:
            var container = element(properties.role ?? "group")
            container.children = result
            container.value = properties.value
            // Apple's lists for UI tests have the plain names.
            if properties.role == "stepper", !AccessibilityElement.isTested { container.nameStepperButtons() }
            result = [container]
        }
        if let place = properties.activation?(rect.size) { for i in result.indices { result[i].activationPoint = CGPoint(x: rect.minX + place.x, y: rect.minY + place.y) } }
        if properties.element == .inherit, let title = properties.title, title != "" {
            func name(_ element: inout AccessibilityElement) { element.label = element.label.map { "\(title), \($0)" } ?? title }
            for i in result.indices {
                if result[i].role == "button" { name(&result[i]) }
                if ["slider", "switch"].contains(result[i].role), result[i].label == nil { result[i].label = title }
                if result[i].role == "stepper", AccessibilityElement.isTested { name(&result[i]) } else if result[i].role == "stepper" { for j in result[i].children.indices { name(&result[i].children[j]) } }
            }
        }
        // Colors, shapes and pictures made in code are no elements by themselves, but a name makes them one.
        if result.isEmpty, properties.element == .inherit, properties.identifier != nil || properties.value != nil || !(properties.label ?? "").isEmpty, let role = nameableRole {
            let area = contentFrame.offsetBy(dx: origin.x, dy: origin.y)
            result = [element(role)]
            result[0].frame = [area.minX, area.minY, area.width, area.height].map { Double($0) }
        }
        let actions = result.isEmpty ? [] : properties.actions?() ?? []
        for index in result.indices {
            if let hint = properties.hint { result[index].hint = hint.isEmpty ? nil : hint }
            if let labels = properties.inputLabels { result[index].inputLabels = labels }
            if let priority = properties.sortPriority { result[index].sortPriority = priority }
            // Those of the outer view come first.
            result[index].actions = actions + result[index].actions.filter { old in !actions.contains(old) }
            if properties.removedRoles.contains(result[index].role) { result[index].role = "staticText" }
            if properties.element == .inherit, let role = properties.role, role != "heading" || result[index].role != "button" { result[index].role = role }
            if let label = properties.label { result[index].label = label; result[index].isUnnamedImage = false }
            if let value = properties.value { result[index].value = value }
            if let identifier = properties.identifier, result[index].identifier == nil || result[index].hasSymbolIdentifier {
                (result[index].identifier, result[index].hasSymbolIdentifier) = (identifier, false)
                if result[index].role == "stepper", !AccessibilityElement.isTested { for j in result[index].children.indices { result[index].children[j].identifier = result[index].children[j].identifier.map { "\(identifier)-\($0)" } } }
            }
            if properties.isDisabled { result[index].enabled = false }
            if properties.isCovered { result[index].covered = true }
            if AccessibilityElement.isTested, let more = properties.details {
                var all = result[index].details ?? .init()
                (all.type, all.placeholder, all.selected, all.focused) = (more.type ?? all.type, more.placeholder ?? all.placeholder, more.selected ?? all.selected, more.focused ?? all.focused)
                result[index].details = all
                if more.hittable == false { result[index].cover() }
            }
        }
        if AccessibilityElement.isTested, let container = properties.container {
            var outer = AccessibilityElement(role: "group", label: properties.containerLabel, identifier: properties.containerIdentifier, frame: [rect.minX, rect.minY, rect.width, rect.height].map { Double($0) })
            (outer.details, outer.children) = (container, result)
            if container.type == "pickerWheel" {
                // Its value is the row in the middle.
                outer.value = result.first { $0.details?.selected == true }?.label
                outer.children = []
            }
            return [outer]
        }
        return result
    }

    /// What something drawn without an element of its own becomes when the app names it. `nil` for nothing and for hidden views.
    private var nameableRole: String? {
        if accessibility?.isHidden == true { return nil }
        switch content {
        case .image(.pixels, _): return "image"
        case .image, .text: return nil  // decorative
        case .shape, .glass: return "genericElement"
        case .group:
            let roles = children.compactMap(\.nameableRole)
            return roles.count == 1 ? roles[0] : roles.isEmpty ? nil : "genericElement"
        }
    }
    /// The middle of the first thing inside that takes taps.
    @MainActor private func firstControl(_ origin: CGPoint) -> CGPoint? {
        let position = origin + frame.origin
        for child in children {
            let start = position + child.frame.origin
            if child.interaction?.onTap != nil { return CGPoint(x: start.x + child.frame.width / 2, y: start.y + child.frame.height / 2) }
            if let found = child.firstControl(position) { return found }
        }
        return nil
    }
    /// The box around everything drawn in the node, transformed, in the parent's coordinates.
    /// Null when nothing is drawn.
    var contentFrame: CGRect {
        var box = CGRect(origin: .zero, size: frame.size)
        if case .group = content { box = .null }
        for child in children { box = box.union(child.contentFrame) }
        if box.isNull { return box }
        for transform in transforms {
            func map(_ anchor: UnitPoint, _ move: (CGPoint) -> CGPoint) {
                let c = CGPoint(x: frame.width * anchor.x, y: frame.height * anchor.y)
                let corners = [(box.minX, box.minY), (box.maxX, box.minY), (box.minX, box.maxY), (box.maxX, box.maxY)].map { p -> CGPoint in
                    let q = move(CGPoint(x: p.0 - c.x, y: p.1 - c.y))
                    return CGPoint(x: q.x + c.x, y: q.y + c.y)
                }
                let xs = corners.map(\.x), ys = corners.map(\.y)
                box = CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
            }
            switch transform {
            case .scale(let x, let y, let anchor): map(anchor) { CGPoint(x: $0.x * x, y: $0.y * y) }
            case .rotation(let a, let anchor): map(anchor) { CGPoint(x: $0.x * cos(a) - $0.y * sin(a), y: $0.x * sin(a) + $0.y * cos(a)) }
            case .rotation3D(let a, let axis, let anchor, let z, let perspective):
                let distance = max(frame.width, frame.height) / max(perspective, 1e-6)
                map(anchor) { p in
                    let (x, y, depth) = Self.rotate(p, z, a, axis)
                    let k = 1 / max(1 - (depth + z) / distance, 1e-6)
                    return CGPoint(x: x * k, y: y * k)
                }
            case .wheel(let place): map(.center) { place.project($0) }
            case .matrix(let m): map(.topLeading) { $0.applying(m) }
            }
        }
        return box.offsetBy(dx: frame.minX, dy: frame.minY)
    }
    /// Rodrigues' formula for a point in the plane z = -anchorZ.
    private static func rotate(_ p: CGPoint, _ anchorZ: CGFloat, _ angle: Double, _ axis: [Double]) -> (x: CGFloat, y: CGFloat, z: CGFloat) {
        let length = (axis[0] * axis[0] + axis[1] * axis[1] + axis[2] * axis[2]).squareRoot()
        guard length > 0 else { return (p.x, p.y, 0) }
        let k = axis.map { $0 / length }, v = [Double(p.x), Double(p.y), -Double(anchorZ)], c = cos(angle), s = sin(angle)
        let dot = k[0] * v[0] + k[1] * v[1] + k[2] * v[2]
        let cross = [k[1] * v[2] - k[2] * v[1], k[2] * v[0] - k[0] * v[2], k[0] * v[1] - k[1] * v[0]]
        let r = (0..<3).map { v[$0] * c + cross[$0] * s + k[$0] * dot * (1 - c) }
        return (CGFloat(r[0]), CGFloat(r[1]), CGFloat(r[2]))
    }

    /// The interactions under a point in the parent's coordinates, innermost first. Nil when
    /// nothing at the point takes touches.
    @MainActor public func hitTest(_ point: CGPoint) -> [(interaction: Interaction, unit: CGPoint)]? {
        guard allowsHitTesting, opacity > 0 else { return nil }
        let local = untransformed(point) - frame.origin
        if let clip, !clipLetsTouchesIn, !clip.contains(local) { return nil }
        if let touchArea, !touchArea.contains(local) { return nil }
        func mine() -> [(interaction: Interaction, unit: CGPoint)] {
            interaction.map { [($0, CGPoint(x: frame.width > 0 ? local.x / frame.width : 0, y: frame.height > 0 ? local.y / frame.height : 0))] } ?? []
        }
        for child in children.reversed() {
            if let hit = child.hitTest(local) { return hit + mine() }
        }
        let bounds = CGRect(origin: .zero, size: frame.size)
        let isInside: Bool
        switch content {
        case .group: isInside = false
        // What is filled with a clear color lets touches through, unless it has a `contentShape`.
        case .shape(_, .color(let color), _) where color.opacity == 0: isInside = false
        case .shape(let path, _, let drawing): isInside = drawing.stroke == nil && path.contains(local, eoFill: drawing.evenOdd)
        case .text, .image: isInside = bounds.contains(local)
        case .glass(let glass): isInside = glass.shapes.contains { $0.rect.contains(local) && $0.placedOutline?.contains(local) != false }
        }
        return isInside || contentShape?.contains(local) == true ? mine() : nil
    }

    /// A plane that is turned in space, as a matrix: from where its origin and its two directions go.
    func projection(_ angle: Double, _ axis: [Double], _ z: CGFloat, _ perspective: CGFloat) -> [Double] {
        let distance = max(frame.width, frame.height) / max(perspective, 1e-6), origin = Self.rotate(.zero, z, angle, axis)
        func row(_ p: CGPoint) -> [CGFloat] {
            let q = Self.rotate(p, z, angle, axis)
            return [q.x - origin.x, q.y - origin.y, -(q.z - origin.z) / distance]
        }
        let matrix = row(CGPoint(x: 1, y: 0)) + row(CGPoint(x: 0, y: 1)) + [origin.x, origin.y, 1 - (origin.z + z) / distance]
        return matrix.map { Double($0) }
    }

    private func untransformed(_ point: CGPoint) -> CGPoint {
        transforms.reversed().reduce(point) { point, transform in
            switch transform {
            case .scale(let x, let y, let anchor):
                guard x != 0, y != 0 else { return CGPoint(x: -1e9, y: -1e9) }
                let c = CGPoint(x: frame.minX + frame.width * anchor.x, y: frame.minY + frame.height * anchor.y)
                return CGPoint(x: c.x + (point.x - c.x) / x, y: c.y + (point.y - c.y) / y)
            case .rotation(let angle, let anchor):
                let c = CGPoint(x: frame.minX + frame.width * anchor.x, y: frame.minY + frame.height * anchor.y)
                let d = point - c
                return CGPoint(x: c.x + d.x * cos(angle) + d.y * sin(angle), y: c.y - d.x * sin(angle) + d.y * cos(angle))
            case .rotation3D(let angle, let axis, let anchor, let z, let perspective):
                let c = CGPoint(x: frame.minX + frame.width * anchor.x, y: frame.minY + frame.height * anchor.y)
                return inverse(of: projection(angle, axis, z, perspective)).map { (point - c).applying($0) + c } ?? CGPoint(x: -1e9, y: -1e9)
            case .matrix(let m): return inverse(of: m).map { (point - frame.origin).applying($0) + frame.origin } ?? CGPoint(x: -1e9, y: -1e9)
            case .wheel(let place):
                let c = CGPoint(x: frame.midX, y: frame.midY)
                return place.unproject(point - c) + c
            }
        }
    }
}
extension RenderNode {
    /// For hosts that draw parts of a tree by themselves.
    @_spi(Host) public static func group(id: Int, frame: CGRect, _ children: [RenderNode]) -> RenderNode {
        var node = RenderNode(id: id, frame: frame)
        node.children = children
        return node
    }
}
