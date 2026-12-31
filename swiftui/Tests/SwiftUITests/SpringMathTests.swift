import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@Suite struct SpringMathTests {
    private func near(_ a: Double, _ b: Double, _ d: Double = 1e-3) -> Bool { abs(a - b) < d }
    @Test func smallStepsGiveTheSameAsOne() {
        let spring = Spring(response: 0.5, dampingRatio: 0.6)
        var value = 0.0, speed = 0.0
        for _ in 0..<30 { spring.update(value: &value, velocity: &speed, target: 100, deltaTime: 0.01) }
        #expect(near(value, spring.value(target: 100, initialVelocity: 0, time: 0.3)))
        #expect(near(speed, spring.velocity(target: 100, initialVelocity: 0, time: 0.3)))
    }
    @Test func forceIsTheChangeOfSpeed() {
        let spring = Spring(mass: 1, stiffness: 100, damping: 10)
        #expect(near(spring.force(target: 10.0, position: 4, velocity: 3), 100 * 6 - 10 * 3))
    }
    @Test(arguments: [0.5, 1, 1.6]) func settledMeansItStaysClose(_ damping: Double) {
        let spring = Spring(response: 0.4, dampingRatio: damping), time = spring.settlingDuration(target: 1.0, epsilon: 0.01)
        #expect(time > 0.1)
        for i in 1...50 { #expect(abs(spring.value(target: 1.0, initialVelocity: 0, time: time + Double(i) * 0.02) - 1) <= 0.0101) }
        #expect(abs(spring.value(target: 1.0, initialVelocity: 0, time: time - 0.002) - 1) > 0.0095)
        let again = Spring(settlingDuration: 2, dampingRatio: damping, epsilon: 0.01)
        #expect(near(again.settlingDuration(target: 1.0, epsilon: 0.01), 2, 0.02))
    }
    @Test func anAnimationTellsItsValue() throws {
        var context = AnimationContext<Double>()
        let half = try #require(Animation.linear(duration: 2).animate(value: 10.0, time: 1, context: &context))
        #expect(near(half, 5))
        #expect(near(try #require(Animation.linear(duration: 2).velocity(value: 10.0, time: 1, context: context)), 5))
        #expect(Animation.linear(duration: 2).animate(value: 10.0, time: 2.1, context: &context) == nil)
        #expect(near(4.0.interpolated(towards: 8, amount: 0.25), 5))
    }
}
