"""Rewrites frameworks/Tests/CoreDataTests.swift for a compiler that has the real @NSManaged. Usage: coredata.py INPUT OUTPUT"""
import re, sys
s = open(sys.argv[1]).read()
def function(m):
    verb, name, args = m[1], m[2], m[3]
    many = 'NSSet' in args or 'NSOrderedSet' in args
    if verb == 'insertInto': objc = f'insertObject:in{name}AtIndex:'
    elif args.startswith('at idx'): objc = f'removeObjectFrom{name}AtIndex:'
    else: objc = {'addTo': 'add', 'removeFrom': 'remove'}[verb] + name + (':' if many else 'Object:')
    return f'@objc({objc}) @NSManaged public func {verb}{name}({args})'
s = re.sub(r'@_NSManagedFunction public func (addTo|removeFrom|insertInto)(\w+)\(([^)]*)\)', function, s)
s = s.replace('@_NSManaged ', '@NSManaged ')
s = re.sub(r'public class func fetchRequest\(\)', '@nonobjc public class func fetchRequest()', s)
s = s.replace('final class Watcher: NSFetched', 'final class Watcher: NSObject, NSFetched')
open(sys.argv[2], 'w').write(s)
