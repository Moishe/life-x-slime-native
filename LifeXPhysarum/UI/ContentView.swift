import SwiftUI

/// The main window, an instrument panel: the source on the left, the screen in
/// the middle, the style on the right.
struct ContentView: View {
    @Bindable var model: SimulationModel
    let context: MetalContext
    @AppStorage("showSourceRail") private var showSource = true
    @AppStorage("showInspector") private var showStyle = true

    var body: some View {
        HStack(spacing: 28) {
            if showSource {
                rail { SourceRail(model: model) } foot: { OutputRail(model: model) }
            }
            VStack(spacing: 10) {
                Spacer(minLength: 0)
                Screen(model: model, context: context)
                StatusBar(model: model)
                Spacer(minLength: 0)
            }
            .frame(minWidth: 380, minHeight: 420)
            // Here, not in the style rail, so the Style menu's Save Style works with the rail hidden.
            .modifier(SaveStylePrompt(model: model))
            if showStyle {
                rail { StyleRail(model: model) } foot: { FineAdjustmentsKey(model: model) }
            }
        }
        .padding(.horizontal, 26)
        .padding(.bottom, 18)
        // Clear of the window's buttons, which sit on the panel.
        .padding(.top, 34)
        .overlay(alignment: .topLeading) {
            Text("Physarum Machine")
                .font(PanelTheme.font(14))
                .tracking(1)
                .foregroundStyle(PanelTheme.ink)
                .padding(.leading, 84) // past the window's buttons
                .padding(.top, 8)
                .allowsHitTesting(false)
                .accessibilityHidden(true) // the window's title says it
        }
        .ignoresSafeArea()
        .background(PanelBackground())
        .preferredColorScheme(.dark)
        .tint(PanelTheme.amber)
        .navigationTitle("Physarum Machine")
        .alert(item: $model.notice) { notice in
            Alert(title: Text(notice.title), message: Text(notice.message))
        }
        .focusedSceneValue(\.showInspector, $showStyle)
        .focusedSceneValue(\.showSidebar, $showSource)
        #if DEBUG
        .task { DebugSnapshot.runIfRequested(model) }
        #endif
    }

    /// A rail's content scrolls when the window is too short for it; its foot stays in view.
    private func rail(@ViewBuilder content: () -> some View, @ViewBuilder foot: () -> some View) -> some View {
        VStack(spacing: 10) {
            ScrollView {
                content().padding(4) // room for the dials' frames
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            foot().padding(.horizontal, 4)
        }
        .frame(width: PanelTheme.railWidth + 8)
    }
}

extension FocusedValues {
    @Entry var showInspector: Binding<Bool>?
    @Entry var showSidebar: Binding<Bool>?
}
