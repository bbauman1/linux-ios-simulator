import simd

/// One rounded rectangle. The shader file has the same layout.
struct Shape {
    var center: SIMD2<Float>
    var half: SIMD2<Float>
    var color: SIMD4<Float>
    var radius: Float
    var glow: Float
    var unused = SIMD2<Float>()
}

/// Bricks, a ball and a paddle on a field of 390 x 600. Every step is as long as the last one, so a time always gives the same picture.
struct Game {
    static let size = SIMD2<Float>(390, 600)
    static let step: Float = 1 / 120
    private static let colors: [SIMD4<Float>] = [[1, 0.35, 0.4, 1], [1, 0.65, 0.25, 1], [0.95, 0.9, 0.35, 1], [0.35, 0.9, 0.55, 1], [0.35, 0.65, 1, 1]]

    private struct Brick { var center: SIMD2<Float>, row: Int }
    private struct Spark { var place: SIMD2<Float>, speed: SIMD2<Float>, color: SIMD4<Float>, life: Float }

    private var bricks: [Brick] = []
    private var sparks: [Spark] = []
    private var trail: [SIMD2<Float>] = []
    private var ball = SIMD2<Float>(195, 480), speed = SIMD2<Float>(190, -330)
    private var paddle: Float = 195
    private(set) var score = 0
    /// Where a finger wants the paddle
    var finger: Float?

    init() { fill() }

    private mutating func fill() {
        for row in 0..<5 { for column in 0..<7 { bricks.append(Brick(center: [45 + Float(column) * 50, 90 + Float(row) * 26], row: row)) } }
    }

    mutating func advance() {
        let dt = Self.step
        trail.append(ball)
        if trail.count > 24 { trail.removeFirst() }
        ball += speed * dt
        if ball.x < 8 { ball.x = 8; speed.x = abs(speed.x) }
        if ball.x > Self.size.x - 8 { ball.x = Self.size.x - 8; speed.x = -abs(speed.x) }
        if ball.y < 8 { ball.y = 8; speed.y = abs(speed.y) }
        let goal = finger ?? ball.x + Float(score % 5 - 2) * 12
        paddle += min(max(goal - paddle, -520 * dt), 520 * dt)
        paddle = min(max(paddle, 40), Self.size.x - 40)
        if speed.y > 0, ball.y > 542, ball.y < 560, abs(ball.x - paddle) < 46 {
            speed = simd_normalize(SIMD2((ball.x - paddle) / 46 * 0.9, -1)) * 380
        }
        if ball.y > Self.size.y + 20 { ball = [195, 480]; speed = [190, -330]; trail = [] }
        if let i = bricks.firstIndex(where: { abs($0.center.x - ball.x) < 30 && abs($0.center.y - ball.y) < 18 }) {
            let brick = bricks.remove(at: i), d = (ball - brick.center) / SIMD2(30, 18)
            if abs(d.x) > abs(d.y) { speed.x = d.x > 0 ? abs(speed.x) : -abs(speed.x) } else { speed.y = d.y > 0 ? abs(speed.y) : -abs(speed.y) }
            score += 10 * (5 - brick.row)
            for k in 0..<14 {
                let angle = Float(k) / 14 * 2 * .pi, fast = 60 + Float(k * 37 % 5) * 25
                sparks.append(Spark(place: brick.center, speed: SIMD2(cos(angle), sin(angle)) * fast, color: Self.colors[brick.row], life: 1))
            }
            if bricks.isEmpty { fill() }
        }
        for i in sparks.indices { sparks[i].speed.y += 260 * dt; sparks[i].place += sparks[i].speed * dt; sparks[i].life -= dt * 1.4 }
        sparks.removeAll { $0.life <= 0 }
    }

    var shapes: [Shape] {
        var all = bricks.map { Shape(center: $0.center, half: [22, 10], color: Self.colors[$0.row], radius: 5, glow: 6) }
        for (i, p) in trail.enumerated() {
            let part = Float(i + 1) / Float(trail.count)
            all.append(Shape(center: p, half: SIMD2(repeating: 7 * part), color: [0.6, 0.8, 1, 0.25 * part], radius: 7 * part, glow: 0))
        }
        all += sparks.map { Shape(center: $0.place, half: [2, 2], color: SIMD4($0.color.x, $0.color.y, $0.color.z, $0.life), radius: 2, glow: 4) }
        all.append(Shape(center: [paddle, 556], half: [38, 7], color: [0.85, 0.9, 1, 1], radius: 7, glow: 12))
        all.append(Shape(center: ball, half: [8, 8], color: [1, 1, 1, 1], radius: 8, glow: 14))
        return all
    }
}
