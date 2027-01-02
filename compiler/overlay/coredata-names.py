#!/usr/bin/env python3
"""Lets Objective-C use Core Data, whose source in frameworks/ is Swift.

coredata-names.py SOURCE OUTPUT      gives a source file's classes and methods the names that Apple's headers have
coredata-names.py --header FILE      fits the header that the compiler wrote to code that expects Apple's
coredata-names.py --strings FOLDER   writes the source's constants as Objective-C's
"""
import pathlib, re, sys

# Class: Swift declaration (up to its first bracket or type) = selector
SELECTORS = {
"NSManagedObjectContext": """
var persistentStoreCoordinator = persistentStoreCoordinator
var parent = parentContext
init(concurrencyType = initWithConcurrencyType:
func perform(_ block: @escaping () -> Void) = performBlock:
func performAndWait(_ block: () -> Void) = performBlockAndWait:
func registeredObject( = objectRegisteredForID:
func object( = objectWithID:
func existingObject( = existingObjectWithID:error:
func insert( = insertObject:
func delete( = deleteObject:
func assign( = assignObject:toPersistentStore:
func obtainPermanentIDs( = obtainPermanentIDsForObjects:error:
func execute( = executeRequest:error:
func save( = save:
func refresh( = refreshObject:mergeChanges:
func mergeChanges(fromContextDidSave = mergeChangesFromContextDidSaveNotification:
func mergeChanges(fromRemoteContextSave = mergeChangesFromRemoteContextSave:intoContexts:
""",
"NSManagedObject": """
init(entity = initWithEntity:insertIntoManagedObjectContext:
init(context = initWithContext:
func hasFault( = hasFaultForRelationshipNamed:
func committedValues( = committedValuesForKeys:
func primitiveValue( = primitiveValueForKey:
func setPrimitiveValue( = setPrimitiveValue:forKey:
func objectIDs( = objectIDsForRelationshipNamed:
func willAccessValue( = willAccessValueForKey:
func didAccessValue( = didAccessValueForKey:
func validateForInsert( = validateForInsert:
func validateForUpdate( = validateForUpdate:
func validateForDelete( = validateForDelete:
func mutableOrderedSetValue(forKeyPath = mutableOrderedSetValueForKeyPath:
func mutableOrderedSetValue( = mutableOrderedSetValueForKey:
""",
"NSManagedObjectID": "func uriRepresentation( = URIRepresentation",
"NSEntityDescription": """
func entity(forEntityName = entityForName:inManagedObjectContext:
func insertNewObject( = insertNewObjectForEntityForName:inManagedObjectContext:
func relationships( = relationshipsWithDestinationEntity:
func isKindOf( = isKindOfEntity:
""",
"NSManagedObjectModel": """
init?(contentsOf = initWithContentsOfURL:
init?(byMerging = modelByMergingModels:
func mergedModel( = mergedModelFromBundles:
func entities( = entitiesForConfiguration:
func setEntities( = setEntities:forConfiguration:
func isConfiguration( = isConfiguration:compatibleWithStoreMetadata:
""",
"NSPropertyDescription": "", "NSAttributeDescription": "", "NSDerivedAttributeDescription": "", "NSRelationshipDescription": "", "NSFetchedPropertyDescription": "",
"NSExpressionDescription": "", "NSFetchIndexElementDescription": "", "NSFetchIndexDescription": "", "NSPersistentStore": "",
"NSPersistentStoreCoordinator": """
init(managedObjectModel = initWithManagedObjectModel:
func perform(_ block: @escaping () -> Void) = performBlock:
func addPersistentStore(ofType = addPersistentStoreWithType:configuration:URL:options:error:
func addPersistentStore(with = addPersistentStoreWithDescription:completionHandler:
func remove( = removePersistentStore:error:
func persistentStore( = persistentStoreForURL:
func url( = URLForPersistentStore:
func setURL( = setURL:forPersistentStore:
func metadata( = metadataForPersistentStore:
func setMetadata( = setMetadata:forPersistentStore:
func metadataForPersistentStore(ofType = metadataForPersistentStoreOfType:URL:options:error:
func destroyPersistentStore(at url: URL, ofType = destroyPersistentStoreAtURL:withType:options:error:
func replacePersistentStore( = replacePersistentStoreAtURL:destinationOptions:withPersistentStoreFromURL:sourceOptions:storeType:error:
func migratePersistentStore( = migratePersistentStore:toURL:options:withType:error:
func managedObjectID( = managedObjectIDForURIRepresentation:
""",
"NSPersistentContainer": """
init(name: String) = initWithName:
init(name: String, managedObjectModel = initWithName:managedObjectModel:
func loadPersistentStores( = loadPersistentStoresWithCompletionHandler:
func performBackgroundTask(_ block: @escaping (NSManagedObjectContext) -> Void) = performBackgroundTask:
""",
"NSPersistentStoreDescription": """
var url = URL
init(url = initWithURL:
func setOption( = setOption:forKey:
func setValue( = setValue:forPragmaNamed:
""",
"NSMergePolicy": "init(merge = initWithMergeType:\n" + "\n".join(f"class var {n} = {n}MergePolicy" for n in "error rollback overwrite mergeByPropertyObjectTrump mergeByPropertyStoreTrump".split()),
}
# Swift gives each case the name of its enum and its own. Apple's differ.
CASES = {
"NSManagedObjectContextConcurrencyType": "NSConfinementConcurrencyType NSPrivateQueueConcurrencyType NSMainQueueConcurrencyType",
"NSMergePolicyType": "NSErrorMergePolicyType NSMergeByPropertyStoreTrumpMergePolicyType NSMergeByPropertyObjectTrumpMergePolicyType NSOverwriteMergePolicyType NSRollbackMergePolicyType",
"NSAttributeType": " ".join(f"NS{n}AttributeType" for n in "Undefined Integer16 Integer32 Integer64 Decimal Double Float String Boolean Date BinaryData UUID URI Transformable ObjectID Composite".split()),
"NSFetchIndexElementType": "NSFetchIndexElementTypeBinary NSFetchIndexElementTypeRTree",
"NSDeleteRule": "NSNoActionDeleteRule NSNullifyDeleteRule NSCascadeDeleteRule NSDenyDeleteRule",
}
# Objective-C calls these where Swift has generic functions or numbers that can't be missing.
MORE = """
extension NSManagedObjectContext {
  @objc(executeFetchRequest:error:) public func _execute(_ request: _NSFetchRequestBase) throws -> [Any] { try results(request) }
  @objc(_executeInCurrent:error:) class func _executeInCurrent(_ request: _NSFetchRequestBase) throws -> [Any] {
    guard let context = current else { throw failure(NSCoreDataError, "execute() works only inside perform of a context") }
    return try context.results(request)
  }
  @objc(countForFetchRequest:error:) public func _count(_ request: _NSFetchRequestBase, _ error: NSErrorPointer) -> Int {
    do { return try count(for: request) } catch let problem as NSError { error?.pointee = problem; return NSNotFound }
  }
}
"""

# Properties that Objective-C sets by one name and reads by another, `optional` and `isOptional`, or whose name has other letters.
def flags(name, *names):
    lines = [f"  @objc({o}) public var _{o}: {t} {{ get {{ {s} }} @objc(set{o[0].upper() + o[1:]}:) set {{ {s} = newValue }} }}\n" for o, s, t in names]
    return f"extension {name} {{\n{''.join(lines)}}}\n"
MODEL = "\n" + flags("NSPropertyDescription", ("optional", "isOptional", "Bool"), ("transient", "isTransient", "Bool"), ("indexedBySpotlight", "isIndexedBySpotlight", "Bool")) \
    + flags("NSRelationshipDescription", ("ordered", "isOrdered", "Bool")) + flags("NSEntityDescription", ("abstract", "isAbstract", "Bool")) + flags("NSFetchIndexElementDescription", ("ascending", "isAscending", "Bool")) \
    + "extension NSRelationshipDescription { @objc(toMany) public var _toMany: Bool { isToMany } }\n"
STORE = "\n" + flags("NSPersistentStore", ("URL", "url", "URL?"), ("readOnly", "isReadOnly", "Bool"))

# Mapping models call these by name, and pass on a relationship's objects, which are a set.
MIGRATION = """
extension NSMigrationManager {
  @objc(destinationInstancesForEntityMappingNamed:sourceInstances:) func _destinations(_ name: String, _ of: Any?) -> [NSManagedObject] {
    destinationInstances(forEntityMappingName: name, sourceInstances: of.map { NSEntityMigrationPolicy.objects($0) })
  }
  @objc(sourceInstancesForEntityMappingNamed:destinationInstances:) func _sources(_ name: String, _ of: Any?) -> [NSManagedObject] {
    sourceInstances(forEntityMappingName: name, destinationInstances: of.map { NSEntityMigrationPolicy.objects($0) })
  }
}
"""

def cases(text):
    for enum, names in CASES.items():
        m = re.search(r"^public enum " + enum + r": UInt, Sendable \{\s*case (.*?)\s*\}", text, re.M | re.S)
        if not m: continue
        all = re.sub(r"\n\s*case ", ", ", m[1])
        one = "; ".join(f"@objc({name}) case {case.strip()}" for name, case in zip(names.split(), all.split(","), strict=True))
        text = text.replace(m[0], f"@objc({enum}) public enum {enum}: UInt, Sendable {{ {one} }}")
    return text

def members(name, text):
    """The text of one class with selectors before its members."""
    table = [l.rsplit(" = ", 1) for l in SELECTORS[name].strip().split("\n") if l]
    lines = text.split("\n"); used = set()
    for i, line in enumerate(lines):
        m = re.match(r"  ((?:@\w+ )*)((?:open|public|internal\(set\)|private\(set\)|required|convenience|override|class|weak|dynamic) )+(.*)", line)
        if not m or line.startswith("  public static") or "@objc" in line: continue
        if "NSSnapshotEventType" in line or "class func description()" in line: continue  # a structure in Swift, and a name that NSObject has
        rest = line[m.start(3):]; full = ("class " if " class " in line[:m.start(3)] else "") + rest
        selector = next((s for swift, s in table if rest.startswith(swift) or full.startswith(swift)), None)
        if selector:
            used.add(selector); lines[i] = f"  @objc({selector}) " + line[2:]
        if name == "NSManagedObject":
            # Objective-C code has subclasses of this one. They lack Swift's table of methods, so each member is either found by its
            # Objective-C name or can't be overridden.
            own = "<" in rest.split("(")[0] or re.match(r"(var|func) _", rest)
            lines[i] = "  final " + line[2:] if own else ("  " if selector else "  @objc ") + "dynamic ".join(["", lines[i][2:]]) if not selector else re.sub(r"^(  @objc\([^)]*\)) ", r"\1 dynamic ", lines[i])
    missing = [s for _, s in table if s not in used]
    if missing: sys.exit(f"coredata-names.py: {name} lacks {missing}")
    return "\n".join(lines)

def source(text):
    text = cases(text).replace("configuration: String?, url: URL?, isReadOnly", "configuration: String?, isReadOnly").replace("  open var type = NSSQLiteStoreType", "  open var url: URL?\n  open var type = NSSQLiteStoreType")
    def named(m):
        name = m[1]
        kind = "" if name == "NSManagedObject" or name not in SELECTORS else "@objcMembers "
        return f"@objc({name}) {kind}open class {name}:"
    # Every NSObject can be observed there. This one is the better match for stored objects, which tell more exactly.
    text = text.replace("extension NSObjectProtocol where Self: NSManagedObject {", "extension _KeyValueCodingAndObserving where Self: NSManagedObject {")
    text = text.replace("  func find(", "  @nonobjc func find(").replace("  @_disfavoredOverload public class func fetchRequest()", "  @objc @_disfavoredOverload public class func fetchRequest()")
    # NSFetchedResultsController is in CoreDataRequests.m, and the functions of its delegate may be missing.
    text = text.replace("final class Results {", "@objc(_SIMFetchedResults) final class Results: NSObject {").replace("self.path = path }\n  deinit", "self.path = path; super.init() }\n  deinit")
    text = text.replace("  weak var delegate: (any NSFetchedResultsControllerDelegate)?", "  @objc weak var delegate: (any NSFetchedResultsControllerDelegate)?")
    text = re.sub(r"(delegate\?\.controller\w*)\(", r"\1?(", text)
    out = []
    for part in re.split(r"(?=^open class )", text, flags=re.M):
        m = re.match(r"open class (\w+):", part)
        if m and m[1] in SELECTORS:
            end = part.find("\n}\n"); end = len(part) if end < 0 else end
            part = members(m[1], part[:end]) + part[end:]
        out.append(re.sub(r"^open class (NS\w+):", named, part, flags=re.M))
    return "".join(out)

def others(text):
    """Rest.swift has the names that do nothing. Objective-C's own classes have some of them already, and the rest are for Swift only."""
    text = re.sub(r"^  public (?:static )?func (new|observeValue|observationInfo|setObservationInfo)\(.*\n", "", text, flags=re.M)
    text = re.sub(r"^extension NSFetchedResultsController \{.*?^\}\n", "", text, flags=re.M | re.S)
    text = re.sub(r"^  open func (value\(forKey|setValue\()", r"  open override func \1", text, flags=re.M)
    return re.sub(r"^extension ", "@nonobjc extension ", text, flags=re.M)

def strings(folder):
    """The constants of the Swift source, for Objective-C."""
    found = []
    for path in sorted(folder.glob("*.swift")):
        text = path.read_text()
        for line in re.findall(r'^public let (NS\w+ = ".*)', text, re.M): found += re.findall(r'(NS\w+) = "([^"]*)"', line)
        for line in re.findall(r"^  public static let (NS\w+ = Self\(.*)", text, re.M): found += [(n + "Notification", v) for n, v in re.findall(r'(NS\w+) = Self\("([^"]*)"\)', line)]
        for line in re.findall(r"^public let (NS\w+ = \d.*)", text, re.M): found += re.findall(r"(NS\w+) = (\d+)", line)
    return "\n".join(f"#define {n} {v}" if v.isdigit() else f'#define {n} @"{v}"' for n, v in found)

def header(path):
    text = path.read_text()
    # The compiler forbids subclasses in Objective-C. Those of NSManagedObject work, because its methods are found by name.
    text = text.replace("__attribute__((objc_subclassing_restricted)) ", "")
    path.write_text(text)

if sys.argv[1] == "--header": header(pathlib.Path(sys.argv[2]))
elif sys.argv[1] == "--strings": print(strings(pathlib.Path(sys.argv[2])))
else:
    text = pathlib.Path(sys.argv[1]).read_text()
    text = others(text) if sys.argv[1].endswith("/Rest.swift") else source(text)
    if sys.argv[1].endswith("Fetch.swift"): text += MORE
    if sys.argv[1].endswith("Model.swift"): text += MODEL
    if sys.argv[1].endswith("Coordinator.swift"): text += STORE
    if sys.argv[1].endswith("Migration.swift"): text += MIGRATION
    pathlib.Path(sys.argv[2]).write_text(text)
