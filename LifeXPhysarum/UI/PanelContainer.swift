import SwiftUI

// A panel is a List of collapsible Sections, not a grouped Form. A grouped Form
// lays every open row out again whenever one row's layout changes, such as a
// slider's value text changing width during a drag; a List lays rows out one
// at a time.
//
// Measured with a simulated 60 Hz slider drag for 30 s (LXP_DEBUG_SNAPSHOT's
// "wiggle" and "hangwatch"), on a 1024 board with 2M actors, radial audio and
// all 12 sections open, in an optimized build:
//   grouped Form:  stalls=92 worst=683 (about 400 ms for every stall)
//   List:          stalls=3 worst=66 (the worst of three runs)

/// The scrolling container for a panel's sections.
struct PanelContainer<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        List {
            content
        }
    }
}

/// A collapsible titled group of rows inside a `PanelContainer`.
struct PanelSection<Content: View>: View {
    private let title: String
    @Binding private var isExpanded: Bool
    private let content: Content

    init(_ title: String, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) {
        self.title = title
        _isExpanded = isExpanded
        self.content = content()
    }

    var body: some View {
        Section(title, isExpanded: $isExpanded) {
            content
        }
    }
}

/// A row with its title on a line above its control, for a control too wide to
/// share a line with its title in a narrow panel, such as a segmented picker.
struct TitledAbove<Content: View>: View {
    private let title: String
    private let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .accessibilityHidden(true)
            content
                .labelsHidden()
        }
    }
}
