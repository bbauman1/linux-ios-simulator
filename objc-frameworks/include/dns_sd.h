// Apple's DNS service discovery. Every request answers that it isn't supported, as on a network without it. Clean room, from public documentation.
#pragma once
#include <stdint.h>
typedef struct _DNSServiceRef_t *DNSServiceRef;
typedef uint32_t DNSServiceFlags, DNSServiceProtocol;
typedef int32_t DNSServiceErrorType;
enum { kDNSServiceErr_NoError = 0, kDNSServiceErr_Unknown = -65537, kDNSServiceErr_NoSuchName = -65538, kDNSServiceErr_BadParam = -65540, kDNSServiceErr_Unsupported = -65544,
  kDNSServiceErr_NATTraversal = -65557, kDNSServiceErr_DoubleNAT = -65558, kDNSServiceErr_NATPortMappingUnsupported = -65564, kDNSServiceErr_NATPortMappingDisabled = -65565 };
enum { kDNSServiceProtocol_IPv4 = 1, kDNSServiceProtocol_IPv6 = 2, kDNSServiceProtocol_UDP = 16, kDNSServiceProtocol_TCP = 32 };
typedef void (*DNSServiceNATPortMappingReply)(DNSServiceRef service, DNSServiceFlags flags, uint32_t interface, DNSServiceErrorType error, uint32_t externalAddress,
  DNSServiceProtocol protocol, uint16_t internalPort, uint16_t externalPort, uint32_t ttl, void *context);
static inline DNSServiceErrorType DNSServiceNATPortMappingCreate(DNSServiceRef *service, DNSServiceFlags flags, uint32_t interface, DNSServiceProtocol protocol, uint16_t internalPort,
  uint16_t externalPort, uint32_t ttl, DNSServiceNATPortMappingReply reply, void *context) { if (service) *service = 0; return kDNSServiceErr_Unsupported; }
static inline int DNSServiceRefSockFD(DNSServiceRef service) { return -1; }
static inline DNSServiceErrorType DNSServiceProcessResult(DNSServiceRef service) { return kDNSServiceErr_BadParam; }
static inline void DNSServiceRefDeallocate(DNSServiceRef service) {}
