import Foundation

public let GKGameModelMaxScore = 1 << 24
public let GKGameModelMinScore = -(1 << 24)

public protocol GKGameModelUpdate: NSObjectProtocol {
    var value: Int { get set }
}
public protocol GKGameModelPlayer: NSObjectProtocol {
    var playerId: Int { get }
}
public protocol GKGameModel: NSObjectProtocol, NSCopying {
    var players: [GKGameModelPlayer]? { get }
    var activePlayer: GKGameModelPlayer? { get }
    func setGameModel(_ gameModel: GKGameModel)
    func gameModelUpdates(for player: GKGameModelPlayer) -> [GKGameModelUpdate]?
    func apply(_ gameModelUpdate: GKGameModelUpdate)
    // Optional in Objective-C.
    func score(for player: GKGameModelPlayer) -> Int
    func isWin(for player: GKGameModelPlayer) -> Bool
    func isLoss(for player: GKGameModelPlayer) -> Bool
    func unapplyGameModelUpdate(_ gameModelUpdate: GKGameModelUpdate)
}
extension GKGameModel {
    public func score(for player: GKGameModelPlayer) -> Int { 0 }
    public func isWin(for player: GKGameModelPlayer) -> Bool { false }
    public func isLoss(for player: GKGameModelPlayer) -> Bool { false }
    public func unapplyGameModelUpdate(_ gameModelUpdate: GKGameModelUpdate) {}
}

public protocol GKStrategist: NSObjectProtocol {
    var gameModel: GKGameModel? { get set }
    var randomSource: GKRandom? { get set }
    func bestMoveForActivePlayer() -> GKGameModelUpdate?
}

/// Tries every move up to a depth. The player picks the best one for itself, and the others pick the worst one for it.
open class GKMinmaxStrategist: NSObject, GKStrategist {
    open var gameModel: GKGameModel?
    open var randomSource: GKRandom?
    open var maxLookAheadDepth = 0

    /// A win that comes sooner beats a later one with the same score, and a later loss beats a sooner one.
    private struct Worth: Comparable {
        var score: Int, haste = 0
        static let lowest = Worth(score: .min, haste: .min), highest = Worth(score: .max, haste: .max)
        static func < (a: Worth, b: Worth) -> Bool { (a.score, a.haste) < (b.score, b.haste) }
    }
    /// One model for each depth, used again and again: setGameModel is cheaper than a copy.
    private var spare: [GKGameModel] = []

    private func after(_ move: GKGameModelUpdate, on model: GKGameModel, depth: Int) -> GKGameModel {
        if depth == spare.count { spare.append(model.copy(with: nil) as! GKGameModel) } else { spare[depth].setGameModel(model) }
        spare[depth].apply(move)
        return spare[depth]
    }

    private func worth(_ model: GKGameModel, for player: GKGameModelPlayer, depth: Int, _ low: Worth, _ high: Worth) -> Worth {
        let left = maxLookAheadDepth - depth
        if model.isWin(for: player) { return Worth(score: max(model.score(for: player), GKGameModelMaxScore), haste: left + 1) }
        if model.isLoss(for: player) { return Worth(score: min(model.score(for: player), GKGameModelMinScore), haste: -left - 1) }
        guard left > 0, let active = model.activePlayer, let moves = model.gameModelUpdates(for: active), !moves.isEmpty else {
            return Worth(score: model.score(for: player))
        }
        var low = low, high = high
        let mine = active.playerId == player.playerId
        var best = mine ? Worth.lowest : .highest
        for move in moves {
            let next = worth(after(move, on: model, depth: depth), for: player, depth: depth + 1, low, high)
            if mine { best = max(best, next); low = max(low, best) } else { best = min(best, next); high = min(high, best) }
            if low >= high { break }
        }
        return best
    }

    /// The moves with their worth. `exact` is off when only the best one matters, and worse ones can be given up early.
    private func ranked(for player: GKGameModelPlayer, exact: Bool) -> [(move: GKGameModelUpdate, worth: Worth)] {
        guard let gameModel, maxLookAheadDepth > 0, let moves = gameModel.gameModelUpdates(for: player) else { return [] }
        spare = []; defer { spare = [] }
        var best = Worth.lowest
        return moves.map { move in
            // Equal moves have to stay equal, so the bound is just below the best one so far.
            let bound = exact || best == .lowest ? .lowest : Worth(score: best.score, haste: best.haste - 1)
            let worth = worth(after(move, on: gameModel, depth: 0), for: player, depth: 1, bound, .highest)
            best = max(best, worth)
            move.value = worth.score
            return (move, worth)
        }
    }

    open func bestMove(for player: GKGameModelPlayer) -> GKGameModelUpdate? {
        let moves = ranked(for: player, exact: false)
        guard let best = moves.map(\.worth).max() else { return nil }
        return pick(moves.filter { $0.worth == best }.map(\.move))
    }
    open func randomMove(for player: GKGameModelPlayer, fromNumberOfBestMoves numMovesToConsider: Int) -> GKGameModelUpdate? {
        guard numMovesToConsider > 0 else { return nil }
        let moves = ranked(for: player, exact: true).enumerated().sorted { ($1.element.worth, $0.offset) < ($0.element.worth, $1.offset) }
        return pick(moves.prefix(numMovesToConsider).map(\.element.move))
    }
    open func bestMoveForActivePlayer() -> GKGameModelUpdate? { gameModel?.activePlayer.flatMap { bestMove(for: $0) } }

    private func pick(_ moves: [GKGameModelUpdate]) -> GKGameModelUpdate? {
        guard let randomSource, moves.count > 1 else { return moves.first }
        return moves[randomSource.nextInt(upperBound: moves.count)]
    }
}

/// Plays random games from each move, more of them from the moves that have done well.
open class GKMonteCarloStrategist: NSObject, GKStrategist {
    open var gameModel: GKGameModel?
    open var randomSource: GKRandom?
    open var budget = 0
    open var explorationParameter = 0

    private final class Node {
        let move: GKGameModelUpdate?, mover: Int?
        weak var parent: Node?
        var children: [Node] = [], untried: [GKGameModelUpdate]?, visits = 0.0, wins = 0.0
        init(_ move: GKGameModelUpdate?, by mover: Int?, parent: Node?) { self.move = move; self.mover = mover; self.parent = parent }
    }
    private func random(_ count: Int) -> Int { randomSource?.nextInt(upperBound: count) ?? Int.random(in: 0..<count) }

    /// The player who won, `.some(nil)` for a draw, or nil while the game goes on.
    private func result(_ model: GKGameModel) -> Int?? {
        let players = model.players ?? []
        if let winner = players.first(where: { model.isWin(for: $0) }) { return .some(winner.playerId) }
        if let loser = players.first(where: { model.isLoss(for: $0) }) { return .some(players.first { $0.playerId != loser.playerId }?.playerId) }
        return nil
    }
    open func bestMoveForActivePlayer() -> GKGameModelUpdate? {
        guard let gameModel, gameModel.activePlayer != nil, budget > 0 else { return nil }
        let root = Node(nil, by: nil, parent: nil), model = gameModel.copy(with: nil) as! GKGameModel
        let exploration = explorationParameter > 0 ? Double(explorationParameter) : 2.0.squareRoot()
        for _ in 0..<budget {
            model.setGameModel(gameModel)
            var node = root, winner = result(model)
            // Down the tree to a move that hasn't been tried.
            while winner == nil, let player = model.activePlayer {
                if node.untried == nil { node.untried = model.gameModelUpdates(for: player) ?? [] }
                if let count = node.untried?.count, count > 0 {
                    let move = node.untried!.remove(at: random(count)), child = Node(move, by: player.playerId, parent: node)
                    node.children.append(child); node = child
                    model.apply(move); winner = result(model)
                    break
                }
                func promise(_ child: Node) -> Double { child.wins / child.visits + exploration * (log(node.visits) / child.visits).squareRoot() }
                guard let child = node.children.max(by: { promise($0) < promise($1) }) else { break }
                node = child; model.apply(child.move!); winner = result(model)
            }
            // A random game to its end. The limit is for games that can go on forever.
            for _ in 0..<1000 where winner == nil {
                guard let player = model.activePlayer, let moves = model.gameModelUpdates(for: player), !moves.isEmpty else { break }
                model.apply(moves[random(moves.count)]); winner = result(model)
            }
            var step: Node? = node
            while let current = step {
                current.visits += 1
                if let winner = winner ?? nil { if winner == current.mover { current.wins += 1 } } else { current.wins += 0.5 }
                step = current.parent
            }
        }
        for child in root.children { child.move!.value = Int(child.visits) }
        return root.children.max { $0.visits < $1.visits }?.move
    }
}
