import Combine

@MainActor
final class Cart {
    @Published private(set) var lines: [CartLine] = []

    func add(_ product: Product, quantity: Int) {
        if let index = lines.firstIndex(where: { $0.id == product.id }) {
            lines[index].quantity += quantity
        } else {
            lines.append(CartLine(product: product, quantity: quantity))
        }
    }

    func clear() { lines = [] }
}
