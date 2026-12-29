#!/usr/bin/env python3
"""Write Foundation.apinotes: the Swift names Apple documents for Foundation classes.

usage: foundation-names.py OUTPUT_DIR (the folder with module.modulemap)
"""
import os, re, sys
out = sys.argv[1]
declared = set()
for root, _, files in os.walk(os.path.join(out, 'Foundation')):
    for f in files:
        if f.endswith('.h'): declared |= set(re.findall(r'@interface\s+(NS\w+)\s*(?:<\w[^>]*>)?\s*:', open(os.path.join(root, f), errors='replace').read()))
# Classes that lose the NS prefix in Swift. Those with a Swift value type (NSURL, NSData, NSDate...) keep it.
DROP = '''NSBlockOperation NSBundle NSByteCountFormatter NSCachedURLResponse NSDateComponentsFormatter NSDateFormatter
NSDateIntervalFormatter NSDimension NSEnergyFormatter NSFileHandle NSFileManager NSFileWrapper NSFormatter
NSHTTPCookie NSHTTPCookieStorage NSHTTPURLResponse NSHost NSInputStream NSISO8601DateFormatter NSJSONSerialization
NSLengthFormatter NSMassFormatter NSMeasurementFormatter NSMessagePort NSNetService NSNetServiceBrowser
NSNotificationCenter NSNotificationQueue NSNumberFormatter NSOperation NSOperationQueue NSOutputStream
NSPersonNameComponentsFormatter NSPipe NSPort NSProcessInfo NSProgress NSPropertyListSerialization NSRunLoop NSScanner
NSSocketPort NSStream NSThread NSTimer NSUndoManager NSUnit NSUnitAcceleration NSUnitAngle NSUnitArea
NSUnitConcentrationMass NSUnitConverter NSUnitConverterLinear NSUnitDispersion NSUnitDuration NSUnitElectricCharge
NSUnitElectricCurrent NSUnitElectricPotentialDifference NSUnitElectricResistance NSUnitEnergy NSUnitFrequency
NSUnitFuelEfficiency NSUnitIlluminance NSUnitLength NSUnitMass NSUnitPower NSUnitPressure NSUnitSpeed
NSUnitTemperature NSUnitVolume NSURLAuthenticationChallenge NSURLCache NSURLCredential NSURLCredentialStorage
NSURLProtectionSpace NSURLProtocol NSURLResponse NSURLSession NSURLSessionConfiguration NSURLSessionDataTask
NSURLSessionDownloadTask NSURLSessionStreamTask NSURLSessionTask NSURLSessionUploadTask NSUserDefaults
NSValueTransformer NSXMLDTD NSXMLDTDNode NSXMLDocument NSXMLElement NSXMLNode NSXMLParser NSDirectoryEnumerator'''.split()
SPECIAL = {'NSTask': 'Process', 'NSDirectoryEnumerator': 'FileManager.DirectoryEnumerator'}
with open(os.path.join(out, 'Foundation.apinotes'), 'w') as f:
    f.write('---\nName: Foundation\nClasses:\n')
    for c in sorted((set(DROP) | set(SPECIAL)) & declared):
        f.write(f'- Name: {c}\n  SwiftName: {SPECIAL.get(c, c[2:])}\n')
