import Foundation
import UIKit

/// The C library's file types keep Apple's number types when more modules follow Foundation.
/// Naming timespec before stat used to pick another copy of it, without what Apple's stat has.
struct Kept { let size: off_t; let mode: mode_t; let modified: timespec }

@main struct Main {
    static func kept(_ info: stat) -> Kept { Kept(size: info.st_size, mode: info.st_mode, modified: info.st_mtimespec) }
    static func size(_ path: String) -> Int64? { var info = stat(); return stat(path, &info) == 0 ? info.st_size : nil }
    static func isFolder(_ info: stat) -> Bool { info.st_mode & S_IFMT == S_IFDIR }
    static func main() {
        let file = NSTemporaryDirectory() + "types-\(getpid())"; try! Data(count: 1234).write(to: URL(fileURLWithPath: file))
        let size: Int64? = size(file); same(size, 1234, "size")
        var info = stat(); same(stat(NSTemporaryDirectory(), &info), 0, "stat"); check(isFolder(info), "folder"); same(UInt32(S_IFDIR), 0o40000, "its number")
        let all = kept(info); check(abs(Double(all.modified.tv_sec) - Date().timeIntervalSince1970) < 60, "changed just now"); same(all.mode, info.st_mode, "mode")
        var lock = flock(); lock.l_start = Int64(3); lock.l_len = Int64(4); check(lock.l_start == Int64(3) && lock.l_len == Int64(4), "lock")
        unlink(file); finish("File types")
    }
}
