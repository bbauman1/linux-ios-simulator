// Which of UIKit's protocols a class conforms to, found in one pass over what the compiler wrote down about all types.
//
// Asking Swift with `is` looks through every conformance of every loaded library when the answer is no. An app with many packages has
// tens of thousands of those and hundreds of classes, and asking for each class and each protocol took seconds at every start. A yes
// costs Swift as much the first time, so it is only asked where a conformance has conditions.

@_silgen_name("swift_enumerateAllMetadataSections")
private func _eachImage(_ body: @convention(c) (UnsafeRawPointer, UnsafeMutableRawPointer) -> Bool, _ context: UnsafeMutableRawPointer)
@_silgen_name("swift_getTypeContextDescriptor")
private func _descriptor(_ type: UnsafeRawPointer) -> UnsafeRawPointer?

struct _Conformances {
    private struct Found { let place: Int, isCertain: Bool }
    /// For the description of a type, the places of its protocols in `protocols`.
    private var found: [UnsafeRawPointer: [Found]] = [:]
    /// Protocols that this can't look up, so that Swift has to be asked.
    private var unknown: [Int] = []
    private let places: [UnsafeRawPointer: Int]
    private var images = 0

    init(_ protocols: [Any.Type]) {
        var places: [UnsafeRawPointer: Int] = [:]
        for (i, type) in protocols.enumerated() {
            // Metadata of `any P`: its kind, flags, the number of protocols and then those. A superclass would come before them.
            let p = unsafeBitCast(type, to: UnsafeRawPointer.self)
            let hasSuperclass = p.load(fromByteOffset: 8, as: UInt32.self) & 0x4000_0000 != 0
            guard p.load(as: Int.self) == 0x303, p.load(fromByteOffset: 12, as: UInt32.self) == 1, !hasSuperclass else { unknown.append(i); continue }
            places[p.load(fromByteOffset: 16, as: UnsafeRawPointer.self)] = i
        }
        self.places = places
    }

    /// The protocols that a class conforms to, in their order. `ask` is for those where only Swift knows.
    mutating func protocols(of type: AnyClass, ask: (Int) -> Bool) -> [Int] {
        update()
        var certain: Set<Int> = [], maybe = Set(unknown), c: AnyClass? = type
        while let k = c {
            if let d = _descriptor(unsafeBitCast(k, to: UnsafeRawPointer.self)), let more = found[d] {
                for f in more { if f.isCertain { certain.insert(f.place) } else { maybe.insert(f.place) } }
            }
            c = _getSuperclass(k)
        }
        return (certain.union(maybe.subtracting(certain).filter(ask))).sorted()
    }

    /// Reads the libraries that were loaded since the last time.
    private mutating func update() {
        var sections: [UnsafeRawPointer] = []
        withUnsafeMutablePointer(to: &sections) {
            _eachImage({ image, list in list.assumingMemoryBound(to: [UnsafeRawPointer].self).pointee.append(image); return true }, $0)
        }
        guard sections.count != images else { return }
        images = sections.count
        found = [:]
        func target(_ p: UnsafeRawPointer, isIndirect: Bool, mask: Int = ~0) -> UnsafeRawPointer? {
            let place = p + (Int(p.load(as: Int32.self)) & mask)
            return isIndirect ? place.load(as: UnsafeRawPointer?.self) : place
        }
        for section in sections {
            // After a version, the image's address and two unused words come the ranges: protocols, then conformances.
            guard var record = section.load(fromByteOffset: 48, as: UnsafeRawPointer?.self) else { continue }
            let end = record + section.load(fromByteOffset: 56, as: Int.self)
            while record < end {
                let conformance = record + Int(record.load(as: Int32.self))
                record += 4
                let isIndirect = conformance.load(as: Int32.self) & 1 != 0
                guard let named = target(conformance, isIndirect: isIndirect, mask: ~1), let place = places[named] else { continue }
                // 0 is a type of the same image, 1 one of another. The others are for Objective-C.
                let flags = conformance.load(fromByteOffset: 12, as: UInt32.self), kind = flags >> 3 & 7
                guard kind < 2, let type = target(conformance + 4, isIndirect: kind == 1) else { continue }
                found[type, default: []].append(Found(place: place, isCertain: flags & 0x8ff00 == 0))  // no conditions, and not tied to an actor
            }
        }
    }
}
