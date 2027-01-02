import Foundation

/// One Mach-O object file for Intel processors, as it lies in a static library for the iOS Simulator, turned into an ELF object
/// that Linux can link. The machine code stays as it is: both systems call C functions the same way. What changes is the container,
/// the relocations, the unwind tables and the names of the system functions that work differently here.
struct AppleObject {
    struct Section {
        var segment: String, name: String
        var address: UInt64, size: Int, offset: Int, alignment: Int
        var relocations: Int, relocationCount: Int, flags: UInt32
        var type: UInt32 { flags & 0xff }
        var isEmpty: Bool { [0x1, 0xc, 0x12].contains(type) }
        var isCode: Bool { flags & 0x8000_0400 != 0 }
    }

    struct Symbol {
        var name: String, type: UInt8, section: Int, description: UInt16, value: UInt64
        var isUndefined: Bool { type & 0xe == 0 && value == 0 }
        var isCommon: Bool { type & 0xe == 0 && value != 0 }
        var isExternal: Bool { type & 1 != 0 }
    }

    let name: String
    let bytes: [UInt8]
    private(set) var sections: [Section] = []
    private(set) var symbols: [Symbol] = []

    init(name: String, bytes: [UInt8]) throws {
        self.name = name
        self.bytes = bytes
        guard bytes.count >= 32, Self.read32(bytes, 0) == 0xfeed_facf, Self.read32(bytes, 4) == 0x0100_0007 else {
            throw SimBuildError("\(name) is not an object file for Intel simulators")
        }
        var command = 32
        for _ in 0..<Self.read32(bytes, 16) {
            guard command + 8 <= bytes.count else { throw damaged }
            let kind = Self.read32(bytes, command), size = Int(Self.read32(bytes, command + 4))
            guard size >= 8, command + size <= bytes.count else { throw damaged }
            if kind == 0x19, size >= 72 {
                let count = Int(Self.read32(bytes, command + 64))
                guard 72 + 80 * count <= size else { throw damaged }
                for index in 0..<count { sections.append(try section(at: command + 72 + 80 * index)) }
            } else if kind == 0x2, size >= 24 {
                try readSymbols(at: command)
            }
            command += size
        }
    }

    private var damaged: SimBuildError { SimBuildError("\(name) is damaged") }

    private func section(at start: Int) throws -> Section {
        let section = Section(
            segment: Self.text(bytes, start + 16, limit: 16), name: Self.text(bytes, start, limit: 16),
            address: Self.read64(bytes, start + 32), size: Int(truncatingIfNeeded: Self.read64(bytes, start + 40)),
            offset: Int(Self.read32(bytes, start + 48)), alignment: 1 << min(Int(Self.read32(bytes, start + 52)), 15),
            relocations: Int(Self.read32(bytes, start + 56)), relocationCount: Int(Self.read32(bytes, start + 60)),
            flags: Self.read32(bytes, start + 64))
        guard section.size >= 0, section.isEmpty || section.offset + section.size <= bytes.count,
              section.relocations + 8 * section.relocationCount <= bytes.count else { throw damaged }
        return section
    }

    private mutating func readSymbols(at command: Int) throws {
        let start = Int(Self.read32(bytes, command + 8)), count = Int(Self.read32(bytes, command + 12))
        let names = Int(Self.read32(bytes, command + 16)), namesSize = Int(Self.read32(bytes, command + 20))
        guard start + 16 * count <= bytes.count, names + namesSize <= bytes.count else { throw damaged }
        symbols.reserveCapacity(count)
        for index in 0..<count {
            let entry = start + 16 * index, name = Int(Self.read32(bytes, entry))
            guard name < max(namesSize, 1) else { throw damaged }
            symbols.append(Symbol(name: Self.text(bytes, names + name, limit: namesSize - name), type: bytes[entry + 4],
                                  section: Int(bytes[entry + 5]) - 1, description: Self.read16(bytes, entry + 6),
                                  value: Self.read64(bytes, entry + 8)))
        }
    }

    /// Why this cannot run here, if it was written in a language whose compiled form differs between the systems.
    var obstacle: String? {
        for section in sections where section.size > 0 {
            if section.name.hasPrefix("__objc_") { return "it contains Objective-C" }
            if section.name.hasPrefix("__swift5") { return "it contains compiled Swift" }
        }
        return nil
    }

    /// Names, without the leading underscore, that other files can use, and those this one needs from others.
    var definedNames: [String] {
        symbols.filter { $0.type & 0xe0 == 0 && $0.isExternal && !$0.isUndefined }.map { Self.linuxName($0.name) }
    }
    var neededNames: [String] {
        symbols.filter { $0.type & 0xe0 == 0 && $0.isUndefined }.map { Self.linuxName($0.name) }
    }

    /// Apple puts an underscore before every C name, and marks variants of a function after a dollar sign.
    static func linuxName(_ name: String) -> String {
        var name = name.hasPrefix("_") ? String(name.dropFirst()) : name
        for suffix in ["$DARWIN_EXTSN", "$INODE64", "$NOCANCEL", "$UNIX2003", "$1050"] {
            while name.hasSuffix(suffix) { name.removeLast(suffix.count) }
        }
        return name
    }

    // MARK: Conversion

    /// `rename` says what a name that no file of the library defines is called here.
    func elf(rename: (String) -> String, setsItselfUp: Bool = true) throws -> [UInt8] {
        var output = ELFObject()
        var places: [Int?] = []                    // the ELF section of each Mach-O section
        for section in sections {
            if ["__LLVM", "__DWARF", "__LD"].contains(section.segment) || section.size == 0 && section.name != "__text" {
                places.append(nil)
                continue
            }
            var data = section.isEmpty ? [] : Array(bytes[section.offset..<section.offset + section.size])
            if section.type == 0x13 { try describeThreadVariables(section, &data) }
            let writable = section.segment.hasPrefix("__DATA") || section.relocationCount > 0
            let kind: ELFObject.Section
            switch section.type {
            case 0x9: kind = setsItselfUp ? .init(name: ".init_array", type: 14, flags: 3) : .init(name: ".data.rel.setup", type: 1, flags: 3)
            case 0xa: kind = .init(name: ".fini_array", type: 15, flags: 3)
            case _ where section.name == "__eh_frame": kind = .init(name: ".eh_frame", type: 1, flags: 2)
            case _ where section.isCode: kind = .init(name: ".text", type: 1, flags: 6)
            case _ where section.isEmpty: kind = .init(name: ".bss", type: 8, flags: 3)
            case _ where section.name == "__gcc_except_tab": kind = .init(name: ".gcc_except_table", type: 1, flags: 2)
            case _ where writable && section.name.hasSuffix("const"): kind = .init(name: ".data.rel.ro", type: 1, flags: 3)
            case _ where writable: kind = .init(name: ".data", type: 1, flags: 3)
            default: kind = .init(name: ".rodata", type: 1, flags: 2)
            }
            var place = kind
            place.data = data
            place.size = section.size
            place.alignment = section.alignment
            places.append(output.add(place))
        }

        var numbers: [Int] = []
        for symbol in symbols {
            guard symbol.type & 0xe0 == 0 else { numbers.append(0); continue }
            var entry = ELFObject.Symbol(name: Self.linuxName(symbol.name))
            if symbol.isUndefined {
                entry.name = rename(entry.name)
                entry.isWeak = symbol.description & 0x40 != 0
                entry.isGlobal = true
            } else if symbol.isCommon {
                entry.place = .common(alignment: 1 << (Int(symbol.description >> 8) & 0xf), size: Int(symbol.value))
                entry.isGlobal = true
                entry.isHidden = true
            } else if symbol.type & 0xe == 0xe {
                guard sections.indices.contains(symbol.section) else { throw damaged }
                guard let place = places[symbol.section] else { numbers.append(0); continue }
                entry.place = .section(place, offset: Int(bitPattern: UInt(symbol.value &- sections[symbol.section].address)))
                entry.isFunction = sections[symbol.section].isCode
                entry.isGlobal = symbol.isExternal
                entry.isWeak = symbol.isExternal && symbol.description & 0x80 != 0
                entry.isHidden = true
            } else {
                entry.place = .absolute(symbol.value)
                entry.isGlobal = symbol.isExternal
            }
            numbers.append(output.add(entry))
        }

        var covered: Set<Target> = []              // functions that __eh_frame describes
        for (index, section) in sections.enumerated() {
            guard let place = places[index] else { continue }
            var fixed: Set<Int> = []
            try eachRelocation(of: section) { relocation in
                fixed.insert(relocation.offset)
                try convert(relocation, in: index, section, place, places, numbers, &output)
            }
            if section.name == "__eh_frame" { try finishFrames(section, place, fixed, places, &output, &covered) }
        }
        try addFrames(numbers, places, covered, &output)
        return output.write()
    }

    private struct Target: Hashable { var section: Int, offset: Int }

    private struct Relocation {
        var offset: Int, number: Int, type: UInt32, length: Int, isExternal: Bool, isRelative: Bool
        var minus: Int?, minusIsExternal = false
    }

    private func eachRelocation(of section: Section, _ body: (Relocation) throws -> Void) throws {
        var pending: Relocation?
        for index in 0..<section.relocationCount {
            let start = section.relocations + 8 * index
            let offset = Int(Int32(bitPattern: Self.read32(bytes, start))), info = Self.read32(bytes, start + 4)
            var relocation = Relocation(offset: offset, number: Int(info & 0xff_ffff), type: info >> 28, length: 1 << Int(info >> 25 & 3),
                                        isExternal: info >> 27 & 1 == 1, isRelative: info >> 24 & 1 == 1)
            guard offset >= 0, offset + relocation.length <= section.size else { throw damaged }
            if relocation.type == 5 { pending = relocation; continue }
            if let first = pending {
                guard relocation.type == 0, first.offset == offset else { throw damaged }
                (relocation.minus, relocation.minusIsExternal) = (first.number, first.isExternal)
                pending = nil
            }
            try body(relocation)
        }
    }

    /// The section that holds an address of this file, and where in it.
    private func target(_ address: UInt64, near number: Int? = nil) throws -> Target {
        if let number, sections.indices.contains(number) {
            return Target(section: number, offset: Int(truncatingIfNeeded: address &- sections[number].address))
        }
        guard let index = sections.firstIndex(where: { $0.address <= address && address < $0.address + UInt64($0.size) }) else { throw damaged }
        return Target(section: index, offset: Int(address - sections[index].address))
    }

    private func convert(_ relocation: Relocation, in index: Int, _ section: Section, _ place: Int, _ places: [Int?], _ numbers: [Int],
                         _ output: inout ELFObject) throws {
        let start = section.offset + relocation.offset
        let stored: Int
        switch relocation.length {
        case 4: stored = Int(Int32(bitPattern: Self.read32(bytes, start)))
        case 8: stored = Int(bitPattern: UInt(Self.read64(bytes, start)))
        default: throw SimBuildError("\(name) has a relocation of \(relocation.length) bytes")
        }
        // SIGNED_1, _2 and _4: the instruction has that many more bytes after the address.
        let after = [6: 1, 7: 2, 8: 4][relocation.type] ?? 0

        func isSection(_ number: Int, _ isExternal: Bool) throws -> Target? {
            if !isExternal { return nil }
            guard symbols.indices.contains(number) else { throw damaged }
            let symbol = symbols[number]
            guard symbol.type & 0xe == 0xe, sections.indices.contains(symbol.section) else { return nil }
            return try target(symbol.value, near: symbol.section)
        }
        func sectionSymbol(_ section: Int) throws -> Int {
            guard let place = places[section] else { throw SimBuildError("\(name) refers to \(sections[section].name), which was left out") }
            return output.sections[place].symbol
        }

        if let minus = relocation.minus {
            // The distance between two places. ELF can only say how far something is from the place that is being filled in.
            var from: Target
            if relocation.minusIsExternal {
                guard let known = try isSection(minus, true) else { throw SimBuildError("\(name) measures from a name in another file") }
                from = known
            } else { from = Target(section: minus - 1, offset: -Int(bitPattern: UInt(sections[minus - 1].address))) }
            let to: Target?, symbol: Int
            var addend = stored
            if relocation.isExternal {
                to = try isSection(relocation.number, true)
                symbol = numbers[relocation.number]
            } else {
                let number = relocation.number - 1
                guard sections.indices.contains(number) else { throw damaged }
                to = Target(section: number, offset: -Int(bitPattern: UInt(sections[number].address)))
                symbol = try sectionSymbol(number)
                addend += to!.offset
            }
            if let to, to.section == from.section {
                let distance = stored + to.offset - from.offset
                output.put(distance, at: relocation.offset, length: relocation.length, in: place)
                return
            }
            guard from.section == index else { throw SimBuildError("\(name) measures between two other sections") }
            from.offset = relocation.offset - from.offset
            output.relocate(place, relocation.offset, relocation.length == 8 ? 24 : 2, symbol, addend + from.offset)
            return
        }

        var symbol: Int, addend: Int
        if relocation.isExternal {
            guard numbers.indices.contains(relocation.number) else { throw damaged }
            symbol = numbers[relocation.number]
            addend = stored - (relocation.isRelative ? 4 : 0)
        } else {
            let number = relocation.number - 1
            guard sections.indices.contains(number) else { throw damaged }
            let address = relocation.isRelative ? Int(bitPattern: UInt(section.address)) + relocation.offset + 4 + after + stored : stored
            symbol = try sectionSymbol(number)
            addend = address - Int(bitPattern: UInt(sections[number].address)) - (relocation.isRelative ? 4 + after : 0)
        }
        let type: UInt32
        switch (relocation.type, relocation.length, relocation.isRelative) {
        case (0, 8, false): type = 1                         // an address
        case (0, 4, false): type = 10
        case (1, 4, true), (6, 4, true), (7, 4, true), (8, 4, true): type = 2
        case (2, 4, true): type = 4                          // a call
        case (3, 4, true), (4, 4, true), (9, 4, true): type = 9   // through the table of addresses; for 9, of a thread variable's record
        default: throw SimBuildError("\(name) has a relocation of kind \(relocation.type), which is not known")
        }
        output.relocate(place, relocation.offset, type, symbol, addend)
    }

    /// Apple's record of a thread variable is a function, a key and where its first value is. Ours needs its size too, so that goes
    /// where the key would be. The support code gives out the key.
    private func describeThreadVariables(_ section: Section, _ data: inout [UInt8]) throws {
        try eachRelocation(of: section) { relocation in
            guard relocation.offset % 24 == 16 else { return }
            let first: Target
            if relocation.isExternal {
                guard symbols.indices.contains(relocation.number), sections.indices.contains(symbols[relocation.number].section) else { throw damaged }
                first = try target(symbols[relocation.number].value, near: symbols[relocation.number].section)
            } else { first = try target(Self.read64(bytes, section.offset + relocation.offset), near: relocation.number - 1) }
            let home = sections[first.section]
            let next = symbols.filter { $0.type & 0xe0 == 0 && $0.section == first.section && $0.value > home.address + UInt64(first.offset) }
                .map(\.value).min().map { Int($0 - home.address) } ?? home.size
            let info = UInt64(max(next - first.offset, 0)) & 0xffff_ffff | UInt64(home.alignment.trailingZeroBitCount) << 32
            for index in 0..<8 { data[relocation.offset - 8 + index] = UInt8(truncatingIfNeeded: info >> (8 * UInt64(index))) }
        }
    }

    // MARK: Unwinding

    /// In __eh_frame, addresses may be left without a relocation, because Apple's linker works them out from the contents.
    private func finishFrames(_ section: Section, _ place: Int, _ fixed: Set<Int>, _ places: [Int?], _ output: inout ELFObject,
                              _ covered: inout Set<Target>) throws {
        let end = section.offset + section.size
        var entry = section.offset
        var tables: [Int: Bool] = [:]              // for each common entry: do its functions have an exception table
        while entry + 8 <= end {
            let length = Int(Self.read32(bytes, entry))
            guard length != 0, length != 0xffff_ffff, entry + 4 + length <= end else { break }
            let pointer = output.get(at: entry + 4 - section.offset, length: 4, in: place)
            if pointer == 0 {
                tables[entry] = Self.text(bytes, entry + 9, limit: 8).contains("L")
            } else {
                let common = entry + 4 - pointer
                func address(at start: Int) throws {
                    let offset = start - section.offset
                    if !fixed.contains(offset) {
                        let distance = Int(bitPattern: UInt(Self.read64(bytes, start)))
                        let to = try target(section.address &+ UInt64(bitPattern: Int64(offset + distance)))
                        guard let there = places[to.section] else { return }
                        output.relocate(place, offset, 24, output.sections[there].symbol, to.offset)
                    }
                }
                try address(at: entry + 8)
                if let found = functionStart(output, place, entry + 8 - section.offset) { covered.insert(found) }
                if tables[common] == true, bytes[entry + 24] >= 8, Self.read64(bytes, entry + 25) != 0 || fixed.contains(entry + 25 - section.offset) {
                    try address(at: entry + 25)
                }
            }
            entry += 4 + length
        }
    }

    /// Which function a frame entry in the ELF output is about.
    private func functionStart(_ output: ELFObject, _ place: Int, _ offset: Int) -> Target? {
        guard let relocation = output.sections[place].relocations.last(where: { $0.offset == offset }) else { return nil }
        let symbol = output.symbols[relocation.symbol]
        guard case .section(let section, let start) = symbol.place else { return nil }
        return Target(section: section, offset: start + relocation.addend)
    }

    /// Most functions are only described in Apple's short form, a number for each function. This writes the same as DWARF.
    private func addFrames(_ numbers: [Int], _ places: [Int?], _ covered: Set<Target>, _ output: inout ELFObject) throws {
        guard let table = sections.first(where: { $0.name == "__compact_unwind" }) else { return }
        struct Reference { var symbol: Int, addend: Int }
        var references: [Int: Reference] = [:]
        try eachRelocation(of: table) { relocation in
            let stored = Int(bitPattern: UInt(Self.read64(bytes, table.offset + relocation.offset)))
            if relocation.isExternal {
                references[relocation.offset] = Reference(symbol: numbers[relocation.number], addend: stored)
            } else if let place = places[relocation.number - 1] {
                references[relocation.offset] = Reference(symbol: output.sections[place].symbol,
                                                          addend: stored - Int(bitPattern: UInt(sections[relocation.number - 1].address)))
            }
        }
        var frames = FrameWriter()
        for entry in stride(from: 0, to: table.size - 31, by: 32) {
            let start = table.offset + entry
            guard let function = references[entry] else { continue }
            let length = Self.read32(bytes, start + 8), encoding = Self.read32(bytes, start + 12)
            guard case .section(let section, let symbolStart) = output.symbols[function.symbol].place else { continue }
            let place = Target(section: section, offset: symbolStart + function.addend)
            guard !covered.contains(place) else { continue }
            let rules: [UInt8]?
            switch encoding >> 24 & 0xf {
            case 1: rules = FrameWriter.framePointer(encoding)
            case 2: rules = FrameWriter.stack(encoding, size: Int(encoding >> 16 & 0xff) * 8)
            case 3:
                // The size is in the instruction that makes room on the stack.
                let instruction = place.offset + Int(encoding >> 16 & 0xff)
                guard instruction + 4 <= output.sections[section].data.count else { throw damaged }
                rules = FrameWriter.stack(encoding, size: output.get(at: instruction, length: 4, in: section) + Int(encoding >> 13 & 7) * 8)
            default: rules = nil
            }
            guard let rules else { continue }
            let personality = references[entry + 16], exceptions = references[entry + 24]
            frames.add(function: (output.sections[section].symbol, place.offset), length: length, rules: rules,
                       personality: personality?.symbol, exceptions: exceptions.map { ($0.symbol, $0.addend) })
        }
        guard !frames.data.isEmpty else { return }
        var section = ELFObject.Section(name: ".eh_frame", type: 1, flags: 2)
        (section.data, section.size, section.alignment, section.relocations) = (frames.data, frames.data.count, 8, frames.relocations)
        _ = output.add(section)
    }

    // MARK: Bytes

    static func read16(_ bytes: [UInt8], _ start: Int) -> UInt16 { UInt16(bytes[start]) | UInt16(bytes[start + 1]) << 8 }
    static func read32(_ bytes: [UInt8], _ start: Int) -> UInt32 {
        UInt32(read16(bytes, start)) | UInt32(read16(bytes, start + 2)) << 16
    }
    static func read64(_ bytes: [UInt8], _ start: Int) -> UInt64 {
        UInt64(read32(bytes, start)) | UInt64(read32(bytes, start + 4)) << 32
    }
    static func text(_ bytes: [UInt8], _ start: Int, limit: Int) -> String {
        String(decoding: bytes[start..<min(start + max(limit, 0), bytes.count)].prefix { $0 != 0 }, as: UTF8.self)
    }
}

/// DWARF call frame information.
struct FrameWriter {
    private(set) var data: [UInt8] = []
    private(set) var relocations: [ELFObject.Relocation] = []
    private var commons: [Int: Int] = [:]

    /// DWARF's numbers for the registers that Apple numbers from one: rbx, r12, r13, r14, r15, rbp.
    private static let registers: [UInt8] = [0, 3, 12, 13, 14, 15, 6]

    private static func saved(_ register: UInt8, below: Int) -> [UInt8] { [0x80 | register] + unsigned(below / 8) }

    /// The function keeps rbp, and up to five other registers below it.
    static func framePointer(_ encoding: UInt32) -> [UInt8] {
        let offset = Int(encoding >> 16 & 0xff)
        var rules: [UInt8] = [0x0c, 6, 16] + saved(6, below: 16)
        for index in 0..<5 {
            let register = Int(encoding >> UInt32(3 * index) & 7)
            if (1...5).contains(register) { rules += saved(registers[register], below: 16 + 8 * offset - 8 * index) }
        }
        return rules
    }

    /// The function only moves the stack pointer. Which registers it saved is a number that counts their orders.
    static func stack(_ encoding: UInt32, size: Int) -> [UInt8]? {
        let count = Int(encoding >> 10 & 7)
        var rest = Int(encoding & 0x3ff)
        guard size >= 8, count <= 6 else { return nil }
        let steps: [[Int]] = [[], [1], [5, 1], [20, 4, 1], [60, 12, 3, 1], [120, 24, 6, 2, 1], [120, 24, 6, 2, 1]]
        var picks = steps[count].map { step in defer { rest %= step }; return rest / step }
        if count == 6 { picks.append(0) }
        var left = Array(1...6)
        var rules: [UInt8] = [0x0c, 7] + unsigned(size)
        for (index, pick) in picks.enumerated() {
            guard left.indices.contains(pick) else { return nil }
            rules += saved(registers[left.remove(at: pick)], below: 8 + 8 * count - 8 * index)
        }
        return rules
    }

    mutating func add(function: (symbol: Int, offset: Int), length: UInt32, rules: [UInt8], personality: Int?, exceptions: (Int, Int)?) {
        let common = commons[personality ?? -1] ?? addCommon(personality)
        commons[personality ?? -1] = common
        let start = begin()
        data += Self.four(UInt32(start + 4 - common))
        relocations.append(.init(offset: data.count, type: 2, symbol: function.symbol, addend: function.offset))
        data += Self.four(0) + Self.four(length)
        if personality != nil {
            data.append(4)
            if let exceptions { relocations.append(.init(offset: data.count, type: 2, symbol: exceptions.0, addend: exceptions.1)) }
            data += Self.four(0)
        } else { data.append(0) }
        data += rules
        end(start)
    }

    private mutating func addCommon(_ personality: Int?) -> Int {
        let start = begin()
        data += Self.four(0) + [1] + Array((personality == nil ? "zR" : "zPLR").utf8) + [0, 1, 0x78, 16]
        if let personality {
            // Relative addresses of four bytes; that of the handler goes through the table of addresses.
            data += [7, 0x9b]
            relocations.append(.init(offset: data.count, type: 9, symbol: personality, addend: 0))
            data += Self.four(0) + [0x1b, 0x1b]
        } else { data += [1, 0x1b] }
        data += [0x0c, 7, 8, 0x80 | 16, 1]
        end(start)
        return start
    }

    private mutating func begin() -> Int {
        defer { data += Self.four(0) }
        return data.count
    }
    private mutating func end(_ start: Int) {
        while data.count % 8 != 0 { data.append(0) }
        data.replaceSubrange(start..<start + 4, with: Self.four(UInt32(data.count - start - 4)))
    }

    private static func four(_ value: UInt32) -> [UInt8] { (0..<4).map { UInt8(truncatingIfNeeded: value >> (8 * UInt32($0))) } }
    private static func unsigned(_ value: Int) -> [UInt8] {
        var value = value, result: [UInt8] = []
        repeat {
            result.append(UInt8(value & 0x7f) | (value > 0x7f ? 0x80 : 0))
            value >>= 7
        } while value != 0
        return result
    }
}

/// A 64-bit ELF object file for Intel processors.
struct ELFObject {
    struct Relocation { var offset: Int, type: UInt32, symbol: Int, addend: Int }
    struct Section {
        var name: String, type: UInt32, flags: UInt64
        var data: [UInt8] = [], size = 0, alignment = 1, relocations: [Relocation] = [], symbol = 0
        init(name: String, type: UInt32, flags: UInt64) { (self.name, self.type, self.flags) = (name, type, flags) }
    }
    enum Place { case undefined, absolute(UInt64), common(alignment: Int, size: Int), section(Int, offset: Int) }
    struct Symbol {
        var name: String
        var place = Place.undefined
        var isGlobal = false, isWeak = false, isHidden = false, isFunction = false, isSection = false
        init(name: String) { self.name = name }
    }

    private(set) var sections: [Section] = []
    private(set) var symbols = [Symbol(name: "")]

    mutating func add(_ section: Section) -> Int {
        var section = section, symbol = Symbol(name: "")
        symbol.place = .section(sections.count, offset: 0)
        symbol.isSection = true
        section.symbol = add(symbol)
        sections.append(section)
        return sections.count - 1
    }
    mutating func add(_ symbol: Symbol) -> Int {
        symbols.append(symbol)
        return symbols.count - 1
    }
    mutating func relocate(_ section: Int, _ offset: Int, _ type: UInt32, _ symbol: Int, _ addend: Int) {
        sections[section].relocations.append(Relocation(offset: offset, type: type, symbol: symbol, addend: addend))
    }
    mutating func put(_ value: Int, at offset: Int, length: Int, in section: Int) {
        for index in 0..<length { sections[section].data[offset + index] = UInt8(truncatingIfNeeded: value >> (8 * index)) }
    }
    func get(at offset: Int, length: Int, in section: Int) -> Int {
        (0..<length).reduce(0) { $0 | Int(sections[section].data[offset + $1]) << (8 * $1) }
    }

    func write() -> [UInt8] {
        // Local names have to come before the others.
        let order = symbols.indices.filter { !symbols[$0].isGlobal } + symbols.indices.filter { symbols[$0].isGlobal }
        var numbers = [Int](repeating: 0, count: symbols.count)
        for (number, index) in order.enumerated() { numbers[index] = number }

        var file = [UInt8](repeating: 0, count: 64)
        func append(_ value: UInt64, _ length: Int) { for index in 0..<length { file.append(UInt8(truncatingIfNeeded: value >> (8 * UInt64(index)))) } }
        var names: [UInt8] = [0], headers: [[(UInt64, Int)]] = [[(0, 64)]]
        func header(_ name: String, type: UInt32, flags: UInt64 = 0, start: Int, size: Int, link: Int = 0, info: Int = 0, alignment: Int = 1, entry: Int = 0) {
            headers.append([(UInt64(names.count), 4), (UInt64(type), 4), (flags, 8), (0, 8), (UInt64(start), 8), (UInt64(size), 8),
                            (UInt64(link), 4), (UInt64(info), 4), (UInt64(alignment), 8), (UInt64(entry), 8)])
            names += Array(name.utf8) + [0]
        }
        func align(_ alignment: Int) { while file.count % alignment != 0 { file.append(0) } }

        let relocated = sections.indices.filter { !sections[$0].relocations.isEmpty }
        let symbolTable = 1 + sections.count + relocated.count
        for section in sections {
            align(section.alignment)
            header(section.name, type: section.type, flags: section.flags, start: file.count, size: section.size, alignment: section.alignment)
            if section.type != 8 { file += section.data }
        }
        for index in relocated {
            align(8)
            let start = file.count
            for relocation in sections[index].relocations {
                append(UInt64(relocation.offset), 8)
                append(UInt64(numbers[relocation.symbol]) << 32 | UInt64(relocation.type), 8)
                append(UInt64(bitPattern: Int64(relocation.addend)), 8)
            }
            header(".rela" + sections[index].name, type: 4, flags: 0x40, start: start, size: file.count - start, link: symbolTable,
                   info: index + 1, alignment: 8, entry: 24)
        }
        var strings: [UInt8] = [0]
        align(8)
        let start = file.count
        for index in order {
            let symbol = symbols[index]
            append(symbol.name.isEmpty ? 0 : UInt64(strings.count), 4)
            if !symbol.name.isEmpty { strings += Array(symbol.name.utf8) + [0] }
            let kind = symbol.isSection ? 3 : symbol.isFunction ? 2 : 0
            append(UInt64((symbol.isGlobal ? symbol.isWeak ? 2 : 1 : 0) << 4 | kind), 1)
            append(symbol.isHidden && symbol.isGlobal ? 2 : 0, 1)
            switch symbol.place {
            case .undefined: append(0, 18)
            case .absolute(let value): append(0xfff1, 2); append(value, 8); append(0, 8)
            case .common(let alignment, let size): append(0xfff2, 2); append(UInt64(alignment), 8); append(UInt64(size), 8)
            case .section(let section, let offset): append(UInt64(section + 1), 2); append(UInt64(bitPattern: Int64(offset)), 8); append(0, 8)
            }
        }
        header(".symtab", type: 2, start: start, size: file.count - start, link: symbolTable + 1,
               info: order.firstIndex { symbols[$0].isGlobal } ?? order.count, alignment: 8, entry: 24)
        header(".strtab", type: 3, start: file.count, size: strings.count)
        file += strings
        header(".note.GNU-stack", type: 1, start: file.count, size: 0)
        header(".shstrtab", type: 3, start: file.count, size: names.count + 10)
        file += names
        align(8)
        let table = file.count
        for fields in headers { for (value, length) in fields { append(value, length) } }
        var head: [UInt8] = [0x7f, 0x45, 0x4c, 0x46, 2, 1, 1] + [UInt8](repeating: 0, count: 9)
        func field(_ value: Int, _ length: Int) { for index in 0..<length { head.append(UInt8(truncatingIfNeeded: value >> (8 * index))) } }
        field(1, 2); field(62, 2); field(1, 4); field(0, 8); field(0, 8); field(table, 8); field(0, 4)
        field(64, 2); field(0, 2); field(0, 2); field(64, 2); field(headers.count, 2); field(headers.count - 1, 2)
        file.replaceSubrange(0..<64, with: head)
        return file
    }
}
