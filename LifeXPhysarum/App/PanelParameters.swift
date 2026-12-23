import Foundation

// The panel's merged knobs. Each stands for two stored parameters that do one
// job between them, so settings files keep their format. As computed properties
// of the parameters they are bound and observed like stored ones
// (`$model.params.persistence`).

extension PhysarumParams {
    /// How long the trail lasts, 0...1: the average fade per step on a log
    /// scale, from 0.1 (gone at once) down to 0.00004; at 1 it never fades.
    ///
    /// The trail has 256 levels, so a fade step under about 0.002 can round
    /// away. Slow fades are larger steps taken less often instead.
    var persistence: Double {
        get {
            let rate = fadeDecrement / Double(max(1, fadeInterval))
            guard rate > 0 else { return 1 }
            return logPosition(rate, from: Self.fastestFade, to: Self.slowestFade)
        }
        set {
            guard newValue < 1 else {
                fadeDecrement = 0
                return
            }
            let rate = logValue(max(0, newValue), from: Self.fastestFade, to: Self.slowestFade)
            // Keeping the interval when it still works means a small turn is a small change.
            if !(Self.smallestFadeStep...0.1).contains(rate * Double(max(1, fadeInterval))) {
                fadeInterval = min(100, max(1, Int((2 * Self.smallestFadeStep / rate).rounded())))
            }
            fadeDecrement = rate * Double(max(1, fadeInterval))
        }
    }

    /// How sharp the trail stays, 0...1: the average blur per step on a log
    /// scale; at 1 it is never blurred.
    var focus: Double {
        get {
            guard blurMultiplier > 0 else { return 1 }
            let strength = 9 / (blurMultiplier + 9) / Double(max(1, blurInterval))
            return logPosition(strength, from: Self.strongestBlur, to: Self.weakestBlur)
        }
        set {
            guard newValue < 1 else {
                blurMultiplier = 0
                return
            }
            let strength = logValue(max(0, newValue), from: Self.strongestBlur, to: Self.weakestBlur)
            let range = Self.weakestSingleBlur...Self.strongestBlur
            if !range.contains(strength * Double(max(1, blurInterval))) {
                blurInterval = min(10, max(1, Int((range.lowerBound / strength).rounded(.up))))
            }
            // Never quite 0, which would mean no blur.
            blurMultiplier = min(16, max(0.1, 9 / (strength * Double(max(1, blurInterval))) - 9))
        }
    }

    /// How fast actors go: the speed they start at. The most they can speed up
    /// to moves with it, keeping its distance.
    var speed: Double {
        get { minSpeed }
        set {
            let headroom = max(0, maxSpeed - minSpeed)
            minSpeed = newValue
            maxSpeed = min(10, newValue + headroom)
        }
    }

    private static let fastestFade = 0.1
    private static let slowestFade = 0.00004
    private static let smallestFadeStep = 0.002
    /// What one blur takes from a pixel at blurMultiplier 0.1, at 16, and at 16 every 10 steps.
    private static let strongestBlur = 9 / 9.1
    private static let weakestSingleBlur = 9 / 25.0
    private static let weakestBlur = 9 / 250.0
}

/// Where `value` lies between `a` (0) and `b` (1) on a log scale, kept in 0...1.
private func logPosition(_ value: Double, from a: Double, to b: Double) -> Double {
    min(1, max(0, log(value / a) / log(b / a)))
}

private func logValue(_ position: Double, from a: Double, to b: Double) -> Double {
    a * pow(b / a, position)
}

/// How a knob's turn, 0...1, maps to its value: `taper` above 1 gives the low
/// end of the range more of the turn.
nonisolated struct KnobScale: Equatable {
    var range: ClosedRange<Double>
    var step: Double
    var taper = 1.0

    func position(of value: Double) -> Double {
        let f = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        return pow(min(1, max(0, f)), 1 / taper)
    }

    /// The value at a turn, on the nearest step and in range.
    func value(at position: Double) -> Double {
        let f = pow(min(1, max(0, position)), taper)
        return snapped(range.lowerBound + f * (range.upperBound - range.lowerBound))
    }

    func snapped(_ value: Double) -> Double {
        min(range.upperBound, max(range.lowerBound, (value / step).rounded() * step))
    }

    /// Decimal places that show every step.
    var fractionDigits: Int {
        (0...6).first { digits in
            let scaled = step * pow(10, Double(digits))
            return abs(scaled - scaled.rounded()) < 1e-6
        } ?? 6
    }
}

/// A knob being dragged. It keeps the exact turn between events, so slow drags
/// over a coarse step add up instead of snapping back.
nonisolated struct KnobTurn: Equatable {
    /// Points of dragging for the whole range.
    static let fullTravel = 220.0

    private(set) var position: Double
    private var travel = 0.0

    init(from position: Double) { self.position = position }

    /// Follows the drag to `translation` (y down) from where it began; `fine` turns a tenth as far.
    mutating func follow(_ translation: CGSize, fine: Bool) {
        let now = Double(translation.width - translation.height)
        position = min(1, max(0, position + (now - travel) / Self.fullTravel * (fine ? 0.1 : 1)))
        travel = now
    }
}
