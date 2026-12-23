import AppKit
import SwiftUI

/// The look of the instrument panel: black crackle paint, cream lettering and amber lamps.
enum PanelTheme {
    static let ink = Color(red: 0.96, green: 0.90, blue: 0.78)
    static let dimInk = Color(red: 0.79, green: 0.745, blue: 0.66)
    static let amber = Color(red: 1, green: 0.70, blue: 0.28)
    static let line = Color(red: 0.35, green: 0.31, blue: 0.25)
    static let key = Color(red: 0.098, green: 0.09, blue: 0.078)
    static let paint = Color(red: 0.118, green: 0.11, blue: 0.098)
    static let dialInk = Color(red: 0.23, green: 0.165, blue: 0.063)

    static let railWidth: CGFloat = 248

    /// Futura, as on instruments of the period. It comes with macOS.
    static func font(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "Futura-Bold" : "Futura-Medium", fixedSize: size)
    }

    /// One tile of crackle paint: raised specks and pits, drawn once.
    static let crackle: NSImage = {
        let side: CGFloat = 105
        return NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor(PanelTheme.paint).setFill()
            rect.fill()
            func dots(every pitch: CGFloat, offset: CGFloat, radius: CGFloat, _ color: NSColor) {
                color.setFill()
                for x in stride(from: offset, to: side, by: pitch) {
                    for y in stride(from: offset, to: side, by: pitch) {
                        NSBezierPath(ovalIn: NSRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)).fill()
                    }
                }
            }
            dots(every: 7, offset: 3.5, radius: 1.3, NSColor(white: 0, alpha: 0.45))
            dots(every: 5, offset: 2.5, radius: 0.9, NSColor(red: 1, green: 0.94, blue: 0.82, alpha: 0.05))
            return true
        }
    }()
}

/// The painted panel behind everything. Drag it to move the window, which has no title bar.
struct PanelBackground: View {
    var body: some View {
        Image(nsImage: PanelTheme.crackle)
            .resizable(resizingMode: .tile)
            .ignoresSafeArea()
            .gesture(WindowDragGesture())
            .allowsWindowActivationEvents(true)
            .accessibilityHidden(true)
    }
}

/// A group's engraved title, with a line running to the panel's edge.
struct PanelHeading: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        HStack(spacing: 12) {
            Text(title.uppercased())
                .font(PanelTheme.font(14))
                .tracking(1.8)
                .foregroundStyle(PanelTheme.ink)
                .fixedSize()
            Rectangle().fill(PanelTheme.line).frame(height: 1)
        }
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Two columns, the way every group on the panel is laid out.
struct PanelGrid<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 9) { content }
    }
}

/// The face of a panel key: a dark cap, lit a little while pressed.
struct PanelKeyStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(PanelKeyFace(isPressed: configuration.isPressed))
            .opacity(isEnabled ? 1 : 0.4)
    }
}

struct PanelKeyFace: ViewModifier {
    var isPressed = false

    func body(content: Content) -> some View {
        content
            .font(PanelTheme.font(13))
            .foregroundStyle(PanelTheme.dimInk)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
            .background(isPressed ? Color.black : PanelTheme.key, in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(PanelTheme.line.opacity(0.7)))
            .contentShape(Rectangle())
    }
}

/// A key with a lamp that is lit while its choice or state is on.
struct LampKey: View {
    let title: String
    let isOn: Bool
    var lamp: Lamp.Tint = .amber
    let action: () -> Void

    init(_ title: String, isOn: Bool = false, lamp: Lamp.Tint = .amber, action: @escaping () -> Void) {
        self.title = title
        self.isOn = isOn
        self.lamp = lamp
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Lamp(isOn: isOn, tint: lamp)
                Text(title).foregroundStyle(isOn ? PanelTheme.ink : PanelTheme.dimInk)
            }
        }
        .buttonStyle(PanelKeyStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A small jeweled pilot lamp.
struct Lamp: View {
    enum Tint { case amber, red }
    let isOn: Bool
    var tint = Tint.amber

    var body: some View {
        let hot = tint == .amber ? Color(red: 1, green: 0.67, blue: 0.21) : Color(red: 1, green: 0.27, blue: 0.2)
        Circle()
            .fill(isOn
                ? RadialGradient(colors: [Color(red: 1, green: 0.95, blue: 0.82), hot, hot.mix(with: .black, by: 0.35)],
                                 center: UnitPoint(x: 0.4, y: 0.35), startRadius: 0, endRadius: 7)
                : RadialGradient(colors: [hot.mix(with: .black, by: 0.72), hot.mix(with: .black, by: 0.85)],
                                 center: UnitPoint(x: 0.4, y: 0.35), startRadius: 0, endRadius: 7))
            .frame(width: 11, height: 11)
            .shadow(color: isOn ? hot.opacity(0.75) : .clear, radius: 6)
            .accessibilityHidden(true)
    }
}
