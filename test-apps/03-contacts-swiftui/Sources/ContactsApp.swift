import SwiftUI

@main
struct ContactsApp: App {
    var body: some Scene {
        WindowGroup { ContactListView() }
    }
}

struct ContactListView: View {
    @State private var contacts = Contact.samples
    @State private var query = ""
    @State private var showsCity = true

    var body: some View {
        NavigationStack {
            List {
                ForEach(ContactSection.make(from: contacts, matching: query)) { section in
                    Section(section.letter) {
                        ForEach(section.contacts) { contact in
                            NavigationLink(value: contact) {
                                ContactRow(name: contact.name, city: showsCity ? contact.city : nil)
                            }
                            .accessibilityIdentifier("contact-\(contact.id)")
                        }
                        .onDelete { offsets in
                            let removed = Set(offsets.map { section.contacts[$0].id })
                            contacts.removeAll { removed.contains($0.id) }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Contacts")
            .navigationDestination(for: Contact.self) { ContactDetailView(contact: $0) }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(showsCity ? "Hide Cities" : "Show Cities") { showsCity.toggle() }
                        .accessibilityIdentifier("toggleCities")
                }
            }
        }
    }
}

struct ContactRow: View {
    let name: String
    let city: String?

    var body: some View {
        VStack(alignment: .leading) {
            Text(name)
            if let city {
                Text(city).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}

struct ContactDetailView: View {
    let contact: Contact

    var body: some View {
        VStack(spacing: 0) {
            Text(contact.initials)
                .font(.largeTitle)
                .foregroundStyle(.white)
                .frame(width: 100, height: 100)
                .background(.indigo, in: Circle())
                .accessibilityIdentifier("initials")
                .padding(.top, 24)
            Text(contact.name)
                .font(.title)
                .accessibilityIdentifier("name")
                .padding(.top, 16)
            VStack(spacing: 12) {
                DetailRow(title: "Phone", value: contact.phone)
                Divider()
                DetailRow(title: "City", value: contact.city)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
            .padding(.top, 24)
            .padding(.horizontal, 16)
            Spacer()
        }
        .navigationTitle(contact.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.secondary).accessibilityIdentifier("\(title.lowercased())-title")
            Spacer()
            Text(value).accessibilityIdentifier("\(title.lowercased())-value")
        }
    }
}
