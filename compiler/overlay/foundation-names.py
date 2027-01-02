#!/usr/bin/env python3
"""Write Foundation.apinotes: the Swift names Apple documents for Foundation classes.

usage: foundation-names.py OUTPUT_DIR (the folder with module.modulemap)
"""
import os, re, sys
out = sys.argv[1]
declared = set()
for root, _, files in os.walk(os.path.join(out, 'Foundation')):
    for f in files:
        if f.endswith('.h'): declared |= set(re.findall(r'@interface\s+(NS\w+)\s*(?:<\w[^>]*>|SIM_ELEMENT)?\s*:', open(os.path.join(root, f), errors='replace').read()))
# Classes that lose the NS prefix in Swift. Those with a Swift value type (NSURL, NSData, NSDate...) keep it.
DROP = '''NSBlockOperation NSBundle NSByteCountFormatter NSCachedURLResponse NSDateComponentsFormatter NSDateFormatter
NSDateIntervalFormatter NSEnergyFormatter NSFileHandle NSFileWrapper NSFormatter
NSHTTPCookie NSHTTPCookieStorage NSHTTPURLResponse NSHost NSInputStream NSISO8601DateFormatter NSJSONSerialization
NSLengthFormatter NSMassFormatter NSMeasurementFormatter NSMessagePort NSNetService NSNetServiceBrowser
NSNotificationQueue NSNumberFormatter NSOperation NSOperationQueue NSOutputStream
NSPersonNameComponentsFormatter NSPipe NSPort NSProgress NSPropertyListSerialization NSRunLoop NSScanner
NSSocketPort NSStream NSThread NSTimer NSUndoManager NSUnit NSUnitAcceleration NSUnitAngle NSUnitArea
NSUnitConcentrationMass NSUnitConverter NSUnitConverterLinear NSUnitDispersion NSUnitElectricCharge
NSUnitElectricCurrent NSUnitElectricPotentialDifference NSUnitElectricResistance NSUnitEnergy NSUnitFrequency
NSUnitFuelEfficiency NSUnitIlluminance NSUnitLength NSUnitMass NSUnitPower NSUnitPressure NSUnitSpeed
NSUnitTemperature NSUnitVolume NSURLAuthenticationChallenge NSURLCache NSURLCredential NSURLCredentialStorage
NSURLProtectionSpace NSURLProtocol NSURLResponse NSURLSession NSURLSessionConfiguration NSURLSessionDataTask
NSURLSessionDownloadTask NSURLSessionStreamTask NSURLSessionTask NSURLSessionUploadTask
NSValueTransformer NSXMLParser NSDirectoryEnumerator'''.split()
PROTOCOLS = '''NSURLSessionDelegate NSURLSessionTaskDelegate NSURLSessionDataDelegate NSURLSessionDownloadDelegate NSURLProtocolClient
NSURLAuthenticationChallengeSender NSStreamDelegate NSXMLParserDelegate NSNetServiceBrowserDelegate NSNetServiceDelegate'''.split()
SPECIAL = {'NSTask': 'Process', 'NSDirectoryEnumerator': 'NSFileManager.DirectoryEnumerator'}
# NSFileManager, NSNotificationCenter and NSProcessInfo get their names in Foundation/Names.swift instead, because
# FoundationEssentials has classes with the short names and only a Swift declaration hides those.
TAGS = '''NSHTTPCookieAcceptPolicy HTTPCookie.AcceptPolicy|NSFileWrapperReadingOptions FileWrapper.ReadingOptions|NSFileWrapperWritingOptions FileWrapper.WritingOptions|NSJSONReadingOptions JSONSerialization.ReadingOptions|NSJSONWritingOptions JSONSerialization.WritingOptions
NSPropertyListMutabilityOptions PropertyListSerialization.MutabilityOptions|NSPropertyListFormat PropertyListSerialization.PropertyListFormat|NSRegularExpressionOptions NSRegularExpression.Options
NSMatchingOptions NSRegularExpression.MatchingOptions|NSMatchingFlags NSRegularExpression.MatchingFlags
NSSearchPathDirectory NSFileManager.SearchPathDirectory|NSSearchPathDomainMask NSFileManager.SearchPathDomainMask
NSDirectoryEnumerationOptions NSFileManager.DirectoryEnumerationOptions|NSCalendarOptions NSCalendar.Options|NSCalendarUnit NSCalendar.Unit
NSDateFormatterStyle DateFormatter.Style|NSDateFormatterBehavior DateFormatter.Behavior|NSNumberFormatterStyle NumberFormatter.Style
NSNumberFormatterBehavior NumberFormatter.Behavior|NSNumberFormatterRoundingMode NumberFormatter.RoundingMode
NSNumberFormatterPadPosition NumberFormatter.PadPosition|NSByteCountFormatterCountStyle ByteCountFormatter.CountStyle
NSByteCountFormatterUnits ByteCountFormatter.Units
NSStringEnumerationOptions NSString.EnumerationOptions|NSStringEncodingConversionOptions NSString.EncodingConversionOptions|NSDataSearchOptions NSData.SearchOptions
NSDataBase64EncodingOptions NSData.Base64EncodingOptions|NSDataBase64DecodingOptions NSData.Base64DecodingOptions
NSURLRequestCachePolicy NSURLRequest.CachePolicy|NSOperationQueuePriority Operation.QueuePriority|NSURLSessionTaskState URLSessionTask.State
NSMassFormatterUnit MassFormatter.Unit|NSLengthFormatterUnit LengthFormatter.Unit|NSEnergyFormatterUnit EnergyFormatter.Unit
NSURLSessionResponseDisposition URLSession.ResponseDisposition|NSURLSessionDelayedRequestDisposition URLSession.DelayedRequestDisposition|NSURLSessionAuthChallengeDisposition URLSession.AuthChallengeDisposition
NSURLCredentialPersistence URLCredential.Persistence|NSURLCacheStoragePolicy URLCache.StoragePolicy|NSStreamEvent Stream.Event
NSStreamStatus Stream.Status|NSPostingStyle NotificationQueue.PostingStyle|NSNotificationCoalescing NotificationQueue.NotificationCoalescing
NSFormattingUnitStyle Formatter.UnitStyle|NSFormattingContext Formatter.Context|NSDateComponentsFormatterUnitsStyle DateComponentsFormatter.UnitsStyle
NSDateComponentsFormatterZeroFormattingBehavior DateComponentsFormatter.ZeroFormattingBehavior|NSDateIntervalFormatterStyle DateIntervalFormatter.Style
NSPredicateOperatorType NSComparisonPredicate.Operator|NSComparisonPredicateModifier NSComparisonPredicate.Modifier
NSComparisonPredicateOptions NSComparisonPredicate.Options|NSCompoundPredicateType NSCompoundPredicate.LogicalType
NSExpressionType NSExpression.ExpressionType|NSPointerFunctionsOptions NSPointerFunctions.Options|NSRoundingMode NSDecimalNumber.RoundingMode|NSCalculationError NSDecimalNumber.CalculationError|NSXMLParserError XMLParser.ErrorCode
NSTaskTerminationReason Process.TerminationReason|NSTimeZoneNameStyle NSTimeZone.NameStyle|NSISO8601DateFormatOptions ISO8601DateFormatter.Options
NSTextCheckingType NSTextCheckingResult.CheckingType'''
TYPEDEFS = {'NSExceptionName': 'NSExceptionName', 'NSKeyValueChangeKey': 'NSKeyValueChangeKey', 'NSNotificationName': 'NSNotification.Name', 'NSRunLoopMode': 'RunLoop.Mode', 'NSStreamPropertyKey': 'Stream.PropertyKey', 'NSStreamSocketSecurityLevel': 'StreamSocketSecurityLevel', 'NSStreamSOCKSProxyConfiguration': 'StreamSOCKSProxyConfiguration', 'NSStreamSOCKSProxyVersion': 'StreamSOCKSProxyVersion', 'NSAttributedStringKey': 'NSAttributedString.Key',
  'NSTextCheckingKey': 'NSTextCheckingKey', 'NSHTTPCookiePropertyKey': 'HTTPCookiePropertyKey', 'NSProgressKind': 'ProgressKind', 'NSProgressUserInfoKey': 'ProgressUserInfoKey', 'NSProgressFileOperationKind': 'Progress.FileOperationKind', 'NSLinguisticTag': 'NSLinguisticTag', 'NSLinguisticTagScheme': 'NSLinguisticTagScheme'}
# (The constants NSLinguisticTagWord and NSLinguisticTagSchemeLemma become .word and .lemma by themselves.)
# Constants of a type above become its members, so these need no type name.
GLOBALS = {'NSURLSessionTaskPriorityDefault': 'NSURLSessionTask.defaultPriority', 'NSURLSessionTaskPriorityLow': 'NSURLSessionTask.lowPriority', 'NSURLSessionTaskPriorityHigh': 'NSURLSessionTask.highPriority',
  'NSUserDefaultsDidChangeNotification': 'UserDefaults.didChangeNotification', 'NSBundleDidLoadNotification': 'Bundle.didLoadNotification',
  'NSPortDidBecomeInvalidNotification': 'Port.didBecomeInvalidNotification', 'NSFileHandleReadCompletionNotification': 'FileHandle.readCompletionNotification',
  'NSCurrentLocaleDidChangeNotification': 'NSLocale.currentLocaleDidChangeNotification',
  'NSUbiquitousKeyValueStoreDidChangeExternallyNotification': 'NSUbiquitousKeyValueStore.didChangeExternallyNotification',
  'NSHTTPCookieComment': 'comment', 'NSHTTPCookieCommentURL': 'commentURL', 'NSHTTPCookieDiscard': 'discard', 'NSHTTPCookieDomain': 'domain', 'NSHTTPCookieExpires': 'expires', 'NSHTTPCookieMaximumAge': 'maximumAge', 'NSHTTPCookieName': 'name', 'NSHTTPCookieOriginURL': 'originURL', 'NSHTTPCookiePath': 'path', 'NSHTTPCookiePort': 'port', 'NSHTTPCookieSecure': 'secure', 'NSHTTPCookieValue': 'value', 'NSHTTPCookieVersion': 'version',
  'NSKeyValueChangeIndexesKey': 'indexesKey', 'NSKeyValueChangeKindKey': 'kindKey', 'NSKeyValueChangeNewKey': 'newKey', 'NSKeyValueChangeOldKey': 'oldKey', 'NSKeyValueChangeNotificationIsPriorKey': 'notificationIsPriorKey', 'NSRunLoopCommonModes': 'common', 'NSDefaultRunLoopMode': 'default',
  'NSStreamDataWrittenToMemoryStreamKey': 'dataWrittenToMemoryStreamKey', 'NSStreamFileCurrentOffsetKey': 'fileCurrentOffsetKey', 'NSStreamSocketSecurityLevelKey': 'socketSecurityLevelKey', 'NSStreamSOCKSProxyConfigurationKey': 'socksProxyConfigurationKey',
  'NSStreamSocketSecurityLevelNone': 'none', 'NSStreamSocketSecurityLevelSSLv2': 'ssLv2', 'NSStreamSocketSecurityLevelSSLv3': 'ssLv3', 'NSStreamSocketSecurityLevelTLSv1': 'tlSv1', 'NSStreamSocketSecurityLevelNegotiatedSSL': 'negotiatedSSL',
  'NSStreamSOCKSProxyHostKey': 'hostKey', 'NSStreamSOCKSProxyPasswordKey': 'passwordKey', 'NSStreamSOCKSProxyPortKey': 'portKey', 'NSStreamSOCKSProxyUserKey': 'userKey', 'NSStreamSOCKSProxyVersionKey': 'versionKey', 'NSStreamSOCKSProxyVersion4': 'version4', 'NSStreamSOCKSProxyVersion5': 'version5'}
ENUMERATORS = '''NSNumberFormatterOrdinalStyle ordinal|NSNumberFormatterCurrencyISOCodeStyle currencyISOCode|NSNumberFormatterCurrencyPluralStyle currencyPlural|NSNumberFormatterCurrencyAccountingStyle currencyAccounting|NSNumberFormatterRoundCeiling ceiling|NSNumberFormatterRoundFloor floor|NSNumberFormatterRoundDown down|NSNumberFormatterRoundUp up|NSNumberFormatterRoundHalfEven halfEven|NSNumberFormatterRoundHalfDown halfDown|NSNumberFormatterRoundHalfUp halfUp
NSDirectPredicateModifier direct|NSAllPredicateModifier all|NSAnyPredicateModifier any|NSCaseInsensitivePredicateOption caseInsensitive
NSDiacriticInsensitivePredicateOption diacriticInsensitive|NSNotPredicateType not|NSAndPredicateType and|NSOrPredicateType or
NSLessThanPredicateOperatorType lessThan|NSLessThanOrEqualToPredicateOperatorType lessThanOrEqualTo|NSGreaterThanPredicateOperatorType greaterThan|NSGreaterThanOrEqualToPredicateOperatorType greaterThanOrEqualTo
NSEqualToPredicateOperatorType equalTo|NSNotEqualToPredicateOperatorType notEqualTo|NSMatchesPredicateOperatorType matches|NSLikePredicateOperatorType like
NSBeginsWithPredicateOperatorType beginsWith|NSEndsWithPredicateOperatorType endsWith|NSInPredicateOperatorType in|NSCustomSelectorPredicateOperatorType customSelector
NSContainsPredicateOperatorType contains|NSBetweenPredicateOperatorType between|NSConstantValueExpressionType constantValue|NSEvaluatedObjectExpressionType evaluatedObject
NSVariableExpressionType variable|NSKeyPathExpressionType keyPath|NSFunctionExpressionType function|NSUnionSetExpressionType unionSet
NSIntersectSetExpressionType intersectSet|NSMinusSetExpressionType minusSet|NSSubqueryExpressionType subquery|NSAggregateExpressionType aggregate
NSAnyKeyExpressionType anyKey|NSBlockExpressionType block|NSConditionalExpressionType conditional
NSRoundPlain plain|NSRoundDown down|NSRoundUp up|NSRoundBankers bankers
NSPropertyListOpenStepFormat openStep|NSPropertyListXMLFormat_v1_0 xml|NSPropertyListBinaryFormat_v1_0 binary
NSNumberFormatterNoStyle none|NSNumberFormatterDecimalStyle decimal|NSNumberFormatterCurrencyStyle currency
NSNumberFormatterPercentStyle percent|NSNumberFormatterScientificStyle scientific|NSNumberFormatterSpellOutStyle spellOut
NSDateFormatterNoStyle none|NSDateFormatterShortStyle short|NSDateFormatterMediumStyle medium|NSDateFormatterLongStyle long|NSDateFormatterFullStyle full
NSDateIntervalFormatterNoStyle none|NSDateIntervalFormatterShortStyle short|NSDateIntervalFormatterMediumStyle medium|NSDateIntervalFormatterLongStyle long|NSDateIntervalFormatterFullStyle full'''
# Selectors whose documented Swift name isn't what the compiler would work out. Those with __ are wrapped in Foundation/Files.swift.
METHODS = {'NSArray': 'filteredArrayUsingPredicate: filtered(using:)|sortedArrayUsingDescriptors: sortedArray(using:)', 'NSMutableArray': 'sortUsingDescriptors: sort(using:)', 'NSSet': 'filteredSetUsingPredicate: filtered(using:)', 'NSNotificationCenter': '''postNotificationName:object: post(name:object:)
postNotificationName:object:userInfo: post(name:object:userInfo:)|postNotification: post(_:)
addObserverForName:object:queue:usingBlock: addObserver(forName:object:queue:using:)''',
'NSURLSessionConfiguration': 'backgroundSessionConfigurationWithIdentifier: background(withIdentifier:)',
'NSProgress': 'discreteProgressWithTotalUnitCount: discreteProgress(totalUnitCount:)',
'NSHTTPCookieStorage': 'sharedCookieStorageForGroupContainerIdentifier: sharedCookieStorage(forGroupContainerIdentifier:)|removeCookiesSinceDate: removeCookies(since:)|sortedCookiesUsingDescriptors: sortedCookies(using:)',
'NSFileManager': '''URLsForDirectory:inDomains: urls(for:in:)|URLForDirectory:inDomain:appropriateForURL:create:error: __url(for:in:appropriateFor:create:)
contentsOfDirectoryAtURL:includingPropertiesForKeys:options:error: __contentsOfDirectory(at:includingPropertiesForKeys:options:)
enumeratorAtPath: __enumerator(atPath:)|enumeratorAtURL:includingPropertiesForKeys:options:errorHandler: __enumerator(at:includingPropertiesForKeys:options:errorHandler:)
attributesOfItemAtPath:error: __attributesOfItem(atPath:)|attributesOfFileSystemForPath:error: __attributesOfFileSystem(forPath:)|setAttributes:ofItemAtPath:error: __setAttributes(_:ofItemAtPath:)
createDirectoryAtPath:withIntermediateDirectories:attributes:error: __createDirectory(atPath:withIntermediateDirectories:attributes:)|createDirectoryAtURL:withIntermediateDirectories:attributes:error: __createDirectory(at:withIntermediateDirectories:attributes:)
createFileAtPath:contents:attributes: __createFile(atPath:contents:attributes:)|subpathsAtPath: __subpaths(atPath:)''',
'NSBundle': '''pathsForResourcesOfType:inDirectory: paths(forResourcesOfType:inDirectory:)
URLForResource:withExtension: url(forResource:withExtension:)|URLForResource:withExtension:subdirectory: url(forResource:withExtension:subdirectory:)
pathForResource:ofType: path(forResource:ofType:)|pathForResource:ofType:inDirectory: path(forResource:ofType:inDirectory:)
objectForInfoDictionaryKey: object(forInfoDictionaryKey:)|localizedStringForKey:value:table: localizedString(forKey:value:table:)''',
'NSRunLoop': 'addTimer:forMode: add(_:forMode:)|addPort:forMode: add(_:forMode:)|runMode:beforeDate: run(mode:before:)',
'NSPropertyListSerialization': '''propertyListWithData:options:format:error: propertyList(from:options:format:)
dataWithPropertyList:format:options:error: data(fromPropertyList:format:options:)''',
'NSOperationQueue': 'addOperationWithBlock: addOperation(_:)',
'NSJSONSerialization': '''JSONObjectWithData:options:error: jsonObject(with:options:)|dataWithJSONObject:options:error: data(withJSONObject:options:)
isValidJSONObject: isValidJSONObject(_:)''',
'NSString': 'componentsSeparatedByCharactersInSet: components(separatedBy:)|stringByPaddingToLength:withString:startingAtIndex: padding(toLength:withPad:startingAt:)',
'NSCharacterSet': 'characterSetWithCharactersInString: init(charactersIn:)|characterSetWithRange: init(range:)|characterSetWithBitmapRepresentation: init(bitmapRepresentation:)',
'NSMutableCharacterSet': '''addCharactersInRange: addCharacters(in:)|addCharactersInString: addCharacters(in:)|removeCharactersInRange: removeCharacters(in:)
removeCharactersInString: removeCharacters(in:)|formIntersectionWithCharacterSet: formIntersection(with:)|formUnionWithCharacterSet: formUnion(with:)''',
'NSDateFormatter': 'localizedStringFromDate:dateStyle:timeStyle: localizedString(from:dateStyle:timeStyle:)',
'NSDirectoryEnumerator': 'fileAttributes __fileAttributes()',
'NSTimer': 'initWithFireDate:interval:target:selector:userInfo:repeats: init(fireAt:interval:target:selector:userInfo:repeats:)|scheduledTimerWithTimeInterval:target:selector:userInfo:repeats: scheduledTimer(timeInterval:target:selector:userInfo:repeats:)'}
SETS = '''controlCharacterSet controlCharacters|whitespaceCharacterSet whitespaces|whitespaceAndNewlineCharacterSet whitespacesAndNewlines
decimalDigitCharacterSet decimalDigits|letterCharacterSet letters|lowercaseLetterCharacterSet lowercaseLetters|uppercaseLetterCharacterSet uppercaseLetters
nonBaseCharacterSet nonBaseCharacters|alphanumericCharacterSet alphanumerics|decomposableCharacterSet decomposables|illegalCharacterSet illegalCharacters
punctuationCharacterSet punctuationCharacters|capitalizedLetterCharacterSet capitalizedLetters|symbolCharacterSet symbols|newlineCharacterSet newlines
URLFragmentAllowedCharacterSet urlFragmentAllowed|URLHostAllowedCharacterSet urlHostAllowed|URLPasswordAllowedCharacterSet urlPasswordAllowed
URLPathAllowedCharacterSet urlPathAllowed|URLQueryAllowedCharacterSet urlQueryAllowed|URLUserAllowedCharacterSet urlUserAllowed'''
CLASS_LEVEL = {'discreteProgressWithTotalUnitCount:', 'scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:', 'backgroundSessionConfigurationWithIdentifier:', 'sharedCookieStorageForGroupContainerIdentifier:', 'localizedStringFromDate:dateStyle:timeStyle:', 'propertyListWithData:options:format:error:', 'dataWithPropertyList:format:options:error:', 'characterSetWithCharactersInString:', 'characterSetWithRange:', 'characterSetWithBitmapRepresentation:', 'JSONObjectWithData:options:error:', 'dataWithJSONObject:options:error:', 'isValidJSONObject:'}

SET = 'Object Bool Double Float Integer'.split()
def write_methods(f, c):
    f.write('  Methods:\n')
    for pair in re.split(r'[|\n]', METHODS[c]):
        sel, swift = pair.split()
        f.write(f"  - Selector: '{sel}'\n    MethodKind: {'Class' if sel in CLASS_LEVEL else 'Instance'}\n    SwiftName: '{swift}'\n")
        # Classes have this one too.
        if sel == 'pathsForResourcesOfType:inDirectory:': f.write(f"  - Selector: '{sel}'\n    MethodKind: Class\n    SwiftName: '{swift}'\n")

with open(os.path.join(out, 'Foundation.apinotes'), 'w') as f:
    f.write('---\nName: Foundation\nClasses:\n')
    for c in sorted((set(DROP) | set(SPECIAL)) & declared):
        f.write(f'- Name: {c}\n  SwiftName: {SPECIAL.get(c, c[2:])}\n')
        if c in METHODS: write_methods(f, c)
        if c == 'NSUndoManager': f.write("  Methods:\n  - Selector: 'removeAllActionsWithTarget:'\n    MethodKind: Instance\n    SwiftPrivate: true\n")
        if c == 'NSDirectoryEnumerator': f.write('  Properties:\n  - Name: directoryAttributes\n    PropertyKind: Instance\n    SwiftPrivate: true\n')
        if c == 'NSFileHandle':
            f.write('  Properties:\n')
            for n in 'StandardInput', 'StandardOutput', 'StandardError', 'NullDevice':
                f.write(f'  - Name: fileHandleWith{n}\n    PropertyKind: Class\n    SwiftName: {n[0].lower()}{n[1:]}\n')
    for c in 'NSArray', 'NSMutableArray', 'NSSet', 'NSNotificationCenter', 'NSFileManager', 'NSString', 'NSMutableCharacterSet', 'NSCharacterSet':
        f.write(f'- Name: {c}\n'); write_methods(f, c)
        if c == 'NSString':
            f.write('  Properties:\n')
            for n in 'uppercase', 'lowercase': f.write(f'  - Name: {n}String\n    PropertyKind: Instance\n    SwiftName: {n}d\n')
    f.write('  Properties:\n')
    for pair in re.split(r'[|\n]', SETS):
        f.write("  - Name: {}\n    PropertyKind: Class\n    SwiftName: {}\n".format(*pair.split()))
    # Without these the compiler drops "URL" from the end, because the class is a URL too.
    f.write('- Name: NSURL\n  Properties:\n')
    for p in 'baseURL', 'absoluteURL', 'filePathURL':
        f.write(f'  - Name: {p}\n    PropertyKind: Instance\n    SwiftName: {p}\n')
    f.write('- Name: NSProcessInfo\n  Properties:\n  - Name: systemUptime\n    PropertyKind: Instance\n    SwiftPrivate: true\n')  # A whole number here.
    # Foundation/Decimals.swift and Foundation/Archiving.swift have the ones that apps see.
    hidden = "    MethodKind: {}\n    SwiftPrivate: true\n"
    decimal = '  Properties:\n  - Name: decimalValue\n    PropertyKind: Instance\n    SwiftPrivate: true\n'
    # Every object has it in GNUstep. In Swift it would be `handle(_:)`, and an app's own `#selector(handle)` ambiguous.
    f.write("- Name: NSObject\n  Methods:\n  - Selector: 'handlePortMessage:'\n" + hidden.format('Instance'))
    f.write('- Name: NSNumber\n' + decimal)
    f.write("- Name: NSDecimalNumber\n  Methods:\n  - Selector: 'initWithDecimal:'\n" + hidden.format('Instance')
            + "  - Selector: 'decimalNumberByRaisingToPower:'\n    MethodKind: Instance\n    SwiftName: 'raising(toThePower:)'\n"
            + "  - Selector: 'decimalNumberByRaisingToPower:withBehavior:'\n    MethodKind: Instance\n    SwiftName: 'raising(toThePower:withBehavior:)'\n" + decimal
            + '  - Name: notANumber\n    PropertyKind: Class\n    SwiftName: notANumber\n')
    f.write('- Name: NSKeyedUnarchiver\n  Methods:\n')
    for m in 'Class:', 'Classes:': f.write(f"  - Selector: 'unarchivedObjectOf{m}fromData:error:'\n" + hidden.format('Class'))
    f.write("- Name: NSKeyedArchiver\n  Methods:\n  - Selector: 'archivedDataWithRootObject:requiringSecureCoding:error:'\n" + hidden.format('Class'))
    f.write('- Name: NSUserDefaults\n  SwiftName: UserDefaults\n  Methods:\n')
    f.write("  - Selector: 'registerDefaults:'\n    MethodKind: Instance\n    SwiftName: 'register(defaults:)'\n")
    for t in SET: f.write(f"  - Selector: 'set{t}:forKey:'\n    MethodKind: Instance\n    SwiftName: 'set(_:forKey:)'\n")
    f.write('- Name: NSUbiquitousKeyValueStore\n  Methods:\n')
    for t in 'Array', 'Bool', 'Data', 'Dictionary', 'Double', 'LongLong', 'Object', 'String':
        f.write(f"  - Selector: 'set{t}:forKey:'\n    MethodKind: Instance\n    SwiftName: 'set(_:forKey:)'\n")
    f.write('Protocols:\n')
    for p in PROTOCOLS: f.write(f'- Name: {p}\n  SwiftName: {p[2:]}\n')
    f.write('Globals:\n')
    for c, n in GLOBALS.items(): f.write(f'- Name: {c}\n  SwiftName: {n}\n')
    f.write('Enumerators:\n')
    for pair in re.split(r'[|\n]', ENUMERATORS): f.write('- Name: {}\n  SwiftName: {}\n'.format(*pair.split()))
    f.write('Tags:\n')
    for pair in re.split(r'[|\n]', TAGS):
        f.write('- Name: {}\n  SwiftName: {}\n'.format(*pair.split()))
    f.write('Typedefs:\n')
    for c, n in TYPEDEFS.items(): f.write(f'- Name: {c}\n  SwiftName: {n}\n  SwiftWrapper: struct\n')
