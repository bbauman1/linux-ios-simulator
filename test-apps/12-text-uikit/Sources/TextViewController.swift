import UIKit

/// Fields with different keyboards, a password field, a growing text editor with a character count, and a bar above the keyboard.
/// Return moves to the next field.
final class TextViewController: UIViewController, UITextFieldDelegate, UITextViewDelegate {
    private let name = UITextField()
    private let email = UITextField()
    private let password = UITextField()
    private let amount = UITextField()
    private let editor = UITextView()
    private let count = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Text"
        view.backgroundColor = .systemBackground

        configure(name, placeholder: "Name", id: "name")
        name.autocapitalizationType = .words
        name.returnKeyType = .next
        name.clearButtonMode = .whileEditing
        configure(email, placeholder: "Email", id: "email")
        email.keyboardType = .emailAddress
        email.autocapitalizationType = .none
        email.returnKeyType = .next
        configure(password, placeholder: "Password", id: "password")
        password.isSecureTextEntry = true
        password.textContentType = .oneTimeCode  // keeps the system from offering to save or fill a password
        password.returnKeyType = .done
        configure(amount, placeholder: "Amount", id: "amount")
        amount.keyboardType = .decimalPad

        editor.font = .preferredFont(forTextStyle: .body)
        editor.text = "Edit this text."
        editor.autocorrectionType = .no
        editor.spellCheckingType = .no
        editor.inlinePredictionType = .no
        editor.isScrollEnabled = false
        editor.delegate = self
        editor.layer.borderWidth = 1
        editor.layer.borderColor = UIColor.systemGray4.cgColor
        editor.layer.cornerRadius = 8
        editor.accessibilityIdentifier = "editor"
        count.font = .preferredFont(forTextStyle: .footnote)
        count.textColor = .secondaryLabel
        count.accessibilityIdentifier = "count"
        textViewDidChange(editor)

        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        let done = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(endEditing))
        done.accessibilityIdentifier = "keyboard-done"
        bar.items = [UIBarButtonItem(systemItem: .flexibleSpace), done]
        amount.inputAccessoryView = bar
        editor.inputAccessoryView = bar

        let stack = UIStackView(arrangedSubviews: [name, email, password, amount, editor, count])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }

    private func configure(_ field: UITextField, placeholder: String, id: String) {
        field.placeholder = placeholder
        field.borderStyle = .roundedRect
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.inlinePredictionType = .no
        field.delegate = self
        field.accessibilityIdentifier = id
    }

    @objc private func endEditing() { view.endEditing(true) }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        switch textField {
        case name: email.becomeFirstResponder()
        case email: password.becomeFirstResponder()
        default: textField.resignFirstResponder()
        }
        return false
    }

    func textViewDidChange(_ textView: UITextView) { count.text = "\(textView.text.count) characters" }
}
