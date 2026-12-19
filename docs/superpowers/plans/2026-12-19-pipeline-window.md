# Pipeline Window Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the window read as the pipeline (Source on the left, the field, Style on the right, Output in the toolbar), with styles that save and load World + Colony + Look independently of the source.

**Architecture:** The model changes come first, each with tests: per-source spawn settings, styles as a subset of the settings file, a style library on disk, and the launch state. Then a measured choice of panel container, wrapped in two small views (`PanelContainer`, `PanelSection`) so the panels do not depend on which container won. Then the two panels are built by moving today's inspector rows, unchanged, into them; then the toolbar and menus; then the words and the acceptance measurement.

**Tech Stack:** Swift 6, SwiftUI, Observation, Metal, Swift Testing, Xcode 26 (macOS 26).

**Spec:** `docs/superpowers/specs/2026-12-19-pipeline-window-design.md`. Background and measurements: `docs/superpowers/handoffs/2026-12-19-inspector-reorganization.md`.

**Starts from:** the code after `docs/superpowers/plans/2026-12-19-remove-food.md` (no food anywhere).

## Global Constraints

- Test command:
  `xcodebuild -project LifeXPhysarum.xcodeproj -scheme LifeXPhysarum -derivedDataPath build/DerivedData test 2>&1 | tail -30`
  Passing means `** TEST SUCCEEDED **`. No new compiler warnings (`... 2>&1 | grep -E "warning:|error:"` against the output before the task).
- Every current control stays reachable with its help text, its right-click reset and its settings-file `key` exactly as they are. Rows are **moved**, not rewritten: copy each `ParameterSlider`, `Picker`, `Toggle` call as it stands and change only what this plan names.
- `ParameterSlider` keeps making its binding in its own body. No new view makes bindings for many fields at once.
- A style never changes: `lifeHz`, `randomDensity`, `lifeSize`, `actorsPerBirth`, `spawnMode`, the camera and audio settings, the Life board, the active source, `playing`. A source change never changes a style value.
- Settings files stay version 1, in the web version's format, with the same keys.
- Smallest reasonable change; match surrounding style; change nothing unrelated; never remove a comment unless it is false; comments and names are evergreen (no "new", "old", "no longer").
- No mocks. Tests use the real model, GPU and files in a temporary directory.
- Commit messages are under 10 words and end with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`. `git add` only the files a task names; never `-A`. Do not commit `project.xcworkspace/`, `.superpowers/`, `docs/superpowers/handoffs/`.
- Xcode synchronized folders pick up new files; do not edit `project.pbxproj`.
- The Debug app shares the user's sandbox container and saved settings. Before launching any build of the app, back the preferences up once:
  `defaults export com.moishelettvin.LifeXPhysarum build/prefs-backup.plist` (check the bundle identifier in the project first). End launched apps with `kill <pid>` (never Quit), so they do not save over the user's session. Stop only processes you started.

## Review Focus

- **A style saved under one source, applied under another:** the source keeps running and its Actors per Cell, Spawn Mode, board and settings are untouched. (Task 2 and Task 1 tests.)
- **A whole-setup settings file applied as a style:** its `lifeHz`, `lifeSize`, `actorsPerBirth`, `spawnMode`, `randomDensity` are ignored without warnings. (Task 2 test.)
- **A style whose pool size this GPU does not support, or with a bad value:** the style still applies, with the existing fallback and warning notice. (Task 2 test.)
- **A style name that cannot be a file name** (empty, only spaces, containing `/` or `:`), or the name of a built-in style: Save refuses or cleans it, and never writes outside the Styles folder. (Task 3 tests.)
- **A file in the Styles folder that is not a style** (garbage JSON, a `.DS_Store`): it is not listed or it fails with a notice when chosen; it never crashes the menu. (Task 3 test.)

## Amendments from the plan review

These were found by checking the plan against the code. **Where a task's text below differs, this section wins.**

**Task 1**
- Save the **complete** map: `saveSettings(to:)` writes `sourceSpawns` with the active source's current pair written into it. `persistSettings(in:)` restores the map after `loadSettings` and then applies `sourceSpawns[.life]` to `settings` (launch is always on Life). Otherwise quitting while on Audio hands Audio's pair to Life.
- Add test `spawnSettingsSurviveARelaunchFromAudio`: set Life 40, switch to the test tune, set 7, `saveSettings` **while on audio**; a second model restores Life 40 and, after switching to the tune, 7.
- `renderMovie` and `restoreSource` assign `source` directly, so the `didSet` applies there too: a render from an audio file uses Audio's remembered pair, and Life's pair is back afterwards. Keep the swap in the `didSet` (not in `setSource`), and add an expectation to `AudioFileRenderTests.rendersAMovieWithTheSoundAsLongAsTheFile` that `settings.actorsPerBirth` after the render equals its value before.
- Tests that make a `UserDefaults(suiteName:)` remove it afterwards the way `SettingsPersistenceTests.removeSuite` in `SettingsFileTests.swift` does (reuse it). Same for Task 3.

**Task 2**
- No `LoadedSettings.styleOnly`. Instead `SettingsFile.parseStyle(_ data: Data, poolSizes: [Int]) throws -> LoadedSettings`: the same as `parse`, but the known non-style keys (`lifeHz`, `randomDensity`, `lifeSize`, `actorsPerBirth`, `spawnMode`) are removed from the `settings` dictionary before it is read, so they produce neither values nor warnings whatever they hold. Unknown keys still warn. `applyStyle(from:name:)` uses it.
- Add test `sourceKeysInAStyleAreSilentEvenWhenBad`: `{"version":1,"settings":{"lifeSize":3,"lifeHz":"fast","palette":"nord"},"physarum":{}}` applies with `notice == nil` and `palette == "nord"`.
- Add a read-only `SimulationModel.liveCells() -> [Cell]` here (the board's live cells, read after pending edits; via the Life runner's queue), and make `applyingAStyleLeavesTheBoardAndTheActiveSourceAlone` place a pattern on Life first and assert `liveCells()` is the same after applying. Task 4 reuses it.

**Task 3**
- `"AppliedStyle"` holds `serializeStyle` of the model's own values taken right after applying (so after any pool-size fallback), not the file's bytes. Revert and the edited comparison both use it.
- `StyleLibrary.styles()` parses with `poolSizes: []` only to tell styles from non-styles. `hasUserStyle(named:)` and the Replace confirmation ignore case, as the file system does.
- There are no existing tests of `resetPhysarumParameters`; nothing to replace.
- One name for the prompt: the menu item and the panel both set `model.isAskingForStyleName = true`. No `requestSaveStyle()`.
- The "Revert to …" menu item is its own small `View` struct (the only thing in `AppCommands` that reads `isStyleEdited` and `currentStyleName`), so a slider drag does not re-evaluate the whole menu bar.
- Every test that calls `saveStyle` or lists styles sets `model.styleLibrary` to a temporary directory **first**; no test may touch `StyleLibrary.userDirectory`.

**Task 4**
- Camera and audio seeding follow `settings.playing`, so with `playing` defaulting to false the scripted runs would release nothing. Add `DebugSnapshot` steps here: `play` (sets `settings.playing = true`) and `pool=<n>` (calls `setPoolSize` if `n` is supported). Every scripted run in Tasks 5–9 that needs actors includes `play`, and the measurement runs include `pool=2097152`.
- The `DebugSnapshot` comment lists `inspector-closed`, which has no code; remove it from the comment.

**Task 5**
- Before measuring, `pgrep -x LifeXPhysarum`: if the user's own app is running, do not kill it; note in the report that the numbers were taken alongside it.
- Before **every** run delete `hangs.txt`, `window.png` and `readouts.txt` from the container's tmp directory; wait for `window.png` (written last) before `kill`.
- `hangwatch` writes its file and stops its timer **before** the window capture and image export, so they are not counted as stalls.
- Prefer candidate 1 (`List` + `Section(isExpanded:)`), which the handoff measured, if it passes the checks.
- The screenshots cannot show whether slider drags, text-field editing, right-click reset and tooltips behave in the chosen container. List these four in the final report as things for the user to try.
- Preferences: right after each batch of launches, `defaults export … -` and compare with the backup; if they differ only in window or split-view frames, leave them; if a settings key differs and no other `LifeXPhysarum` process is running, restore that key from the backup. Never import the whole backup later in the plan (it could erase a session the user saved meanwhile). Check the backup file is non-empty when taking it.

**Task 6**
- The Life source is a `VSplitView`: on top a `PanelContainer` with Board and Releasing Actors, below it today's pattern `List(selection:)` unchanged (selection, key handlers, `RotationControl`). Camera and Audio are a `PanelContainer` only.
- The source column's width becomes min 240, ideal 280, max 360. Add a `window.png` check of Audio with the radial style at the minimum width (`pool` and `play` not needed): every row's title, value and unit are legible. Add a check of Life with a pattern selected (`tool=glider`).
- Each source's controls are their own view taking only `model`: `LifeSourceControls`, `CameraSourceControls`, `AudioSourceControls`, and `ReleasingActors`. The observation test evaluates those views' bodies (not `SourcePanel`'s). Keep `@State` out of them. If `@AppStorage` in them logs a runtime warning when the body is evaluated in a test, pass the open flags in as bindings instead.

**Task 7**
- Each tab is its own view taking only `model`: `WorldTab`, `ColonyTab`, `LookTab`; the observation test evaluates all three bodies, so it does not depend on the stored tab. Same `@State` / `@AppStorage` rule as Task 6.
- The Save Style name prompt and the Replace confirmation are attached in `ContentView` (so the Style menu's item works with the panel hidden), on a different view from the existing `.alert(item: $model.notice)`.

**Task 9**
- Step 3 first rebuilds the optimized Debug build into `build/PerfData` (Task 5 Step 1's command); that build stands in for the spec's "Release build", since `DebugSnapshot` is Debug-only.
- Step 4 is replaced by Task 5's preferences rule.
- The final report to the user says the web version's handling of files with only some keys was **not verified**: `../life-x-slime` is not on this machine.

---

### Task 1: Each source remembers its own Actors per Birth and Spawn Mode

**Files:**
- Modify: `LifeXPhysarum/App/SimulationModel.swift`
- Test: `LifeXPhysarumTests/SourceSpawnTests.swift` (create)

**Interfaces:**
- Produces:
  - `struct SourceSpawn: Codable, Equatable { var actorsPerBirth: Int; var spawnMode: SpawnMode }` (make `SpawnMode` `Codable`).
  - `SimulationModel.sourceSpawns: [SeedSource: SourceSpawn]` (`private(set)`; make `SeedSource` `Codable`): the values each *inactive* source will take when it becomes active. A source with no entry takes whatever is current when it is first switched to.
  - `settings.actorsPerBirth` and `settings.spawnMode` remain the **active** source's values, so spawning, the scheduler and settings files need no change.
  - Saved in UserDefaults under `"SourceSpawnSettings"` by `saveSettings(to:)` and restored by `persistSettings(in:)`, next to the camera and audio settings.

Approach: give `source` a `didSet` that stores the current pair under the old source and applies the new source's stored pair if there is one.

- [ ] **Step 1: Write the failing tests**

```swift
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
        let defaults = try #require(UserDefaults(suiteName: "source-spawn-\(UUID().uuidString)"))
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
```

`startTestTune()` is Debug-only, as the tests are. If switching back with `setSource(.life)` needs the audio source stopped first, the existing code already does that.

- [ ] **Step 2: Run the tests; the three fail** (values carry across sources)
- [ ] **Step 3: Implement `SourceSpawn`, `sourceSpawns`, the `didSet` and the persistence**
- [ ] **Step 4: Run all tests; they pass**
- [ ] **Step 5: Commit** — `git commit -m "Each source remembers its own spawn settings"`

---

### Task 2: Styles as a subset of the settings file

**Files:**
- Create: `LifeXPhysarum/App/Style.swift`
- Modify: `LifeXPhysarum/App/SettingsFile.swift`, `LifeXPhysarum/App/SimulationModel.swift`
- Test: `LifeXPhysarumTests/StyleTests.swift` (create)

**Interfaces:**
- Produces:
  - `SettingsFile.styleSettingKeys: Set<String>` = `poolSize`, `palette`, `colorCount`, `physarumOpacity`, `lifeOpacity`, `relief`, `reliefHeight`, `lightAngle`, `lightElevation`, `heightGain`, `heightDecay`. Every `physarum` key is a style key.
  - `SettingsFile.serializeStyle(_ s: AppSettings, _ p: PhysarumParams) throws -> Data`: the same JSON as `serialize`, with only the style keys under `"settings"`.
  - `LoadedSettings.styleOnly: LoadedSettings`: the same, with non-style `settings` entries dropped. Warnings are kept except "Ignored unknown setting" ones — unknown keys still warn.
  - `struct StyleValues: Equatable { init(_ s: AppSettings, _ p: PhysarumParams) }`: the style's values, for comparing ("edited").
  - `SimulationModel.styleData() throws -> Data`
  - `SimulationModel.applyStyle(from data: Data, name: String)`: parses, takes `styleOnly`, and applies through the same path as `loadSettings` (extract the shared part of `loadSettings` into `private func apply(_ loaded: LoadedSettings, name: String)`), so pool size and seed changes behave as they do there.

- [ ] **Step 1: Write the failing tests**

```swift
@Suite(.serialized) struct StyleTests {
    @Test func aStyleFileHoldsOnlyStyleKeys() throws {
        let data = try SettingsFile.serializeStyle(AppSettings(), PhysarumParams())
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let settings = try #require(root["settings"] as? [String: Any])
        #expect(root["version"] as? Int == 1)
        #expect(Set(settings.keys) == SettingsFile.styleSettingKeys)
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

    @Test func applyingAStyleLeavesTheBoardAndTheActiveSourceAlone() async throws {
        let model = try #require(SimulationModel())
        await model.startTestTune()
        var p = PhysarumParams(); p.maxSpeed = 5
        model.applyStyle(from: try SettingsFile.serializeStyle(AppSettings(), p), name: "t")
        #expect(model.source == .audio)
        #expect(model.params.maxSpeed == 5)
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
```

(27 is the number of `PhysarumParams` fields after food removal; confirm against `SettingsFileTests`.)

- [ ] **Step 2: Run the tests; they fail to compile** (`serializeStyle`, `StyleValues`, `applyStyle` undefined)
- [ ] **Step 3: Implement the interfaces above**
- [ ] **Step 4: Run all tests; they pass**
- [ ] **Step 5: Commit** — `git commit -m "Add styles: World, Colony and Look settings"`

---

### Task 3: The style library, the current style, Revert and Save

**Files:**
- Create: `LifeXPhysarum/App/StyleLibrary.swift`
- Modify: `LifeXPhysarum/App/SimulationModel.swift`, `LifeXPhysarum/App/AppCommands.swift`, `LifeXPhysarum/UI/InspectorView.swift` (remove the Reset Physarum Parameters button only)
- Test: `LifeXPhysarumTests/StyleLibraryTests.swift` (create); update tests of `resetPhysarumParameters`

**Interfaces:**
- Produces:
  - `struct Style: Identifiable, Equatable { let name: String; let data: Data; let isBuiltIn: Bool; var id: String }` (`id` distinguishes a built-in from a user's style of another name; names are unique across both).
  - `struct StyleLibrary { init(directory: URL) }`
    - `static let defaultStyleName = "Default"`
    - `static var userDirectory: URL` — `URL.applicationSupportDirectory.appending(path: "Styles")`
    - `func styles() -> [Style]` — the built-in Default (made by `SettingsFile.serializeStyle(AppSettings(), PhysarumParams())`, never read from disk), then the user's `*.json` files that parse as settings files, sorted by name without regard to case. A missing directory is an empty list. Files that do not parse are left out.
    - `func fileName(for name: String) -> String?` — trims whitespace; replaces `/` and `:` with `-`; nil if the result is empty, starts with `.`, or equals a built-in name without regard to case.
    - `func hasUserStyle(named: String) -> Bool`
    - `func save(_ data: Data, named name: String) throws -> Style` — creates the directory if needed, writes `<fileName>.json` atomically; throws `StyleLibrary.Failure.invalidName` for a nil file name.
  - `SimulationModel`:
    - `var styleLibrary: StyleLibrary` (`@ObservationIgnored`; defaults to `StyleLibrary(directory: StyleLibrary.userDirectory)`; tests set a temporary directory)
    - `private(set) var styles: [Style]`, `func refreshStyles()`
    - `private(set) var currentStyleName: String?`
    - `var isStyleEdited: Bool` — `StyleValues(settings.value, params.value) != ` the values as they were right after the current style was applied; false when there is no current style.
    - `func applyStyle(_ style: Style)` — applies it, sets `currentStyleName`, records the applied values and the applied data.
    - `func revertStyle()` — re-applies the recorded data (not the file, so it works if the file is gone).
    - `func saveStyle(named: String) throws` — saves the current values, refreshes `styles`, makes it the current style, not edited.
    - Persistence: `"CurrentStyleName"` (String) and `"AppliedStyle"` (Data, a style file) in UserDefaults, written by `saveSettings(to:)` and read by `persistSettings(in:)`. With neither present, the current style is Default and its applied values are the defaults (so a session saved by an earlier build shows "Default" as edited if its values differ).
  - `SimulationModel.resetPhysarumParameters()` and its menu item and button are removed. Its tests are replaced by tests of `revertStyle` and of applying the Default style.
  - `AppCommands`: a `CommandMenu("Style")` with "Save Style…" (posts to the window; see Task 7 for the prompt — until then the item calls `model.requestSaveStyle()` which sets `var isAskingForStyleName = true`), "Revert to “<name>”" (disabled unless edited), "Show Styles in Finder" (`NSWorkspace.shared.activateFileViewerSelecting([directory])`, creating the directory first).

- [ ] **Step 1: Write the failing tests** (`StyleLibraryTests.swift`), each with a fresh directory under `FileManager.default.temporaryDirectory` removed in a `defer`:
  - `listsTheBuiltInDefaultFirstThenTheUsersByName`: save "zebra" and "Apple"; names are `["Default", "Apple", "zebra"]`; only Default `isBuiltIn`.
  - `aMissingFolderListsOnlyTheBuiltIn`.
  - `leavesOutFilesThatAreNotStyles`: write `junk.json` containing `not json` and `.DS_Store`; names are `["Default"]`.
  - `cleansAndRefusesNames`: `fileName(for: " a/b:c ") == "a-b-c"`; `fileName(for: "   ") == nil`; `fileName(for: "default") == nil`; `fileName(for: ".hidden") == nil`; `save(_, named: "  ")` throws `.invalidName`; after `save(_, named: "../up")` the file is inside the directory (name `..-up.json`) and nothing exists in the parent.
  - `theDefaultStyleIsTheDefaults`: applying `styles()[0]` to a model whose values were all changed gives `StyleValues(AppSettings(), PhysarumParams())`, except pool size where unsupported.
  - `tracksTheCurrentStyleAndWhetherItIsEdited`: apply a saved style → `currentStyleName == its name`, `!isStyleEdited`; change `params.lookDistance` → edited; `revertStyle()` → value back, not edited; changing `settings.lifeHz` (not a style value) → not edited.
  - `revertWorksAfterTheFileIsDeleted`.
  - `savingMakesTheStyleCurrent`: `saveStyle(named: "Mine")` → listed, current, not edited; the file's `settings` keys are `SettingsFile.styleSettingKeys`.
  - `theCurrentStyleSurvivesARelaunch`: as `spawnSettingsSurviveARelaunch` in Task 1, for name, edited state and Revert.
  - `aFreshModelIsOnTheDefaultStyleUnedited`.
- [ ] **Step 2: Run; they fail to compile**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run all tests; they pass**
- [ ] **Step 5: Commit** — `git commit -m "Add the style library, Revert and Save"`

---

### Task 4: Every launch starts paused with an R-pentomino

**Files:**
- Modify: `LifeXPhysarum/App/Settings.swift` (`AppSettings.playing` defaults to `false`), `LifeXPhysarum/App/SimulationModel.swift`, `LifeXPhysarum/App/LifeXPhysarumApp.swift`
- Test: `LifeXPhysarumTests/LaunchTests.swift` (create); `CoreTests.hasTheSpecSizesAndDefaults` (`#expect(!s.playing)`)

**Interfaces:**
- Produces: `SimulationModel.prepareLaunch()` — stamps `Pattern.named("rPentomino")` so its bounding box is centered on the board (use the anchor convention of `LifeWorld.place`; read it), with no rotation. Called by `LifeXPhysarumApp` after `persistSettings(in:)`, so the restored board size is in effect. It does not start playing. `playing` is not saved (as today), so every launch is paused.
- Tests that relied on `playing` defaulting to true set it themselves.

- [ ] **Step 1: Write the failing tests**
  - `launchStampsAnRPentominoInTheMiddlePaused`: after `prepareLaunch()`, wait for the board (the way `LifeRunnerTests` waits for an update), then the board has exactly 5 live cells, their bounding box is 3 × 3, its center is within one cell of the board's center, and `model.settings.playing == false`.
  - `launchStampsAtTheRestoredBoardSize`: `setLifeSize(256)` then `prepareLaunch()`: 5 live cells centered on a 256 board.
  - `pressingPlayAfterLaunchReleasesActors` (end-to-end): `prepareLaunch()`, `togglePlaying()`, then call `advance(dtMs: 150)` repeatedly with short sleeps for up to 5 s until the simulation reports live actors (through `readouts.alive` or the sim's counters); expect it does. Before `togglePlaying()`, the same loop for 0.5 s reports none.
  If the model has no way to read the board's live cells for a test, add the smallest read-only accessor to do so.
- [ ] **Step 2: Run; they fail**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run all tests; fix tests that assumed `playing` starts true by setting it; all pass**
- [ ] **Step 5: Commit** — `git commit -m "Launch paused with an R-pentomino"`

---

### Task 5: The drag measurement and the panel container

**Files:**
- Modify: `LifeXPhysarum/App/DebugSnapshot.swift`
- Create: `LifeXPhysarum/UI/PanelContainer.swift`
- Modify: `LifeXPhysarum/UI/InspectorView.swift` (use the container; nothing else)

**Interfaces:**
- Produces:
  - `LXP_DEBUG_SNAPSHOT` steps (document them in the enum's comment):
    - `wiggle` — a 60 Hz main-queue timer that nudges `model.params.directionRandomization` back and forth by 0.01 for as long as the app runs (a simulated slider drag).
    - `hangwatch` — a 60 Hz main-queue timer that records every gap over 40 ms, and when the script's wait ends writes `hangs.txt` to the tmp directory: one line `stalls=<n> worst=<ms> seconds=<s>`, then one line per stall in ms.
  - `struct PanelContainer<Content: View>: View { init(@ViewBuilder content: () -> Content) }` — the scrolling container for a panel's sections.
  - `struct PanelSection<Content: View>: View { init(_ title: String, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) }` — a collapsible titled group of rows inside a `PanelContainer`.

- [ ] **Step 1: Add `wiggle` and `hangwatch`.** Build the optimized Debug app into its own folder:
  `xcodebuild -project LifeXPhysarum.xcodeproj -scheme LifeXPhysarum -configuration Debug -derivedDataPath build/PerfData SWIFT_OPTIMIZATION_LEVEL=-O SWIFT_COMPILATION_MODE=wholemodule build`
- [ ] **Step 2: Measure today's inspector** (the baseline). Back up the preferences (Global Constraints). Run the app binary directly with
  `LXP_DEBUG_SNAPSHOT=huge,audio=radial,wiggle,hangwatch,wait=30` and per-process arguments that open every section (`-section.sensing 1 -section.movement 1 …` for all the `section.*` keys). `kill` it after `hangs.txt` appears in the app container's tmp directory (`~/Library/Containers/<bundle id>/Data/tmp/`). Record the first line. Expect hundreds of ms per stall, as the handoff measured. If the stalls are under 72 ms already, the measurement is not reproducing the problem: stop and report.
- [ ] **Step 3: Build `PanelContainer` / `PanelSection`** and put the inspector's 12 sections in them. Try, in this order, and keep the first that meets all three checks:
  1. `List` with `Section(_:isExpanded:)`, default list style.
  2. `List` with `.listStyle(.sidebar)` and `Section(_:isExpanded:)`.
  3. `List` whose section header is a button row that toggles the binding, with the rows included only when expanded.
  4. `ScrollView { LazyVStack }` with the same header row.
  Checks, with the same run as Step 2 plus `window.png` (the snapshot the script already saves):
  - **Collapsing works:** run once with `-section.movement 0`; in `window.png` the Movement rows are absent and its header shows.
  - **It reads as grouped sections:** in `window.png`, section titles are distinct from rows and rows are legible at 260 pt width.
  - **Drag cost:** `hangs.txt` reports no stall over 72 ms in 30 s with every section open.
- [ ] **Step 4: Record the numbers** (baseline and chosen container) in the commit message body and in a comment at the top of `PanelContainer.swift` that says which container it is and why (the measured cost of a grouped `Form`).
- [ ] **Step 5: Run all tests; they pass**
- [ ] **Step 6: Commit** — `git commit -m "Lay the inspector out lazily; add drag measurement"`

---

### Task 6: The Source panel

**Files:**
- Create: `LifeXPhysarum/UI/SourcePanel.swift`
- Modify: `LifeXPhysarum/UI/PatternSidebar.swift`, `LifeXPhysarum/UI/InspectorView.swift`, `LifeXPhysarum/UI/ContentView.swift`

**Interfaces:**
- Consumes: `PanelContainer`, `PanelSection` (Task 5).
- Produces: `struct SourcePanel: View { init(model: SimulationModel) }`, used as the split view's sidebar column in place of `PatternSidebar`. Rows moved here are deleted from `InspectorView`.

Layout, top to bottom:

1. The source picker, moved from the toolbar with its binding, `.disabled(model.isStartingSource)` and help text, labels with text and icon.
2. Only the active source's content:
   - **Life:** `PanelSection("Board", …)` with Random Fill and Clear Board (the existing buttons), a Step button (`model.step`, help "Advance Life by one generation (→)"), Board Size, Tick Rate, Fill Density. Then `PanelSection("Releasing Actors", …)`. Then the tool and pattern list (today's `PatternSidebar` content with its selection, its `onKeyPress` handlers and `RotationControl`). The control sections sit above the patterns so a long pattern list does not bury them; whether that is one scrolling list or two regions is the builder's choice, provided both the handlers and the selection highlight keep working.
   - **Camera:** `PanelSection("Camera", …)` with today's Camera rows, a `PanelSection("Grid", …)` with the Board Size picker labeled "Grid Size", then Releasing Actors.
   - **Audio:** `PanelSection("Audio", …)` with today's Audio rows (including `AudioLevelMeter` and `TempoStatus`, which move to this file), Grid, then Releasing Actors.
3. **Releasing Actors** (same for every source): the Actors per Birth slider with its title changed to "Actors per Cell" and nothing else changed (`key: "actorsPerBirth"` stays), and Spawn Mode.

Details:
- The Life-only `.disabled(model.source != .life)` wrappers go, since those rows are only shown for Life. `.onAppear(perform: model.refreshCameraDevices)` and `refreshAudioInputs` stay on their sections.
- Open flags: keep `section.camera`, `section.audio`, `section.bridge` (Releasing Actors); add `section.board`, `section.grid` (default open).
- Board Size's help: "Cells per side, and the camera’s and sound’s resolution. Changing it starts an empty board".
- Help texts that say "the Life section’s palette" become "Look’s palette" (Camera Colors, Audio Colors).
- The column keeps its width limits. Remove `.disabled(model.source != .life)` from the column in `ContentView`.

- [ ] **Step 1: Write the failing test** in `FieldTrackedTests.swift`'s model suite, in the style of `makingASliderDoesNotObserveItsField`: `theSourcePanelDoesNotObserveSliderFields` — evaluating `SourcePanel(model:).body` inside `withObservationTracking`, then writing `model.settings.lifeHz` and `model.settings.actorsPerBirth`, does not fire the change handler.
- [ ] **Step 2: Run; it fails to compile**
- [ ] **Step 3: Build the panel by moving the rows**
- [ ] **Step 4: Run all tests; they pass**
- [ ] **Step 5: Look at it.** Build Debug and run with `LXP_DEBUG_SNAPSHOT=wait=3` and again with `LXP_DEBUG_SNAPSHOT=audio=radial,wait=3`; read `window.png` each time. Life shows Board, Releasing Actors and patterns; Audio shows Audio, Grid and Releasing Actors and no patterns. `kill` the app.
- [ ] **Step 6: Commit** — `git commit -m "Add the Source panel"`

---

### Task 7: The Style panel

**Files:**
- Create: `LifeXPhysarum/UI/StylePanel.swift`
- Delete: `LifeXPhysarum/UI/InspectorView.swift` (everything left in it moves)
- Modify: `LifeXPhysarum/UI/ContentView.swift`

**Interfaces:**
- Consumes: `PanelContainer`, `PanelSection`; Task 3's `styles`, `currentStyleName`, `isStyleEdited`, `applyStyle(_:)`, `revertStyle()`, `saveStyle(named:)`, `isAskingForStyleName`, `refreshStyles()`.
- Produces: `struct StylePanel: View { init(model: SimulationModel) }`, shown by `.inspector(isPresented:)` in place of `InspectorView`.

Layout, top to bottom:

1. **Style header** (its own small view, so it alone redraws as values change): a menu button titled with the current style's name, plus " — Edited" when `isStyleEdited`; its items are the styles (built-in, a divider, the user's), a divider, "Revert to “<name>”" (disabled unless edited), "Save Style…", "Show Styles in Finder". Refresh the list when the menu's view appears and when the app becomes active.
2. **Save Style…** sets `isAskingForStyleName`; an alert with a text field (prefilled with the current name unless it is built-in) and Save / Cancel. If the name is a user's style, a second confirmation "Replace “<name>”?". An invalid name shows the model's notice "Choose another name" with the reason.
3. A segmented **World / Colony / Look** picker stored in `@AppStorage("stylePanel.tab")` (default Colony). Only the selected tab's sections are in the view tree (`switch`, not opacity).
4. The tab's `PanelContainer`:
   - **World:** `PanelSection("World")` (flag `section.world`, default open) with Actor Pool, Wrap at Edges, Random Seed; `PanelSection("Fade")` (`section.fade`) with Trail Fade, Blur Center Weight, Blur Every, Fade Every.
   - **Colony:** Sensing, Movement, Deposit & Color, Reproduction & Lifecycle, with their existing flags and rows.
   - **Look:** `PanelSection("Layers")` with Physarum Opacity and the source layer's opacity; `PanelSection("Palette")` (`section.palette`, default open) with Palette, Color Count and the swatch, keeping their disabling rules (`model.source == .camera && colors != .palette`; Color Count disabled for audio); `PanelSection("Relief")`.
- The Clear Trail / Clear Actors buttons in the old World section are dropped here (Task 8 puts Clear in the toolbar). Help texts that say "Clear Trail flattens it" stay true.
- Palette's help: replace "With the camera’s Colors set to Palette…" wording only where it names a section that has moved.

- [ ] **Step 1: Write the failing test** `theStylePanelDoesNotObserveSliderFields`, as in Task 6, writing `model.params.lookDistance` and `model.settings.relief`.
- [ ] **Step 2: Run; it fails to compile**
- [ ] **Step 3: Build the panel by moving the rows; delete `InspectorView.swift`**
- [ ] **Step 4: Run all tests; they pass**
- [ ] **Step 5: Look at it.** Run with `LXP_DEBUG_SNAPSHOT=wait=3` three times with `-stylePanel.tab World`, `Colony`, `Look`; read `window.png`. Every control from the handoff's inventory (minus food, minus Clear buttons, minus Reset) is in exactly one place across Tasks 6 and 7: check with
  `grep -c "ParameterSlider(\|Picker(\|Toggle(" ` on the files before (from `git show`) and after, and account for any difference.
- [ ] **Step 6: Commit** — `git commit -m "Add the Style panel"`

---

### Task 8: Toolbar, Clear, menus

**Files:**
- Modify: `LifeXPhysarum/UI/ContentView.swift`, `LifeXPhysarum/App/AppCommands.swift`, `LifeXPhysarum/App/SimulationModel.swift`, `LifeXPhysarum/UI/FieldView.swift`
- Test: `LifeXPhysarumTests/SimulationTests.swift` or the model suite

**Interfaces:**
- Produces: `SimulationModel.clearActorsAndTrail()` (calls `clearActors()` then `clearTrail()`); `FieldView`'s `X` uses it.

Toolbar:
- Navigation side: Play/Pause (unchanged help). The sidebar toggle is the split view's own.
- Primary side: **Clear** — a `Menu` with `primaryAction: model.clearActorsAndTrail`, label "Clear" with `systemImage: "trash"`, items "Clear Actors" and "Clear Trail", help "Clear the actors and the trail (⇧X). Hold for each on its own". **Snapshot** — `systemImage: "camera"`, runs `exportImagesWithPanel()`, help "Save the picture as images (⇧⌘E)". **Record** — unchanged. **Style panel toggle** — the existing inspector button, help "Hide the Style panel (⌥⌘I)" / "Show the Style panel (⌥⌘I)".
- Removed from the toolbar: the Seed From picker (Task 6), Step, Random Fill, Clear Board.

Menus:
- Simulation: add "Clear Actors and Trail" above Clear Trail; Reset Physarum Parameters is already gone (Task 3).
- View: "Show/Hide Inspector" becomes "Show/Hide Style Panel"; the sidebar item becomes "Show/Hide Source Panel".
- File: Open Settings…, Save Settings…, Export Images…, Record, Render stay.

- [ ] **Step 1: Write the failing test** `clearActorsAndTrailClearsBoth`: step a sim with spawns until the trail has a non-black pixel and actors are alive, call `clearActorsAndTrail()`, expect no live actors and a black trail (use the model if a test already drives it, otherwise assert on the two existing clears being called through their effects).
- [ ] **Step 2: Run; it fails to compile**
- [ ] **Step 3: Implement the toolbar, menus and helper**
- [ ] **Step 4: Run all tests; they pass**
- [ ] **Step 5: Look at it:** `LXP_DEBUG_SNAPSHOT=wait=3`, read `window.png`: the toolbar shows Play, Clear, Snapshot, Record, Style panel toggle.
- [ ] **Step 6: Commit** — `git commit -m "Put Clear and Snapshot in the toolbar"`

---

### Task 9: Words, and the acceptance measurement

**Files:**
- Modify: `README.md` ("Using it", the shortcuts table, "How it's built" `UI/` row), `LifeXPhysarum/UI/HelpView.swift`, `LifeXPhysarum/App/DebugSnapshot.swift` (the `inspector-closed` step's name in the comment if it is described there)

- [ ] **Step 1: Rewrite README "Using it" and the Help window** around the model's words: Source (left panel: Life, Camera, Audio; Releasing Actors), World, Colony, Look, Style (what it holds, Save, Revert, where styles live, that a style never changes the source), Output (Snapshot, Record, Render Movie from Audio File), Clear, and that the app opens paused with an R-pentomino. Keep every fact that is still true; remove "Inspector: every setting, in collapsible sections". Update the shortcuts table (no Reset; ⌥⌘I toggles the Style panel).
- [ ] **Step 2: Run all tests; they pass.** Build Release: `** BUILD SUCCEEDED **`.
- [ ] **Step 3: Acceptance measurement.** As Task 5 Step 2, with `-stylePanel.tab Colony` and all four Colony sections open, 30 s. Expected: no stall over 72 ms. Repeat with the Source panel showing Audio (it is, under `audio=radial`) — already covered by the same run. Record the `hangs.txt` first line in the commit message body.
- [ ] **Step 4: Restore the user's preferences** if any launched app wrote to them: compare `defaults export com.moishelettvin.LifeXPhysarum -` with `build/prefs-backup.plist`; if they differ, `defaults import` the backup.
- [ ] **Step 5: Commit** — `git commit -m "Describe the pipeline in the README and help"`
