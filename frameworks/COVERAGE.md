# How much of iOS is here

Apple's documentation lists 262 frameworks and technologies for iOS (iOS 27, December 2026). This is where each one stands on Linux.
What exactly works in a framework, and what doesn't, is in the table of [README.md](README.md).

| | How many | What it means |
| --- | --- | --- |
| Works | 25 | Most of it does what it does on iOS |
| Partly | 91 | The parts that apps use most do real work, other parts are missing or do nothing |
| Needs a device or Apple's servers | 86 | Apps build and run, and are told that the feature isn't available, as far as we know in the way iOS says it. Some can be given made-up answers with settings |
| Only builds | 51 | The names are there so that apps compile. Calls do nothing or fail. Real behavior is possible for many of them |
| Missing | 0 | An app that imports it doesn't build |
| No code to import | 9 | File formats, settings, or left out on purpose |

**Names here** counts the public names in Apple's documentation, without those marked as deprecated, that a program can also use here:
109,114 of 144,024 (76%), leaving out Matter, whose 16,083 names would hide everything else. It says whether code compiles, not whether it works.
The real share is higher: Apple's pages for shared frameworks such as Accelerate, Core Audio, Core Services and Security also list names that only exist on the Mac, and a name
that is written differently here counts as missing.
SwiftUI is counted more closely: `swiftui/scripts/coverage.py` reads which platforms each name exists on, and leaves out 1,257 names that aren't on iOS.

## Works
| Framework | Names here |
| --- | --- |
| Apple CryptoKit | 619 of 667 |
| Background Tasks | 48 of 56 |
| Combine | 896 of 965 |
| Compression | 63 of 65 |
| Core MIDI | 730 of 869 |
| Core Transferable | 46 of 56 |
| Darwin Notify |  |
| Dispatch | 196 of 303 |
| Distributed |  |
| GameplayKit | 440 of 449 |
| IOSurface | 161 of 172 |
| Observation |  |
| RegexBuilder |  |
| simd | 684 of 1,123 |
| Spatial | 747 of 932 |
| Swift |  |
| Swift Charts | 254 of 464 |
| SwiftData | 321 of 456 |
| Symbols | 113 of 114 |
| Synchronization |  |
| System | 319 of 390 |
| Tabular Data | 442 of 595 |
| TipKit | 125 of 185 |
| Uniform Type Identifiers | 153 of 195 |
| User Notifications | 201 of 245 |

## Partly
| Framework | Names here |
| --- | --- |
| Accelerate | 1,959 of 6,031 |
| Accessibility | 250 of 256 |
| ActivityKit | 87 of 97 |
| AlarmKit | 99 of 111 |
| App Intents | 1,848 of 2,406 |
| Apple Archive | 230 of 237 |
| Audio Toolbox | 2,581 of 3,193 |
| Audio Unit |  |
| Authentication Services | 1,207 of 1,269 |
| AVFAudio | 1,318 of 1,408 |
| AVFoundation | 4,204 of 4,685 |
| AVKit | 495 of 523 |
| CallKit | 148 of 262 |
| CFNetwork | 284 of 300 |
| CloudKit | 752 of 854 |
| Contacts | 651 of 667 |
| Contacts UI | 37 of 47 |
| Core Animation | 514 of 621 |
| Core Audio | 8 of 752 |
| Core Audio Types | 498 of 580 |
| Core Data | 911 of 1,009 |
| Core Foundation | 1,519 of 2,343 |
| Core Graphics | 887 of 1,542 |
| Core Image | 1,750 of 1,832 |
| Core Location | 329 of 341 |
| Core Location UI | 26 of 26 |
| Core Media | 1,647 of 2,149 |
| Core ML | 506 of 646 |
| Core Spotlight | 623 of 759 |
| Core Text | 1,736 of 2,200 |
| Core Video | 838 of 864 |
| Developer Tools Support | 11 of 69 |
| EventKit | 362 of 385 |
| EventKit UI | 49 of 49 |
| File Provider | 432 of 440 |
| Foundation | 6,665 of 11,450 |
| Foundation Models | 618 of 691 |
| Game Controller | 903 of 945 |
| GameKit | 529 of 550 |
| GeoToolbox | 15 of 19 |
| GLKit | 263 of 341 |
| HealthKit | 1,847 of 1,948 |
| Image I/O | 863 of 869 |
| JavaScriptCore | 131 of 347 |
| Link Presentation | 4 of 54 |
| Local Authentication | 189 of 214 |
| MapKit | 965 of 1,100 |
| Media Accessibility | 82 of 85 |
| Media Player | 505 of 531 |
| Message UI | 45 of 78 |
| Messages | 142 of 144 |
| Metal | 3,458 of 3,499 |
| Metal Performance Shaders | 2,278 of 2,831 |
| Metal Performance Shaders Graph | 796 of 796 |
| MetalKit | 110 of 114 |
| Model I/O | 862 of 870 |
| Multipeer Connectivity |  |
| MusicKit | 763 of 880 |
| Natural Language | 284 of 288 |
| Network | 1,069 of 1,749 |
| Objective-C Runtime | 0 of 545 |
| os | 0 of 176 |
| OSLog | 0 of 87 |
| PassKit (Apple Pay and Wallet) | 939 of 977 |
| PDFKit | 523 of 535 |
| PencilKit | 212 of 322 |
| PhotoKit |  |
| Quick Look | 28 of 101 |
| Quick Look Thumbnailing | 58 of 63 |
| RealityKit | 4,639 of 5,573 |
| Safari Services | 45 of 165 |
| SceneKit |  |
| Security | 1,373 of 4,609 |
| SiriKit (Intents) | 2,277 of 2,366 |
| Social | 53 of 55 |
| Sound Analysis | 56 of 56 |
| Speech | 341 of 370 |
| SpriteKit | 621 of 948 |
| StoreKit | 921 of 1,051 |
| StoreKit Test | 236 of 239 |
| SwiftUI | 5,325 of 5,410 |
| System Configuration | 528 of 558 |
| Translation | 52 of 67 |
| UIKit | 7,053 of 10,120 |
| Video Toolbox | 724 of 756 |
| Vision | 1,600 of 1,668 |
| Watch Connectivity | 82 of 102 |
| WeatherKit | 411 of 421 |
| WebKit | 452 of 1,136 |
| WidgetKit | 207 of 260 |
| WorkoutKit | 146 of 146 |

## Needs a device or Apple's servers
| Framework | Names here |
| --- | --- |
| Accessory Live Activities | 27 of 31 |
| Accessory Notifications | 86 of 93 |
| Accessory Transport Extension | 116 of 132 |
| AccessorySetupKit | 148 of 150 |
| AdAttributionKit | 48 of 51 |
| AdServices | 6 of 13 |
| AdSupport | 3 of 3 |
| App Tracking Transparency | 9 of 10 |
| ARKit | 1,020 of 1,212 |
| AudioAccessoryKit | 43 of 47 |
| Automated Device Enrollment |  |
| Automatic Assessment Configuration | 137 of 141 |
| AVRouting | 35 of 36 |
| AVSystemRouting | 39 of 45 |
| CarKey | 82 of 82 |
| CarPlay | 983 of 1,037 |
| ClassKit | 164 of 165 |
| ClassKitUI | 7 of 11 |
| Core Bluetooth | 329 of 332 |
| Core Haptics | 164 of 206 |
| Core Motion | 364 of 409 |
| Core NFC | 401 of 403 |
| Core Telephony | 134 of 141 |
| CrashReportExtension | 24 of 28 |
| CryptoTokenKit | 265 of 267 |
| Declared Age Range | 42 of 43 |
| Device Activity | 129 of 155 |
| DeviceCheck | 24 of 25 |
| DeviceDiscoveryExtension | 95 of 101 |
| DeviceDiscoveryUI | 9 of 19 |
| DockKit | 140 of 151 |
| EnergyKit | 196 of 196 |
| Exposure Notification | 1 of 1 |
| External Accessory | 84 of 84 |
| Family Controls | 44 of 48 |
| FinanceKit | 170 of 178 |
| FinanceKitUI | 15 of 24 |
| Group Activities | 200 of 223 |
| HomeExtensions | 116 of 123 |
| HomeKit | 1,238 of 1,265 |
| hvf | 115 of 118 |
| IdentityDocumentServices | 159 of 162 |
| IdentityDocumentServicesUI | 31 of 44 |
| Image Playground | 42 of 49 |
| Journaling Suggestions | 96 of 100 |
| LiveCommunicationKit | 180 of 180 |
| LockedCameraCapture | 26 of 30 |
| Managed App Distribution | 79 of 85 |
| Managed Settings | 119 of 127 |
| Managed Settings UI | 19 of 20 |
| ManagedApp | 28 of 32 |
| MarketplaceKit | 159 of 161 |
| Matter | 2,669 of 16,083 |
| MatterSupport | 31 of 64 |
| Media Device | 77 of 86 |
| Media Setup | 17 of 17 |
| MetricKit | 282 of 303 |
| Nearby Interaction | 135 of 141 |
| Network Extension | 973 of 994 |
| Now Playing | 200 of 219 |
| PermissionKit | 79 of 94 |
| Proximity Reader | 756 of 759 |
| Push to Talk | 107 of 107 |
| PushKit | 19 of 22 |
| RelevanceKit | 28 of 28 |
| ReplayKit | 1 of 1 |
| RoomPlan | 235 of 252 |
| SafetyKit | 43 of 44 |
| Screen Time | 27 of 27 |
| SecureElementCredential | 101 of 102 |
| Sensitive Content Analysis | 35 of 36 |
| SensorKit | 565 of 571 |
| Shared with You | 115 of 130 |
| ShazamKit | 125 of 134 |
| SMS and Call Reporting | 98 of 111 |
| StateReporting | 9 of 19 |
| TelephonyMessagingKit | 600 of 607 |
| Thread Network | 25 of 27 |
| TranslationUIProvider | 11 of 12 |
| Trust Insights | 75 of 85 |
| Video Subscriber Account | 121 of 121 |
| VisionKit | 162 of 240 |
| Visual Intelligence | 2 of 7 |
| Wi-Fi Aware | 141 of 157 |
| Wi-Fi Infrastructure | 147 of 164 |
| WirelessInsights | 25 of 26 |

## Only builds
| Framework | Names here |
| --- | --- |
| Accounts |  |
| Address Book | 261 of 344 |
| Address Book UI |  |
| App Clips | 12 of 13 |
| App Intents Testing | 98 of 130 |
| AppMigrationKit | 58 of 62 |
| Assets Library |  |
| Assignables | 162 of 216 |
| Background Assets | 135 of 142 |
| BrowserEngineCore | 8 of 10 |
| BrowserEngineKit | 353 of 381 |
| BrowserKit | 88 of 95 |
| Cinematic | 233 of 237 |
| ClockKit | 36 of 39 |
| ColorSync | 287 of 335 |
| Compute Graph | 392 of 539 |
| ContactProvider | 65 of 65 |
| Core AI | 228 of 274 |
| CoreAudioKit | 36 of 45 |
| Create ML | 1,046 of 1,285 |
| Create ML Components | 740 of 1,337 |
| DataDetection | 110 of 111 |
| dnssd | 111 of 232 |
| Evaluations | 250 of 335 |
| ExtensionFoundation | 62 of 75 |
| ExtensionKit | 17 of 33 |
| File Provider UI | 13 of 16 |
| GameSave | 48 of 49 |
| GSS | 131 of 271 |
| iAd |  |
| ImageCaptureCore | 577 of 646 |
| LightweightCodeRequirements | 147 of 191 |
| LinkSecurity | 6 of 6 |
| Local Authentication Embedded UI | 3 of 6 |
| Media Intelligence | 57 of 67 |
| Media Intents | 12 of 20 |
| Media Toolbox | 30 of 30 |
| MetalFX | 257 of 265 |
| ML Compute |  |
| Music Understanding | 77 of 88 |
| Notification Center |  |
| PaperKit | 278 of 317 |
| PHASE | 455 of 473 |
| ScreenCaptureKit | 310 of 314 |
| ServicesAccountLinking | 16 of 16 |
| Siri Evaluations | 87 of 129 |
| Suggested Actions | 8 of 8 |
| Touch Controller | 265 of 273 |
| USDKit | 1,019 of 1,077 |
| User Notifications UI | 18 of 18 |
| XPC | 100 of 317 |

## Missing
| Framework | Names here |
| --- | --- |

## No code to import
| Framework | Names here | |
| --- | --- | --- |
| Bundle Resources | 0 of 3 | Info.plist keys |
| Core Services | 0 of 1,240 | its names are for the Mac; MobileCoreServices, which older iOS apps import, works |
| Device Management |  | a file format |
| DriverKit |  | drivers for Macs and iPads |
| IOKit | 0 of 549 | left out on purpose: code takes `canImport(IOKit)` to mean a Mac |
| OpenGL ES |  | needs a drawing engine of its own |
| ShaderGraph | 0 of 231 | a file format |
| Wallet Orders |  | a file format |
| Wallet Passes |  | a file format |
