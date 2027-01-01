import Foundation

/// Keeps a build folder to one build at a time. The system lets go of it if the build is stopped.
public final class FolderLock {
    private var file: Int32

    /// Waits until no other build uses the folder. `waiting` is called once if there is one.
    public init(_ folder: String, waiting: () -> Void = {
        FileHandle.standardError.write(Data("Waiting for another build in the same folder\n".utf8))
    }) throws {
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let path = folder.appending(path: ".lock")
        // Closed in the programs that the build starts, and in the app that `run` turns into.
        file = open(path, O_CREAT | O_RDWR | O_CLOEXEC, 0o644)
        guard file >= 0 else { throw SimBuildError("cannot write \(path): \(String(cString: strerror(errno)))") }
        guard flock(file, LOCK_EX | LOCK_NB) != 0 else { return }
        waiting()
        while flock(file, LOCK_EX) != 0 {
            guard errno == EINTR else {
                let reason = String(cString: strerror(errno))
                release()
                throw SimBuildError("cannot lock \(path): \(reason)")
            }
        }
    }

    public func release() {
        if file >= 0 { close(file); file = -1 }
    }
    deinit { release() }
}
