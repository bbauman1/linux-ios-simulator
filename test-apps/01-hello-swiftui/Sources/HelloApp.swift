import SwiftUI

@main
struct HelloApp: App {
    var body: some Scene {
        WindowGroup { HelloView() }
    }
}

/// The same screen as HelloUIKit: one square, two texts and a button that counts taps.
struct HelloView: View {
    @State private var count = 0
    private let blue = Color(red: 0.20, green: 0.40, blue: 0.90)

    var body: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 24, style: .circular)
                .fill(blue)
                .frame(width: 120, height: 120)
                .accessibilityElement()
                .accessibilityLabel("Blue square")
                .accessibilityIdentifier("square")
            Text("Hello, world")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.black)
                .frame(height: 41)
                .padding(.top, 32)
                .accessibilityIdentifier("title")
            Text(count == 1 ? "Tapped 1 time" : "Tapped \(count) times")
                .font(.system(size: 17))
                .foregroundStyle(Color(white: 0.4))
                .frame(height: 21)
                .padding(.top, 12)
                .accessibilityIdentifier("count")
            Button {
                count += 1
            } label: {
                Text("Tap me")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 200, height: 50)
                    .background(blue, in: RoundedRectangle(cornerRadius: 12, style: .circular))
            }
            .buttonStyle(.plain)
            .padding(.top, 32)
            .accessibilityIdentifier("tapButton")
            Spacer(minLength: 0)
        }
        .padding(.top, 200)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.white)
        .ignoresSafeArea()
    }
}
