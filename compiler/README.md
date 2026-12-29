# Compiler: Swift and Objective-C on Linux

Goal: Swift code can use `@objc`, `#selector`, and subclass Objective-C classes on Linux, against `libobjc2`.

Base (fetched, not vendored):
- OpenSwiftProject/swift `feature/gnu_objc_6.3` at `38cb233d6848882a1764134360cd22ae350cf0e3` (Apache-2.0 with runtime exception)
- gnustep/libobjc2 v2.3 (MIT), GNUstep Base 1.31.1 (LGPL)
- Sources and runtime are set up with `clone-sources.sh` and `build-gnustep-baseline.sh` from OpenSwiftProject/toolchain-docker
- Bootstrap compiler: `/usr` copied out of the `swift:6.3.3-noble` Docker image to `/opt/openswift-bootstrap/usr`

`build-swift-x86_64.sh` builds the compiler, standard library and libdispatch for x86_64. Its paths are for the current cloud machine.

## Status
- `patches/` holds the Swift fork changes from DESIGN.md. Written but not yet compiled.
- libobjc2 v2.3: 190 of 190 tests pass on Ubuntu 24.04 x86_64 with clang 18.
- `tests/objc_runtime_smoke.m` (target-action, KVO, blocks, ARC): passes.
- x86_64 Swift build: in progress, not yet verified.
- `tests/class_adapter_test.m`: Swift-style classes load into libobjc2 and work from Objective-C (17 checks pass). See DESIGN.md.
- The fork's docs say Swift-defined `@objc` metadata, subclassing and categories are not implemented.
