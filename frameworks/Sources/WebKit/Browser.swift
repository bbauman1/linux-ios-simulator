import Foundation
import FoundationNetworking
import UIKit

/// The web engine: a Chromium without a window that this process starts when the first page is made. They talk over two pipes, in the
/// Chrome DevTools Protocol (https://chromedevtools.github.io/devtools-protocol/). One browser serves all web views of the app.
final class Browser: @unchecked Sendable {
  typealias Reply = @MainActor ([String: Any], String?) -> Void
  static let shared = Browser()
  /// $SIM_BROWSER, the browser of Claude's cloud machines, or an installed one.
  static let path: String? = {
    let e = ProcessInfo.processInfo.environment
    if let own = e["SIM_BROWSER"] { return FileManager.default.isExecutableFile(atPath: own) ? own : nil }
    let folders = (e["PATH"] ?? "").split(separator: ":").map(String.init)
    let names = ["chromium", "chromium-browser", "google-chrome", "google-chrome-stable"]
    return (["/opt/pw-browsers/chromium"] + names.flatMap { n in folders.map { $0 + "/" + n } }).first { FileManager.default.isExecutableFile(atPath: $0) }
  }()

  nonisolated(unsafe) private(set) var isRunning = false
  private var input: Int32 = -1, output: Int32 = -1
  private let lock = NSLock(), writer = DispatchQueue(label: "WebKit.write")
  private var next = 0, replies: [Int: Reply] = [:], atOnce: [Int: ([String: Any]?) -> Void] = [:]
  @MainActor private var pages: [String: (String, [String: Any]) -> Void] = [:]
  /// Frames skip the JSON parser, and are unpacked on the thread that reads.
  private var frames: [String: (Data) -> Void] = [:]

  private init() {
    guard let path = Self.path, let (i, o) = Self.start(path) else { return }
    isRunning = true; input = i; output = o
    let t = Thread { [weak self] in self?.read() }
    t.stackSize = 1 << 20; t.name = "WebKit.read"; t.start()
    send("Browser.setDownloadBehavior", ["behavior": "deny"])  // the app saves files, or nobody does
  }

  private static func start(_ path: String) -> (Int32, Int32)? {
    let files = FileManager.default
    var folder = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/WebKit/Browser")
    // The profile belongs to one browser at a time. A second copy of the app gets one that is forgotten.
    if let owner = try? files.destinationOfSymbolicLink(atPath: folder.path + "/SingletonLock"), let pid = owner.split(separator: "-").last.flatMap({ Int32($0) }), kill(pid, 0) == 0 {
      folder = files.temporaryDirectory.appendingPathComponent("WebKit-\(getpid())")
    }
    try? files.createDirectory(at: folder, withIntermediateDirectories: true)
    var arguments = ["chromium", "--headless=new", "--remote-debugging-pipe", "--hide-scrollbars", "--disable-gpu", "--no-first-run", "--disable-background-networking", "--disable-component-update",
                     "--disable-sync", "--disable-domain-reliability", "--disable-client-side-phishing-detection", "--disable-extensions", "--disable-default-apps", "--password-store=basic", "--disable-features=HttpsUpgrades,HttpsFirstBalancedModeAutoEnable,Translate,MediaRouter,OptimizationHints,OptimizationGuideModelDownloading",
                     "--force-device-scale-factor=\(MainActor.assumeIsolated { UIScreen.main.scale })", "--user-data-dir=\(folder.path)",
                     "--unsafely-treat-insecure-origin-as-secure=*.scheme.tapsim.invalid"]  // WebKit trusts what a WKURLSchemeHandler answers: crypto.randomUUID is there.
    // Chromium's sandbox doesn't work for root, which is who runs things in a cloud container.
    if geteuid() == 0 { arguments.append("--no-sandbox") }
    let sound = PageSound.shared; arguments += sound == nil ? ["--mute-audio"] : ["--alsa-output-device=default"]
    arguments.append("about:blank")
    var toBrowser: [Int32] = [0, 0], fromBrowser: [Int32] = [0, 0]
    guard pipe(&toBrowser) == 0, pipe(&fromBrowser) == 0 else { return nil }
    for fd in toBrowser + fromBrowser { _ = fcntl(fd, F_SETFD, FD_CLOEXEC) }
    var actions = posix_spawn_file_actions_t()
    posix_spawn_file_actions_init(&actions); defer { posix_spawn_file_actions_destroy(&actions) }
    // It reads from 3 and writes to 4. The detour through high numbers keeps one from closing the other.
    posix_spawn_file_actions_adddup2(&actions, toBrowser[0], 253); posix_spawn_file_actions_adddup2(&actions, fromBrowser[1], 254)
    posix_spawn_file_actions_adddup2(&actions, 253, 3); posix_spawn_file_actions_adddup2(&actions, 254, 4)
    posix_spawn_file_actions_addclose(&actions, 253); posix_spawn_file_actions_addclose(&actions, 254)
    for fd in logs ? [Int32(1)] : [1, 2] { posix_spawn_file_actions_addopen(&actions, fd, "/dev/null", O_WRONLY, 0) }
    var pid: pid_t = 0
    var argv = arguments.map { strdup($0) } + [nil]; defer { argv.forEach { free($0) } }
    // Chromium makes a socket in TMPDIR, and Linux allows a socket's path about 107 characters. An app's own folder is often longer.
    var environment = ProcessInfo.processInfo.environment; environment["TMPDIR"] = "/tmp"
    if let sound { environment["ALSA_CONFIG_PATH"] = sound.settings; environment["PULSE_SERVER"] = "unix:/nonexistent" }  // It asks PulseAudio first.
    // Certificates that the person's computer trusts are in their home folder, and HOME is the app's. The profile has its own folder.
    if let home = getpwuid(getuid())?.pointee.pw_dir { environment["HOME"] = String(cString: home) }
    if environment["FONTCONFIG_FILE"] == nil, let fonts = PageFonts.write(in: folder) { environment["FONTCONFIG_FILE"] = fonts }
    var variables = environment.map { strdup("\($0)=\($1)") } + [nil]; defer { variables.forEach { free($0) } }
    let code = posix_spawn(&pid, path, &actions, nil, &argv, &variables)
    close(toBrowser[0]); close(fromBrowser[1])
    guard code == 0 else { close(toBrowser[1]); close(fromBrowser[0]); return nil }
    signal(SIGPIPE, SIG_IGN)
    // The browser ends by itself when the pipes close, which is when the app ends.
    return (toBrowser[1], fromBrowser[0])
  }

  func send(_ method: String, _ parameters: [String: Any] = [:], page: String? = nil, _ reply: Reply? = nil) { _ = send(method, parameters, page, reply, nil) }
  /// `now` hears the answer on the reading thread. Gives back the message's number.
  private func send(_ method: String, _ parameters: [String: Any], _ page: String?, _ reply: Reply?, _ now: (([String: Any]?) -> Void)?) -> Int {
    guard isRunning else { if let reply { DispatchQueue.main.async { reply([:], "no browser") } }; now?(nil); return 0 }
    lock.lock(); next += 1; let id = next; if let reply { replies[id] = reply }; if let now { atOnce[id] = now }; lock.unlock()
    var message: [String: Any] = ["id": id, "method": method, "params": parameters]
    if let page { message["sessionId"] = page }
    guard var data = try? JSONSerialization.data(withJSONObject: message) else { return id }
    Self.log(">", data)
    data.append(0)
    writer.async { [input] in
      data.withUnsafeBytes { b in
        var at = 0
        while at < b.count { let n = write(input, b.baseAddress! + at, b.count - at); if n <= 0 { if n < 0, errno == EINTR { continue }; return }; at += n }
      }
    }
    return id
  }
  /// Sends and waits for the answer, for at most `seconds`. A page that is busy, or shows an alert, doesn't answer.
  func ask(_ method: String, _ parameters: [String: Any], page: String, seconds: Double) -> [String: Any]? {
    let done = DispatchSemaphore(value: 0), box = Answer()
    let id = send(method, parameters, page, nil) { box.value = $0; done.signal() }
    if done.wait(timeout: .now() + seconds) == .success { return box.value }
    lock.lock(); atOnce[id] = nil; lock.unlock()
    return nil
  }
  private final class Answer: @unchecked Sendable { var value: [String: Any]? }
  @MainActor func attach(_ page: String, frame: @escaping (Data) -> Void, event: @escaping (String, [String: Any]) -> Void) {
    pages[page] = event
    lock.lock(); frames[page] = frame; lock.unlock()
  }
  @MainActor func detach(_ page: String) { pages[page] = nil; lock.lock(); frames[page] = nil; lock.unlock() }

  private func read() {
    var buffer = [UInt8](repeating: 0, count: 1 << 18), message = [UInt8]()
    while true {
      let n = buffer.withUnsafeMutableBytes { Glibc.read(output, $0.baseAddress, $0.count) }
      if n < 0, errno == EINTR { continue }
      guard n > 0 else { break }
      var from = 0
      while from < n {
        let end = buffer[from..<n].firstIndex(of: 0)
        message += buffer[from..<(end ?? n)]
        guard let end else { break }
        // This thread never ends, so nothing else would let go of a picture that UIKit unpacked here.
        autoreleasepool { handle(message) }; message.removeAll(keepingCapacity: true); from = end + 1
      }
    }
    if Self.logs { Self.log("the browser stopped", []) }
    lock.lock(); let left = replies.values, asking = atOnce.values; replies = [:]; atOnce = [:]; lock.unlock()
    for a in asking { a(nil) }
    nonisolated(unsafe) let open = Array(left)
    DispatchQueue.main.async { [self] in
      isRunning = false
      for r in open { r([:], "the browser stopped") }
      for p in Array(pages.values) { p("Inspector.targetCrashed", [:]) }
    }
  }
  private static let frameStart = Array(#"{"method":"Page.screencastFrame","params":{"data":""#.utf8)
  /// With SIM_WEB_LOG=1, what the two say goes to the error output.
  static let logs = ProcessInfo.processInfo.environment["SIM_WEB_LOG"] == "1"
  static func log(_ way: String, _ bytes: some Collection<UInt8>) { if logs { FileHandle.standardError.write(Data("\(way) \(String(decoding: bytes.prefix(400), as: UTF8.self))\n".utf8)) } }
  private func handle(_ message: [UInt8]) {
    Self.log("<", message)
    if message.starts(with: Self.frameStart), let end = message[Self.frameStart.count...].firstIndex(of: 34) {
      let picture = Data(base64Encoded: Data(message[Self.frameStart.count..<end]))
      let tail = message[end...]
      // {"data":"…","metadata":{…},"sessionId":4},"sessionId":"…"}
      guard let all = try? JSONSerialization.jsonObject(with: Data(#"{"params":{"data":""#.utf8 + tail)) as? [String: Any], let page = all["sessionId"] as? String, let p = all["params"] as? [String: Any] else { return }
      if let picture { lock.lock(); let show = frames[page]; lock.unlock(); show?(picture) }
      deliver(page, "Page.screencastFrame", p)
      return
    }
    guard let m = try? JSONSerialization.jsonObject(with: Data(message)) as? [String: Any] else { return }
    if let id = (m["id"] as? NSNumber)?.intValue {
      lock.lock(); let reply = replies.removeValue(forKey: id), waiting = atOnce.removeValue(forKey: id); lock.unlock()
      if let waiting { waiting(m["result"] as? [String: Any]); return }  // on this thread, because the main one waits
      guard let reply else { return }
      nonisolated(unsafe) let result = m["result"] as? [String: Any] ?? [:]
      let error = (m["error"] as? [String: Any]).map { $0["message"] as? String ?? "failed" }
      DispatchQueue.main.async { reply(result, error) }
    } else if let method = m["method"] as? String, let page = m["sessionId"] as? String { deliver(page, method, m["params"] as? [String: Any] ?? [:]) }
  }
  private func deliver(_ page: String, _ method: String, _ parameters: [String: Any]) {
    nonisolated(unsafe) let p = parameters
    DispatchQueue.main.async { MainActor.assumeIsolated { self.pages[page]?(method, p) } }
  }
}
