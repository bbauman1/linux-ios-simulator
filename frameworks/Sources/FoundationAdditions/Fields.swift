// The stored properties of a type without a value of it. Mirror finds them the same way.
struct FieldInfo { var name: UnsafePointer<CChar>?, release: (@convention(c) (UnsafePointer<CChar>?) -> Void)?, isStrong = false, isVar = false }
@_silgen_name("swift_reflectionMirror_recursiveCount") func fieldCount(_: Any.Type) -> Int
@_silgen_name("swift_reflectionMirror_recursiveChildMetadata") func fieldType(_: Any.Type, index: Int, fieldMetadata: UnsafeMutablePointer<FieldInfo>) -> Any.Type
