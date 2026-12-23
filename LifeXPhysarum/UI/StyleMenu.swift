import AppKit
import SwiftUI

/// The current style's name and the styles to choose from.
struct StyleMenu: View {
    let model: SimulationModel

    var body: some View {
        let userStyles = model.styles.filter { !$0.isBuiltIn }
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
        .menuStyle(.button)
        .buttonStyle(PanelKeyStyle())
        .menuIndicator(.hidden)
        .help("The style: every setting on this side, saved and loaded as one. Choosing a style leaves the source as it is")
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
                Text("A style holds the settings on the right of the panel, not the source.")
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
