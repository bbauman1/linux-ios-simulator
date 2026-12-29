import SwiftUI

@main
struct TextApp: App {
    var body: some Scene {
        WindowGroup { TextPage() }
    }
}

/// Fields with different keyboards, a password field, a growing text editor with a character count, and a bar above the keyboard.
/// Return moves to the next field.
struct TextPage: View {
    enum Field { case name, email, password, amount, editor }

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var amount = ""
    @State private var text = "Edit this text."
    @FocusState private var focus: Field?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Name", text: $name)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.next)
                    .focused($focus, equals: .name)
                    .onSubmit { focus = .email }
                    .accessibilityIdentifier("name")
                TextField("Email", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .submitLabel(.next)
                    .focused($focus, equals: .email)
                    .onSubmit { focus = .password }
                    .accessibilityIdentifier("email")
                SecureField("Password", text: $password)
                    .textContentType(.oneTimeCode)  // keeps the system from offering to save or fill a password
                    .submitLabel(.done)
                    .focused($focus, equals: .password)
                    .accessibilityIdentifier("password")
                TextField("Amount", text: $amount)
                    .keyboardType(.decimalPad)
                    .focused($focus, equals: .amount)
                    .accessibilityIdentifier("amount")
                TextField("Notes", text: $text, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(8)
                    .overlay { RoundedRectangle(cornerRadius: 8).stroke(Color(.systemGray4)) }
                    .focused($focus, equals: .editor)
                    .accessibilityIdentifier("editor")
                Text("\(text.count) characters")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("count")
                Spacer()
            }
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()
            .padding(16)
            .navigationTitle("Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    if focus == .amount || focus == .editor {
                        Spacer()
                        Button("Done") { focus = nil }.accessibilityIdentifier("keyboard-done")
                    }
                }
            }
        }
    }
}
