# Swift compiler with Objective-C interop, prebuilt

For x86_64 Ubuntu 24.04. It compiles Swift that uses `@objc`, `#selector`, `NSObject` subclasses and
key-value observing, and targets that mix Swift with Objective-C. The sources and scripts are in the
repo's `compiler/` folder; `VERSION` holds the commit.

## Install
    apt-get install -y clang lld libicu74 libxml2 libxslt1.1 libgnutls30t64 libcurl4t64 libavahi-client3 libffi8 libzstd1 libuuid1 libgmp10 libsqlite3-dev
    tar xf sim-swift-x86_64.tar.xz -C /opt
    /opt/sim-swift/setup.sh

Any folder works in place of `/opt`. Run `setup.sh` again if you move it.

## Use
    S=/opt/sim-swift
    $S/bin/swiftc $(cat $S/overlay/flags) main.swift -o main

- Import a bridging header with `-import-objc-header`, and write the header for Objective-C with
  `-emit-objc-header -emit-objc-header-path App-Swift.h`. Do that and `-c -o` in two separate runs.
- Compile Objective-C with `clang` and the flags in `compiler/tests/swift.sh`, against `$S/gnustep/include`.
- To add UIKit, run `compiler/overlay/build-uikit.sh $S/overlay` from the repo with
  `SWIFTC=$S/bin/swiftc GNUSTEP_PREFIX=$S/gnustep UIKIT_LIB=<folder with libUIKit.so>`.
- To add SwiftUI after that, run `compiler/overlay/build-swiftui.sh $S/overlay` the same way, with `RENDERING` and `SYMBOLS` set to folders
  with `include/` and `lib/` of the renderer and the icons. `import SwiftUI` brings UIKit too, as on iOS, and `@Entry` and `#Preview` work.
  `compiler/tests/apps.sh` shows how to build and run apps.
- To add Apple's other frameworks after that (AVFoundation, CloudKit, CryptoKit, MapKit, SceneKit, StoreKit, SwiftData, WebKit and about 170 more), run
  `compiler/overlay/build-frameworks.py $S/overlay` with the same variables. It takes about four minutes, plus the first download of the libraries inside.
  Each is linked by its import. `compiler/tests/frameworks.sh` runs their tests.
- Load `$S/gnustep/lib/libobjc.so`, never another build of libobjc2: Swift classes need the changes in ours.

- `import Foundation` brings `Data`, `Date`, `URL`, `UUID`, `IndexPath`, `Locale`, `Calendar`, `Notification`, JSON and property list
  coding, `DispatchQueue` and the C library. They convert to and from `NSData`, `NSDate` and so on by copying.
- `Combine`, `CoreData`, `os` and `OSLog` work the same way. Managed classes use the normal `@NSManaged`.
- For `#if os(iOS)` and `targetEnvironment(simulator)`, add `-Xfrontend -simulate-ios`. `os(Linux)` is false then.
- `import Darwin` needs `-I $S/overlay/darwin/include` too, because packages that also
  support Linux ask whether that module exists.
- Pass only `$S/overlay/include` to Swift, not `$S/gnustep/include` as well: both define the module Dispatch.
- `Task`, actors and `async` work. In a command line tool, GNUstep's run loop doesn't serve the main queue;
  `compiler/tests/interop_async.swift` shows how to. UIKit apps already do it.

## Not there yet
- Core Foundation has its most used functions, for objects of its own types: collections, text, dates, run loops, sockets and streams included. Mach ports and plug-ins are missing.
- `PersonNameComponents` as a Swift value. The `NS` class is there.
- Frameworks must be built with this compiler; ones made for Apple's simulator do not load. The Swift package manager is not included.
- The compiler uses its older built-in driver, which compiles a whole module after each change.
