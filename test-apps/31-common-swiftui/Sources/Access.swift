import SwiftUI

/// What accessibility calls do to the tree. The trees hold the answers.
struct AccessPage: View {
    @State private var rating = 3
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Shown").accessibilityLabel("Said")
            Text("Hidden").accessibilityHidden(true)
            Text("Hint").accessibilityHint("Does something")
            Text("Speed").accessibilityValue("40 percent")
            Text("Heading").accessibilityAddTraits(.isHeader)
            Text("Acts").accessibilityAddTraits(.isButton)
            Text("Chosen").accessibilityAddTraits([.isButton, .isSelected])
            Button("Not a button") {}.accessibilityRemoveTraits(.isButton)
            HStack { Text("One"); Text("Two"); Button("Three") {} }.accessibilityElement(children: .combine)
            HStack { Text("Four"); Text("Five") }.accessibilityElement(children: .ignore).accessibilityLabel("Both")
            HStack { Text("Six"); Text("Seven") }.accessibilityElement(children: .contain).accessibilityLabel("Box").accessibilityIdentifier("box")
            HStack { Text("Eight"); Text("Nine") }.accessibilityLabel("Everyone")
            HStack { Text("Ten"); Text("Eleven") }.accessibilityIdentifier("pair")
            HStack { ForEach(1..<6) { Image(systemName: $0 <= rating ? "star.fill" : "star") } }
                .accessibilityElement().accessibilityLabel("Rating").accessibilityValue("\(rating)")
                .accessibilityAdjustableAction { rating += $0 == .increment ? 1 : -1 }
            Circle().fill(.red).frame(width: 20, height: 20).accessibilityLabel("Dot")
            Circle().fill(.blue).frame(width: 20, height: 20).onTapGesture {}
            Text("Tapped").onTapGesture {}
            Rectangle().fill(.green).frame(width: 60, height: 12).accessibilityRepresentation { Toggle("Stands for", isOn: .constant(true)) }
            Text("12").accessibility(label: Text("Twelve")).accessibility(identifier: "old")
            Text("Faded").opacity(0)
            Image(systemName: "trash").accessibilityLabel("Bin")
            Image(systemName: "gearshape.fill")
        }
        .padding()
    }
}
