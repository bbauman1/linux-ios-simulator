import SwiftUI

private let anchors: [(name: String, anchor: UnitPoint?)] = [("top", .top), ("center", .center), ("bottom", .bottom), ("nearest", nil)]

struct ScrollToPage: View {
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 8) { ForEach(0..<40) { Text("Row \($0)").frame(maxWidth: .infinity).frame(height: 30 + CGFloat($0 % 3) * 10).background(Color.blue.opacity($0 == 20 ? 0.5 : 0.15)).id($0) } }.padding()
            }
            .safeAreaInset(edge: .bottom) { ScrollToButtons(proxy: proxy) }
        }
    }
}
struct ScrollToListPage: View {
    var body: some View {
        ScrollViewReader { proxy in
            NavigationStack {
                List { ForEach(0..<4) { section in Section("Section \(section)") { ForEach(0..<10) { Text("Row \(section * 10 + $0)").id(section * 10 + $0) } } } }.navigationTitle("Rows")
                    .safeAreaInset(edge: .bottom) { ScrollToButtons(proxy: proxy) }
            }
        }
    }
}
/// Scrolls to row 20, or to the ends.
private struct ScrollToButtons: View {
    let proxy: ScrollViewProxy
    var body: some View {
        HStack {
            ForEach(anchors, id: \.name) { item in Button(item.name) { proxy.scrollTo(20, anchor: item.anchor) }.accessibilityIdentifier(item.name) }
            Button("first") { proxy.scrollTo(0, anchor: .top) }.accessibilityIdentifier("first")
            Button("last") { proxy.scrollTo(39, anchor: .bottom) }.accessibilityIdentifier("last")
        }
        .font(.footnote).frame(maxWidth: .infinity).padding(.vertical, 8).background(Color.yellow)
    }
}

struct ScrollPositionPage: View {
    @State private var id: Int?
    @State private var position = ScrollPosition(edge: .top)
    var body: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 10) { ForEach(0..<12) { Text("\($0)").font(.title).frame(width: 140, height: 120).background(Color.green.opacity(0.3)) } }.scrollTargetLayout()
            }
            .scrollPosition(id: $id).frame(height: 120)
            HStack { Text("id \(id.map(String.init) ?? "none")").accessibilityIdentifier("id"); Button("To 5") { id = 5 }.accessibilityIdentifier("to5") }
            ScrollView { VStack(spacing: 6) { ForEach(0..<30) { Text("Line \($0)").frame(maxWidth: .infinity).frame(height: 34).background(Color.orange.opacity(0.2)).id($0) } } }
                .scrollPosition($position).frame(height: 300)
            HStack {
                Button("y 200") { position.scrollTo(y: 200) }.accessibilityIdentifier("y200")
                Button("Bottom") { position.scrollTo(edge: .bottom) }.accessibilityIdentifier("edge")
                Button("Line 12") { position.scrollTo(id: 12, anchor: .center) }.accessibilityIdentifier("line12")
                Text("by user \(position.isPositionedByUser)").font(.footnote)
            }
        }
    }
}

/// What a scroll view says about itself, at rest and after a drag.
struct ScrollGeometryPage: View {
    @State private var geometry = ""
    @State private var places = ""
    @State private var phases: [String] = []
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    Text("First").frame(maxWidth: .infinity).frame(height: 60).background(Color.blue.opacity(0.3))
                        .onGeometryChange(for: String.self) { "global \(short($0.frame(in: .global)))\nnamed \(short($0.frame(in: .named("area"))))\nlocal \(short($0.frame(in: .local)))\nscroll \(short($0.frame(in: .scrollView)))" } action: { places = $0 }
                    ForEach(0..<20) { Text("Row \($0)").frame(maxWidth: .infinity).frame(height: 50).background(Color.gray.opacity(0.2)) }
                }
                .padding(.horizontal)
            }
            .coordinateSpace(.named("area"))
            .contentMargins(.top, 12, for: .scrollContent)
            .onScrollGeometryChange(for: String.self) {
                "offset \(short($0.contentOffset)) size \(short($0.contentSize))\ninsets \(short($0.contentInsets.top)) \(short($0.contentInsets.bottom)) container \(short($0.containerSize))\nvisible \(short($0.visibleRect)) bounds \(short($0.bounds))"
            } action: { _, new in geometry = new }
            .onScrollPhaseChange { old, new in phases.append("\(new)") }
            .navigationTitle("Numbers")
            .safeAreaInset(edge: .bottom) {
                Text("\(geometry)\n\(places)\n\(phases.joined(separator: " "))").font(.system(size: 11)).accessibilityIdentifier("log").frame(maxWidth: .infinity, alignment: .leading).padding(8).background(Color.yellow)
            }
        }
    }
}

struct ScrollOptionsPage: View {
    private func strip(_ count: Int) -> some View { HStack(spacing: 10) { ForEach(0..<count, id: \.self) { Text("\($0)").frame(width: 70, height: 60).background(Color.blue.opacity(0.3)) } } }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ScrollView(.horizontal) { strip(8) }.frame(width: 250).background(Color.yellow.opacity(0.3))
            ScrollView(.horizontal) { strip(8) }.scrollClipDisabled().frame(width: 250).background(Color.yellow.opacity(0.3))
            ScrollView(.horizontal) { strip(8) }.scrollDisabled(true).frame(width: 250).background(Color.yellow.opacity(0.3))
            ScrollView(.horizontal) { strip(2) }.scrollBounceBehavior(.basedOnSize, axes: .horizontal).frame(width: 250).background(Color.yellow.opacity(0.3))
            ScrollView(.horizontal) { strip(8) }.defaultScrollAnchor(.trailing).scrollIndicators(.hidden).frame(width: 250).background(Color.yellow.opacity(0.3))
            ScrollView(.horizontal) { strip(8) }.contentMargins(.horizontal, 30, for: .scrollContent).frame(width: 250).background(Color.yellow.opacity(0.3))
            ScrollView([.horizontal, .vertical]) { strip(8).padding(.vertical, 40) }.frame(width: 250, height: 90).background(Color.yellow.opacity(0.3))
        }
    }
}

/// Needs the on-screen keyboard.
struct ScrollKeyboardPage: View {
    @State private var text = ""
    @FocusState private var isFocused: Bool
    private var mode: ScrollDismissesKeyboardMode {
        switch UserDefaults.standard.string(forKey: "mode") { case "immediately": .immediately; case "interactively": .interactively; case "never": .never; default: .automatic }
    }
    var body: some View {
        ScrollView {
            VStack { TextField("Name", text: $text).textFieldStyle(.roundedBorder).focused($isFocused).accessibilityIdentifier("name"); ForEach(0..<30) { Text("Row \($0)").frame(height: 40) } }.padding()
        }
        .scrollDismissesKeyboard(mode)
        .safeAreaInset(edge: .bottom) { Text(isFocused ? "focused" : "not focused").accessibilityIdentifier("state").frame(maxWidth: .infinity).background(Color.yellow) }
    }
}

struct PagesPage: View {
    @State private var page = 0
    private var pages: some View { ForEach(0..<4) { Text("Page \($0)").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.blue.opacity(0.15 + 0.1 * Double($0))).tag($0) } }
    var body: some View {
        VStack(spacing: 16) {
            TabView(selection: $page) { pages }.tabViewStyle(.page)
            TabView(selection: $page) { pages }.tabViewStyle(.page(indexDisplayMode: .always)).indexViewStyle(.page(backgroundDisplayMode: .always))
            TabView(selection: $page) { pages }.tabViewStyle(PageTabViewStyle(indexDisplayMode: .never)).clipShape(RoundedRectangle(cornerRadius: 20)).padding(.horizontal)
            Button("Page \(page), next") { page = (page + 1) % 4 }.accessibilityIdentifier("next")
        }
    }
}
