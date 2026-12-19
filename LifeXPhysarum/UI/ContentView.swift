import SwiftUI

/// The main window: the source on the left, the field in the middle, the style on the right.
struct ContentView: View {
    @Bindable var model: SimulationModel
    let context: MetalContext
    @AppStorage("showInspector") private var showInspector = true
    @State private var columns = NavigationSplitViewVisibility.all

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            SourcePanel(model: model)
                .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 360)
        } detail: {
            FieldView(model: model, context: context)
                .frame(minWidth: 360, minHeight: 360)
                // Here, not in the Style panel, so the Style menu's Save Style works with the panel hidden.
                .modifier(SaveStylePrompt(model: model))
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    StatusBar(model: model)
                }
                .inspector(isPresented: $showInspector) {
                    StylePanel(model: model)
                        .inspectorColumnWidth(min: 260, ideal: 300, max: 420)
                }
        }
        .navigationTitle("Life × Physarum")
        .navigationSubtitle(subtitle)
        .toolbar { toolbar }
        .alert(item: $model.notice) { notice in
            Alert(title: Text(notice.title), message: Text(notice.message))
        }
        .focusedSceneValue(\.showInspector, $showInspector)
        .focusedSceneValue(\.showSidebar, Binding(get: { columns != .detailOnly },
                                                   set: { columns = $0 ? .all : .detailOnly }))
        #if DEBUG
        .task { DebugSnapshot.runIfRequested(model) }
        #endif
    }

    private var subtitle: String {
        let state = model.isRecording ? "Recording" : model.settings.playing ? "Running" : "Paused"
        if model.isStartingAudio { return "Starting Audio…" }
        if model.source == .camera { return "\(state) · \(model.activeCamera?.name ?? "Camera")" }
        if model.source == .audio { return "\(state) · \(model.activeAudioInput?.name ?? "Audio")" }
        let tool = model.tool.pattern.map { "\($0.name) \(model.quarterTurns * 90)°" } ?? "Paint Cells"
        return "\(state) · \(tool)"
    }

    private var playHelp: String {
        let playing = model.settings.playing
        switch model.source {
        case .life: return playing ? "Pause Life (Space)" : "Run Life (Space)"
        case .camera: return playing ? "Stop releasing actors from the camera (Space)" : "Release actors from the camera (Space)"
        case .audio: return playing ? "Stop releasing actors from sound (Space)" : "Release actors from sound (Space)"
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Button(model.settings.playing ? "Pause" : "Play",
                   systemImage: model.settings.playing ? "pause.fill" : "play.fill",
                   action: model.togglePlaying)
                .help(playHelp)
        }
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button("Clear Actors", action: model.clearActors)
                Button("Clear Trail", action: model.clearTrail)
            } label: {
                Label("Clear", systemImage: "trash")
            } primaryAction: {
                model.clearActorsAndTrail()
            }
            .help("Clear the actors and the trail (⇧X). The arrow clears each on its own")
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Snapshot", systemImage: "camera") {
                Task { await model.exportImagesWithPanel() }
            }
            .help("Save the picture as images (⇧⌘E)")
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                Task { await model.toggleRecordingWithPanel() }
            } label: {
                Label(model.isRecording ? "Stop Recording" : "Record Movie",
                      systemImage: model.isRecording ? "stop.circle.fill" : "record.circle")
            }
            .tint(model.isRecording ? .red : nil)
            .disabled(model.renderProgress != nil)
            .help(model.isRecording ? "Stop and save the movie (⇧⌘R)" : "Record the mix to an MP4 movie (⇧⌘R)")
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Style Panel", systemImage: "sidebar.trailing") { showInspector.toggle() }
                .help(showInspector ? "Hide the Style panel (⌥⌘I)" : "Show the Style panel (⌥⌘I)")
        }
    }
}

extension FocusedValues {
    @Entry var showInspector: Binding<Bool>?
    /// The built-in SidebarCommands mislabels its item for this split view, so the View menu uses this.
    @Entry var showSidebar: Binding<Bool>?
}
