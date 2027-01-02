// Names of PassKit that Objective-C has as numbers and strings. Swift has types of its own for them.
#import <Foundation/Foundation.h>

#ifndef __swift__
typedef NSString *PKPaymentNetwork;
static PKPaymentNetwork const PKPaymentNetworkAmex __attribute__((unused)) = @"AmEx";
static PKPaymentNetwork const PKPaymentNetworkBancomat __attribute__((unused)) = @"Bancomat";
static PKPaymentNetwork const PKPaymentNetworkBancontact __attribute__((unused)) = @"Bancontact";
static PKPaymentNetwork const PKPaymentNetworkBarcode __attribute__((unused)) = @"Barcode";
static PKPaymentNetwork const PKPaymentNetworkCartesBancaires __attribute__((unused)) = @"CartesBancaires";
static PKPaymentNetwork const PKPaymentNetworkChinaUnionPay __attribute__((unused)) = @"ChinaUnionPay";
static PKPaymentNetwork const PKPaymentNetworkDankort __attribute__((unused)) = @"Dankort";
static PKPaymentNetwork const PKPaymentNetworkDiscover __attribute__((unused)) = @"Discover";
static PKPaymentNetwork const PKPaymentNetworkEftpos __attribute__((unused)) = @"Eftpos";
static PKPaymentNetwork const PKPaymentNetworkElectron __attribute__((unused)) = @"Electron";
static PKPaymentNetwork const PKPaymentNetworkElo __attribute__((unused)) = @"Elo";
static PKPaymentNetwork const PKPaymentNetworkGirocard __attribute__((unused)) = @"Girocard";
static PKPaymentNetwork const PKPaymentNetworkIDCredit __attribute__((unused)) = @"iD";
static PKPaymentNetwork const PKPaymentNetworkInterac __attribute__((unused)) = @"Interac";
static PKPaymentNetwork const PKPaymentNetworkJCB __attribute__((unused)) = @"JCB";
static PKPaymentNetwork const PKPaymentNetworkMada __attribute__((unused)) = @"Mada";
static PKPaymentNetwork const PKPaymentNetworkMaestro __attribute__((unused)) = @"Maestro";
static PKPaymentNetwork const PKPaymentNetworkMasterCard __attribute__((unused)) = @"MasterCard";
static PKPaymentNetwork const PKPaymentNetworkMir __attribute__((unused)) = @"Mir";
static PKPaymentNetwork const PKPaymentNetworkNanaco __attribute__((unused)) = @"Nanaco";
static PKPaymentNetwork const PKPaymentNetworkPagoBancomat __attribute__((unused)) = @"PagoBancomat";
static PKPaymentNetwork const PKPaymentNetworkPostFinance __attribute__((unused)) = @"PostFinanceAG";
static PKPaymentNetwork const PKPaymentNetworkPrivateLabel __attribute__((unused)) = @"PrivateLabel";
static PKPaymentNetwork const PKPaymentNetworkQuicPay __attribute__((unused)) = @"QUICPay";
static PKPaymentNetwork const PKPaymentNetworkSuica __attribute__((unused)) = @"Suica";
static PKPaymentNetwork const PKPaymentNetworkTmoney __attribute__((unused)) = @"T-Money";
static PKPaymentNetwork const PKPaymentNetworkVisa __attribute__((unused)) = @"Visa";
static PKPaymentNetwork const PKPaymentNetworkVPay __attribute__((unused)) = @"VPay";
static PKPaymentNetwork const PKPaymentNetworkWaon __attribute__((unused)) = @"Waon";
typedef NSString *PKContactField;
static PKContactField const PKContactFieldEmailAddress __attribute__((unused)) = @"email", PKContactFieldName __attribute__((unused)) = @"name", PKContactFieldPhoneNumber __attribute__((unused)) = @"phone";
static PKContactField const PKContactFieldPhoneticName __attribute__((unused)) = @"phoneticName", PKContactFieldPostalAddress __attribute__((unused)) = @"post";
typedef NS_OPTIONS(NSUInteger, PKMerchantCapability) {
  PKMerchantCapability3DS = 1, PKMerchantCapabilityEMV = 2, PKMerchantCapabilityCredit = 4, PKMerchantCapabilityDebit = 8, PKMerchantCapabilityInstantFundsOut = 128,
};
typedef NS_OPTIONS(NSUInteger, PKAddressField) {
  PKAddressFieldNone = 0, PKAddressFieldPostalAddress = 1, PKAddressFieldPhone = 2, PKAddressFieldEmail = 4, PKAddressFieldName = 8, PKAddressFieldAll = 15,
};
typedef NS_ENUM(NSInteger, PKPaymentAuthorizationStatus) {
  PKPaymentAuthorizationStatusSuccess, PKPaymentAuthorizationStatusFailure, PKPaymentAuthorizationStatusInvalidBillingPostalAddress, PKPaymentAuthorizationStatusInvalidShippingPostalAddress,
  PKPaymentAuthorizationStatusInvalidShippingContact, PKPaymentAuthorizationStatusPINRequired, PKPaymentAuthorizationStatusPINIncorrect, PKPaymentAuthorizationStatusPINLockout,
};
#endif
