import SwiftUI

/// The Help menu's window: what the app is, how to use it, and its shortcuts.
struct HelpView: View {
    private let shortcuts: [(String, String)] = [
        ("Play / pause", "Space or ⌘P"),
        ("Step one generation", "→ or ⌘↩"),
        ("Seed from Life / camera / audio", "⌥⌘1 / ⌥⌘2 / ⌥⌘3"),
        ("Rotate pattern", "R or ⌘R"),
        ("Clear actors / trail / both", "X / C / ⇧X"),
        ("Random fill / clear board", "⇧⌘F / ⇧⌘⌫"),
        ("Open / save settings", "⌘O / ⌘S"),
        ("Export images", "⇧⌘E"),
        ("Record movie / stop", "⇧⌘R"),
        ("Render movie from audio file / stop", "⌥⌘R"),
        ("Show or hide the Source panel", "⌃⌘S"),
        ("Show or hide the Style panel", "⌥⌘I"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("A Conway’s Life board whose organisms seed a Physarum (slime mold) simulation. "
                    + "Every Life birth releases actors in its organism’s color; they follow and lay down "
                    + "trails.")

                section("Using it") {
                    bullet("The window is a pipeline, left to right: a **source** releases actors into the **world**, where a **colony** of them lives; the **look** is how the world is drawn; the **output** is the picture, a still or a movie. The app opens paused with an R-pentomino on the board: press Play.")
                    bullet("**Source panel** (left): choose what releases actors: Life, the camera or audio. Its controls are below. Under every source, Releasing Actors sets how many actors each lit cell releases and whether they arrive at once (Burst) or spread out (Trickle); each source remembers its own.")
                    bullet("**Life:** Random Fill, Clear Board, Step and the board’s size and speed, then the tools: choose Paint Cells (click toggles a cell, drag paints) or a pattern, then click the field to place it.")
                    bullet("**Camera:** choose Camera in the Source panel, and motion in front of the camera releases actors in the scene’s colors (or, with Colors set to Palette, the nearest colors in Look’s palette). Set Spawn From to Edges and the outlines in the image release actors every frame, even when nothing moves. The Camera section also picks the camera, mirrors it and sets the thresholds.")
                    bullet("**Audio:** choose Audio in the Source panel and sound is drawn on the field (as a waveform, a ring, a spectrum, or a radial sweep with pitch or loudness as distance from the center, going round once a bar at a tempo you set or Auto Tempo detects, with the left and right channels on arms half a turn apart); every lit cell releases actors in the palette’s colors. Listen to a microphone or audio interface, to everything the Mac plays, or to one app such as Music. To bring in Logic, Live or GarageBand, play it, or route its output through a virtual device such as BlackHole and pick that device.")
                    bullet("**Style panel** (right): **World** is the place colonies live (the actor pool, the edges, how the trail fades), **Colony** is how the actors behave, and **Look** is how the world is drawn. Hover a control for what it does; right-click to reset it to its default.")
                    bullet("**Styles:** a style is the World, Colony and Look settings, saved and loaded as one. It never holds the source, so you can keep a style and try another source under it. The menu at the top of the Style panel chooses a style, **Revert** goes back to it as it was applied, and **Save Style…** saves your own. Your styles are files in a folder that **Show Styles in Finder** opens; rename and delete them there.")
                    bullet("**Relief:** in Look, shades the Physarum layer as terrain, lit from the side, where actors have piled up. Relief sets how strongly; Height, Light Angle and Light Elevation shape the look; Height Gain and Height Decay set how fast piles grow and settle.")
                    bullet("**Clear** in the toolbar clears the actors and the trail together; its arrow clears each on its own.")
                    bullet("**Output:** **Snapshot** (Export Images) saves the Life layer, the trail and the mix as 2048 × 2048 PNGs. **Record** saves a 2048 × 2048, 30 fps movie with one frame per Physarum step. File → Render Movie from Audio File renders a movie of a sound file, with its sound.")
                    bullet("**Status bar:** frame rate, Physarum steps per second, live actors, organisms, and how many actors Life births and reproduction add each second.")
                    bullet("**Settings files** hold the whole setup and use the web version’s format. Your settings are also remembered between sessions.")
                }

                section("Keyboard shortcuts") {
                    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 6) {
                        ForEach(shortcuts, id: \.0) { action, keys in
                            GridRow {
                                Text(action)
                                Text(keys).foregroundStyle(.secondary).monospacedDigit()
                            }
                        }
                    }
                    Text("Space, →, R, T, X and C work when the field has focus (click it); Space and R also work in the pattern list.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 420, minHeight: 360)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            content()
        }
    }

    private func bullet(_ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("•")
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
