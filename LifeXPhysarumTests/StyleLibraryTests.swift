import Foundation
import Testing
@testable import LifeXPhysarum

@Suite(.serialized) struct StyleLibraryTests {
    /// A folder for one test's styles; it does not exist until a style is saved.
    func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "style-library-test-\(UUID().uuidString)/Styles")
    }

    func remove(_ directory: URL) {
        try? FileManager.default.removeItem(at: directory.deletingLastPathComponent())
    }

    func style(lookDistance: Double = 17) throws -> Data {
        var p = PhysarumParams()
        p.lookDistance = lookDistance
        return try SettingsFile.serializeStyle(AppSettings(), p)
    }

    /// A model whose styles live in `directory`.
    func model(in directory: URL) throws -> SimulationModel {
        let model = try #require(SimulationModel())
        model.styleLibrary = StyleLibrary(directory: directory)
        return model
    }

    @Test func listsTheBuiltInDefaultFirstThenTheUsersByName() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let library = StyleLibrary(directory: directory)
        let zebra = try library.save(try style(), named: "zebra")
        _ = try library.save(try style(lookDistance: 30), named: "Apple")
        let styles = library.styles()
        #expect(styles.map(\.name) == ["Default", "Apple", "zebra"])
        #expect(styles.map(\.isBuiltIn) == [true, false, false])
        #expect(Set(styles.map(\.id)).count == 3)
        #expect(styles[2] == zebra)
        #expect(styles[1].data == (try style(lookDistance: 30)))
        #expect(styles[0].data == (try SettingsFile.serializeStyle(AppSettings(), PhysarumParams())))
    }

    @Test func aMissingFolderListsOnlyTheBuiltIn() {
        let directory = temporaryDirectory()
        let styles = StyleLibrary(directory: directory).styles()
        #expect(styles.map(\.name) == [StyleLibrary.defaultStyleName])
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test func leavesOutFilesThatAreNotStyles() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: directory.appending(path: "junk.json"))
        try Data("[1, 2, 3]".utf8).write(to: directory.appending(path: "list.json"))
        try Data("x".utf8).write(to: directory.appending(path: ".DS_Store"))
        try style().write(to: directory.appending(path: "notes.txt"))
        // A file with a built-in style's name is not a second Default.
        try style().write(to: directory.appending(path: "default.json"))
        #expect(StyleLibrary(directory: directory).styles().map(\.name) == ["Default"])
    }

    @Test func cleansAndRefusesNames() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let library = StyleLibrary(directory: directory)
        #expect(library.fileName(for: " a/b:c ") == "a-b-c")
        #expect(library.fileName(for: "   ") == nil)
        #expect(library.fileName(for: "") == nil)
        #expect(library.fileName(for: "default") == nil)
        #expect(library.fileName(for: ".hidden") == nil)
        #expect(throws: StyleLibrary.Failure.invalidName) { try library.save(try style(), named: "  ") }
        #expect(throws: StyleLibrary.Failure.invalidName) { try library.save(try style(), named: "../up") }
        #expect(!FileManager.default.fileExists(atPath: directory.path))

        // A name with a path in it stays a single file inside the folder.
        let saved = try library.save(try style(), named: "a/../../up")
        #expect(saved.name == "a-..-..-up")
        let parent = directory.deletingLastPathComponent()
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["a-..-..-up.json"])
        #expect(try FileManager.default.contentsOfDirectory(atPath: parent.path) == ["Styles"])
        #expect(!FileManager.default.fileExists(atPath: parent.deletingLastPathComponent().appending(path: "up.json").path))
    }

    @Test func knowsTheUsersStylesWithoutRegardToCase() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let library = StyleLibrary(directory: directory)
        #expect(!library.hasUserStyle(named: "Mine"))
        _ = try library.save(try style(), named: "Mine")
        #expect(library.hasUserStyle(named: "Mine"))
        #expect(library.hasUserStyle(named: " mine "))
        #expect(!library.hasUserStyle(named: "Yours"))
        #expect(!library.hasUserStyle(named: "Default"))
    }

    @Test func savingOverAStyleReplacesIt() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let library = StyleLibrary(directory: directory)
        _ = try library.save(try style(lookDistance: 20), named: "Mine")
        _ = try library.save(try style(lookDistance: 40), named: "Mine")
        let styles = library.styles()
        #expect(styles.map(\.name) == ["Default", "Mine"])
        #expect(styles[1].data == (try style(lookDistance: 40)))
    }

    @Test func theDefaultStyleIsTheDefaults() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        var p = PhysarumParams()
        p.lookSlices = 3; p.lookDistance = 40; p.maxSpeed = 5; p.intensity = 0.9; p.life = 5; p.wrapBounds = false
        p.fadeDecrement = 0.01; p.blurInterval = 3; p.fadeInterval = 2; p.rngSeed = 77; p.spawnWithSeedColor = true
        model.params.value = p
        model.settings.palette = "nord"; model.settings.colorCount = 3
        model.settings.lifeOpacity = 0.5; model.settings.physarumOpacity = 0.5
        model.settings.relief = 1; model.settings.reliefHeight = 2; model.settings.lightAngle = 3
        model.settings.lightElevation = 0.1; model.settings.heightGain = 0.5; model.settings.heightDecay = 0.5
        model.setPoolSize(try #require(model.poolSizes.first))

        model.applyStyle(model.styleLibrary.styles()[0])
        var expected = AppSettings()
        // As in a fresh model, a default pool size this GPU can't hold becomes the largest it can.
        if !model.poolSizes.contains(expected.poolSize) { expected.poolSize = try #require(model.poolSizes.last) }
        #expect(StyleValues(model.settings.value, model.params.value) == StyleValues(expected, PhysarumParams()))
        #expect(model.currentStyleName == "Default")
        #expect(!model.isStyleEdited)
    }

    @Test func tracksTheCurrentStyleAndWhetherItIsEdited() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        let saved = try model.styleLibrary.save(try style(lookDistance: 30), named: "Coral")
        model.applyStyle(saved)
        #expect(model.notice == nil)
        #expect(model.currentStyleName == "Coral")
        #expect(model.params.lookDistance == 30)
        #expect(!model.isStyleEdited)

        model.params.lookDistance = 45
        #expect(model.isStyleEdited)
        model.revertStyle()
        #expect(model.params.lookDistance == 30)
        #expect(!model.isStyleEdited)
        #expect(model.currentStyleName == "Coral")

        model.settings.relief = 0.4
        #expect(model.isStyleEdited)
        model.revertStyle()
        #expect(model.settings.relief == AppSettings().relief)

        // The source's settings are not the style's.
        model.settings.lifeHz = 2
        model.settings.actorsPerBirth = 5
        #expect(!model.isStyleEdited)
        model.revertStyle()
        #expect(model.settings.lifeHz == 2 && model.settings.actorsPerBirth == 5)
    }

    @Test func aStyleThatCannotBeReadLeavesTheCurrentStyle() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        model.applyStyle(Style(name: "Broken", data: Data("not json".utf8), isBuiltIn: false))
        #expect(model.notice?.title == "Couldn’t open “Broken”")
        #expect(model.currentStyleName == "Default")
        #expect(!model.isStyleEdited)
    }

    @Test func revertWorksAfterTheFileIsDeleted() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        model.applyStyle(try model.styleLibrary.save(try style(lookDistance: 30), named: "Coral"))
        try FileManager.default.removeItem(at: directory)
        model.params.lookDistance = 45
        model.revertStyle()
        #expect(model.params.lookDistance == 30)
        #expect(!model.isStyleEdited)
        #expect(model.notice == nil)
    }

    @Test func savingUnderANameThatCannotBeUsedExplainsWhy() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        model.saveStyleOrExplain(named: "  ")
        #expect(model.notice?.title == "Choose another name")
        #expect(model.notice?.message == StyleLibrary.Failure.invalidName.errorDescription)
        #expect(model.styles.map(\.name) == ["Default"])
        model.notice = nil
        model.saveStyleOrExplain(named: "Mine")
        #expect(model.notice == nil)
        #expect(model.currentStyleName == "Mine")
    }

    @Test func savingMakesTheStyleCurrent() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        model.params.lookDistance = 45
        model.settings.lifeHz = 2
        #expect(model.isStyleEdited)
        try model.saveStyle(named: "Mine")
        #expect(model.styles.map(\.name) == ["Default", "Mine"])
        #expect(model.currentStyleName == "Mine")
        #expect(!model.isStyleEdited)

        let file = try Data(contentsOf: directory.appending(path: "Mine.json"))
        let root = try #require(JSONSerialization.jsonObject(with: file) as? [String: Any])
        let settings = try #require(root["settings"] as? [String: Any])
        #expect(Set(settings.keys) == SettingsFile.styleSettingKeys)
        #expect((root["physarum"] as? [String: Any])?["lookDistance"] as? Double == 45)

        // Revert goes back to what was saved.
        model.params.lookDistance = 10
        model.revertStyle()
        #expect(model.params.lookDistance == 45)
    }

    @Test func savingWithANameThatCannotBeUsedChangesNothing() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        model.params.lookDistance = 45
        #expect(throws: StyleLibrary.Failure.invalidName) { try model.saveStyle(named: "Default") }
        #expect(throws: StyleLibrary.Failure.invalidName) { try model.saveStyle(named: " ") }
        #expect(model.currentStyleName == "Default")
        #expect(model.isStyleEdited)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
        #expect(StyleLibrary.Failure.invalidName.localizedDescription.contains("Default"))
    }

    @Test func refreshingListsStylesAddedToTheFolder() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        #expect(model.styles.map(\.name) == ["Default"])
        _ = try model.styleLibrary.save(try style(), named: "Added")
        #expect(model.styles.map(\.name) == ["Default"])
        model.refreshStyles()
        #expect(model.styles.map(\.name) == ["Default", "Added"])
    }

    @Test func theCurrentStyleSurvivesARelaunch() throws {
        let suite = "LifeXPhysarumTests.style-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = temporaryDirectory()
        defer {
            SettingsPersistenceTests().removeSuite(suite, defaults)
            remove(directory)
        }
        let first = try model(in: directory)
        first.params.lookDistance = 30
        try first.saveStyle(named: "Mine")
        first.params.lookDistance = 45
        first.saveSettings(to: defaults)

        // Revert does not need the file.
        try FileManager.default.removeItem(at: directory)
        let second = try model(in: directory)
        second.persistSettings(in: defaults)
        #expect(second.currentStyleName == "Mine")
        #expect(second.params.lookDistance == 45)
        #expect(second.isStyleEdited)
        second.revertStyle()
        #expect(second.params.lookDistance == 30)
        #expect(!second.isStyleEdited)
        #expect(second.notice == nil)

        second.saveSettings(to: defaults)
        let third = try model(in: directory)
        third.persistSettings(in: defaults)
        #expect(third.currentStyleName == "Mine")
        #expect(!third.isStyleEdited)
    }

    @Test func aSessionSavedWithoutAStyleIsOnTheDefaultEdited() throws {
        let suite = "LifeXPhysarumTests.style-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = temporaryDirectory()
        defer {
            SettingsPersistenceTests().removeSuite(suite, defaults)
            remove(directory)
        }
        var p = PhysarumParams()
        p.lookDistance = 45
        defaults.set(try SettingsFile.serialize(AppSettings(), p), forKey: "LastSessionSettings")
        let model = try model(in: directory)
        model.persistSettings(in: defaults)
        #expect(model.params.lookDistance == 45)
        #expect(model.currentStyleName == "Default")
        #expect(model.isStyleEdited)
        model.revertStyle()
        #expect(model.params.lookDistance == PhysarumParams().lookDistance)
        #expect(!model.isStyleEdited)
    }

    @Test func aFreshModelIsOnTheDefaultStyleUnedited() throws {
        let directory = temporaryDirectory()
        defer { remove(directory) }
        let model = try model(in: directory)
        #expect(model.currentStyleName == StyleLibrary.defaultStyleName)
        #expect(!model.isStyleEdited)
        #expect(model.styles.map(\.name) == ["Default"])
        #expect(!model.isAskingForStyleName)
    }
}
