import CoreGraphics
import UIKit

/// Moves the map from one place to another, or lets it run out after a finger let go.
@MainActor final class Flight: NSObject {
  let end: Projection
  private let start: Projection, move: (Projection, Bool) -> Void, seconds: Double, rise: Double, coasts: Bool, began = CACurrentMediaTime()
  private var timer: Timer?
  init(from start: Projection, to end: Projection, coasting speed: Double? = nil, _ move: @escaping (Projection, Bool) -> Void) {
    self.start = start; self.end = end; self.move = move
    // Over long ways the map goes up and comes down again.
    let way = hypot(end.center.x - start.center.x, end.center.y - start.center.y) / max(start.scale, end.scale) / max(Double(end.size.width), 1)
    // It slows down evenly, until it hardly moves.
    coasts = speed != nil
    rise = way > 2 && !coasts ? log2(way) * 0.8 : 0
    self.seconds = speed.map { max(log($0 / 8) / Self.drag, 0.1) } ?? min(0.35 + 0.12 * log2(1 + way) + 0.05 * abs(log2(start.scale / end.scale)), 1.6)
    super.init()
    let timer = Timer(fire: Date(timeIntervalSinceNow: 1 / 60), interval: 1 / 60, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.step() } }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer
  }
  /// How fast a coasting map slows down, for each second, as measured in Apple's simulator. It goes 1 / drag of its speed.
  nonisolated static let drag = 5.0
  func stop() { timer?.invalidate(); timer = nil }
  private func step() {
    let t = min((CACurrentMediaTime() - began) / seconds, 1)
    guard t < 1 else { stop(); return move(end, true) }
    let e = coasts ? (1 - exp(-t * seconds * Self.drag)) / (1 - exp(-seconds * Self.drag)) : t * t * (3 - 2 * t)
    var p = end
    // While the scale changes, the middle moves with it, so that it goes at an even speed over the screen.
    let k = start.scale / end.scale, share = rise > 0 || abs(log2(k)) < 0.01 ? e : (1 - pow(1 / k, e)) / (1 - 1 / k)
    p.center = .init(x: start.center.x + (end.center.x - start.center.x) * share, y: start.center.y + (end.center.y - start.center.y) * share)
    p.scale = min(start.scale * pow(1 / k, e) * pow(2, rise * sin(.pi * e)), max(start.scale, end.scale, MKMapSize.world.width / max(p.size.width, p.size.height)))
    p.set(heading: start.heading + remainder(end.heading - start.heading, 360) * e, pitch: start.pitch + (end.pitch - start.pitch) * e)
    move(p, false)
  }
}

/// The gestures of a map: dragging, pinching, turning, leaning back with two fingers, tapping, and moving annotations.
@MainActor final class Fingers: NSObject, UIGestureRecognizerDelegate {
  private unowned let map: MKMapView
  private let pan = UIPanGestureRecognizer(), pinch = UIPinchGestureRecognizer(), turn = UIRotationGestureRecognizer(), lean = UIPanGestureRecognizer()
  private let tap = UITapGestureRecognizer(), double = UITapGestureRecognizer(), hold = UILongPressGestureRecognizer()
  private var active = 0, last = CGPoint.zero, leaned = 0.0, dragged: MKAnnotationView?

  init(_ map: MKMapView) {
    self.map = map
    super.init()
    pan.maximumNumberOfTouches = 1
    lean.minimumNumberOfTouches = 2; lean.maximumNumberOfTouches = 2
    double.numberOfTapsRequired = 2
    hold.minimumPressDuration = 0.35
    pan.addTarget(self, action: #selector(panned)); pinch.addTarget(self, action: #selector(pinched)); turn.addTarget(self, action: #selector(turned)); lean.addTarget(self, action: #selector(leans))
    tap.addTarget(self, action: #selector(tapped)); double.addTarget(self, action: #selector(doubleTapped)); hold.addTarget(self, action: #selector(held))
    for gesture in [pan, pinch, turn, lean, tap, double, hold] as [UIGestureRecognizer] { gesture.delegate = self; map.addGestureRecognizer(gesture) }
  }
  func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
    switch g {
    case pan: return map.isScrollEnabled && dragged == nil
    case pinch: return map.isZoomEnabled
    case turn: return map.isRotateEnabled
    case lean:
      // Both fingers go up or down together.
      let v = lean.translation(in: map)
      return map.isPitchEnabled && abs(v.y) > 1.5 * abs(v.x) && pinch.state == .possible && turn.state == .possible
    case double: return map.isZoomEnabled
    case hold: return map.annotation(at: hold.location(in: map))?.isDraggable == true
    default: return true
    }
  }
  func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
    var view = touch.view
    while let v = view, v !== map { if v is UIControl || v is Callout { return false }; view = v.superview }
    return true
  }
  func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
    let moving = [pan, pinch, turn] as [UIGestureRecognizer]
    return moving.contains(g) && moving.contains(other) || [tap, double].contains(g) && [tap, double].contains(other)
  }

  private func follow(_ g: UIGestureRecognizer, _ change: () -> Void, ended: () -> Void = {}) {
    switch g.state {
    case .began: active += 1; if active == 1 { map.beginMoving() }; change()
    case .changed: change()
    case .ended, .cancelled, .failed:
      guard active > 0 else { return }
      active -= 1
      if active == 0 { ended() }
    default: break
    }
  }
  @objc private func panned() {
    if pan.state == .began { last = pan.location(in: map); let t = pan.translation(in: map); last.x -= t.x; last.y -= t.y }
    follow(pan) {
      let p = pan.location(in: map)
      map.keepMoving(to: map.projection.dragged(from: last, to: p)); last = p
    } ended: {
      let v = pan.velocity(in: map), speed = hypot(v.x, v.y)
      guard speed > 40, pan.state == .ended else { return map.endMoving() }
      let way = min(speed, 6000) / Flight.drag / speed, middle = CGPoint(x: map.bounds.midX, y: map.bounds.midY)
      map.glide(to: map.projection.dragged(from: middle, to: CGPoint(x: middle.x + v.x * way, y: middle.y + v.y * way)), coasting: min(speed, 6000))
    }
  }
  private var center = CGPoint.zero
  @objc private func pinched() {
    let p = pinch.numberOfTouches > 1 ? pinch.location(in: map) : center
    if pinch.state == .began { center = p }
    follow(pinch, {
      var new = map.projection.zoomed(by: pinch.scale, at: center)
      if map.isScrollEnabled { new = new.dragged(from: center, to: p); center = p }
      map.keepMoving(to: new); pinch.scale = 1
    }, ended: { map.endMoving() })
  }
  @objc private func turned() {
    let p = turn.numberOfTouches > 1 ? turn.location(in: map) : center
    follow(turn, { map.keepMoving(to: map.projection.zoomed(by: 1, turnedBy: -turn.rotation * 180 / .pi, at: p)); turn.rotation = 0 }, ended: {
      // A map that is almost straight snaps to north.
      let off = remainder(map.projection.heading, 360)
      if off != 0, abs(off) < 6 { map.turnNorth() } else { map.endMoving() }
    })
  }
  @objc private func leans() {
    if lean.state == .began { leaned = map.projection.pitch }
    follow(lean, {
      var new = map.projection
      new.set(heading: new.heading, pitch: min(max(leaned - lean.translation(in: map).y * 0.35, 0), 65))
      map.keepMoving(to: new)
    }, ended: { map.endMoving() })
  }
  @objc private func tapped() { if tap.state == .ended { map.tapped(at: tap.location(in: map)) } }
  @objc private func doubleTapped() {
    guard double.state == .ended else { return }
    map.beginMoving(); map.glide(to: map.projection.zoomed(by: 2, at: double.location(in: map)))
  }
  @objc private func held() {
    let p = hold.location(in: map)
    switch hold.state {
    case .began:
      guard let view = map.annotation(at: p) else { return }
      dragged = view; last = p
      map.change(view, to: .starting); map.change(view, to: .dragging)
    case .changed:
      guard let view = dragged else { return }
      view.center = CGPoint(x: view.center.x + p.x - last.x, y: view.center.y + p.y - last.y); last = p
    case .ended, .cancelled:
      guard let view = dragged else { return }
      dragged = nil
      if hold.state == .ended {
        let place = map.projection.coordinate(CGPoint(x: view.center.x - view.centerOffset.x, y: view.center.y - view.centerOffset.y))
        (view.annotation as? any _MKMovable)?.move(to: place)
        map.change(view, to: .ending)
      } else { map.change(view, to: .canceling) }
      map.change(view, to: .none); map.setNeedsLayout()
    default: break
    }
  }
}
/// Annotations whose place can be set. An app's own class joins by having a settable `coordinate` and declaring this protocol; Apple finds
/// the setter by its Objective-C name, which Linux has not.
public protocol _MKMovable: MKAnnotation { func move(to place: CLLocationCoordinate2D) }
extension MKPointAnnotation: _MKMovable { public func move(to place: CLLocationCoordinate2D) { coordinate = place } }
