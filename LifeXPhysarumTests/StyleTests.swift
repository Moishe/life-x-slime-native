import Foundation
import Testing
@testable import LifeXPhysarum

@Suite(.serialized) struct StyleTests {
    @Test func aStyleFileHoldsOnlyStyleKeys() throws {
        let data = try SettingsFile.serializeStyle(AppSettings(), PhysarumParams())
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let settings = try #require(root["settings"] as? [String: Any])
        #expect(root["version"] as? Int == 1)
        #expect(Set(settings.keys) == SettingsFile.styleSettingKeys)
        #expect(SettingsFile.styleSettingKeys == ["poolSize", "palette", "colorCount", "physarumOpacity", "lifeOpacity",
                                                  "relief", "reliefHeight", "lightAngle", "lightElevation", "heightGain", "heightDecay"])
        #expect((root["physarum"] as? [String: Any])?.count == 27)
    }

    @Test func aStyleRoundTrips() throws {
        let model = try #require(SimulationModel())
        model.settings.palette = "nord"
        model.settings.relief = 0.5
        model.params.lookDistance = 31
        let data = try model.styleData()
        let other = try #require(SimulationModel())
        other.applyStyle(from: data, name: "t")
        #expect(other.notice == nil)
        #expect(StyleValues(other.settings.value, other.params.value) == StyleValues(model.settings.value, model.params.value))
        #expect(other.settings.palette == "nord" && other.settings.relief == 0.5 && other.params.lookDistance == 31)
    }

    @Test func styleValuesCompareOnlyWhatAStyleHolds() {
        var s = AppSettings()
        let p = PhysarumParams()
        let before = StyleValues(s, p)
        s.playing.toggle(); s.lifeHz = 2; s.randomDensity = 0.9; s.lifeSize = 256; s.actorsPerBirth = 3; s.spawnMode = .burst
        #expect(StyleValues(s, p) == before)
        s.heightDecay = 0.5
        #expect(StyleValues(s, p) != before)
        var q = p
        q.rngSeed = 9
        #expect(StyleValues(AppSettings(), q) != before)
    }

    @Test func applyingAWholeSetupAsAStyleLeavesTheSourceAlone() throws {
        let model = try #require(SimulationModel())
        var s = AppSettings(); var p = PhysarumParams()
        s.lifeHz = 2; s.randomDensity = 0.9; s.lifeSize = 256; s.actorsPerBirth = 3; s.spawnMode = .burst
        s.palette = "dracula"; p.maxSpeed = 5
        let before = model.settings.value
        model.applyStyle(from: try SettingsFile.serialize(s, p), name: "t")
        #expect(model.notice == nil)
        #expect(model.settings.lifeHz == before.lifeHz)
        #expect(model.settings.randomDensity == before.randomDensity)
        #expect(model.settings.lifeSize == before.lifeSize)
        #expect(model.settings.actorsPerBirth == before.actorsPerBirth)
        #expect(model.settings.spawnMode == before.spawnMode)
        #expect(model.settings.playing == before.playing)
        #expect(model.settings.palette == "dracula")
        #expect(model.params.maxSpeed == 5)
    }

    @Test func sourceKeysInAStyleAreSilentEvenWhenBad() throws {
        let model = try #require(SimulationModel())
        let json = #"{"version":1,"settings":{"lifeSize":3,"lifeHz":"fast","palette":"nord"},"physarum":{}}"#
        model.applyStyle(from: Data(json.utf8), name: "t")
        #expect(model.notice == nil)
        #expect(model.settings.palette == "nord")
    }

    @Test func unknownKeysInAStyleStillWarn() throws {
        let json = #"{"version":1,"settings":{"colour":"red","spawnMode":"burst"},"physarum":{"warpFactor":9}}"#
        let loaded = try SettingsFile.parseStyle(Data(json.utf8), poolSizes: [1 << 20])
        #expect(loaded.settingKeys.isEmpty)
        #expect(loaded.warnings == [#"Ignored unknown setting "colour"."#, #"Ignored unknown setting "warpFactor"."#])
    }

    @Test func aFileThatIsNotAStyleGivesANotice() throws {
        let model = try #require(SimulationModel())
        let before = StyleValues(model.settings.value, model.params.value)
        model.applyStyle(from: Data("not json".utf8), name: "t")
        #expect(model.notice?.title == "Couldn’t open “t”")
        #expect(StyleValues(model.settings.value, model.params.value) == before)
    }

    @Test func applyingAStyleLeavesTheBoardAndTheActiveSourceAlone() async throws {
        let model = try #require(SimulationModel())
        model.editWorld { $0.place(Pattern.named("glider")!, x: 10, y: 10, quarterTurns: 0) }
        let board = model.liveCells()
        #expect(board.count == 5)
        await model.startTestTune()
        var p = PhysarumParams(); p.maxSpeed = 5
        model.applyStyle(from: try SettingsFile.serializeStyle(AppSettings(), p), name: "t")
        #expect(model.source == .audio)
        #expect(model.params.maxSpeed == 5)
        #expect(model.liveCells() == board)
        await model.setSource(.life)
    }

    @Test func aStyleWithAnUnsupportedPoolFallsBackWithANotice() throws {
        let model = try #require(SimulationModel())
        let json = #"{"version":1,"settings":{"poolSize":3,"palette":"nord"},"physarum":{}}"#
        model.applyStyle(from: Data(json.utf8), name: "t")
        #expect(model.settings.palette == "nord")
        #expect(model.poolSizes.contains(model.settings.poolSize))
        #expect(model.notice != nil)
    }

    @Test func changingTheSourceLeavesTheStyleAlone() async throws {
        let model = try #require(SimulationModel())
        let before = StyleValues(model.settings.value, model.params.value)
        await model.startTestTune()
        #expect(StyleValues(model.settings.value, model.params.value) == before)
        await model.setSource(.life)
    }
}
