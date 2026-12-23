import SwiftUI

/// The right rail's scrolling part: the style. The dozen settings that change the picture most
/// are knobs here; the rest are in Fine Adjustments.
struct StyleRail: View {
    let model: SimulationModel

    var body: some View {
        VStack(spacing: 9) {
            StyleMenu(model: model)
            PanelHeading("Colony")
            ColonyKnobs(model: model)
            PanelHeading("Picture")
            PictureKnobs(model: model)
            PaletteKey(model: model)
        }
    }
}

/// The right rail's foot, always in view.
struct FineAdjustmentsKey: View {
    let model: SimulationModel
    @State private var isAdjusting = false

    var body: some View {
        Button("Fine adjustments…") { isAdjusting = true }
            .buttonStyle(PanelKeyStyle())
            .help("The rest of the style’s settings")
            .popover(isPresented: $isAdjusting, arrowEdge: .leading) {
                FineAdjustments(model: model).frame(width: 330, height: 560)
            }
    }
}

struct ColonyKnobs: View {
    @Bindable var model: SimulationModel
    private let defaults = PhysarumParams()

    var body: some View {
        PanelGrid {
            Knob("Reach", value: $model.params.lookDistance, range: 1...64, step: 1, defaultValue: defaults.lookDistance,
                 unit: "px", key: "lookDistance", help: "How far ahead actors look")
            Knob("View", value: $model.params.lookRadians, range: 0...Double.pi, step: 0.01, defaultValue: defaults.lookRadians,
                 unit: "rad", key: "lookRadians", help: "How far either side of its heading an actor looks. At 0 actors can’t steer")
            Knob("Speed", value: $model.params.speed, range: 0...5, step: 0.01, taper: 1.5, defaultValue: defaults.speed,
                 unit: "px", key: "minSpeed, maxSpeed", help: "How far actors move each step. The most they can speed up to moves with it")
            Knob("Breeding", value: $model.params.spawnProbability, range: 0...0.05, step: 0.0001, taper: 3,
                 defaultValue: defaults.spawnProbability, key: "spawnProbability", help: "Chance per step that an actor has a child")
            Knob("Lifespan", value: $model.params.life, range: 1...100_000, taper: 4, defaultValue: defaults.life,
                 unit: "steps", key: "life", help: "Steps an actor lives. When many actors are being released, the oldest make room sooner")
            Knob("Wander", value: $model.params.directionRandomization, range: 0...2, step: 0.01,
                 defaultValue: defaults.directionRandomization, key: "directionRandomization", help: "Random turning added each step")
        }
    }
}

struct PictureKnobs: View {
    @Bindable var model: SimulationModel
    private let defaults = PhysarumParams()
    private let settings = AppSettings()

    var body: some View {
        PanelGrid {
            Knob("Persistence", value: $model.params.persistence, range: 0...1, step: 0.01, defaultValue: defaults.persistence,
                 key: "fadeDecrement, fadeInterval", help: "How long the trail lasts. At 1 it never fades")
            Knob("Focus", value: $model.params.focus, range: 0...1, step: 0.01, defaultValue: defaults.focus,
                 key: "blurMultiplier, blurInterval", help: "How sharp the trail stays. At 1 it is never blurred")
            Knob("Intensity", value: $model.params.intensity, range: 0...1, step: 0.01, defaultValue: defaults.intensity,
                 key: "intensity", help: "How far an actor’s deposit goes from the trail under it toward its own color")
            Knob("Relief", value: $model.settings.relief, range: 0...1, step: 0.01, defaultValue: settings.relief,
                 key: "relief", help: "How strongly the trail is shaded as terrain, lit from the side, where actors have piled up")
            Knob("Source Mix", value: $model.settings.lifeOpacity, range: 0...1, step: 0.01, defaultValue: settings.lifeOpacity,
                 key: "lifeOpacity", help: "How strongly the source shows over the trail: Life’s cells, the camera’s image or the sound’s drawing")
            Knob("Colors", value: $model.settings.colorCount, range: 1...maxColors, defaultValue: settings.colorCount,
                 key: "colorCount", help: "How many of the palette’s colors organisms wear. Audio always uses 12, one per note")
                .disabled(model.source == .audio)
        }
    }
}

/// The palette's colors; click to choose another. Its own view: it alone is redrawn as Colors turns.
private struct PaletteKey: View {
    @Bindable var model: SimulationModel

    var body: some View {
        let title = palettes.first { $0.name == model.settings.palette }?.title ?? "Rainbow"
        let colors = model.source == .audio ? model.audioColors : model.lifeColors
        Menu {
            Picker("Palette", selection: $model.settings.palette) {
                ForEach(palettes) { Text($0.title).tag($0.name) }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 0) {
                ForEach(colors.indices, id: \.self) { i in
                    Color(red: Double(colors[i].x), green: Double(colors[i].y), blue: Double(colors[i].z))
                }
            }
            .frame(height: 20)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel("Palette")
        .accessibilityValue(title)
        .help("Palette: \(title). Click to choose another")
    }
}

/// Everything in a style that isn't on the panel.
struct FineAdjustments: View {
    @Bindable var model: SimulationModel
    @AppStorage("fine.steering") private var steeringOpen = true
    @AppStorage("fine.children") private var childrenOpen = true
    @AppStorage("fine.light") private var lightOpen = true
    @AppStorage("fine.world") private var worldOpen = true

    private let defaults = PhysarumParams()
    private let settings = AppSettings()

    var body: some View {
        PanelContainer {
            PanelSection("Steering & Color", isExpanded: $steeringOpen) {
                ParameterSlider(title: "Look Slices", value: $model.params.lookSlices, range: 1...8, defaultValue: defaults.lookSlices,
                                key: "lookSlices", help: "Sensors on each side of an actor's heading. With 1, actors can't steer")
                ParameterSlider(title: "Momentum", value: $model.params.directionMomentum, range: 0...1, step: 0.01,
                                defaultValue: defaults.directionMomentum, key: "directionMomentum", help: "How much of the old heading is kept when turning. At 1, actors can't steer")
                ParameterSlider(title: "Min Brightness", value: $model.params.minValue, range: 0...1, step: 0.01,
                                defaultValue: defaults.minValue, key: "minValue",
                                help: "Keeps actors' colors at least this bright after blending, so colonies crossing the dark field don't fade to black (0 = off)")
                HueLockRow(model: model)
            }
            PanelSection("Children & Death", isExpanded: $childrenOpen) {
                Picker("On Death", selection: $model.params.alwaysSpawnFromParent) {
                    Text("Respawn at a Random Actor").tag(1)
                    Text("Respawn Anywhere").tag(0)
                    Text("Stay Dead").tag(-1)
                }
                .help("What happens to an actor that dies of old age or leaving the field (always_spawn_from_parent)")
                Toggle("Inherit Seed Color", isOn: $model.params.spawnWithSeedColor)
                    .help("Children and actors respawned at a parent start in the parent's original color instead of the color it has picked up from the trail\nspawnWithSeedColor")
                ParameterSlider(title: "Heading Spread", value: $model.params.directionVariance, range: 0...Double.pi, step: 0.01,
                                defaultValue: defaults.directionVariance, unit: "rad", key: "directionVariance", help: "Children head off up to this far from their parent's heading")
                ParameterSlider(title: "Spawn Offset", value: $model.params.spawnRandomOffset, range: 0...16, step: 0.1,
                                defaultValue: defaults.spawnRandomOffset, unit: "px", key: "spawnRandomOffset", help: "How far to the side of a parent children and respawns appear")
                ParameterSlider(title: "Crowding Limit", value: $model.params.crowdingLimit, range: 0...64,
                                defaultValue: defaults.crowdingLimit, key: "crowdingLimit",
                                help: "Only the first this-many actors on one pixel each step may have a child, which keeps dense colonies from swamping the pool (0 = no limit)")
            }
            PanelSection("Relief & Layers", isExpanded: $lightOpen) {
                ParameterSlider(title: "Trail Opacity", value: $model.settings.physarumOpacity, range: 0...1, step: 0.01,
                                defaultValue: settings.physarumOpacity, key: "physarumOpacity", help: "How strongly the trail shows")
                ParameterSlider(title: "Height", value: $model.settings.reliefHeight, range: 0...64, step: 0.5,
                                defaultValue: settings.reliefHeight, unit: "px", key: "reliefHeight",
                                help: "How tall the piles look: the height field's scale in pixels")
                ParameterSlider(title: "Light Angle", value: $model.settings.lightAngle, range: 0...(2 * Double.pi), step: 0.01,
                                defaultValue: settings.lightAngle, unit: "rad", key: "lightAngle",
                                help: "The direction the light comes from, around the field")
                ParameterSlider(title: "Light Elevation", value: $model.settings.lightElevation, range: 0.05...(Double.pi / 2), step: 0.01,
                                defaultValue: settings.lightElevation, unit: "rad", key: "lightElevation",
                                help: "How high the light is above the field: low for long shadows, π/2 for straight overhead")
                ParameterSlider(title: "Height Gain", value: $model.settings.heightGain, range: 0...1, step: 0.005,
                                defaultValue: settings.heightGain, key: "heightGain",
                                help: "How much each actor on a pixel raises the height field per step")
                ParameterSlider(title: "Height Decay", value: $model.settings.heightDecay, range: 0...0.2, step: 0.001,
                                defaultValue: settings.heightDecay, key: "heightDecay",
                                help: "The fraction of the height field that settles away each step. Clear Trail flattens it")
            }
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
        }
    }
}

/// Hue lock has no controls, but files made when it did can still turn it on.
/// Shown only then, so it can't change colors with no way to stop it.
private struct HueLockRow: View {
    let model: SimulationModel

    var body: some View {
        if model.params.lockToHsvAngles > 0 {
            LabeledContent("Hue Lock (\(model.params.lockToHsvAngles) hues)") {
                Button("Turn Off") { model.params.lockToHsvAngles = 0 }
            }
            .help("From a settings file: actors that respawn snap to a few hues. Turning it off removes this row\nlockToHsvAngles")
        }
    }
}
