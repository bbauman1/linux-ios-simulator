// The ciphers of URLSessionTaskMetrics.swift, from swift-corelibs-foundation
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2020 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See http://swift.org/LICENSE.txt for license information
// See http://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//

public enum tls_ciphersuite_t: UInt16, Sendable {
    case AES_128_GCM_SHA256 = 4865
    case AES_256_GCM_SHA384 = 4866

    case CHACHA20_POLY1305_SHA256 = 4867

    case ECDHE_ECDSA_WITH_3DES_EDE_CBC_SHA = 49160
    case ECDHE_ECDSA_WITH_AES_128_CBC_SHA = 49161
    case ECDHE_ECDSA_WITH_AES_128_CBC_SHA256 = 49187
    case ECDHE_ECDSA_WITH_AES_128_GCM_SHA256 = 49195
    case ECDHE_ECDSA_WITH_AES_256_CBC_SHA = 49162
    case ECDHE_ECDSA_WITH_AES_256_CBC_SHA384 = 49188
    case ECDHE_ECDSA_WITH_AES_256_GCM_SHA384 = 49196
    case ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256 = 52393
    case ECDHE_RSA_WITH_3DES_EDE_CBC_SHA = 49170
    case ECDHE_RSA_WITH_AES_128_CBC_SHA = 49171
    case ECDHE_RSA_WITH_AES_128_CBC_SHA256 = 49191
    case ECDHE_RSA_WITH_AES_128_GCM_SHA256 = 49199
    case ECDHE_RSA_WITH_AES_256_CBC_SHA = 49172
    case ECDHE_RSA_WITH_AES_256_CBC_SHA384 = 49192
    case ECDHE_RSA_WITH_AES_256_GCM_SHA384 = 49200
    case ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 = 52392

    case RSA_WITH_3DES_EDE_CBC_SHA = 10
    case RSA_WITH_AES_128_CBC_SHA = 47
    case RSA_WITH_AES_128_CBC_SHA256 = 60
    case RSA_WITH_AES_128_GCM_SHA256 = 156
    case RSA_WITH_AES_256_CBC_SHA = 53
    case RSA_WITH_AES_256_CBC_SHA256 = 61
    case RSA_WITH_AES_256_GCM_SHA384 = 157
}
