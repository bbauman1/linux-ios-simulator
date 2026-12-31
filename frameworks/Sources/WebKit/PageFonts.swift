import Foundation

/// Tells the browser which open fonts stand in for the ones that iOS has, the same as for native text (rendering/src/font.cpp).
enum PageFonts {
  private static let inter = ["Inter", "Noto Sans", "DejaVu Sans"], serif = ["Noto Serif", "Liberation Serif", "DejaVu Serif"], book = ["Gelasio", "Liberation Serif", "Noto Serif", "DejaVu Serif"]
  private static let code = ["JetBrains Mono", "DejaVu Sans Mono", "Liberation Mono"], round = ["Tapsim Rounded", "Inter", "DejaVu Sans"], plain = ["Liberation Sans", "Inter"]
  static let standIns: [(fonts: [String], names: [String])] = [
    (inter, ["system-ui", "-apple-system", "BlinkMacSystemFont", "ui-sans-serif", "SF Pro", "SF Pro Text", "SF Pro Display", "Avenir", "Avenir Next", "Futura", "Gill Sans", "Trebuchet MS", "Optima", "Galvji", "DIN Alternate"]),
    (serif, ["ui-serif", "New York"]),
    (book, ["Georgia", "Palatino", "Baskerville", "Didot", "Cochin", "Charter", "Hoefler Text", "Iowan Old Style", "Bodoni 72", "Rockwell", "Superclarendon", "American Typewriter"]),
    (code, ["ui-monospace", "SF Mono"]),
    (["DejaVu Sans Mono", "Liberation Mono"], ["Menlo", "Monaco"]),
    (["Liberation Mono", "DejaVu Sans Mono"], ["Courier", "Courier New"]),
    (round, ["ui-rounded", "SF Pro Rounded", "Arial Rounded MT Bold", "Chalkboard SE", "Marker Felt", "Noteworthy", "Snell Roundhand"]),
    (plain, ["Helvetica", "Helvetica Neue", "Arial"]),
    (["Liberation Serif"], ["Times New Roman", "Times"]),
  ]
  /// Writes the settings into `folder` and gives their path. The computer's own settings stay in force for everything else.
  static func write(in folder: URL) -> String? {
    func text(_ s: String) -> String { s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;") }
    let folders = (ProcessInfo.processInfo.environment["SIMRENDER_FONT_PATH"] ?? "/usr/share/fonts").split(separator: ":").map { "<dir>\(text(String($0)))</dir>" }.joined()
    var all = "<?xml version=\"1.0\"?><!DOCTYPE fontconfig SYSTEM \"fonts.dtd\">\n<fontconfig><include ignore_missing=\"yes\">/etc/fonts/fonts.conf</include>\(folders)\n"
    for (fonts, names) in standIns {
      let list = fonts.map { "<string>\($0)</string>" }.joined()
      for name in names {
        // Some computers put another font before this one, which then would win by halves.
        let mode = name == "Helvetica Neue" ? "assign_replace" : "assign"
        all += "<match target=\"pattern\"><test name=\"family\"><string>\(name)</string></test><edit name=\"family\" mode=\"\(mode)\" binding=\"same\">\(list)</edit></match>\n"
      }
    }
    let file = folder.appendingPathComponent("fonts.conf")
    return (try? Data((all + "</fontconfig>\n").utf8).write(to: file)) == nil ? nil : file.path
  }
}
