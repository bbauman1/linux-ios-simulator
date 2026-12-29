import Foundation

struct Product: Decodable, Identifiable, Hashable {
    let id: Int
    let name: String
    let image: String
    let price: Decimal
    let featured: Bool
    let summary: String

    /// Reads the bundled catalog off the main thread, as an app would with a network response.
    static func load() async throws -> [Product] {
        try await Task.detached {
            let url = Bundle.main.url(forResource: "products", withExtension: "json")!
            return try JSONDecoder().decode([Product].self, from: Data(contentsOf: url))
        }.value
    }
}

struct CartLine: Identifiable, Hashable {
    let product: Product
    var quantity: Int
    var id: Int { product.id }
    var total: Decimal { product.price * Decimal(quantity) }
}

extension Decimal {
    var asPrice: String { formatted(.currency(code: "USD").locale(Locale(identifier: "en_US"))) }
}
