import SwiftUI

/// The left rail's scrolling part: what releases actors, and that source's controls.
struct SourceRail: View {
    let model: SimulationModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PanelHeading("Source")
            SourceKeys(model: model)
            switch model.source {
            case .life: LifeControls(model: model)
            case .camera: CameraControls(model: model)
            case .audio: AudioControls(model: model)
            }
            SourceMore(model: model)
        }
    }
}

/// The left rail's foot, always in view: running, clearing and saving the picture.
struct OutputRail: View {
    let model: SimulationModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PanelHeading("Output")
            OutputKeys(model: model)
        }
    }
}

/// Chooses the source; the fourth key is where it comes from, or for Life the board's size.
private struct SourceKeys: View {
    let model: SimulationModel

    var body: some View {
        PanelGrid {
            key("Life", .life)
            key("Camera", .camera)
            key("Audio", .audio)
            detail
        }
        .disabled(model.isStartingSource)
        .help("Release actors from Life’s births, from motion in front of the camera, or from sound (⌥⌘1 / ⌥⌘2 / ⌥⌘3)")
    }

    private func key(_ title: String, _ source: SeedSource) -> some View {
        LampKey(title, isOn: model.source == source) { Task { await model.setSource(source) } }
    }

    @ViewBuilder private var detail: some View {
        switch model.source {
        case .life:
            menu("\(model.settings.lifeSize) × \(model.settings.lifeSize)", help: "Board size, in cells. Changing it starts an empty board") {
                Picker("Board Size", selection: Binding(get: { model.settings.lifeSize }, set: { model.setLifeSize($0) })) {
                    ForEach(lifeSizes, id: \.self) { Text("\($0) × \($0)").tag($0) }
                }
                .pickerStyle(.inline)
            }
        case .camera:
            menu(model.isStartingCamera ? "Starting…" : model.activeCamera?.name ?? "Input", help: "Which camera to use") {
                Picker("Camera", selection: Bindable(model).cameraSettings.deviceID) {
                    Text("Default").tag(String?.none)
                    ForEach(model.cameraDevices) { Text($0.name).tag(Optional($0.id)) }
                }
                .pickerStyle(.inline)
            }
            .onAppear(perform: model.refreshCameraDevices)
        case .audio:
            menu(model.isStartingAudio ? "Starting…" : model.activeAudioInput?.name ?? "Input",
                 help: "What to listen to: a microphone or interface, everything the Mac plays, or one app") {
                Picker("Input", selection: Bindable(model).audioSettings.inputID) {
                    Text("Default Input").tag(String?.none)
                    Section("Devices") {
                        ForEach(model.audioInputs.filter { $0.kind == .device }) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Section("Playing on This Mac") {
                        ForEach(model.audioInputs.filter { $0.kind != .device }) { Text($0.name).tag(Optional($0.id)) }
                    }
                }
                .pickerStyle(.inline)
            }
            .onAppear(perform: model.refreshAudioInputs)
        }
    }

    private func menu(_ title: String, help: String, @ViewBuilder content: () -> some View) -> some View {
        Menu(content: content) {
            Text(title).truncationMode(.tail)
        }
        .menuStyle(.button)
        .buttonStyle(PanelKeyStyle())
        .menuIndicator(.hidden)
        .help(help)
    }
}

/// Every source has Release: how many actors each lit cell sends into the world.
private struct ReleaseKnob: View {
    let model: SimulationModel

    var body: some View {
        Knob("Release", value: Bindable(model).settings.actorsPerBirth, range: 0...256, taper: 2,
             defaultValue: AppSettings().actorsPerBirth, key: "actorsPerBirth", help: "Actors released by each newborn or lit cell")
    }
}

struct LifeControls: View {
    @Bindable var model: SimulationModel
    private let defaults = AppSettings()

    var body: some View {
        ToolDial(model: model)
        PanelGrid {
            Button("Fill", action: model.randomFill).help("Fill the board randomly at the Density (⇧⌘F)")
            Button("Empty", action: model.clearBoard).help("Kill every Life cell (⇧⌘⌫)")
            Button("Step", action: model.step).help("Advance Life by one generation (→)")
            Button("Rotate", action: model.rotate).help("Rotate the pattern 90° clockwise (R)")
                .disabled(model.tool.pattern == nil)
        }
        .buttonStyle(PanelKeyStyle())
        PanelGrid {
            Knob("Tempo", value: $model.settings.lifeHz, range: 0.25...8, step: 0.25, defaultValue: defaults.lifeHz,
                 unit: "Hz", key: "lifeHz", help: "Life generations per second")
            ReleaseKnob(model: model)
        }
    }
}

struct CameraControls: View {
    @Bindable var model: SimulationModel

    var body: some View {
        PanelGrid {
            LampKey("Motion", isOn: model.cameraSettings.trigger == .motion) { model.cameraSettings.trigger = .motion }
                .help("Cells whose image changes release actors")
            LampKey("Edges", isOn: model.cameraSettings.trigger == .edges) { model.cameraSettings.trigger = .edges }
                .help("Cells on an edge in the image release actors every frame, even in a still scene")
            LampKey("Vivid", isOn: model.cameraSettings.colors == .vivid) { model.cameraSettings.colors = .vivid }
                .help("The scene’s hues at full strength, which actors tell apart easily")
            LampKey("True", isOn: model.cameraSettings.colors == .trueColor) { model.cameraSettings.colors = .trueColor }
                .help("The camera’s own colors, more faithful but muddier")
            LampKey("Palette", isOn: model.cameraSettings.colors == .palette) { model.cameraSettings.colors = .palette }
                .help("The nearest color in the palette")
            LampKey("Mirror", isOn: model.cameraSettings.mirrored) { model.cameraSettings.mirrored.toggle() }
                .help("Flip the image left to right, so the field moves like a mirror")
        }
        PanelGrid {
            if model.cameraSettings.trigger == .motion {
                Knob("Threshold", value: $model.cameraSettings.motionThreshold, range: 0.01...0.5, step: 0.01, taper: 2,
                     defaultValue: CameraSettings().motionThreshold,
                     help: "How much a cell’s brightness must change between frames to release actors. Raise it if a still scene sparkles")
            } else {
                Knob("Threshold", value: $model.cameraSettings.edgeThreshold, range: 0.02...1, step: 0.01, taper: 2,
                     defaultValue: CameraSettings().edgeThreshold,
                     help: "How sharply brightness must change across a cell for it to be an edge. Raise it to keep only the strongest outlines")
            }
            ReleaseKnob(model: model)
        }
    }
}

struct AudioControls: View {
    @Bindable var model: SimulationModel

    var body: some View {
        LevelDial(model: model)
        PanelGrid {
            key("Wave", .waveform, "An oscilloscope trace across the field")
            key("Ring", .ring, "The trace wrapped around a circle")
            key("Spectrum", .spectrum, "Loudness by pitch, low notes on the left")
            key("Radial", .radial, "Pitch or loudness as distance from the center, swept around like radar")
        }
        PanelGrid {
            Knob("Gain", value: $model.audioSettings.gainDB, range: -20...40, step: 0.5, defaultValue: AudioSettings().gainDB,
                 unit: "dB", help: "Boosts or cuts the sound, after Auto Gain if it’s on")
            ReleaseKnob(model: model)
        }
    }

    private func key(_ title: String, _ style: AudioStyle, _ help: String) -> some View {
        LampKey(title, isOn: model.audioSettings.style == style) { model.audioSettings.style = style }.help(help)
    }
}

/// Everything else the source has, in a popover.
private struct SourceMore: View {
    let model: SimulationModel
    @State private var isOpen = false
    @AppStorage("section.board") private var boardOpen = true
    @AppStorage("section.grid") private var gridOpen = true
    @AppStorage("section.camera") private var cameraOpen = true
    @AppStorage("section.audio") private var audioOpen = true
    @AppStorage("section.bridge") private var releasingOpen = true

    var body: some View {
        Button("Source adjustments…") { isOpen = true }
            .buttonStyle(PanelKeyStyle())
            .help("The rest of this source’s settings")
            .popover(isPresented: $isOpen, arrowEdge: .trailing) {
                Group {
                    switch model.source {
                    case .life:
                        LifeSourceControls(model: model, boardOpen: $boardOpen, releasingOpen: $releasingOpen)
                    case .camera:
                        CameraSourceControls(model: model, cameraOpen: $cameraOpen, gridOpen: $gridOpen, releasingOpen: $releasingOpen)
                    case .audio:
                        AudioSourceControls(model: model, audioOpen: $audioOpen, gridOpen: $gridOpen, releasingOpen: $releasingOpen)
                    }
                }
                .frame(width: 320, height: 480)
            }
    }
}

private struct OutputKeys: View {
    let model: SimulationModel

    var body: some View {
        PanelGrid {
            LampKey("Run", isOn: model.settings.playing, action: model.togglePlaying)
                .help(model.settings.playing ? "Stop releasing actors (Space)" : "Start releasing actors (Space)")
            Menu {
                Button("Clear Actors", action: model.clearActors)
                Button("Clear Trail", action: model.clearTrail)
            } label: {
                Text("Clear")
            } primaryAction: {
                model.clearActorsAndTrail()
            }
            .menuStyle(.button)
            .buttonStyle(PanelKeyStyle())
            .menuIndicator(.hidden)
            .help("Clear the actors and the trail (⇧X). Hold for each on its own")
            Button("Still…") { Task { await model.exportImagesWithPanel() } }
                .buttonStyle(PanelKeyStyle())
                .help("Save the picture as images (⇧⌘E)")
            LampKey(model.isRecording ? "Stop" : "Record", isOn: model.isRecording, lamp: .red) {
                Task { await model.toggleRecordingWithPanel() }
            }
            .disabled(model.renderProgress != nil)
            .help(model.isRecording ? "Stop and save the movie (⇧⌘R)" : "Record the picture to an MP4 movie (⇧⌘R)")
        }
    }
}
