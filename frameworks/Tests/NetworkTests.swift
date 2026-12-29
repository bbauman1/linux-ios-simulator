import Foundation
import Network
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
        let target = SCNetworkReachabilityCreateWithName(nil, "example.com")!
        check(SCNetworkReachabilityGetFlags(target, &flags) && flags == .reachable, "reachable")
        setenv("SIM_NETWORK", "none", 1)
        check(SCNetworkReachabilityGetFlags(target, &flags) && flags.isEmpty, "not reachable")
        unsetenv("SIM_NETWORK")
        print("  this machine: \(NWPathMonitor().currentPath)")
        finish("Network, SystemConfiguration")
    }
}
