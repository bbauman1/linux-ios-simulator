import SwiftUI

struct FiltersPage: View {
    private var sample: some View {
        HStack(spacing: 0) { Color(red: 0.9, green: 0.3, blue: 0.2); Color(red: 0.2, green: 0.6, blue: 0.3); Color(red: 0.2, green: 0.3, blue: 0.9); Color(white: 0.5); Color(red: 1, green: 0.85, blue: 0.4) }.frame(width: 150, height: 40)
    }
    private func tile<V: View>(_ name: String, _ change: (AnyView) -> V) -> some View { VStack(spacing: 3) { change(AnyView(sample)); Text(name).font(.system(size: 10)) } }
    var body: some View {
        LazyVGrid(columns: [GridItem(.fixed(160)), GridItem(.fixed(160))], spacing: 8) {
            tile("none") { $0 }
            tile("brightness 0.2") { $0.brightness(0.2) }
            tile("brightness -0.3") { $0.brightness(-0.3) }
            tile("contrast 0.5") { $0.contrast(0.5) }
            tile("contrast 1.6") { $0.contrast(1.6) }
            tile("contrast -1") { $0.contrast(-1) }
            tile("saturation 0.4") { $0.saturation(0.4) }
            tile("saturation 2") { $0.saturation(2) }
            tile("saturation 0") { $0.saturation(0) }
            tile("grayscale 0.6") { $0.grayscale(0.6) }
            tile("grayscale 1") { $0.grayscale(1) }
            tile("hue 90") { $0.hueRotation(.degrees(90)) }
            tile("hue 200") { $0.hueRotation(.degrees(200)) }
            tile("invert") { $0.colorInvert() }
            tile("multiply") { $0.colorMultiply(.orange) }
            tile("multiply clear") { $0.colorMultiply(Color.orange.opacity(0.5)) }
            tile("luminance") { $0.luminanceToAlpha() }
            tile("two") { $0.saturation(0.5).brightness(0.1).contrast(1.2) }
            tile("blur") { $0.blur(radius: 4) }
            tile("blur opaque") { $0.blur(radius: 4, opaque: true) }
        }
    }
}

struct UnavailablePage: View {
    let kind: Int
    @State private var text = "zebra"
    var body: some View {
        if kind == 0 {
            VStack(spacing: 0) {
                ContentUnavailableView("No Mail", systemImage: "tray.fill")
                Divider()
                ContentUnavailableView("No Favorites", systemImage: "star", description: Text("Songs that you like will appear here, sorted by the day you added them."))
                Divider()
                ContentUnavailableView { Label("No Connection", systemImage: "wifi.slash") } description: { Text("Check your network.") } actions: { Button("Try Again") {}.buttonStyle(.borderedProminent); Button("Work Offline") {} }
            }
        } else {
            NavigationStack {
                List {}.overlay { VStack(spacing: 0) { ContentUnavailableView.search; ContentUnavailableView.search(text: text) } }.searchable(text: $text).navigationTitle("Animals")
            }
        }
    }
}

struct RedactedPage: View {
    @State private var isOn = true
    private var card: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Image(systemName: "person.circle.fill").font(.largeTitle); VStack(alignment: .leading) { Text("Anna Berg").font(.headline); Text("Two lines of a smaller text that goes on for a while").font(.subheadline).foregroundStyle(.secondary) } }
            HStack { Button("Follow") {}.buttonStyle(.borderedProminent); Button("Message") {}.buttonStyle(.bordered); Text("kept").unredacted() }
            Toggle("Notify me", isOn: $isOn)
            ProgressView(value: 0.4)
            Color.orange.frame(height: 12)
        }
        .padding().background(Color.gray.opacity(0.1))
    }
    var body: some View { VStack(spacing: 20) { card; card.redacted(reason: .placeholder); card.redacted(reason: .privacy); Text("Secret 1234").privacySensitive().redacted(reason: .privacy) }.padding() }
}

struct EditorsPage: View {
    @State private var long = "A text editor with enough words to fill more than one line of the phone.\n\nAnd a second paragraph."
    @State private var empty = ""
    @State private var field = "One\nTwo\nThree\nFour"
    var body: some View {
        VStack(spacing: 14) {
            TextEditor(text: $long).frame(height: 110).border(.blue)
            TextEditor(text: $long).scrollContentBackground(.hidden).padding(8).background(Color.yellow.opacity(0.3), in: RoundedRectangle(cornerRadius: 12)).frame(height: 110)
            TextEditor(text: $long).font(.title3).foregroundStyle(.red).lineSpacing(6).multilineTextAlignment(.center).frame(height: 130).border(.blue)
            ZStack(alignment: .topLeading) { TextEditor(text: $empty); Text("Placeholder").foregroundStyle(.secondary).padding(.top, 8).padding(.leading, 5) }.frame(height: 50).border(.blue)
            TextField("Grows", text: $field, axis: .vertical).lineLimit(3).textFieldStyle(.roundedBorder)
            TextField("Reserves", text: $empty, axis: .vertical).lineLimit(2...4).textFieldStyle(.roundedBorder)
            TextField("Reserves", text: $empty, axis: .vertical).lineLimit(3, reservesSpace: true).textFieldStyle(.roundedBorder)
            Text("Text that can be selected").textSelection(.enabled).border(.blue)
        }
        .padding()
    }
}

struct LinksPage: View {
    private let address = URL(string: "https://example.com")!
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Link("Plain link", destination: address)
                Link(destination: address) { Label("With a symbol", systemImage: "safari") }
                Link("Bordered", destination: address).buttonStyle(.bordered)
                Link("Colored", destination: address).foregroundStyle(.green).font(.headline)
                Text("Inside a [text](https://example.com) with *emphasis*, **strong** and `code`")
                Text("Tinted [text](https://example.com)").tint(.orange)
                ShareLink(item: address)
                ShareLink("Send", item: address).buttonStyle(.borderedProminent)
                NavigationLink("To a page") { Text("Page") }
                NavigationLink { Text("Page") } label: { HStack { Image(systemName: "star"); Text("Own label"); Spacer(); Text("3") }.padding().background(Color.gray.opacity(0.2)) }
                NavigationLink("Plain style") { Text("Page") }.buttonStyle(.plain)
                List { Link("In a list", destination: address); Link(destination: address) { Label("With a symbol", systemImage: "safari") }; NavigationLink("To a page") { Text("Page") }; ShareLink(item: address) }
            }
        }
    }
}

struct VariantsPage: View {
    private let names = ["heart", "bell", "person", "trash", "folder"]
    private func row(_ title: String, _ change: @escaping (Image) -> some View) -> some View {
        GridRow { Text(title).font(.caption).gridColumnAlignment(.leading); ForEach(names, id: \.self) { change(Image(systemName: $0)) } }
    }
    var body: some View {
        Grid(horizontalSpacing: 16, verticalSpacing: 12) {
            row("none") { $0 }
            row("fill") { $0.symbolVariant(.fill) }
            row("circle") { $0.symbolVariant(.circle) }
            row("circle.fill") { $0.symbolVariant(.circle.fill) }
            row("slash") { $0.symbolVariant(.slash) }
            row("square") { $0.symbolVariant(.square) }
            row("small") { $0.imageScale(.small) }
            row("medium") { $0.imageScale(.medium) }
            row("large") { $0.imageScale(.large) }
            row("bold") { $0.fontWeight(.bold) }
            row("title") { $0.font(.title) }
            row("resized") { $0.resizable().scaledToFit().frame(width: 26, height: 26) }
            row("resized only") { $0.resizable().frame(width: 30, height: 18) }
            row("hierarchical") { $0.symbolVariant(.circle.fill).symbolRenderingMode(.hierarchical).foregroundStyle(.blue) }
            row("palette") { $0.symbolVariant(.circle.fill).foregroundStyle(.white, .red) }
            row("multicolor") { $0.symbolVariant(.fill).symbolRenderingMode(.multicolor) }
        }
    }
}

struct TypeSizesPage: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach([DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility1, .accessibility3], id: \.self) { size in
                HStack { Text("Body").font(.body); Text("Title").font(.title2); Text("Fixed").font(.system(size: 17)); Text("Own").font(.custom("Helvetica", size: 17)); Image(systemName: "star") }.dynamicTypeSize(size).border(.blue)
            }
            Text("Limited to large").dynamicTypeSize(...DynamicTypeSize.large).dynamicTypeSize(.accessibility3).border(.blue)
            Text("A long line that has to shrink to fit").font(.title).lineLimit(1).minimumScaleFactor(0.5).frame(width: 240).border(.blue)
            Text("A long line that would have to shrink even more than it may").font(.title).lineLimit(1).minimumScaleFactor(0.8).frame(width: 240).border(.blue)
            Text("Tight letters for a long line").font(.title3).lineLimit(1).allowsTightening(true).frame(width: 232).border(.blue)
            HStack { Button("Small") {}.controlSize(.small); Button("Regular") {}; Button("Large") {}.controlSize(.large); Button("Mini") {}.controlSize(.mini) }.buttonStyle(.bordered)
        }
        .padding()
    }
}
