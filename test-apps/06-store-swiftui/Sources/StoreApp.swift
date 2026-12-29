import SwiftUI

@main
struct StoreApp: App {
    @State private var cart = Cart()

    var body: some Scene {
        WindowGroup {
            StoreTabs().environment(cart)
        }
    }
}

@MainActor
@Observable
final class Cart {
    private(set) var lines: [CartLine] = []
    var count: Int { lines.reduce(0) { $0 + $1.quantity } }
    var total: Decimal { lines.reduce(0) { $0 + $1.total } }

    func add(_ product: Product, quantity: Int) {
        if let index = lines.firstIndex(where: { $0.id == product.id }) {
            lines[index].quantity += quantity
        } else {
            lines.append(CartLine(product: product, quantity: quantity))
        }
    }

    func clear() { lines = [] }
}

struct StoreTabs: View {
    @Environment(Cart.self) private var cart

    var body: some View {
        TabView {
            Tab("Shop", systemImage: "bag") { ShopView() }
            Tab("Cart", systemImage: "cart") { CartView() }.badge(cart.count)
        }
    }
}

struct ShopView: View {
    @State private var products: [Product] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                if !products.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        FeaturedCarousel(products: products.filter(\.featured))
                        ProductGrid(products: products)
                    }
                }
            }
            .navigationTitle("Shop")
            .navigationDestination(for: Product.self) { ProductView(product: $0) }
        }
        .task { products = (try? await Product.load()) ?? [] }
    }
}

struct FeaturedCarousel: View {
    let products: [Product]

    var body: some View {
        Text("Featured").font(.headline).padding(.horizontal, 16)
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 16) {
                ForEach(products) { product in
                    ProductCard(product: product, id: "featured-\(product.id)").frame(width: 260, height: 200)
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .frame(height: 200)
        .padding(.bottom, 24)
    }
}

struct ProductGrid: View {
    let products: [Product]

    var body: some View {
        Text("Everything").font(.headline).padding(.horizontal, 16)
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible())], spacing: 16) {
            ForEach(products) { product in
                ProductCard(product: product, id: "all-\(product.id)").frame(height: 230)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
    }
}

struct ProductCard: View {
    let product: Product
    let id: String

    var body: some View {
        NavigationLink(value: product) {
            VStack(alignment: .leading, spacing: 4) {
                Color.clear
                    .overlay { Image(product.image).resizable().scaledToFill() }
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                Text(product.name).font(.subheadline)
                Text(product.price.asPrice).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

struct ProductView: View {
    let product: Product
    @Environment(Cart.self) private var cart
    @Environment(\.dismiss) private var dismiss
    @State private var quantity = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Color.clear
                    .frame(height: 320)
                    .overlay { Image(product.image).resizable().scaledToFill() }
                    .clipped()
                    .padding(.horizontal, -16)
                    .padding(.bottom, 4)
                Text(product.name).font(.title).accessibilityIdentifier("productName")
                Text(product.price.asPrice).font(.title3).foregroundStyle(.secondary)
                Text(product.summary)
                Stepper("Quantity: \(quantity)", value: $quantity, in: 1...10).accessibilityIdentifier("quantity")
            }
            .padding(.horizontal, 16)
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                cart.add(product, quantity: quantity)
                dismiss()
            } label: {
                Text("Add to Cart").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .accessibilityIdentifier("addToCart")
        }
        .navigationTitle(product.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

struct CartView: View {
    @Environment(Cart.self) private var cart
    @State private var isOrdered = false

    var body: some View {
        NavigationStack {
            List {
                if cart.lines.isEmpty {
                    Text("Your cart is empty").accessibilityIdentifier("emptyCart")
                } else {
                    Section {
                        ForEach(cart.lines) { line in
                            CartRow(name: line.product.name, image: line.product.image, detail: "\(line.quantity) × \(line.product.price.asPrice)")
                                .accessibilityIdentifier("line-\(line.id)")
                        }
                    }
                    Section { LabeledContent("Total", value: cart.total.asPrice).accessibilityIdentifier("total") }
                    Section { Button("Check Out") { isOrdered = true }.accessibilityIdentifier("checkout") }
                }
            }
            .navigationTitle("Cart")
            .alert("Order Placed", isPresented: $isOrdered) {
                Button("OK") { cart.clear() }
            } message: {
                Text("This is a test app, so nothing was charged.")
            }
        }
    }
}

struct CartRow: View {
    let name: String
    let image: String
    let detail: String

    var body: some View {
        HStack(spacing: 16) {
            Image(image).resizable().frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading) {
                Text(name)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
