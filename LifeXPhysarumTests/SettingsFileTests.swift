import Foundation
import Metal
import Testing
@testable import LifeXPhysarum

@Suite struct SettingsFileTests {
    let poolSizes = (14...20).map { 1 << $0 }

    func file(_ settings: [String: Any], _ physarum: [String: Any], version: Any = SettingsFile.version) -> Data {
        try! JSONSerialization.data(withJSONObject: ["version": version, "settings": settings, "physarum": physarum])
    }

    @Test func serializesVersionedJSONWithoutMomentToMomentState() throws {
        var s = AppSettings()
        s.playing = false
        let json = try JSONSerialization.jsonObject(with: SettingsFile.serialize(s, PhysarumParams())) as! [String: Any]
        #expect(json["version"] as? Int == SettingsFile.version)
        let settings = json["settings"] as! [String: Any]
        #expect(Set(settings.keys) == ["lifeHz", "randomDensity", "actorsPerBirth", "spawnMode", "palette", "colorCount",
                                        "lifeOpacity", "physarumOpacity", "poolSize", "lifeSize",
                                        "relief", "reliefHeight", "lightAngle", "lightElevation", "heightGain", "heightDecay"])
        #expect(settings["relief"] as? Double == 0.86 && settings["reliefHeight"] as? Double == 8)
        #expect(settings["palette"] as? String == "nord" && settings["colorCount"] as? Int == 12)
        #expect(settings["spawnMode"] as? String == "trickle")
        let physarum = json["physarum"] as! [String: Any]
        #expect(physarum.count == 27)
        #expect(physarum["minValue"] as? Double == 0 && physarum["crowdingLimit"] as? Int == 0)
        #expect(physarum["spawnWithSeedColor"] as? Bool == false)
        #expect(physarum["lookRadians"] as? Double == 0.73)
        #expect(physarum["wrapBounds"] as? Bool == false)
    }

    @Test func writesNumbersTheWayTheWebVersionDoes() throws {
        let text = String(decoding: try SettingsFile.serialize(AppSettings(), PhysarumParams()), as: UTF8.self)
        #expect(text.contains("\"intensity\" : 0.91"))
        #expect(text.contains("\"physarumOpacity\" : 1"))
        #expect(text.contains("\"spawnProbability\" : 0.0054"))
    }

    @Test func roundTripsEverythingThatWasSaved() throws {
        var s = AppSettings()
        s.lifeOpacity = 0.3
        s.lifeSize = 256
        s.spawnMode = .burst
        s.poolSize = 1 << 16
        s.palette = "fairy floss"
        s.colorCount = 5
        s.relief = 0.5
        s.reliefHeight = 12
        s.lightAngle = 1.5
        s.lightElevation = 0.4
        s.heightGain = 0.2
        s.heightDecay = 0.05
        var p = PhysarumParams()
        p.lookDistance = 33
        p.wrapBounds = false
        p.rngSeed = 5
        p.minValue = 0.25
        p.crowdingLimit = 9
        p.spawnWithSeedColor = true
        p.fadeInterval = 4
        let loaded = try SettingsFile.parse(SettingsFile.serialize(s, p), poolSizes: poolSizes)
        #expect(loaded.warnings.isEmpty)
        #expect(loaded.applied(to: AppSettings()) == s)
        #expect(loaded.applied(to: PhysarumParams()) == p)
    }

    @Test func leavesOutKeysTheFileDoesNotMention() throws {
        let loaded = try SettingsFile.parse(file(["lifeHz": 2], ["lookSlices": 4]), poolSizes: poolSizes)
        #expect(loaded.settingKeys == ["lifeHz"])
        #expect(loaded.physarumKeys == ["lookSlices"])
        #expect(loaded.applied(to: AppSettings()).lifeHz == 2)
        #expect(loaded.applied(to: PhysarumParams()).lookSlices == 4)
        #expect(loaded.warnings.isEmpty)
    }

    @Test func ignoresUnknownKeysWithAWarning() throws {
        let loaded = try SettingsFile.parse(file(["playing": false, "colour": "red"], ["warpFactor": 9]), poolSizes: poolSizes)
        #expect(loaded.settingKeys.isEmpty && loaded.physarumKeys.isEmpty)
        #expect(loaded.warnings == [
            "Ignored unknown setting \"colour\".",
            "Ignored unknown setting \"playing\".",
            "Ignored unknown setting \"warpFactor\".",
        ])
    }

    @Test func skipsValuesOfTheWrongTypeWithAWarning() throws {
        let loaded = try SettingsFile.parse(
            file(["lifeOpacity": "high", "spawnMode": "sometimes", "palette": "plaid"],
                 ["wrapBounds": 1, "lookDistance": NSNull(), "minSpeed": true]),
            poolSizes: poolSizes
        )
        #expect(loaded.settingKeys.isEmpty && loaded.physarumKeys.isEmpty)
        #expect(loaded.warnings == [
            "Skipped \"spawnMode\": expected \"burst\" or \"trickle\".",
            "Skipped \"palette\": expected one of rainbow, fairy floss, apple 1980s, dracula, solarized, nord, synthwave, sunset, pico-8.",
            "Skipped \"lifeOpacity\": expected a number.",
            "Skipped \"lookDistance\": expected a number.",
            "Skipped \"minSpeed\": expected a number.",
            "Skipped \"wrapBounds\": expected true or false.",
        ])
    }

    @Test func skipsAnUnsupportedBoardSizeWithAWarning() throws {
        let loaded = try SettingsFile.parse(file(["lifeSize": 300], [:]), poolSizes: poolSizes)
        #expect(loaded.settingKeys.isEmpty)
        #expect(loaded.warnings == ["Skipped \"lifeSize\": 300 is not one of 64, 128, 256, 512, 1024."])
    }

    @Test func fallsBackToTheLargestSupportedPoolSizeWithAWarning() throws {
        let loaded = try SettingsFile.parse(file(["poolSize": 1 << 22], [:]), poolSizes: poolSizes)
        #expect(loaded.applied(to: AppSettings()).poolSize == 1 << 20)
        #expect(loaded.warnings == ["Pool size 4194304 is not supported on this GPU; using 1048576."])
    }

    @Test func rejectsTextThatIsNotJSON() {
        #expect(throws: SettingsFile.Failure.notASettingsFile) {
            try SettingsFile.parse(Data("not json {".utf8), poolSizes: poolSizes)
        }
    }

    @Test func rejectsAFileWithNoSettingsObject() {
        #expect(throws: SettingsFile.Failure.notASettingsFile) {
            try SettingsFile.parse(Data("[1, 2, 3]".utf8), poolSizes: poolSizes)
        }
    }

    @Test func rejectsADifferentFileVersion() {
        #expect(throws: SettingsFile.Failure.unsupportedVersion("99")) {
            try SettingsFile.parse(file([:], [:], version: 99), poolSizes: poolSizes)
        }
        #expect(SettingsFile.Failure.unsupportedVersion("99").localizedDescription
            == "This settings file is version 99; this app reads version 1.")
    }

    @Test func readsAFileSavedByTheWebVersion() throws {
        let web = """
        {
          "version": 1,
          "settings": { "lifeHz": 7.5, "randomDensity": 0.2, "actorsPerBirth": 129, "spawnMode": "trickle",
                        "lifeOpacity": 0.05, "physarumOpacity": 1, "poolSize": 1048576, "lifeSize": 64 },
          "physarum": { "lookSlices": 6, "lookRadians": 1.31, "lookDistance": 17, "directionRandomization": 0.35,
                        "directionMomentum": 0.25, "minSpeed": 1.13, "maxSpeed": 2.81, "intensity": 0.37,
                        "foodPerDeath": 0.5, "foodExhaustion": 0, "foodSensitivity": 0.1, "life": 20000,
                        "alwaysSpawnFromParent": 1, "spawnRandomOffset": 1, "spawnProbability": 0.0134,
                        "directionVariance": 1.65, "speedVariance": 0.1, "lockToHsvAngles": 0, "hsvAngleOffset": 1,
                        "hsvSaturationMultiplier": 1, "hsvValueMultiplier": 1, "fadeDecrement": 0.001,
                        "blurMultiplier": 10.6, "blurInterval": 1, "foodFadeDecrement": 0.002, "foodFadeInterval": 1,
                        "wrapBounds": true, "rngSeed": 1 }
        }
        """
        let loaded = try SettingsFile.parse(Data(web.utf8), poolSizes: poolSizes)
        #expect(loaded.warnings.isEmpty)
        #expect(loaded.settingKeys.count == 8 && loaded.physarumKeys.count == 23)
        var expected = PhysarumParams()
        expected.lookSlices = 6
        expected.lookRadians = 1.31
        expected.lookDistance = 17
        expected.directionRandomization = 0.35
        expected.directionMomentum = 0.25
        expected.minSpeed = 1.13
        expected.maxSpeed = 2.81
        expected.intensity = 0.37
        expected.life = 20000
        expected.alwaysSpawnFromParent = 1
        expected.spawnRandomOffset = 1
        expected.spawnProbability = 0.0134
        expected.directionVariance = 1.65
        expected.speedVariance = 0.1
        expected.lockToHsvAngles = 0
        expected.hsvAngleOffset = 1
        expected.hsvSaturationMultiplier = 1
        expected.hsvValueMultiplier = 1
        expected.fadeDecrement = 0.001
        expected.blurMultiplier = 10.6
        expected.blurInterval = 1
        expected.fadeInterval = 1
        expected.wrapBounds = true
        expected.rngSeed = 1
        #expect(loaded.applied(to: PhysarumParams()) == expected)
    }

    @Test func fadesOnTheBlurIntervalWhenAFileHasNoFadeInterval() throws {
        // The web version fades the trail only on blur steps.
        let web = try SettingsFile.parse(file([:], ["blurInterval": 3]), poolSizes: poolSizes)
        #expect(web.applied(to: PhysarumParams()).fadeInterval == 3)
        let native = try SettingsFile.parse(file([:], ["blurInterval": 3, "fadeInterval": 5]), poolSizes: poolSizes)
        #expect(native.applied(to: PhysarumParams()).fadeInterval == 5)
        #expect(web.warnings.isEmpty && native.warnings.isEmpty)
    }

    @Test func readsTheWebVersionsPaletteAndNewParameters() throws {
        let web = """
        {
          "version": 1,
          "settings": { "palette": "pico-8", "colorCount": 12 },
          "physarum": { "minValue": 0.4, "spawnWithSeedColor": true, "crowdingLimit": 6 }
        }
        """
        let loaded = try SettingsFile.parse(Data(web.utf8), poolSizes: poolSizes)
        #expect(loaded.warnings.isEmpty)
        let s = loaded.applied(to: AppSettings())
        #expect(s.palette == "pico-8" && s.colorCount == 12)
        let p = loaded.applied(to: PhysarumParams())
        #expect(p.minValue == 0.4 && p.spawnWithSeedColor && p.crowdingLimit == 6)
    }

    @Test func readsTheWebVersionsReliefSettings() throws {
        let web = """
        {
          "version": 1,
          "settings": { "relief": 0.7, "reliefHeight": 16, "lightAngle": 2.5, "lightElevation": 0.3,
                        "heightGain": 0.15, "heightDecay": 0.05 },
          "physarum": {}
        }
        """
        let loaded = try SettingsFile.parse(Data(web.utf8), poolSizes: poolSizes)
        #expect(loaded.warnings.isEmpty)
        let s = loaded.applied(to: AppSettings())
        #expect(s.relief == 0.7 && s.reliefHeight == 16 && s.lightAngle == 2.5 && s.lightElevation == 0.3)
        #expect(s.heightGain == 0.15 && s.heightDecay == 0.05)
    }

    @Test func ignoresFoodKeysWithoutWarning() throws {
        let json = """
        {"version": 1, "settings": {"lifeHz": 12},
         "physarum": {"lookDistance": 9, "foodPerDeath": 0.5, "foodExhaustion": 0, "foodSensitivity": "x",
                      "foodFadeDecrement": 0.002, "foodFadeInterval": 1}}
        """
        let loaded = try SettingsFile.parse(Data(json.utf8), poolSizes: [1 << 20])
        #expect(loaded.warnings.isEmpty)
        #expect(loaded.physarumKeys == ["lookDistance"])
        #expect(loaded.applied(to: PhysarumParams()).lookDistance == 9)
        #expect(loaded.applied(to: AppSettings()).lifeHz == 12)
    }

    @Test func aFoodKeyAmongTheAppSettingsStillWarns() throws {
        let json = #"{"version": 1, "settings": {"foodPerDeath": 1}, "physarum": {}}"#
        let loaded = try SettingsFile.parse(Data(json.utf8), poolSizes: [1 << 20])
        #expect(loaded.warnings == [#"Ignored unknown setting "foodPerDeath"."#])
    }

    @Test func savedFilesHaveNoFoodKeys() throws {
        let data = try SettingsFile.serialize(AppSettings(), PhysarumParams())
        #expect(!String(decoding: data, as: UTF8.self).localizedCaseInsensitiveContains("food"))
    }
}

@Suite @MainActor struct SettingsPersistenceTests {
    /// removePersistentDomain leaves an empty plist behind; delete it too.
    func removeSuite(_ suite: String, _ defaults: UserDefaults) {
        defaults.removePersistentDomain(forName: suite)
        let file = URL.libraryDirectory.appending(path: "Preferences/\(suite).plist")
        try? FileManager.default.removeItem(at: file)
    }

    @Test func restoresTheLastSessionsSettings() throws {
        let suite = "LifeXPhysarumTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { removeSuite(suite, defaults) }

        let first = try #require(SimulationModel())
        first.params.lookDistance = 33
        first.settings.lifeHz = 3
        first.saveSettings(to: defaults)

        let second = try #require(SimulationModel())
        second.persistSettings(in: defaults)
        #expect(second.params.lookDistance == 33)
        #expect(second.settings.lifeHz == 3)
        #expect(second.notice == nil)
    }

    @Test func cameraSettingsSavedBeforeColorsExistedStillLoad() throws {
        let old = Data(#"{"mirrored":false,"motionThreshold":0.2}"#.utf8)
        let settings = try JSONDecoder().decode(CameraSettings.self, from: old)
        var expected = CameraSettings()
        expected.mirrored = false
        expected.motionThreshold = 0.2
        #expect(settings == expected && settings.colors == .vivid && settings.trigger == .motion)
    }

    @Test func reliefSettingsFromAFileReachTheRenderer() throws {
        let model = try #require(SimulationModel())
        #expect(model.compositor.relief == ReliefSettings(relief: 0.86, reliefHeight: 8, lightAngle: 0.8, lightElevation: 0.7))
        let file = Data(#"{"version": 1, "settings": {"relief": 0.6, "lightAngle": 2.5}, "physarum": {}}"#.utf8)
        model.loadSettings(from: file, name: "relief")
        #expect(model.notice == nil)
        #expect(model.compositor.relief == ReliefSettings(relief: 0.6, reliefHeight: 8, lightAngle: 2.5, lightElevation: 0.7))
        model.settings.reliefHeight = 20
        #expect(model.compositor.relief.reliefHeight == 20)
    }

    @Test func rendersTheDisplayWithReliefOverTheFullSizeField() throws {
        let model = try #require(SimulationModel())
        model.settings.relief = 1
        for _ in 0..<3 { model.advance(dtMs: 1000 / physarumHz) }
        let target = texture(64)
        run {
            model.encodeDisplay(into: $0, target: target, viewport: MTLViewport(originX: 0, originY: 0, width: 64, height: 64, znear: 0, zfar: 1),
                                background: MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1))
        }
        // No actors yet, so the field is flat black whether or not relief is on.
        #expect(readTexture(target).pixel(32, 32) == [0, 0, 0, 255])
    }

    @Test func startsFromDefaultsWhenNothingIsSaved() throws {
        let suite = "LifeXPhysarumTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { removeSuite(suite, defaults) }
        let model = try #require(SimulationModel())
        model.persistSettings(in: defaults)
        #expect(model.params.lookDistance == PhysarumParams().lookDistance)
    }
}
