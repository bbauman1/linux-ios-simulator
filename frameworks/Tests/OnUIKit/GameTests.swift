import Foundation
import GameplayKit
import simd

final class Player: NSObject, GKGameModelPlayer {
    let playerId: Int
    init(_ id: Int) { playerId = id }
    nonisolated(unsafe) static let all = [Player(1), Player(2)]
}
final class Move: NSObject, GKGameModelUpdate {
    var value = 0, cell: Int
    init(_ cell: Int) { self.cell = cell }
}
/// Tic-tac-toe.
final class Board: NSObject, GKGameModel {
    var cells = [Int](repeating: 0, count: 9), turn = 1
    init(_ text: String = "", turn: Int = 1) {
        super.init()
        for (i, c) in text.enumerated() { cells[i] = c == "x" ? 1 : c == "o" ? 2 : 0 }
        self.turn = turn
    }
    var players: [GKGameModelPlayer]? { Player.all }
    var activePlayer: GKGameModelPlayer? { Player.all[turn - 1] }
    func copy(with zone: NSZone? = nil) -> Any { let board = Board(); board.setGameModel(self); return board }
    func setGameModel(_ gameModel: GKGameModel) { let other = gameModel as! Board; cells = other.cells; turn = other.turn }
    func winner() -> Int? {
        [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]
            .first { cells[$0[0]] != 0 && cells[$0[0]] == cells[$0[1]] && cells[$0[1]] == cells[$0[2]] }.map { cells[$0[0]] }
    }
    func gameModelUpdates(for player: GKGameModelPlayer) -> [GKGameModelUpdate]? { winner() != nil ? nil : cells.indices.filter { cells[$0] == 0 }.map { Move($0) } }
    func apply(_ update: GKGameModelUpdate) { cells[(update as! Move).cell] = turn; turn = 3 - turn }
    func isWin(for player: GKGameModelPlayer) -> Bool { winner() == player.playerId }
    func isLoss(for player: GKGameModelPlayer) -> Bool { winner() == 3 - player.playerId }
}
final class Health: GKComponent {
    var log: [String] = []
    override func didAddToEntity() { log.append("added") }
    override func willRemoveFromEntity() { log.append("removed") }
    override func update(deltaTime seconds: TimeInterval) { log.append("\(seconds)") }
}

@main struct Tests {
    static func main() {
        let mind = GKMinmaxStrategist()
        func best(_ board: Board, _ depth: Int) -> Int? { mind.gameModel = board; mind.maxLookAheadDepth = depth; return (mind.bestMoveForActivePlayer() as? Move)?.cell }
        same(best(Board("xx oo    "), 5), 2, "wins at once")
        same(best(Board("xx o     ", turn: 2), 3), 2, "blocks")
        same(best(Board("oo xx    "), 5), 5, "wins rather than blocks")
        check(best(Board("xxxoo    ", turn: 2), 3) == nil, "no move after the end")
        check(best(Board(), 0) == nil, "no depth, no move")

        // It never loses against every possible opponent.
        mind.randomSource = GKMersenneTwisterRandomSource(seed: 3)
        var lost = 0, won = 0, games = 0
        func play(_ board: Board) {
            if let winner = board.winner() { games += 1; if winner == 2 { won += 1 } else { lost += 1 }; return }
            guard board.cells.contains(0) else { games += 1; return }
            if board.turn == 2 { let next = board.copy() as! Board; next.apply(Move(best(board, 9)!)); play(next); return }
            for move in board.gameModelUpdates(for: Player.all[0])! { let next = board.copy() as! Board; next.apply(move); play(next) }
        }
        play(Board("x        ", turn: 2)); play(Board("    x    ", turn: 2)); play(Board(" x       ", turn: 2))
        same(lost, 0, "games lost"); check(won > 0 && games > 20, "won \(won) of \(games)")

        mind.gameModel = Board("xx oo    "); mind.maxLookAheadDepth = 5
        let some = Set((0..<40).compactMap { _ in (mind.randomMove(for: Player.all[0], fromNumberOfBestMoves: 2) as? Move)?.cell })
        check(some.count == 2 && some.contains(2), "one of the two best moves: \(some)")
        check(mind.randomMove(for: Player.all[0], fromNumberOfBestMoves: 0) == nil, "none of zero")

        let dice = GKMonteCarloStrategist(); dice.randomSource = GKMersenneTwisterRandomSource(seed: 5); dice.budget = 600; dice.explorationParameter = 1
        dice.gameModel = Board("xx oo    "); same((dice.bestMoveForActivePlayer() as? Move)?.cell, 2, "Monte Carlo wins")
        dice.gameModel = Board("xx o     ", turn: 2); same((dice.bestMoveForActivePlayer() as? Move)?.cell, 2, "Monte Carlo blocks")

        let hero = GKEntity(), health = Health(), again = Health()
        hero.addComponent(health); hero.update(deltaTime: 0.5)
        check(hero.component(ofType: Health.self) === health && health.entity === hero, "component")
        hero.addComponent(again); same(health.log, ["added", "0.5", "removed"], "replaced by one of its class")
        let system = GKComponentSystem(componentClass: Health.self); system.addComponent(foundIn: hero); system.update(deltaTime: 2)
        same(again.log, ["added", "2.0"], "component system")
        hero.removeComponent(ofType: Health.self); check(again.entity == nil && hero.components.isEmpty, "component removed")

        let grid = GKGridGraph(fromGridStartingAt: vector_int2(0, 0), width: 5, height: 5, diagonalsAllowed: false)
        same(grid.nodes?.count, 25, "grid nodes")
        let from = grid.node(atGridPosition: vector_int2(0, 0))!, to = grid.node(atGridPosition: vector_int2(4, 0))!
        same(grid.findPath(from: from, to: to).count, 5, "straight path")
        let wall = (0..<4).map { grid.node(atGridPosition: vector_int2(2, $0))! }
        grid.remove(wall); same(grid.findPath(from: from, to: to).count, 13, "around the wall")
        grid.remove([grid.node(atGridPosition: vector_int2(2, 4))!]); same(grid.findPath(from: from, to: to).count, 0, "no way")
        let bridge = GKGridGraphNode(gridPosition: vector_int2(2, 0)); grid.add([bridge]); grid.connectToAdjacentNodes(node: bridge)
        same(grid.findPath(from: from, to: to).count, 5, "over the bridge")
        let slanted = GKGridGraph(fromGridStartingAt: vector_int2(1, 1), width: 4, height: 4, diagonalsAllowed: true)
        same(slanted.node(atGridPosition: vector_int2(1, 1))!.findPath(to: slanted.node(atGridPosition: vector_int2(4, 4))!).count, 4, "diagonal")
        let a = GKGraphNode2D(point: vector_float2(0, 0)), b = GKGraphNode2D(point: vector_float2(0, 9)), c = GKGraphNode2D(point: vector_float2(3, 0)), d = GKGraphNode2D(point: vector_float2(4, 0))
        a.addConnections(to: [b, c], bidirectional: true); d.addConnections(to: [b, c], bidirectional: true)
        check(a.findPath(to: d) == [a, c, d], "shorter of two ways")

        // The first numbers of the reference implementation for the seed 5489, seen through nextInt(upperBound:) with a power of two.
        let twister = GKMersenneTwisterRandomSource(seed: 5489)
        same(twister.nextInt(upperBound: 1 << 32), Int(14_514_284_786_278_117_030 % (1 << 32) as UInt64), "MT19937-64")
        same(twister.nextInt(upperBound: 1 << 32), Int(4_620_546_740_167_642_908 % (1 << 32) as UInt64), "MT19937-64, second")
        let shuffled = GKMersenneTwisterRandomSource(seed: 7).arrayByShufflingObjects(in: Array(0..<50)) as? [Int]
        same(shuffled, GKMersenneTwisterRandomSource(seed: 7).arrayByShufflingObjects(in: Array(0..<50)) as? [Int], "same seed, same order")
        same(shuffled?.sorted(), Array(0..<50), "nothing lost")
        let bag = GKShuffledDistribution(lowestValue: 1, highestValue: 6)
        same((0..<6).map { _ in bag.nextInt() }.sorted(), [1, 2, 3, 4, 5, 6], "shuffled distribution")
        same((0..<500).allSatisfy { _ in (1...20).contains(GKRandomDistribution.d20().nextInt()) }, true, "d20")
        final class Idle: GKState { override func isValidNextState(_ s: AnyClass) -> Bool { s == Run.self } }
        final class Run: GKState { var from: GKState?; override func didEnter(from p: GKState?) { from = p } }
        let machine = GKStateMachine(states: [Idle(), Run()])
        same([machine.enter(Idle.self), machine.enter(Idle.self), machine.enter(Run.self)], [true, false, true], "states")
        same(machine.state(forClass: Run.self)?.from is Idle, true, "previous state")
        finish("Games")
    }
}
