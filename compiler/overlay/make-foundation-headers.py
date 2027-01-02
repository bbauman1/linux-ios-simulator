#!/usr/bin/env python3
"""Write a Swift-facing copy of GNUstep's Foundation headers.

usage: make-foundation-headers.py GNUSTEP_INCLUDE_DIR OUTPUT_DIR

GNUstep declares most getters as plain methods and says nothing about nil.
Apple's documented Swift interface has them as properties, and non-optional
unless stated. This script turns zero-argument getters into @property (a
getter method satisfies one, so binaries are unaffected), marks each header
assume-nonnull, and marks the documented exceptions nullable.
"""
import os, re, shutil, sys

# Zero-argument methods that are actions or factories, not properties.
METHODS = set('''
self class superclass_ copy mutableCopy init retain release autorelease dealloc finalize zone load
abortParsing acceptConnectionInBackgroundAndNotify autoContentAccessingProxy beginContentAccess
beginEditing beginLoadInBackground beginUndoGrouping breakLock broadcast cancel cancelAllOperations
cancelLoadInBackground cleanPathCache close closeFile collectExhaustively collectIfNeeded compact
configureAsServer connectionForProxy decodeDataObject decodeObject decodePoint decodePortObject
decodePropertyList decodeRect decodeSize detach disable disableSuddenTermination
disableUndoRegistration disableUpdates discardContentIfPossible dispatch drain emptyPool enable
enableMultipleThreads enableSuddenTermination enableUndoRegistration enableUpdates endContentAccess
endEditing endLoadInBackground endUndoGrouping fileAttributes fileCreationDate fileExtensionHidden
fileGroupOwnerAccountID fileGroupOwnerAccountName fileHFSCreatorCode fileHFSTypeCode
fileIsAppendOnly fileIsImmutable fileModificationDate fileOwnerAccountID fileOwnerAccountName
filePosixPermissions fileReferenceURL fileSize fileSystemFileNumber fileSystemNumber fileType
finishDecoding finishEncoding finishTasksAndInvalidate fire flushCachedData indexPathByRemovingLastIndex
initToMemory interrupt invalidate invalidateAndCancel invert invoke isContentDiscarded isFileReferenceURL
isProxy keyEnumerator_ launch loadInBackground loadInForeground lock lossyCString cString main
nextNode nextObject open parse pause persistentDomainNames port_ presentedItemDidChange previousNode
publish readDataToEndOfFile readInBackgroundAndNotify readToEndOfFileInBackgroundAndNotify redo
removeAllActions removeAllCachedResponses removeAllDeliveredNotifications removeAllIndexes
removeAllObjects removeLastObject resignCurrent resolve resume retainArguments run runInNewThread
scheduleInRunLoop searchForAllDomains searchForBrowsableDomains searchForRegistrationDomains
seekToEndOfFile serializedRepresentation_ signal skipDescendents skipDescendants sslAccept sslConnect
sslDisconnect start startLoading startMonitoring startQuery stop stopLoading stopMonitoring stopQuery
suspend synchronize synchronizeFile terminate tryLock undo undoNestedGroup unload unlock unpublish
wait waitForDataInBackgroundAndNotify waitUntilAllOperationsAreFinished waitUntilExit waitUntilFinished
retainCount attributeKeys toManyRelationshipKeys toOneRelationshipKeys
objectEnumerator reverseObjectEnumerator
'''.split())
CLASS_METHODS = METHODS | set('''
alloc new allocWithZone array data date dictionary set string orderedSet indexSet pipe port document
UUID null exit initialize description anonymousListener serviceListener distantObject
currentConversation defaultCStringEncoding_ flushHostCache freeCache invalidateClassDescriptionCache
outputStreamToMemory resetStandardUserDefaults resetSystemTimeZone sharedInstance transform
allowsReverseTransformation transformedValueClass useStoredAccessor valueTransformerNames version
strongObjectsPointerArray weakObjectsPointerArray strongToStrongObjectsMapTable
strongToWeakObjectsMapTable weakToStrongObjectsMapTable weakToWeakObjectsMapTable weakObjectsHashTable
isMultiThreaded threadPriority expressionForEvaluatedObject baseUnit classForKeyedUnarchiver
currentHost localHost defaultFormatterBehavior mainRunLoop_ tracedCondition tracedLock
tracedRecursiveLock
'''.split())
# Getters documented as optional.
NULLABLE = set('''
firstObject lastObject anyObject infoDictionary localizedInfoDictionary bundleIdentifier executablePath
executableURL resourcePath resourceURL privateFrameworksPath privateFrameworksURL builtInPlugInsPath
builtInPlugInsURL principalClass developmentLocalization localizedFailureReason
localizedRecoverySuggestion localizedRecoveryOptions recoveryAttempter object userInfo_ delegate
target undoActionName_ fireDate_ scheme host port user password path_ query fragment baseURL
pathExtension lastPathComponent pathComponents parameterString resourceSpecifier relativePath
URLByDeletingLastPathComponent URLByDeletingPathExtension URLByResolvingSymlinksInPath
URLByStandardizingPath filePathURL standardizedURL URL string_ percentEncodedFragment percentEncodedHost
percentEncodedPassword percentEncodedPath_ percentEncodedQuery percentEncodedQueryItems
percentEncodedUser queryItems HTTPBody HTTPBodyStream HTTPMethod allHTTPHeaderFields mainDocumentURL
MIMEType suggestedFilename textEncodingName completionBlock name streamError currentQueue
currentHandler regularExpression replacementString components date duration_ superclass
stringByRemovingPercentEncoding UTF8String reason_ currentRequest originalRequest response error
taskDescription cachedResponse locale calendar timeZone languageCode countryCode scriptCode
variantCode currencyCode currencySymbol nextDaylightSavingTimeTransition propertyList
observationInfo minimum maximum multiplier nilSymbol zeroSymbol undoRegistrationToken
twoDigitStartDate defaultDate gregorianStartDate comment commentURL expiresDate portList properties
charactersToBeSkipped expression pattern_ customSelector_ currentMode givenName familyName middleName
namePrefix nameSuffix nickname phoneticRepresentation estimatedTimeRemaining cancellationHandler
currentProgress pausingHandler resumingHandler parserError publicID systemID standardInput standardOutput standardError launchPath arguments environment
'''.split())
# Whole declarations documented as returning an optional.
NULLABLE_SELECTORS = [r'objectForKey:', r'nextObject;', r'valueFor(Undefined)?Key(Path)?:', r'member:', r'\banyObject;', r'keyEnumerator_',
  r'(string|array|dictionary|data|URL)ForKey:', r'objectForInfoDictionaryKey:', r'(path|URL)ForResource:',
  r'dataUsingEncoding:', r'initWithData:.*encoding:', r'init(With)?ContentsOf(File|URL):',
  r'(string|data|array|dictionary)WithContentsOf(File|URL):', r'initWithString:.*URL', r'URLWithString:',
  r'dateFromString:', r'numberFromString:', r'cStringUsingEncoding:', r'bundleWith(Path|Identifier|URL):',
  r'initWithPath:', r'contentsAtPath:', r'contentsOfDirectory', r'attributesOfItem', r'propertyListWithData:',
  r'dataWithPropertyList:', r'JSONObjectWith', r'dataWithJSONObject:', r'performSelector:', r'initWithCString:',
  r'initWithBytes:.*encoding:', r'decodeObjectForKey:', r'decodeObjectOfClass', r'stringForObjectValue:',
  r'URLForDirectory:', r'timeZoneWith(Name|Abbreviation):', r'initWithName:', r'firstMatchInString:', r'operand;', r'URLForAuxiliaryExecutable:', r'initWithContentsOf', r'initWithCoder:', r'inputStream', r'initWithPattern:',
  r'decode(Object|PropertyList);', r'unarchiveObjectWith(Data|File):', r'valueForUndefinedKey:', r'awakeAfterUsingCoder:', r'replacementObjectFor(Coder|KeyedArchiver):', r'willEncodeObject:',
  r'propertyForKey:.*inRequest:', r'cachedResponseForRequest:', r'limitDateForMode:', r'classNamed:', r'componentsToDisplayForPath:', r'fileType;', r'editingStringForObjectValue:', r'ransformedValue:', r'valueForAttribute:', r'stringByAppendingPathExtension:']
# Arguments documented as accepting nil, by keyword.
NULL_ARGS = r'(object|userInfo|forKey_|options_|ofType|inDirectory|locale|defaultValue|value|table|with|withObject|argument|target|context|queue|usingBlock_|attributes|relativeToURL|delegate|delegateQueue|contents)'

GETTER = re.compile(r'^([-+])\s*\(((?:[^()]|\([^()]*\))*)\)\s*(\w+)\s*;(.*)$')
SETTER = re.compile(r'^([-+])\s*\(void\)\s*set(\w+)\s*:\s*\(((?:[^()]|\([^()]*\))*)\)\s*\w+\s*;')
OPEN = re.compile(r'^@(interface|protocol)\b(?!.*;\s*$)')

def is_object(t): return bool(re.search(r'\*\s*$|^\s*(id|Class|instancetype)\b|\^', t)) and '**' not in t

def plain(t): return re.sub(r'\bnullable\s+', '', t).strip()

def convert(text):
    lines, out, i = text.split('\n'), [], 0
    while i < len(lines):
        if not OPEN.match(lines[i]): out.append(lines[i]); i += 1; continue
        j = i
        while j < len(lines) and not lines[j].startswith('@end'): j += 1
        block = lines[i:j]
        setters = {}
        for l in block:
            m = SETTER.match(l)
            if m: setters[(m[1], m[2][0].lower() + m[2][1:])] = setters[(m[1], m[2])] = plain(m[3])
        done, seen = set(), set()
        for l in block:
            m = GETTER.match(l)
            if m:
                sign, t, name, rest = m[1], plain(m[2]), m[3], m[4]
                skip = CLASS_METHODS if sign == '+' else METHODS
                if t not in ('void', 'oneway void', 'instancetype', 'IBAction') and name not in skip and '^' not in t \
                        and '(' not in t and (sign, name) not in seen:
                    seen.add((sign, name))
                    attrs = ['class'] if sign == '+' else []
                    pname = name
                    if re.match(r'is[A-Z]', name) and t == 'BOOL':
                        short = name[2:] if name[2:4].isupper() else name[2].lower() + name[3:]
                        # Objective-C synthesizes `finished`, not `isFinished`. Swift calls the property by its getter.
                        if setters.get((sign, short)) == t or not re.search(r'^[-+]\s*\([^)]*\)\s*' + short + r'\s*;', '\n'.join(block), re.M):
                            pname = short
                            attrs.append('getter=' + name)
                    st = setters.get((sign, pname)) or setters.get((sign, name))
                    attrs.append('readwrite' if st == t else 'readonly')
                    attrs.append('nonatomic')
                    if st == t and re.match(r'(id\b|NS(?!Zone)\w+(<.*>)?\s*\*$)', t):
                        attrs.append('copy' if 'NSString' in t else 'strong')
                    if is_object(t) or t in ('const char*', 'const char *'):
                        attrs.append('nullable' if name in NULLABLE or 'nullable' in m[2] else 'nonnull')
                    if st == t: done.add((sign, pname))
                    out.append(f"@property ({', '.join(a for a in attrs if a)}) {t} {pname};{rest}")
                    continue
            m = SETTER.match(l)
            if m and (m[1], m[2][0].lower() + m[2][1:]) in done: continue
            if re.match(r'^[-+]\s*\(', l):
                body = l
                if any(re.search(p, l) for p in NULLABLE_SELECTORS):
                    body = re.sub(r'^([-+]\s*)\((?!void|BOOL|nullable|NS\w*Integer|double|float|int)', r'\1(nullable ', body, count=1)
                l = body
            l = re.sub(r'\b' + NULL_ARGS + r':\s*\((?=[^()]*(\*\s*|\bid\b[^()]*)\))(?!nullable|out|inout|const)', r'\1: (nullable ', l)
            out.append(l)
        i = j
    return '\n'.join(out)

# Classes that Swift imports as its own value types.
BRIDGED = {'NSString': 'String', 'NSArray': 'Array', 'NSDictionary': 'Dictionary', 'NSSet': 'Set',
           'NSError': 'Error'}
# Value types that come from swift-foundation's FoundationEssentials module.
VALUES = {'NSData': 'Data', 'NSDate': 'Date', 'NSURL': 'URL', 'NSUUID': 'UUID', 'NSIndexPath': 'IndexPath', 'NSLocale': 'Locale',
          'NSTimeZone': 'TimeZone', 'NSCalendar': 'Calendar', 'NSDateComponents': 'DateComponents', 'NSDateInterval': 'DateInterval',
          'NSURLComponents': 'URLComponents', 'NSURLQueryItem': 'URLQueryItem', 'NSNotification': 'Foundation.Notification',
          'NSCharacterSet': 'Foundation.CharacterSet', 'NSIndexSet': 'Foundation.IndexSet', 'NSURLRequest': 'Foundation.URLRequest'}
NAMES = {**{k: 'Swift.' + v for k, v in BRIDGED.items()}, **{k: (v if '.' in v else 'FoundationEssentials.' + v) for k, v in VALUES.items()}}

def bridge(text):
    for objc, swift in NAMES.items():
        # A definition names its superclass; a category doesn't.
        text = re.sub(r'^@interface(?=\s+(?:' + objc + r'\s*:|GS_GENERIC_CLASS\(\s*' + objc + r'\b[^()]*\)\s*:))',
                      f'__attribute__((swift_bridge("{swift}")))\n@interface', text, flags=re.M)
    # Apple leaves the key type unbounded in the class's own parameter list.
    return re.sub(r'\bKeyT\s*:\s*id<NSCopying>', 'KeyT', text)

NUMBER = {  # selector suffix: (Swift getter, Objective-C getter)
    'Bool': ('boolValue', 'boolValue'), 'Char': ('int8Value', 'charValue'), 'Double': ('doubleValue', 'doubleValue'),
    'Float': ('floatValue', 'floatValue'), 'Int': ('int32Value', 'intValue'), 'LongLong': ('int64Value', 'longLongValue'),
    'Short': ('int16Value', 'shortValue'), 'UnsignedChar': ('uint8Value', 'unsignedCharValue'),
    'UnsignedInt': ('uint32Value', 'unsignedIntValue'), 'UnsignedLongLong': ('uint64Value', 'unsignedLongLongValue'),
    'UnsignedShort': ('uint16Value', 'unsignedShortValue'), 'Integer': ('intValue', 'integerValue'),
    'UnsignedInteger': ('uintValue', 'unsignedIntegerValue'), 'Long': (None, 'longValue'), 'UnsignedLong': (None, 'unsignedLongValue')}
UNAVAILABLE = '__attribute__((availability(swift, unavailable)))'

def numbers(text):
    """NSNumber(value:) and the Swift getter names."""
    for suffix, (swift, getter) in NUMBER.items():
        init = '__attribute__((swift_name("init(value:)")))' if swift else UNAVAILABLE
        text = re.sub(r'^(\+ \(NSNumber\*\)\s*numberWith' + suffix + r':[^;]*);', r'\1 ' + init + ';', text, flags=re.M)
        name = f'__attribute__((swift_name("{swift}")))' if swift else UNAVAILABLE
        if swift != getter:
            text = re.sub(r'^(@property [^;]*\b' + getter + r');', r'\1 ' + name + ';', text, flags=re.M)
    return text

def enums(text):
    """`enum {...}; typedef NSUInteger Name;` becomes a real enum or option set."""
    def one(m):
        body, ty, name = m[1], m[2], m[3]
        flags = '<<' in body or re.search(r'(Options|Mask|Flags)$', name)
        if name == 'NSStringEncoding':  # Swift sees the encodings as whole numbers, as with Apple's. Their type keeps its 32 bits, which GNUstep was compiled with.
            return f'#ifdef __swift__\nenum : unsigned long {{{body}}};\ntypedef enum _NSStringEncoding : unsigned int {{ _SIMSomeStringEncoding }} NSStringEncoding;\n#else\n{m[0]}\n#endif'
        return f'typedef {"NS_OPTIONS" if flags else "NS_ENUM"}({ty}, {name}) {{{body}}};'
    text = re.sub(r'^(?:typedef\s+)?enum\s*(?:_?\w+\s*)?\{([^{}]*)\}\s*;\s*typedef\s+(NSU?Integer)\s+(\w+)\s*;', one, text, flags=re.M)
    return re.sub(r'^typedef\s+enum\s*(?:\w+\s*)?\{([^{}]*)\}\s*(\w+)\s*;',
                  lambda m: one([m[0], m[1], 'NSUInteger', m[2]]), text, flags=re.M)

ENUM_MACROS = """
#undef NS_ENUM
#undef NS_OPTIONS
#undef _GS_NAMED_ENUM
#define _GS_NAMED_ENUM(ty, name) enum __attribute__((enum_extensibility(open))) name : ty name; enum name : ty
#define NS_ENUM(...) _GS_GET_ENUM_MACRO(__VA_ARGS__,_GS_NAMED_ENUM,_GS_ANON_ENUM)(__VA_ARGS__)
#ifdef __cplusplus  // As with Apple: in C++ they are plain numbers, which shifts and `|` give.
#define NS_OPTIONS(ty, name) ty name; enum : ty
#else
#define NS_OPTIONS(ty, name) enum __attribute__((flag_enum,enum_extensibility(open))) name : ty name; enum name : ty
#endif
"""

# Types whose values GNUstep declares away from the typedef: (header, type, how the value names start).
LOOSE = [('NSHTTPCookieStorage.h', 'NSHTTPCookieAcceptPolicy', 'NSHTTPCookieAcceptPolicyAlways'), ('NSURLRequest.h', 'NSURLRequestCachePolicy', 'NSURLRequestUseProtocolCachePolicy'), ('NSJSONSerialization.h', 'NSJSONReadingOptions', 'NSJSONReading'), ('NSJSONSerialization.h', 'NSJSONWritingOptions', 'NSJSONWriting'),
         ('NSPropertyList.h', 'NSPropertyListFormat', 'NSPropertyListOpenStepFormat'), ('NSPropertyList.h', 'NSPropertyListMutabilityOptions', 'NSPropertyList(Immutable|Mutable)'),
         ('NSRegularExpression.h', 'NSRegularExpressionOptions', None), ('NSRegularExpression.h', 'NSMatchingFlags', None),
         ('NSRegularExpression.h', 'NSMatchingOptions', None),
         ('NSPathUtilities.h', 'NSSearchPathDirectory', 'NSApplicationDirectory'), ('NSPathUtilities.h', 'NSSearchPathDomainMask', 'NSUserDomainMask'),
         ('NSCalendar.h', 'NSCalendarOptions', 'NSCalendarWrapComponents'), ('NSCalendar.h', 'NSCalendarUnit', 'NSCalendarUnitEra')]

def loose(text, name, start):
    typedef = re.compile(r'^typedef\s+NSUInteger\s+' + name + r'\s*;', re.M)
    if start is None:  # static const Name NSValue = 1<<0;
        const = re.compile(r'^static\s+const\s+' + name + r'\s+(\w+)\s*=\s*([^;]+);[^\n]*\n', re.M)
        body = ', '.join(f'{n} = {v}' for n, v in const.findall(text)); text = const.sub('', text)
    else:
        blocks = [m for m in re.finditer(r'^enum\s*\{([^{}]*)\}\s*;', text, re.M)
                  if re.search(r'^\s*' + start, re.sub(r'/\*.*?\*/|//[^\n]*|^#[^\n]*', '', m[1], flags=re.S | re.M))]
        if len(blocks) != 1: sys.exit(f'{name}: {len(blocks)} candidate enums')
        body = '\n' + blocks[0][1]; text = text[:blocks[0].start()] + text[blocks[0].end():]
    # GNUstep's own extra values would keep the compiler from finding the common prefix.
    body = re.sub(r'^\s*GS\w+[^\n]*\n', '', body, flags=re.M)
    kind = 'NS_ENUM' if name.endswith(('Directory', 'Policy', 'Format')) else 'NS_OPTIONS'
    text, k = typedef.subn(lambda m: f'typedef {kind}(NSUInteger, {name}) {{{body}}};', text)
    if not body.strip() or k != 1: sys.exit(f'{name}: not converted')
    return text

# What the arrays hold that GNUstep declares without saying so, by property or by the first part of a method's name.
ELEMENTS = {'NSString': """ISOCountryCodes ISOCurrencyCodes ISOLanguageCodes arguments availableLocaleIdentifiers callStackSymbols commonISOCurrencyCodes
preferredLanguages eraSymbols longEraSymbols monthSymbols quarterSymbols shortMonthSymbols shortQuarterSymbols shortStandaloneMonthSymbols
shortStandaloneQuarterSymbols shortStandaloneWeekdaySymbols shortWeekdaySymbols standaloneMonthSymbols standaloneQuarterSymbols
standaloneWeekdaySymbols veryShortMonthSymbols veryShortStandaloneMonthSymbols veryShortStandaloneWeekdaySymbols veryShortWeekdaySymbols
weekdaySymbols knownTimeZoneNames localizations preferredLocalizations pathComponents volatileDomainNames localizedRecoveryOptions
preferredLocalizationsFromArray localizationsArray valueTransformerNames pathsForResourcesOfType pathWithComponents fileURLWithPathComponents
componentsToDisplayForPath directoryContentsAtPath contentsOfDirectoryAtPath subpathsAtPath subpathsOfDirectoryAtPath stringArrayForKey
stringsByAppendingPaths persistentDomainNames NSSearchPathForDirectoriesInDomains""",
            'NSNumber': 'callStackReturnAddresses', 'NSURL': 'contentsOfDirectoryAtURL URLsForDirectory URLsForResourcesWithExtension', 'NSBundle': 'allBundles allFrameworks',
            'NSURLQueryItem': 'queryItems percentEncodedQueryItems', 'NSOperation': 'operations dependencies addOperations', 'NSHTTPCookie': 'cookies cookiesForURL cookiesWithResponseHeaderFields setCookies requestHeaderFieldsWithCookies'}

def elements(text):
    total = 0
    for element, names in ELEMENTS.items():
        n = '|'.join(names.split())
        typed = f'NSArray<{element} *> *'
        text, a = re.subn(r'\bNSArray\s*\*\s*(?=\)?\s*(?:%s)\b)' % n, typed, text)
        text, b = re.subn(r'((?:%s):\s*\((?:nullable )?)NSArray\s*\*' % n, r'\1' + typed, text)
        if a + b and f'@interface {element} ' not in text: text = text.replace('#import', f'@class {element};\n#import', 1)
        total += a + b
    if total: text = re.sub(r'^@class\s+NSArray;', '', text, flags=re.M).replace('#import', '#import <Foundation/NSArray.h>\n#import', 1)
    return text

# Corrections to what the general rules above give, by header.
NOT_SWIFT = r'#ifndef __swift__\n\g<0>\n#endif'  # Objective-C code keeps these.
# GNUstep's are empty. Foundation takes the ones in frameworks/Sources/FoundationAdditions/Sharing.swift.
SWIFT_HAS_ITS_OWN = {'NSExtensionContext.h', 'NSExtensionItem.h', 'NSExtensionRequestHandling.h', 'NSItemProvider.h', 'NSItemProviderReadingWriting.h'}
# Formatters that go back to the user's own when they are given none, so nobody has to unwrap these.
RESETS = (r'nullable\) (?=NS(?:Calendar|Locale|TimeZone) \* (?:calendar|locale|timeZone);)', 'null_resettable) ')
FIXES = {
    'NSISO8601DateFormatter.h': [RESETS], 'NSMeasurementFormatter.h': [RESETS],
    # A delegate that takes [String: String] as the attributes is only called with exactly this type.
    # GNUstep's search is abstract: starting it stops the app. Swift gets the one of FoundationAdditions.
    'NSMetadata.h': [(r'\A', '#ifndef __swift__\n'), (r'\Z', '\n#endif\n')],
    # GNUstep's need a running Avahi service. Swift gets those of FoundationAdditions, which find services of this machine without it.
    'NSNetServices.h': [(r'\A', '#ifndef __swift__\n'), (r'\Z', '\n#endif\n')],
    'NSXMLParser.h': [(r'attributes: \(nullable NSDictionary ?\*\)', 'attributes: (NSDictionary<NSString *, NSString *> *)'),
                      (r'(namespaceURI|qualifiedName): \((?=NSString ?\*\))', r'\1: (nullable '),
                      # So that a parser of an app can have an init() of its own, without "override"
                      (r'^(- \(instancetype\) initWith(?:Data|Stream): \(NS\w+ ?\*\)\w+);', r'\1 NS_DESIGNATED_INITIALIZER;')],
    # Extensions of NSCache name its types.
    'NSCache.h': [(r'\bKeyT\b', 'KeyType'), (r'\bValT\b', 'ObjectType')],
    'NSFileWrapper.h': [(r'nonnull\) NSDictionary \* fileWrappers;', 'nullable) NSDictionary<NSString *, NSFileWrapper *> * fileWrappers;'), (r'(?<=WithFileWrappers:\()NSDictionary \*', 'NSDictionary<NSString *, NSFileWrapper *> *'),
                        (r'nonnull\) (?=NS(?:String|Data|URL) \* (?:serializedRepresentation|filename|preferredFilename|regularFileContents|symbolicLinkDestination|symbolicLinkDestinationURL);)', 'nullable) '),
                        (r'(?<=ilename:\()NSString \*', 'nullable NSString *'), (r'\(NSString \*\)(?=keyForFileWrapper)', '(nullable NSString *)'), (r'NSDictionary \*(?=\)(?:attributes|fileAttributes);)', 'NSDictionary<NSString *, id> *')],
    'NSPort.h': [(r'components: \(NSMutableArray ?\*\)', 'components: (nullable NSMutableArray *)')],
    'NSException.h': [(r'NSUncaughtExceptionHandler\(NSException \*exception\)', 'NSUncaughtExceptionHandler(NSException *_Nonnull exception)'), (r'^@class\s+NSDictionary;', r'\g<0>\ntypedef NSString *NSExceptionName;'), (r'^GS_EXPORT NSString ?\* ?const (?=NS\w+Exception;)', 'GS_EXPORT NSExceptionName const '),
                      (r'^\+ \(void\) raise: \(NSString\*\)', '+ (void) raise: (NSExceptionName)'), (r'nonnull\) NSString\* reason;', 'nullable) NSString *reason;'), (r'nonnull\) NSDictionary\* userInfo;', 'nullable) NSDictionary *userInfo;'),
                      (r'nullable\) NSString\* name;', 'nonnull) NSExceptionName name;'),
                      (r'^- \(nullable id\) initWithName: \(NSString\*\)name\s+reason: \(NSString\*\)reason\s+userInfo:', '- (instancetype) initWithName: (NSExceptionName)name reason: (nullable NSString *)reason userInfo:')],
    'NSValue.h': [(r'nonnull\) void\* pointerValue;', 'nullable) void *pointerValue;')],
    # Apple's are [String]!, String! and so on: apps write `formatter.monthSymbols?[0]` and `formatter.calendar.component(...)`.
    'NSDateFormatter.h': [(r'(?:nonnull|nullable)\) (?=(?:NSArray<NSString \*> \*\w+Symbols|NSString \* (?:dateFormat|AMSymbol|PMSymbol)|NSCalendar \* calendar|NSLocale \* locale|NSTimeZone \* timeZone);)', 'null_resettable) '),
                          (r'^\+ \((?:nonnull )?NSString \*\)(?= ?dateFormatFromTemplate:)', '+ (nullable NSString *)')],
    'NSNumberFormatter.h': [RESETS, (r'\(NSString \*\)(?= stringFromNumber:)', '(nullable NSString *)'),
                            (r'nullable\) NSString \* (?=currency(Symbol|Code);)', 'null_resettable) NSString * ')],
    'NSDateComponentsFormatter.h': [(r'readonly, nonatomic, nullable\) NSCalendar \* calendar;', 'readwrite, nonatomic, strong, nullable, setter=setCalender:) NSCalendar * calendar;'), (r'^- \(void\) setCalender: .*$', ''), (r'\(NSString \*\)(?= stringFrom)', '(nullable NSString *)')],
    'NSDateIntervalFormatter.h': [RESETS, (r'\(NSString \*\)(?=stringFromDateInterval)', '(nullable NSString *)')],
    'NSPointerFunctions.h': [(r'^enum \{', 'typedef NS_OPTIONS(NSUInteger, NSPointerFunctionsOptions) {'), (r'^typedef\s+NSUInteger NSPointerFunctionsOptions;', '')],
    'NSUbiquitousKeyValueStore.h': [(r'^- \(void\) synchronize;', '- (void) synchronize __attribute__((swift_private));'), (r'(?<=setObject: \()id(?=\))', 'nullable id'),
                                    (r'(?<=: \()(?=NS(?:Array|Data|Dictionary|String) \*\)(?!key))', 'nullable ')],
    # Old GNUstep methods of every object, one of them named url.
    'NSURL.h': [(r'^@interface NSObject \(NSURLClient\)[\s\S]*?^@end$', r'#ifndef __swift__\n\g<0>\n#endif'), (r'^\+ \((?:id|instancetype)\)(?= fileURLWithPath)', '+ (NSURL *)'), (r'^- \(NSURL ?\*\)(?= ?URLBy(?:AppendingPath|DeletingPathExtension|DeletingLastPathComponent))', '- (nullable NSURL *)'), (r'^([-+] \()instancetype(?=\) (?:componentsWithString: \(NSString \*\)URLString|componentsWithURL:|initWithURL:))', r'\1nullable instancetype'), (r'^(-\s*)\((id|instancetype)\)(?=\s*initWithString:)', r'\1(nullable \2)'),
                (r'nullable\) NSString \* name;', 'nonnull) NSString * name;'), (r'nonnull\) NSString \* value;', 'nullable) NSString * value;'),
                (r'nonnull\) NSString\s*\*\s*string;', 'nullable) NSString *string;'),
                (r'readonly, nonatomic, nonnull\) NSString\s*\* ?(absoluteString|path|pathExtension|lastPathComponent|relativePath|resourceSpecifier|scheme|host|fragment|query|user|password|parameterString);', r'readonly, nonatomic, nullable) NSString *\1;')],
    'NSHashTable.h': [(r'^- \((GS_GENERIC_CLASS\(NSArray, ElementT\)\*)\) allObjects;', r'@property (readonly, nonatomic, copy) \1 allObjects;'),
                      (r'^- \((?:nullable )?(GS_GENERIC_TYPE\(ElementT\))\) anyObject;', r'@property (readonly, nonatomic, nullable) \1 anyObject;'),
                      (r'^- \((GS_GENERIC_CLASS\(NSSet, ElementT\)\*)\) setRepresentation;', r'@property (readonly, nonatomic, copy) \1 setRepresentation;')],
    'NSSet.h': [(r'^- \((GS_GENERIC_CLASS\(NSArray, ElementT\)\*)\) allObjects;', r'@property (readonly, nonatomic, copy) \1 allObjects;')],
    'NSEnumerator.h': [(r'^- \((GS_GENERIC_CLASS\(NSArray, IterT\) \*)\) allObjects;', r'@property (readonly, nonatomic, copy) \1 allObjects;')],
    'NSArray.h': [(r'^- \((GS_GENERIC_TYPE\(ElementT\))\) (first|last)Object;', r'@property (readonly, nonatomic, nullable) \1 \2Object;')],
    'NSFormatter.h': [(r'(?<=stringForObjectValue: \()id(?=\))', 'nullable id')],
    'NSValueTransformer.h': [(r'(?<=ransformedValue: \()id(?=\))', 'nullable id')],
    'NSURLProtocol.h': [(r'nonnull\) id <NSURLProtocolClient> client;', 'nullable) id <NSURLProtocolClient> client;'),
                        (r'cachedResponse: \((?=NSCachedURLResponse ?\*\)cachedResponse\s+client)', 'cachedResponse: (nullable '), (r'(?<=client: \()(?=id ?<NSURLProtocolClient>\)client;)', 'nullable '),
                        (r'nonnull(?=\) NSURLSessionTask \* task;)', 'nullable')],
    'NSStream.h': [(r'^typedef NS_ENUM\(NSUInteger, NSStreamEvent\)', 'typedef NS_OPTIONS(NSUInteger, NSStreamEvent)'), (r'^@class NSRunLoop;', '#import <Foundation/NSRunLoop.h>\n@protocol NSStreamDelegate;\ntypedef NSString *NSStreamPropertyKey;\ntypedef NSString *NSStreamSocketSecurityLevel;\ntypedef NSString *NSStreamSOCKSProxyConfiguration;\ntypedef NSString *NSStreamSOCKSProxyVersion;'),
                   (r'nonatomic, strong, nullable\) id delegate;', 'nonatomic, weak, nullable) id<NSStreamDelegate> delegate;'), (r'^GS_EXPORT NSString \* const (?=NSStream(DataWrittenToMemoryStream|FileCurrentOffset|SocketSecurityLevel|SOCKSProxyConfiguration)Key;)', 'GS_EXPORT NSStreamPropertyKey const '),
                   (r'^GS_EXPORT NSString \* const (?=NSStreamSocketSecurityLevel(?!Key))', 'GS_EXPORT NSStreamSocketSecurityLevel const '),
                   (r'^GS_EXPORT NSString \* const (?=NSStreamSOCKSProxy(Host|Password|Port|User|Version)Key;)', 'GS_EXPORT NSStreamSOCKSProxyConfiguration const '),
                   (r'^GS_EXPORT NSString \* const (?=NSStreamSOCKSProxyVersion[45];)', 'GS_EXPORT NSStreamSOCKSProxyVersion const '),
                   (r'^- \(id\) propertyForKey: \(NSString \*\)', '- (nullable id) propertyForKey: (NSStreamPropertyKey)'), (r'^- \(BOOL\) setProperty: \(id\)property forKey: \(NSString \*\)', '- (BOOL) setProperty: (nullable id)property forKey: (NSStreamPropertyKey)'),
                   (r'^\+ \(id\)(?= outputStreamToMemory;)', '+ (instancetype)'), (r'(?<=forMode: \()NSString \*', 'NSRunLoopMode'), (r'^- \(id\)(?= init(With(FileAtPath|URL)|ToFileAtPath):)', '- (nullable instancetype)')],
    'NSKeyedArchiver.h': [(r'^@interface NSObject \((NSKeyed(?:Una|A)rchiverDelegate)\)', r'@protocol \1 <NSObject>\n@optional'), (r'^(?=@interface NSKeyedArchiver : NSCoder)', '@protocol NSKeyedArchiverDelegate, NSKeyedUnarchiverDelegate;\n'),
                          (r'^- \(id\) (?=unarchiver:)', '- (nullable id) '), (r'(?<=didDecodeObject: \()id(?=\))', 'nullable id'), (r'(?<=withObject: \()(?:nullable )?id(?=\)newObject)', 'nullable id'),
                          (r'^- \(Class\) (?=unarchiver:)', '- (nullable Class) '), (r'originalClasses: \(NSArray ?\*\)', 'originalClasses: (NSArray<NSString *> *)'),
                          (r'^\+ \([^)]*\) unarchivedObjectOfClasses: \(GS_GENERIC_CLASS\(NSSet,Class\)\*\)', '+ (nullable id) unarchivedObjectOfClasses: (id)')],  # A Swift Set can't hold classes.
    'NSOrderedSet.h': [(r'^- \((GS_GENERIC_TYPE\(ElementT\))\) (first|last)Object;', r'@property (readonly, nonatomic, nullable) \1 \2Object;'), (r'^- \((GS_GENERIC_CLASS\(NSArray, ElementT\) \*)\) array;', r'@property (readonly, nonatomic, copy) \1 array;')],
    'NSExpression.h': [(r'(expressionForEvaluatedObject);', r'\1 __attribute__((swift_name("expressionForEvaluatedObject()")));'), (r'^- \(id\)(?= expressionValueWithObject:)', '- (nullable id)'), (r'(?<=expressionValueWithObject: \()id(?=\)object)', 'nullable id'), (r'NSArray<NSString \*>(?= \*arguments;)', 'NSArray<NSExpression *>'), (r'(?<=arguments: \()NSArray<NSString \*> \*', 'NSArray *')],
    'NSKeyValueCoding.h': [(r'^(- \(void\) setValue: \()id\)', r'\1nullable id)'), (r'^- \(NSDictionary\*\)(?= dictionaryWithValuesForKeys: )\s*dictionaryWithValuesForKeys: \(NSArray\*\)', '- (NSDictionary<NSString *, id> *) dictionaryWithValuesForKeys: (NSArray<NSString *> *)'),
                           (r'(?<=setValuesForKeysWithDictionary: \()NSDictionary\*\)\s*aDictionary;', 'NSDictionary<NSString *, id> *)aDictionary __attribute__((swift_name("setValuesForKeys(_:)")));')],
    'NSComparisonPredicate.h': [(r'NSUInteger(?=\s+options;)', 'NSComparisonPredicateOptions'), (r'(?<=options: \()NSUInteger(?=\))', 'NSComparisonPredicateOptions')],
    'NSMapTable.h': [(r'(?<=setObject: \()(?=GS_GENERIC_TYPE\(ValT\)\))', 'nullable '), (r'^@property \([^)]*\) NSDictionary\s*\*\s*dictionaryRepresentation;', '- (NSDictionary<KeyT, ValT> *) dictionaryRepresentation;')],
    'NSUUID.h': [(r'(?<=initWithUUIDBytes: \()gsuuid_t(?=\))', 'const gsuuid_t _Nullable'), (r'^(-\s*)\((id|instancetype)\)(?=\s*initWithUUIDString:)', r'\1(nullable \2)')],
    'NSCalendar.h': [(r'options: \(NSUInteger\) ?(?=opts;)', 'options: (NSCalendarOptions)'), (r'components: \(NSUInteger\) ?(?=unitFlags)', 'components: (NSCalendarUnit)'), (r'^([-+]\s*)\((id|instancetype)\)(?=\s*(initWithCalendarIdentifier|calendarWithIdentifier):)', r'\1(nullable \2)'), (r'(NSTimeZone associated with the receiver\.\n \*/\n@property \([^)]*)nullable', r'\1nonnull'),
        (r'(\* calendarIdentifier);', r'\1 __attribute__((swift_private));'), (r'(minimumRangeofUnit: \(NSCalendarUnit\) unit);', r'\1 __attribute__((unavailable));'),
        (r'(isDateIn(?:Today|Yesterday|Tomorrow|Weekend)): (\(NSDate \*\) ?date);', r'\1: \2 __attribute__((swift_name("\1(_:)")));'),
        (r'(nanosecond: \(NSInteger\) nanosecond);', r'\1 __attribute__((swift_name("date(era:year:month:day:hour:minute:second:nanosecond:)")));'),
        (r'(BOOL \*stop\)\) ?block);', r'\1 __attribute__((swift_name("enumerateDates(startingAfter:matching:options:using:)")));')],
    'NSTimeZone.h': [(r'nullable\) NSString\s*\*\s*name;', 'nonnull) NSString *name;')],
    'NSNotification.h': [(r'nonnull\) NSDictionary\s*\*\s*userInfo;', 'nullable) NSDictionary *userInfo;'), (r'^- \(id\)(?=\s*addObserverForName)', '- (id<NSObject>)'), (r'(?<=[nN]ame: \()(nullable )?NSString\s*\*(?=\))', r'\1NSNotificationName'), (r'nullable\) NSString\s*\*\s*name;', 'nonnull) NSNotificationName name;'), (r'(?<=ForName: \()NSNotificationName', 'nullable NSNotificationName'), (r'(?<=\bname: \()NSNotificationName', 'nullable NSNotificationName')],
    'NSAttributedString.h': [(r'(?<=setAttributes: \()(?=NSDictionary)', 'nullable '), (r'(ffectiveRange: \()NSRange ?\*', r'\1nullable NSRange *'), (r'NSDictionary\s*\*\)', 'NSDictionary<NSAttributedStringKey, id> *)'), (r'(?<=[aA]ttribute: \()NSString\s*\*', 'NSAttributedStringKey'),
                             (r'^typedef NSString\s*\*\s*NSAttributedStringKey;\n', ''), (r'(?=^@interface NSAttributedString\b)', 'typedef NSString *NSAttributedStringKey;\n'),
                             (r'^- \(id\)(?= attribute:)', '- (nullable id)')],
    # FoundationEssentials uses these options too.
    'NSUserDefaults.h': [(r'(?<=setObject: \()id(?=\)value forKey: )', 'nullable id'), (r'^- \([^()]*\)( ?initWithSuiteName: \()(?:nullable )?', r'- (nullable instancetype)\1nullable '), (r'^- \(([^()]*)\)(?= ?stringArrayForKey:)', r'- (nullable \1)'), (r'nullable NSDictionary\s*\*\)(?= ?dictionaryForKey:)', 'nullable NSDictionary<NSString *, id> *)'),
                           (r'^- \((?:nullable )?NSDictionary\s*\*\)(?= persistentDomainForName:)', '- (nullable NSDictionary<NSString *, id> *)'),
                           (r'^- \(NSDictionary\s*\*\)(?= volatileDomainForName:)', '- (NSDictionary<NSString *, id> *)'), (r'^@property \([^)]*\) NSDictionary\s*\*\s*dictionaryRepresentation;', '- (NSDictionary<NSString *, id> *) dictionaryRepresentation;'),
                           (r'(?<=Domain: \()NSDictionary\s*\*', 'NSDictionary<NSString *, id> *'), (r'(?<=registerDefaults: \()NSDictionary\s*\*', 'NSDictionary<NSString *, id> *')],
    'NSFileWrapper.h': [(r'^originalContentsURL:\(NSURL \*\)', 'originalContentsURL:(nullable NSURL *)')],
    'NSSortDescriptor.h': [(r'(?<=sortedArrayUsingDescriptors: \()NSArray \*', 'NSArray<NSSortDescriptor *> *'), (r'(?<=sortUsingDescriptors: \()NSArray \*', 'NSArray<NSSortDescriptor *> *'),
                            # Without a selector, it is compare:
                            (r'(?<=selector: \()(?=SEL\))', 'nullable '), (r'(?<=ithKey: \()(?=NSString ?\*)', 'nullable '),
                            (r'nonatomic, nonnull\) NSString \* key;', 'nonatomic, nullable) NSString * key;'), (r'nonatomic\) SEL selector;', 'nonatomic, nullable) SEL selector;')],
    'NSBundle.h': [(r'(?<=\()(?=NSString ?\*\)\s*(?:name|extension|subpath|ext|bundlePath|localizationName|localization)\b)', 'nullable '), (r'^- \(id\)(?= initWithURL:)', '- (nullable instancetype)'), (r'NSDictionary\* (infoDictionary|localizedInfoDictionary);', r'NSDictionary<NSString *, id> *\1;')],
    'NSDictionary.h': [(r'^- \((GS_GENERIC_CLASS\(NSArray, ?KeyT\)\*)\) allKeys;', r'@property (readonly, nonatomic, copy) \1 allKeys;'),
                       (r'^- \((GS_GENERIC_CLASS\(NSArray, ?ValT\)\*)\) allValues;', r'@property (readonly, nonatomic, copy) \1 allValues;'),
                       (r'^- \(void\) ?setObject:[^;]*forKeyedSubscript:[^;]*;', NOT_SWIFT), (r'^- \((?!void)[^;]*objectForKeyedSubscript:[^;]*;', NOT_SWIFT)],  # Foundation/Collections.swift has one that takes any key.
    # GNUstep's answers nothing. Swift gets the one of FoundationAdditions, which finds words and sentences.
    'NSLinguisticTagger.h': [(r'\A', '#ifndef __swift__\n'), (r'\Z', '\n#endif\n')],
    **{f'NS{n}Formatter.h': [(rf'NS_OPTIONS\(NSInteger, NS{n}FormatterUnit\)', f'NS_ENUM(NSInteger, NS{n}FormatterUnit)'),
                              (rf'^@interface NS{n}Formatter : NS(Object|Formatter)', f'@interface NS{n}Formatter : NSFormatter')] for n in ['Mass', 'Length', 'Energy']},
    'NSPredicate.h': [(r'GSBlockPredicateBlock, BOOL, id, (GS_GENERIC_CLASS\(NSDictionary,NSString\*,id\)\*)', r'GSBlockPredicateBlock, BOOL, id _Nullable, \1 _Nullable')],
    'NSObject.h': [(r'^\+ \(BOOL\) instancesRespondToSelector:', r'+ (nonnull NSString *) description;\n+ (NSUInteger) hash;\n+ (nullable Class) superclass;\n\g<0>'), (r'^@property[^;]*\bclassName;', ''), (r'^- \(id\)(?= forwardingTargetForSelector:)', '- (nullable id)'), (r'^- \(IMP\)(?=\s*methodForSelector:)', '- (nullable IMP)'), (r'^- \(BOOL\) isEqual: \(id\).*', r'NS_ASSUME_NONNULL_END\n\g<0>\nNS_ASSUME_NONNULL_BEGIN'), (r'^([-+]) \(nullable id\)(?=\s*performSelector:)', r'\1 (null_unspecified id)'), (r'(?<=performSelector: )\(SEL\)aSelector', '(null_unspecified SEL)aSelector')],
    'NSString.h': [(r'GSNSStringEnumerationBlock, void, NSString\*', 'GSNSStringEnumerationBlock, void, NSString* _Nullable'), (r'^- \(NSString \*\)(?= stringByAddingPercentEncodingWithAllowedCharacters:)', '- (nullable NSString *)'), (r'options: \(NSUInteger\)opts', 'options: (NSStringCompareOptions)opts'),
                   (r'nullable\) (?=NSString\s*\*\s*(lastPathComponent|pathExtension);|NSArray<NSString \*> \*\s*pathComponents;)', 'nonnull) '),
                   (r'(?<=                       end: \()(?=NSUInteger \*\)parEndIndex)', 'nullable '), (r'^typedef NS_OPTIONS\(NSUInteger, NSStringCompareOptions\)\s*\{[^}]*\};', '#include <_FoundationTypes/_FoundationTypes.h>'),
                   (r'^(- )\(instancetype\)(?= initWith(?:Bytes|BytesNoCopy|UTF8String|Data):)', r'\1(nullable instancetype)'), (r'nullable NSDictionary\*\)locale', 'nullable id)locale'),
                   (r'(?<=: \()(NSUInteger \*)(?=\)(?:startIndex|lineEndIndex|contentsEndIndex|endIndex|contentsEnd))', r'nullable \1'),
                   (r'(?<=options: \()NSUInteger(?=\)\s*mask)', 'NSStringCompareOptions')],
    'NSCharacterSet.h': [(r'^\+ \(id\)(?= characterSetWithContentsOfFile)', '+ (nullable instancetype)'), (r'^\+ \(id\)', '+ (instancetype)'), (r'nonnull\) id (?=\w+CharacterSet;)', 'nonnull) NSCharacterSet *')],
    'NSProcessInfo.h': [(r'^@class NSDictionary;', '#import <Foundation/NSDictionary.h>'), (r'nullable\) (?=NSArray<NSString \*> \*arguments)', 'nonnull) '), (r'nullable\) NSDictionary\* environment', 'nonnull) NSDictionary<NSString *, NSString *> *environment')],
    'NSCoder.h': [(r'^- \(void\) encodeInt: \(int\)anInteger forKey: \(NSString ?\*\)aKey;', '- (void) encodeInt: (int)anInteger forKey: (NSString *)aKey __attribute__((swift_name("encodeCInt(_:forKey:)")));')],
    'NSFileManager.h': [(r'(?<=isDirectory: \()(?=BOOL ?\*\)isDirectory)', 'nullable '),
                         (r'^@property \(assign\) id<NSFileManagerDelegate> delegate;', '@property (nullable, weak) id<NSFileManagerDelegate> delegate;'),
                        (r'^- \(NS(String|Date)\*\) (?=file(ModificationDate|CreationDate|Type|OwnerAccountName|GroupOwnerAccountName);)', r'- (nullable NS\1 *) '),
                        # Generic for Objective-C, as Apple's. Swift's isn't.
                        (r'^@interface NSDirectoryEnumerator : NSEnumerator$', '#ifdef __swift__\n#define SIM_ELEMENT\n#else\n#define SIM_ELEMENT <ObjectType>\n#endif\n@interface NSDirectoryEnumerator SIM_ELEMENT : NSEnumerator'),
                        (r'(?<=includingPropertiesForKeys: \()NSArray\*(?=\))', 'nullable NSArray<NSString *> *')],
    'NSKeyValueObserving.h': [(r'^\+ \(NSSet ?\*\) (?=keyPathsForValuesAffecting)', '+ (NSSet<NSString *> *) '),
                              (r'^typedef NSString \*NSKeyValueChangeKey;', ''), (r'(?=^GS_EXPORT NSString \*const NSKeyValueChangeIndexesKey)', 'typedef NSString *NSKeyValueChangeKey;\n'),
                              (r'^GS_EXPORT NSString \*const (?=NSKeyValueChange\w+Key;)', 'GS_EXPORT NSKeyValueChangeKey const '),
                              (r'(?<=change: \()NSDictionary\s*\*', 'nullable NSDictionary<NSKeyValueChangeKey, id> *'), (r'(?<=observeValueForKeyPath: \()NSString\s*\*', 'nullable NSString *'),
                              (r'(?<=ofObject: \()id(?=\)anObject)', 'nullable id')],
    'NSThread.h': [(r'^- \(id\) init;', '- (instancetype)init NS_DESIGNATED_INITIALIZER;'), (r'(?<=modes: \()NSArray\s*\*(?=\)anArray)', 'nullable NSArray<NSString *> *')],
    'NSRunLoop.h': [(r'(?<=modes: \()NSArray\s*\*', 'NSArray<NSRunLoopMode> *'), (r'(?<=[mM]ode: \()NSString\s*\*', 'NSRunLoopMode'), (r'nullable\) NSString\* currentMode', 'nullable) NSRunLoopMode currentMode')],
    'NSPropertyList.h': [(r'^typedef NSUInteger NSPropertyListReadOptions;', 'typedef NSPropertyListMutabilityOptions NSPropertyListReadOptions;'),
                         (r'(?<=format: \()NSPropertyListFormat\*', 'nullable NSPropertyListFormat *')],
    'NSPointerArray.h': [(r'(?<=ointer: \()void\*\)', 'nullable void *)'), (r'^- \(void\*\)(?= pointerAtIndex)', '- (nullable void *)')],
    'NSRegularExpression.h': [(r'^- \(NSArray\*\)(?= matchesInString)', '- (NSArray<NSTextCheckingResult *> *)'), (r'(?<=usingBlock: \()GSRegexBlock', 'void (NS_NOESCAPE ^)(NSTextCheckingResult *_Nullable, NSMatchingFlags, BOOL *_Nonnull)')],
    'NSDecimalNumber.h': [(r'(?<=WithString:)\(NSString \*\)(?=numeric|number)', '(nullable NSString *)'), (r'locale:\s*\((?:nullable )?NSDictionary[^)]*\)', 'locale:(nullable id)'), (r'(?<=ehavior:\()id ?<NSDecimalNumberBehaviors>\)', 'nullable id<NSDecimalNumberBehaviors>)'), (r'\(NSDecimalNumber\*\)(?= exceptionDuringOperation)', '(nullable NSDecimalNumber*)'), (r'(?<=rightOperand: )\(NSDecimalNumber\*\)(?=rightOperand)', '(nullable NSDecimalNumber*)'), (r'@property \(readonly, nonatomic\) (NSRoundingMode|short) (roundingMode|scale);', r'- (\1)\2;')],
    'NSProgress.h': [(r'(?<=initWithParent: \()(?=NSProgress)', 'nullable '), (r'(?#newer)nonnull\) (?=NSString \* localized(?:Additional)?Description;)', 'null_resettable) '), (r'(?#newer)^@property \(readwrite, nonatomic\) (GSProgress\w+Handler) ', r'@property (readwrite, nonatomic, copy, nullable) \1 '), (r'^@property \([^)]*\) (NSProgressKind|NSProgressFileOperationKind) (?=\w+;)', r'@property (readwrite, nonatomic, copy, nullable) \1 '), (r'^@property \(class, readonly, nonatomic, nullable\) NSProgress \* currentProgress;', '+ (nullable NSProgress *) currentProgress;'),
                     # Numbers in Swift, see MoreNames.swift. The getter's name has a typing error in GNUstep.
                     (r'(?<=NSNumber \* )estimatedTimeRemaining;', 'estimatedTimeRemaining __attribute__((swift_private));'), (r'^- \(void\) set(Throughput|EstimatedTimeRemaining): \(NSNumber \*\)n;', ''),
                     (r'^@property \([^)]*\) NSNumber \* throughtput;', '@property (readwrite, nonatomic, copy, nullable, getter=throughtput) NSNumber *throughput __attribute__((swift_private));'),
                     (r'(?<=GSProgressPendingUnitCountBlock\))work;', 'work __attribute__((swift_private));')],
    'NSURLResponse.h': [(r'^- \(id\)(?= initWithURL: \(NSURL\*\)URL\s*statusCode)', '- (nullable instancetype)'), (r'(?<=HTTPVersion: \()(?=NSString)', 'nullable '),
                        (r'(?<=headerFields: \()NSDictionary\*', 'nullable NSDictionary<NSString *, NSString *> *'), (r'(?<=MIMEType: \()(?=NSString \*\)MIME)', 'nullable '),
                        (r'(?<=textEncodingName: \()(?=NSString)', 'nullable ')],
    'NSTask.h': [(r'^@property \(readonly, nonatomic, nonnull\) NSURL \* currentDirectoryURL;', ''), (r'^@property \(readonly, nonatomic, nullable\) NSURL \* executableURL;', '')],
    'NSHTTPCookie.h': [(r'^@property \(readonly, nonatomic, nullable\) (?=NSString \* name;)', '@property (readonly, nonatomic, nonnull) '), (r'^\+ \(NSDictionary \*\) (?=requestHeaderFieldsWithCookies)', '+ (NSDictionary<NSString *, NSString *> *) '), (r'(?<=cookiesWithResponseHeaderFields: )\(NSDictionary \*\)', '(NSDictionary<NSString *, NSString *> *)'), (r'^(?=GS_EXPORT NSString \* const NSHTTPCookieComment;)', 'typedef NSString *NSHTTPCookiePropertyKey;\n'),
                       (r'^GS_EXPORT NSString \* const (?=NSHTTPCookie(?:\w+);)', 'GS_EXPORT NSHTTPCookiePropertyKey const '),
                       (r'^- \(id\) initWithProperties: \(NSDictionary \*\)', '- (nullable instancetype) initWithProperties: (NSDictionary<NSHTTPCookiePropertyKey, id> *)'),
                       (r'^\+ \(id\) cookieWithProperties: \(NSDictionary \*\)', '+ (nullable instancetype) cookieWithProperties: (NSDictionary<NSHTTPCookiePropertyKey, id> *)'),
                       (r'nullable\) NSDictionary \* properties;', 'nullable) NSDictionary<NSHTTPCookiePropertyKey, id> *properties;')],
    'NSTextCheckingResult.h': [(r'^typedef uint64_t NSTextCheckingType;\nenum\n\{', 'typedef NSString *NSTextCheckingKey;\ntypedef NS_OPTIONS(uint64_t, NSTextCheckingType) {'),
                               (r'nonnull\) NSDictionary\* addressComponents', 'nullable) NSDictionary<NSTextCheckingKey, NSString *> *addressComponents'), (r'nonnull\)(?= NSString\* phoneNumber)', 'nullable)'),
                               (r'^@property\(readonly\) NSDictionary \*addressComponents', '@property(readonly, nullable) NSDictionary<NSTextCheckingKey, NSString *> *addressComponents'),
                               (r'^@property\(readonly\) NSDictionary \*components', '@property(readonly, nullable) NSDictionary<NSTextCheckingKey, NSString *> *components'), (r'nullable\) NSDictionary\* components', 'nullable) NSDictionary<NSTextCheckingKey, NSString *> *components'),
                               (r'^@property\(readonly\)(?= NS\w+ \*)', '@property(readonly, nullable)')],
    'NSHTTPCookieStorage.h': [(r'^(\s+forURL: \()(?=NSURL)', r'\1nullable '), (r'mainDocumentURL: \(NSURL', 'mainDocumentURL: (nullable NSURL'), (r'nonnull\) (?=NSArray<NSHTTPCookie \*> \*cookies;)', 'nullable) '), (r'^- \(NSArray<NSHTTPCookie \*> \*\) cookiesForURL', '- (nullable NSArray<NSHTTPCookie *> *) cookiesForURL')],
    'NSOperation.h': [(r'nonnull\) id mainQueue;', 'nonnull) NSOperationQueue *mainQueue;'), (r'nonatomic\) (?=GSOperationCompletionBlock completionBlock)', 'nonatomic, copy, nullable) ')],
    'NSURLCredentialStorage.h': [(r'^- \(NSDictionary \*\)(?= credentialsForProtectionSpace:)', '- (nullable NSDictionary<NSString *, NSURLCredential *> *)')],
    # Older ways of a delegate to check a server. Connections here don't ask for them, libraries pass them on.
    'NSURLConnection.h': [(r'^@interface NSObject \(NSURLConnectionDelegate\)\n#endif$', r'\g<0>\n- (void)connection:(NSURLConnection *)connection willSendRequestForAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge;\n'
                            r'- (BOOL)connection:(NSURLConnection *)connection canAuthenticateAgainstProtectionSpace:(NSURLProtectionSpace *)space;')],
    'NSURLProtectionSpace.h': [(r'(\b(?:protocol|realm|authenticationMethod): \()(?=NSString)', r'\1nullable '), (r'nullable(?=\) NSString \* host;)', 'nonnull'), (r'nonnull(?=\) NSString \* (protocol|proxyType|realm);)', 'nullable')],
    'NSFileHandle.h': [(r'^\+ \((?:id|instancetype)\) fileHandleWith(Standard\w+|NullDevice);', r'@property (class, readonly, nonnull) NSFileHandle *fileHandleWith\1;'),
                       (r'^\+ \(instancetype\)(?= fileHandleFor\w+AtPath)', '+ (nullable instancetype)')],
    'NSIndexSet.h': [(r'^\+ \(id\)', '+ (instancetype)'), (r'^- \(id\)(?= init)', '- (instancetype)')],
    # Regions are added per declaration below, and one can't open inside another.
    'NSURLAuthenticationChallenge.h': [(r'^- \(void\) cancelAuthenticationChallenge:', '@optional\n- (void)performDefaultHandlingForAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge;\n'
                                        r'- (void)rejectProtectionSpaceAndContinueWithChallenge:(NSURLAuthenticationChallenge *)challenge;\n@required\n\g<0>'),
                                       (r'nonnull(?=\) (?:NSURLResponse \* failureResponse|NSURLCredential \* proposedCredential|id<NSURLAuthenticationChallengeSender> sender);)', 'nullable')],
    'NSURLCache.h': [(r'(?<=diskPath: \()(?=NSString \*\))', 'nullable '), (r'^- \((?=NSCachedURLResponse ?\*\) cachedResponseFor)', '- (nullable '),
                     (r'nullable(?=\) NSURLResponse \* response;)', 'nonnull'), (r'nonnull(?=\) NSDictionary \* userInfo;)', 'nullable')],
    'NSLocale.h': [(r'^\+ \((?:id|instancetype)\) (currentLocale|systemLocale);', r'@property (class, readonly, copy, nonnull) NSLocale *\1;'), (r'nonnull\) id autoupdatingCurrentLocale;', 'nonnull) NSLocale *autoupdatingCurrentLocale;'),
                   (r'GS_EXPORT NSString \* const NSLocaleIdentifier;', '@class NSLocale;\ntypedef NSString *NSLocaleKey __attribute__((swift_wrapper(struct))) __attribute__((swift_name("NSLocale.Key")));\nGS_EXPORT NSLocaleKey const NSLocaleIdentifier;'),
                   (r'GS_EXPORT NSString \* const (?=NSLocale[A-Z]\w*;)', 'GS_EXPORT NSLocaleKey const '),
                   (r'^\+ \(NSDictionary \*\)(?= componentsFromLocaleIdentifier:)', '+ (NSDictionary<NSString *, NSString *> *)'), (r'(?<=localeIdentifierFromComponents: \()NSDictionary ?\*', 'NSDictionary<NSString *, NSString *> *'),
                   (r'(?<=displayNameForKey: \()NSString \*', 'NSLocaleKey'), (r'(?<=objectForKey: \()id', 'NSLocaleKey')],
    'NSDate.h': [(r'^\+ \(instancetype\) (distantPast|distantFuture);', r'@property (class, readonly, copy, nonnull) NSDate *\1;')],
    'NSScanner.h': [(r'^@property \(readonly, nonatomic, nullable\) NSCharacterSet\* charactersToBeSkipped;\n- \(void\) setCharactersToBeSkipped: [^;]*;', '@property (readwrite, nonatomic, copy, nullable) NSCharacterSet *charactersToBeSkipped;')],
    'NSURLSession.h': [(r'readonly(, nonatomic\) int64_t countOfBytesClientExpectsTo)', r'readwrite\1'),
                       # Sessions here have no background, wait for nothing and make no streams, so these are never called.
                       (r"^@protocol NSURLSessionDelegate <NSObject>\n@optional", r'''typedef NS_ENUM(NSInteger, NSURLSessionDelayedRequestDisposition) {
  NSURLSessionDelayedRequestContinueLoading = 0, NSURLSessionDelayedRequestUseNewRequest = 1, NSURLSessionDelayedRequestCancel = 2
};
__attribute__((swift_attr("@Sendable"))) \g<0>
- (void) URLSessionDidFinishEventsForBackgroundURLSession: (NSURLSession *)session;'''),
                       (r"^@protocol NSURLSessionTaskDelegate <NSURLSessionDelegate>\n@optional", r'''\g<0>
- (void) URLSession: (NSURLSession *)session taskIsWaitingForConnectivity: (NSURLSessionTask *)task;
- (void) URLSession: (NSURLSession *)session task: (NSURLSessionTask *)task willBeginDelayedRequest: (NSURLRequest *)request completionHandler: (void (^)(NSURLSessionDelayedRequestDisposition disposition, NSURLRequest *_Nullable newRequest))completionHandler;'''),
                       (r"^@protocol NSURLSessionDataDelegate <NSURLSessionTaskDelegate>\n@optional", r'''@class NSURLSessionStreamTask;
\g<0>
- (void) URLSession: (NSURLSession *)session dataTask: (NSURLSessionDataTask *)dataTask didBecomeStreamTask: (NSURLSessionStreamTask *)streamTask;'''),
                       (r'fromData: \(NSData \*\)(?=bodyData\s+completionHandler)', 'fromData: (nullable NSData *)'),
                       (r'(?<=getAllTasksWithCompletionHandler:)([^;]*);', r'\1 __attribute__((swift_async_name("getter:allTasks()")));'),
                       (r'^@property NSInteger networkServiceType;', '@property NSInteger networkServiceType __attribute__((swift_private));'),
                       (r'^@property \([^)]*\) NSArray\s*\*\s*protocolClasses;', '@property (readwrite, nonatomic, copy, nullable) NSArray<Class> *protocolClasses;'),
                       # Nothing collects metrics or caches yet, but apps and packages pass these messages on.
                       (r'^@class NSHTTPURLResponse;', '@class NSHTTPURLResponse, NSURLSessionTaskMetrics, NSCachedURLResponse;'),
                       (r'(?<=needNewBodyStream: )(\(void \(\^\)\(NSInputStream[^;]*;)', r'\1\n- (void) URLSession: (NSURLSession *)session task: (NSURLSessionTask *)task didFinishCollectingMetrics: (NSURLSessionTaskMetrics *)metrics;'),
                       (r'(?<=didReceiveData: \(NSData \*\)data;)', '\n- (void) URLSession: (NSURLSession *)session dataTask: (NSURLSessionDataTask *)dataTask willCacheResponse: (NSCachedURLResponse *)proposedResponse completionHandler: (void (^)(NSCachedURLResponse *_Nullable cachedResponse))completionHandler;\n- (void) URLSession: (NSURLSession *)session dataTask: (NSURLSessionDataTask *)dataTask didBecomeDownloadTask: (NSURLSessionDownloadTask *)downloadTask;'),
                       (r'NSURLCredential\s*\*(?=\s*credential\))', 'NSURLCredential *_Nullable '), (r'\(\^\)\(NSURLRequest \*\)', '(^)(NSURLRequest *_Nullable)'), (r'NSInputStream \*(?=bodyStream\))', 'NSInputStream *_Nullable '), (r'^NS_ASSUME_NONNULL_(BEGIN|END)$', '')],
    'NSURLRequest.h': [(r'^- \(void\) set(?!Debug|Assumes|Value)([A-Z]\w*): \(([^)]*?)\s*\)\w+;',
                        lambda m: f"@property (readwrite, nonatomic{', copy, nullable' if '*' in m[2] else ''}) {m[2]} {m[1] if m[1][1].isupper() else m[1][0].lower() + m[1][1:]};"),
                       (r'^- \(NSString \*\)(?= valueForHTTPHeaderField)', '- (nullable NSString *)'), (r'(?<=setValue: \()NSString', 'nullable NSString'),
                       # A subclass that overrides it still has the short one.
                       (r'^(- \(instancetype\) initWithURL: [^;]*timeoutInterval: [^;]*);', r'\1 NS_DESIGNATED_INITIALIZER;')],
    'NSError.h': [(r'^@class NSArray, NSDictionary, NSString;', '#import <Foundation/NSDictionary.h>\n@class NSArray, NSString;'), (r'NSDictionary\s*\*(?=\s*(\)aDictionary|userInfo;))', 'NSDictionary<NSString *, id> *')],
    'NSData.h': [(r'(?<=WithBytes: )\(const void ?\*\)', '(nullable const void *)'), (r'- \(id\) initWithLength: \(NSUInteger\)length;', '- (nullable instancetype) initWithLength: (NSUInteger)length;'), (r'^- \(void\) setLength: \(NSUInteger\)size;', '@property (readwrite, nonatomic) NSUInteger length;'),
        (r'(- \(void\) appendBytes: )\(const void\*\)(aBuffer\s+length: \(NSUInteger\)bufferSize);', r'\1(nullable const void *)\2 __attribute__((swift_name("append(_:length:)")));'), (r'(withBytes: )\(const void\*\)(?=bytes\s+length)', r'\1(nullable const void *)')],
}

# Blocks that may run on another thread. Without the mark, a closure written on the main actor counts as belonging to it, and
# an app in Swift 6 stops when the block is called elsewhere.
SENDABLE = {'NSTimer.h': ['GSTimerBlock'], 'NSNotification.h': ['GSNotificationBlock'], 'NSOperation.h': ['GSOperationCompletionBlock', 'GSBlockOperationBlock'],
            'NSProcessInfo.h': ['GSPerformExpiringActivityBlock'], 'NSThread.h': ['GSThreadBlock'],
            'NSURLSession.h': ['GSNSURLSessionDataCompletionHandler', 'GSNSURLSessionDownloadCompletionHandler']}

# Code may redeclare init as one that can fail, and implements NSDiscardableContent under Apple's names.
FIXES['NSObject.h'] += [(r'^- \((BOOL|void)\) (begin|end)ContentAccess;', r'- (\1) \2ContentAccess __attribute__((swift_name("\2ContentAccess()")));'), (r'^- \(BOOL\) isContentDiscarded;', '- (BOOL) isContentDiscarded __attribute__((swift_name("isContentDiscarded()")));'), (r'^- \(id\) init;', r'NS_ASSUME_NONNULL_END\n#ifdef __swift__\n- (nonnull id) init;\n#else\n- (id) init;\n#endif\nNS_ASSUME_NONNULL_BEGIN')]

def sendable(text, name):
    mark = '(__attribute__((swift_attr("@Sendable"))) ^'
    text, a = re.subn(r'^DEFINE_BLOCK_TYPE(?:_NO_ARGS)?\(%s, void(?:, ([^;]*))?\);' % name,
                      lambda m: f'typedef void {mark}{name})({m[1] or "void"});', text, flags=re.M)
    text, b = re.subn(r'^typedef void \(\^%s\)' % name, f'typedef void {mark}{name})', text, flags=re.M)
    if a + b != 1: sys.exit(f'{name}: not found')
    return text

def nonnull(m):
    # An #include may not appear inside a region.
    if re.search(r'^#\s*(import|include)', m[0], re.M): return m[0]
    return ('_Pragma("clang assume_nonnull begin")\n' + m[0] + '\n_Pragma("clang assume_nonnull end")')

# The headers of packages can be modules, too. Such a header sees what it includes, but not SIMFoundation.h from the command line.
MODULES = '''#if __has_include(<Availability.h>)
#include <Availability.h>
#endif
#if !defined(__swift__) && __has_feature(modules) && __has_include(<CoreFoundation/CoreFoundation.h>)
#include <CoreFoundation/CoreFoundation.h>
typedef NSUInteger NSDataReadingOptions;
@class CIImage, CIFilter, CIColor, CIContext;
#endif
'''

def main(src, dst):
    if os.path.exists(dst): shutil.rmtree(dst)
    shutil.copytree(src, dst, symlinks=False)
    # Core Foundation's C interface comes from objc-frameworks/. GNUstep's own would tie Foundation and Core Graphics in a circle.
    for name in os.listdir(os.path.join(dst, 'CoreFoundation')):
        if name != 'CFCGTypes.h': os.remove(os.path.join(dst, 'CoreFoundation', name))
    # Apple's objc_AssociationPolicy is an enum with these as its cases.
    p = os.path.join(dst, 'objc', 'runtime.h'); t = open(p).read()
    t, k = re.subn(r'\benum\s*(\{[^{}]*OBJC_ASSOCIATION_ASSIGN[^{}]*\});', lambda m: 'enum __attribute__((enum_extensibility(open))) objc_AssociationPolicy : uintptr_t ' + m[1] + ';', t)
    t, k2 = re.subn(r'^typedef\s+uintptr_t\s+objc_AssociationPolicy;', 'typedef enum objc_AssociationPolicy objc_AssociationPolicy;', t, flags=re.M)
    if (k, k2) != (1, 1): sys.exit('objc_AssociationPolicy not found')
    # Lists of things that are there: `UnsafeMutablePointer<Method>?` in Swift
    t, k = re.subn(r'^(Ivar|Method|objc_property_t) ?\* ?(class_copy(?:Ivar|Method|Property)List\()', r'\1 _Nonnull * _Nullable \2', t, flags=re.M)
    if k != 3: sys.exit(f'{k} lists of a class, not 3')
    open(p, 'w').write(t)
    p = os.path.join(dst, 'Foundation', 'Foundation.h'); t = open(p).read()
    if '<Foundation/NSMassFormatter.h>' not in t: t = t.replace('#import <Foundation/NSLengthFormatter.h>', '#import <Foundation/NSLengthFormatter.h>\n#import <Foundation/NSMassFormatter.h>')
    t = t.replace('__has_include(<CoreFoundation/CoreFoundation.h>)', '0 // The Swift module CoreFoundation brings it')
    # Apple's Foundation brings these. Swift has its own names for them, so there they are only for headers that Swift imports.
    # AppleNames.h has what GNUstep's headers lack. It takes over __nonnull, so it comes last.
    open(p, 'w').write('#include <MacTypes.h>\n#include <TargetConditionals.h>\n#include <Availability.h>\n#include <SIMDarwinNames.h>\n' + t + '\n#import <Foundation/AppleNames.h>\n#import <Foundation/AppleFiles.h>\n#import <Foundation/UserActivity.h>\n' + MODULES)
    here = os.path.dirname(os.path.abspath(__file__))
    for own in ('Foundation/AppleNames.h', 'Foundation/AppleFiles.h', 'Foundation/UserActivity.h', '../../uikit/include/CoreGraphics/SIMAppleMacros.h'):
        shutil.copy(os.path.join(here, own), os.path.join(dst, 'Foundation'))
    p = os.path.join(dst, 'Foundation', 'NSObjCRuntime.h'); t = open(p).read()
    t, k = re.subn(r'\bSEL(\s+)NSSelectorFromString', r'SEL _Nonnull\1NSSelectorFromString', t)
    if not k: sys.exit('NSSelectorFromString not found')
    t, k = re.subn(r'^#define FOUNDATION_EXPORT GS_EXPORT$', '#ifdef __cplusplus\n#define FOUNDATION_EXPORT extern "C"\n#else\n#define FOUNDATION_EXPORT extern\n#endif', t, flags=re.M)
    if not k: sys.exit('FOUNDATION_EXPORT not found')
    open(p, 'w').write(t)
    # They return an object and never return. The compiler can't import that.
    p = os.path.join(dst, 'GNUstepBase', 'NSObject+GNUstepBase.h'); t, k = re.subn(r'^(- \(id\) \w+: \(SEL\)aSel) GS_NORETURN_METHOD;', r'\1;', open(p).read(), flags=re.M)
    if k != 3: sys.exit(f'NSObject+GNUstepBase.h: {k} methods that never return, not 3')
    # Not Apple's either: for Swift it would hide contentSize in extensions of scroll views.
    t, k = re.subn(r'^(\+ \(NSUInteger\) contentSizeOf: [^;]*);', r'\1 __attribute__((swift_private));', t, flags=re.M)
    if k != 1: sys.exit(f'NSObject+GNUstepBase.h: contentSizeOf: found {k} times')
    t = t.replace('- (NSComparisonResult) compare: (id)anObject;\n', '')  # Not Apple's, and an app may have a compare(_:) of its own
    open(p, 'w').write(t)
    f = os.path.join(dst, 'Foundation')
    n = 0
    for name in sorted(os.listdir(f)):
        p = os.path.join(f, name)
        if not name.endswith('.h') or name in ('Foundation.h', 'AppleNames.h', 'AppleFiles.h', 'UserActivity.h', 'SIMAppleMacros.h'): continue
        s = open(p, encoding='utf-8', errors='replace').read()
        t = elements(enums(convert(s)))
        # C functions that return a string or array never return nil.
        t = re.sub(r'^(GS_EXPORT\s+NS(?:String|Array)(?:<NSString \*> )?\s*\*)\s*(?=\w+\s*\()', r'\1 _Nonnull ', t, flags=re.M)
        # A method that can fail returns nil, which is what lets Swift import it as throwing.
        t = re.sub(r'^([-+]\s*)\((?!nullable|BOOL|void)((?:id|instancetype|[A-Z]\w*\s*(?:<[^>()]*>\s*)?\*)\s*)\)(?=[^;{}()]*(?:\([^()]*\)[^;{}()]*)*[eE]rror\w*\s*:\s*\(\s*(?:nullable\s+)?(?:out\s+)?NSError\s*\*\s*(?:_\w+\s*)?\*[^;]*;)', r'\1(nullable \2)', t, flags=re.M)
        for header, ty, start in LOOSE:
            if header == name: t = loose(t, ty, start)
        # These strings have a type of their own in Swift (Notification.Name).
        # NSDate.h is part of the ObjectiveC module, which comes before that type.
        if name != 'NSDate.h':
            t, k = re.subn(r'NSString\s*\*\s*const(?=\s+\w+Notification\s*;)', 'NSNotificationName const', t)
            if k: t = re.sub(r'^(?=[^\n]*NSNotificationName const)', '@class NSString;\ntypedef NSString *NSNotificationName;\n', t, count=1, flags=re.M)
        for a, b in FIXES.get(name, []):
            t, k = re.subn(a, b, t, flags=re.M)
            if not k and '(?#newer)' not in a: sys.exit(f'{name}: nothing matches {a}')   # The published compiler has older headers.
        for block in SENDABLE.get(name, []): t = sendable(t, block)
        if name == 'NSException.h': t = t.replace('NSUncaughtExceptionHandler(NSException *exception)', 'NSUncaughtExceptionHandler(NSException *_Nonnull exception)')
        if name == 'NSValue.h': t = numbers(t)
        # A pointer into the object: with this, Swift keeps the object while the pointer is used.
        t = re.sub(r'(?m)^(@property [^\n;]*[ *](?:bytes|mutableBytes|UTF8String|fileSystemRepresentation|objCType|methodReturnType));', r'\1 __attribute__((objc_returns_inner_pointer));', t)
        t = re.sub(r'(cStringUsingEncoding: \(NSStringEncoding\) ?encoding);', r'\1 __attribute__((objc_returns_inner_pointer));', t)
        t = re.sub(r'(?<=opyWithZone: \()(?=NSZone)', 'nullable ', t)
        if name in ('NSHashTable.h', 'NSMapTable.h'):   # Their choices are NSPointerFunctionsOptions, which Objective-C++ doesn't convert.
            t, k = re.subn(r'typedef NS_OPTIONS\(NSUInteger, (NS\w+TableOptions)\)\s*\{([^}]*)\};', lambda m: '#ifdef __swift__\n' + m[0] + '\n#else\ntypedef NSUInteger ' + m[1] + ';\nstatic const NSPointerFunctionsOptions\n' + m[2].strip().rstrip(',') + ';\n#endif', t)
            assert k == 1, name
        if name in SWIFT_HAS_ITS_OWN: t = '#ifndef __swift__\n' + t + '\n#endif\n'
        if name == 'NSObjCRuntime.h':
            t = re.sub(r'^#define NS_UNAVAILABLE$', '#define NS_UNAVAILABLE __attribute__((unavailable))', t, flags=re.M)  # A protocol can take away what NSObject has.
            t = t.replace('enum {NSNotFound = NSIntegerMax};', 'static const NSInteger NSNotFound = NSIntegerMax;')  # An Int in Swift, not a UInt.
            t = re.sub(r'(^#define NS_ENUM\(\.\.\.\).*$)', lambda m: m[1] + ENUM_MACROS, t, count=1, flags=re.M)
            # FoundationEssentials uses this type too, so it lives in a header of its own.
            t, k = re.subn(r'typedef NS_ENUM\(NSInteger, NSComparisonResult\)\s*\{[^}]*\};', '#include <_FoundationTypes/_FoundationTypes.h>', t)
            assert k == 1, 'NSComparisonResult not found'
            # The API notes of Foundation don't reach this header, which is part of the module ObjectiveC.
            t, k = re.subn(r'(typedef NS_ENUM\(NSInteger, NSQualityOfService\)\s*\{[^}]*\});', r'\1 __attribute__((swift_name("QualityOfService")));', t)
            assert k == 1, 'NSQualityOfService not found'
        n += t.count('@property') - s.count('@property')
        # Regions may not span #if, so open one per declaration block instead.
        t = re.sub(r'^@(?:interface|protocol)\b(?![^\n]*;[^\S\n]*$).*?^@end\b[^\n]*$|^DEFINE_BLOCK_TYPE[^\n;]*;|^typedef void \(__attribute__\(\(swift_attr[^;]*;', nonnull, t, flags=re.M | re.S)
        open(p, 'w', encoding='utf-8').write(bridge(t))
    print(n, 'getters became properties')

if __name__ == '__main__': main(*sys.argv[1:3])
