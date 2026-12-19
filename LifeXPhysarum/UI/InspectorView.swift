import SwiftUI

/// Every live-editable setting, in collapsible sections.
struct InspectorView: View {
    @Bindable var model: SimulationModel

    @AppStorage("section.layers") private var layersOpen = true
    @AppStorage("section.relief") private var reliefOpen = false
    @AppStorage("section.life") private var lifeOpen = true
    @AppStorage("section.bridge") private var bridgeOpen = true
    @AppStorage("section.sensing") private var sensingOpen = true
    @AppStorage("section.movement") private var movementOpen = true
    @AppStorage("section.deposit") private var depositOpen = false
    @AppStorage("section.fade") private var fadeOpen = false
    @AppStorage("section.lifecycle") private var lifecycleOpen = false
    @AppStorage("section.world") private var worldOpen = false

    private let defaults = AppSettings()
    private let defaultParams = PhysarumParams()

    var body: some View {
        PanelContainer {
            layers
            relief
            life
            bridge
            sensing
            movement
            deposit
            fade
            lifecycle
            world
        }
    }

    // MARK: Sections

    private var layers: some View {
        PanelSection("Layers", isExpanded: $layersOpen) {
            ParameterSlider(title: "Physarum Opacity", value: $model.settings.physarumOpacity, range: 0...1, step: 0.01,
                            defaultValue: defaults.physarumOpacity, key: "physarumOpacity", help: "How strongly the Physarum layer shows")
            ParameterSlider(title: "\(sourceLayerName) Opacity", value: $model.settings.lifeOpacity,
                            range: 0...1, step: 0.01, defaultValue: defaults.lifeOpacity, key: "lifeOpacity",
                            help: "How strongly the \(model.source == .life ? "Life cells show" : model.source == .camera ? "camera image shows" : "sound’s drawing shows") over the Physarum layer")
        }
    }

    private var relief: some View {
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

    private var life: some View {
        PanelSection("Life", isExpanded: $lifeOpen) {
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
            if model.source == .audio {
                PaletteSwatch(colors: model.audioColors, labels: noteNames)
                    .help("Audio draws in 12 of the palette’s colors, one per note, C to B. With Colors set to Pitch, every note takes its color in any octave")
            } else {
                PaletteSwatch(colors: model.lifeColors)
            }
            }
            .disabled(model.source == .camera && model.cameraSettings.colors != .palette)
        }
    }

    private var sourceLayerName: String {
        switch model.source {
        case .life: "Life"
        case .camera: "Camera"
        case .audio: "Audio"
        }
    }

    private var bridge: some View {
        PanelSection("Bridge", isExpanded: $bridgeOpen) {
            Picker("Actor Pool", selection: Binding(get: { model.settings.poolSize }, set: { model.setPoolSize($0) })) {
                ForEach(model.poolSizes, id: \.self) { size in
                    Text(poolSizeLabel(size)).tag(size)
                }
            }
            .help("The most actors alive at once. Changing it clears all actors")
        }
    }

    private var sensing: some View {
        PanelSection("Sensing", isExpanded: $sensingOpen) {
            ParameterSlider(title: "Look Slices", value: $model.params.lookSlices, range: 1...8, defaultValue: defaultParams.lookSlices,
                            key: "lookSlices", help: "Sensors on each side of an actor's heading")
            ParameterSlider(title: "Look Angle", value: $model.params.lookRadians, range: 0...Double.pi, step: 0.01,
                            defaultValue: defaultParams.lookRadians, unit: "rad", key: "lookRadians", help: "How far either side of its heading an actor looks")
            ParameterSlider(title: "Look Distance", value: $model.params.lookDistance, range: 1...64, step: 1,
                            defaultValue: defaultParams.lookDistance, unit: "px", key: "lookDistance", help: "How far ahead the sensors are")
        }
    }

    private var movement: some View {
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
    }

    private var deposit: some View {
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
    }

    private var fade: some View {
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

    private var lifecycle: some View {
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

    private var world: some View {
        PanelSection("World", isExpanded: $worldOpen) {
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
            HStack {
                Button("Clear Trail", action: model.clearTrail)
                Button("Clear Actors", action: model.clearActors)
            }
        }
    }
}
