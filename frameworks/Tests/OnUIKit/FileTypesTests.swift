import Foundation
import UIKit

/// The C library's file types keep Apple's number types when more modules follow Foundation.
@main struct Main {
    static func size(_ path: String) -> Int64? { var info = stat(); return stat(path, &info) == 0 ? info.st_size : nil }
    static func isFolder(_ info: stat) -> Bool { info.st_mode & S_IFMT == S_IFDIR }
    static func main() {
        let file = NSTemporaryDirectory() + "types-\(getpid())"; try! Data(count: 1234).write(to: URL(fileURLWithPath: file))
        let size: Int64? = size(file); same(size, 1234, "size")
        var info = stat(); same(stat(NSTemporaryDirectory(), &info), 0, "stat"); check(isFolder(info), "folder"); same(UInt32(S_IFDIR), 0o40000, "its number")
        var lock = flock(); lock.l_start = Int64(3); lock.l_len = Int64(4); check(lock.l_start == Int64(3) && lock.l_len == Int64(4), "lock")
        unlink(file); finish("File types")
    }
}
