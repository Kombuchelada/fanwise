import Foundation

/// Decides, once a tick, what the helper writes to the fans while it follows a curve.
///
/// Pure and deterministic so it can be unit-tested; the helper reads the sensors and each
/// fan's target, calls `tick`, writes what it returns, and reports each write that
/// succeeded with `wrote`.
public struct ControlLoop: Sendable {
    public static let tickInterval: TimeInterval = 1
    /// Fan speed differences smaller than this aren't worth a write.
    public static let rpmTolerance = 15.0
    /// How long macOS quiets the fans for when Siri opens, measured under automatic control.
    public static let quietTickCount = 4

    /// A target to give a fan.
    public struct Write: Sendable, Hashable {
        public let fan: FanReading
        public let rpm: Double
        /// The slowest and fastest the fan may run.
        public var limits: ClosedRange<Double> { fan.minimumRPM...max(fan.minimumRPM, fan.maximumRPM) }
    }

    /// What a tick decided.
    public struct Decision: Sendable, Hashable {
        public enum Pause: Sendable, Hashable {
            /// Something else changed the fans' targets; they're left alone for `quietTickCount` ticks.
            case started
            /// The pause is over (or it got too hot to wait); every fan is written again.
            case ended
        }

        public var writes: [Write] = []
        /// Temperatures have been unreadable for too long, as of this tick, and the fans run at full speed.
        public var startedFailingSafe = false
        public var pause: Pause?
    }

    /// The curve being followed, or nil under automatic control.
    public var curve: FanCurve? { controller?.curve }

    private var controller: CurveController?
    private var lastTick: Date?
    private var lastWritten: [Int: Double] = [:]
    /// Ticks left to leave the fans alone after something else changed their targets.
    private var quietTicks = 0

    public init(curve: FanCurve? = nil) {
        controller = curve.map(CurveController.init)
    }

    /// Starts following `curve`, or nil for automatic control. A fresh controller starts at
    /// the curve's speed for the current temperature, and a newly chosen curve applies at once.
    public mutating func follow(_ curve: FanCurve?) {
        self = ControlLoop(curve: curve)
    }

    /// Decides what to write, given a snapshot read at `now` and each fan's current target
    /// by fan index. Writes nothing under automatic control.
    public mutating func tick(_ snapshot: ThermalSnapshot, targets: [Int: Double], at now: Date) -> Decision {
        guard var controller else { return Decision() }
        var decision = Decision()
        // After sleep the gap can be long; cap it so ramps don't jump. It can also be negative:
        // the clock sometimes runs far ahead on a wake until macOS sets it back.
        let interval = lastTick.map { now.timeIntervalSince($0).clamped(to: 0...5) } ?? Self.tickInterval
        lastTick = now

        let temperature = snapshot.controlTemperature
        let wasFailingSafe = controller.isFailingSafe
        // Briefly unreadable temperatures (as on every wake) hold the speed; lasting ones fail safe.
        let speed = controller.update(temperature: temperature, interval: interval)
        self.controller = controller
        decision.startedFailingSafe = controller.isFailingSafe && !wasFailingSafe

        // When Siri opens, macOS quiets the fans for a few seconds by dropping their targets,
        // leaving them forced. Allow the same pause, then go back to the curve, unless it's
        // too hot to wait.
        let hot = temperature.map { $0 >= CurveController.safetyStart } ?? controller.isFailingSafe
        if quietTicks > 0 {
            quietTicks -= 1
            if quietTicks > 0, !hot { return decision }
            quietTicks = 0
            lastWritten = [:]
            decision.pause = .ended
        } else if !hot, snapshot.fans.contains(where: { wasRetargeted($0, targets: targets) }) {
            quietTicks = Self.quietTickCount
            decision.pause = .started
            return decision
        }

        for fan in snapshot.fans {
            let rpm = fan.rpm(atSpeed: speed).rounded()
            // Rewrite when the target moves meaningfully, or when the fan is no longer where
            // we put it (waking from sleep, for one, returns it to automatic mode).
            if let written = lastWritten[fan.index], abs(written - rpm) < Self.rpmTolerance,
                fan.isManual, !wasRetargeted(fan, targets: targets)
            {
                continue
            }
            decision.writes.append(Write(fan: fan, rpm: rpm))
        }
        return decision
    }

    /// Records a write that succeeded. One that failed isn't recorded, so it's retried next tick.
    public mutating func wrote(_ write: Write) {
        lastWritten[write.fan.index] = write.rpm
    }

    /// Whether something else has given `fan` a different target while leaving it forced.
    private func wasRetargeted(_ fan: FanReading, targets: [Int: Double]) -> Bool {
        guard let written = lastWritten[fan.index], fan.isManual,
            let target = targets[fan.index]
        else { return false }
        return abs(target - written) >= Self.rpmTolerance
    }
}
