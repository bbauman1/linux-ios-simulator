#!/bin/bash
# Makes the folder of a new app with an Xcode project, for `tapsim new`. The project takes in whatever files its folders hold.
# usage: scripts/new-app.sh <name> [--uikit]
set -euo pipefail
name= kind=swiftui
for word; do
  case $word in
    --uikit) kind=uikit ;; --swiftui) ;;
    -*) echo "new doesn't take $word. It takes a name, and --uikit"; exit 1 ;;
    *) [ ! "$name" ] || { echo "Give the app one name, without spaces, such as TripPlanner"; exit 1; }; name=$word ;;
  esac
done
[[ $name =~ ^[A-Za-z][A-Za-z0-9]*$ ]] || { echo "Give the app a name of letters and digits, such as: ${SIMVIEW_NAME:-tapsim} new TripPlanner"; exit 1; }
[ ! -e "$name" ] || { echo "There is a $name here already"; exit 1; }
mkdir -p "$name/$name.xcodeproj" "$name/$name/Assets.xcassets/"{AppIcon.appiconset,AccentColor.colorset} "$name/${name}Tests"
cd "$name"
info='"info" : { "author" : "xcode", "version" : 1 }'
echo "{ $info }" > "$name/Assets.xcassets/Contents.json"
echo "{ \"images\" : [ { \"idiom\" : \"universal\", \"platform\" : \"ios\", \"size\" : \"1024x1024\" } ], $info }" > "$name/Assets.xcassets/AppIcon.appiconset/Contents.json"
echo "{ \"colors\" : [ { \"idiom\" : \"universal\" } ], $info }" > "$name/Assets.xcassets/AccentColor.colorset/Contents.json"
printf '%s\n' .DS_Store xcuserdata/ .build/ DerivedData/ > .gitignore

if [ $kind = swiftui ]; then
  cat > "$name/${name}App.swift" <<SWIFT
import SwiftUI

@main
struct ${name}App: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
SWIFT
  cat > "$name/ContentView.swift" <<SWIFT
import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text(greeting(count))
                    .font(.title2)
                Button("Tap me") { count += 1 }
                    .buttonStyle(.borderedProminent)
            }
            .navigationTitle("$name")
        }
    }
}
SWIFT
else
  cat > "$name/AppDelegate.swift" <<SWIFT
import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        window = UIWindow(windowScene: scene)
        window?.rootViewController = UINavigationController(rootViewController: ViewController())
        window?.makeKeyAndVisible()
    }
}
SWIFT
  cat > "$name/ViewController.swift" <<SWIFT
import UIKit

class ViewController: UIViewController {
    private var count = 0
    private let label = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "$name"
        view.backgroundColor = .systemBackground
        label.font = .preferredFont(forTextStyle: .title2)
        label.text = greeting(count)
        let button = UIButton(configuration: .borderedProminent(), primaryAction: UIAction(title: "Tap me") { [weak self] _ in
            guard let self else { return }
            count += 1
            label.text = greeting(count)
        })
        let stack = UIStackView(arrangedSubviews: [label, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
}
SWIFT
fi
cat > "$name/Greeting.swift" <<'SWIFT'
func greeting(_ count: Int) -> String {
    count == 0 ? "Hello, world!" : "Taps: \(count)"
}
SWIFT
cat > "${name}Tests/${name}Tests.swift" <<SWIFT
import Testing
@testable import $name

@Test func greetingCounts() {
    #expect(greeting(0) == "Hello, world!")
    #expect(greeting(2) == "Taps: 2")
}
SWIFT

# The project's objects have made-up ids: one letter for the kind, and a number.
id() { printf 'A0000000000000000000%04d' "$1"; }
app_settings="ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon; ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor; CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 1; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES; INFOPLIST_KEY_UILaunchScreen_Generation = YES; INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = \"UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight\"; INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = \"UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight\"; LD_RUNPATH_SEARCH_PATHS = (\"\$(inherited)\", \"@executable_path/Frameworks\"); MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = com.example.$name; PRODUCT_NAME = \"\$(TARGET_NAME)\"; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = \"1,2\";"
test_settings="BUNDLE_LOADER = \"\$(TEST_HOST)\"; CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 1; GENERATE_INFOPLIST_FILE = YES; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = com.example.${name}Tests; PRODUCT_NAME = \"\$(TARGET_NAME)\"; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = \"1,2\"; TEST_HOST = \"\$(BUILT_PRODUCTS_DIR)/$name.app/$name\";"
project_settings="ALWAYS_SEARCH_USER_PATHS = NO; CLANG_ENABLE_MODULES = YES; CLANG_ENABLE_OBJC_ARC = YES; ENABLE_USER_SCRIPT_SANDBOXING = YES; IPHONEOS_DEPLOYMENT_TARGET = 18.0; SDKROOT = iphoneos;"
debug="DEBUG_INFORMATION_FORMAT = dwarf; ENABLE_TESTABILITY = YES; GCC_OPTIMIZATION_LEVEL = 0; ONLY_ACTIVE_ARCH = YES; SWIFT_ACTIVE_COMPILATION_CONDITIONS = \"DEBUG \$(inherited)\"; SWIFT_OPTIMIZATION_LEVEL = \"-Onone\";"
release="DEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\"; SWIFT_COMPILATION_MODE = wholemodule; VALIDATE_PRODUCT = YES;"
configurations() {  # first id, debug settings, release settings
  echo "		$(id "$1") = {isa = XCBuildConfiguration; buildSettings = {$2}; name = Debug; };"
  echo "		$(id $(($1 + 1))) = {isa = XCBuildConfiguration; buildSettings = {$3}; name = Release; };"
  echo "		$(id $(($1 + 2))) = {isa = XCConfigurationList; buildConfigurations = ($(id "$1"), $(id $(($1 + 1)))); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };"
}
target() {  # first id, name, its folder, product, product type, configurations, dependencies
  for phase in Sources:0 Frameworks:1 Resources:2; do
    echo "		$(id $(($1 + 1 + ${phase#*:}))) = {isa = PBX${phase%:*}BuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; };"
  done
  echo "		$(id "$1") = {isa = PBXNativeTarget; buildConfigurationList = $(id "$6"); buildPhases = ($(id $(($1 + 1))), $(id $(($1 + 2))), $(id $(($1 + 3)))); buildRules = (); dependencies = ($7); fileSystemSynchronizedGroups = ($(id "$3")); name = $2; packageProductDependencies = (); productName = $2; productReference = $(id "$4"); productType = \"com.apple.product-type.$5\"; };"
}
cat > "$name.xcodeproj/project.pbxproj" <<PROJECT
// !\$*UTF8*\$!
{
	archiveVersion = 1;
	classes = {};
	objectVersion = 77;
	objects = {
		$(id 1) = {isa = PBXProject; attributes = {BuildIndependentTargetsInParallel = 1; LastSwiftUpdateCheck = 1600; LastUpgradeCheck = 1600; TargetAttributes = {$(id 30) = {TestTargetID = $(id 20); }; }; }; buildConfigurationList = $(id 42); developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base); mainGroup = $(id 2); minimizedProjectReferenceProxies = 1; preferredProjectObjectVersion = 77; productRefGroup = $(id 3); projectDirPath = ""; projectRoot = ""; targets = ($(id 20), $(id 30)); };
		$(id 2) = {isa = PBXGroup; children = ($(id 4), $(id 5), $(id 3)); sourceTree = "<group>"; };
		$(id 3) = {isa = PBXGroup; children = ($(id 6), $(id 7)); name = Products; sourceTree = "<group>"; };
		$(id 4) = {isa = PBXFileSystemSynchronizedRootGroup; path = $name; sourceTree = "<group>"; };
		$(id 5) = {isa = PBXFileSystemSynchronizedRootGroup; path = ${name}Tests; sourceTree = "<group>"; };
		$(id 6) = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = $name.app; sourceTree = BUILT_PRODUCTS_DIR; };
		$(id 7) = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = ${name}Tests.xctest; sourceTree = BUILT_PRODUCTS_DIR; };
		$(id 8) = {isa = PBXContainerItemProxy; containerPortal = $(id 1); proxyType = 1; remoteGlobalIDString = $(id 20); remoteInfo = $name; };
		$(id 9) = {isa = PBXTargetDependency; target = $(id 20); targetProxy = $(id 8); };
$(target 20 "$name" 4 6 application 52 "")
$(target 30 "${name}Tests" 5 7 bundle.unit-test 62 "$(id 9)")
$(configurations 40 "$project_settings $debug" "$project_settings $release")
$(configurations 50 "$app_settings" "$app_settings")
$(configurations 60 "$test_settings" "$test_settings")
	};
	rootObject = $(id 1);
}
PROJECT
me=${SIMVIEW_NAME:-tapsim}
[[ $me != ./* ]] || me=$(realpath --relative-to=.. "$(dirname "$0")/../tapsim" 2> /dev/null || echo "$me")
[[ $me = */* || $me != tapsim || ${SIMVIEW_NAME:-} != ./* ]] || me=./tapsim
cat <<TEXT
Made $name/ with an Xcode project. New files in $name/$name/ belong to the app by themselves. Next:
  $me run $name --background
  $me screenshot
  $me test $name
TEXT
