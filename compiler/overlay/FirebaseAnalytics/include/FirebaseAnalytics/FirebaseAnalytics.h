// Firebase Analytics comes only as a binary for Apple's systems, so apps that use it get this stand-in: the names from Google's public
// documentation, and events that go nowhere. FirebaseAnalytics.m says so once in the app's log.
#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NSString *FIRConsentType NS_TYPED_ENUM NS_SWIFT_NAME(ConsentType);
typedef NSString *FIRConsentStatus NS_TYPED_ENUM NS_SWIFT_NAME(ConsentStatus);
extern FIRConsentType const FIRConsentTypeAdStorage, FIRConsentTypeAnalyticsStorage, FIRConsentTypeAdUserData, FIRConsentTypeAdPersonalization;
extern FIRConsentStatus const FIRConsentStatusGranted, FIRConsentStatusDenied;

NS_SWIFT_NAME(Analytics)
@interface FIRAnalytics : NSObject
- (instancetype)init NS_UNAVAILABLE;
+ (void)logEventWithName:(NSString *)name parameters:(nullable NSDictionary<NSString *, id> *)parameters NS_SWIFT_NAME(logEvent(_:parameters:));
+ (void)setUserPropertyString:(nullable NSString *)value forName:(NSString *)name NS_SWIFT_NAME(setUserProperty(_:forName:));
+ (void)setUserID:(nullable NSString *)userID;
+ (void)setAnalyticsCollectionEnabled:(BOOL)enabled;
+ (void)setSessionTimeoutInterval:(NSTimeInterval)interval;
+ (void)sessionIDWithCompletion:(void (^)(int64_t sessionID, NSError *_Nullable error))completion;
+ (nullable NSString *)appInstanceID;
+ (void)resetAnalyticsData;
+ (void)setDefaultEventParameters:(nullable NSDictionary<NSString *, id> *)parameters;
+ (void)setConsent:(NSDictionary<FIRConsentType, FIRConsentStatus> *)consent;
+ (void)handleEventsForBackgroundURLSession:(NSString *)identifier completionHandler:(nullable void (^)(void))completionHandler;
+ (void)handleOpenURL:(NSURL *)url;
+ (void)handleUserActivity:(id)userActivity;
+ (void)initiateOnDeviceConversionMeasurementWithEmailAddress:(NSString *)emailAddress NS_SWIFT_NAME(initiateOnDeviceConversionMeasurement(emailAddress:));
+ (void)initiateOnDeviceConversionMeasurementWithPhoneNumber:(NSString *)phoneNumber NS_SWIFT_NAME(initiateOnDeviceConversionMeasurement(phoneNumber:));
@end

#define SIM_EVENT(name, value) static NSString *const kFIREvent##name __attribute__((unused, swift_name("AnalyticsEvent" #name))) = value;
#define SIM_PARAMETER(name, value) static NSString *const kFIRParameter##name __attribute__((unused, swift_name("AnalyticsParameter" #name))) = value;
#define SIM_USER_PROPERTY(name, value) static NSString *const kFIRUserProperty##name __attribute__((unused, swift_name("AnalyticsUserProperty" #name))) = value;
SIM_EVENT(AddPaymentInfo, @"add_payment_info")
SIM_EVENT(AddShippingInfo, @"add_shipping_info")
SIM_EVENT(AddToCart, @"add_to_cart")
SIM_EVENT(AddToWishlist, @"add_to_wishlist")
SIM_EVENT(AdImpression, @"ad_impression")
SIM_EVENT(AppOpen, @"app_open")
SIM_EVENT(BeginCheckout, @"begin_checkout")
SIM_EVENT(CampaignDetails, @"campaign_details")
SIM_EVENT(EarnVirtualCurrency, @"earn_virtual_currency")
SIM_EVENT(GenerateLead, @"generate_lead")
SIM_EVENT(JoinGroup, @"join_group")
SIM_EVENT(LevelEnd, @"level_end")
SIM_EVENT(LevelStart, @"level_start")
SIM_EVENT(LevelUp, @"level_up")
SIM_EVENT(Login, @"login")
SIM_EVENT(PostScore, @"post_score")
SIM_EVENT(Purchase, @"purchase")
SIM_EVENT(Refund, @"refund")
SIM_EVENT(RemoveFromCart, @"remove_from_cart")
SIM_EVENT(ScreenView, @"screen_view")
SIM_EVENT(Search, @"search")
SIM_EVENT(SelectContent, @"select_content")
SIM_EVENT(SelectItem, @"select_item")
SIM_EVENT(SelectPromotion, @"select_promotion")
SIM_EVENT(Share, @"share")
SIM_EVENT(SignUp, @"sign_up")
SIM_EVENT(SpendVirtualCurrency, @"spend_virtual_currency")
SIM_EVENT(TutorialBegin, @"tutorial_begin")
SIM_EVENT(TutorialComplete, @"tutorial_complete")
SIM_EVENT(UnlockAchievement, @"unlock_achievement")
SIM_EVENT(ViewCart, @"view_cart")
SIM_EVENT(ViewItem, @"view_item")
SIM_EVENT(ViewItemList, @"view_item_list")
SIM_EVENT(ViewPromotion, @"view_promotion")
SIM_EVENT(ViewSearchResults, @"view_search_results")
SIM_PARAMETER(AchievementID, @"achievement_id")
SIM_PARAMETER(AdFormat, @"ad_format")
SIM_PARAMETER(AdNetworkClickID, @"aclid")
SIM_PARAMETER(AdPlatform, @"ad_platform")
SIM_PARAMETER(AdSource, @"ad_source")
SIM_PARAMETER(AdUnitName, @"ad_unit_name")
SIM_PARAMETER(Affiliation, @"affiliation")
SIM_PARAMETER(Campaign, @"campaign")
SIM_PARAMETER(CampaignID, @"campaign_id")
SIM_PARAMETER(Character, @"character")
SIM_PARAMETER(Content, @"content")
SIM_PARAMETER(ContentType, @"content_type")
SIM_PARAMETER(Coupon, @"coupon")
SIM_PARAMETER(CP1, @"cp1")
SIM_PARAMETER(CreativeFormat, @"creative_format")
SIM_PARAMETER(CreativeName, @"creative_name")
SIM_PARAMETER(CreativeSlot, @"creative_slot")
SIM_PARAMETER(Currency, @"currency")
SIM_PARAMETER(Destination, @"destination")
SIM_PARAMETER(Discount, @"discount")
SIM_PARAMETER(EndDate, @"end_date")
SIM_PARAMETER(ExtendSession, @"extend_session")
SIM_PARAMETER(FlightNumber, @"flight_number")
SIM_PARAMETER(GroupID, @"group_id")
SIM_PARAMETER(Index, @"index")
SIM_PARAMETER(ItemBrand, @"item_brand")
SIM_PARAMETER(ItemCategory, @"item_category")
SIM_PARAMETER(ItemCategory2, @"item_category2")
SIM_PARAMETER(ItemCategory3, @"item_category3")
SIM_PARAMETER(ItemCategory4, @"item_category4")
SIM_PARAMETER(ItemCategory5, @"item_category5")
SIM_PARAMETER(ItemID, @"item_id")
SIM_PARAMETER(ItemListID, @"item_list_id")
SIM_PARAMETER(ItemListName, @"item_list_name")
SIM_PARAMETER(ItemName, @"item_name")
SIM_PARAMETER(Items, @"items")
SIM_PARAMETER(ItemVariant, @"item_variant")
SIM_PARAMETER(Level, @"level")
SIM_PARAMETER(LevelName, @"level_name")
SIM_PARAMETER(Location, @"location")
SIM_PARAMETER(LocationID, @"location_id")
SIM_PARAMETER(MarketingTactic, @"marketing_tactic")
SIM_PARAMETER(Medium, @"medium")
SIM_PARAMETER(Method, @"method")
SIM_PARAMETER(NumberOfNights, @"number_of_nights")
SIM_PARAMETER(NumberOfPassengers, @"number_of_passengers")
SIM_PARAMETER(NumberOfRooms, @"number_of_rooms")
SIM_PARAMETER(Origin, @"origin")
SIM_PARAMETER(PaymentType, @"payment_type")
SIM_PARAMETER(Price, @"price")
SIM_PARAMETER(PromotionID, @"promotion_id")
SIM_PARAMETER(PromotionName, @"promotion_name")
SIM_PARAMETER(Quantity, @"quantity")
SIM_PARAMETER(Score, @"score")
SIM_PARAMETER(ScreenClass, @"screen_class")
SIM_PARAMETER(ScreenName, @"screen_name")
SIM_PARAMETER(SearchTerm, @"search_term")
SIM_PARAMETER(Shipping, @"shipping")
SIM_PARAMETER(ShippingTier, @"shipping_tier")
SIM_PARAMETER(Source, @"source")
SIM_PARAMETER(SourcePlatform, @"source_platform")
SIM_PARAMETER(StartDate, @"start_date")
SIM_PARAMETER(Success, @"success")
SIM_PARAMETER(Tax, @"tax")
SIM_PARAMETER(Term, @"term")
SIM_PARAMETER(TransactionID, @"transaction_id")
SIM_PARAMETER(TravelClass, @"travel_class")
SIM_PARAMETER(Value, @"value")
SIM_PARAMETER(VirtualCurrencyName, @"virtual_currency_name")
SIM_USER_PROPERTY(SignUpMethod, @"sign_up_method")
SIM_USER_PROPERTY(AllowAdPersonalizationSignals, @"allow_personalized_ads")
#undef SIM_EVENT
#undef SIM_PARAMETER
#undef SIM_USER_PROPERTY

NS_ASSUME_NONNULL_END
