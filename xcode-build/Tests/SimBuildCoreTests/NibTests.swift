import Foundation
import Testing
@testable import SimBuildCore

private let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/Boards").path

@Suite struct NibTests {
    /// Launch screens with large pictures inside them
    @Test func readsStoryboardsWithPictures() {
        let picture = Data("<mutableData key=\"keyedArchiveRepresentation\">\n".utf8) + Data(repeating: 65, count: 11_000_000) + Data("</mutableData>".utf8)
        let tree = XMLTree.parse(XMLTree.withoutPictures(Data("<document><image>".utf8) + picture + Data("</image><a/></document>".utf8)))
        #expect(tree?.children.map(\.name) == ["image", "a"])
    }

    /// Compiles the contents of a XIB's view.
    private func view(_ xml: String, attributes: String = "") throws -> (NibValue, [Diagnostic]) {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).xib").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        try """
        <document type="com.apple.InterfaceBuilder3.CocoaTouch.XIB" version="3.0" targetRuntime="iOS.CocoaTouch">
        <objects><view id="top" \(attributes)><rect key="frame" x="0" y="0" width="100" height="50"/>\(xml)</view></objects></document>
        """.write(toFile: path, atomically: true, encoding: .utf8)
        let (output, warnings) = try NibCompiler.compile(path, moduleName: "App")
        return (try #require(output?["objects"]?[0]), warnings)
    }

    @Test func compilesAStoryboard() throws {
        let (output, warnings) = try NibCompiler.compile(fixtures + "/App/Base.lproj/Main.storyboard", moduleName: "Boards")
        #expect(warnings.isEmpty)
        let storyboard = try #require(output)
        #expect(storyboard["initial"] == .string("vcM-ai-n01"))
        #expect(storyboard["identifiers"]?["Details"] == .string("vcC-hi-l01"))

        let controller = try #require(storyboard["scenes"]?[0]?["objects"]?[0])
        #expect(controller["customClass"] == .string("CounterViewController"))
        #expect(controller["outlets"]?[0] == .object(["property": .string("countLabel"), "destination": .string("lbC-ou-n01")]))
        let view = try #require(controller["properties"]?["view"]?["object"])
        #expect(view["guides"]?["safeAreaLayoutGuide"] == .string("sfA-re-001"))
        #expect(view["constraints"]?[6]?["variations"]?[0] == .object(["heightClass": .string("compact"), "constant": .int(8)]))

        let stack = try #require(view["subviews"]?[0])
        #expect(stack["properties"]?["axis"] == .int(1))
        #expect(stack["properties"]?["alignment"] == .int(3))
        #expect(stack["arrangedSubviews"]?[0]?["properties"]?["text"]
            == .object(["string": .string("From a storyboard"), "key": .string("lbT-it-l01.text")]))
        let button = try #require(stack["arrangedSubviews"]?[2])
        #expect(button["actions"]?[0]?["events"] == .int(64))
        #expect(button["states"]?[0]?["title"]?["key"] == .string("btT-ap-001.normalTitle"))
        #expect(button["properties"]?["titleLabel.font"]?["font"]?["weight"] == .double(0.3))
        #expect(view["subviews"]?[2]?["constraints"]?[0]?["multiplier"] == .int(3))
    }

    @Test func controllersPlaceTheirBars() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).xib").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        try """
        <document type="com.apple.InterfaceBuilder3.CocoaTouch.XIB" version="3.0" targetRuntime="iOS.CocoaTouch"><objects><tabBarController id="top">
        <tabBar key="tabBar" contentMode="scaleToFill" id="bar"><rect key="frame" x="0.0" y="0.0" width="1000" height="1000"/><color key="tintColor" red="1" green="0" blue="0" alpha="1" colorSpace="custom" customColorSpace="sRGB"/></tabBar>
        </tabBarController></objects></document>
        """.write(toFile: path, atomically: true, encoding: .utf8)
        let bar = try #require(try NibCompiler.compile(path, moduleName: "App").0?["objects"]?[0]?["properties"]?["tabBar"]?["configure"]?["properties"])
        #expect(bar["frame"] == nil)
        #expect(bar["tintColor"] != nil)
    }

    @Test func compilesAXIB() throws {
        let (output, warnings) = try NibCompiler.compile(fixtures + "/App/Badge.xib", moduleName: "Boards")
        #expect(warnings.isEmpty)
        #expect(output?["placeholders"]?["-1"]?["kind"] == .string("owner"))
        #expect(output?["placeholders"]?["-1"]?["outlets"]?[0]?["destination"] == .string("lbB-ad-g01"))
    }

    @Test func usesTheTargetsModule() throws {
        let own = try view("", attributes: #"customClass="Card" customModule="Old" customModuleProvider="target""#).0
        #expect(own["customModule"] == .string("App"))
        #expect(try view("", attributes: #"customClass="Card" customModule="Kit""#).0["customModule"] == .string("Kit"))
    }

    @Test func readsVariationsAndConstraints() throws {
        let (view, warnings) = try view("""
        <constraints>
          <constraint firstAttribute="width" secondItem="top" secondAttribute="height" multiplier="16:9" priority="750" id="a"/>
          <constraint firstAttribute="width" relation="lessThanOrEqual" constant="20" id="b"/>
          <constraint firstAttribute="height" constant="20" placeholder="YES" id="c"/>
        </constraints>
        <variation key="default"><mask key="constraints"><exclude reference="b"/></mask></variation>
        <variation key="heightClass=regular-widthClass=compact"><mask key="constraints"><include reference="b"/></mask></variation>
        """)
        #expect(warnings.isEmpty)
        #expect(view["constraints"]?[0]?["multiplier"] == .double(16.0 / 9))
        #expect(view["constraints"]?[1]?["relation"] == .int(-1))
        #expect(view["constraints"]?[2] == nil)
        #expect(view["variations"] == .array([
            .object(["removeConstraints": .array([.string("b")])]),
            .object(["heightClass": .string("regular"), "widthClass": .string("compact"), "addConstraints": .array([.string("b")])]),
        ]))
    }

    @Test func readsInsetFrames() throws {
        let (view, warnings) = try view("""
        <subviews><view id="o"><rect key="frame" x="0" y="0" width="300" height="200"/><subviews>
          <view id="a" fixedFrame="YES" translatesAutoresizingMaskIntoConstraints="NO"><frame key="frameInset" minX="20" minY="10" width="30" height="40"/></view>
          <view id="b"><frame key="frameInset" minX="20" maxX="30" maxY="5" height="40"/></view>
          <view id="c" translatesAutoresizingMaskIntoConstraints="NO"><rect key="frame" x="0" y="0" width="30" height="20"/><autoresizingMask key="autoresizingMask"/></view>
        </subviews></view></subviews>
        """)
        #expect(warnings.isEmpty)
        let inner = view["subviews"]?[0]
        #expect(inner?["subviews"]?[0]?["properties"]?["frame"]?["rect"] == .array([.number(20), .number(10), .number(30), .number(40)]))
        #expect(inner?["subviews"]?[0]?["properties"]?["translatesAutoresizingMaskIntoConstraints"] == nil)
        #expect(inner?["subviews"]?[1]?["properties"]?["frame"]?["rect"] == .array([.number(20), .number(155), .number(250), .number(40)]))
        // Newer Xcode versions leave out fixedFrame, and then the mask tells.
        #expect(inner?["subviews"]?[2]?["properties"]?["translatesAutoresizingMaskIntoConstraints"] == nil)
    }

    @Test func readsDates() throws {
        let (view, warnings) = try view("""
        <subviews><datePicker id="a" datePickerMode="date" useCurrentDate="YES"><rect key="frame" x="0" y="0" width="30" height="20"/>
          <date key="minimumDate" timeIntervalSinceReferenceDate="86400"/><locale key="locale" localeIdentifier="de_DE"/></datePicker></subviews>
        """)
        #expect(warnings.isEmpty)
        #expect(view["subviews"]?[0]?["properties"]?["minimumDate"] == .object(["date": .number(86400)]))
        #expect(view["subviews"]?[0]?["properties"]?["locale"] == .object(["locale": .string("de_DE")]))
    }

    @Test func readsTitleAttributesAndViewsOfOtherFrameworks() throws {
        let (view, warnings) = try view("""
        <subviews>
          <navigationBar id="a"><rect key="frame" x="0" y="0" width="30" height="20"/>
            <textAttributes key="titleTextAttributes"><color key="textColor" white="1" alpha="1" colorSpace="calibratedWhite"/></textAttributes>
            <navigationBarAppearance key="standardAppearance"><color key="backgroundColor" systemColor="systemGray4Color"/></navigationBarAppearance></navigationBar>
          <mtkView id="b" colorPixelFormat="BGRA8Unorm" depthStencilPixelFormat="Depth32Float"><rect key="frame" x="0" y="0" width="30" height="20"/></mtkView>
          <arscnView id="c"><rect key="frame" x="0" y="0" width="30" height="20"/></arscnView>
        </subviews>
        """)
        #expect(warnings.isEmpty)
        #expect(view["subviews"]?[0]?["properties"]?["titleTextAttributes"]?["textAttributes"]?["foregroundColor"]?["color"] != nil)
        let look = view["subviews"]?[0]?["properties"]?["standardAppearance"]?["object"]
        #expect(look?["class"] == .string("UINavigationBarAppearance") && look?["properties"]?["backgroundColor"] != nil)
        #expect(view["subviews"]?[1]?["class"] == .string("MTKView") && view["subviews"]?[1]?["properties"]?["depthStencilPixelFormat"] == .int(252))
        #expect(view["subviews"]?[2]?["class"] == .string("ARSCNView"))
    }

    @Test func readsBlursAndVibrancy() throws {
        let (view, warnings) = try view("""
        <subviews>
          <visualEffectView id="a"><rect key="frame" x="0" y="0" width="30" height="20"/><blurEffect style="systemThinMaterialDark"/></visualEffectView>
          <visualEffectView id="b"><rect key="frame" x="0" y="0" width="30" height="20"/><vibrancyEffect style="separator"><blurEffect style="light"/></vibrancyEffect></visualEffectView>
        </subviews>
        """)
        #expect(warnings.isEmpty)
        #expect(view["subviews"]?[0]?["create"] == .object(["blurEffectStyle": .int(17)]))
        #expect(view["subviews"]?[1]?["create"] == .object(["blurEffectStyle": .int(1), "vibrancyEffectStyle": .int(7)]))
    }

    @Test func saysWhatIsNotSupported() throws {
        let warnings = try view(#"<subviews><holographicView id="x"><rect key="frame" x="0" y="0" width="1" height="1"/></holographicView></subviews>"#).1
        #expect(warnings.map(\.message) == ["<holographicView> is not supported; using UIView"])
    }

    /// A window with a controller from before storyboards, and both ways of writing lists
    @Test func readsArchivesFromBeforeXcode5() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("old-\(UUID().uuidString).xib").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <archive type="com.apple.InterfaceBuilder3.CocoaTouch.XIB" version="7.10"><data>
          <array class="NSMutableArray" key="IBDocument.RootObjects" id="100">
            <object class="IBProxyObject" id="101"><string key="IBProxiedObjectIdentifier">IBFilesOwner</string></object>
            <object class="IBUIWindow" id="102">
              <nil key="NSNextResponder"/><int key="NSvFlags">292</int>
              <object class="NSMutableArray" key="NSSubviews"><bool key="EncodedWithXMLCoder">YES</bool>
                <object class="IBUIButton" id="103">
                  <reference key="NSNextResponder" ref="102"/><int key="NSvFlags">-2147483356</int><string key="NSFrame">{{20, 30}, {72, 37}}</string>
                  <int key="IBUIButtonType">1</int><string key="IBUINormalTitle">Go</string>
                  <object class="NSColor" key="IBUINormalTitleColor"><int key="NSColorSpace">1</int><bytes key="NSRGB">MSAwLjUgMAA</bytes></object>
                </object>
                <object class="IBUILabel" id="104">
                  <string key="NSFrameSize">{100, 21}</string><string key="IBUIText">Hello</string><int key="IBUITextAlignment">1</int>
                  <object class="IBUIFontDescription" key="IBUIFontDescription"><int key="type">2</int><double key="pointSize">17</double></object>
                </object>
              </object>
              <string key="NSFrameSize">{320, 480}</string><bool key="IBUIResizesToFullScreen">YES</bool>
            </object>
            <object class="IBUIViewController" id="105"><string key="IBUINibName">First</string></object>
            <object class="IBUITableViewCell" id="106">
              <array class="NSMutableArray" key="NSSubviews">
                <object class="IBUIView" id="107"><array class="NSMutableArray" key="NSSubviews"><object class="IBUILabel" id="108"><int key="IBUITag">2</int></object></array></object>
              </array>
              <reference key="IBUIContentView" ref="107"/>
            </object>
          </array>
          <object class="IBObjectContainer" key="IBDocument.Objects">
            <array class="NSMutableArray" key="connectionRecords">
              <object class="IBConnectionRecord">
                <object class="IBCocoaTouchOutletConnection" key="connection">
                  <string key="label">window</string><reference key="source" ref="101"/><reference key="destination" ref="102"/></object>
                <int key="connectionID">30</int></object>
              <object class="IBConnectionRecord">
                <object class="IBCocoaTouchEventConnection" key="connection">
                  <string key="label">go:</string><reference key="source" ref="103"/><reference key="destination" ref="101"/><int key="IBEventType">7</int></object>
                <int key="connectionID">31</int></object>
            </array>
            <object class="IBMutableOrderedSet" key="objectRecords"><array key="orderedObjects">
              <object class="IBObjectRecord"><int key="objectID">-1</int><reference key="object" ref="101"/></object>
              <object class="IBObjectRecord"><int key="objectID">2</int><reference key="object" ref="102"/></object>
              <object class="IBObjectRecord"><int key="objectID">3</int><reference key="object" ref="103"/></object>
              <object class="IBObjectRecord"><int key="objectID">5</int><reference key="object" ref="105"/></object>
            </array></object>
            <dictionary class="NSMutableDictionary" key="flattenedProperties"><string key="5.CustomClassName">FirstController</string></dictionary>
          </object>
        </data></archive>
        """.write(toFile: path, atomically: true, encoding: .utf8)
        let (output, warnings) = try NibCompiler.compile(path, moduleName: "App")
        let nib = try #require(output)
        #expect(warnings.isEmpty)
        #expect(nib["placeholders"]?["-1"]?["outlets"]?[0]?["destination"] == .string("2"))
        let window = nib["objects"]?[0]
        #expect(window?["class"] == .string("UIWindow") && window?["create"]?["resizesToFullScreen"] == .int(1))
        let button = window?["subviews"]?[0]
        #expect(button?["properties"]?["hidden"] == .bool(true) && button?["create"]?["buttonType"] == .int(1))
        #expect(button?["actions"]?[0]?["events"] == .int(64) && button?["actions"]?[0]?["selector"] == .string("go:"))
        #expect(window?["subviews"]?[1]?["properties"]?["textAlignment"] == .int(1))
        #expect(window?["subviews"]?[1]?["properties"]?["frame"] == .object(["rect": .array([.number(0), .number(0), .number(100), .number(21)])]))
        let controller = nib["objects"]?[1]
        #expect(controller?["customClass"] == .string("FirstController") && controller?["create"]?["nibName"] == .string("First"))
        let cell = nib["objects"]?[2]  // its content view isn't there twice
        #expect(cell?["properties"]?["contentView"]?["configure"]?["subviews"]?[0]?["properties"]?["tag"] == .int(2) && cell?["subviews"] == nil)
    }
}
