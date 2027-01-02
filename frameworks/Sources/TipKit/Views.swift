import SwiftUI
import UIKit
import _SwiftUI_UIKit

// MARK: Styles

@MainActor @preconcurrency public protocol TipViewStyle: Sendable {
  associatedtype Body: View
  typealias Configuration = TipViewStyleConfiguration
  @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body
}
public struct TipViewStyleConfiguration {
  public let tip: any Tip
  public let title: Text?, message: Text?, image: Image?, actions: [Tips.Action]
}
/// The title beside its picture, the message under it, and a line of its own for each button.
public struct MiniTipViewStyle: TipViewStyle {
  public init() {}
  public func makeBody(configuration: Configuration) -> some View { MiniTip(configuration: configuration) }
}
extension TipViewStyle where Self == MiniTipViewStyle { public static var miniTip: MiniTipViewStyle { MiniTipViewStyle() } }

private struct MiniTip: View {
  let configuration: TipViewStyleConfiguration
  @Environment(\.tipLook) private var look
  @Environment(\.tipPerform) private var perform
  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      if let image = configuration.image {
        Group {
          if let size = look.imageSize { image.resizable().scaledToFit().frame(width: size.width, height: size.height) } else { image.font(.system(size: 34)).frame(minWidth: 40) }
        }.foregroundStyle(look.imageStyle ?? AnyShapeStyle(.tint), look.imageStyles.first ?? look.imageStyle ?? AnyShapeStyle(.tint), look.imageStyles.last ?? look.imageStyle ?? AnyShapeStyle(.tint))
      }
      VStack(alignment: .leading, spacing: 4) {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
          configuration.title?.font(.headline).fixedSize(horizontal: false, vertical: true)
          Spacer(minLength: 0)
          Button { configuration.tip.invalidate(reason: .tipClosed) } label: { Image(systemName: "xmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary) }
            .buttonStyle(.plain).accessibilityLabel("Close")
        }
        configuration.message?.font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        ForEach(Array(configuration.actions.enumerated()), id: \.offset) { _, action in
          Divider().padding(.vertical, 6)
          Button { action.handler(); perform(action) } label: { action.label().fontWeight(action.index == 0 ? .semibold : .regular).frame(maxWidth: .infinity, alignment: .leading) }
            .buttonStyle(.borderless).disabled(action.disabled)
        }
      }
    }.padding(16)
  }
}

struct TipLook {
  var background: AnyShapeStyle?, corner: CGFloat = 13, imageSize: CGSize?, imageStyle: AnyShapeStyle?, imageStyles: [AnyShapeStyle] = []
  var behind = PresentationBackgroundInteraction.automatic
}
private struct LookKey: EnvironmentKey { static var defaultValue: TipLook { TipLook() } }
private struct StyleKey: EnvironmentKey { static var defaultValue: (any TipViewStyle)? { nil } }
/// The UIKit view around it, which knows better when it left the screen.
private struct HolderKey: EnvironmentKey { static var defaultValue: UUID? { nil } }
private struct PerformKey: EnvironmentKey { static var defaultValue: (Tips.Action) -> Void { { _ in } } }
extension EnvironmentValues {
  var tipLook: TipLook { get { self[LookKey.self] } set { self[LookKey.self] = newValue } }
  var tipStyle: (any TipViewStyle)? { get { self[StyleKey.self] } set { self[StyleKey.self] = newValue } }
  var tipHolder: UUID? { get { self[HolderKey.self] } set { self[HolderKey.self] = newValue } }
  var tipPerform: (Tips.Action) -> Void { get { self[PerformKey.self] } set { self[PerformKey.self] = newValue } }
}
extension View {
  public func tipViewStyle(_ style: some TipViewStyle) -> some View { environment(\.tipStyle, style) }
  public func tipBackground(_ style: some ShapeStyle) -> some View { transformEnvironment(\.tipLook) { $0.background = AnyShapeStyle(style) } }
  public func tipCornerRadius(_ radius: Double, antialiased: Bool = true) -> some View { transformEnvironment(\.tipLook) { $0.corner = radius } }
  public func tipImageSize(_ size: CGSize) -> some View { transformEnvironment(\.tipLook) { $0.imageSize = size } }
  public func tipImageStyle(_ style: some ShapeStyle) -> some View { transformEnvironment(\.tipLook) { $0.imageStyle = AnyShapeStyle(style); $0.imageStyles = [] } }
  public func tipImageStyle(_ first: some ShapeStyle, _ second: some ShapeStyle) -> some View { transformEnvironment(\.tipLook) { $0.imageStyle = AnyShapeStyle(first); $0.imageStyles = [AnyShapeStyle(second)] } }
  public func tipImageStyle(_ first: some ShapeStyle, _ second: some ShapeStyle, _ third: some ShapeStyle) -> some View {
    transformEnvironment(\.tipLook) { $0.imageStyle = AnyShapeStyle(first); $0.imageStyles = [AnyShapeStyle(second), AnyShapeStyle(third)] }
  }
  /// Whether taps reach what is behind a tip in a popover.
  public func tipBackgroundInteraction(_ interaction: PresentationBackgroundInteraction) -> some View { transformEnvironment(\.tipLook) { $0.behind = interaction } }

  /// The arrow of a `TipView` with the same id points at this view.
  nonisolated public func tipAnchor<AnchorID: Hashable & Sendable>(_ id: AnchorID) -> some View { modifier(TipAnchor(id: id)) }
  /// Points at this view with the tip, when the tip is ready.
  public func popoverTip(_ tip: (any Tip)?, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) -> some View {
    modifier(TipPopover(tip: tip.map(AnyTip.init), wanted: .constant(true), anchor: .rect(.bounds), edge: arrowEdge, action: action))
  }
  public func popoverTip(_ tip: (any Tip)?, isPresented: Binding<Bool>?, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge? = nil,
                         action: @escaping (Tips.Action) -> Void = { _ in }) -> some View {
    modifier(TipPopover(tip: tip.map(AnyTip.init), wanted: isPresented ?? .constant(true), anchor: attachmentAnchor, edge: arrowEdge, action: action))
  }
  /// The arrow takes the first of the edges that is allowed, starting at the top.
  public func popoverTip(_ tip: (any Tip)?, isPresented: Binding<Bool>? = nil, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdges: Edge.Set, action: @escaping (Tips.Action) -> Void = { _ in }) -> some View {
    let edge = arrowEdges == .all ? nil : [Edge.top, .bottom, .leading, .trailing].first { arrowEdges.contains(Edge.Set($0)) }
    return modifier(TipPopover(tip: tip.map(AnyTip.init), wanted: isPresented ?? .constant(true), anchor: attachmentAnchor, edge: edge, action: action))
  }
}

// MARK: Views

/// What a tip looks like, without its background. It counts as shown while this is on screen.
struct TipContent: View {
  let tip: AnyTip, action: (Tips.Action) -> Void
  @Environment(\.tipStyle) private var style
  @Environment(\.tipHolder) private var holder
  @State private var own = UUID()
  private func styled(_ style: some TipViewStyle, _ configuration: TipViewStyleConfiguration) -> AnyView { AnyView(style.makeBody(configuration: configuration)) }
  var body: some View {
    var actions = tip.actions
    for index in actions.indices { actions[index].index = index }
    let style: any TipViewStyle = style ?? MiniTipViewStyle()
    return styled(style, TipViewStyleConfiguration(tip: tip.base, title: tip.title, message: tip.message, image: tip.image, actions: actions))
      .environment(\.tipPerform, action)
      .onAppear { Store.shared.appeared(tip, in: holder ?? own) }.onDisappear { Store.shared.disappeared(tip, in: holder ?? own) }
  }
}

/// A tip inside the app's own layout. It takes no room until the tip is ready.
@Observable @MainActor final class TipAnchors {
  static let shared = TipAnchors()
  var places: [AnyHashable: CGRect] = [:]
}
private struct TipAnchor<ID: Hashable & Sendable>: ViewModifier {
  let id: ID
  nonisolated init(id: ID) { self.id = id }
  func body(content: Content) -> some View {
    content.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { TipAnchors.shared.places[id] = $0 }.onDisappear { TipAnchors.shared.places[id] = nil }
  }
}
public struct TipView<Content: Tip>: View {
  let tip: Content?, wanted: Binding<Bool>?, edge: Edge?, action: (Tips.Action) -> Void
  /// The view that the arrow points at, where it was given one.
  var anchor: AnyHashable?
  @State private var place = CGRect.zero
  /// The side where the anchor is, and how far along it.
  private var pointing: (edge: Edge?, at: CGFloat?) {
    guard let anchor, let target = TipAnchors.shared.places[anchor], place.width > 0 else { return (edge, nil) }
    let edge = edge ?? (target.midY < place.midY ? .top : .bottom)
    return (edge, edge == .top || edge == .bottom ? target.midX - place.minX : target.midY - place.minY)
  }
  @State private var ready: Bool?
  @Environment(\.tipLook) private var look
  public init(_ tip: Content?, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) { self.tip = tip; wanted = nil; edge = arrowEdge; self.action = action }
  public init(_ tip: Content?, isPresented: Binding<Bool>?, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) { self.tip = tip; wanted = isPresented; edge = arrowEdge; self.action = action }
  public init<AnchorID: Hashable & Sendable>(_ tip: Content?, anchorID: AnchorID, action: @escaping (Tips.Action) -> Void = { _ in }) {
    self.init(tip, action: action); anchor = AnyHashable(anchorID)
  }
  public var body: some View {
    let (edge, at) = pointing
    // The tip can be another one now, so what was heard about the last one doesn't count.
    VStack(spacing: 0) {
      if let tip, wanted?.wrappedValue ?? true, ready == false ? false : tip.shouldDisplay {
        TipContent(tip: AnyTip(tip), action: action)
          .background(look.background ?? AnyShapeStyle(Color(uiColor: .secondarySystemBackground)), in: TipShape(edge: edge, corner: look.corner, at: at))
          .padding(edge.map { Edge.Set($0) } ?? [], edge == nil ? 0 : TipShape.arrow)
          .transition(.opacity)
      }
    }
    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { if anchor != nil { place = $0 } }
    .task(id: tip?.id) {
      guard let tip else { return }
      for await now in tip.shouldDisplayUpdates { withAnimation { ready = now; if !now, case .invalidated = tip.status { wanted?.wrappedValue = false } } }
    }
  }
}
extension TipView where Content == AnyTip {
  public init(_ tip: (any Tip)?, arrowEdge: Edge? = nil, action: @escaping (Tips.Action) -> Void = { _ in }) { self.init(tip.map(AnyTip.init), isPresented: nil, arrowEdge: arrowEdge, action: action) }
}

/// A rounded box, with an arrow outside of it.
private struct TipShape: Shape {
  static let arrow: CGFloat = 10
  let edge: Edge?, corner: CGFloat
  /// Where along its side the arrow is, if it isn't in the middle.
  var at: CGFloat?
  func path(in rect: CGRect) -> Path {
    var path = Path(roundedRect: rect, cornerRadius: corner, style: .continuous)
    guard let edge else { return path }
    let long = Self.arrow, half: CGFloat = 11, room = corner + half
    let x = rect.minX + min(max(at ?? rect.width / 2, room), max(rect.width - room, room)), y = rect.minY + min(max(at ?? rect.height / 2, room), max(rect.height - room, room))
    switch edge {
    case .top: path.addLines([.init(x: x - half, y: rect.minY), .init(x: x, y: rect.minY - long), .init(x: x + half, y: rect.minY)])
    case .bottom: path.addLines([.init(x: x + half, y: rect.maxY), .init(x: x, y: rect.maxY + long), .init(x: x - half, y: rect.maxY)])
    case .leading: path.addLines([.init(x: rect.minX, y: y + half), .init(x: rect.minX - long, y: y), .init(x: rect.minX, y: y - half)])
    case .trailing: path.addLines([.init(x: rect.maxX, y: y - half), .init(x: rect.maxX + long, y: y), .init(x: rect.maxX, y: y + half)])
    }
    path.closeSubpath(); return path
  }
}

private struct Turn: Equatable { let tip: String?, wanted: Bool }
private struct TipPopover: ViewModifier {
  let tip: AnyTip?, wanted: Binding<Bool>, anchor: PopoverAttachmentAnchor, edge: Edge?, action: (Tips.Action) -> Void
  @State private var shown = false
  @State private var own = UUID()
  @Environment(\.tipLook) private var look
  func body(content: Content) -> some View {
    content
      .popover(isPresented: Binding { shown && wanted.wrappedValue && tip != nil } set: { if !$0 { shown = false; wanted.wrappedValue = false; Store.shared.leavesPopover(own, forGood: false) } }, attachmentAnchor: anchor, arrowEdge: edge) {
        if let tip { TipContent(tip: tip, action: action).frame(idealWidth: 320, maxWidth: 360).presentationCompactAdaptation(.popover).presentationBackgroundInteraction(look.behind) }
      }
      .task(id: Turn(tip: tip?.id, wanted: wanted.wrappedValue)) {
        shown = false
        guard let tip else { return }
        let own = own, isWanted = wanted.wrappedValue
        for await now in Store.shared.updates({ Store.shared.takesPopover(own, ready: tip.shouldDisplay && isWanted) }) { shown = now }
        Store.shared.leavesPopover(own, forGood: true)
      }
  }
}

// MARK: UIKit

/// The hosted view of all three below.
@MainActor private final class Host {
  let tip: AnyTip, action: (Tips.Action) -> Void, controller = UIHostingController(rootView: AnyView(EmptyView()))
  let key = UUID(), edge: Edge?, boxed: Bool
  var look = TipLook(), style: (any TipViewStyle)?
  init(_ tip: AnyTip, _ edge: Edge?, boxed: Bool, _ action: @escaping (Tips.Action) -> Void) { self.tip = tip; self.edge = edge; self.boxed = boxed; self.action = action; controller.view.backgroundColor = .clear; refresh() }
  func refresh() {
    let content = boxed ? AnyView(TipView(tip, arrowEdge: edge, action: action)) : AnyView(TipContent(tip: tip, action: action))
    controller.rootView = AnyView(content.environment(\.tipLook, look).environment(\.tipStyle, style).environment(\.tipHolder, key))
  }
  func moved(on screen: Bool) { if !screen { Store.shared.disappeared(tip, in: key) } else if !boxed || tip.shouldDisplay { Store.shared.appeared(tip, in: key) } }
  func size(_ width: CGFloat) -> CGSize { controller.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)) }
}

@preconcurrency @MainActor open class TipUIView: UIView, @unchecked Sendable {
  private let host: Host
  public init(_ tip: any Tip, arrowEdge: Edge? = nil, actionHandler: @escaping (Tips.Action) -> Void = { _ in }) {
    host = Host(AnyTip(tip), arrowEdge, boxed: true, actionHandler); super.init(frame: .zero); addSubview(host.controller.view)
  }
  public required init?(coder: NSCoder) { fatalError("a tip view is made with its tip") }
  open var viewStyle: any TipViewStyle { get { host.style ?? MiniTipViewStyle() } set { host.style = newValue; changed() } }
  open var imageSize: CGSize? { get { host.look.imageSize } set { host.look.imageSize = newValue; changed() } }
  open var cornerRadius: CGFloat { get { host.look.corner } set { host.look.corner = newValue; changed() } }
  open var imageStyle: (any ShapeStyle)? { get { host.look.imageStyle } set { host.look.imageStyle = newValue.map { AnyShapeStyle($0) }; changed() } }
  open override var backgroundColor: UIColor? { get { nil } set { host.look.background = newValue.map { AnyShapeStyle(Color(uiColor: $0)) }; changed() } }
  private func changed() { host.refresh(); invalidateIntrinsicContentSize() }
  open override func didMoveToWindow() { super.didMoveToWindow(); host.moved(on: window != nil) }
  open override func layoutSubviews() { super.layoutSubviews(); host.controller.view.frame = bounds }
  open override func sizeThatFits(_ size: CGSize) -> CGSize { host.size(size.width) }
  open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: host.size(bounds.width > 0 ? bounds.width : 358).height) }
}

@preconcurrency @MainActor open class TipUIPopoverViewController: UIViewController, UIPopoverPresentationControllerDelegate, @unchecked Sendable {
  private let host: Host
  public init(_ tip: any Tip, sourceItem: any UIPopoverPresentationControllerSourceItem, actionHandler: @escaping (Tips.Action) -> Void = { _ in }) {
    host = Host(AnyTip(tip), nil, boxed: false, actionHandler); super.init(nibName: nil, bundle: nil)
    modalPresentationStyle = .popover
    popoverPresentationController?.sourceItem = sourceItem; popoverPresentationController?.delegate = self
    changed()
  }
  public required init?(coder: NSCoder) { fatalError("a tip popover is made with its tip") }
  open var viewStyle: any TipViewStyle { get { host.style ?? MiniTipViewStyle() } set { host.style = newValue; changed() } }
  open var imageSize: CGSize? { get { host.look.imageSize } set { host.look.imageSize = newValue; changed() } }
  open var imageStyle: (any ShapeStyle)? { get { host.look.imageStyle } set { host.look.imageStyle = newValue.map { AnyShapeStyle($0) }; changed() } }
  open var sourceItem: (any UIPopoverPresentationControllerSourceItem)? { get { popoverPresentationController?.sourceItem } set { popoverPresentationController?.sourceItem = newValue } }
  private func changed() { host.refresh(); let size = host.size(320); preferredContentSize = CGSize(width: min(320, ceil(size.width)), height: ceil(size.height)) }
  open override func viewDidLoad() {
    super.viewDidLoad(); addChild(host.controller); view.addSubview(host.controller.view); host.controller.didMove(toParent: self)
  }
  open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); host.moved(on: true) }
  open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); host.moved(on: false) }
  open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); host.controller.view.frame = view.bounds.inset(by: view.safeAreaInsets) }
  /// A popover on iPhone too.
  open func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { .none }
  open func adaptivePresentationStyle(for controller: UIPresentationController) -> UIModalPresentationStyle { .none }
}

@preconcurrency @MainActor open class TipUICollectionViewCell: UICollectionViewCell, @unchecked Sendable {
  private var shown: TipUIView?
  open func configureTip(_ tip: any Tip, arrowEdge: Edge? = nil, actionHandler: @escaping (Tips.Action) -> Void = { _ in }) {
    shown?.removeFromSuperview(); let view = TipUIView(tip, arrowEdge: arrowEdge, actionHandler: actionHandler); contentView.addSubview(view); shown = view; setNeedsLayout()
  }
  open override func layoutSubviews() { super.layoutSubviews(); shown?.frame = contentView.bounds }
  open override func sizeThatFits(_ size: CGSize) -> CGSize { shown?.sizeThatFits(size) ?? super.sizeThatFits(size) }
}
