// The address book, Siri's intents and Spotlight from Objective-C: a contact with lists is saved, found again with the same lists, written as a card,
// an app's own intent keeps its name, and an entry for the search gets in and out.
#import <Contacts/Contacts.h>
#import <ContactsUI/ContactsUI.h>
#import <CoreSpotlight/CoreSpotlight.h>
#import <Intents/Intents.h>

static int failed;
static void check(BOOL ok, NSString *what) { if (!ok) { failed = 1; printf("FAIL %s\n", what.UTF8String); } }

@interface Chooser : NSObject <CNContactPickerDelegate>
@end
@implementation Chooser
- (void)contactPicker:(CNContactPickerViewController *)picker didSelectContactProperty:(CNContactProperty *)property {}
@end

int main(void) {
  @autoreleasepool {
    CNMutableContact *ada = [CNMutableContact new]; ada.givenName = @"Ada"; ada.familyName = @"Lovelace";
    ada.phoneNumbers = @[[CNLabeledValue labeledValueWithLabel:CNLabelPhoneNumberMobile value:[CNPhoneNumber phoneNumberWithStringValue:@"555 0100"]]];
    ada.emailAddresses = @[[CNLabeledValue labeledValueWithLabel:CNLabelHome value:@"ada@example.com"], [CNLabeledValue labeledValueWithLabel:CNLabelWork value:@"lovelace@example.com"]];
    CNMutablePostalAddress *home = [CNMutablePostalAddress new]; home.city = @"London";
    ada.postalAddresses = @[[CNLabeledValue labeledValueWithLabel:CNLabelHome value:home]];
    NSDateComponents *day = [NSDateComponents new]; day.day = 10; day.month = 12;
    ada.dates = @[[CNLabeledValue labeledValueWithLabel:CNLabelDateAnniversary value:day]];
    CNContactStore *store = [CNContactStore new]; NSError *error = nil;
    CNSaveRequest *save = [CNSaveRequest new]; [save addContact:ada toContainerWithIdentifier:nil];
    check([store executeSaveRequest:save error:&error], @"saves a contact");

    NSArray *keys = @[[CNContactFormatter descriptorForRequiredKeysForStyle:CNContactFormatterStyleFullName], CNContactPhoneNumbersKey, CNContactEmailAddressesKey, CNContactPostalAddressesKey, CNContactDatesKey, [CNContactVCardSerialization descriptorForRequiredKeys]];
    CNContact *found = [[CNContactStore new] unifiedContactsMatchingPredicate:[CNContact predicateForContactsMatchingName:@"Ada"] keysToFetch:keys error:&error].firstObject;
    check([[CNContactFormatter stringFromContact:found style:CNContactFormatterStyleFullName] isEqual:@"Ada Lovelace"], @"finds it by name");
    check(found.phoneNumbers.count == 1 && [found.phoneNumbers.firstObject.value.stringValue isEqual:@"555 0100"], @"its phone number");
    check(found.emailAddresses.count == 2 && [found.emailAddresses[1].value isEqual:@"lovelace@example.com"], @"its addresses");
    check([[CNLabeledValue localizedStringForLabel:found.emailAddresses[0].label] isEqual:@"home"], @"the name of a label");
    check([found.postalAddresses.firstObject.value.city isEqual:@"London"], @"its home");
    check([found.dates.firstObject.value month] == 12, @"its date");
    check([found.emailAddresses[0] isEqual:ada.emailAddresses[0]] && ![found.emailAddresses[0] isEqual:found.emailAddresses[1]], @"compares labeled values");
    __block int seen = 0;
    [store enumerateContactsWithFetchRequest:[[CNContactFetchRequest alloc] initWithKeysToFetch:keys] error:&error usingBlock:^(CNContact *one, BOOL *stop) { seen += [one.familyName isEqual:@"Lovelace"]; }];
    check(seen == 1, @"goes through all");
    NSArray<CNContact *> *read = [CNContactVCardSerialization contactsWithData:[CNContactVCardSerialization dataWithContacts:@[found] error:&error] error:&error];
    check(read.count == 1 && [read[0].emailAddresses[0].value isEqual:@"ada@example.com"] && read[0].phoneNumbers.count == 1, @"a card and back");
    NSData *kept = [NSKeyedArchiver archivedDataWithRootObject:found];
    CNContact *again = [NSKeyedUnarchiver unarchiveObjectWithData:kept];
    check([again.phoneNumbers.firstObject.value.stringValue isEqual:@"555 0100"] && [again.emailAddresses[0].value isEqual:@"ada@example.com"], @"an archive and back");
    check([Chooser conformsToProtocol:@protocol(CNContactPickerDelegate)], @"a delegate of the picker");

    INPerson *person = [[INPerson alloc] initWithPersonHandle:[[INPersonHandle alloc] initWithValue:@"ada@example.com" type:INPersonHandleTypeEmailAddress] nameComponents:nil displayName:@"Ada" image:nil contactIdentifier:nil customIdentifier:nil];
    check([person.displayName isEqual:@"Ada"] && person.personHandle.type == INPersonHandleTypeEmailAddress, @"a person for Siri");
    INIntent *intent = [INIntent new]; intent.suggestedInvocationPhrase = @"Write to Ada";
    INInteraction *interaction = [[INInteraction alloc] initWithIntent:intent response:nil]; interaction.groupIdentifier = @"letters";
    dispatch_semaphore_t done = dispatch_semaphore_create(0); __block BOOL fine = NO;
    [interaction donateInteractionWithCompletion:^(NSError *e) { fine = e == nil; dispatch_semaphore_signal(done); }];
    check(!dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC)) && fine, @"tells Siri what was done");
    fine = NO; [INInteraction deleteInteractionsWithGroupIdentifier:@"letters" completion:^(NSError *e) { fine = e == nil; dispatch_semaphore_signal(done); }];
    check(!dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC)) && fine, @"and takes it back");

    CSSearchableItemAttributeSet *about = [[CSSearchableItemAttributeSet alloc] initWithItemContentType:@"public.text"]; about.title = @"A letter"; about.contentDescription = @"To Ada";
    CSSearchableItem *item = [[CSSearchableItem alloc] initWithUniqueIdentifier:@"letter-1" domainIdentifier:@"letters" attributeSet:about];
    fine = NO; [[CSSearchableIndex defaultSearchableIndex] indexSearchableItems:@[item] completionHandler:^(NSError *e) { fine = e == nil; dispatch_semaphore_signal(done); }];
    check(!dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC)) && fine && CSSearchableIndex.isIndexingAvailable, @"an entry for the search");
    fine = NO; [[CSSearchableIndex defaultSearchableIndex] deleteSearchableItemsWithIdentifiers:@[@"letter-1"] completionHandler:^(NSError *e) { fine = e == nil; dispatch_semaphore_signal(done); }];
    check(!dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC)) && fine, @"and out again");

    check([@"Ein Ärger" localizedStandardContainsString:@"arger"] && [@"Simple NOTE" localizedCaseInsensitiveContainsString:@"note"], @"texts that contain others");
    NSArray *words = @[@"pear", @"Fig", @"apple"];
    NSSortDescriptor *plain = [NSSortDescriptor sortDescriptorWithKey:nil ascending:YES selector:nil], *length = [NSSortDescriptor sortDescriptorWithKey:nil ascending:YES comparator:^NSComparisonResult(NSString *a, NSString *b) { return [@(a.length) compare:@(b.length)]; }];
    check([[words sortedArrayUsingDescriptors:@[plain]] isEqual:@[@"Fig", @"apple", @"pear"]], @"sorts the objects themselves");
    check([[words sortedArrayUsingDescriptors:@[length]].firstObject isEqual:@"Fig"] && [[words sortedArrayUsingDescriptors:@[length.reversedSortDescriptor]].firstObject isEqual:@"apple"], @"sorts with a block, and turned around");
  }
  if (!failed) printf("contacts, intents and search from Objective-C: ok\n");
  return failed;
}
