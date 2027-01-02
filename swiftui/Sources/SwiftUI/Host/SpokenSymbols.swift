/// What Apple's simulator calls symbols without a label of their own. Read from its accessibility trees or, for the second list, from those of UIKit, which has the same names without capitals.
enum SpokenSymbols {
    private static let names: [String: String] = [
        "arrow.up": "Up", "chevron.right": "Forward", "chevron.forward": "Forward", "chevron.left": "Back", "chevron.backward": "Back",
        "checkmark": "Selected", "ellipsis": "More", "magnifyingglass": "Search", "plus": "Add", "minus": "Remove", "xmark": "Close",
        "heart": "Love", "star": "Favorite", "square": "Square", "circle": "Circle", "trash": "Trash", "pencil": "Edit", "photo": "Photo",
        "gear": "Settings", "bell": "Notifications", "person.crop.circle": "Account", "folder": "Move", "tray": "Inbox", "doc": "Document", "book": "Bookmark", "tag": "Tag", "flag": "Flag",
        "folder.badge.plus": "New Folder", "square.and.arrow.up": "Share", "wifi.exclamationmark": "Wi-Fi Error",
        "person.crop.circle.badge.plus": "Add People/Follow", "doc.on.doc": "Document overlapping another document",
        "doc.on.clipboard": "Document on a clipboard", "doc.viewfinder": "Document in a viewfinder frame", "flame": "Flame", "figure.walk": "Walk",
        "square.and.pencil": "Compose", "square.and.arrow.down": "Download", "arrow.down": "Down", "arrow.left": "Left", "arrow.right": "Right", "arrow.clockwise": "Refresh", "chevron.up": "Go Up", "chevron.down": "Go Down",
        "house": "Home", "envelope": "Get Mail", "phone": "Call", "message": "Message", "bubble.left": "Comment Left", "paperplane": "Send", "camera": "Camera", "video": "Video",
        "mic": "Microphone", "play": "Play", "pause": "Pause", "stop": "Stop", "backward": "Go Backward", "forward": "Go Forward", "speaker.wave.2": "Volume High", "music.note": "Song",
        "bookmark": "Bookmark", "doc.text": "Plain Text Document", "calendar": "Calendar", "clock": "Clock", "timer": "Timer", "map": "Show Map", "location": "Location Services", "globe": "Globe",
        "lock": "Lock", "lock.open": "Unlock", "key": "Passwords", "eye": "Show", "eye.slash": "Hide", "hand.thumbsup": "Like", "info.circle": "Info", "exclamationmark.triangle": "Warning",
        "line.3.horizontal": "Drag", "line.3.horizontal.decrease.circle": "Filter", "list.bullet": "List", "square.grid.2x2": "Grid View", "slider.horizontal.3": "Edit", "cart": "Shopping Cart", "creditcard": "Card", "gift": "Gift",
        "wifi": "Wi-Fi", "paperclip": "Attachements",
    ]
    /// Only since iOS 27, before that these have only their name.
    private static let newer = [
        "bell.badge.fill": "Bell With A Notification Badge, Filled", "person.badge.plus": "Person With A Plus Badge", "person.badge.minus": "Person With A Minus Badge", "wand.and.stars": "Magic Wand With Stars",
        "gearshape": "Gear Shape", "person": "Person Silhouette", "paperclip": "Attachments", "stop": "Stop Button Square", "arrow.counterclockwise": "Counterclockwise Curved Arrow", "person.2": "Two People", "questionmark.circle": "Question Mark In A Circle",
    ]
    static func label(_ name: String, ios: Int) -> String? {
        if ios >= 26, let new = newer[name] { return new }
        if let label = names[name] { return label }
        // "star.circle.fill" is still a favorite.
        for shape in [".fill", ".circle", ".square"] where name.hasSuffix(shape) { return label(String(name.dropLast(shape.count)), ios: ios) }
        return nil
    }
}
