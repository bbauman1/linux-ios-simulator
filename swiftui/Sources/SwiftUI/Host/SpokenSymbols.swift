/// What Apple's simulator calls symbols without a label of their own. Read from its accessibility trees, except "Back" and "Remove", which are guesses.
enum SpokenSymbols {
    private static let names: [String: String] = [
        "arrow.up": "Up", "chevron.right": "Forward", "chevron.forward": "Forward", "chevron.left": "Back", "chevron.backward": "Back",
        "checkmark": "Selected", "ellipsis": "More", "magnifyingglass": "Search", "plus": "Add", "minus": "Remove", "xmark": "Close",
        "heart": "Love", "star": "Favorite", "square": "Square", "circle": "Circle", "trash": "Trash", "pencil": "Edit", "photo": "Photo",
        "gear": "Settings", "gearshape": "Settings", "bell": "Notifications", "person.crop.circle": "Account", "folder": "Move", "tray": "Inbox", "doc": "Document", "book": "Bookmark", "tag": "Tag", "flag": "Flag",
        "folder.badge.plus": "New Folder", "square.and.arrow.up": "Share", "wifi.exclamationmark": "Wi-Fi Error",
        "person.crop.circle.badge.plus": "Add People/Follow", "doc.on.doc": "Document overlapping another document",
        "doc.on.clipboard": "Document on a clipboard", "doc.viewfinder": "Document in a viewfinder frame", "flame": "Flame", "figure.walk": "Walk",
    ]
    /// Only since iOS 27, before that these have only their name.
    private static let newer = [
        "bell.badge.fill": "Bell With A Notification Badge, Filled", "person.badge.plus": "Person With A Plus Badge", "person.badge.minus": "Person With A Minus Badge", "wand.and.stars": "Magic Wand With Stars",
    ]
    static func label(_ name: String, ios: Int) -> String? {
        if ios >= 26, let new = newer[name] { return new }
        if let label = names[name] { return label }
        // "star.circle.fill" is still a favorite.
        for shape in [".fill", ".circle", ".square"] where name.hasSuffix(shape) { return label(String(name.dropLast(shape.count)), ios: ios) }
        return nil
    }
}
