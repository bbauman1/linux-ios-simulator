import SwiftUI
import UIKit

/// A UIKit view as it is, without any size of its own.
private struct Wrapped: UIViewRepresentable {
    let view: UIView
    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ view: UIView, context: Context) {}
}

@MainActor
private enum Samples {
    static let all: [(String, UIView)] = [
        ("view", UIView()),
        ("spinner", UIActivityIndicatorView(style: .medium)),
        ("spinner-large", UIActivityIndicatorView(style: .large)),
        ("label", { let v = UILabel(); v.text = "Some text"; return v }()),
        ("button", { let v = UIButton(type: .system); v.setTitle("Press", for: .normal); return v }()),
        ("button-filled", UIButton(configuration: { var c = UIButton.Configuration.filled(); c.title = "Press"; return c }())),
        ("switch", UISwitch()),
        ("slider", UISlider()),
        ("progress", UIProgressView(progressViewStyle: .default)),
        ("stepper", UIStepper()),
        ("segments", UISegmentedControl(items: ["One", "Two"])),
        ("pages", { let v = UIPageControl(); v.numberOfPages = 3; return v }()),
        ("field", { let v = UITextField(); v.placeholder = "Name"; v.borderStyle = .roundedRect; return v }()),
        ("text", { let v = UITextView(); v.text = "Words"; return v }()),
        ("image", UIImageView(image: UIImage(systemName: "star"))),
        ("image-empty", UIImageView()),
        ("date", { let v = UIDatePicker(); v.preferredDatePickerStyle = .compact; v.datePickerMode = .time; v.date = Date(timeIntervalSince1970: 0); return v }()),
        ("search", UISearchBar()),
    ]
    static func facts(_ v: UIView) -> String {
        let s = v.intrinsicContentSize
        return "own \(short(s)) hug \(Int(v.contentHuggingPriority(for: .horizontal).rawValue)) \(Int(v.contentHuggingPriority(for: .vertical).rawValue)) press \(Int(v.contentCompressionResistancePriority(for: .horizontal).rawValue)) \(Int(v.contentCompressionResistancePriority(for: .vertical).rawValue))"
    }
}

/// How large wrapped UIKit views are when 120 x 60 points are offered, and with no offer, beside what UIKit says about them.
struct WrappedPage: View {
    @State private var sizes: [String: String] = [:]
    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Samples.all, id: \.0) { name, view in
                Wrapped(view: view)
                    .onGeometryChange(for: String.self) { short($0.size) } action: { sizes[name] = $0 }
                    .frame(width: 120, height: 60)
            }
            .opacity(0.02)
            VStack(alignment: .leading, spacing: 3) {
                ForEach(Samples.all, id: \.0) { name, view in
                    Text("\(name): \(sizes[name] ?? "none")").font(.system(size: 12))
                    Text(Samples.facts(view)).font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }
            .padding(.leading, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
