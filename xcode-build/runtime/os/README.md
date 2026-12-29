# os and OSLog

A replacement for Apple's `os` and `OSLog` modules, written from their public documentation.

    ./build.sh <folder>     # writes the modules and libraries
    ./test.sh               # builds and checks them

Name the folder in `moduleSearchPaths` and `librarySearchPaths` of a toolchain file. A build is tied to the Swift compiler that made it.

- **Logging:** `Logger`, `OSLog` and `os_log` write one line per entry to standard error: time, level, `[subsystem:category]`, message.
  Values marked private are shown, because this is a developer's own machine; values marked sensitive are not. Set `SIMULATOR_LOG` to
  `off` or to the lowest level to show (`debug`, `info`, `notice`, `error`, `fault`).
- **Locks:** `os_unfair_lock` and `OSAllocatedUnfairLock`. Locking twice on one thread, or unlocking from another thread, stops the program.
- **Signposts:** they compile and run, but nothing is recorded.

Not there: `OSLogStore`, activities, and logging from C and Objective-C.

Open question: Signal's `TSMutex.swift` uses `internal import os.lock` in inlinable code, which Swift 6.3.3 rejects here.
