# Remove Food Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove the food feature from the simulation, the controls, the views and the settings files.

**Architecture:** Food is removed from the outside in so the project compiles and its tests pass after every task: first the controls and views that show food, then the engine (shaders, passes, the step, parameters, settings files), then the sources' food output, then the words.

**Tech Stack:** Swift 6, SwiftUI, Metal, Swift Testing, Xcode 26 (macOS 26).

**Spec:** `docs/superpowers/specs/2026-12-19-remove-food-design.md`

## Global Constraints

- Run the tests with:
  `xcodebuild -project LifeXPhysarum.xcodeproj -scheme LifeXPhysarum -derivedDataPath build/DerivedData test 2>&1 | tail -30`
  Passing means `** TEST SUCCEEDED **` and a line `Test run with N tests in M suites passed`. The baseline before this plan is 273 tests in 46 suites. Build warnings introduced by a task count as failures: check with `... test 2>&1 | grep -E "warning:|error:"` and compare against the baseline (run it once before Task 1 and keep the output).
- Smallest reasonable change. Match the surrounding style. Change nothing unrelated to food.
- Never remove a comment unless it is false. A comment that describes food is false once food is gone: reword it to describe what remains, or remove it if nothing remains.
- Comments are evergreen: describe the code as it is, never "no longer", "removed", "used to".
- No mocks. Tests use the real GPU passes, as the existing tests do.
- The settings file version stays 1.
- Do not commit `LifeXPhysarum.xcodeproj/project.xcworkspace/`, `.superpowers/` or `docs/superpowers/handoffs/`.
- Commit messages are under 10 words and end with the line
  `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Xcode synchronized folders pick up new and deleted files under `LifeXPhysarum/` and `LifeXPhysarumTests/`; do not edit `project.pbxproj`.

## Review Focus

- An older settings file, or one from the web version, that has the five food keys: it loads with every other value applied and **no warning**. (Task 2 test.)
- The last session's settings in UserDefaults were saved with food keys by the previous build: launching must not show a notice. Same code path as above; the Task 2 test pins it.
- A settings file with a food key of the wrong type (`"foodPerDeath": "x"`): still no warning, since the key is ignored whatever it holds. (Task 2 test.)
- A settings file with some other unknown key still warns `Ignored unknown setting "…"`. (Existing test; must still pass.)
- Pressing T, ⌘1 or ⌘2 in the field does nothing harmful: T is unbound, and ⌘1 / ⌘2 are free. No test; check by reading `FieldView.swift` and `AppCommands.swift` after Task 1.

---

### Task 1: Remove the food view and food controls

**Files:**
- Modify: `LifeXPhysarum/App/Settings.swift` (remove `AppSettings.foodView`)
- Modify: `LifeXPhysarum/App/SimulationModel.swift` (`displayedField`, `clearFood()`, comment at "The field the view shows", the comment on `encodeDisplay`)
- Modify: `LifeXPhysarum/UI/ContentView.swift` (the "Show" Trail/Food picker toolbar item)
- Modify: `LifeXPhysarum/UI/FieldView.swift` (the `"t"` key case)
- Modify: `LifeXPhysarum/App/AppCommands.swift` (Show Trail, Show Food, the divider that only separated them, Clear Food)
- Modify: `LifeXPhysarum/App/DebugSnapshot.swift` (the `food` option and its mention in the doc comment)
- Modify: `LifeXPhysarum/UI/InspectorView.swift` (the Layers section's Trail/Food picker if present, the Food section and its `foodOpen` flag, the Food Fade and Food Fade Every rows in Fade, the Clear Food button, "Food" in the Reset button's help text)
- Modify: `LifeXPhysarum/App/SettingsFile.swift` (the comment "except moment-to-moment state (playing, food view)")
- Test: `LifeXPhysarumTests/CoreTests.swift`, `LifeXPhysarumTests/SettingsFileTests.swift`

**Interfaces:**
- Produces: `SimulationModel.displayedField` always returns `sim.trail`. `AppSettings` has no `foodView`. `SimulationModel.clearFood()` no longer exists; `PhysarumSim.clearFood()` and `foodTexture` still exist until Task 2.
- Also in this task: `InspectorView`'s On Death help text says "dies of old age, exhaustion or leaving the field"; leave it until Task 2, where exhaustion is removed.

- [ ] **Step 1: Update the tests that mention `foodView`**

In `CoreTests.swift` (`hasTheSpecSizesAndDefaults`), change `#expect(s.playing && !s.foodView)` to `#expect(s.playing)`. In `SettingsFileTests.swift` (`serializesVersionedJSONWithoutMomentToMomentState`), remove the line `s.foodView = true` and any assertion that `foodView` is absent from the JSON.

- [ ] **Step 2: Run the tests; they must still pass (273)**

- [ ] **Step 3: Remove `foodView` and every food control listed under Files**

`SimulationModel.renderMovie` calls `clearFood()`; change that call to `sim.clearFood()` for now. Keep `displayedField` as a property (callers use it).

- [ ] **Step 4: Build and run the tests**

Expected: `** TEST SUCCEEDED **`, 273 tests, no new warnings.

- [ ] **Step 5: Check nothing in the UI refers to the food view**

Run: `grep -rn -i "foodView\|Show Food\|Clear Food\|foodOpen" LifeXPhysarum LifeXPhysarumTests`
Expected: no output.

- [ ] **Step 6: Commit**

```bash
git add LifeXPhysarum LifeXPhysarumTests
git commit -m "Remove the food view and food controls"
```

---

### Task 2: Remove food from the engine, the sources' output and settings files

Everything typed `FoodSeed` goes in this one task, because the type cannot be removed while anything still uses it.

**Files:**
- Modify: `LifeXPhysarum/App/Settings.swift`
  - `PhysarumParams`: remove `foodPerDeath`, `foodExhaustion`, `foodSensitivity`, `foodFadeDecrement`, `foodFadeInterval`.
  - `SimParams.init`: remove the two food arguments and `pad1`, `pad2`.
- Modify: `LifeXPhysarum/App/SettingsFile.swift`: remove the five food fields from `physarumFields`; add the ignored keys (below).
- Modify: `LifeXPhysarum/Shaders/ShaderTypes.h`: `SimParams` loses `foodSensitivity`, `foodExhaustion`, `pad1`, `pad2` (28 32-bit words, 112 bytes); remove `FoodParams` and `FoodSeed`.
- Modify: `LifeXPhysarum/Shaders/Agent.metal`: remove the `food` texture from `AGENT_ARGS`, `AGENT_PASS` and `agent_step`; in `sense` the score is `dist`; in `step_actor` an actor dies when `a.age > a.life || outOfBounds`.
- Modify: `LifeXPhysarum/Shaders/Field.metal`: remove `SeedOut`, `food_seed_vertex`, `food_seed_fragment`, `fullscreen_vertex`, `food_fade_fragment`.
- Modify: `LifeXPhysarum/Shaders/Common.h`: remove `field_to_clip` (its only user was `food_seed_vertex`). Keep `fullscreen_corner` (`Composite.metal` uses it).
- Modify: `LifeXPhysarum/Physarum/PhysarumPasses.swift`: remove the two food pipelines, `encodeFood`, and the helpers only they used (`MTLRenderPassDescriptor.loading`, `setBlend`); `encodeAgents` loses `food:`. Keep `MetalContext.renderPipeline` and `function` (`Compositor` uses them).
- Modify: `LifeXPhysarum/Physarum/PhysarumSim.swift`: remove `foodTexture`, `clearFood()`, `maxFoodSeedsPerStep`, `StepError.tooManyFoodSeeds`, `Frame.seeds`, and `cellSize`, `setCellSize(_:)` and the `cellSize:` init parameter (only food read them); `step` loses `seeds:`; the class comment's pass order drops "seed and fade the food".
- Modify: `LifeXPhysarum/App/SimulationModel.swift`: remove `pendingSeeds` and everything that fills or drains it, `sim.clearFood()` in `renderMovie`, the `cellSize:` argument to `PhysarumSim(...)` and the `sim.setCellSize` call in `setLifeSize`; reword every comment that mentions food (the ones at "One Life generation", "Takes in a change to the Life board", "Starts an empty board at the new size", "Takes in a processed camera frame", "Takes in a processed moment of sound").
- Modify: `LifeXPhysarum/Life/LifeRunner.swift`, `LifeXPhysarum/Camera/CameraProcessor.swift`, `LifeXPhysarum/Audio/AudioProcessor.swift`: remove the `seeds` field of each update struct and the line that sets it (`update.seeds = deathsToFoodSeeds(...)`). The `deaths` values that fed those lines become unused locals in this task only if the compiler does not warn; if it warns, remove the local too (Task 3 removes the rest).
- Modify: `LifeXPhysarum/Bridge/Spawner.swift`: remove both `deathsToFoodSeeds` overloads.
- Modify: `LifeXPhysarum/UI/InspectorView.swift`: the On Death help becomes "What happens to an actor that dies of old age or leaving the field (always_spawn_from_parent)"; Board Size's help drops "and clears the food map".
- Test: `SettingsFileTests.swift`, `PassTests.swift`, `SimulationTests.swift`, `CoreTests.swift`, `AudioTests.swift`, `CameraTests.swift`, `LifeRunnerTests.swift`

**Interfaces:**
- Consumes: Task 1's `displayedField`.
- Produces:
  - `PhysarumSim.init(context:width:height:poolSize:)`
  - `PhysarumSim.step<Spawns: Collection<Actor>>(spawns: Spawns) throws(StepError)`
  - `PhysarumPasses.encodeAgents(_:params:actors:children:counters:density:trail:)`
  - `LifeRunner.Update`, `CameraUpdate`, `AudioUpdate` have no `seeds`.
  - `SettingsFile.readSection(_:fields:ignoring:warnings:)` where `ignoring: Set<String>` is the food keys for the `physarum` section and empty for `settings` (so a food key under `"settings"` still warns).

- [ ] **Step 1: Write the failing settings-file tests** in `SettingsFileTests.swift`

```swift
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
```

- [ ] **Step 2: Run the tests; `ignoresFoodKeysWithoutWarning` and `savedFilesHaveNoFoodKeys` fail**

- [ ] **Step 3: Make the changes listed under Files**

- [ ] **Step 4: Update the tests**
  - `SettingsFileTests.swift`: the count `physarum.count == 32` becomes 27; in `readsAFileSavedByTheWebVersion` the JSON keeps its food keys, `loaded.physarumKeys.count == 28` becomes 23, and it expects no warnings.
  - `CoreTests.swift`: `SimParams` stride 128 becomes 112; remove the `FoodSeed` stride expectation and `makesOneFoodSeedPerDeathInTheOrganismColor`.
  - `PassTests.swift`: remove `diesOfExhaustionOnlyWhenFoodAlphaReachesTheThreshold`, `neverDiesOfExhaustionWhenTheThresholdIs0`, `prefersFoodOfItsOwnHue` and the whole `FoodTests` suite; drop `food:` from `runAgent` and the two food lines from the baseline params; the baseline's comment becomes "no randomness in turning, no reproduction".
  - `SimulationTests.swift`: in `makeSim` remove the `foodExhaustion` and `foodFadeDecrement` lines and the `cellSize:` argument; remove `redSeed`, `appliesDeathFoodSeedsToTheFoodTexture`, `setCellSizeMakesFoodCoverTheSmallerBlockAndRaisesTheSeedLimit`, `setCellSizeClearsTheFoodMap`, `fadesFoodOnlyEveryFoodFadeIntervalSteps`; rename `clearTrailAndClearFoodBlankTheirTextures` to `clearTrailBlanksTheTrail`, keeping its trail assertions; drop `seeds:` from every `step` call and `cellSize:` from every `PhysarumSim(` call.
  - `AudioTests.swift`: remove `cellsThatGoDarkLeaveFoodOnce`; remove the `.seeds` expectations in `litCellsReleaseActorsEveryFrame` and `skippingThePictureSpawnsTheSameAndRedrawsFromClear`, keeping their spawn and image expectations.
  - `CameraTests.swift`: rename `turnsMotionIntoActorsAndFoodAndPassesTheImageOn` to `turnsMotionIntoActorsAndPassesTheImageOn` and remove its `.seeds` expectations.
  - `LifeRunnerTests.swift`: rename `ticksOffTheMainThreadAndDeliversSpawnsAndFood` to `ticksOffTheMainThreadAndDeliversSpawns`; remove every `.seeds` expectation.

- [ ] **Step 5: Build and run the tests**

Expected: `** TEST SUCCEEDED **`, no new warnings.

- [ ] **Step 6: Check the engine is clean**

Run: `grep -rn -i "food" LifeXPhysarum/Shaders LifeXPhysarum/Physarum LifeXPhysarum/App LifeXPhysarum/Bridge`
Expected: only `SettingsFile.swift`'s ignored keys and their comment.
Run: `grep -rn "FoodSeed\|\.seeds\|deathsToFoodSeeds" LifeXPhysarum LifeXPhysarumTests`
Expected: no output.

- [ ] **Step 7: Commit**

```bash
git add LifeXPhysarum LifeXPhysarumTests
git commit -m "Remove food from the engine and settings files"
```

---

### Task 3: Remove death detection

Deaths existed only to leave food. Births fire every frame in all three sources and never consult the state below, so births, `movingCells` and `litCells` must come out exactly as before.

**Files:**
- Modify: `LifeXPhysarum/Camera/MotionDetector.swift`
  - The result struct: remove `deaths` and its comment; reword the struct's and the detector's comments ("births and deaths") to births only.
  - `MotionDetector`: remove `moving` and its comment. Keep `luma`, `size`, `reset()`.
  - `EdgeDetector`: remove `edges`, `size` and `reset()` (they exist only for deaths) and reword its comment ("it dies, leaving food…").
- Modify: `LifeXPhysarum/Camera/CameraProcessor.swift`: remove the `edgeDetector.reset()` call and reword the comment above it; reword "actors and food".
- Modify: `LifeXPhysarum/Camera/CameraSource.swift`, `LifeXPhysarum/Audio/AudioSource.swift`: comments ("actors and food").
- Modify: `LifeXPhysarum/Audio/AudioProcessor.swift`: remove `lit`, `litIndices` (the processor's own stored copies used to find cells that went dark) and the `deaths` array; reword the comments that mention food. **Keep** `let nowLit = canvas.litIndices.sorted()` feeding `births` in that order: `birthsToActors` shuffles with the seeded RNG, so birth order decides which actors spawn.
- Modify: `LifeXPhysarum/Life/LifeEngine.swift`: remove `TickResult.deaths` and the code that collects it.
- Modify: `LifeXPhysarum/Life/LifeWorld.swift`: remove `WorldTick.deaths`, the line that maps it and its comment. The tracker's `events.died` is a different thing and stays.
- Modify: `LifeXPhysarum/Life/LifeRunner.swift`: the `Update` comment ("actors to spawn and food to seed").
- Modify: `LifeXPhysarum/Bridge/Spawner.swift`: `SeedCell`'s comment becomes "A cell that releases actors, in its color."
- Test: `LifeXPhysarumTests/CameraTests.swift`, `LifeTests.swift`, `AudioTests.swift`

**Interfaces:**
- Consumes: Task 2's seed-free updates.
- Produces: `TickResult` and `WorldTick` carry births (and `events`) only; the detectors' result carries births (and the moving-cell count) only.

- [ ] **Step 1: Update the tests first**
  - `CameraTests.swift`: remove every `deaths` assertion; where a test asserted only deaths, remove the test; where a test's name mentions deaths or food, rename it to what it still asserts.
  - `LifeTests.swift`: remove the `deaths` assertions; rename `colorsBirthsByTheirOrganismAndDeathsByTheOrganismTheyLeft` to `colorsBirthsByTheirOrganism` and `editsRetrackImmediatelyWithoutBirthsOrDeaths` to `editsRetrackImmediatelyWithoutBirths`.
  - Before changing any source code, record the spawn output these tests assert (they already do): the remaining assertions on births, actor counts and images are the proof that births did not change.

- [ ] **Step 2: Remove the code listed under Files**

- [ ] **Step 3: Build and run the tests**

Expected: `** TEST SUCCEEDED **`, no new warnings (in particular no "never read" or "never used").

- [ ] **Step 4: Check**

Run: `grep -rn -i -E "deaths|exhaust" LifeXPhysarum LifeXPhysarumTests`
Expected: no output, except uses of the tracker's `died` events if the pattern happens to match them.

- [ ] **Step 5: Commit**

```bash
git add LifeXPhysarum LifeXPhysarumTests
git commit -m "Remove death detection that only fed food"
```

---

### Task 4: Remove food from the words

**Files:**
- Modify: `README.md` (toolbar line, Camera and Audio paragraphs, the shortcuts table's "Show trail / food" row, the `Bridge/` row in "How it's built", the "Sensing skips empty food" difference, anything else the grep finds)
- Modify: `LifeXPhysarum/UI/HelpView.swift` (the shortcut row, the summary sentence, the Camera and Audio bullets)
- Modify: `LifeXPhysarum/UI/InspectorView.swift` help texts that mention food (Palette, the audio Style picker)
- Modify: any remaining help text or comment found by the grep below

- [ ] **Step 1: Find what is left**

Run: `grep -rn -i -E "food|deaths|exhaust" README.md LifeXPhysarum LifeXPhysarumTests CameraExtension Shared`

- [ ] **Step 2: Rewrite each mention** so the sentence describes what the app does now. In the README's "Differences" list, remove the "Sensing skips empty food" item. Keep `docs/superpowers/specs/*` as they are.

- [ ] **Step 3: Run the grep again**

Expected: only `LifeXPhysarum/App/SettingsFile.swift` (ignored keys) and `LifeXPhysarumTests/SettingsFileTests.swift` (the tests that load files with food keys).

- [ ] **Step 4: Build and run the tests**

Expected: `** TEST SUCCEEDED **`, no new warnings.

- [ ] **Step 5: Build Release**

Run: `xcodebuild -project LifeXPhysarum.xcodeproj -scheme LifeXPhysarum -configuration Release -derivedDataPath build/DerivedData build 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 6: Commit**

```bash
git add README.md LifeXPhysarum LifeXPhysarumTests
git commit -m "Remove food from the README and help"
```
