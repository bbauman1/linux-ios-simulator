import Testing
import Foundation
@_spi(Host) @testable import SwiftUI

@MainActor struct NamedPictureTests {
    @Test func colorsShapesAndPicturesWithANameAreElements() {
        let pixels = Image(pixels: PixelImage(width: 2, height: 2, rgba: Data(repeating: 255, count: 16)), scale: 1, label: nil).resizable().frame(width: 50, height: 50)
        let h = phone(ScrollView { VStack {
            Color.red.frame(width: 50, height: 50).accessibilityLabel("Red")
            Color.blue.frame(width: 50, height: 50).accessibilityIdentifier("blue")
            Color.green.accessibilityLabel("Green").accessibilityIdentifier("green").frame(width: 50, height: 50)
            Rectangle().frame(width: 50, height: 50).accessibilityLabel("Box")
            Image("photo").resizable().frame(width: 50, height: 50).accessibilityLabel("Photo").accessibilityIdentifier("photo")
            Image(decorative: "photo").resizable().frame(width: 50, height: 50).accessibilityIdentifier("decorative")
            Button {} label: { Color.orange.frame(width: 50, height: 50).accessibilityLabel("Pick orange") }
            Button {} label: { Image("photo").resizable().frame(width: 50, height: 50) }.accessibilityLabel("Open").accessibilityIdentifier("open")
            Color.clear.frame(width: 50, height: 50).accessibilityLabel("Clear")
            Color.pink.frame(width: 50, height: 50).accessibilityHidden(true).accessibilityLabel("Hidden")
            pixels.accessibilityLabel("Pixels").accessibilityIdentifier("pixels")
            Button {} label: { pixels.accessibilityLabel("Open pixels") }
        } })
        #expect(h.element(label: "Hidden") == nil && h.element(identifier: "decorative") == nil)
        #expect(h.element(label: "Pixels")?.role == "image" && h.element(label: "Red")?.role == "genericElement")
        #expect(h.element(label: "Pick orange")?.role == "button" && h.element(label: "Open pixels")?.role == "button")
        #expect(h.element(label: "Red")?.frame[2] == 50)
        for name in ["Red", "Green", "Box", "Photo", "Pick orange", "Open", "Clear"] { #expect(h.element(label: name) != nil, "\(name)") }
        for name in ["blue", "green", "photo", "open", "pixels"] { #expect(h.element(identifier: name) != nil, "\(name)") }
    }
}
