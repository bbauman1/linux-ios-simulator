// Tab groups, finding in text, the paste button and the font list, with Apple's Swift names.
import UIKit
nonisolated(unsafe) var bad = 0
func check(_ ok: Bool, _ line: Int = #line) { if !ok { bad += 1; print("tabsfind: line \(line) failed") } }

final class Grid: NSObject, UICollectionViewDataSource {
  func collectionView(_ c: UICollectionView, numberOfItemsInSection s: Int) -> Int { 3 }
  func collectionView(_ c: UICollectionView, cellForItemAt p: IndexPath) -> UICollectionViewCell { c.dequeueReusableCell(withReuseIdentifier: "c", for: p) }
  func indexTitles(for c: UICollectionView) -> [String]? { ["A", "B"] }
  func collectionView(_ c: UICollectionView, indexPathForIndexTitle t: String, at i: Int) -> IndexPath { IndexPath(item: i, section: 0) }
}
final class Finder: NSObject, UIFindInteractionDelegate {
  let session = UIFindSession()
  func findInteraction(_ i: UIFindInteraction, sessionFor v: UIView) -> UIFindSession? { session }
}
@main struct Main { @MainActor static func main() {
  let page: (UITab) -> UIViewController = { t in let c = UIViewController(); c.title = t.title; return c }
  let a = UITab(title: "A", image: nil, identifier: "a", viewControllerProvider: page)
  let b = UITab(title: "B", image: nil, identifier: "b", viewControllerProvider: page)
  let group = UITabGroup(title: "Both", image: nil, identifier: "both", children: [a, b], viewControllerProvider: nil)
  group.preferredPlacement = .sidebarOnly
  let t = UITabBarController()
  t.mode = .tabSidebar
  t.sidebar.isHidden = true
  t.tabs = [group]
  t.selectedTab = b
  check(group.selectedChild === b && b.parent === group && t.tab(forIdentifier: "a") === a)
  check(t.moreNavigationController.viewControllers.count == 1)

  let two = UITabBarController(), first = UITab(title: "First", image: nil, identifier: "1", viewControllerProvider: page), second = UITab(title: "Second", image: nil, identifier: "2", viewControllerProvider: page)
  two.tabs = [first, second]
  check(first.frame(in: two.view) == nil)  // not on the screen
  let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
  window.rootViewController = two; window.isHidden = false; window.layoutIfNeeded()
  if let l = first.frame(in: two.view), let r = second.frame(in: two.view) { check(l.minY > 700 && l.midX < r.midX && !l.isEmpty) } else { check(false) }
  check(two.view.frame(in: window)?.width == 393)
  window.isHidden = true
  let round = UIView(); round.cornerConfiguration = .uniformCorners(radius: .fixed(9)); round.cornerConfiguration = .uniformEdges(topRadius: .fixed(4), bottomRadius: nil)

  let text = UITextView()
  text.isFindInteractionEnabled = true
  text.text = "one two one"
  let session = UITextSearchingFindSession(searchableObject: text)
  session.searchResultDisplayStyle = .total
  session.performSearch(query: "one", options: nil)
  check(session.resultCount == 2)
  session.highlightNextResult(in: .forward)
  check(session.highlightedResultIndex == 1)
  text.findInteraction?.presentFindNavigator(showingReplace: true)
  check(text.findInteraction?.isFindNavigatorVisible == false)  // it isn't in a window
  let finder = UIFindInteraction(sessionDelegate: Finder())
  finder.searchText = "x"
  finder.optionsMenuProvider = { UIMenu(children: $0) }

  let paste = UIPasteControl.Configuration()
  paste.displayMode = .iconOnly
  paste.cornerStyle = .capsule
  check(UIPasteControl(configuration: paste).intrinsicContentSize.width > 10)
  let fonts = UIFontPickerViewController.Configuration()
  fonts.includeFaces = true
  fonts.filteredTraits = [.traitBold]
  check(UIFontPickerViewController(configuration: fonts).configuration.includeFaces)
  let own = UITextInteraction(for: .editable)
  own.textInput = text
  check(own.textInteractionMode == .editable)
  let shown = UITextSelectionDisplayInteraction(textInput: text, delegate: nil)
  shown.isActivated = true
  shown.setNeedsSelectionUpdate()
  let hovered = UIView()
  hovered.hoverStyle = .init(effect: UIHoverHighlightEffect(), shape: .rect(cornerRadius: 8))
  hovered.hoverStyle = .init(shape: .capsule)
  check(hovered.hoverStyle?.isEnabled == true)
  check(UIDocumentBrowserViewController(forOpening: nil).allowsDocumentCreation)
  check(!UIScribbleInteraction.isPencilInputExpected)
  let grid = Grid()
  check((grid as UICollectionViewDataSource).indexTitles(for: UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())) == ["A", "B"])
  print(bad == 0 ? "tabsfind: all passed" : "tabsfind: \(bad) failed")
  exit(bad == 0 ? 0 : 1)
} }
