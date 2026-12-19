import SwiftUI

/// The right panel: the current style, and its World, Colony and Look settings.
struct StylePanel: View {
    let model: SimulationModel

    @AppStorage("stylePanel.tab") private var tab = StyleTab.colony
    @AppStorage("section.world") private var worldOpen = true
    @AppStorage("section.fade") private var fadeOpen = false
    @AppStorage("section.sensing") private var sensingOpen = true
    @AppStorage("section.movement") private var movementOpen = true
    @AppStorage("section.deposit") private var depositOpen = false
    @AppStorage("section.lifecycle") private var lifecycleOpen = false
    @AppStorage("section.layers") private var layersOpen = true
    @AppStorage("section.palette") private var paletteOpen = true
    @AppStorage("section.relief") private var reliefOpen = false

    var body: some View {
        VStack(spacing: 0) {
            StyleHeader(model: model)
                .padding(.horizontal, 12)
                .padding(.top, 8)
            Picker("Settings", selection: $tab) {
                ForEach(StyleTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .help("World: the place colonies live. Colony: how the actors behave. Look: how the world is drawn")
            // Only the chosen tab's rows exist, so only they are laid out.
            switch tab {
            case .world:
                WorldTab(model: model, worldOpen: $worldOpen, fadeOpen: $fadeOpen)
            case .colony:
                ColonyTab(model: model, sensingOpen: $sensingOpen, movementOpen: $movementOpen, depositOpen: $depositOpen,
                          lifecycleOpen: $lifecycleOpen)
            case .look:
                LookTab(model: model, layersOpen: $layersOpen, paletteOpen: $paletteOpen, reliefOpen: $reliefOpen)
            }
        }
    }
}

/// The parts of a style, one shown at a time.
enum StyleTab: String, CaseIterable {
    case world = "World"
    case colony = "Colony"
    case look = "Look"
}

/// The current style's name and the styles to choose from.
private struct StyleHeader: View {
    let model: SimulationModel

    var body: some View {
        let userStyles = model.styles.filter { !$0.isBuiltIn }
        HStack {
            Menu {
                ForEach(model.styles.filter(\.isBuiltIn)) { style in
                    Button(style.name) { model.applyStyle(style) }
                }
                if !userStyles.isEmpty {
                    Divider()
                    ForEach(userStyles) { style in
                        Button(style.name) { model.applyStyle(style) }
                    }
                }
                Divider()
                RevertStyleButton(model: model)
                Button("Save Style…") { model.isAskingForStyleName = true }
                Button("Show Styles in Finder") { model.styleLibrary.showInFinder() }
            } label: {
                StyleTitle(model: model)
            }
            .help("The style: the World, Colony and Look settings, saved and loaded as one. Choosing a style leaves the source as it is")
            Button("Save…") { model.isAskingForStyleName = true }
                .help("Save the World, Colony and Look settings as a style")
        }
        .onAppear(perform: model.refreshStyles)
        // Styles are renamed and deleted in Finder, so look again on coming back.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshStyles()
        }
    }
}

/// The current style's name, marked when its values have been changed. Its own
/// view, like RevertStyleButton: whether the style is edited depends on every
/// style value, so these alone are redrawn as sliders move.
private struct StyleTitle: View {
    let model: SimulationModel

    var body: some View {
        let name = model.currentStyleName ?? "Style"
        Text(model.isStyleEdited ? "\(name) — Edited" : name)
    }
}

private struct RevertStyleButton: View {
    let model: SimulationModel

    var body: some View {
        Button("Revert to “\(model.currentStyleName ?? "")”", action: model.revertStyle)
            .disabled(!model.isStyleEdited)
    }
}

/// Asks for a style's name when the model wants one, and confirms before
/// replacing one of the user's styles.
struct SaveStylePrompt: ViewModifier {
    @Bindable var model: SimulationModel
    @State private var name = ""
    @State private var isConfirmingReplace = false

    func body(content: Content) -> some View {
        content
            .alert("Save Style", isPresented: $model.isAskingForStyleName) {
                TextField("Name", text: $name)
                Button("Save") {
                    if model.styleLibrary.hasUserStyle(named: name) {
                        // Once this alert has gone: two can't be up at once.
                        DispatchQueue.main.async { isConfirmingReplace = true }
                    } else {
                        // Likewise: a name that can't be used raises a notice.
                        DispatchQueue.main.async { model.saveStyleOrExplain(named: name) }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("A style holds the World, Colony and Look settings, not the source.")
            }
            .onChange(of: model.isAskingForStyleName) { _, isAsking in
                // A built-in style can't be saved over, so its name is not offered.
                if isAsking { name = model.currentStyleName.flatMap(model.styleLibrary.fileName(for:)) ?? "" }
            }
            .background {
                Color.clear
                    .alert("Replace “\(model.styleLibrary.fileName(for: name) ?? name)”?", isPresented: $isConfirmingReplace) {
                        Button("Replace", role: .destructive) { model.saveStyleOrExplain(named: name) }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("A style with this name already exists.")
                    }
            }
    }
}

/// The colors the source draws in. Its own view: it reads the palette and the
/// color count, so it alone is redrawn as the Color Count slider moves.
private struct SourcePaletteSwatch: View {
    let model: SimulationModel

    var body: some View {
        if model.source == .audio {
            PaletteSwatch(colors: model.audioColors, labels: noteNames)
                .help("Audio draws in 12 of the palette’s colors, one per note, C to B. With Colors set to Pitch, every note takes its color in any octave")
        } else {
            PaletteSwatch(colors: model.lifeColors)
        }
    }
}

/// The world's settings, shared by every colony.
struct WorldTab: View {
    @Bindable var model: SimulationModel
    @Binding var worldOpen: Bool
    @Binding var fadeOpen: Bool

    private let defaultParams = PhysarumParams()

    var body: some View {
        PanelContainer {
            PanelSection("World", isExpanded: $worldOpen) {
                Picker("Actor Pool", selection: Binding(get: { model.settings.poolSize }, set: { model.setPoolSize($0) })) {
                    ForEach(model.poolSizes, id: \.self) { size in
                        Text(poolSizeLabel(size)).tag(size)
                    }
                }
                .help("The most actors alive at once. Changing it clears all actors")
                Toggle("Wrap at Edges", isOn: $model.params.wrapBounds)
                    .help("Actors leaving one edge come back at the other; otherwise they die")
                LabeledContent("Random Seed") {
                    TextField("Random Seed", value: Binding(get: { model.params.rngSeed }, set: { model.reseed($0) }),
                              format: .number.grouping(.never))
                        .labelsHidden()
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                }
                .help("Restarts the random sequence for organism colors, random fill and new actors")
            }
            PanelSection("Fade", isExpanded: $fadeOpen) {
                ParameterSlider(title: "Trail Fade", value: $model.params.fadeDecrement, range: 0...0.1, step: 0.001,
                                defaultValue: defaultParams.fadeDecrement, key: "fadeDecrement", help: "Subtracted from the trail on each fade step. The trail has 256 levels, so values under about 0.002 don't fade it; use Fade Every to fade more slowly")
                ParameterSlider(title: "Blur Center Weight", value: $model.params.blurMultiplier, range: 0...16, step: 0.1,
                                defaultValue: defaultParams.blurMultiplier, key: "blurMultiplier", help: "Weight of each pixel against its 8 neighbors when blurring (0 = no blur)")
                ParameterSlider(title: "Blur Every", value: $model.params.blurInterval, range: 1...10,
                                defaultValue: defaultParams.blurInterval, unit: "steps", key: "blurInterval", help: "Blur the trail every this many steps")
                ParameterSlider(title: "Fade Every", value: $model.params.fadeInterval, range: 1...100,
                                defaultValue: defaultParams.fadeInterval, unit: "steps", key: "fadeInterval",
                                help: "Fade the trail every this many steps, for trails that last longer")
            }
        }
    }
}

/// How the colony's actors behave.
struct ColonyTab: View {
    @Bindable var model: SimulationModel
    @Binding var sensingOpen: Bool
    @Binding var movementOpen: Bool
    @Binding var depositOpen: Bool
    @Binding var lifecycleOpen: Bool

    private let defaultParams = PhysarumParams()

    var body: some View {
        PanelContainer {
            PanelSection("Sensing", isExpanded: $sensingOpen) {
                ParameterSlider(title: "Look Slices", value: $model.params.lookSlices, range: 1...8, defaultValue: defaultParams.lookSlices,
                                key: "lookSlices", help: "Sensors on each side of an actor's heading")
                ParameterSlider(title: "Look Angle", value: $model.params.lookRadians, range: 0...Double.pi, step: 0.01,
                                defaultValue: defaultParams.lookRadians, unit: "rad", key: "lookRadians", help: "How far either side of its heading an actor looks")
                ParameterSlider(title: "Look Distance", value: $model.params.lookDistance, range: 1...64, step: 1,
                                defaultValue: defaultParams.lookDistance, unit: "px", key: "lookDistance", help: "How far ahead the sensors are")
            }
            PanelSection("Movement", isExpanded: $movementOpen) {
                ParameterSlider(title: "Wander", value: $model.params.directionRandomization, range: 0...2, step: 0.01,
                                defaultValue: defaultParams.directionRandomization, key: "directionRandomization", help: "Random turning added each step")
                ParameterSlider(title: "Momentum", value: $model.params.directionMomentum, range: 0...1, step: 0.01,
                                defaultValue: defaultParams.directionMomentum, key: "directionMomentum", help: "How much of the old heading is kept when turning")
                ParameterSlider(title: "Min Speed", value: $model.params.minSpeed, range: 0...5, step: 0.01,
                                defaultValue: defaultParams.minSpeed, unit: "px", key: "minSpeed", help: "Speed of new and respawned actors, per step")
                ParameterSlider(title: "Max Speed", value: $model.params.maxSpeed, range: 0...10, step: 0.01,
                                defaultValue: defaultParams.maxSpeed, unit: "px", key: "maxSpeed", help: "Actors speed up slowly to this, per step")
            }
            PanelSection("Deposit & Color", isExpanded: $depositOpen) {
                ParameterSlider(title: "Intensity", value: $model.params.intensity, range: 0...2, step: 0.01,
                                defaultValue: defaultParams.intensity, key: "intensity", help: "How far an actor's deposit blends from the trail under it toward its own color")
                ParameterSlider(title: "Min Brightness", value: $model.params.minValue, range: 0...1, step: 0.01,
                                defaultValue: defaultParams.minValue, key: "minValue",
                                help: "Keeps actors' colors at least this bright after blending, so colonies crossing the dark field don't fade to black (0 = off)")
                ParameterSlider(title: "Lock to Hues", value: $model.params.lockToHsvAngles, range: 0...12,
                                defaultValue: defaultParams.lockToHsvAngles, key: "lockToHsvAngles", help: "Snap respawned actors' hues to this many directions (0 = off)")
                ParameterSlider(title: "Hue Offset", value: $model.params.hsvAngleOffset, range: 0...1, step: 0.01,
                                defaultValue: defaultParams.hsvAngleOffset, key: "hsvAngleOffset", help: "Added to locked hues (1 = no offset)")
                ParameterSlider(title: "Saturation ×", value: $model.params.hsvSaturationMultiplier, range: 0...2, step: 0.01,
                                defaultValue: defaultParams.hsvSaturationMultiplier, key: "hsvSaturationMultiplier", help: "Scales locked colors' saturation")
                ParameterSlider(title: "Value ×", value: $model.params.hsvValueMultiplier, range: 0...2, step: 0.01,
                                defaultValue: defaultParams.hsvValueMultiplier, key: "hsvValueMultiplier", help: "Scales locked colors' brightness")
            }
            PanelSection("Reproduction & Lifecycle", isExpanded: $lifecycleOpen) {
                ParameterSlider(title: "Reproduction", value: $model.params.spawnProbability, range: 0...0.05, step: 0.0001,
                                defaultValue: defaultParams.spawnProbability, key: "spawnProbability", help: "Chance per step that an actor has a child")
                ParameterSlider(title: "Crowding Limit", value: $model.params.crowdingLimit, range: 0...64,
                                defaultValue: defaultParams.crowdingLimit, key: "crowdingLimit",
                                help: "Only the first this-many actors on one pixel each step may have a child, which keeps dense colonies from swamping the pool (0 = no limit)")
                ParameterSlider(title: "Child Heading Spread", value: $model.params.directionVariance, range: 0...Double.pi, step: 0.01,
                                defaultValue: defaultParams.directionVariance, unit: "rad", key: "directionVariance", help: "Children head off up to this far from their parent's heading")
                ParameterSlider(title: "Child Speed Spread", value: $model.params.speedVariance, range: 0...1, step: 0.01,
                                defaultValue: defaultParams.speedVariance, key: "speedVariance", help: "Children's speed varies by up to this fraction of their parent's")
                ParameterSlider(title: "Spawn Offset", value: $model.params.spawnRandomOffset, range: 0...16, step: 0.1,
                                defaultValue: defaultParams.spawnRandomOffset, unit: "px", key: "spawnRandomOffset", help: "How far to the side of a parent children and respawns appear")
                Picker("On Death", selection: $model.params.alwaysSpawnFromParent) {
                    Text("Respawn at a Random Actor").tag(1)
                    Text("Respawn Anywhere").tag(0)
                    Text("Stay Dead").tag(-1)
                }
                .help("What happens to an actor that dies of old age or leaving the field (always_spawn_from_parent)")
                Toggle("Inherit Seed Color", isOn: $model.params.spawnWithSeedColor)
                    .help("Children and actors respawned at a parent start in the parent's original color instead of the color it has picked up from the trail\nspawnWithSeedColor")
                ParameterSlider(title: "Lifespan", value: $model.params.life, range: 1...100_000,
                                defaultValue: defaultParams.life, unit: "steps", key: "life", help: "Steps an actor lives, given when it's inserted or respawned")
            }
        }
    }
}

/// How the world is drawn.
struct LookTab: View {
    @Bindable var model: SimulationModel
    @Binding var layersOpen: Bool
    @Binding var paletteOpen: Bool
    @Binding var reliefOpen: Bool

    private let defaults = AppSettings()

    var body: some View {
        PanelContainer {
            PanelSection("Layers", isExpanded: $layersOpen) {
                ParameterSlider(title: "Physarum Opacity", value: $model.settings.physarumOpacity, range: 0...1, step: 0.01,
                                defaultValue: defaults.physarumOpacity, key: "physarumOpacity", help: "How strongly the Physarum layer shows")
                ParameterSlider(title: "\(sourceLayerName) Opacity", value: $model.settings.lifeOpacity,
                                range: 0...1, step: 0.01, defaultValue: defaults.lifeOpacity, key: "lifeOpacity",
                                help: "How strongly the \(model.source == .life ? "Life cells show" : model.source == .camera ? "camera image shows" : "sound’s drawing shows") over the Physarum layer")
            }
            PanelSection("Palette", isExpanded: $paletteOpen) {
                Group {
                Picker("Palette", selection: $model.settings.palette) {
                    ForEach(palettes) { palette in
                        Text(palette.title).tag(palette.name)
                    }
                }
                .help("The colors organisms wear, and so the colors of the actors they release. With the camera’s Colors set to Palette, the colors camera cells are matched to; in Audio mode, the colors sound is drawn in\npalette")
                ParameterSlider(title: "Color Count", value: $model.settings.colorCount, range: 1...maxColors,
                                defaultValue: defaults.colorCount, key: "colorCount",
                                help: "How many colors organisms wear. Fewer than the palette has picks evenly among them; more blends between neighbors. Audio always uses 12, one per note")
                    .disabled(model.source == .audio)
                SourcePaletteSwatch(model: model)
                }
                .disabled(model.source == .camera && model.cameraSettings.colors != .palette)
            }
            PanelSection("Relief", isExpanded: $reliefOpen) {
                ParameterSlider(title: "Relief", value: $model.settings.relief, range: 0...1, step: 0.01,
                                defaultValue: defaults.relief, key: "relief",
                                help: "How strongly the Physarum layer is shaded as terrain, lit from the side, where actors have piled up (0 = flat)")
                ParameterSlider(title: "Height", value: $model.settings.reliefHeight, range: 0...64, step: 0.5,
                                defaultValue: defaults.reliefHeight, unit: "px", key: "reliefHeight",
                                help: "How tall the piles look: the height field's scale in pixels")
                ParameterSlider(title: "Light Angle", value: $model.settings.lightAngle, range: 0...(2 * Double.pi), step: 0.01,
                                defaultValue: defaults.lightAngle, unit: "rad", key: "lightAngle",
                                help: "The direction the light comes from, around the field")
                ParameterSlider(title: "Light Elevation", value: $model.settings.lightElevation, range: 0.05...(Double.pi / 2), step: 0.01,
                                defaultValue: defaults.lightElevation, unit: "rad", key: "lightElevation",
                                help: "How high the light is above the field: low for long shadows, π/2 for straight overhead")
                ParameterSlider(title: "Height Gain", value: $model.settings.heightGain, range: 0...1, step: 0.005,
                                defaultValue: defaults.heightGain, key: "heightGain",
                                help: "How much each actor on a pixel raises the height field per step")
                ParameterSlider(title: "Height Decay", value: $model.settings.heightDecay, range: 0...0.2, step: 0.001,
                                defaultValue: defaults.heightDecay, key: "heightDecay",
                                help: "The fraction of the height field that settles away each step. Clear Trail flattens it")
            }
        }
    }

    private var sourceLayerName: String {
        switch model.source {
        case .life: "Life"
        case .camera: "Camera"
        case .audio: "Audio"
        }
    }
}
