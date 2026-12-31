import Foundation
import Glibc
import UIKit

/// Asks UIKit for a last word before the tree of elements is read.
private let willRead = Notification.Name("UISimWillReadAccessibilityTree")

/// Stands for something in a page in UIKit's accessibility tree, so that it can be read and tapped by name. It draws nothing and takes no touches.
final class PagePart: UIView, _SIMAccessibilityRole {
  private(set) var _role = "staticText", _testDetails: String?
  let _activation: CGPoint? = nil
  override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false; isOpaque = false; isAccessibilityElement = true }
  required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
  func show(_ e: [String: Any]) {
    _role = e["role"] as? String ?? "staticText"
    accessibilityLabel = e["label"] as? String; accessibilityValue = e["value"] as? String; accessibilityIdentifier = e["id"] as? String
    let off = e["off"] as? Bool == true
    accessibilityTraits = off ? .notEnabled : []
    _testDetails = off ? #"{"enabled":false}"# : nil
    let f = (e["frame"] as? [NSNumber] ?? []).map { CGFloat($0.doubleValue) }
    if f.count == 4 { frame = CGRect(x: f[0], y: f[1], width: f[2], height: f[3]) }
  }
}

/// Keeps the elements of one page. They are looked up when somebody reads the tree, and cost nothing otherwise.
@MainActor final class PageElements {
  private var parts: [PagePart] = [], watching: (any NSObjectProtocol)?
  private weak var holder: UIView?
  private let ask: () -> [[String: Any]]?

  /// `ask` gives what the page has now, or nil if it doesn't answer.
  init(in holder: UIView, ask: @escaping () -> [[String: Any]]?) {
    self.holder = holder; self.ask = ask
    watching = NotificationCenter.default.addObserver(forName: willRead, object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.update() } }
  }
  isolated deinit { if let watching { NotificationCenter.default.removeObserver(watching) } }

  private func update() {
    guard let holder, holder.window != nil, let found = ask() else { return }
    while parts.count > found.count { parts.removeLast().removeFromSuperview() }
    while parts.count < found.count { let p = PagePart(frame: .zero); _simUseRole(p); parts.append(p); holder.addSubview(p) }
    for (part, e) in zip(parts, found) { part.show(e) }
  }

  /// Links, buttons, fields, headings, pictures with a name, and texts, in the order of the page, with their places in the view.
  /// What can't be seen, or is hidden from screen readers, is left out, and so are buttons that lie under something else.
  static let script = #"""
  (() => {
    const out = [], view = window.visualViewport, most = 400;
    const clean = t => (t || '').replace(/\s+/g, ' ').trim().slice(0, 500);
    const place = r => [(r.left - view.offsetLeft) * view.scale, (r.top - view.offsetTop) * view.scale, r.width * view.scale, r.height * view.scale];
    const add = (role, label, r, more) => { if (out.length < most && r.width >= 1 && r.height >= 1) out.push({ role, label, frame: place(r), ...more }); };
    const roles = { button: 'button', link: 'link', tab: 'button', menuitem: 'button', option: 'button', checkbox: 'switch', switch: 'switch', radio: 'radioButton', textbox: 'textField',
                    searchbox: 'searchField', combobox: 'button', slider: 'slider', heading: 'heading', img: 'image' };
    const roleOf = (e, style, above) => {
      const said = roles[(e.getAttribute('role') || '').split(' ')[0]];
      if (said) return said;
      switch (e.localName) {
        case 'a': return e.hasAttribute('href') ? 'link' : null;
        case 'button': case 'summary': case 'select': return 'button';
        case 'textarea': return 'textView';
        case 'h1': case 'h2': case 'h3': case 'h4': case 'h5': case 'h6': return 'heading';
        case 'img': case 'svg': return named(e) ? 'image' : null;
        case 'input': return { hidden: null, button: 'button', submit: 'button', reset: 'button', image: 'button', file: 'button', color: 'button', checkbox: 'switch', radio: 'radioButton', range: 'slider',
                               password: 'secureTextField', search: 'searchField' }[e.type] ?? (e.type === 'hidden' ? null : 'textField');
      }
      if (e.isContentEditable && !(e.parentElement && e.parentElement.isContentEditable)) return 'textView';
      // A page's own buttons are often plain boxes. The pointer that they ask for gives them away.
      if (e.hasAttribute('onclick') || (style.cursor === 'pointer' && above !== 'pointer' && e.localName !== 'label')) return 'button';
      return null;
    };
    const named = e => {
      const by = (e.getAttribute('aria-labelledby') || '').split(/\s+/).map(i => i && e.getRootNode().getElementById?.(i)).filter(Boolean).map(x => x.textContent).join(' ');
      return clean(by) || clean(e.getAttribute('aria-label')) || clean(e.getAttribute('alt')) || (e.localName === 'svg' ? clean(e.querySelector('title')?.textContent) : '');
    };
    const textOf = e => clean(e.innerText ?? e.textContent) || clean([...e.querySelectorAll('img,svg,[aria-label]')].map(named).join(' '));
    const actable = 'a[href],button,input,select,textarea,summary,[role=button],[role=link],[role=tab],[role=checkbox],[role=switch],[role=radio],[onclick]';
    const kids = e => e.shadowRoot ? e.shadowRoot.childNodes : e.localName === 'slot' && e.assignedNodes().length ? e.assignedNodes() : e.childNodes;
    const covered = (e, r) => {
      const x = r.left + r.width / 2, y = r.top + r.height / 2;
      if (x < 0 || y < 0 || x >= innerWidth || y >= innerHeight) return false;
      let hit = document.elementFromPoint(x, y);
      while (hit?.shadowRoot) { const in_ = hit.shadowRoot.elementFromPoint(x, y); if (!in_ || in_ === hit) break; hit = in_; }
      if (!hit || hit.contains(e) || e.contains(hit) || e.getRootNode() !== hit.getRootNode()) return false;
      return !(hit.closest('label')?.control === e);
    };
    const walk = (e, above) => {
      if (out.length >= most || e.getAttribute('aria-hidden') === 'true' || ['script', 'style', 'noscript', 'template', 'head'].includes(e.localName)) return;
      const style = getComputedStyle(e);
      if (style.display === 'none' || +style.opacity < 0.01) return;
      const seen = style.visibility === 'visible', r = e.getBoundingClientRect(), role = seen ? roleOf(e, style, above) : null;
      const more = { id: e.id || undefined, off: e.disabled || e.getAttribute('aria-disabled') === 'true' || undefined };
      if (role === 'heading' || (role === 'button' && !e.matches(actable))) {
        const text = named(e) || textOf(e);
        // A box around other buttons isn't one itself.
        if (text && !e.querySelector(actable)) { if (role === 'heading' || !covered(e, r)) add(role, text, r, more); return; }
      } else if (role === 'image') { add(role, named(e), r, more); return; }
      else if (role) {
        const field = ['textField', 'secureTextField', 'searchField', 'textView'].includes(role), label = clean([...(e.labels || [])].map(l => l.innerText).join(' '));
        let value;
        if (field) value = role === 'secureTextField' ? '•'.repeat((e.value || '').length) || e.placeholder : clean(e.value ?? e.innerText) || e.placeholder;
        else if (role === 'switch' || role === 'radioButton') value = (e.checked ?? e.getAttribute('aria-checked') === 'true') ? '1' : '0';
        else if (role === 'slider') value = e.value ?? e.getAttribute('aria-valuenow') ?? undefined;
        else if (e.localName === 'select') value = clean(e.selectedOptions[0]?.text);
        const text = named(e) || label || (field ? clean(e.placeholder) : e.localName === 'input' ? clean(e.value) || { submit: 'Submit', reset: 'Reset', file: 'Choose File' }[e.type] || '' : e.localName === 'select' ? '' : textOf(e)) || clean(e.title);
        if (!covered(e, r)) add(role, text, r, { ...more, value: value || undefined });
        return;
      }
      const inside = [...kids(e)], own = inside.some(n => n.nodeType === 3 && n.data.trim());
      if (own && seen && !e.querySelector(actable + ',img,svg') && !e.shadowRoot) {
        // The text's own place, not that of the box, which is often as wide as the page
        const range = document.createRange(); range.selectNodeContents(e);
        const text = named(e) || clean(e.innerText ?? e.textContent);
        if (text) add('staticText', text, range.getBoundingClientRect(), more);
        return;
      }
      for (const n of inside) {
        if (n.nodeType === 1) walk(n, style.cursor);
        else if (n.nodeType === 3 && seen && n.data.trim()) { const range = document.createRange(); range.selectNodeContents(n); add('staticText', clean(n.data), range.getBoundingClientRect()); }
      }
      if (e.localName === 'iframe') { try { const inner = e.contentDocument?.body, n = out.length; if (inner) { walk(inner, ''); for (const o of out.slice(n)) { o.frame[0] += r.left * view.scale; o.frame[1] += r.top * view.scale; } } } catch {} }
    };
    if (document.body) walk(document.body, '');
    return out;
  })()
  """#
}
