# Remove food: design

Date: 2026-12-19. First step of the order of work in
`2026-12-19-pipeline-window-design.md`.

Lines marked **(call)** were decided by the design's author, not by the
user.

## Intent

Food was a hack to make up for problems that have since been fixed, and
it is not useful (the user's words). It also complicates the model the
app is about to be organized around: with food, a source both releases
actors and leaves food; without it, a source only releases actors.

Remove food entirely: from the simulation, the controls, the views and
the files.

## What changes

- **Simulation.** Actors no longer sense food and no longer die of
  exhaustion on it. There is no food texture, no food seeding pass and no
  food fade pass. The step takes spawns only.
- **Sources.** Life, Camera and Audio stop turning deaths (dead cells,
  stopped motion, cells gone dark) into food. Code that existed only to
  feed food is removed; death detection that something else uses stays.
- **Parameters.** `foodPerDeath`, `foodExhaustion`, `foodSensitivity`,
  `foodFadeDecrement`, `foodFadeInterval` and the `foodView` setting are
  removed, with their fields in the shader structs.
- **UI.** Removed: the Food section, the Food Fade and Food Fade Every
  rows, the toolbar's Trail/Food switch, the View menu's Show Trail and
  Show Food (⌘1 / ⌘2), the T key, Clear Food (button and menu item), and
  the `food` option of `LXP_DEBUG_SNAPSHOT`.
- **Settings files.** The five food keys are no longer written. On load
  they are ignored without a warning, so older files and the web
  version's files still open cleanly; other unknown keys still warn.
  **(call)**
- **Words.** README, `HelpView.swift`, help text and comments stop
  mentioning food. Comments that describe food are now false, so they are
  changed or removed.

## What does not change

- Trail, actors, reproduction, relief, the three sources' spawning, movie
  recording, rendering from an audio file, and image export (which never
  included food).
- The settings file version stays 1.

## Consequences to know about

- **The picture changes.** Food is on by default today (`foodSensitivity`
  0.1, `foodPerDeath` 0.5), so existing settings will look somewhat
  different with it gone. Accepted as part of removing it.
- **Web version.** Files saved by this app will lack the food keys. The
  web version is not on this machine, so whether it accepts such files
  was not checked; the native parser treats missing keys as "keep the
  current value". **(call: accept this; the web version can be checked
  separately)**

## Approaches

- **Remove it (chosen).** One sensible way; the user asked for food to be
  ditched entirely.
- **Hide the controls and leave the engine.** Rejected: food would keep
  affecting the simulation with nothing on screen to explain it.
- **Leave the engine and pin the values to zero.** Rejected: dead code in
  the shaders, the step and three sources, for no benefit.

## Tests

TDD, with unit, integration and end-to-end coverage:

- Settings files: a file with food keys loads with no warnings and the
  other values applied; a saved file has no food keys.
- GPU passes and the full step still pass with food removed; tests that
  only exercised food are removed, and tests that used food incidentally
  are rewritten without it.
- The sources' tests (Life runner, camera, audio) still pass with no food
  output.
- The end-to-end movie recording and audio-file render tests still pass.

## Left to the builder

- The order of removal, and how the shader structs are repacked.
- Which death-detection code is still used and so stays.
- The colony scores spec (`2026-11-15-colony-scores-design.md`) mentions
  food as a non-goal; leave it as a record of that design.
