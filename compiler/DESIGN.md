# How Swift classes become libobjc2 classes

## Problem
Swift emits class objects in Apple's objc4 shape: a 5-word header (`isa`, superclass, two cache words, `Data`), with methods and fields in separate read-only data. libobjc2 reads a 17-word class object. An object's `isa` must satisfy both: libobjc2 reads the dispatch table at word 8, where Swift keeps its own fields.

## Approach
1. **Compiler:** for the GNUstep vendor, widen the header. Words 0-16 are libobjc2's `objc_class`, emitted as zero apart from `isa` and superclass. Word 17 is Swift's existing `Data` word. Swift's own fields follow, 13 words later than today. Metaclasses get the same 18-word header.
2. **Compiler:** keep emitting Apple-format read-only data, unchanged.
3. **Runtime:** at image load, `runtime/SwiftClassAdapter.c` converts that data into libobjc2 method and field lists, fills in words 2-16 and loads the class through libobjc2's public `__objc_load`. Fields slide if the superclass is larger than Swift assumed.

libobjc2 and clang need no changes. The cost is a small conversion per class at launch.

### Standard library: a hybrid
The fork builds its runtime and standard library with `SWIFT_OBJC_INTEROP=0` on Linux, so user code compiled with interop met a library compiled without it. We turn interop on:
- The runtime (C++/Objective-C++) is built against GNUstep's headers and links `libobjc` and `libgnustep-base`. `NSObject` lives in the latter.
- The Swift part of the standard library is compiled with `-enable-objc-interop -objc-interop-native-conditions`. Class layout, reference counting and casts match user code, but `#if _runtime(_ObjC)` stays false, so strings, arrays, dictionaries and sets keep their native storage. Apple's versions of these are subclasses of private `NSString`/`NSArray` machinery that GNUstep doesn't have.
- The parts we do need (`_bridgeAnythingToObjectiveC`, errors, optionals) are enabled by `SWIFT_GNUSTEP_INTEROP`. Bridging to Objective-C copies into a new Foundation object (`core/GNUstepBridging.swift`); so does the way back (`overlay/Foundation`). Cost: passing a large array or string is O(n), where Apple's is often O(1).

### Foundation headers
`overlay/make-foundation-headers.py` writes a Swift-facing copy of GNUstep's headers: getters become `@property`, and declarations are non-null except those Apple documents as optional. The nullable list is by name and incomplete.

## Checked
`tests/run.sh` hand-builds the metadata for a Swift-style `NSObject` subclass and a subclass of that. Message sends, `super` calls, class methods, `isKindOfClass:`, KVO, KVC, ARC, weak references and field destruction all work from Objective-C, and Swift's fields are left intact. No Swift compiler is involved yet.

## Still to do
- Compiler and Swift runtime: the wider header (`GenMeta.cpp`, `ClassMetadataVisitor.h`, `GenClass.cpp`, `Metadata.h`, `Metadata.cpp`).
- Class registration at image load, ordered so superclasses come first.
- Protocols, properties, categories, generic and lazily built classes, thread safety.
- `ObjectiveC` module (`Selector`, `ObjCBool`, `NSObject` conformances), then `#selector`.
- `isa` swapping: KVO makes hidden subclasses that lack Swift's fields, so Swift vtable calls on observed objects need checking.
