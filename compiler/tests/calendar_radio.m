// Calendars and Bluetooth, which frameworks/ has in Swift, from Objective-C
#import <CoreBluetooth/CoreBluetooth.h>
#import <EventKit/EventKit.h>
static int failed = 0;
static void check(BOOL ok, const char *what) { if (!ok) { failed++; printf("FAIL %s\n", what); } }
@interface Radio : NSObject <CBCentralManagerDelegate, CBPeripheralDelegate>
@property (nonatomic) CBManagerState state;
@end
@implementation Radio
- (void)centralManagerDidUpdateState:(CBCentralManager *)central {
  self.state = central.state; if (central.state == CBManagerStatePoweredOn) [central scanForPeripheralsWithServices:@[[CBUUID UUIDWithString:@"180D"]] options:@{CBCentralManagerScanOptionAllowDuplicatesKey: @NO}];
}
- (void)centralManager:(CBCentralManager *)central didDiscoverPeripheral:(CBPeripheral *)peripheral advertisementData:(NSDictionary<NSString *, id> *)data RSSI:(NSNumber *)strength { peripheral.delegate = self; [central connectPeripheral:peripheral options:nil]; }
- (void)peripheral:(CBPeripheral *)peripheral didDiscoverServices:(NSError *)error { for (CBService *service in peripheral.services) [peripheral discoverCharacteristics:nil forService:service]; }
- (void)peripheral:(CBPeripheral *)peripheral didUpdateValueForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {}
@end
int main(void) { @autoreleasepool {
  EKEventStore *store = [[EKEventStore alloc] init]; dispatch_semaphore_t asked = dispatch_semaphore_create(0);
  [store requestFullAccessToEventsWithCompletion:^(BOOL granted, NSError *error) { dispatch_semaphore_signal(asked); }];
  check(dispatch_semaphore_wait(asked, dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC)) == 0, "an answer");
  EKAuthorizationStatus status = [EKEventStore authorizationStatusForEntityType:EKEntityTypeEvent];
  EKEvent *event = [EKEvent eventWithEventStore:store];
  event.title = [NSUUID UUID].UUIDString; event.startDate = [NSDate date]; event.endDate = [event.startDate dateByAddingTimeInterval:3600]; event.allDay = NO;
  event.calendar = store.defaultCalendarForNewEvents; [event addAlarm:[EKAlarm alarmWithRelativeOffset:-300]];
  [event addRecurrenceRule:[[EKRecurrenceRule alloc] initRecurrenceWithFrequency:EKRecurrenceFrequencyWeekly interval:2 end:[EKRecurrenceEnd recurrenceEndWithOccurrenceCount:4]]];
  check(event.alarms.firstObject.relativeOffset == -300 && !event.isAllDay && event.recurrenceRules.firstObject.recurrenceEnd.occurrenceCount == 4, "an event");
  NSError *error = nil; BOOL saved = [store saveEvent:event span:EKSpanThisEvent commit:YES error:&error];
  check(saved == (status == EKAuthorizationStatusFullAccess) && saved == (error == nil), "saved where that is allowed");
  NSPredicate *days = [store predicateForEventsWithStartDate:event.startDate endDate:[event.startDate dateByAddingTimeInterval:40 * 86400] calendars:nil];
  NSUInteger found = 0; for (EKEvent *one in [store eventsMatchingPredicate:days]) found += [one.title isEqualToString:event.title];
  check(found == (saved ? 3 : 0), "found again, every two weeks");
  EKReminder *reminder = [EKReminder reminderWithEventStore:store]; reminder.title = @"Milk"; reminder.completed = YES; check(reminder.isCompleted && reminder.completionDate, "a reminder");
  check([EKErrorDomain isEqualToString:@"EKErrorDomain"] && EKErrorEventNotMutable == 0, "errors");
  Radio *radio = [[Radio alloc] init]; CBCentralManager *central = [[CBCentralManager alloc] initWithDelegate:radio queue:dispatch_get_global_queue(0, 0)];
  for (int i = 0; i < 100 && radio.state == CBManagerStateUnknown; i++) [NSThread sleepForTimeInterval:0.02];
  check(radio.state != CBManagerStateUnknown && radio.state == central.state, "the radio's state");
  check([CBPeripheralManager instancesRespondToSelector:@selector(respondToRequest:withResult:)] && CBATTErrorReadNotPermitted == 2 && CBErrorNotConnected == 3, "answers and errors");
  check([[CBUUID UUIDWithString:@"180D"].UUIDString isEqualToString:@"180D"] && (CBCharacteristicPropertyRead | CBCharacteristicPropertyNotify) == 0x12, "names of services");
  printf(failed ? "calendars and Bluetooth: %d failed\n" : "calendars and Bluetooth: ok\n", failed);
} return failed != 0; }
