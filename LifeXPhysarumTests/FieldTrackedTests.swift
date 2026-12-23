import Observation
import SwiftUI
import Testing
@testable import LifeXPhysarum

private struct Pair: Equatable {
    var a = 1
    var b = 2
}

/// Runs `body` with observation tracking and reports whether anything it read changed afterwards.
private final class Probe {
    private(set) var fired = false
    init(_ body: () -> Void) {
        withObservationTracking(body) { MainActor.assumeIsolated { self.fired = true } }
    }
}

struct FieldTrackedTests {
    @Test func writingAFieldNotifiesOnlyThatFieldsObservers() {
        let pair = FieldTracked(Pair())
        let a = Probe { _ = pair.a }
        let b = Probe { _ = pair.b }
        pair.b = 5
        #expect(!a.fired)
        #expect(b.fired)
        #expect(pair.b == 5 && pair.value == Pair(a: 1, b: 5))
    }

    @Test func replacingTheValueNotifiesFieldObservers() {
        let pair = FieldTracked(Pair())
        let a = Probe { _ = pair.a }
        pair.value = Pair(a: 3, b: 4)
        #expect(a.fired)
        #expect(pair.a == 3)
    }

    @Test func writingAFieldNotifiesWholeValueObservers() {
        let pair = FieldTracked(Pair())
        let whole = Probe { _ = pair.value }
        pair.a = 9
        #expect(whole.fired)
    }

    @Test func reportsEveryWriteWithTheOldAndNewValues() {
        let pair = FieldTracked(Pair())
        var changes: [(Pair, Pair)] = []
        pair.didChange = { changes.append(($0, $1)) }
        pair.a = 7
        pair.value = Pair(a: 0, b: 0)
        #expect(changes.count == 2)
        #expect(changes[0] == (Pair(a: 1, b: 2), Pair(a: 7, b: 2)))
        #expect(changes[1] == (Pair(a: 7, b: 2), Pair(a: 0, b: 0)))
    }
}

/// A slider in a panel is bound through SwiftUI's Bindable, so one slider's
/// change must not wake the others.
@Suite(.serialized) struct ModelFieldObservationTests {
    @Test func aBoundFieldChangeWakesOnlyViewsOfThatField() throws {
        let model = try #require(SimulationModel())
        let binding = Bindable(model).params.lookDistance
        let sameField = Probe { _ = model.params.lookDistance }
        let otherField = Probe { _ = model.params.lookSlices }
        let container = Probe { _ = model.params }
        binding.wrappedValue = 20
        #expect(sameField.fired)
        #expect(!otherField.fired)
        #expect(!container.fired)
        #expect(model.params.lookDistance == 20)
    }

    /// SwiftUI reads a binding's value as the binding is made, so a panel,
    /// which makes one for every slider, would come to observe every field. A
    /// slider makes its binding in its own body instead.
    @Test func makingASliderDoesNotObserveItsField() throws {
        let model = try #require(SimulationModel())
        let made = Probe {
            _ = ParameterSlider(title: "Look Distance", value: Bindable(model).params.lookDistance, range: 0...64, step: 1,
                                defaultValue: 17, help: "")
        }
        model.params.lookDistance = 21
        #expect(!made.fired)
    }

    /// The source popovers make many sliders; dragging one must not redraw the views that hold them.
    @Test func theSourceAdjustmentsDoNotObserveSliderFields() throws {
        let model = try #require(SimulationModel())
        model.audioSettings.style = .radial // shows every audio row
        let open = Binding.constant(true)
        let made = Probe {
            _ = LifeSourceControls(model: model, boardOpen: open, releasingOpen: open).body
            _ = CameraSourceControls(model: model, cameraOpen: open, gridOpen: open, releasingOpen: open).body
            _ = AudioSourceControls(model: model, audioOpen: open, gridOpen: open, releasingOpen: open).body
            _ = ReleasingActors(model: model, isExpanded: open).body
        }
        model.settings.lifeHz = 3
        model.settings.actorsPerBirth = 9
        model.audioSettings.gainDB = 3
        model.audioSettings.sweepBPM = 90
        model.cameraSettings.motionThreshold = 0.2
        #expect(!made.fired)
    }

    /// Turning a knob must not redraw the rail it is on, nor a slider the popover it is in.
    @Test func thePanelDoesNotObserveItsKnobs() throws {
        let model = try #require(SimulationModel())
        let made = Probe {
            _ = StyleRail(model: model).body
            _ = ColonyKnobs(model: model).body
            _ = PictureKnobs(model: model).body
            _ = FineAdjustments(model: model).body
            _ = SourceRail(model: model).body
            _ = LifeControls(model: model).body
            _ = CameraControls(model: model).body
            _ = AudioControls(model: model).body
        }
        model.params.lookDistance = 21
        model.params.persistence = 0.3
        model.params.speed = 2
        model.settings.relief = 0.5
        model.settings.colorCount = 5
        model.settings.actorsPerBirth = 9
        model.settings.lifeHz = 3
        model.audioSettings.gainDB = 3
        model.cameraSettings.motionThreshold = 0.2
        #expect(!made.fired)
    }

    @Test func changingThePaletteStillRecolorsLifeAndReliefStillReachesTheCompositor() throws {
        let model = try #require(SimulationModel())
        model.settings.relief = 0.5
        #expect(model.compositor.relief.relief == 0.5)
        model.settings.palette = "nord"
        #expect(model.lifeColors == paletteColors("nord", count: model.settings.colorCount))
    }
}
