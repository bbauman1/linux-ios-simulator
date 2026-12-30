#pragma once
// A device without a SIM card.
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
NS_ASSUME_NONNULL_BEGIN
@interface CTCarrier : NSObject
@property(nonatomic, readonly, nullable) NSString *carrierName, *mobileCountryCode, *mobileNetworkCode, *isoCountryCode;
@property(nonatomic, readonly) BOOL allowsVOIP;
@end
@interface CTTelephonyNetworkInfo : NSObject
@property(nonatomic, readonly, nullable) CTCarrier *subscriberCellularProvider;
@property(nonatomic, readonly, nullable) NSDictionary<NSString *, CTCarrier *> *serviceSubscriberCellularProviders;
@property(nonatomic, readonly, nullable) NSString *currentRadioAccessTechnology, *dataServiceIdentifier;
@property(nonatomic, readonly, nullable) NSDictionary<NSString *, NSString *> *serviceCurrentRadioAccessTechnology;
@property(nonatomic, copy, nullable) void (^subscriberCellularProviderDidUpdateNotifier)(CTCarrier *carrier);
@end
typedef NS_ENUM(NSUInteger, CTCellularDataRestrictedState) { kCTCellularDataRestrictedStateUnknown, kCTCellularDataRestricted, kCTCellularDataNotRestricted };
@interface CTCellularData : NSObject
@property(nonatomic, readonly) CTCellularDataRestrictedState restrictedState;
@property(nonatomic, copy, nullable) void (^cellularDataRestrictionDidUpdateNotifier)(CTCellularDataRestrictedState state);
@end
FOUNDATION_EXPORT NSString *const CTServiceRadioAccessTechnologyDidChangeNotification, *const CTRadioAccessTechnologyGPRS, *const CTRadioAccessTechnologyEdge, *const CTRadioAccessTechnologyWCDMA,
    *const CTRadioAccessTechnologyHSDPA, *const CTRadioAccessTechnologyHSUPA, *const CTRadioAccessTechnologyLTE,
    *const CTRadioAccessTechnologyCDMA1x, *const CTRadioAccessTechnologyCDMAEVDORev0, *const CTRadioAccessTechnologyCDMAEVDORevA, *const CTRadioAccessTechnologyCDMAEVDORevB, *const CTRadioAccessTechnologyeHRPD, *const CTRadioAccessTechnologyNRNSA, *const CTRadioAccessTechnologyNR;
NS_ASSUME_NONNULL_END
