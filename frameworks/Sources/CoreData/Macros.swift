/// Stands for @NSManaged, which needs Objective-C. The build puts it there.
@attached(accessor) public macro _NSManaged() = #externalMacro(module: "CoreDataMacros", type: "ManagedMacro")
/// Stands for @NSManaged on functions such as `addToBooks(_:)`.
@attached(body) public macro _NSManagedFunction() = #externalMacro(module: "CoreDataMacros", type: "ManagedFunctionMacro")
