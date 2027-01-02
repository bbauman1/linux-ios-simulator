import SwiftUI

/// What looks or works differently on an iPad. The page comes from the launch argument `-page <name>`.
/// The small gray lines say how large a column or card is, what of it is covered, and its size classes.
@main struct PadApp: App {
    var body: some Scene {
        WindowGroup {
            switch UserDefaults.standard.string(forKey: "page") ?? "split" {
            case "split-three": ThreeColumns()
            case "split-balanced": TwoColumns(style: .balanced)
            case "split-prominent": TwoColumns(style: .prominentDetail)
            case "tabs": Tabs(isAdaptable: false)
            case "tabs-sidebar": Tabs(isAdaptable: true)
            case "tabs-sections": TabSections()
            case "tabs-only-sidebar": OnlySidebarTabs()
            case "tabs-many": ManyTabs()
            case "tabs-split": SplitInTabs()
            case "tabs-accessory": AccessoryTabs(isAdaptable: false)
            case "tabs-accessory-sidebar": AccessoryTabs(isAdaptable: true)
            case "accessory-edges": if #available(iOS 26, *) { AccessoryEdges() }
            case "bar-empty-item": BarWithAnEmptyItem()
            case "editor-principal": EditorWithAPrincipal()
            case "bar-color-only": ColoredBar(isShown: false)
            case "bar-color-visible": ColoredBar(isShown: true)
            case "covers": Covers()
            case "sheet-tabs": TabsInASheet()
            case "split-constant": ConstantSplit()
            case "split-links": LinksInSidebar()
            case "tabs-bars": BarsInTabs()
            case "sheets": Sheets()
            case "inspector": InspectorPage()
            case "lists": Lists(isPlain: false)
            case "lists-plain": Lists(isPlain: true)
            case "form": FormPage()
            case "menus": Menus()
            case "bars": Bars()
            case "share": SharePage()
            case "title-empty": TitlePage().navigationStack(title: "")
            case "title-empty-inline": TitlePage(isInline: true).navigationStack(title: "")
            case "title-none-inline": TitlePage(isInline: true).navigationStack(title: nil)
            case "title-empty-keyboard": TitlePage(isInline: true, hasKeyboardBar: true).navigationStack(title: "")
            case "bar-popover": BarPopover()
            case "navigation-view": OlderNavigation(count: 1)
            case "navigation-view-two": OlderNavigation(count: 2)
            case "navigation-view-three": OlderNavigation(count: 3)
            case "navigation-view-stack": OlderNavigation(count: 2).navigationViewStyle(.stack)
            case "canvas": OutsideCanvas()
            default: TwoColumns(style: .automatic)
            }
        }
    }
}

struct Metrics: View {
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical
    let name: String

    var body: some View {
        GeometryReader { proxy in
            let safe = proxy.safeAreaInsets, place = proxy.frame(in: .global)
            Text("\(name): \(number(proxy.size.width)) x \(number(proxy.size.height)) at \(number(place.minX)), \(number(place.minY)), safe \(number(safe.top)) \(number(safe.leading)) \(number(safe.bottom)) \(number(safe.trailing)), \(horizontal == .regular ? "regular" : "compact") x \(vertical == .regular ? "regular" : "compact")")
                .font(.system(size: 11))
                .foregroundStyle(.gray)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .accessibilityIdentifier("metrics-\(name)")
        }
    }
    private func number(_ value: CGFloat) -> String { String(format: "%g", (Double(value) * 100).rounded() / 100) }
}

enum Folder: String, CaseIterable, Identifiable {
    case inbox = "Inbox", drafts = "Drafts", sent = "Sent", archive = "Archive", trash = "Trash"
    var id: Self { self }
    var symbol: String {
        switch self {
        case .inbox: "tray"
        case .drafts: "doc"
        case .sent: "paperplane"
        case .archive: "archivebox"
        case .trash: "trash"
        }
    }
}

struct FolderList: View {
    @Binding var folder: Folder?

    var body: some View {
        List(selection: $folder) {
            Section("Mail") {
                ForEach(Folder.allCases.prefix(3)) { Label($0.rawValue, systemImage: $0.symbol) }
            }
            Section("Other") {
                ForEach(Folder.allCases.suffix(2)) { Label($0.rawValue, systemImage: $0.symbol) }
            }
        }
        .navigationTitle("Folders")
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Edit") {} } }
        .overlay { Metrics(name: "sidebar") }
    }
}

struct Page: View {
    let title: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "envelope").font(.largeTitle)
            Text("Content of \(title)")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay { Metrics(name: "detail") }
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Reply", systemImage: "arrowshape.turn.up.left") {} }
        }
    }
}

struct TwoColumns<Style: NavigationSplitViewStyle>: View {
    let style: Style
    @State private var folder: Folder? = .inbox
    @State private var visibility = NavigationSplitViewVisibility.automatic

    var body: some View {
        NavigationSplitView(columnVisibility: $visibility) {
            FolderList(folder: $folder)
        } detail: {
            NavigationStack {
                Page(title: folder?.rawValue ?? "Nothing")
                    .toolbar {
                        ToolbarItem(placement: .secondaryAction) { Button("All") { withAnimation { visibility = .all } } }
                        ToolbarItem(placement: .bottomBar) { Button("Only detail") { withAnimation { visibility = .detailOnly } } }
                    }
            }
        }
        .navigationSplitViewStyle(style)
    }
}

struct ThreeColumns: View {
    @State private var folder: Folder? = .inbox
    @State private var message: Int?
    @State private var visibility = NavigationSplitViewVisibility.automatic

    var body: some View {
        NavigationSplitView(columnVisibility: $visibility) {
            FolderList(folder: $folder)
        } content: {
            List(1..<13, id: \.self, selection: $message) { number in
                VStack(alignment: .leading) {
                    Text("Message \(number)").font(.headline)
                    Text("The first line of this message").foregroundStyle(.secondary)
                }
            }
            .navigationTitle(folder?.rawValue ?? "Nothing")
            .overlay { Metrics(name: "content") }
        } detail: {
            Page(title: message.map { "Message \($0)" } ?? "No Message")
                .toolbar { ToolbarItem(placement: .bottomBar) { Button("All columns") { withAnimation { visibility = .all } } } }
        }
    }
}

struct Tabs: View {
    let isAdaptable: Bool
    @State private var tab = "home"

    var body: some View {
        if isAdaptable { tabs.tabViewStyle(.sidebarAdaptable) } else { tabs }
    }
    private var tabs: some View {
        TabView(selection: $tab) {
            Tab("Home", systemImage: "house", value: "home") { TabPage(title: "Home") }
            Tab("Library", systemImage: "books.vertical", value: "library") { TabPage(title: "Library") }
                .badge(3)
            Tab("Radio", systemImage: "dot.radiowaves.left.and.right", value: "radio") { TabPage(title: "Radio") }
            Tab(value: "search", role: .search) { TabPage(title: "Search") }
            TabSection("Playlists") {
                Tab("Road Trip", systemImage: "car", value: "trip") { TabPage(title: "Road Trip") }
                Tab("Dinner", systemImage: "fork.knife", value: "dinner") { TabPage(title: "Dinner") }
            }
        }
    }
}

/// A view of the app's own at the bottom, as players have it.
struct AccessoryTabs: View {
    let isAdaptable: Bool

    var body: some View {
        if #available(iOS 26.0, *) {
            Tabs(isAdaptable: isAdaptable)
                .tabViewBottomAccessory { AccessoryRow() }
                .tabBarMinimizeBehavior(.onScrollDown)
        } else { Tabs(isAdaptable: isAdaptable) }
    }
}

@available(iOS 26.0, *)
struct AccessoryRow: View {
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        HStack {
            Text(placement == .inline ? "inline" : placement == .expanded ? "expanded" : "none")
            Spacer()
            Button("Play", systemImage: "play.fill") {}.labelStyle(.iconOnly)
        }
        .padding(.horizontal)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay { Metrics(name: "player") }
    }
}

/// Everything that apps can say about tabs in a sidebar.
struct TabSections: View {
    @State private var tab = "home"

    var body: some View {
        TabView(selection: $tab) {
            Tab("Home", systemImage: "house", value: "home") { TabPage(title: "Home") }
            Tab("Inbox", systemImage: "tray", value: "inbox") { TabPage(title: "Inbox") }
                .tabPlacement(.pinned)
            Tab("Archive", systemImage: "archivebox", value: "archive") { TabPage(title: "Archive") }
                .tabPlacement(.sidebarOnly)
            Tab("Drafts", systemImage: "doc", value: "drafts") { TabPage(title: "Drafts") }
                .defaultVisibility(.hidden, for: .tabBar)
            Tab("Flagged", systemImage: "flag", value: "flagged") { TabPage(title: "Flagged") }
                .defaultVisibility(.hidden, for: .sidebar)
            Tab(value: "search", role: .search) { TabPage(title: "Search") }
            TabSection("") {
                Tab("Plain One", systemImage: "circle", value: "one") { TabPage(title: "Plain One") }
                Tab("Plain Two", systemImage: "square", value: "two") { TabPage(title: "Plain Two") }
            }
            TabSection("Playlists") {
                Tab("Road Trip", systemImage: "car", value: "trip") { TabPage(title: "Road Trip") }
                Tab("Dinner", systemImage: "fork.knife", value: "dinner") { TabPage(title: "Dinner") }
            }
            .sectionActions { Button("New Playlist", systemImage: "plus") {} }
            // Before iOS 27 a section can't start closed.
            if #available(iOS 27.0, *) { closed.defaultSectionExpansion(.collapsed) } else { closed }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tabViewSidebarHeader { Text("Header of the sidebar") }
        .tabViewSidebarFooter { Text("Footer of the sidebar") }
        .tabViewSidebarBottomBar { Label("Bottom bar", systemImage: "person.crop.circle") }
    }
    private var closed: some TabContent<String> {
        TabSection("Closed") {
            Tab("Hidden Row", systemImage: "eye.slash", value: "closed") { TabPage(title: "Hidden Row") }
        }
    }
}
/// As apps do that want nothing in the bar at the top.
struct OnlySidebarTabs: View {
    @State private var tab = "home"

    var body: some View {
        TabView(selection: $tab) {
            TabSection("") {
                Tab("Home", systemImage: "house", value: "home") { TabPage(title: "Home") }
                Tab("Settings", systemImage: "gear", value: "settings") { TabPage(title: "Settings") }
            }
            .tabPlacement(.sidebarOnly)
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}

/// More than fit at the top.
struct ManyTabs: View {
    private let names = ["Home", "Library", "Radio", "Podcasts", "Audiobooks", "Downloads", "Favorites", "Settings", "Account"]
    @State private var tab = "Home"

    var body: some View {
        TabView(selection: $tab) {
            ForEach(names, id: \.self) { name in
                // One without a navigation stack, for the list of tabs that an iPhone has.
                Tab(name, systemImage: "star", value: name) { if name == "Downloads" { Text("No downloads").navigationTitle("Downloads") } else { TabPage(title: name) } }
            }
            Tab(value: "Search", role: .search) { TabPage(title: "Search") }
        }
    }
}

struct TabPage: View {
    let title: String

    var body: some View {
        NavigationStack {
            List(1..<31, id: \.self) { NavigationLink("\(title) \($0)", value: $0) }
                .navigationDestination(for: Int.self) { Page(title: "\(title) \($0)") }
                .navigationTitle(title)
                .toolbar { ToolbarItem(placement: .primaryAction) { Button("Add", systemImage: "plus") {} } }
                .overlay { Metrics(name: "tab") }
        }
    }
}

struct Sheets: View {
    @State private var shown: String?
    @State private var showsChoices = false
    @State private var showsAlert = false
    @State private var showsNote = false
    @State private var showsBarNote = false

    private func shows(_ name: String) -> Binding<Bool> { Binding(get: { shown == name }, set: { shown = $0 ? name : nil }) }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                button("Sheet", "sheet").sheet(isPresented: shows("sheet")) { SheetPage(title: "Sheet") }
                button("Page", "page").sheet(isPresented: shows("page")) { SheetPage(title: "Page").presentationSizing(.page) }
                button("Form", "form").sheet(isPresented: shows("form")) { SheetPage(title: "Form").presentationSizing(.form) }
                button("Fitted", "fitted").sheet(isPresented: shows("fitted")) {
                    Text("As large as this").padding(60).presentationSizing(.fitted)
                }
                button("Medium height", "medium").sheet(isPresented: shows("medium")) { SheetPage(title: "Medium").presentationDetents([.medium, .large]) }
                button("Cover", "cover").fullScreenCover(isPresented: shows("cover")) { SheetPage(title: "Cover") }
                Button("Popover") { showsNote = true }.accessibilityIdentifier("popover")
                    .popover(isPresented: $showsNote) { Text("A small note").frame(width: 200, height: 80).accessibilityIdentifier("note") }
                Button("Popover to the side") { shown = "side" }.accessibilityIdentifier("side")
                    .popover(isPresented: shows("side"), arrowEdge: .leading) { Text("A small note").frame(width: 200, height: 80) }
                Button("Popover with a list") { shown = "list" }.accessibilityIdentifier("list")
                    .popover(isPresented: shows("list")) {
                        List(1..<20, id: \.self) { Text("Row \($0)") }.frame(minWidth: 300, minHeight: 400).overlay { Metrics(name: "list") }
                    }
                Button("Alert") { showsAlert = true }.accessibilityIdentifier("alert")
                    .alert("Delete photo?", isPresented: $showsAlert) {
                        Button("Cancel", role: .cancel) {}
                        Button("Delete", role: .destructive) {}
                    } message: { Text("This cannot be undone.") }
                Button("Choices") { showsChoices = true }.accessibilityIdentifier("choices")
                    .confirmationDialog("Photo", isPresented: $showsChoices, titleVisibility: .visible) {
                        Button("Save") {}
                        Button("Share") {}
                        Button("Delete", role: .destructive) {}
                    } message: { Text("Choose an action.") }
                Menu("Menu") {
                    Button("Copy", systemImage: "doc.on.doc") {}
                    Button("Share", systemImage: "square.and.arrow.up") {}
                    Button("Delete", systemImage: "trash", role: .destructive) {}
                }
                .accessibilityIdentifier("menu")
                Spacer()
            }
            .padding(40)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay { Metrics(name: "page").allowsHitTesting(false) }
            .navigationTitle("Sheets")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Info", systemImage: "info.circle") { showsBarNote = true }.accessibilityIdentifier("info")
                        .popover(isPresented: $showsBarNote) { Text("Below its button").padding(30) }
                }
            }
        }
    }
    private func button(_ title: String, _ name: String) -> some View {
        Button(title) { shown = name }.accessibilityIdentifier(name)
    }
}

struct SheetPage: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    let title: String

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $text).accessibilityIdentifier("name")
                Toggle("Notify me", isOn: .constant(true))
            }
            .overlay { Metrics(name: "sheet").allowsHitTesting(false) }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}

struct InspectorPage: View {
    @State private var showsInspector = true

    var body: some View {
        NavigationStack {
            Page(title: "Drawing")
                .toolbar { ToolbarItem(placement: .primaryAction) { Button("Inspector", systemImage: "sidebar.trailing") { withAnimation { showsInspector.toggle() } }.accessibilityIdentifier("toggle") } }
        }
        .inspector(isPresented: $showsInspector) {
            Form {
                LabeledContent("Width", value: "120")
                LabeledContent("Height", value: "80")
                Toggle("Locked", isOn: .constant(false))
                Button("Hide") { withAnimation { showsInspector = false } }.accessibilityIdentifier("hide")
            }
            .overlay { Metrics(name: "inspector").allowsHitTesting(false) }
        }
    }
}

struct Lists: View {
    let isPlain: Bool
    @State private var search = ""

    var body: some View {
        NavigationStack {
            if isPlain { rows.listStyle(.plain) } else { rows }
        }
    }
    private var rows: some View {
        List {
            Section("Fruit") { ForEach(["Apple", "Banana", "Cherry"], id: \.self) { NavigationLink($0, value: $0) } }
            Section {
                ForEach(["Carrot", "Leek"], id: \.self) { Text($0).badge(4) }
                Text("A long text that shows how wide a row is on a large screen, and whether it goes on over the whole width or stops where lines would become hard to read.")
            } header: { Text("Vegetables") } footer: { Text("A footer under the rows.") }
        }
        .navigationTitle("Lists")
        .navigationDestination(for: String.self) { Page(title: $0) }
        .searchable(text: $search)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { EditButton() }
            ToolbarItem(placement: .topBarTrailing) { Button("Sort", systemImage: "arrow.up.arrow.down") {} }
        }
        .overlay { Metrics(name: "list").allowsHitTesting(false) }
    }
}

struct FormPage: View {
    @State private var name = ""
    @State private var isOn = true
    @State private var size = "Medium"
    @State private var day = Date(timeIntervalSince1970: 1_741_600_000)
    @State private var volume = 0.4

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    TextField("Name", text: $name).accessibilityIdentifier("name")
                    Toggle("Notify me", isOn: $isOn)
                    Picker("Size", selection: $size) { ForEach(["Small", "Medium", "Large"], id: \.self) { Text($0) } }.accessibilityIdentifier("size")
                }
                Section {
                    DatePicker("Day", selection: $day, displayedComponents: .date).accessibilityIdentifier("day")
                    Slider(value: $volume)
                    Picker("Size", selection: $size) { ForEach(["Small", "Medium", "Large"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
                }
                Button("Sign Out", role: .destructive) {}
            }
            .navigationTitle("Form")
        }
    }
}

/// What a wide bar does with its title, its menu and actions that aren't important.
struct Bars: View {
    @State private var name = "Report"

    var body: some View {
        NavigationStack {
            Page(title: "Bars")
                .navigationTitle($name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarRole(.editor)
                .toolbar {
                    ToolbarItemGroup(placement: .secondaryAction) {
                        Button("Bold", systemImage: "bold") {}
                        Button("Italic", systemImage: "italic") {}
                        Button("Underline", systemImage: "underline") {}
                    }
                    ToolbarItem(placement: .bottomBar) { Button("Export") {} }
                }
        }
    }
}

/// The share sheet from a link in the bar, from one in a menu and from one in the page.
struct SharePage: View {
    var body: some View {
        NavigationStack {
            VStack {
                Spacer()
                ShareLink("Share text", item: "Hello")
                Spacer()
            }
            .navigationTitle("Share")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu("More", systemImage: "ellipsis") {
                        Button("One") {}
                        ShareLink("Share from menu", item: "Hello")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) { ShareLink(item: URL(string: "https://swift.org")!) }
            }
        }
    }
}

// MARK: - Menus

/// Buttons with menus from the top to the bottom, at the left and at the right.
struct Menus: View {
    @State private var order = "Name"

    var body: some View {
        NavigationStack {
            ZStack {
                ForEach(Array([140.0, 480, 600, 720, 900, 1080].enumerated()), id: \.offset) { index, y in
                    HStack {
                        menu(index + 1).accessibilityIdentifier("left-\(index + 1)")
                        Spacer()
                        picker.accessibilityIdentifier("right-\(index + 1)")
                    }
                    .frame(height: 44)
                    .padding(.horizontal, 40)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .offset(y: y)
                }
            }
            .ignoresSafeArea()
            .navigationTitle("Menus")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    private func menu(_ number: Int) -> some View {
        Menu("Menu \(number)") {
            Section("Edit") {
                Button("Copy", systemImage: "doc.on.doc") {}
                Button("Share", systemImage: "square.and.arrow.up") {}
            }
            Menu("Sort by", systemImage: "arrow.up.arrow.down") {
                Button("Name") {}
                Button("Date") {}
            }
            Button("Delete", systemImage: "trash", role: .destructive) {}
        }
    }
    private var picker: some View {
        Picker("Order", selection: $order) {
            ForEach(["Name", "Date", "Size"], id: \.self) { Text($0) }
        }
        .pickerStyle(.menu)
    }
}

/// `NavigationView`, as older apps have it, with one to three views.
struct OlderNavigation: View {
    let count: Int
    private var list: some View {
        List(1..<6) { i in
            NavigationLink("Folder \(i)") {
                VStack(spacing: 12) {
                    Text("Folder \(i)")
                    NavigationLink("Further") { Text("Further").navigationTitle("Further") }
                }
                .navigationTitle("Folder \(i)")
            }
        }
        .navigationTitle("Folders")
    }
    private var middle: some View {
        List(1..<4) { i in NavigationLink("Note \(i)") { Text("Note \(i)").navigationTitle("Note \(i)") } }.navigationTitle("Notes")
    }
    var body: some View {
        switch count {
        case 1: NavigationView { list }
        case 2: NavigationView { list; Text("Choose a folder") }
        default: NavigationView { list; middle; Text("Choose a note") }
        }
    }
}

/// What a canvas draws outside of itself.
struct OutsideCanvas: View {
    var body: some View {
        VStack(spacing: 100) {
            Canvas { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.yellow))
                context.fill(Path(ellipseIn: CGRect(x: -40, y: 40, width: 380, height: 140)), with: .color(.blue.opacity(0.5)))
                context.drawLayer { layer in
                    layer.translateBy(x: 150, y: 0)
                    layer.fill(Path(CGRect(x: -20, y: -40, width: 40, height: 80)), with: .color(.red))
                }
            }
            .frame(width: 300, height: 120)
            Canvas { context, size in context.fill(Path(CGRect(x: -20, y: -20, width: 340, height: 160)), with: .color(.green)) }
                .padding(.top, -30)
                .frame(width: 300, height: 120)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A split view in a tab: its sidebar and the row with the tabs meet at the top.
struct SplitInTabs: View {
    @State private var tab = "mail"
    @State private var folder: Folder? = .inbox

    var body: some View {
        TabView(selection: $tab) {
            Tab("Home", systemImage: "house", value: "home") { NavigationStack { Page(title: "Home") } }
            Tab("Mail", systemImage: "envelope", value: "mail") {
                NavigationSplitView {
                    FolderList(folder: $folder)
                } detail: {
                    NavigationStack { Page(title: folder?.rawValue ?? "Nothing") }
                }
            }
            Tab("Radio", systemImage: "dot.radiowaves.left.and.right", value: "radio") { NavigationStack { Page(title: "Radio") } }
        }
    }
}

/// A sidebar whose rows are links.
struct LinksInSidebar: View {
    @State private var folder: Folder? = .drafts

    var body: some View {
        NavigationSplitView {
            List(selection: $folder) {
                ForEach(Folder.allCases) { folder in
                    NavigationLink(value: folder) { Label(folder.rawValue, systemImage: folder.symbol) }
                }
            }
            .navigationTitle("Folders")
        } detail: {
            NavigationStack { Page(title: folder?.rawValue ?? "Nothing") }
        }
    }
}

/// What shares the row with the tabs: small titles, something in the middle, and more buttons than there is room for.
struct BarsInTabs: View {
    @State private var search = ""
    @State private var part = 0

    var body: some View {
        TabView {
            Tab("Small", systemImage: "1.circle") {
                page("Small title") { ToolbarItem(placement: .primaryAction) { Button("Add", systemImage: "plus") {} } }
            }
            Tab("Middle", systemImage: "2.circle") {
                page("Middle") {
                    ToolbarItem(placement: .principal) { Menu("Dec 2026") { Button("January") {} } }
                    ToolbarItem(placement: .topBarLeading) { Button("Switch", systemImage: "folder") {} }
                    ToolbarItem(placement: .primaryAction) { Button("More", systemImage: "ellipsis") {} }
                }
            }
            Tab("Picker", systemImage: "3.circle") {
                page("Picker") {
                    ToolbarItem(placement: .principal) {
                        Picker("Part", selection: $part) { Text("Income").tag(0); Text("Spending").tag(1) }.pickerStyle(.segmented).frame(width: 240)
                    }
                }
            }
            Tab("Many", systemImage: "4.circle") {
                page("Many buttons") {
                    ToolbarItemGroup(placement: .topBarLeading) {
                        ForEach(["folder", "tray", "doc", "book", "bell", "tag"], id: \.self) { name in Button(name, systemImage: name) {} }
                    }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        ForEach(["plus", "trash", "pencil", "flag", "star", "heart"], id: \.self) { name in Button(name, systemImage: name) {} }
                    }
                }
            }
            Tab("Search", systemImage: "5.circle") {
                page("With search") { ToolbarItem(placement: .primaryAction) { Button("Add", systemImage: "plus") {} } }.searchable(text: $search)
            }
        }
    }
    private func page(_ title: String, @ToolbarContentBuilder bar: () -> some ToolbarContent) -> some View {
        let items = bar()
        return NavigationStack {
            List(1..<31, id: \.self) { Text("\(title) \($0)") }
                .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar { items }
        }
    }
}

// MARK: - Which titles make a bar, on the page and in a sheet

struct TitlePage: View {
    var isInline = false, hasKeyboardBar = false
    var isSheet = false
    @State private var shows = false
    @State private var text = ""

    func navigationStack(title: String?) -> some View {
        NavigationStack { if let title { navigationTitle(title) } else { self } }
    }

    var body: some View {
        List {
            Text("First row")
            TextField("Field", text: $text)
            if !isSheet { Button("Open sheet") { shows = true } }
            Metrics(name: isSheet ? "sheet" : "page").frame(height: 30)
        }
        .navigationBarTitleDisplayMode(isInline ? .inline : .automatic)
        .toolbar {
            if hasKeyboardBar {
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Finish") {} }
            }
        }
        .sheet(isPresented: $shows) {
            NavigationStack { TitlePage(isInline: isInline, hasKeyboardBar: hasKeyboardBar, isSheet: true).navigationTitle("") }
        }
    }
}

struct BarPopover: View {
    @State private var isAtStart = false
    @State private var isAtEnd = false

    var body: some View {
        NavigationStack {
            List(0..<30, id: \.self) { Text("Row \($0)") }.navigationTitle("Popovers").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Start") { isAtStart = true }.popover(isPresented: $isAtStart) { content }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { isAtEnd = true } label: { Label("End", systemImage: "star") }.popover(isPresented: $isAtEnd) { content }
                    }
                }
        }
    }
    private var content: some View { Text("In the popover").padding(40) }
}

/// Does the accessory cut off what reaches past its rounded ends?
@available(iOS 26, *)
struct AccessoryEdges: View {
    var body: some View {
        TabView {
            Tab("One", systemImage: "1.circle") { List(1..<30) { Text("Row \($0)") } }
            Tab("Two", systemImage: "2.circle") { Text("Two") }
        }
        .tabViewBottomAccessory {
            HStack { Text("Edges"); Spacer() }
                .padding(.horizontal)
                .frame(maxHeight: .infinity)
                .background(.orange.opacity(0.3))
                .overlay(alignment: .bottomLeading) { Rectangle().fill(.red).frame(height: 3) }
        }
    }
}

/// A bar item whose view decides to draw nothing, next to one that does.
struct BarWithAnEmptyItem: View {
    var body: some View {
        NavigationStack {
            List(1..<30) { Text("Row \($0)") }
                .navigationTitle("Empty item")
                .toolbar {
                    ToolbarItem(placement: .automatic) { Nothing() }
                    ToolbarItem(placement: .automatic) { Button("More", systemImage: "ellipsis") {} }
                }
        }
    }
}
private struct Nothing: View {
    @State private var isShown = false
    var body: some View { if isShown { Button("Folder", systemImage: "folder") {} } }
}

/// A page of the editor kind with a view of its own in the middle.
struct EditorWithAPrincipal: View {
    var body: some View {
        NavigationStack {
            List(1..<30) { Text("Row \($0)") }
                .navigationTitle("Editor")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarRole(.editor)
                .toolbar { ToolbarItem(placement: .principal) { Text("Middle").padding(6).background(.yellow) } }
        }
    }
}

/// A page without a title or items, whose bar only has a color. Is there a bar?
struct ColoredBar: View {
    let isShown: Bool
    var body: some View {
        NavigationStack {
            VStack { Text("Top"); Spacer(); Text("Bottom") }
                .frame(maxWidth: .infinity).background(.yellow)
                .toolbarBackground(.orange, for: .navigationBar)
                .toolbarBackground(isShown ? .visible : .automatic, for: .navigationBar)
        }
    }
}

/// Covers that leave the page below them to be seen, or not.
struct Covers: View {
    @State private var isPlainOpen = false
    @State private var isClearOpen = false
    var body: some View {
        VStack(spacing: 40) {
            Text("Page below").font(.largeTitle)
            Button("Open plain") { isPlainOpen = true }
            Button("Open clear") { isClearOpen = true }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(.yellow)
        .fullScreenCover(isPresented: $isPlainOpen) { card { isPlainOpen = false } }
        .fullScreenCover(isPresented: $isClearOpen) { card { isClearOpen = false }.presentationBackground(.clear) }
    }
    private func card(close: @escaping () -> Void) -> some View {
        Button("Close", action: close).padding(30).background(.green, in: .rect(cornerRadius: 20))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).background(Color.clear)
    }
}

struct TabsInASheet: View {
    @State private var isOpen = false
    var body: some View {
        Button("Open tabs") { isOpen = true }.sheet(isPresented: $isOpen) {
            TabView {
                List(1..<40) { Text("Row \($0)") }.tabItem { Label("First", systemImage: "star") }
                Text("Second page").tabItem { Label("Second", systemImage: "heart") }
                Text("Third page").tabItem { Label("Third", systemImage: "flag") }
            }
        }
    }
}

/// Does the button work, when nothing keeps what it asks for?
struct ConstantSplit: View {
    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.automatic)) {
            List(1..<6) { Text("Folder \($0)") }.navigationTitle("Folders")
        } detail: { Text("Detail").navigationTitle("Page") }
    }
}
