// The app around an extension for the share sheet, when it is run by itself: `tapsim run --target <extension>`. simbuild compiles this
// file into the extension. What follows after `--` is shared: web addresses, files, or text. Without any, it is a web address.
import FoundationAdditions
import UIKit
import UniformTypeIdentifiers

@main final class SimExtensionHost: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = SimSharingPage()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}

/// Stands for the app that shares something.
final class SimSharingPage: UIViewController {
    private let shared: [String] = {
        let given = CommandLine.arguments.dropFirst().filter { !$0.isEmpty }
        return given.isEmpty ? ["https://example.com/"] : Array(given)
    }()
    private let state = UILabel()
    private var isFirst = true

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let title = UILabel(), content = UILabel(), button = UIButton(type: .system)
        title.text = "Sharing"; title.font = .boldSystemFont(ofSize: 28)
        content.text = shared.joined(separator: "\n"); content.numberOfLines = 0; content.textAlignment = .center; content.textColor = .secondaryLabel
        state.numberOfLines = 0; state.textAlignment = .center; state.accessibilityIdentifier = "tapsim.sharing.state"
        button.setTitle("Share again", for: .normal)
        button.addTarget(self, action: #selector(share), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [title, content, button, state])
        stack.axis = .vertical; stack.spacing = 16; stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if isFirst { isFirst = false; share() }
    }

    @objc private func share() {
        state.text = ""
        let item = NSExtensionItem()
        item.attachments = shared.map(Self.provider)
        let context = NSExtensionContext(simulatorItems: [item], completed: { [weak self] _ in
            DispatchQueue.main.async { self?.end("The extension is done") }
        }, cancelled: { [weak self] error in
            let reason = "\(error)"
            DispatchQueue.main.async { self?.end("The extension cancelled: \(reason)") }
        })
        let about = Bundle.main.infoDictionary?["NSExtension"] as? [String: Any]
        let name = about?["NSExtensionPrincipalClass"] as? String
        let made: AnyObject?
        if let board = about?["NSExtensionMainStoryboard"] as? String {
            made = UIStoryboard(name: board, bundle: nil).instantiateInitialViewController()
        } else if let type = name.flatMap(NSClassFromString) as? UIViewController.Type {
            made = type.init(nibName: nil, bundle: nil)
        } else { made = (name.flatMap(NSClassFromString) as? NSObject.Type)?.init() }
        if let page = made as? UIViewController {
            _SIMExtension.contexts = [ObjectIdentifier(page): context]
            (page as? any NSExtensionRequestHandling)?.beginRequest(with: context)
            // Apple's own sheet for text draws a card over the app. Others fill a sheet.
            var type: AnyClass? = Swift.type(of: page), isCard = false
            while let t = type { if NSStringFromClass(t) == "Social.SLComposeServiceViewController" { isCard = true }; type = t.superclass() }
            page.modalPresentationStyle = isCard ? .overFullScreen : .pageSheet
            present(page, animated: true)
        } else if let action = made as? any NSExtensionRequestHandling {
            action.beginRequest(with: context)
        } else {
            state.text = "Info.plist names no class or storyboard that could be opened: \(name ?? "none")"
        }
    }

    private func end(_ text: String) {
        print("tapsim: \(text)")
        state.text = text
        if presentedViewController != nil { dismiss(animated: true) }
    }

    private static func provider(_ text: String) -> NSItemProvider {
        if FileManager.default.fileExists(atPath: text) { return NSItemProvider(contentsOf: URL(fileURLWithPath: text), contentType: nil) }
        if let url = URL(string: text), url.scheme != nil, !text.contains(" ") { return NSItemProvider(item: url, typeIdentifier: UTType.url.identifier) }
        return NSItemProvider(item: text, typeIdentifier: UTType.plainText.identifier)
    }
}
