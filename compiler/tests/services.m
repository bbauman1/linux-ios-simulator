// Thirty frameworks that frameworks/ has in Swift, as Objective-C code uses them
#import <UIKit/UIKit.h>
#import <AdSupport/AdSupport.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>
#import <BackgroundTasks/BackgroundTasks.h>
#import <ClassKit/ClassKit.h>
#import <ContactsUI/ContactsUI.h>
#import <CoreHaptics/CoreHaptics.h>
#import <CoreML/CoreML.h>
#import <CoreNFC/CoreNFC.h>
#import <EventKitUI/EventKitUI.h>
#import <ExternalAccessory/ExternalAccessory.h>
#import <FileProvider/FileProvider.h>
#import <GameController/GameController.h>
#import <HealthKit/HealthKit.h>
#import <HomeKit/HomeKit.h>
#import <MetricKit/MetricKit.h>
#import <MultipeerConnectivity/MultipeerConnectivity.h>
#import <NaturalLanguage/NaturalLanguage.h>
#import <NetworkExtension/NetworkExtension.h>
#import <PDFKit/PDFKit.h>
#import <PassKit/PassKit.h>
#import <PencilKit/PencilKit.h>
#import <QuickLookThumbnailing/QuickLookThumbnailing.h>
#import <Speech/Speech.h>
#import <VisionKit/VisionKit.h>
#import <WatchConnectivity/WatchConnectivity.h>
static int failed = 0;
static void check(BOOL ok, const char *what) { if (!ok) { failed++; printf("FAIL %s\n", what); } }

// The methods that an app's own objects have for them
@interface Helper : NSObject <CNContactPickerDelegate, CNContactViewControllerDelegate, EKEventEditViewDelegate, MCSessionDelegate, MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate, PKPaymentAuthorizationViewControllerDelegate,
                              PKAddPassesViewControllerDelegate, PDFViewDelegate, PDFDocumentDelegate, NFCNDEFReaderSessionDelegate, PKCanvasViewDelegate, WCSessionDelegate, SFSpeechRecognizerDelegate, HMHomeManagerDelegate>
@property (nonatomic) NSMutableArray<MCPeerID *> *found;
@property (nonatomic) NSData *received;
@property (nonatomic) int matches;
@property (nonatomic) MCSession *session;
@end
@implementation Helper
- (instancetype)init { if ((self = [super init])) _found = [NSMutableArray array]; return self; }
- (void)contactPicker:(CNContactPickerViewController *)picker didSelectContact:(CNContact *)contact {}
- (void)eventEditViewController:(EKEventEditViewController *)controller didCompleteWithAction:(EKEventEditViewAction)action {}
- (void)session:(MCSession *)session peer:(MCPeerID *)peerID didChangeState:(MCSessionState)state {}
- (void)session:(MCSession *)session didReceiveData:(NSData *)data fromPeer:(MCPeerID *)peerID { self.received = data; }
- (void)session:(MCSession *)session didReceiveStream:(NSInputStream *)stream withName:(NSString *)streamName fromPeer:(MCPeerID *)peerID {}
- (void)session:(MCSession *)session didStartReceivingResourceWithName:(NSString *)resourceName fromPeer:(MCPeerID *)peerID withProgress:(NSProgress *)progress {}
- (void)session:(MCSession *)session didFinishReceivingResourceWithName:(NSString *)resourceName fromPeer:(MCPeerID *)peerID atURL:(NSURL *)localURL withError:(NSError *)error {}
- (void)advertiser:(MCNearbyServiceAdvertiser *)advertiser didReceiveInvitationFromPeer:(MCPeerID *)peerID withContext:(NSData *)context invitationHandler:(void (^)(BOOL accept, MCSession *session))invitationHandler { invitationHandler(YES, self.session); }
- (void)browser:(MCNearbyServiceBrowser *)browser foundPeer:(MCPeerID *)peerID withDiscoveryInfo:(NSDictionary<NSString *, NSString *> *)info { [self.found addObject:peerID]; [browser invitePeer:peerID toSession:self.session withContext:nil timeout:10]; }
- (void)browser:(MCNearbyServiceBrowser *)browser lostPeer:(MCPeerID *)peerID {}
- (void)paymentAuthorizationViewControllerDidFinish:(PKPaymentAuthorizationViewController *)controller {}
- (void)paymentAuthorizationViewController:(PKPaymentAuthorizationViewController *)controller didAuthorizePayment:(PKPayment *)payment handler:(void (^)(PKPaymentAuthorizationResult *result))completion {
  completion([[PKPaymentAuthorizationResult alloc] initWithStatus:PKPaymentAuthorizationStatusSuccess errors:nil]);
}
- (void)readerSession:(NFCNDEFReaderSession *)session didInvalidateWithError:(NSError *)error {}
- (void)readerSession:(NFCNDEFReaderSession *)session didDetectNDEFs:(NSArray<NFCNDEFMessage *> *)messages {}
- (void)canvasViewDrawingDidChange:(PKCanvasView *)canvasView {}
- (void)session:(WCSession *)session activationDidCompleteWithState:(WCSessionActivationState)activationState error:(NSError *)error {}
- (void)sessionDidBecomeInactive:(WCSession *)session {}
- (void)sessionDidDeactivate:(WCSession *)session {}
- (void)didMatchString:(PDFSelection *)instance { self.matches++; }
@end
@interface Page : PDFView @end
@implementation Page @end

static BOOL wait_for(BOOL (^done)(void)) { for (int i = 0; i < 250 && !done(); i++) [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]]; return done(); }

static void words(void) {
  NLLanguageRecognizer *guess = [[NLLanguageRecognizer alloc] init]; [guess processString:@"Der Hund schläft heute nicht im Garten, weil es regnet."]; check([guess.dominantLanguage isEqualToString:NLLanguageGerman], "a language");
  NLTokenizer *cut = [[NLTokenizer alloc] initWithUnit:NLTokenUnitWord]; NSString *text = @"Three small words"; cut.string = text; __block int words = 0;
  [cut enumerateTokensInRange:NSMakeRange(0, text.length) usingBlock:^(NSRange range, NLTokenizerAttributes flags, BOOL *stop) { words++; }]; check(words == 3, "words");
  NLTagger *tags = [[NLTagger alloc] initWithTagSchemes:@[NLTagSchemeLanguage]]; tags.string = text; check([tags.dominantLanguage isEqualToString:NLLanguageEnglish], "a tagger's language");
  SFSpeechRecognizer *ears = [[SFSpeechRecognizer alloc] initWithLocale:[NSLocale localeWithLocaleIdentifier:@"en_US"]]; check([ears.locale.localeIdentifier hasPrefix:@"en"] && ears.defaultTaskHint == SFSpeechRecognitionTaskHintUnspecified, "a recognizer");
  SFSpeechAudioBufferRecognitionRequest *ask = [[SFSpeechAudioBufferRecognitionRequest alloc] init]; ask.shouldReportPartialResults = NO; check(!ask.shouldReportPartialResults, "its request");
}
static void documents(Helper *helper) {
  PDFDocument *paper = [[PDFDocument alloc] init]; PDFPage *page = [[PDFPage alloc] init]; [paper insertPage:page atIndex:0]; paper.delegate = helper; check(paper.pageCount == 1 && [paper indexForPage:page] == 0, "a page");
  PDFAnnotation *note = [[PDFAnnotation alloc] initWithBounds:CGRectMake(10, 10, 80, 20) forType:PDFAnnotationSubtypeFreeText withProperties:nil]; note.contents = @"Hi"; [page addAnnotation:note]; check(page.annotations.count == 1 && [page.annotations[0].contents isEqualToString:@"Hi"], "a note");
  PDFDocument *again = [[PDFDocument alloc] initWithData:[paper dataRepresentation]]; check(again.pageCount == 1 && [again pageAtIndex:0].annotations.count == 1, "written and read");
  PKDrawing *drawing = [[PKDrawing alloc] init]; check(CGRectIsEmpty(drawing.bounds) && [[PKDrawing alloc] initWithData:[drawing dataRepresentation] error:nil], "a drawing");
  QLThumbnailGenerationRequest *small = [[QLThumbnailGenerationRequest alloc] initWithFileAtURL:[NSURL fileURLWithPath:@"/tmp/none.txt"] size:CGSizeMake(50, 50) scale:2 representationTypes:QLThumbnailGenerationRequestRepresentationTypeAll]; check(small.scale == 2 && small.size.width == 50, "a small picture");
}
static void health(void) {
  HKHealthStore *store = [[HKHealthStore alloc] init]; HKQuantityType *steps = [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierStepCount]; check([HKHealthStore isHealthDataAvailable] && [steps.identifier isEqualToString:HKQuantityTypeIdentifierStepCount], "steps");
  HKQuantity *many = [HKQuantity quantityWithUnit:[HKUnit countUnit] doubleValue:1200]; NSDate *now = [NSDate date]; HKQuantitySample *walk = [HKQuantitySample quantitySampleWithType:steps quantity:many startDate:now endDate:now];
  check([walk.quantity doubleValueForUnit:[HKUnit countUnit]] == 1200 && [walk.quantityType isEqual:steps], "a sample");
  check([[HKQuantity quantityWithUnit:[HKUnit meterUnitWithMetricPrefix:HKMetricPrefixKilo] doubleValue:2] doubleValueForUnit:[HKUnit meterUnit]] == 2000, "units");
  HKWorkoutConfiguration *run = [[HKWorkoutConfiguration alloc] init]; run.activityType = HKWorkoutActivityTypeRunning; run.locationType = HKWorkoutSessionLocationTypeOutdoor; check(run.activityType == HKWorkoutActivityTypeRunning, "a workout");
  __block int ends = 0; [store saveObject:walk withCompletion:^(BOOL success, NSError *error) { check(!success && error, "no permission yet"); ends++; }];
  [store executeQuery:[[HKSampleQuery alloc] initWithSampleType:steps predicate:nil limit:HKObjectQueryNoLimit sortDescriptors:nil resultsHandler:^(HKSampleQuery *query, NSArray<__kindof HKSample *> *results, NSError *error) { ends++; }]];
  check(wait_for(^BOOL { return ends == 2; }), "answers");
}
static void money(Helper *helper) {
  PKPaymentRequest *bill = [[PKPaymentRequest alloc] init]; bill.merchantIdentifier = @"merchant.x"; bill.countryCode = @"US"; bill.currencyCode = @"USD"; bill.supportedNetworks = @[PKPaymentNetworkVisa, PKPaymentNetworkMasterCard]; bill.merchantCapabilities = PKMerchantCapability3DS;
  bill.paymentSummaryItems = @[[PKPaymentSummaryItem summaryItemWithLabel:@"Tea" amount:[NSDecimalNumber decimalNumberWithString:@"2.50"]]]; check([bill.paymentSummaryItems[0].amount.stringValue isEqualToString:@"2.5"], "a bill");
  check([PKPassLibrary isPassLibraryAvailable] && [[PKPassLibrary alloc] init].passes.count == 0, "passes");
}
static void near(Helper *helper) {
  MCPeerID *me = [[MCPeerID alloc] initWithDisplayName:@"Ada"], *you = [[MCPeerID alloc] initWithDisplayName:@"Bob"]; Helper *other = [[Helper alloc] init];
  helper.session = [[MCSession alloc] initWithPeer:me securityIdentity:nil encryptionPreference:MCEncryptionNone]; other.session = [[MCSession alloc] initWithPeer:you]; helper.session.delegate = helper; other.session.delegate = other;
  MCNearbyServiceAdvertiser *here = [[MCNearbyServiceAdvertiser alloc] initWithPeer:you discoveryInfo:nil serviceType:@"sim-test"]; here.delegate = other; [here startAdvertisingPeer];
  MCNearbyServiceBrowser *look = [[MCNearbyServiceBrowser alloc] initWithPeer:me serviceType:@"sim-test"]; look.delegate = helper; [look startBrowsingForPeers];
  check(wait_for(^BOOL { return helper.session.connectedPeers.count == 1 && other.session.connectedPeers.count == 1; }) && [helper.found.firstObject.displayName isEqualToString:@"Bob"], "someone near");
  NSError *error = nil; [helper.session sendData:[@"hello" dataUsingEncoding:NSUTF8StringEncoding] toPeers:helper.session.connectedPeers withMode:MCSessionSendDataReliable error:&error]; check(!error && wait_for(^BOOL { return other.received.length == 5; }), "a message"); [helper.session disconnect]; [other.session disconnect];
}
static void numbers(void) {
  NSError *error = nil; MLMultiArray *list = [[MLMultiArray alloc] initWithShape:@[@2, @3] dataType:MLMultiArrayDataTypeDouble error:&error]; list[1] = @4.5; check(list.count == 6 && [list[1] doubleValue] == 4.5 && [[list objectForKeyedSubscript:@[@0, @1]] doubleValue] == 4.5, "a list of numbers");
  MLDictionaryFeatureProvider *input = [[MLDictionaryFeatureProvider alloc] initWithDictionary:@{@"x": [MLFeatureValue featureValueWithDouble:2]} error:&error]; check([input featureValueForName:@"x"].doubleValue == 2, "a model's input");
  check(![MLModel modelWithContentsOfURL:[NSURL fileURLWithPath:@"/none.mlmodelc"] error:&error] && error, "no model");
}
static void device(Helper *helper) {
  check(ATTrackingManager.trackingAuthorizationStatus == ATTrackingManagerAuthorizationStatusNotDetermined, "tracking"); check([[ASIdentifierManager sharedManager].advertisingIdentifier.UUIDString hasPrefix:@"00000000"], "no number for ads");
  BGAppRefreshTaskRequest *later = [[BGAppRefreshTaskRequest alloc] initWithIdentifier:@"a.b"]; later.earliestBeginDate = [NSDate dateWithTimeIntervalSinceNow:60]; check([later.identifier isEqualToString:@"a.b"], "a task for later");
  check([GCController controllers] != nil && [EAAccessoryManager sharedAccessoryManager].connectedAccessories.count == 0 && ![NFCNDEFReaderSession readingAvailable] && MXMetricManager.sharedManager != nil, "what is connected");
  if ([WCSession isSupported]) { [WCSession defaultSession].delegate = helper; [[WCSession defaultSession] activateSession]; }
  check([CHHapticEngine capabilitiesForHardware] != nil, "what shakes");
  NEVPNProtocolIKEv2 *way = [[NEVPNProtocolIKEv2 alloc] init]; way.serverAddress = @"a"; check([way.serverAddress isEqualToString:@"a"], "a private network");
}
int main(void) { @autoreleasepool {
  Helper *helper = [[Helper alloc] init]; words(); documents(helper); health(); money(helper); near(helper); numbers(); device(helper);
  printf(failed ? "services: %d failed\n" : "services: ok\n", failed);
} return failed != 0; }
