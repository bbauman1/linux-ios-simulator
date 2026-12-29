import UIKit

/// Scroll view with a full-width image, wrapping text, a stepper and a button pinned above the safe area.
final class ProductViewController: UIViewController {
    private let product: Product
    private let cart: Cart
    private let stepper = UIStepper()
    private let quantity = UILabel()

    init(product: Product, cart: Cart) {
        self.product = product
        self.cart = cart
        super.init(nibName: nil, bundle: nil)
        hidesBottomBarWhenPushed = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = product.name
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemBackground

        let image = UIImageView(image: UIImage(named: product.image))
        image.contentMode = .scaleAspectFill
        image.clipsToBounds = true
        let name = UILabel()
        name.text = product.name
        name.font = .preferredFont(forTextStyle: .title1)
        name.accessibilityIdentifier = "productName"
        let price = UILabel()
        price.text = product.price.asPrice
        price.font = .preferredFont(forTextStyle: .title3)
        price.textColor = .secondaryLabel
        let summary = UILabel()
        summary.text = product.summary
        summary.numberOfLines = 0
        summary.font = .preferredFont(forTextStyle: .body)

        stepper.minimumValue = 1
        stepper.maximumValue = 10
        stepper.accessibilityIdentifier = "quantity"
        stepper.addTarget(self, action: #selector(quantityChanged), for: .valueChanged)
        quantity.accessibilityIdentifier = "quantityLabel"
        quantityChanged()
        let quantityRow = UIStackView(arrangedSubviews: [quantity, stepper])
        quantityRow.distribution = .equalSpacing

        let text = UIStackView(arrangedSubviews: [name, price, summary, quantityRow])
        text.axis = .vertical
        text.spacing = 12
        let scroll = UIScrollView()
        scroll.contentInsetAdjustmentBehavior = .always
        scroll.addSubview(image)
        scroll.addSubview(text)

        var configuration = UIButton.Configuration.borderedProminent()
        configuration.title = "Add to Cart"
        configuration.buttonSize = .large
        let button = UIButton(configuration: configuration)
        button.accessibilityIdentifier = "addToCart"
        button.addTarget(self, action: #selector(addToCart), for: .touchUpInside)

        for subview in [scroll, button] { view.addSubview(subview) }
        for subview in [scroll, button, image, text] { subview.translatesAutoresizingMaskIntoConstraints = false }
        let content = scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            button.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            button.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),
            scroll.topAnchor.constraint(equalTo: view.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: button.topAnchor, constant: -8),
            image.topAnchor.constraint(equalTo: content.topAnchor),
            image.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            image.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            image.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            image.heightAnchor.constraint(equalToConstant: 320),
            text.topAnchor.constraint(equalTo: image.bottomAnchor, constant: 16),
            text.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 16),
            text.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -16),
            text.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),
        ])
    }

    @objc private func quantityChanged() { quantity.text = "Quantity: \(Int(stepper.value))" }

    @objc private func addToCart() {
        cart.add(product, quantity: Int(stepper.value))
        navigationController?.popViewController(animated: true)
    }
}
