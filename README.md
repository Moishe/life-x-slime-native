# Physarum Machine (native)

A native macOS port of [`life-x-slime`](../life-x-slime): a Conway's Life board whose
organisms seed an HSV-affinity Physarum (slime mold) simulation. SwiftUI interface,
Metal compute, no web view.

Requires macOS 26 and Xcode 26 (with the Metal Toolchain component).

## Build and run

Open `LifeXPhysarum.xcodeproj` and press ⌘R. The scheme runs the Release
configuration, so the simulation is fast; tests (⌘U) build Debug.

From the command line:

```sh
xcodebuild -project LifeXPhysarum.xcodeproj -scheme LifeXPhysarum -derivedDataPath build/DerivedData test
xcodebuild -project LifeXPhysarum.xcodeproj -scheme LifeXPhysarum -configuration Release -derivedDataPath build/DerivedData build
open build/DerivedData/Build/Products/Release/Physarum\ Machine.app
```

The project uses Xcode 26 synchronized folders: new files under `LifeXPhysarum/` or
`LifeXPhysarumTests/` are picked up automatically.

## Using it

The window is a pipeline, left to right: a **source** releases actors into the **world**,
where a **colony** of them lives; the **look** is how the world is drawn; the **output** is
the picture on screen, a still or a movie.

```
SOURCE  ──releases actors into──▶  WORLD  ──▶  LOOK  ──▶  OUTPUT
                                   └─ Colony
```

It looks like a 1960s bench instrument: a screen between two rails of knobs and lamps. The
app opens paused, with an R-pentomino in the middle of the Life board. Press Run.

- **Knobs:** drag up or right to raise a value, down or left to lower it, with Shift for fine
  turns. Click the number to type one; double-click (or right-click) to go back to the default.
  Hover for what a knob does and its name in settings files.
- **Source** (left; ⌃⌘S hides it): what releases actors: Life, the camera or audio, one at a
  time. The fourth key is the board size, the camera or the sound input. **Release** is how many
  actors each lit cell releases; each source remembers its own. **Source adjustments** has every
  setting the source has, including Spawn Mode (Burst: a tick's actors all arrive on the next
  step; Trickle: they're spread out until the next tick).
- **Life:** Fill, Empty, Step and Tempo. The lit dial shows what a click on the screen does;
  click it to pick Paint Cells (click toggles a cell, drag paints) or a pattern to stamp. **R**
  rotates the pattern 90°. The board's size is also the camera's and the sound's resolution, so
  their adjustments show it as Grid Size.
- **Camera:** choose Camera and motion in front of the camera
  releases actors in the scene's colors (Vivid, its hues at full strength; True; or Palette,
  the nearest color in the palette).
  With Spawn From set to Edges, the image's edges release actors
  instead, every frame, so a still scene keeps spawning.
  Mirror flips the image, and Threshold sets how much motion or how sharp an edge it takes.
  Frames are processed on the Mac and never saved, except in
  movies you record.
- **Audio:** choose Audio and sound is drawn on the field; every lit cell
  releases actors in the palette's colors (by pitch or loudness).
  Styles: **Waveform** (an oscilloscope trace), **Ring** (the trace around
  a circle), **Spectrum** (loudness by pitch, low notes on the left) and **Radial** (pitch as
  distance from the center, or with Distance set to Loudness, loudness, swept around like radar
  once a bar at the Sweep Tempo, with the left and right channels on two arms half a turn
  apart, each drawn over the other's last pass; 0 BPM draws whole rings, the left channel on
  the left half and the right on the right, and Auto Tempo listens for the beat and sets the
  tempo itself). Mono inputs draw the same on both. The Input
  menu lists input devices (microphones, interfaces, virtual devices such as
  [BlackHole](https://github.com/ExistentialAudio/BlackHole) or Loopback), **System Audio**
  (everything the Mac plays) and apps that have played sound, such as Music or Live. System
  and app sound come from Core Audio process taps, so nothing needs installing and the sound
  keeps playing; the first time, macOS asks for System Audio Recording permission. Auto
  Gain, Gain and Threshold set how much sound it takes to light cells, and for Spectrum and
  Radial, Range lights only the bands within that many decibels of the loudest. Debug builds can
  seed from a generated tune, its bass panned left and chords right: `LXP_DEBUG_SNAPSHOT=audio=radial`.
- **Style** (right; ⌥⌘I hides it): the settings that change the picture most are knobs.
  - **Colony:** Reach and View (how far ahead and to the sides actors look), Speed, Breeding,
    Lifespan and Wander.
  - **Picture:** Persistence (how long the trail lasts), Focus (how sharp it stays), Intensity,
    Relief, Source Mix and Colors, with the palette under them.
  - **Fine adjustments:** the rest: steering, children and death, the relief's light, and the
    world (Actor Pool, Wrap at Edges, Random Seed).
  - Speed, Persistence and Focus each set two parameters in settings files: `minSpeed` and
    `maxSpeed`, `fadeDecrement` and `fadeInterval`, `blurMultiplier` and `blurInterval`. Hue
    lock and `speedVariance` have no control but still load from files; Fine adjustments can
    turn a loaded hue lock off.
- **Styles:** a style is every setting on the right, saved and loaded as one thing. It
  never holds the source, so choosing a style leaves the source, its settings and the board
  as they are, and you can try a different source under the same style. The key at the top
  right lists the built-in Default style and yours, and shows the current
  style's name with "Edited" once a value has changed. **Revert** goes back to the style as it
  was applied; **Save Style…** names and saves the current values (saving over one of your
  own asks first). Your styles are files in a Styles folder, which **Show Styles in Finder**
  opens; rename and delete them there. A style file is a settings file with only the style's
  keys.
- **Relief:** shades the Physarum layer as terrain. Actors pile up a height
  field wherever they travel, and the trail is lit from the side: Relief sets how strongly,
  Height how tall the piles look, Light Angle and Light Elevation where the light is, and
  Height Gain and Height Decay how fast piles grow and settle. Clear Trail flattens it.
- **Palettes:** the palette strip and Colors choose the organisms' colors (and
  so their actors') from the web version's palettes: Rainbow, Fairy Floss, Six
  Stripes, Dracula, Solarized, Nord, Synthwave, Sunset and Arcade. They change live.
- **Output:** Run; **Clear** (the actors and the trail together; hold it to clear each on its
  own); **Still** (Export Images) and **Record**. File → Render Movie from Audio File renders a
  movie of a sound file, with its sound. None of them include the screen's graticule, which
  View → Screen Graticule turns off.
- **Under the screen:** frame rate, Physarum steps per second, live actors, organisms, and
  actors added per second by the source and by reproduction.

| Action | Shortcut |
| --- | --- |
| Play / pause | Space (in the field) or ⌘P |
| Seed from Life / camera / audio | ⌥⌘1 / ⌥⌘2 / ⌥⌘3 |
| Step one generation | → (in the field) or ⌘↩ |
| Rotate pattern | R (in the field) or ⌘R |
| Clear actors / trail / both | X / C / ⇧X (in the field) |
| Random fill / clear board | ⇧⌘F / ⇧⌘⌫ |
| Open / save settings | ⌘O / ⌘S |
| Export images | ⇧⌘E |
| Record movie / stop | ⇧⌘R |
| Render movie from audio file / stop | ⌥⌘R |
| Show or hide the Source panel | ⌃⌘S |
| Show or hide the Style panel | ⌥⌘I |
| Show or hide the screen graticule | ⌥⌘G |

Settings files are the web version's JSON format, so presets move between the two. The
app also remembers your settings between sessions. Help → Physarum Machine Help has a summary
and the shortcuts. Space and R also work in the pattern list, right after choosing a pattern.
Export Images writes the Life layer, the trail and the mix as 2048×2048 PNGs into a new
folder. Movies are 2048×2048 H.264 at 30 fps (one frame per Physarum step), written
straight to disk; HEVC or 1024×1024 is used if this Mac can't encode that.

## How it's built

| Folder | What's there |
| --- | --- |
| `Core/` | Seedable RNG (bit-identical to the web's mulberry32) and the CPU color math |
| `Life/` | Life engine, organism tracker, palettes, patterns, `LifeWorld`, and `LifeRunner`, which runs Life on its own queue |
| `Bridge/` | Births → actors, and the burst/trickle spawn scheduler |
| `Camera/` | AVFoundation capture and frame-to-frame motion detection for Camera mode |
| `Physarum/` | `PhysarumPasses` (each GPU pass) and `PhysarumSim` (one step, three frames in flight) |
| `Shaders/` | Metal kernels; `ShaderTypes.h` is shared with Swift through the bridging header |
| `Render/` | The compositor and snapshots |
| `Record/` | AVFoundation movie recorder, PNG export |
| `UI/`, `App/` | SwiftUI views (the instrument panel in `UI/Panel/`, the field, the adjustment popovers), menus, the `SimulationModel`, settings, settings files and styles |

The simulation follows the web version's spec
(`life-x-slime/docs/superpowers/specs/2026-10-03-life-x-physarum-design.md`), including its
fixes to Particles. Differences:

- **Deposit is a compute pass.** Rasterizing a million scattered 1-px points is ~9× slower
  on Apple's tile-based GPUs. Where several actors land on one pixel, which one wins is
  unspecified (it was the highest slot before); either way, one overwrites the rest.
- **Life runs off the main thread,** so big boards don't stall drawing. While recording,
  each tick finishes before the step it feeds, as before.
- **Paint drag:** dragging in paint mode paints the state the first click produced, along
  a continuous line.
- **Births are shuffled before spawning.** Births come in row order; when more are born than
  can be spawned (big boards), the web version keeps the last ones, so actors only appear
  along the bottom edge. Shuffling makes whatever is kept a uniform sample of the board.
- **The trail fades on its own interval** (`fadeInterval`, Fade Every), not only on blur
  steps, so it can fade more slowly than the 8-bit trail's smallest step allows. Settings
  files without it (the web version's) fade on the blur interval, as before.
- **Camera mode is native only.** The web version has no camera, so camera options are
  remembered by the app but not written to settings files.
- **Slow ticks are skipped,** not queued: a board that takes longer than the tick interval
  runs as fast as it can rather than falling further behind.

## Tests

Swift Testing, hosted in the app so the GPU tests can use its shaders. The unit and GPU
integration tests are ported from the web version (Life, tracker, palette, spawner,
settings files, every Metal pass, the full step, the compositor), plus a Metal-vs-Swift
color check, the Life runner, and an end-to-end movie recording.

In Debug builds, `LXP_DEBUG_SNAPSHOT` (see `App/DebugSnapshot.swift`) scripts a scene and
saves the window, the field and the readouts into the app container's `tmp` folder.
