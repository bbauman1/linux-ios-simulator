import Foundation

/// Facts count as the same when they are equal.
private func same(_ a: Any, _ b: Any) -> Bool { if let a = a as? NSObject, let b = b as? NSObject { return a.isEqual(b) }; if let a = a as? AnyHashable, let b = b as? AnyHashable { return a == b }; return (a as AnyObject) === (b as AnyObject) }

open class GKRuleSystem: NSObject {
    open private(set) var state = NSMutableDictionary()
    open private(set) var rules: [GKRule] = [], agenda: [GKRule] = [], executed: [GKRule] = []
    private var known: [(fact: Any, grade: Float)] = [], changed = false
    public override init() { super.init() }

    open func add(_ rule: GKRule) { add([rule]) }
    open func add(_ rules: [GKRule]) { self.rules += rules; agenda += rules; sort() }
    open func removeAllRules() { rules = []; agenda = []; executed = [] }
    private func sort() { agenda = agenda.enumerated().sorted { ($1.element.salience, $0.offset) < ($0.element.salience, $1.offset) }.map(\.element) }

    /// Every rule acts once at most, until `reset()`. After facts change, those that didn't act get another chance.
    open func evaluate() {
        sort()
        var i = 0
        while i < agenda.count {
            let rule = agenda[i]
            guard rule.evaluatePredicate(in: self) else { i += 1; continue }
            agenda.remove(at: i); executed.append(rule); changed = false
            rule.performAction(in: self)
            if changed { i = 0 }
        }
    }
    open func reset() { agenda = rules; executed = []; known = []; sort() }

    open var facts: [Any] { known.map(\.fact) }
    open func assertFact(_ fact: any NSObjectProtocol) { change(fact, by: 1) }
    open func assertFact(_ fact: any NSObjectProtocol, grade: Float) { change(fact, by: grade) }
    open func retractFact(_ fact: any NSObjectProtocol) { change(fact, by: -1) }
    open func retractFact(_ fact: any NSObjectProtocol, grade: Float) { change(fact, by: -grade) }
    open func grade(forFact fact: any NSObjectProtocol) -> Float { grade(fact) }
    open func minimumGrade(forFacts facts: [Any]) -> Float { facts.map(grade).min() ?? 0 }
    open func maximumGrade(forFacts facts: [Any]) -> Float { facts.map(grade).max() ?? 0 }

    // Swift's own values, which turn into objects by themselves on iOS
    @_disfavoredOverload /*@nonobjc*/ public func assertFact(_ fact: AnyHashable, grade: Float = 1) { change(fact.base, by: grade) }
    @_disfavoredOverload /*@nonobjc*/ public func retractFact(_ fact: AnyHashable, grade: Float = 1) { change(fact.base, by: -grade) }
    @_disfavoredOverload public func grade(forFact fact: AnyHashable) -> Float { grade(fact.base) }

    private func grade(_ fact: Any) -> Float { known.first { same($0.fact, fact) }?.grade ?? 0 }
    func change(_ fact: Any, by grade: Float) {
        let i = known.firstIndex { same($0.fact, fact) }, old = i.map { known[$0].grade } ?? 0, new = min(max(old + grade, 0), 1)
        if grade < 0 { guard let i else { return }; if new == 0 { known.remove(at: i) } else { known[i].grade = new } } else if let i { known[i].grade = new } else { known.append((fact, new)) }
        if new != old || i == nil { changed = true }
    }
}

open class GKRule: NSObject {
    open var salience = 0
    private let test: ((GKRuleSystem) -> Bool)?, act: ((GKRuleSystem) -> Void)?
    public override init() { test = nil; act = nil; super.init() }
    public init(blockPredicate predicate: @escaping (GKRuleSystem) -> Bool, action: @escaping (GKRuleSystem) -> Void) { test = predicate; act = action; super.init() }
    public convenience init(predicate: NSPredicate, assertingFact fact: any NSObjectProtocol, grade: Float) { self.init(blockPredicate: { holds(predicate, $0) }) { $0.change(fact, by: grade) } }
    public convenience init(predicate: NSPredicate, retractingFact fact: any NSObjectProtocol, grade: Float) { self.init(blockPredicate: { holds(predicate, $0) }) { $0.change(fact, by: -grade) } }
    @_disfavoredOverload public convenience init(predicate: NSPredicate, assertingFact fact: AnyHashable, grade: Float) { self.init(blockPredicate: { holds(predicate, $0) }) { $0.change(fact.base, by: grade) } }
    @_disfavoredOverload public convenience init(predicate: NSPredicate, retractingFact fact: AnyHashable, grade: Float) { self.init(blockPredicate: { holds(predicate, $0) }) { $0.change(fact.base, by: -grade) } }
    open func evaluatePredicate(in system: GKRuleSystem) -> Bool { test?(system) ?? false }
    open func performAction(in system: GKRuleSystem) { act?(system) }
}
/// A predicate looks at the system, and finds the state's values as its variables.
private func holds(_ predicate: NSPredicate, _ system: GKRuleSystem) -> Bool {
    var variables: [String: Any] = [:]; for (key, value) in system.state { if let key = key as? String { variables[key] = value } }
    return predicate.evaluate(with: system, substitutionVariables: variables)
}
open class GKNSPredicateRule: GKRule {
    public let predicate: NSPredicate
    public init(predicate: NSPredicate) { self.predicate = predicate; super.init() }
    open override func evaluatePredicate(in system: GKRuleSystem) -> Bool { holds(predicate, system) }
}

open class GKDecisionNode: NSObject {
    enum Way { case value(NSNumber), test(NSPredicate), weight(Int) }
    fileprivate(set) var attribute: Any, branches: [(way: Way, node: GKDecisionNode)] = []
    public required init(_ attribute: Any) { self.attribute = attribute; super.init() }
    private func branch(_ way: Way, _ attribute: Any) -> Self { let node = Self(attribute); branches.append((way, node)); return node }
    @discardableResult open func createBranch(value: NSNumber, attribute: any NSObjectProtocol) -> Self { branch(.value(value), attribute) }
    @discardableResult open func createBranch(predicate: NSPredicate, attribute: any NSObjectProtocol) -> Self { branch(.test(predicate), attribute) }
    @discardableResult open func createBranch(weight: Int, attribute: any NSObjectProtocol) -> Self { branch(.weight(weight), attribute) }
    @_disfavoredOverload @discardableResult public func createBranch(value: NSNumber, attribute: AnyHashable) -> Self { branch(.value(value), object(attribute)) }
    @_disfavoredOverload @discardableResult public func createBranch(predicate: NSPredicate, attribute: AnyHashable) -> Self { branch(.test(predicate), object(attribute)) }
    @_disfavoredOverload @discardableResult public func createBranch(weight: Int, attribute: AnyHashable) -> Self { branch(.weight(weight), object(attribute)) }
}
private func object(_ value: AnyHashable) -> Any { (value.base as? String).map { $0 as NSString } ?? (value.base as? Int).map { $0 as NSNumber } ?? (value.base as? Double).map { $0 as NSNumber } ?? value.base }

/// Questions whose answers lead to an action. Leaves hold the actions.
open class GKDecisionTree: NSObject {
    open private(set) var rootNode: GKDecisionNode?
    open var randomSource: GKRandomSource = GKARC4RandomSource()
    public init(attribute: any NSObjectProtocol) { rootNode = GKDecisionNode(attribute); super.init() }
    @_disfavoredOverload public init(attribute: AnyHashable) { rootNode = GKDecisionNode(object(attribute)); super.init() }

    /// Learns from examples: at every step it asks what tells most about the action (ID3).
    public init(examples: [[any NSObjectProtocol]], actions: [any NSObjectProtocol], attributes: [any NSObjectProtocol]) {
        func surprise(_ rows: [Int]) -> Double {
            groups(rows, actions).reduce(0) { let share = Double($1.rows.count) / Double(rows.count); return $0 - share * log2(share) }
        }
        func groups(_ rows: [Int], _ by: [any NSObjectProtocol]) -> [(key: any NSObjectProtocol, rows: [Int])] {
            var out: [(key: any NSObjectProtocol, rows: [Int])] = []
            for row in rows where row < by.count { if let i = out.firstIndex(where: { same($0.key, by[row]) }) { out[i].rows.append(row) } else { out.append((by[row], [row])) } }
            return out
        }
        func node(_ rows: [Int], _ left: [Int]) -> GKDecisionNode? {
            let found = groups(rows, actions); guard let common = found.max(by: { $0.rows.count < $1.rows.count }) else { return nil }
            if found.count == 1 || left.isEmpty { return GKDecisionNode(common.key) }
            func split(_ a: Int) -> [(key: any NSObjectProtocol, rows: [Int])] { groups(rows, examples.map { a < $0.count ? $0[a] : NSNull() }) }
            let best = left.min { a, b in func cost(_ i: Int) -> Double { split(i).reduce(0) { $0 + Double($1.rows.count) / Double(rows.count) * surprise($1.rows) } }; return cost(a) < cost(b) }!
            let out = GKDecisionNode(attributes[best])
            for (key, part) in split(best) {
                guard let next = node(part, left.filter { $0 != best }) else { continue }
                if let number = key as? NSNumber { out.branches.append((.value(number), next)) } else { nonisolated(unsafe) let key = key; out.branches.append((.test(NSPredicate { value, _ in value.map { same($0, key) } ?? false }), next)) }
            }
            return out
        }
        rootNode = node(Array(0..<min(examples.count, actions.count)), Array(attributes.indices)); super.init()
    }

    open func findAction(forAnswers answers: [AnyHashable: any NSObjectProtocol]) -> (any NSObjectProtocol)? {
        guard var node = rootNode else { return nil }
        while !node.branches.isEmpty {
            let answer: Any? = answers.first { same(object($0.key), node.attribute) || same($0.key.base, node.attribute) }?.value
            var next = node.branches.first { switch $0.way { case .value(let v): answer.map { same($0, v) } ?? false; case .test(let p): p.evaluate(with: answer); case .weight: false } }?.node
            if next == nil {
                let weighted = node.branches.compactMap { branch -> (Int, GKDecisionNode)? in if case .weight(let w) = branch.way { (max(w, 0), branch.node) } else { nil } }, sum = weighted.reduce(0) { $0 + $1.0 }
                if sum > 0 { var at = randomSource.nextInt(upperBound: sum); next = weighted.first { at -= $0.0; return at < 0 }?.1 }
            }
            guard let next else { return nil }; node = next
        }
        return node.attribute as? any NSObjectProtocol
    }

    // Trees of texts, numbers, values and weights can be saved. Predicates can't be written down here.
    public convenience init(url: URL, error: NSError?) { self.init(file: url) }
    private init(file: URL) {
        func node(_ from: Any?) -> GKDecisionNode? {
            guard let from = from as? [String: Any], let attribute = from["attribute"] else { return nil }
            let out = GKDecisionNode((attribute as? String).map { $0 as NSString } ?? attribute)
            for one in from["branches"] as? [[String: Any]] ?? [] { if let next = node(one["node"]) { if let w = one["weight"] as? Int { out.branches.append((.weight(w), next)) } else if let v = one["value"] as? NSNumber ?? (one["value"] as? Double).map({ NSNumber(value: $0) }) { out.branches.append((.value(v), next)) } } }
            return out
        }
        rootNode = (try? Data(contentsOf: file)).flatMap { node(try? JSONSerialization.jsonObject(with: $0)) }; super.init()
    }
    @discardableResult open func export(to url: URL, error: NSError?) -> Bool {
        func write(_ node: GKDecisionNode) -> [String: Any]? {
            guard let attribute: Any = (node.attribute as? NSString).map({ $0 as String }) ?? node.attribute as? NSNumber else { return nil }
            var all: [[String: Any]] = []
            for (way, next) in node.branches { guard let next = write(next) else { return nil }; switch way { case .value(let v): all.append(["value": v, "node": next]); case .weight(let w): all.append(["weight": w, "node": next]); case .test: return nil } }
            return ["attribute": attribute, "branches": all]
        }
        guard let root = rootNode.flatMap(write), let data = try? JSONSerialization.data(withJSONObject: root) else { return false }
        return (try? data.write(to: url)) != nil
    }
}
