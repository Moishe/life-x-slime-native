import Foundation
import Testing
@testable import LifeXPhysarum

@Suite(.serialized) struct SourceSpawnTests {
    @Test func eachSourceKeepsItsOwnSpawnSettings() async throws {
        let model = try #require(SimulationModel())
        model.settings.actorsPerBirth = 40
        model.settings.spawnMode = .burst
        await model.startTestTune()                      // switches to audio without permissions
        #expect(model.source == .audio)
        #expect(model.settings.actorsPerBirth == 40)     // a source starts from the current value
        model.settings.actorsPerBirth = 7
        model.settings.spawnMode = .trickle
        await model.setSource(.life)
        #expect(model.settings.actorsPerBirth == 40)
        #expect(model.settings.spawnMode == .burst)
        await model.startTestTune()
        #expect(model.settings.actorsPerBirth == 7)
        #expect(model.settings.spawnMode == .trickle)
        await model.setSource(.life)
    }

    @Test func spawnSettingsSurviveARelaunch() async throws {
        let suite = "LifeXPhysarumTests.source-spawn-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { SettingsPersistenceTests().removeSuite(suite, defaults) }
        let first = try #require(SimulationModel())
        first.settings.actorsPerBirth = 40
        await first.startTestTune()
        first.settings.actorsPerBirth = 7
        await first.setSource(.life)
        first.saveSettings(to: defaults)
        let second = try #require(SimulationModel())
        second.persistSettings(in: defaults)
        #expect(second.settings.actorsPerBirth == 40)
        await second.startTestTune()
        #expect(second.settings.actorsPerBirth == 7)
        await second.setSource(.life)
    }

    @Test func spawnSettingsSurviveARelaunchFromAudio() async throws {
        let suite = "LifeXPhysarumTests.source-spawn-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { SettingsPersistenceTests().removeSuite(suite, defaults) }
        let first = try #require(SimulationModel())
        first.settings.actorsPerBirth = 40
        await first.startTestTune()
        first.settings.actorsPerBirth = 7
        first.saveSettings(to: defaults)                 // saved while on audio
        await first.setSource(.life)
        let second = try #require(SimulationModel())
        second.persistSettings(in: defaults)
        #expect(second.source == .life)
        #expect(second.settings.actorsPerBirth == 40)
        await second.startTestTune()
        #expect(second.settings.actorsPerBirth == 7)
        await second.setSource(.life)
    }

    @Test func aSettingsFileSetsOnlyTheActiveSourcesSpawnSettings() async throws {
        let model = try #require(SimulationModel())
        await model.startTestTune()
        model.settings.actorsPerBirth = 7
        await model.setSource(.life)
        model.loadSettings(from: Data(#"{"version":1,"settings":{"actorsPerBirth":99},"physarum":{}}"#.utf8), name: "t")
        #expect(model.settings.actorsPerBirth == 99)
        await model.startTestTune()
        #expect(model.settings.actorsPerBirth == 7)
        await model.setSource(.life)
    }
}
