import AppKit
import SwiftUI

/// A panel knob for one setting. Drag up or right to raise it, down or left to
/// lower it, with Shift for fine turns; click the number to type a value;
/// double-click or right-click to go back to the default.
///
/// Like ParameterSlider, it makes its binding in its own body, so turning a
/// knob redraws that knob alone, not the panel.
struct Knob: View {
    let title: String
    let value: () -> Binding<Double>
    let scale: KnobScale
    let defaultValue: Double
    let unit: String?
    let key: String?
    let help: String

    @Environment(\.isEnabled) private var isEnabled
    @State private var turn: KnobTurn?
    @State private var isTyping = false

    init(_ title: String, value: @autoclosure @escaping () -> Binding<Double>, range: ClosedRange<Double>, step: Double,
         taper: Double = 1, defaultValue: Double, unit: String? = nil, key: String? = nil, help: String) {
        self.title = title
        self.value = value
        scale = KnobScale(range: range, step: step, taper: taper)
        self.defaultValue = defaultValue
        self.unit = unit
        self.key = key
        self.help = help
    }

    /// A knob over an integer value.
    init(_ title: String, value: @autoclosure @escaping () -> Binding<Int>, range: ClosedRange<Int>, taper: Double = 1,
         defaultValue: Int, unit: String? = nil, key: String? = nil, help: String) {
        self.init(title, value: Binding(get: { Double(value().wrappedValue) }, set: { value().wrappedValue = Int($0.rounded()) }),
                  range: Double(range.lowerBound)...Double(range.upperBound), step: 1, taper: taper,
                  defaultValue: Double(defaultValue), unit: unit, key: key, help: help)
    }

    var body: some View {
        let value = value()
        VStack(spacing: 1) {
            Text(title)
                .font(PanelTheme.font(12.5))
                .foregroundStyle(PanelTheme.ink)
                .lineLimit(1)
                .accessibilityHidden(true)
            KnobFace(position: scale.position(of: value.wrappedValue))
                .frame(width: 78, height: 78)
                .contentShape(Circle())
                .gesture(drag(value))
                .simultaneousGesture(TapGesture(count: 2).onEnded { value.wrappedValue = defaultValue })
                .focusable(interactions: .activate) // not on click, so Space still plays and pauses after a turn
                .onMoveCommand { nudge(value, $0 == .up || $0 == .right ? 1 : -1) }
                .accessibilityElement()
                .accessibilityLabel(title)
                .accessibilityValue(text(value.wrappedValue))
                .accessibilityAdjustableAction { nudge(value, $0 == .increment ? 1 : -1) }
                // The scale is open at the bottom, so the number tucks into the gap.
                .padding(.top, -3)
                .padding(.bottom, -13)
            readout(value)
        }
        .frame(maxWidth: .infinity)
        .opacity(isEnabled ? 1 : 0.4)
        .help(key.map { "\(help)\n\($0)" } ?? help)
        .contextMenu {
            Button("Reset to Default (\(text(defaultValue)))") { value.wrappedValue = defaultValue }
                .disabled(value.wrappedValue == defaultValue)
        }
    }

    private func readout(_ value: Binding<Double>) -> some View {
        Button { isTyping = true } label: {
            Text(text(value.wrappedValue))
                .font(PanelTheme.font(12))
                .monospacedDigit()
                .foregroundStyle(PanelTheme.amber)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Type a value for \(title)")
        .popover(isPresented: $isTyping, arrowEdge: .bottom) {
            KnobEntry(title: title, unit: unit, digits: scale.fractionDigits, start: value.wrappedValue) { typed in
                if let typed { value.wrappedValue = min(scale.range.upperBound, max(scale.range.lowerBound, typed)) }
                isTyping = false
            }
        }
    }

    private func drag(_ value: Binding<Double>) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { drag in
                var turn = turn ?? KnobTurn(from: scale.position(of: value.wrappedValue))
                turn.follow(drag.translation, fine: NSEvent.modifierFlags.contains(.shift))
                self.turn = turn
                let new = scale.value(at: turn.position)
                if new != value.wrappedValue { value.wrappedValue = new }
            }
            .onEnded { _ in turn = nil }
    }

    /// Turns by a fortieth of the range, or one step where that is less than a step.
    private func nudge(_ value: Binding<Double>, _ direction: Double) {
        let old = value.wrappedValue
        let turned = scale.value(at: scale.position(of: old) + direction / 40)
        value.wrappedValue = turned != scale.snapped(old) ? turned : scale.snapped(old + direction * scale.step)
    }

    private func text(_ value: Double) -> String {
        let number = value.formatted(.number.precision(.fractionLength(scale.fractionDigits)).grouping(.never))
        return unit.map { "\(number) \($0)" } ?? number
    }
}

/// Typing a knob's value.
private struct KnobEntry: View {
    let title: String
    let unit: String?
    let digits: Int
    let start: Double
    /// Called with the value typed, or nil to leave it alone.
    let done: (Double?) -> Void
    @State private var value = 0.0
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 6) {
            TextField(title, value: $value, format: .number.precision(.fractionLength(0...max(digits, 4))).grouping(.never))
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 90)
                .focused($isFocused)
                .onSubmit { done(value) }
            if let unit { Text(unit).foregroundStyle(.secondary) }
        }
        .padding(12)
        .onAppear {
            value = start
            isFocused = true
        }
        .onExitCommand { done(nil) }
    }
}

/// The knob itself. The scale and cap never change; only the lit arc and the pointer move.
private struct KnobFace: View {
    let position: Double

    var body: some View {
        ZStack {
            KnobScaleMarks()
            Circle()
                .trim(from: 0, to: 0.75 * position)
                .stroke(PanelTheme.amber, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(135))
                .padding(6)
            KnobCap()
            Capsule()
                .fill(PanelTheme.ink)
                .frame(width: 2.8, height: 14)
                .offset(y: -17)
                .rotationEffect(.degrees(-135 + 270 * position))
        }
    }
}

private struct KnobScaleMarks: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            for i in 0...20 {
                let angle = (-135 + 270 * Double(i) / 20) * .pi / 180
                let outer = i.isMultiple(of: 5) ? 38.5 : 36.0
                var path = Path()
                for (r, start) in [(32.5, true), (outer, false)] {
                    let p = CGPoint(x: center.x + r * sin(angle), y: center.y - r * cos(angle))
                    if start { path.move(to: p) } else { path.addLine(to: p) }
                }
                context.stroke(path, with: .color(Color(red: 0.46, green: 0.41, blue: 0.33)), lineWidth: 1)
            }
        }
    }
}

private struct KnobCap: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(white: 0.21), Color(white: 0.06)], startPoint: .top, endPoint: .bottom))
                .overlay(Circle().strokeBorder(Color(white: 0.24), lineWidth: 0.8))
                .frame(width: 51, height: 51)
                .shadow(color: .black.opacity(0.8), radius: 2, y: 2)
            Circle()
                .fill(LinearGradient(colors: [Color(white: 0.09), Color(white: 0.18)], startPoint: .top, endPoint: .bottom))
                .frame(width: 36, height: 36)
        }
    }
}
