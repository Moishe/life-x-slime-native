import Observation
import SwiftUI
import Testing
@testable import LifeXPhysarum

struct PanelParametersTests {
    private func close(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-6 }

    @Test(arguments: [0, 0.1, 0.35, 0.588, 0.7, 0.95, 1]) func mergedKnobsStayWhereTheyAreTurned(position: Double) {
        for (fade, blur) in [(1, 1), (3, 10), (100, 5)] {
            var p = PhysarumParams()
            p.fadeInterval = fade
            p.blurInterval = blur
            p.persistence = position
            p.focus = position
            #expect(close(p.persistence, position))
            #expect(close(p.focus, position))
            #expect((0...0.1000001).contains(p.fadeDecrement) && (1...100).contains(p.fadeInterval))
            #expect((0...16).contains(p.blurMultiplier) && (1...10).contains(p.blurInterval))
        }
    }

    @Test func aFadeStepIsNeverTooSmallForTheTrail() {
        for i in 0..<100 {
            var p = PhysarumParams()
            p.persistence = Double(i) / 100
            #expect(p.fadeDecrement >= 0.0019)
        }
    }

    @Test func theEndsAreNoFadeAndNoBlur() {
        var p = PhysarumParams()
        p.persistence = 1
        p.focus = 1
        #expect(p.fadeDecrement == 0 && p.blurMultiplier == 0)
        p.focus = 0.99
        #expect(p.blurMultiplier > 0)
    }

    @Test func aSmallTurnKeepsTheIntervals() {
        var p = PhysarumParams()
        p.fadeDecrement = 0.01
        p.fadeInterval = 3
        p.blurMultiplier = 2.6
        p.blurInterval = 10
        p.persistence += 0.01
        p.focus += 0.01
        #expect(p.fadeInterval == 3 && abs(p.fadeDecrement - 0.01) < 0.001)
        #expect(p.blurInterval == 10 && abs(p.blurMultiplier - 2.6) < 0.6)
    }

    @Test func speedCarriesTheTopSpeedWithIt() {
        var p = PhysarumParams()
        p.minSpeed = 1
        p.maxSpeed = 3
        p.speed = 2
        #expect(p.minSpeed == 2 && p.maxSpeed == 4)
    }

    @Test func aKnobScaleRoundTripsAndSnaps() {
        let scale = KnobScale(range: 1...100_000, step: 1, taper: 4)
        #expect(scale.value(at: 0) == 1 && scale.value(at: 1) == 100_000)
        #expect(scale.value(at: scale.position(of: 150)) == 150)
        #expect(scale.value(at: -1) == 1 && scale.value(at: 2) == 100_000)
        #expect(KnobScale(range: 0...1, step: 0.01).value(at: 0.333) == 0.33)
        #expect(KnobScale(range: 0...1, step: 0.0001).fractionDigits == 4)
        #expect(KnobScale(range: 0...1, step: 0.25).fractionDigits == 2)
        #expect(KnobScale(range: 0...9, step: 1).fractionDigits == 0)
    }

    @Test func aKnobTurnsUpAndRightAndStopsAtTheEnds() {
        func turned(_ width: Double, _ height: Double, fine: Bool = false) -> Double {
            var turn = KnobTurn(from: 0.5)
            for i in 1...10 { turn.follow(CGSize(width: width * Double(i) / 10, height: height * Double(i) / 10), fine: fine) }
            return turn.position
        }
        #expect(close(turned(44, 0), 0.7) && close(turned(0, -44), 0.7))
        #expect(close(turned(-44, 0), 0.3) && close(turned(0, 44), 0.3))
        #expect(close(turned(44, 0, fine: true), 0.52))
        #expect(turned(900, 0) == 1 && turned(-900, 0) == 0)
    }

    /// A merged knob is bound like a stored field, so turning it wakes its own view and follows a style being applied.
    @Test func aMergedKnobIsObservedLikeAField() {
        let params = FieldTracked(PhysarumParams())
        var woke = 0
        func watch() { withObservationTracking { _ = params.persistence } onChange: { MainActor.assumeIsolated { woke += 1 } } }
        watch()
        params.lookDistance = 3
        #expect(woke == 0)
        params.persistence = 0.2
        #expect(woke == 1)
        watch()
        params.value = PhysarumParams()
        #expect(woke == 2)
    }
}
