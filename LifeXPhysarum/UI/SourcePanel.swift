import SwiftUI

/// The left panel: which source releases actors, and that source's controls.
struct SourcePanel: View {
    let model: SimulationModel

    @AppStorage("section.board") private var boardOpen = true
    @AppStorage("section.grid") private var gridOpen = true
    @AppStorage("section.camera") private var cameraOpen = true
    @AppStorage("section.audio") private var audioOpen = true
    @AppStorage("section.bridge") private var releasingOpen = true

    var body: some View {
        VStack(spacing: 0) {
            SourcePicker(model: model)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            switch model.source {
            case .life:
                // The controls sit above the patterns, so the long pattern list does not bury them.
                VSplitView {
                    LifeSourceControls(model: model, boardOpen: $boardOpen, releasingOpen: $releasingOpen)
                        .frame(minHeight: 120, idealHeight: 340)
                    PatternSidebar(model: model)
                        .frame(minHeight: 120)
                }
            case .camera:
                CameraSourceControls(model: model, cameraOpen: $cameraOpen, gridOpen: $gridOpen, releasingOpen: $releasingOpen)
            case .audio:
                AudioSourceControls(model: model, audioOpen: $audioOpen, gridOpen: $gridOpen, releasingOpen: $releasingOpen)
            }
        }
    }
}

/// Chooses the source. Its own view, so choosing redraws it and the panel's content, not the window.
private struct SourcePicker: View {
    let model: SimulationModel

    var body: some View {
        Picker("Seed From", selection: Binding(get: { model.source }, set: { source in Task { await model.setSource(source) } })) {
            Label("Life", systemImage: "circle.grid.3x3.fill").accessibilityLabel("Life").tag(SeedSource.life)
            Label("Camera", systemImage: "web.camera").accessibilityLabel("Camera").tag(SeedSource.camera)
            Label("Audio", systemImage: "waveform").accessibilityLabel("Audio").tag(SeedSource.audio)
        }
        .pickerStyle(.segmented)
        .labelStyle(.titleAndIcon)
        .labelsHidden()
        .disabled(model.isStartingSource)
        .help("Release actors from Life’s births, from motion in front of the camera, or from sound (⌥⌘1 / ⌥⌘2 / ⌥⌘3)")
    }
}

/// Life's own controls: the board, and how it releases actors.
struct LifeSourceControls: View {
    @Bindable var model: SimulationModel
    @Binding var boardOpen: Bool
    @Binding var releasingOpen: Bool

    private let defaults = AppSettings()

    var body: some View {
        PanelContainer {
            PanelSection("Board", isExpanded: $boardOpen) {
                HStack {
                    Button("Random Fill", action: model.randomFill)
                        .help("Fill the board randomly at the Fill Density")
                    Button("Clear Board", action: model.clearBoard)
                        .help("Kill every Life cell")
                }
                Button("Step", action: model.step)
                    .help("Advance Life by one generation (→)")
                BoardSizePicker(title: "Board Size", model: model)
                ParameterSlider(title: "Tick Rate", value: $model.settings.lifeHz, range: 0.25...8, step: 0.25,
                                defaultValue: defaults.lifeHz, unit: "Hz", key: "lifeHz", help: "Life generations per second")
                ParameterSlider(title: "Fill Density", value: $model.settings.randomDensity, range: 0...1, step: 0.01,
                                defaultValue: defaults.randomDensity, key: "randomDensity", help: "Fraction of cells alive after Random Fill")
            }
            ReleasingActors(model: model, isExpanded: $releasingOpen)
        }
    }
}

/// The camera's own controls, the grid it is read at, and how it releases actors.
struct CameraSourceControls: View {
    @Bindable var model: SimulationModel
    @Binding var cameraOpen: Bool
    @Binding var gridOpen: Bool
    @Binding var releasingOpen: Bool

    var body: some View {
        PanelContainer {
            PanelSection("Camera", isExpanded: $cameraOpen) {
                Picker("Camera", selection: $model.cameraSettings.deviceID) {
                    Text("Default").tag(String?.none)
                    ForEach(model.cameraDevices) { device in
                        Text(device.name).tag(Optional(device.id))
                    }
                }
                .help("Which camera to use in Camera mode")
                TitledAbove("Colors") {
                    Picker("Colors", selection: $model.cameraSettings.colors) {
                        Text("Vivid").tag(CameraColors.vivid)
                        Text("True").tag(CameraColors.trueColor)
                        Text("Palette").tag(CameraColors.palette)
                    }
                    .pickerStyle(.segmented)
                }
                .help("Vivid: the scene’s hues at full strength, which actors tell apart easily. True: the camera’s own colors, more faithful but muddier. Palette: the nearest color in Look’s palette")
                Toggle("Mirror", isOn: $model.cameraSettings.mirrored)
                    .help("Flip the image left to right, so the field moves like a mirror")
                TitledAbove("Spawn From") {
                    Picker("Spawn From", selection: $model.cameraSettings.trigger) {
                        Text("Motion").tag(CameraTrigger.motion)
                        Text("Edges").tag(CameraTrigger.edges)
                    }
                    .pickerStyle(.segmented)
                }
                .help("Motion: cells whose image changes release actors. Edges: cells on an edge in the image release actors every frame, even in a still scene")
                if model.cameraSettings.trigger == .motion {
                    ParameterSlider(title: "Motion Threshold", value: $model.cameraSettings.motionThreshold, range: 0.01...0.5, step: 0.01,
                                    defaultValue: CameraSettings().motionThreshold,
                                    help: "How much a cell’s brightness must change between frames to release actors. Raise it if a still scene sparkles")
                } else {
                    ParameterSlider(title: "Edge Threshold", value: $model.cameraSettings.edgeThreshold, range: 0.02...1, step: 0.01,
                                    defaultValue: CameraSettings().edgeThreshold,
                                    help: "How sharply brightness must change across a cell for it to be an edge. Raise it to keep only the strongest outlines")
                }
            }
            .onAppear(perform: model.refreshCameraDevices)
            GridSection(model: model, isExpanded: $gridOpen)
            ReleasingActors(model: model, isExpanded: $releasingOpen)
        }
    }
}

/// The sound's own controls, the grid it is drawn on, and how it releases actors.
struct AudioSourceControls: View {
    @Bindable var model: SimulationModel
    @Binding var audioOpen: Bool
    @Binding var gridOpen: Bool
    @Binding var releasingOpen: Bool

    var body: some View {
        PanelContainer {
            PanelSection("Audio", isExpanded: $audioOpen) {
                Picker("Input", selection: $model.audioSettings.inputID) {
                    Text("Default Input").tag(String?.none)
                    Section("Devices") {
                        ForEach(model.audioInputs.filter { $0.kind == .device }) { input in
                            Text(input.name).tag(Optional(input.id))
                        }
                    }
                    Section("Playing on This Mac") {
                        ForEach(model.audioInputs.filter { $0.kind != .device }) { input in
                            Text(input.name).tag(Optional(input.id))
                        }
                    }
                }
                .help("What to listen to in Audio mode: a microphone or audio interface, a virtual device such as BlackHole (for routing Logic, Live or GarageBand here), everything the Mac plays, or one app that has played sound, such as Music. Listening to apps asks for System Audio Recording permission the first time")
                LabeledContent("Level") {
                    AudioLevelMeter(model: model)
                }
                .help("The input’s peak level, before gain. If it stays empty while sound plays, check the input, and in System Settings → Privacy & Security, that Life × Physarum may use the microphone or record system audio")
                Picker("Style", selection: $model.audioSettings.style) {
                    Text("Waveform").tag(AudioStyle.waveform)
                    Text("Ring").tag(AudioStyle.ring)
                    Text("Spectrum").tag(AudioStyle.spectrum)
                    Text("Radial").tag(AudioStyle.radial)
                }
                .help("Waveform: an oscilloscope trace across the field. Ring: the trace wrapped around a circle. Spectrum: loudness by pitch, low notes on the left. Radial: pitch as distance from the center, swept around like radar, the left and right channels on arms half a turn apart. Every lit cell releases actors")
                TitledAbove("Colors") {
                    Picker("Colors", selection: $model.audioSettings.colors) {
                        Text("Pitch").tag(AudioColors.pitch)
                        Text("Loudness").tag(AudioColors.loudness)
                    }
                    .pickerStyle(.segmented)
                }
                .help("Picks colors from Look’s palette, at 12 colors. Pitch: each note of the scale, C to B, has its own color in any octave (the traces take the loudest note’s). Loudness: quiet takes the palette’s first colors, loud its last")
                Toggle("Auto Gain", isOn: $model.audioSettings.autoGain)
                    .help("Scale the sound so its recent peak fills the field, whatever the input’s level")
                ParameterSlider(title: "Gain", value: $model.audioSettings.gainDB, range: -20...40, step: 0.5,
                                defaultValue: AudioSettings().gainDB, unit: "dB", help: "Boosts or cuts the sound, after Auto Gain if it’s on")
                ParameterSlider(title: "Threshold", value: $model.audioSettings.threshold, range: 0...1, step: 0.01,
                                defaultValue: AudioSettings().threshold,
                                help: "How loud the sound must be to light cells: a trace’s peak, or each band of the spectrum. Raise it to keep quiet passages and noise from spawning")
                if model.audioSettings.style == .spectrum || model.audioSettings.style == .radial {
                    ParameterSlider(title: "Range", value: $model.audioSettings.rangeDB, range: 6...60, step: 1,
                                    defaultValue: AudioSettings().rangeDB, unit: "dB",
                                    help: "Only bands within this much of the loudest light, so the notes that stand out are drawn rather than every band over the threshold. 60 lights every band over the threshold")
                }
                if model.audioSettings.style == .radial {
                    TitledAbove("Distance") {
                        Picker("Distance", selection: $model.audioSettings.distance) {
                            Text("Pitch").tag(AudioDistance.pitch)
                            Text("Loudness").tag(AudioDistance.loudness)
                        }
                        .pickerStyle(.segmented)
                    }
                    .help("What sets how far from the center each band is drawn. Pitch: low notes in the middle, high notes at the edge. Loudness: quiet in the middle, loud at the edge")
                    ParameterSlider(title: "Sweep Tempo", value: $model.audioSettings.sweepBPM, range: 0...240, step: 0.1,
                                    defaultValue: AudioSettings().sweepBPM, unit: "BPM",
                                    help: "The radial sweep goes around once every 4 beats at this tempo, once a bar (0 = whole rings, the left channel on the left half and the right on the right)")
                        .disabled(model.audioSettings.autoTempo)
                    Toggle(isOn: $model.audioSettings.autoTempo) {
                        HStack {
                            Text("Auto Tempo")
                            Spacer()
                            if model.audioSettings.autoTempo {
                                TempoStatus(model: model)
                            }
                        }
                    }
                    .help("Listen for the beat of what’s playing and set the Sweep Tempo to it. It takes several seconds of steady rhythm to settle, and follows when the tempo changes. Turn it off to keep the last tempo found")
                    SweepAtTopToggle(model: model)
                }
            }
            .onAppear(perform: model.refreshAudioInputs)
            GridSection(model: model, isExpanded: $gridOpen)
            ReleasingActors(model: model, isExpanded: $releasingOpen)
        }
    }
}

/// The Sweep at Top switch. Its own view: it is off-limits while the sweep
/// tempo is 0, so it reads the tempo, and it alone is redrawn as the Sweep
/// Tempo slider moves.
private struct SweepAtTopToggle: View {
    @Bindable var model: SimulationModel

    var body: some View {
        Toggle("Sweep at Top", isOn: $model.audioSettings.sweepAtTop)
            .disabled(model.audioSettings.sweepBPM == 0)
            .help("Keep the sweep at 12 o’clock and turn the field, and everything on it, around the center instead. The view zooms in so the board’s edges never show. Recordings turn too")
    }
}

/// How the source feeds the world: how many actors each lit cell releases, and
/// when they arrive. Every source has these, and remembers its own values.
struct ReleasingActors: View {
    @Bindable var model: SimulationModel
    @Binding var isExpanded: Bool

    private let defaults = AppSettings()

    var body: some View {
        PanelSection("Releasing Actors", isExpanded: $isExpanded) {
            ParameterSlider(title: "Actors per Cell", value: $model.settings.actorsPerBirth, range: 0...256,
                            defaultValue: defaults.actorsPerBirth, key: "actorsPerBirth",
                            help: "Physarum actors spawned in each newborn Life cell's block, each moving cell in Camera mode, or each lit cell in Audio mode")
            TitledAbove("Spawn Mode") {
                Picker("Spawn Mode", selection: $model.settings.spawnMode) {
                    Text("Burst").tag(SpawnMode.burst)
                    Text("Trickle").tag(SpawnMode.trickle)
                }
                .pickerStyle(.segmented)
            }
            .help("Burst: a tick's spawns all arrive on the next step. Trickle: they're spread out until the next tick")
        }
    }
}

/// The Life board's size, which the camera and sound are read at too.
private struct GridSection: View {
    let model: SimulationModel
    @Binding var isExpanded: Bool

    var body: some View {
        PanelSection("Grid", isExpanded: $isExpanded) {
            BoardSizePicker(title: "Grid Size", model: model)
        }
    }
}

private struct BoardSizePicker: View {
    let title: String
    let model: SimulationModel

    var body: some View {
        Picker(title, selection: Binding(get: { model.settings.lifeSize }, set: { model.setLifeSize($0) })) {
            ForEach(lifeSizes, id: \.self) { size in
                Text("\(size) × \(size)").tag(size)
            }
        }
        .help("Cells per side, and the camera’s and sound’s resolution. Changing it starts an empty board")
    }
}

/// The audio input's level. Its own view, so only it updates as the level moves,
/// and drawn with shapes and a scale rather than a Gauge: a Gauge is an AppKit
/// control whose every change relays out the whole panel, which costs
/// enough to drop frames from the field.
private struct AudioLevelMeter: View {
    let model: SimulationModel

    var body: some View {
        let level = min(1, max(0, CGFloat(model.audioLevel)))
        Capsule()
            .fill(.quaternary)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(level >= 0.99 ? Color.red : Color.accentColor)
                    .scaleEffect(x: level, y: 1, anchor: .leading)
            }
            .clipShape(Capsule())
            .frame(height: 6)
            .accessibilityElement()
            .accessibilityLabel("Input level")
            .accessibilityValue(Text(level, format: .percent.precision(.fractionLength(0))))
    }
}

/// Whether Auto Tempo has found a tempo yet. Its own view, like AudioLevelMeter.
private struct TempoStatus: View {
    let model: SimulationModel

    var body: some View {
        Text(model.detectedTempo == nil ? "Listening…" : "Detected")
            .foregroundStyle(.secondary)
    }
}
