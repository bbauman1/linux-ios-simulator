// Previews only have to compile, also in files with both UIKit and SwiftUI. Run with scripts/test.sh.
import SwiftUI
import UIKit

struct Field: View {
    @FocusState.Binding var isFocused: Bool
    var body: some View { TextField("Name", text: .constant("")).focused($isFocused) }
}
#Preview {
    @FocusState var isFocused: Bool
    Field(isFocused: $isFocused)
}
#Preview {
    @Previewable @State var path: [Int] = []
    let count = path.count
    Text("\(count)")
}
#Preview("Label") { UILabel() }
#Preview("One trait", traits: .fixedLayout(width: 100, height: 50)) {
    let word = "A"
    Text(word)
}
#Preview("One trait, UIKit", traits: .sizeThatFitsLayout) { UILabel() }
#Preview("With a return") {
    let label = UILabel()
    label.text = "A"
    return label
}
#Preview("Controller") { UINavigationController(rootViewController: UIViewController()) }

@main struct Main { static func main() { print("previews compile") } }
