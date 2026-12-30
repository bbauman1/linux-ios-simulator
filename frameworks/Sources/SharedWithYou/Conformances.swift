// Which protocols its types follow: the list of names does not say it.
import Foundation
extension SWHighlightChangeEvent: SWHighlightEvent { public func copy(with zone: NSZone? = nil) -> Any { self } }
extension SWHighlightMembershipEvent: SWHighlightEvent { public func copy(with zone: NSZone? = nil) -> Any { self } }
extension SWHighlightMentionEvent: SWHighlightEvent { public func copy(with zone: NSZone? = nil) -> Any { self } }
extension SWHighlightPersistenceEvent: SWHighlightEvent { public func copy(with zone: NSZone? = nil) -> Any { self } }
