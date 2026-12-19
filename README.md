# Life × Physarum (native)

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
open build/DerivedData/Build/Products/Release/LifeXPhysarum.app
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

The app opens paused, with an R-pentomino in the middle of the Life board. Press Play.

- **Source panel** (left; ⌃⌘S hides it): what releases actors: Life, the camera or audio, one
  at a time, and that source's controls. Under every source, **Releasing Actors** has Actors
  per Cell (how many actors each lit cell releases) and Spawn Mode (Burst: a tick's actors all
  arrive on the next step; Trickle: they're spread out until the next tick). Each source
  remembers its own. They are not the colony's reproduction, which is in Colony.
- **Life:** Random Fill, Clear Board, Step, the Board Size, Tick Rate and Fill Density, and
  under them the tools: pick Paint Cells (click toggles a cell, drag paints) or a pattern to
  stamp. **R** rotates the pattern 90°. The board's size is also the camera's and the sound's
  resolution, so Camera and Audio show it as Grid Size.
- **Camera:** choose Camera in the Source panel and motion in front of the camera
  releases actors in the scene's colors (Vivid, its hues at full strength; True; or Palette,
  the nearest color in Look's palette, whose controls stay live).
  With Spawn From set to Edges, the image's edges release actors
  instead, every frame, so a still scene keeps spawning.
  The Camera section also picks the camera, mirrors it and sets the thresholds; Life
  Opacity becomes Camera Opacity. Frames are processed on the Mac and never saved, except in
  movies you record.
- **Audio:** choose Audio in the Source panel and sound is drawn on the field; every lit cell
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
- **Style panel** (right; ⌥⌘I hides it): World, Colony and Look, one at a time, in collapsible
  sections. Hover a control for what it does and its name in settings files and Particles;
  right-click to reset it to its default.
  - **World:** the place colonies live: Actor Pool, Wrap at Edges, Random Seed, and how the
    trail fades and blurs.
  - **Colony:** how the actors behave: Sensing, Movement, Deposit & Color, and Reproduction
    & Lifecycle.
  - **Look:** how the world is drawn: the layers' opacities, the palette and the relief.
- **Styles:** a style is the World, Colony and Look settings, saved and loaded as one thing. It
  never holds the source, so choosing a style leaves the source, its settings and the board
  as they are, and you can try a different source under the same style. The menu at the top
  of the Style panel lists the built-in Default style and yours, and shows the current
  style's name with "Edited" once a value has changed. **Revert** goes back to the style as it
  was applied; **Save Style…** names and saves the current values (saving over one of your
  own asks first). Your styles are files in a Styles folder, which **Show Styles in Finder**
  opens; rename and delete them there. A style file is a settings file with only the style's
  keys.
- **Relief:** Look's Relief section shades the Physarum layer as terrain. Actors pile up a height
  field wherever they travel, and the trail is lit from the side: Relief sets how strongly,
  Height how tall the piles look, Light Angle and Light Elevation where the light is, and
  Height Gain and Height Decay how fast piles grow and settle. Clear Trail flattens it.
- **Palettes:** Look's Palette and Color Count choose the organisms' colors (and
  so their actors') from the web version's palettes: Rainbow, Fairy Floss, Apple
  1980s, Dracula, Solarized, Nord, Synthwave, Sunset and PICO-8. They change live.
- **Toolbar:** Play/Pause on the left; on the right, **Clear** (the actors and the trail
  together; its arrow clears each on its own), and the output: **Snapshot** (Export Images)
  and **Record**. File → Render Movie from Audio File renders a movie of a sound file, with
  its sound.
- **Status bar:** frame rate, Physarum steps per second, live actors, organisms, and actors
  added per second by Life births and by reproduction.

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

Settings files are the web version's JSON format, so presets move between the two. The
app also remembers your settings between sessions. Help → Life × Physarum Help has a summary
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
| `UI/`, `App/` | SwiftUI views (the Source panel, the field, the Style panel), menus, the `SimulationModel`, settings, settings files and styles |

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
