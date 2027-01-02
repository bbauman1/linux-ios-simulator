import SwiftUI

/// A counter of its own, which tells when its state is new.
private struct Counter: View {
    let name: String
    @State private var id = Int.random(in: 1...1_000_000)
    @State private var count = 0
    var body: some View {
        Button("\(name) \(count)") { count += 1 }
            .font(.system(size: 14))
            .onAppear { Notes.shared.add("\(name) appears with \(count)") }
            .onDisappear { Notes.shared.add("\(name) goes with \(count)") }
            .onChange(of: id) { Notes.shared.add("\(name) is new") }
    }
}

/// Which views keep their state when the page around them changes.
struct IdentityPage: View {
    @State private var isOther = false
    @State private var items = ["one", "two", "three"]
    @State private var path: [Int] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Both branches are other places.
            if isOther { Counter(name: "branch") } else { Counter(name: "branch") }
            // One place with another value.
            Counter(name: "inline").padding(isOther ? 10 : 0)
            // AnyLayout keeps the views, two kinds of stack don't.
            (isOther ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout())) { Counter(name: "layout") }
            if isOther { HStack { Counter(name: "stack") } } else { VStack { Counter(name: "stack") } }
            Counter(name: "id").id(isOther)
            AnyView(isOther ? AnyView(Counter(name: "any")) : AnyView(Counter(name: "any")))
            AnyView(isOther ? AnyView(Counter(name: "any-other").bold()) : AnyView(Counter(name: "any-other")))
            HStack { ForEach(items, id: \.self) { Counter(name: $0) } }
            HStack { ForEach(items.indices, id: \.self) { Counter(name: "at \($0)") } }
            Counter(name: "hidden").opacity(isOther ? 0 : 1)
            HStack(spacing: 20) {
                Button("Other") { Notes.shared.add("-- other"); isOther.toggle() }
                Button("Shuffle") { Notes.shared.add("-- shuffle"); items = ["three", "one", "four"] }
            }
            NotesView()
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
