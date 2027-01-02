import Darwin
import Darwin.C
import Darwin.POSIX.sys.time
import Foundation
import FoundationAdditions
import MachO

final class Memory { var bytes: [CChar] = [], at = 0, closed = false }
@main struct Main {
  static func text(_ name: String) -> String? {
    var size = 0
    guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
    var value = [CChar](repeating: 0, count: size)
    guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
    return String(cString: value)
  }
  static func main() {
    do { // Files
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path; try! FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(atPath: folder) }
    let one = folder + "/one", two2 = folder + "/two", read = { (path: String) in try? String(contentsOfFile: path, encoding: .utf8) }
    try! "1".write(toFile: one, atomically: true, encoding: .utf8); try! "2".write(toFile: two2, atomically: true, encoding: .utf8)
    check(renamex_np(one, two2, UInt32(RENAME_EXCL)) == -1 && errno == EEXIST && read(one) == "1", "renames only if nothing is there")
    same(renamex_np(one, two2, UInt32(RENAME_SWAP)), 0, "swap"); same([read(one), read(two2)], ["2", "1"], "swapped"); same(renamex_np(one, folder + "/three", UInt32(RENAME_EXCL)), 0, "a free name"); same(read(folder + "/three"), "2", "renamed")
    same(copyfile(two2, one, nil, copyfile_flags_t(COPYFILE_ALL | COPYFILE_EXCL)), 0, "copyfile"); same(read(one), "1", "copied"); same(clonefile(two2, one, 0), -1, "no clone over a file")
    let fd = open(one, O_RDWR); same(fcntl(fd, F_FULLFSYNC), 0, "F_FULLFSYNC"); same(fcntl(fd, F_NOCACHE, 1), 0, "F_NOCACHE"); check(fcntl(fd, F_GETFL) >= 0, "Linux's own still work")
    var place = [CChar](repeating: 0, count: Int(MAXPATHLEN)); same(fcntl(fd, F_GETPATH, &place), 0, "F_GETPATH"); check(String(cString: place).hasSuffix("/one"), "its path");
    _ = [UInt8](repeating: 7, count: 8192).withUnsafeBytes { pwrite(fd, $0.baseAddress!, 8192, 4096) }; var hole = fpunchhole_t(fp_flags: 0, reserved: 0, fp_offset: 4096, fp_length: 4096), byte: UInt8 = 9
    if fcntl(fd, F_PUNCHHOLE, &hole) == 0 { _ = pread(fd, &byte, 1, 5000); same(byte, 0, "a hole"); _ = pread(fd, &byte, 1, 9000); same(byte, 7, "behind the hole") } else { same(errno, EOPNOTSUPP, "no holes on this disk") }
    check(fpathconf(fd, _PC_NAME_MAX) == 255 && pathconf("/tmp", _PC_NAME_MAX) > 0 && sysconf(_SC_PAGESIZE) == 4096 && sysconf(Int32(_SC_PAGESIZE)) == 4096, "limits"); close(fd)
    var before = stat(), after = stat(); stat(one, &before); let times = [timespec(tv_sec: 5, tv_nsec: 0), timespec(tv_sec: 0, tv_nsec: Int(UTIME_OMIT))]; same(utimensat(AT_FDCWD, one, times, 0), 0, "utimensat"); stat(one, &after)
    check(after.st_atimespec.tv_sec == 5 && after.st_mtimespec.tv_sec == before.st_mtimespec.tv_sec && after.st_flags & UInt32(SF_DATALESS) == 0, "only the time of reading")
    let list: UnsafeMutablePointer<DIR> = opendir(folder); var names: Set<String> = []; while let entry = readdir(list) { names.insert(withUnsafeBytes(of: entry.pointee.d_name) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }) }
    same(names, [".", "..", "one", "two", "three"], "a folder"); same(closedir(list), 0, "closed"); check(chflags(one, 0) == 0 && chflags(one, UInt32(UF_HIDDEN)) == -1, "flags")
    }

    // sysctl
    same(text("hw.machine"), "x86_64", "hw.machine")
    same(text("kern.ostype"), "Darwin", "kern.ostype")
    check(text("no.such.name") == nil && errno == ENOENT, "unknown name")
    var boot = timeval(), size = MemoryLayout<timeval>.size
    same(sysctlbyname("kern.boottime", &boot, &size, nil, 0), 0, "kern.boottime")
    let up = Date().timeIntervalSince1970 - Double(boot.tv_sec)
    check(abs(up - ProcessInfo.processInfo.systemUptime) < 5, "boot time agrees with uptime: \(up)")
    var two = [CChar](repeating: 0, count: 2); size = 2
    check(sysctlbyname("hw.machine", &two, &size, nil, 0) == -1 && errno == ENOMEM, "buffer too small")
    var mib = [CTL_HW, HW_MEMSIZE], memory: UInt64 = 0; size = 8
    same(Darwin.sysctl(&mib, 2, &memory, &size, nil, 0), 0, "hw.memsize by number")
    same(memory, ProcessInfo.processInfo.physicalMemory, "hw.memsize")
    var info = kinfo_proc(); size = MemoryLayout<kinfo_proc>.stride
    var process = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    same(sysctl(&process, 4, &info, &size, nil, 0), 0, "KERN_PROC_PID")
    check(info.kp_proc.p_flag & P_TRACED == 0, "no debugger")
    same(info.kp_proc.p_pid, getpid(), "pid"); same(info.kp_eproc.e_ppid, getppid(), "parent")
    check(abs(Double(info.kp_proc.p_un.__p_starttime.tv_sec) - Date().timeIntervalSince1970) < 5, "process start")

    // Memory use, written as apps write it
    var usage = rusage(); same(getrusage(RUSAGE_SELF, &usage), 0, "getrusage")
    do {
      var list: thread_act_array_t?, threads: mach_msg_type_number_t = 0
      same(task_threads(mach_task_self_, &list, &threads), KERN_SUCCESS, "task_threads")
      let mine = (0..<Int(threads)).first { list?[$0] == mach_thread_self() }; same(mine != nil, true, "this thread is in the list")
      func share() -> Int32 {
        var basic = thread_basic_info_data_t(), room = mach_msg_type_number_t(MemoryLayout<thread_basic_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &basic) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(room)) { thread_info(mach_thread_self(), thread_flavor_t(THREAD_BASIC_INFO), $0, &room) } }
        same(result == KERN_SUCCESS && basic.run_state == TH_STATE_RUNNING && basic.flags & TH_FLAGS_IDLE == 0, true, "thread_info"); return basic.cpu_usage
      }
      _ = share(); let busy = mach_absolute_time() + 200_000_000; while mach_absolute_time() < busy {}
      let used = share(); same(used > 200 && used <= TH_USAGE_SCALE, true, "a busy thread's share")
      same(vm_deallocate(mach_task_self_, vm_address_t(bitPattern: list), vm_size_t(Int(threads) * MemoryLayout<thread_t>.stride)), KERN_SUCCESS, "vm_deallocate")
    }
    var vm = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info>.size) / 4
    func footprint() -> UInt64 {
      let result: kern_return_t = withUnsafeMutablePointer(to: &vm) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
      }
      same(result, KERN_SUCCESS, "task_info"); return vm.phys_footprint
    }
    let before = footprint(), block = UnsafeMutableRawPointer.allocate(byteCount: 50 << 20, alignment: 16)
    memset(block, 1, 50 << 20)
    let grown = Int64(footprint()) - Int64(before)
    check(grown > 49 << 20 && grown < 60 << 20, "footprint grew by \(grown)")
    block.deallocate()
    var basic = mach_task_basic_info(); var small = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
    let kind = withUnsafeMutablePointer(to: &basic) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(small)) {
      task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &small) } }
    check(kind == KERN_SUCCESS && basic.resident_size > 1 << 20 && basic.resident_size_max >= basic.resident_size, "basic info")
    small = 2
    same(withUnsafeMutablePointer(to: &basic) { $0.withMemoryRebound(to: integer_t.self, capacity: 2) {
      task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &small) } }, KERN_INVALID_ARGUMENT, "too little room")
    var role = task_category_policy(), isDefault: boolean_t = 1; small = 1
    let asked = withUnsafeMutablePointer(to: &role) { $0.withMemoryRebound(to: integer_t.self, capacity: 1) { task_policy_get(mach_task_self_, task_policy_flavor_t(TASK_CATEGORY_POLICY), $0, &small, &isDefault) } }
    check(asked == KERN_SUCCESS && role.role == TASK_FOREGROUND_APPLICATION.rawValue && isDefault == 0, "an app in front")
    var times = task_thread_times_info(); small = mach_msg_type_number_t(MemoryLayout<task_thread_times_info>.size / 4)
    let timed = withUnsafeMutablePointer(to: &times) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(small)) { task_info(mach_task_self_, task_flavor_t(TASK_THREAD_TIMES_INFO), $0, &small) } }
    check(timed == KERN_SUCCESS && times.user_time.seconds + times.user_time.microseconds + times.system_time.microseconds > 0, "thread times")
    // What apps that show how busy a device is ask for
    var load = host_cpu_load_info(), loadCount = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
    same(withUnsafeMutablePointer(to: &load) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(loadCount)) { host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &loadCount) } }, KERN_SUCCESS, "the processors together")
    check(load.cpu_ticks.0 > 0 && load.cpu_ticks.2 > 0, "busy and idle")
    var each: processor_info_array_t?, eachCount: mach_msg_type_number_t = 0, processors: natural_t = 0
    same(host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &processors, &each, &eachCount), KERN_SUCCESS, "each processor")
    check(Int(processors) >= ProcessInfo.processInfo.activeProcessorCount && Int(eachCount) >= Int(processors) * Int(CPU_STATE_MAX) && each![Int(CPU_STATE_IDLE)] > 0, "their ticks")
    same(vm_deallocate(mach_task_self_, vm_address_t(bitPattern: each), vm_size_t(eachCount) * vm_size_t(MemoryLayout<integer_t>.size)), KERN_SUCCESS, "given back")
    let busy = Thread { var n = 0.0; while !Thread.current.isCancelled { n += 1 } }; busy.start(); let from = Date(); while Date().timeIntervalSince(from) < 0.15 { usleep(10_000) }
    var threads: thread_act_array_t?, threadCount: mach_msg_type_number_t = 0
    same(task_threads(mach_task_self_, &threads, &threadCount), KERN_SUCCESS, "the threads"); var most: Int32 = 0, own: Int32 = -1
    for i in 0..<Int(threadCount) {
      var info = thread_basic_info(), n = mach_msg_type_number_t(THREAD_INFO_MAX)
      let result = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: 1) { thread_info(threads![i], thread_flavor_t(THREAD_BASIC_INFO), $0, &n) } }
      if result == KERN_SUCCESS { most = max(most, info.cpu_usage); if threads![i] == mach_thread_self() { own = info.run_state } }
    }
    busy.cancel(); check(threadCount >= 2 && own == TH_STATE_RUNNING && most > 10 && most <= TH_USAGE_SCALE, "a busy thread \(most) of \(threadCount)")
    _ = vm_deallocate(mach_task_self_, vm_address_t(bitPattern: threads), vm_size_t(threadCount) * vm_size_t(MemoryLayout<thread_act_t>.size))
    var host = vm_statistics64(), hostCount = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / 4)
    let hostResult = withUnsafeMutablePointer(to: &host) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(hostCount)) {
      host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &hostCount) } }
    check(hostResult == KERN_SUCCESS && UInt64(host.free_count) * UInt64(vm_page_size) < memory && host.active_count > 0, "host statistics")
    same(String(cString: mach_error_string(KERN_INVALID_ARGUMENT)), "(os/kern) invalid argument", "mach_error_string")

    // Time
    var base = mach_timebase_info(); same(mach_timebase_info(&base), KERN_SUCCESS, "timebase")
    let start = mach_absolute_time(); usleep(20_000)
    let passed = (mach_absolute_time() - start) * UInt64(base.numer) / UInt64(base.denom)
    check(passed >= 20_000_000 && passed < 2_000_000_000, "20 ms measured as \(passed)")
    check(clock_gettime_nsec_np(CLOCK_UPTIME_RAW) >= start, "clock_gettime_nsec_np")
    mach_wait_until(mach_absolute_time() + 5_000_000)

    // Files
    let path = NSTemporaryDirectory() + "darwin-\(getpid())"; FileManager.default.createFile(atPath: path, contents: Data("x".utf8))
    defer { unlink(path) }
    var status = stat(); same(stat(path, &status), 0, "stat")
    check(abs(status.st_mtimespec.tv_sec - time(nil)) < 5 && status.st_birthtimespec.tv_sec <= status.st_mtimespec.tv_sec, "st_mtimespec")
    let opened = open(path, O_RDONLY); var name = [CChar](repeating: 0, count: Int(MAXPATHLEN))
    same(name.withUnsafeMutableBufferPointer { fcntl(opened, F_GETPATH, $0.baseAddress!) }, 0, "the path of an open file")
    same(name.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }, URL(fileURLWithPath: path).resolvingSymlinksInPath().path, "its path")
    let sender = socket(AF_INET, SOCK_STREAM, 0); var hints = addrinfo(); hints.ai_socktype = SOCK_DGRAM; hints.ai_flags = AI_DEFAULT
    check(sender >= 0 && close(sender) == 0 && hints.ai_socktype == 2, "kinds of sockets are numbers")
    check(fcntl(opened, F_GETFL) >= 0 && close(opened) == 0, "fcntl")
    if setxattr(path, "com.example.a", "hello", 5, 0, 0) == 0 {
      var value = [UInt8](repeating: 0, count: 10)
      same(getxattr(path, "com.example.a", &value, 10, 0, 0), 5, "attribute size")
      same(String(decoding: value.prefix(5), as: UTF8.self), "hello", "attribute value")
      same(getxattr(path, "com.example.a", nil, 0, 0, 0), 5, "size alone")
      check(setxattr(path, "com.example.a", "b", 1, 0, XATTR_CREATE) == -1 && errno == EEXIST, "XATTR_CREATE")
      check(setxattr(path, "com.example.z", "b", 1, 0, XATTR_REPLACE) == -1 && errno == ENOATTR, "XATTR_REPLACE")
      var names = [CChar](repeating: 0, count: 100)
      same(listxattr(path, &names, 100, 0), 14, "list length"); same(String(cString: names), "com.example.a", "list")
      check(removexattr(path, "com.example.a", 0) == 0 && getxattr(path, "com.example.a", nil, 0, 0, 0) == -1 && errno == ENOATTR, "removed")
    } else { print("  extended attributes not checked: this file system has none") }
    var executable = [CChar](repeating: 0, count: 4096), length = UInt32(4096)
    same(_NSGetExecutablePath(&executable, &length), 0, "executable path")
    check(String(cString: executable).hasSuffix("/test"), "executable path")

    // A stream over functions
    let store = Memory(), cookie = Unmanaged.passUnretained(store).toOpaque()
    let stream = funopen(cookie, { c, to, count in
      let m = Unmanaged<Memory>.fromOpaque(c!).takeUnretainedValue(), n = min(Int(count), m.bytes.count - m.at)
      for i in 0..<n { to![i] = m.bytes[m.at + i] }
      m.at += n; return Int32(n)
    }, { c, from, count in
      let m = Unmanaged<Memory>.fromOpaque(c!).takeUnretainedValue()
      m.bytes.replaceSubrange(m.at..<min(m.bytes.count, m.at + Int(count)), with: UnsafeBufferPointer(start: from, count: Int(count)))
      m.at += Int(count); return count
    }, { c, offset, from in
      let m = Unmanaged<Memory>.fromOpaque(c!).takeUnretainedValue()
      m.at = Int(offset) + (from == SEEK_SET ? 0 : from == SEEK_CUR ? m.at : m.bytes.count)
      return fpos_t(m.at)
    }, { c in Unmanaged<Memory>.fromOpaque(c!).takeUnretainedValue().closed = true; return 0 })!
    fputs("hello", stream); fseek(stream, 1, SEEK_SET)
    same(fgetc(stream), Int32(UInt8(ascii: "e")), "a stream over functions"); fclose(stream)
    check(store.closed && store.bytes.count == 5, "closing it")

    // Threads, atomics, the rest
    same(pthread_main_np(), 1, "main thread")
    var identifier: UInt64 = 0
    same(pthread_threadid_np(nil, &identifier), 0, "thread id"); same(identifier, UInt64(getpid()), "the main thread's id is the process's here")
    pthread_setname_np("a name longer than Linux takes")
    var lock = os_unfair_lock_s(); os_unfair_lock_lock(&lock); os_unfair_lock_unlock(&lock)
    var number: Int32 = 1
    same(OSAtomicIncrement32Barrier(&number), 2, "increment")
    check(OSAtomicCompareAndSwap32Barrier(2, 9, &number) && number == 9 && !OSAtomicCompareAndSwap32Barrier(2, 5, &number), "swap")
    var secret: [UInt8] = [1, 2, 3]; check(memset_s(&secret, 3, 0, 3) == 0 && secret == [0, 0, 0], "memset_s")
    check(arc4random_uniform(10) < 10 && Darwin.sqrt(4.0) == 2, "Glibc's own functions")
    same(OSSwapInt32(0x01020304), 0x04030201, "swap bytes")
    "find me".withCString { text in check(strnstr(text, "me", 7) == text + 5 && strnstr(text, "me", 6) == nil, "strnstr") }
    check(malloc_size(malloc(100)) >= 100, "malloc_size")
    check(timingsafe_bcmp("abcd", "abcd", 4) == 0 && timingsafe_bcmp("abcd", "abce", 4) != 0 && timingsafe_bcmp("abcd", "abce", 3) == 0, "timingsafe_bcmp")
    var heap = malloc_statistics_t(); malloc_zone_statistics(malloc_default_zone(), &heap); let heapBefore = heap.size_in_use
    let big = malloc(1 << 20); malloc_zone_statistics(malloc_default_zone(), &heap); free(big)
    check(heap.size_in_use >= heapBefore + 1 << 20 && heap.size_allocated >= heap.size_in_use, "malloc_zone_statistics")
    var hits: Int32 = 1; same(OSAtomicIncrement32(&hits), 2, "atomic, with both modules"); same(NSEC_PER_SEC / 1000, 1_000_000, "nanoseconds")
    let images = (0..<_dyld_image_count()).map { String(cString: _dyld_get_image_name($0)) }
    check(_dyld_get_image_header(0).pointee.filetype != MH_EXECUTE && _dyld_get_image_header(100_000) == nil, "empty headers")
    check(images.first?.hasSuffix("/test") == true && images.contains { $0.contains("Darwin.so") } && _dyld_get_image_name(100_000) == nil, "loaded images")
    var moment = time_t(86_400 * 365); let parts = gmtime(&moment)!
    check(parts.pointee.tm_year == 71 && parts.pointee.tm_mon == 0 && parts.pointee.tm_mday == 1 && localtime(&moment) != nil, "gmtime and localtime")
    let local = localtime(&moment); var written = [CChar](repeating: 0, count: 20)
    strftime(&written, written.count, "%Y", local)
    check(["1970", "1971"].contains(String(cString: written)) && mktime(local) == moment, "strftime and mktime without unwrapping")
#if SIM_OBJC_RUNTIME
    // What Darwin takes although it may be missing
    let folder = NSTemporaryDirectory() + "/interop-c-\(getpid())"
    try! FileManager.default.createDirectory(atPath: folder + "/inner", withIntermediateDirectories: true)
    let dir = opendir(folder); var names: Set<String> = []
    while let entry = readdir(dir) { names.insert(withUnsafePointer(to: &entry.pointee.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 256) { String(cString: $0) } }) }
    check(names == [".", "..", "inner"], "readdir with what opendir gave")
    check(closedir(dir) == 0, "closedir with what opendir gave")

    let text: UnsafeMutablePointer<CChar>! = strdup("42 words")
    check(strlen(text) == 8 && atoi(text) == 42 && strcmp(text, "42 words") == 0, "strings that may be missing")
    free(text)
    check(access(folder, F_OK) == 0, "access")
    try? FileManager.default.removeItem(atPath: folder)
    let order = addrinfo(ai_flags: 0, ai_family: AF_INET, ai_socktype: 1, ai_protocol: 0, ai_addrlen: 0, ai_canonname: nil, ai_addr: nil, ai_next: nil)
    check(order.ai_family == AF_INET && order.ai_socktype == 1 && order.ai_addr == nil, "addrinfo in Apple's order")
#endif
    // What a process used, and when it started
    var used_ = rusage(); same(getrusage(RUSAGE_SELF, &used_), 0, "getrusage"); check(used_.ru_maxrss > 0, "memory"); same(getrusage(RUSAGE_CHILDREN, &used_), 0, "its children")
    var started = kinfo_proc(), bytes_ = MemoryLayout<kinfo_proc>.stride, asked_ = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    same(sysctl(&asked_, 4, &started, &bytes_, nil, 0), 0, "sysctl"); check(abs(Double(started.kp_proc.p_starttime.tv_sec) - Date().timeIntervalSince1970) < 60, "when this process started")
    finish("Darwin")
  }
}
