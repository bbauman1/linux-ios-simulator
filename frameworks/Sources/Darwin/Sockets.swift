// Linux declares these as an enumeration and as Int, and Apple's functions take them as they are. Only files that import Darwin itself get these: others
// may be written for Linux too.
@_alwaysEmitIntoClient public var SOCK_STREAM: Int32 { 1 }
@_alwaysEmitIntoClient public var SOCK_DGRAM: Int32 { 2 }
@_alwaysEmitIntoClient public var SOCK_RAW: Int32 { 3 }
@_alwaysEmitIntoClient public var IPPROTO_IP: Int32 { 0 }
@_alwaysEmitIntoClient public var IPPROTO_ICMP: Int32 { 1 }
@_alwaysEmitIntoClient public var IPPROTO_TCP: Int32 { 6 }
@_alwaysEmitIntoClient public var IPPROTO_UDP: Int32 { 17 }
@_alwaysEmitIntoClient public var IPPROTO_IPV6: Int32 { 41 }
@_alwaysEmitIntoClient public var IPPROTO_ICMPV6: Int32 { 58 }
@_alwaysEmitIntoClient public var IPPROTO_RAW: Int32 { 255 }
