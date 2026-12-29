import Foundation

struct Contact: Identifiable, Hashable {
    let first: String
    let last: String
    let city: String
    let phone: String

    var id: String { last.lowercased() }
    var name: String { "\(first) \(last)" }
    var initials: String { "\(first.prefix(1))\(last.prefix(1))" }

    static let samples: [Contact] = [
        ("Ada", "Abbott", "Austin"), ("Omar", "Aziz", "Cairo"), ("Bea", "Barnes", "Boston"), ("Kofi", "Boateng", "Accra"),
        ("Carla", "Costa", "Lisbon"), ("Dev", "Desai", "Mumbai"), ("Elena", "Duarte", "Porto"), ("Finn", "Eriksen", "Oslo"),
        ("Grace", "Fletcher", "Leeds"), ("Hana", "Fujita", "Osaka"), ("Ivan", "Georgiev", "Sofia"), ("June", "Harper", "Denver"),
        ("Karl", "Hoffmann", "Berlin"), ("Lena", "Ivanova", "Varna"), ("Mateo", "Jimenez", "Bogotá"), ("Nora", "Kelly", "Dublin"),
        ("Owen", "Lloyd", "Cardiff"), ("Priya", "Menon", "Kochi"), ("Quinn", "Nakamura", "Kyoto"), ("Rosa", "Ortiz", "Quito"),
    ].enumerated().map { index, person in
        Contact(first: person.0, last: person.1, city: person.2, phone: "555-01\(index + 10)")
    }
}

struct ContactSection: Identifiable, Hashable {
    let letter: String
    let contacts: [Contact]
    var id: String { letter }

    /// Groups by the first letter of the last name, keeping only names that contain `query`.
    static func make(from contacts: [Contact], matching query: String = "") -> [ContactSection] {
        let matches = query.isEmpty ? contacts : contacts.filter { $0.name.localizedCaseInsensitiveContains(query) }
        return Dictionary(grouping: matches) { String($0.last.prefix(1)) }
            .map { ContactSection(letter: $0.key, contacts: $0.value.sorted { $0.last < $1.last }) }
            .sorted { $0.letter < $1.letter }
    }
}
