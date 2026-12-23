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
        ("Show or hide the screen graticule", "⌥⌘G"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("A Conway’s Life board whose organisms seed a Physarum (slime mold) simulation. "
                    + "Every Life birth releases actors in its organism’s color; they follow and lay down "
                    + "trails.")

                section("Using it") {
                    bullet("The panel reads left to right: a **source** releases actors, a **colony** of them lives on the screen, and the **picture** knobs set how it looks. The app opens paused with an R-pentomino on the board: press Run.")
                    bullet("**Source** (left): choose what releases actors: Life, the camera or audio. The key beside them sets the board’s size, the camera or the sound input. **Release** is how many actors each lit cell sends out; each source remembers its own. **Source adjustments** has the rest.")
                    bullet("**Life:** Fill, Empty and Step work the board. The lit dial shows what a click on the screen does: click the dial to choose Paint Cells (click toggles a cell, drag paints) or a pattern, then click the screen to place it.")
                    bullet("**Camera:** choose Camera, and motion in front of the camera releases actors in the scene’s colors (or, with Palette lit, the nearest colors in the palette). Choose Edges and the outlines in the image release actors every frame, even when nothing moves.")
                    bullet("**Audio:** choose Audio and sound is drawn on the field (as a waveform, a ring, a spectrum, or a radial sweep with pitch or loudness as distance from the center, going round once a bar at a tempo you set or Auto Tempo detects, with the left and right channels on arms half a turn apart); every lit cell releases actors in the palette’s colors. Listen to a microphone or audio interface, to everything the Mac plays, or to one app such as Music. To bring in Logic, Live or GarageBand, play it, or route its output through a virtual device such as BlackHole and pick that device.")
                    bullet("**Knobs:** drag up or right to raise a value, down or left to lower it; hold Shift for fine turns. Click the number to type one. Double-click a knob, or right-click it, to go back to its default. Hover for what it does.")
                    bullet("**Styles:** a style is every setting on the right, saved and loaded as one. It never holds the source, so you can keep a style and try another source under it. The key at the top right chooses a style; **Revert** goes back to it as it was applied, and **Save Style…** saves your own. Your styles are files in a folder that **Show Styles in Finder** opens; rename and delete them there.")
                    bullet("**Relief** shades the trail as terrain, lit from the side, where actors have piled up. Fine adjustments has the height, the light and how fast piles grow and settle, along with the actor pool, edges and what happens when actors die.")
                    bullet("**Clear** clears the actors and the trail together; hold it to clear each on its own.")
                    bullet("**Still** saves the Life layer, the trail and the mix as 2048 × 2048 PNGs. **Record** saves a 2048 × 2048, 30 fps movie with one frame per Physarum step. File → Render Movie from Audio File renders a movie of a sound file, with its sound. None of them include the graticule.")
                    bullet("**Under the screen:** frame rate, Physarum steps per second, live actors, organisms, and how many actors the source and reproduction add each second.")
                    bullet("**Settings files** hold the whole setup, so you can keep one or share it. Your settings are also remembered between sessions.")
                }

                section("Privacy") {
                    Text("Camera images and sound are processed on this Mac and then discarded. The app collects no data and never connects to the internet. Images and movies are saved only when you ask.")
                    HStack(spacing: 16) {
                        Link("Privacy Policy", destination: AppLinks.privacyPolicy)
                        Link("Support", destination: AppLinks.support)
                    }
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
                    Text("Space, →, R, X and C work when the field has focus (click it); Space and R also work in the tool dial’s list.")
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
