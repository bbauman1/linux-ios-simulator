import SwiftUI

struct GroupedPage: View {
    @State private var on = true
    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Header"), footer: Text("A footer below the rows that is long enough for two lines on this screen.")) {
                    Text("First")
                    Toggle("Second", isOn: $on)
                    NavigationLink("Third") { Text("Page") }
                }
                Section { Text("No header"); Button("Action") {}; Button("Delete", role: .destructive) {} }
                Section("Only a title") { Label("With icon", systemImage: "star"); LabeledContent("Name", value: "Value") }
                Section { } footer: { Text("Only a footer") }
                Section { Text("Last") }
            }
            .listStyle(GroupedListStyle())
            .navigationTitle("Grouped")
        }
    }
}

struct ColumnsFormPage: View {
    @State private var name = "Anna"
    @State private var on = true
    @State private var choice = 0
    var body: some View {
        Form {
            Section("Person") {
                TextField("Name", text: $name)
                LabeledContent("City", value: "Rome")
                Toggle("Visible", isOn: $on)
            }
            Section("More") {
                Picker("Size", selection: $choice) { Text("Small").tag(0); Text("Large").tag(1) }
                Button("Save") {}
                Text("A plain text")
            }
        }
        .formStyle(.columns)
        .padding()
        .border(.gray)
    }
}

/// The calls of the first years, which many apps still use.
struct LegacyPage: View {
    @State private var asks = false
    @State private var open = false
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    Color.blue.frame(height: 120)
                    Text("Accent").foregroundColor(.accentColor)
                    Text("Round").padding().background(Color.yellow).cornerRadius(12)
                    Text("Ring").padding().overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red, lineWidth: 2))
                    Button("Ask") { asks = true }
                    NavigationLink(destination: Text("Next page").navigationBarTitle("Next", displayMode: .inline), isActive: $open) { Text("Open") }
                    Button(action: { open = true }) { Text("Open by code") }
                }
            }
            .navigationBarTitle("Legacy", displayMode: .large)
            .navigationBarItems(leading: Button("Left") {}, trailing: HStack { Button("One") {}; Image(systemName: "plus") })
            .alert(isPresented: $asks) { Alert(title: Text("Sure?"), message: Text("This can't be undone."), primaryButton: .destructive(Text("Delete")), secondaryButton: .cancel()) }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .accentColor(.purple)
    }
}

struct TitleMenuPage: View {
    var body: some View {
        NavigationStack {
            List(0..<4) { Text("Row \($0)") }
                .navigationTitle("Document")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarTitleMenu { Button("Rename", systemImage: "pencil") {}; Button("Move", systemImage: "folder") {} }
                .toolbar { ToolbarItem(placement: .primaryAction) { Button("Done") {} } }
        }
    }
}

struct PagerPage: View {
    @State private var page = 1
    var body: some View {
        VStack(spacing: 10) {
            TabView(selection: $page) { ForEach(0..<4) { Text("Page \($0)").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.orange.opacity(0.3)).tag($0) } }
                .tabViewStyle(PageTabViewStyle()).indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always)).frame(height: 220)
            TabView(selection: $page) { ForEach(0..<4) { Text("Page \($0)").tag($0) } }
                .tabViewStyle(.page(indexDisplayMode: .never)).frame(height: 120).background(.yellow)
            TabView { Text("White dots").foregroundStyle(.white); Text("Second"); Text("Third") }
                .tabViewStyle(.page).frame(height: 160).background(.black)
            Text("selected \(page)")
        }
    }
}
