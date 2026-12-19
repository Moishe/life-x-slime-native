# The pipeline model and the window that shows it: design

Date: 2026-12-19. Replaces the "inspector reorganization" project in
`docs/superpowers/handoffs/2026-12-19-inspector-reorganization.md`; that
handoff's measurements and constraints still apply and are not repeated
here.

Lines marked **(call)** were decided by the design's author, not by the
user, and are open to correction.

## Intent

The app should be understandable to someone who does not know what it
does, so that it can eventually be shared through the App Store. Today
every setting sits in one inspector of 13 sections, sorted by topic, and
nothing tells a newcomer what feeds what. The same inspector is also why
slider drags stall the main thread.

The design gives the app one model, used in the window, the menus, the
help and the saved files:

```
SOURCE  ──releases actors into──▶  WORLD  ──▶  LOOK  ──▶  OUTPUT
                                   └─ Colony (more colonies later)
```

- **Source:** what releases actors. One at a time. Today Life, Camera,
  Audio.
- **World:** the place colonies live. Settings shared by every colony.
- **Colony:** how one group of actors behaves. One colony today.
- **Look:** how the world is drawn.
- **Output:** where the picture goes: the screen, a still, a movie.
- **Style:** World + Colony + Look, saved and loaded as one thing. A style
  never includes the source, so the user can keep a behavior and try a
  different input under it.

What the user does, in the order a newcomer meets it:

1. Opens the app, presses Play, and gets a beautiful animation without
   understanding anything.
2. Plays with how it behaves, biggest effects first.
3. Keeps what they made: shares a video or still, saves the style, or
   tries a different source under the same style.

## Goals

- The window reads as the pipeline: source on the left, the field in the
  middle, style on the right, output in the toolbar.
- Changing the source leaves the style alone, and loading a style leaves
  the source alone.
- Every launch is one press of Play away from a good-looking animation.
- A slider drag in any panel does not stall the main thread (see
  Performance).
- Clearing is easy to find: the source's own clear in its panel, and
  clearing actors and trail at the top of the window.

## Non-goals

- **Regrouping the Colony and World controls, and choosing the short list
  of high-impact controls.** That is step two, with its own design. Here,
  existing sections move whole into their stage.
- **Removing food from the engine.** Its own project (see Order of work).
- **New sources:** a photo, a colony score file. The Source panel must
  have room for them; they are not built here.
- **A color-affinity control.** There is none today (affinity is built
  into sensing); adding one is step two.
- **More than one colony.** The Style panel must be able to grow a list of
  colonies later without the rest of the window changing.
- **Style thumbnails or a gallery.** Styles are a named list for now.
- **The virtual camera** (`CameraExtension/`, `Shared/VirtualCamera.swift`).
  The app does not use it yet; it is a future Output.
- The status bar's and level meter's layout cost (handoff, "Not done,
  secondary").

## Anti-goals

- Losing any control. Every current control except the food ones stays
  reachable, with its help text, right-click reset and settings-file key.
- A newcomer having to configure anything before seeing something good.
- A style that changes the source, or a source change that changes the
  style.

## Approaches

Three ways for the window to present the model were mocked up
(`.superpowers/brainstorm/18813-1797699328/content/window-layout.html`).

- **A. Tabs in the inspector.** Today's window; the inspector gets Source /
  World / Colony / Look tabs and styles become a toolbar menu. Smallest
  change, and one stage laid out at a time. But the pipeline is only four
  labels on a tab bar, the left sidebar stays dead unless the source is
  Life, and the source lives in two places.
- **B. The window is the pipeline, left to right.** Left panel is the
  Source, right panel is the Style, Output is in the toolbar. Trying a
  different input is one click on the left while the right side stays put.
  The left panel is useful for every source, and the rows are split
  across two small panels. More rearranging than A, and two open panels
  leave less room for the field (each can be hidden).
- **C. The field is the window.** No side panels; stages are toolbar
  buttons opening floating panels, with style thumbnails along the bottom.
  Best first impression, but panels cover what is being adjusted, it is
  the most new code, and it is poor for long tweaking sessions.

**The user chose B.**

## The window

```
┌──────────────────────────────────────────────────────────────────────┐
│ [▣] [▶]                      [Clear ▾] [Snapshot] [● Record]   [▣]   │
├──────────────┬──────────────────────────────────┬────────────────────┤
│ SOURCE       │                                  │ STYLE              │
│ [Life|Cam|Au]│                                  │ [Coral ▾]  [Save…] │
│              │                                  │ [World|Colony|Look]│
│ Paint Cells  │                                  │                    │
│ R-Pentomino  │            the field             │ ▸ Sensing          │
│ Glider …     │                                  │ ▾ Movement         │
│              │                                  │    Wander   ───●── │
│ [Random Fill]│                                  │    Momentum ──●─── │
│ [Clear Board]│                                  │ ▸ Deposit & Color  │
│ Board Size…  │                                  │ ▸ Reproduction …   │
│ Actors/Birth…│──────────────────────────────────│                    │
│              │ status bar                       │                    │
└──────────────┴──────────────────────────────────┴────────────────────┘
```

### Source panel (left)

The existing sidebar column becomes the Source panel.

- At the top, the source picker (Life, Camera, Audio), moved here from the
  toolbar. The ⌥⌘1 / ⌥⌘2 / ⌥⌘3 shortcuts and Simulation menu items stay.
- Below it, only the active source's controls. The other sources'
  controls are not shown, so the "disabled unless the source is…" rules
  are met by not being on screen.
  - **Life:** Random Fill and Clear Board, Step, Board Size, Tick Rate
    and Fill Density, then the tool and pattern list (today's
    `PatternSidebar`). The controls sit above the patterns so the long
    pattern list does not bury them. **(call)**
  - **Camera:** today's Camera section.
  - **Audio:** today's Audio section.
  - Board Size also sets the camera's and sound's resolution, so Camera
    and Audio show it too, labeled Grid Size. **(call)**
- Under every source, a "Releasing Actors" group with Actors per Birth
  and Spawn Mode (today's Bridge section minus Actor Pool). These control
  how the source feeds the world: how many actors each lit cell releases,
  and whether a source tick's actors all arrive on the next Physarum step
  (Burst) or are spread over the steps until the next tick (Trickle).
  They are not the colony's reproduction, which is in the Colony tab.
  - **Each source remembers its own Actors per Birth and Spawn Mode**
    (decided by the user). A Life cell, a camera block and an audio cell
    cover different areas, so the right number differs. Today there is
    one value for all sources; each source starts from that value.
  - Whole-setup settings files keep the single `actorsPerBirth` and
    `spawnMode` keys, read into and written from the active source, so
    files still move to and from the web version. The other sources'
    values are remembered by the app, like the camera and audio settings.
    **(call)**
  - The label becomes "Actors per Cell", which fits every source; the
    settings-file key stays `actorsPerBirth`. **(call)**
- Random Fill, Clear Board and Step leave the toolbar, since they belong
  to Life. Their menu items and shortcuts stay. **(call)**

### Style panel (right)

The existing inspector column becomes the Style panel.

- At the top, the style menu and Save (see Styles).
- Below it, a World / Colony / Look switch. Only the selected one's rows
  exist in the view tree. The selection is remembered between launches.
- **World:** Actor Pool; today's Fade section (Trail Fade, Blur Center
  Weight, Blur Every, Fade Every); Wrap at Edges; Random Seed.
- **Colony:** today's Sensing, Movement, Deposit & Color, and Reproduction
  & Lifecycle sections, unchanged inside.
- **Look:** today's Layers section (Physarum Opacity and the source
  layer's opacity), Relief section, and Palette, Color Count and the
  swatch (moved from the Life section). The camera's and audio's own
  Colors pickers stay with their source.
- Sections keep their collapse state per section, as today.
- The name is **World**, not Field: "field" already means the picture in
  the middle of the window. **(call)**

### Toolbar and Output

- Left: show/hide Source panel, Play/Pause.
- Right: Clear, Snapshot, Record, show/hide Style panel.
- **Clear** is one control: clicking it clears actors and trail together;
  its menu offers Clear Actors and Clear Trail separately. The field
  shortcuts (X, C, ⇧X) and menu items stay. The Clear buttons leave the
  World section. **(call on the exact control)**
- **Snapshot** is today's Export Images. **Record** is unchanged.
  Render Movie from Audio File stays in the File menu.
- The Trail/Food switch goes away with food.

### Menus, help, README

Menu items follow the model's words: the Simulation menu's "Seed from…"
items stay; "Open Settings…" and "Save Settings…" stay as the whole-setup
commands; style commands are added (see Styles). `HelpView.swift` and the
README's "Using it" are rewritten around Source / World / Colony / Look /
Output / Style.

## Styles

- **What a style holds:** every `PhysarumParams` value, plus from
  `AppSettings`: `poolSize`, `palette`, `colorCount`, `physarumOpacity`,
  `lifeOpacity`, and the six relief values.
- **What it does not hold:** `lifeHz`, `randomDensity`, `lifeSize`,
  `actorsPerBirth`, `spawnMode`, the camera and audio settings, the Life
  board, which source is active, and whether it is playing.
- **File format:** a settings file (same JSON, same keys, version 1) that
  contains only the style's keys. **(call)** Consequences:
  - A whole-setup settings file can be loaded as a style: its source keys
    are ignored.
  - A style file opened with Open Settings changes only what it holds.
  - Presets still move to and from the web version. This assumes the web
    version accepts a file with only some keys, as the native parser
    does; the plan should check that in `../life-x-slime`.
- **Where they live:** built-in styles ship in the app bundle; the user's
  styles are files in a Styles folder in the app's Application Support
  directory. **(call)**
- **The style menu** lists built-in styles, then the user's. Choosing one
  applies it. If a value has changed since the style was applied, the
  menu shows the name as edited. It also offers **Revert** (re-apply the
  current style), **Save Style…** (name it; saving over one of the user's
  own asks first), and **Show Styles in Finder** (renaming and deleting
  happen there). **(call)**
- **Reset Physarum Parameters** is replaced by Revert plus the built-in
  Default style (see Defaults and the default style). **(call)**
- Applying a style whose pool size differs resets the actors, as changing
  Actor Pool does today.
- The last session is still restored from UserDefaults as today,
  including which style name was current and whether it was edited.

## Launch

Every launch starts the same way (decided by the user): an R-pentomino is
stamped at the center of the Life board and the simulation is **paused**
with Play in the toolbar. Pressing Play starts it. There is no separate
first-launch path.

- The last session's style and source settings are restored as today.
  With no saved session, the Default style is applied.
- The source at launch is always Life, as today: the active source is
  not saved between sessions.
- Paused is a change: today the app starts playing. **(call, taking
  "press play" literally)**
- Saving and restoring the board and play state between sessions is a
  possible follow-up, not part of this design.

### Defaults and the default style

There is one source of truth for defaults: the initial values in
`PhysarumParams` and `AppSettings` (`Settings.swift`). **(call)**

- The built-in **Default** style is made from those values in code, not
  from a file, so it cannot drift from them.
- Right-click reset on a control goes to those values, as today, so it
  always agrees with the Default style.
- Making the first launch beautiful means tuning those values in
  `Settings.swift`. That tuning is the user's; the builder ships the
  mechanism with today's values.
- Any further built-in styles are style files in the app bundle. None are
  required by this design.
- Keys missing from a file fall back to these values, as today.

## Performance

From the handoff: a grouped `Form` re-measures every open row on any
layout change, about 5 ms per slider row; `List` lays rows out per cell.

- Each panel holds one source's or one tab's rows, in a lazily laid out
  container, or few enough rows that a full pass is cheap.
- Before the panels are built, a spike settles the container: confirm on
  macOS 26 that sections collapse, what it looks like, and the drag cost,
  using the method in the memory note `lxp-perf-measurement-method`.
- **Acceptance:** at the handoff's settings (1024 board, 2M actor pool,
  radial audio, Release build), a simulated 60 Hz drag of a slider in the
  Colony tab with every section open gives no main-thread stall over
  72 ms, matching the handoff's best measured variant.
- `ParameterSlider` keeps making its binding inside its own body, and no
  view makes bindings for many fields at once.

## Order of work

1. **Remove food** from the engine, files and UI: its own project with its
   own design, done first. **(call; the user said "as a follow-up")**
   Until it is done, the food controls would have nowhere to live in the
   new window while food still affected the simulation. Food keys in
   older and web settings files are ignored on load.
2. **This design:** the container spike, the Source and Style panels, the
   toolbar, styles, launch, help and README.
3. **Step two:** regroup World and Colony controls, choose the short list,
   add the affinity control.
4. Later, each on its own: photo source, colony scores as a source, more
   than one colony, style thumbnails, the virtual camera as an output.

## Constraints

- Repo rules (`~/CLAUDE.md`): smallest reasonable change; ask before
  reimplementing a system; TDD; unit, integration and end-to-end tests;
  never remove comments unless false; evergreen names and comments.
- Keep every control's help text, right-click reset and settings-file
  `key`.
- Settings files stay readable and writable in the web version's format.
- `LifeXPhysarum.xcodeproj/project.xcworkspace/` and `.superpowers/` are
  not committed.

## Left to the builder

- The container (after the spike) and the exact SwiftUI structure of the
  two panels.
- How `InspectorView.swift` and `PatternSidebar.swift` are split into
  files.
- Icons, spacing, panel widths, and the wording of new help text.
- How "edited" is detected and shown in the style menu.
- The tests' shape, provided they cover: a style round-trips and holds
  only style keys; applying a style leaves source settings, the board and
  the active source unchanged; changing source leaves style values
  unchanged; the launch state; and the drag measurement.
