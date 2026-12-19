import SwiftUI

// A panel is a List of collapsible sections, not a grouped Form. A grouped Form
// lays every open row out again whenever one row's layout changes, such as a
// slider's value text changing width during a drag; a List lays rows out one
// at a time.
//
// Measured with a simulated 60 Hz slider drag for 30 s (LXP_DEBUG_SNAPSHOT's
// "wiggle" and "hangwatch"), on a 1024 board with 2M actors, radial audio and
// all 12 sections open, in an optimized build:
//   grouped Form:  stalls=92 worst=683 (about 400 ms for every stall)
//   List:          one stall of about 70 ms in most runs, which also happens
//                  with no drag; now and then one of about 250 ms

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

    // The header is a button with its own chevron: a List's sections show no
    // disclosure control of their own outside a sidebar.
    var body: some View {
        Section {
            if isExpanded {
                content
            }
        } header: {
            Button {
                isExpanded.toggle()
            } label: {
                HStack {
                    Text(title)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .help(isExpanded ? "Hide \(title)" : "Show \(title)")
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
