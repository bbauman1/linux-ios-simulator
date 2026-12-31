import class FoundationNetworking.URLSession
import class FoundationNetworking.URLSessionConfiguration
import Foundation
import FoundationNetworking
import Network
import Security
import SystemConfiguration

@main struct Main {
    static func main() async {
        same(NWEndpoint.Host("10.0.0.1"), .ipv4(IPv4Address("10.0.0.1")!), "IPv4"); same(NWEndpoint.Host("example.com"), .name("example.com", nil), "name")
        check(IPv6Address("::ffff:1.2.3.4")?.asIPv4 == IPv4Address("1.2.3.4") && IPv6Address("fe80::1")!.isLinkLocal, "IPv6")
        same("\(NWEndpoint.hostPort(host: "a.b", port: 443))", "a.b:443", "description"); same(NWEndpoint.Port("https"), .https, "service name")

        setenv("SIM_NETWORK", "wifi", 1)
        let monitor = NWPathMonitor()
        same(monitor.currentPath.status, .satisfied, "status"); check(monitor.currentPath.usesInterfaceType(.wifi), "Wi-Fi")
        let path: NWPath = await withCheckedContinuation { c in
            monitor.pathUpdateHandler = { c.resume(returning: $0) }
            monitor.start(queue: DispatchQueue(label: "monitor"))
        }
        check(path.status == .satisfied && !path.isExpensive && path.supportsDNS, "first update")
        monitor.cancel()
        same(NWPathMonitor(requiredInterfaceType: .cellular).currentPath.status, .unsatisfied, "no cellular")

        var flags = SCNetworkReachabilityFlags()
        check(SCError() == 0 && SCNetworkReachabilityCreateWithName(nil, "") == nil && SCError() == 1002, "the last error")
        same(String(cString: SCErrorString(SCError())), "Invalid argument", "its words"); same(SCCopyLastError().localizedDescription, "Invalid argument", "as an error")
        let target = SCNetworkReachabilityCreateWithName(nil, "example.com")!
        check(SCNetworkReachabilityGetFlags(target, &flags) && flags == .reachable, "reachable")
        check(SCError() == kSCStatusOK && String(cString: SCErrorString(SCError())) == "Success!", "no error")
        setenv("SIM_NETWORK", "none", 1)
        check(SCNetworkReachabilityGetFlags(target, &flags) && flags.isEmpty, "not reachable")
        unsetenv("SIM_NETWORK")
        print("  this machine: \(NWPathMonitor().currentPath)")
        await connections()
    let through = URLSessionConfiguration.default; through.proxyConfigurations = [ProxyConfiguration(relayHops: [.init(http2RelayEndpoint: .hostPort(host: "a.example", port: 443))])]
    same(URLSession(configuration: through).configuration.proxyConfigurations.count, 1, "a session keeps its proxies"); check(URLSessionConfiguration.default.proxyConfigurations.isEmpty, "none")
        let browser = NWBrowser(for: .bonjour(type: "_http._tcp", domain: nil), using: NWParameters()), queue = DispatchQueue(label: "browser")
        let states = AsyncStream<NWBrowser.State> { more in browser.stateUpdateHandler = { more.yield($0); if $0 == .cancelled { more.finish() } } }
        browser.start(queue: queue)
        var seen: [NWBrowser.State] = []
        for await state in states { seen.append(state); if state == .ready { browser.cancel() } }
        check(seen == [.ready, .cancelled] && browser.browseResults.isEmpty, "a browser that finds nobody: \(seen)")
        finish("Network, SystemConfiguration")
    }
}

/// Collects what handlers report, and waits for something with a limit of five seconds.
final class Log: @unchecked Sendable {
    private let lock = NSLock(); private var items: [String] = [], bytes = Data()
    func add(_ item: String) { lock.withLock { items.append(item) } }
    func add(_ data: Data) { lock.withLock { bytes.append(data) } }
    func reset() { lock.withLock { items = [] } }
    var all: [String] { lock.withLock { items } }
    var data: Data { lock.withLock { bytes } }
    func wait(_ test: @Sendable (Log) -> Bool) async -> Bool {
        for _ in 0..<500 { if test(self) { return true }; try? await Task.sleep(nanoseconds: 10_000_000) }
        return test(self)
    }
    func wait(for item: String) async -> Bool { await wait { $0.all.contains(item) } }
}

extension Main {
    static let queue = DispatchQueue(label: "app")
    /// A server that sends back what it gets, and closes when the client has finished.
    static func echo(_ parameters: NWParameters, _ log: Log, _ kept: Kept) async throws -> NWListener {
        let listener = try NWListener(using: parameters)
        listener.stateUpdateHandler = { log.add("listener \($0)") }
        listener.newConnectionHandler = { connection in
            kept.add(connection); log.add("accepted")
            connection.start(queue: queue)
            @Sendable func next() {
                connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, isComplete, error in
                    let isLast = isComplete && !parameters.isUDP
                    if data != nil || isLast { connection.send(content: data, contentContext: isLast ? .finalMessage : .defaultMessage, completion: .contentProcessed { _ in }) }
                    if error == nil, !isLast { next() }
                }
            }
            next()
        }
        listener.start(queue: queue)
        sure(await log.wait(for: "listener ready"), "listener ready")
        return listener
    }
    final class Kept: @unchecked Sendable { private let lock = NSLock(); private var list: [NWConnection] = []; func add(_ c: NWConnection) { lock.withLock { list.append(c) } }; func cancel() { lock.withLock { list.forEach { $0.cancel() } } } }

    static func connections() async {
        do {
            // TCP: more than the socket's buffers hold, both ways, in order
            let log = Log(), kept = Kept(), listener = try await echo(.tcp, log, kept)
            check((listener.port?.rawValue ?? 0) > 0, "a port was chosen")
            let tcp = NWProtocolTCP.Options()
            tcp.noDelay = true; tcp.enableKeepalive = true; tcp.keepaliveIdle = 5; tcp.keepaliveCount = 2; tcp.keepaliveInterval = 5; tcp.connectionTimeout = 5
            let connection = NWConnection(host: "127.0.0.1", port: listener.port!, using: NWParameters(tls: nil, tcp: tcp))
            connection.stateUpdateHandler = { log.add("\($0)"); dispatchPrecondition(condition: .onQueue(queue)) }
            connection.viabilityUpdateHandler = { log.add("viable \($0)") }
            let big = Data((0..<8_000_000).map { UInt8(truncatingIfNeeded: $0 &* 31 >> 3) })
            connection.send(content: Data("early ".utf8), completion: .contentProcessed { log.add("sent early \($0 == nil)") })  // before start
            connection.start(queue: queue)
            sure(await log.wait(for: "ready"), "ready"); sure(await log.wait(for: "sent early true"), "sent before start")
            check(log.all.filter { !$0.hasPrefix("l") && $0 != "accepted" }.starts(with: ["preparing"]), "preparing first")
            sure(await log.wait(for: "viable true"), "viable")
            same(connection.currentPath?.remoteEndpoint, .hostPort(host: "127.0.0.1", port: listener.port!), "remote end")
            connection.send(content: big, contentContext: .finalMessage, completion: .contentProcessed { log.add("sent big \($0 == nil)") })
            @Sendable func next() {
                connection.receive(minimumIncompleteLength: 1, maximumLength: 100_000) { data, _, isComplete, error in
                    if let data { log.add(data); if data.count > 100_000 { log.add("too much") } }
                    if isComplete { log.add("complete") } else if error == nil { next() }
                }
            }
            next()
            sure(await log.wait(for: "complete"), "the other side closed"); check(log.data == Data("early ".utf8) + big, "8 MB came back"); check(!log.all.contains("too much"), "maximum length")
            connection.receive(minimumIncompleteLength: 1, maximumLength: 1) { data, _, isComplete, _ in log.add("after \(data?.count ?? -1) \(isComplete)") }
            sure(await log.wait(for: "after -1 true"), "nothing after the end")
            connection.cancel()
            sure(await log.wait(for: "cancelled"), "cancelled")
            connection.send(content: Data([1]), completion: .contentProcessed { log.add("late \($0 == .posix(.ECANCELED))") })
            sure(await log.wait(for: "late true"), "sending after cancel")

            // Exact lengths, and a cancel while a receive waits
            let exact = NWConnection(host: "localhost", port: listener.port!, using: .tcp)
            exact.start(queue: queue)
            exact.receive(minimumIncompleteLength: 4, maximumLength: 4) { data, _, _, _ in log.add("four \(data.map { String(decoding: $0, as: UTF8.self) } ?? "")") }
            exact.receive(minimumIncompleteLength: 2, maximumLength: 2) { data, _, _, _ in log.add("two \(data.map { String(decoding: $0, as: UTF8.self) } ?? "")") }
            exact.send(content: Data("ab".utf8), completion: .idempotent); exact.send(content: Data("cdef".utf8), completion: .idempotent)
            sure(await log.wait(for: "two ef"), "second part"); check(log.all.contains("four abcd"), "first part")
            exact.receive(minimumIncompleteLength: 1, maximumLength: 9) { _, _, _, error in log.add("ended by \(String(describing: error))") }
            exact.cancel()
            sure(await log.wait { $0.all.contains { $0.hasPrefix("ended by") && $0.contains("ECANCELED") || $0.contains("rawValue: 125") } }, "a waiting receive ends")
            let port = listener.port!
            listener.cancel(); kept.cancel()
            sure(await log.wait(for: "listener cancelled"), "listener cancelled")

            // Nobody listens: waiting, as on iOS, and restart() tries again
            let refused = NWConnection(host: "127.0.0.1", port: port, using: .tcp), other = Log()
            refused.stateUpdateHandler = { if case .waiting(let error) = $0 { other.add(error == .posix(.ECONNREFUSED) ? "refused" : "\(error)") } else { other.add("\($0)") } }
            refused.start(queue: queue)
            sure(await other.wait(for: "refused"), "refused")
            refused.restart()
            sure(await other.wait { $0.all.filter { $0 == "refused" }.count == 2 }, "tried again")
            refused.cancel()
            sure(await other.wait(for: "cancelled"), "cancelled while waiting")

            // UDP keeps messages apart
            let datagrams = Log(), peers = Kept(), server = try await echo(.udp, datagrams, peers)
            let udp = NWConnection(host: "127.0.0.1", port: server.port!, using: .udp)
            udp.start(queue: queue)
            for text in ["one", "two", "three"] { udp.receiveMessage { data, _, isComplete, _ in datagrams.add("\(String(decoding: data ?? Data(), as: UTF8.self)) \(isComplete) \(text)") } }
            for text in ["one", "two", "three"] { udp.send(content: Data(text.utf8), completion: .idempotent) }
            sure(await datagrams.wait(for: "three true three"), "datagrams"); check(datagrams.all.contains("one true one") && datagrams.all.contains("two true two"), "in order")
            same(datagrams.all.filter { $0 == "accepted" }.count, 1, "one connection for each peer")
            udp.cancel(); server.cancel(); peers.cancel()

            try await secure()
        } catch { check(false, "\(error)") }
    }
}
extension NWParameters { var isUDP: Bool { defaultProtocolStack.transportProtocol is NWProtocolUDP.Options } }
func sure(_ value: Bool, _ what: String) { check(value, what) }

extension Main {
    /// Against `openssl s_server -rev`, which sends each line back reversed, with certificates made here.
    static func secure() async throws {
        guard FileManager.default.isExecutableFile(atPath: "/usr/bin/openssl") else { return print("  no openssl command: leaving out TLS") }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("tls-\(getpid())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        func openssl(_ line: String) throws -> Process {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/openssl"); process.currentDirectoryURL = folder
            process.arguments = line.split(separator: " ").map(String.init)
            process.standardOutput = FileHandle.nullDevice; process.standardError = FileHandle.nullDevice; process.standardInput = Pipe()
            try process.run()
            return process
        }
        func make(_ line: String) throws { let p = try openssl(line); p.waitUntilExit(); same(p.terminationStatus, 0, line) }
        for (name, days) in [("good", 30), ("other", 30)] { try make("req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -keyout \(name).key -out \(name).pem -days \(days) -subj /CN=localhost -addext subjectAltName=DNS:localhost,IP:127.0.0.1") }
        setenv("SSL_CERT_FILE", folder.appendingPathComponent("good.pem").path, 1)
        defer { unsetenv("SSL_CERT_FILE") }

        // A free port for each server
        func free() async throws -> UInt16 {
            let l = try NWListener(using: .tcp), log = Log()
            l.stateUpdateHandler = { log.add("\($0)") }; l.start(queue: queue)
            sure(await log.wait(for: "ready"), "a free port"); let port = l.port!.rawValue; l.cancel(); sure(await log.wait(for: "cancelled"), "freed")
            return port
        }
        func attempt(_ host: String, _ port: UInt16, _ change: (NWProtocolTLS.Options) -> Void = { _ in }) async -> (NWConnection, Log) {
            let options = NWProtocolTLS.Options(), log = Log()
            change(options)
            for _ in 0..<100 {  // until the server listens
                let c = NWConnection(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port)!, using: NWParameters(tls: options))
                c.stateUpdateHandler = { log.add("\($0)") }
                c.start(queue: queue)
                c.send(content: Data("hello\n".utf8), completion: .contentProcessed { log.add("sent \($0 == nil)") })  // waits for the handshake
                _ = await log.wait { $0.all.contains { $0 == "ready" || $0.hasPrefix("failed") || $0.hasPrefix("waiting") } }
                guard log.all.contains(where: { $0.hasPrefix("waiting") }) else { return (c, log) }
                c.cancel(); try? await Task.sleep(nanoseconds: 50_000_000)
                sure(await log.wait(for: "cancelled"), "cancelled"); log.reset()
            }
            return (NWConnection(host: "x", port: 1, using: .tcp), log)
        }
        let port = try await free(), server = try openssl("s_server -accept \(port) -cert good.pem -key good.key -alpn h2,echo -rev -quiet")
        defer { server.terminate() }
        for version in [tls_protocol_version_t.TLSv12, .TLSv13] {
            let (c, log) = await attempt("localhost", port) {
                sec_protocol_options_add_tls_application_protocol($0.securityProtocolOptions, "echo")
                sec_protocol_options_set_max_tls_protocol_version($0.securityProtocolOptions, version)
            }
            check(log.all.contains("ready"), "TLS ready: \(log.all)")
            c.receive(minimumIncompleteLength: 6, maximumLength: 100) { data, _, _, _ in log.add(data ?? Data()); log.add("got") }
            sure(await log.wait(for: "got"), "answer"); same(String(decoding: log.data, as: UTF8.self), "olleh\n", "encrypted both ways")
            let metadata = (c.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata)?.securityProtocolMetadata
            same(metadata.map(sec_protocol_metadata_get_negotiated_tls_protocol_version), version, "version")
            same(metadata.flatMap { sec_protocol_metadata_get_negotiated_protocol($0) }.map { String(cString: $0) }, "echo", "protocol")
            c.cancel(); sure(await log.wait(for: "cancelled"), "TLS cancelled")
        }
        let (byAddress, log) = await attempt("127.0.0.1", port); check(log.all.contains("ready"), "certificate for an address"); byAddress.cancel()
        let (wrong, wrongLog) = await attempt("localhost", port) { sec_protocol_options_set_tls_server_name($0.securityProtocolOptions, "example.com") }
        check(wrongLog.all.contains { $0.contains("-9843") } && !wrongLog.all.contains("ready"), "another host's certificate: \(wrongLog.all)")
        sure(await wrongLog.wait(for: "sent false"), "nothing sent"); wrong.cancel()

        let second = try await free(), untrusted = try openssl("s_server -accept \(second) -cert other.pem -key other.key -rev -quiet")
        defer { untrusted.terminate() }
        let (stranger, strangerLog) = await attempt("localhost", second)
        check(strangerLog.all.contains { $0.contains("-9807") || $0.contains("-9808") }, "unknown certificate: \(strangerLog.all)"); stranger.cancel()
        let (allowed, allowedLog) = await attempt("localhost", second) { sec_protocol_options_set_peer_authentication_required($0.securityProtocolOptions, false) }
        check(allowedLog.all.contains("ready"), "allowed by the app"); allowed.cancel()

        // The app decides itself, as those that pin a certificate do. It takes its time, and nothing may go through before.
        for yes in [true, false] {
            let seen = Log()
            let (pinned, pinnedLog) = await attempt("localhost", second) {
                sec_protocol_options_set_verify_block($0.securityProtocolOptions, { about, trust, done in
                    let real = sec_trust_copy_ref(trust).takeRetainedValue(), chain = SecTrustCopyCertificateChain(real) as? [SecCertificate] ?? []
                    var direct = 0; sec_protocol_metadata_access_peer_certificate_chain(about) { _ = sec_certificate_copy_ref($0).takeRetainedValue(); direct += 1 }
                    seen.add("\(chain.first.flatMap { SecCertificateCopySubjectSummary($0) } ?? "?") \(direct) \(SecTrustEvaluateWithError(real, nil))")
                    nonisolated(unsafe) let done = done
                    queue.asyncAfter(deadline: .now() + 0.2) { seen.add("answers"); done(yes); done(!yes) }
                }, queue)
            }
            same(seen.all, ["localhost 1 false", "answers"], "asked once, with the certificate"); same(pinnedLog.all.contains("ready"), yes, "the app's answer: \(pinnedLog.all)")
            if yes {
                pinned.receive(minimumIncompleteLength: 6, maximumLength: 100) { data, _, _, _ in pinnedLog.add(data ?? Data()); pinnedLog.add("got") }
                sure(await pinnedLog.wait(for: "got"), "answer"); same(String(decoding: pinnedLog.data, as: UTF8.self), "olleh\n", "encrypted both ways")
            } else { sure(await pinnedLog.wait(for: "sent false"), "nothing sent"); check(pinnedLog.all.contains { $0.contains("-9807") }, "why: \(pinnedLog.all)") }
            pinned.cancel()
        }

        // An app's own server, with a key of each kind
        try make("req -x509 -newkey rsa:2048 -nodes -keyout rsa.key -out rsa.pem -days 30 -subj /CN=localhost -addext subjectAltName=DNS:localhost")
        func identity(_ name: String) throws -> SecIdentity {
            try make("pkcs12 -export -in \(name).pem -inkey \(name).key -out \(name).p12 -passout pass:x")
            var items: CFArray?; same(SecPKCS12Import(try Data(contentsOf: folder.appendingPathComponent("\(name).p12")) as NSData, ["passphrase": "x"] as NSDictionary, &items), errSecSuccess, "identity \(name)")
            return ((items as? [[String: Any]])?.first?["identity"] as? SecIdentity)!
        }
        func serve(_ change: (sec_protocol_options_t) -> Void) async -> (NWListener, Log) {
            let options = NWProtocolTLS.Options(), log = Log(); change(options.securityProtocolOptions)
            let listener = try! NWListener(using: NWParameters(tls: options)); listener.stateUpdateHandler = { log.add("listener \($0)") }
            listener.newConnectionHandler = { c in
                c.stateUpdateHandler = { log.add("\($0)") }; c.start(queue: queue)
                @Sendable func echo() { c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { data, _, isOver, error in if let data { c.send(content: data, completion: .contentProcessed { _ in }) }; if !isOver && error == nil { echo() } } }
                echo()
            }
            listener.start(queue: queue); _ = await log.wait { $0.all.contains { $0.hasPrefix("listener") } }; return (listener, log)
        }
        let own = try identity("good"), rsa = try identity("rsa")
        let (bare, bareLog) = await serve { _ in }; check(bareLog.all.contains { $0.contains("-9800") }, "a server needs a certificate: \(bareLog.all)"); bare.cancel()
        for (one, trusts) in [(own, true), (rsa, false)] {
            let (listener, _) = await serve { sec_protocol_options_set_local_identity($0, sec_identity_create(one)!); sec_protocol_options_add_tls_application_protocol($0, "echo") }
            let (c, log) = await attempt("localhost", listener.port!.rawValue) { sec_protocol_options_add_tls_application_protocol($0.securityProtocolOptions, "h2"); sec_protocol_options_add_tls_application_protocol($0.securityProtocolOptions, "echo"); sec_protocol_options_set_peer_authentication_required($0.securityProtocolOptions, trusts) }
            check(log.all.contains("ready"), "own server: \(log.all)")
            let big = Data((0..<300_000).map { UInt8(truncatingIfNeeded: $0 &* 7) })
            c.send(content: big, completion: .contentProcessed { _ in }); c.receive(minimumIncompleteLength: big.count + 6, maximumLength: 1 << 20) { data, _, _, _ in log.add(data ?? Data()); log.add("got") }
            sure(await log.wait(for: "got"), "answer of the own server"); same(log.data, Data("hello\n".utf8) + big, "all of it, in order")
            same((c.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata)?.securityProtocolMetadata.negotiated, "echo", "protocol of both"); c.cancel(); listener.cancel()
        }
        // A server that wants to know who comes
        for (who, answer) in [(own as SecIdentity?, true), (rsa, false), (nil, false)] {
            let seen = Log(), (listener, serverLog) = await serve {
                sec_protocol_options_set_local_identity($0, sec_identity_create_with_certificates(own, [] as NSArray)!); sec_protocol_options_set_peer_authentication_required($0, true)
                sec_protocol_options_set_verify_block($0, { _, trust, done in
                    let name = (SecTrustCopyCertificateChain(sec_trust_copy_ref(trust).takeRetainedValue()) as? [SecCertificate])?.first.map { SecCertificateCopyData($0) as Data }
                    var mine: SecCertificate?; SecIdentityCopyCertificate(own, &mine); seen.add("asked"); done(name == mine.map { SecCertificateCopyData($0) as Data })
                }, queue)
            }
            let (c, log) = await attempt("localhost", listener.port!.rawValue) { if let who { sec_protocol_options_set_local_identity($0.securityProtocolOptions, sec_identity_create(who)!) } }
            c.receive(minimumIncompleteLength: 6, maximumLength: 100) { data, _, _, _ in log.add(data ?? Data()); log.add("got") }
            _ = await log.wait(for: "got"); same(log.data.count, answer ? 6 : 0, "client's certificate: \(serverLog.all)"); same(seen.all, who == nil ? [] : ["asked"], "asked about the client"); c.cancel(); listener.cancel()
        }
    }
}
extension SecProtocolMetadata { var negotiated: String? { sec_protocol_metadata_get_negotiated_protocol(self).map { String(cString: $0) } } }
