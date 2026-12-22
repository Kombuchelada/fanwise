import Foundation
import Testing

@testable import FanKit

/// The helper's per-tick decisions: which fans to write, and when to leave them alone.
@Suite struct ControlLoopTests {
    /// Instant response, so a fan's target is the curve's: 4500 rpm at 60 °C, 250 rpm per °C.
    static func curve(fullSpeedAt: Double = 70) -> FanCurve {
        FanCurve(
            points: [.init(50, 0), .init(fullSpeedAt, 1)],
            response: .init(riseSmoothing: 0, fallSmoothing: 0, hysteresis: 0, rampUp: 10, rampDown: 10))
    }

    /// Drives a `ControlLoop` the way the helper does, with one fan, a second per tick.
    struct Helper {
        var loop = ControlLoop(curve: ControlLoopTests.curve())
        var clock = Date(timeIntervalSinceReferenceDate: 0)
        /// The fan's target as the SMC holds it: what was last written, unless something else changed it.
        var target = 3000.0

        /// One tick with the fan forced or not, then the writes, each succeeding unless
        /// `writesFail`. Returns the rpm written.
        mutating func tick(_ temperature: Double?, forced: Bool = true, writesFail: Bool = false) -> [Double] {
            clock += ControlLoop.tickInterval
            let fan = FanReading(
                index: 0, name: "Fan", rpm: 0, minimumRPM: 2000, listedMaximumRPM: 5000,
                maximumRPM: 5000, isManual: forced)
            let decision = loop.tick(ThermalSnapshot(cpu: temperature, fans: [fan]), targets: [0: target], at: clock)
            if !writesFail {
                for write in decision.writes {
                    loop.wrote(write)
                    target = write.rpm
                }
            }
            return decision.writes.map(\.rpm)
        }
    }

    /// What macOS sets a forced fan's target to when Siri opens.
    static let siriTarget = 1200.0

    @Test(
        arguments: [
            // Temperatures from the first tick on; macOS retargets the fan after the first.
            ([60, 60, 60, 60, 60, 60], 5),  // 4 quiet ticks, as macOS gives Siri
            ([60, nil, nil, nil, nil, nil], 5),  // unreadable within the grace period isn't hot
            ([90, 90], 1),
            ([nil, nil], 1),  // failing safe: there has never been a reading
            ([60, 60, 60, 92], 3),  // heats up during the pause
        ] as [([Double?], Int)])
    func retargetedFanIsLeftAloneForTheQuietTicksUnlessHot(temperatures: [Double?], rewrittenOnTick: Int) {
        var helper = Helper()
        #expect(!helper.tick(temperatures[0]).isEmpty)
        helper.target = Self.siriTarget
        for tick in 1..<rewrittenOnTick {
            #expect(helper.tick(temperatures[min(tick, temperatures.count - 1)]).isEmpty, "tick \(tick)")
        }
        #expect(!helper.tick(temperatures.last!).isEmpty)
    }

    @Test(
        arguments: [
            // The fan was written 4500 rpm at 60 °C; then, on the next tick:
            (60.056, true, 4500, false, false),  // the curve moved 14 rpm
            (60.06, true, 4500, false, true),  // the curve moved 15 rpm
            (60.06, true, 4514, false, true),  // a target off by 14 rpm isn't a retarget, so the move is written
            (60.06, true, 4515, false, false),  // off by 15 rpm is: the fan is left alone
            (60, false, 1200, false, true),  // back in automatic mode, as after wake
            (60, true, 4500, true, true),  // the first write failed
        ] as [(Double, Bool, Double, Bool, Bool)])
    func rewritesWhenTheTargetMovesOrTheFanIsNoLongerWhereWePutIt(
        temperature: Double, forced: Bool, target: Double, firstWriteFailed: Bool, rewrites: Bool
    ) {
        var helper = Helper()
        #expect(helper.tick(60, forced: false, writesFail: firstWriteFailed) == [4500])
        helper.target = target
        #expect(!helper.tick(temperature, forced: forced).isEmpty == rewrites)
    }

    @Test func newCurveAppliesAtOnce() {
        var helper = Helper()
        #expect(helper.tick(60) == [4500])
        helper.target = Self.siriTarget
        #expect(helper.tick(60).isEmpty)  // paused
        helper.loop.follow(Self.curve(fullSpeedAt: 60))
        #expect(helper.tick(60) == [5000])
    }

    /// Waking from sleep, the clock can run far ahead until macOS sets it back.
    @Test func clockSetBackLeavesTheFansOnTheCurve() {
        var helper = Helper()
        #expect(helper.tick(60) == [4500])
        helper.clock -= 1290
        #expect(helper.tick(60).isEmpty)
        #expect(helper.tick(55) == [3250])
    }
}
