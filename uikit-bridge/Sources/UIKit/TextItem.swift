// What Swift adds to text items.

extension UITextItem {
    public enum Content { case link(URL), textAttachment(NSTextAttachment), tag(String) }
    public var content: Content {
        if let link { return .link(link) }
        if let textAttachment { return .textAttachment(textAttachment) }
        return .tag(tagIdentifier ?? "")
    }
}
