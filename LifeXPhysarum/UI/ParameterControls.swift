import SwiftUI

/// A labeled slider with an editable value field. Right-click resets it to
/// its default; hovering shows what it does.
///
/// `value` is made here, in this view's body, not where the slider is declared:
/// SwiftUI reads a binding as it's made, and a view that made every slider's
/// binding (the inspector) would be redrawn whenever any of their settings changed.
struct ParameterSlider: View {
    let title: String
    let value: () -> Binding<Double>
    let range: ClosedRange<Double>
    var step: Double? = nil
    let defaultValue: Double
    var unit: String? = nil
    /// The setting's name in settings files and Particles, shown in the tooltip.
    var key: String? = nil
    let help: String

    private var fractionDigits: Int {
        guard let step, step < 1 else { return step == nil ? 2 : 0 }
        return max(0, Int((-log10(step)).rounded(.up)))
    }

    init(title: String, value: @autoclosure @escaping () -> Binding<Double>, range: ClosedRange<Double>, step: Double? = nil,
         defaultValue: Double, unit: String? = nil, key: String? = nil, help: String) {
        self.title = title
        self.value = value
        self.range = range
        self.step = step
        self.defaultValue = defaultValue
        self.unit = unit
        self.key = key
        self.help = help
    }

    var body: some View {
        let value = value()
        let clamped = clamped(value)
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .accessibilityHidden(true)
                Spacer()
                TextField("", value: clamped, format: .number.precision(.fractionLength(fractionDigits)).grouping(.never))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 72)
                    .accessibilityLabel(unit.map { "\(title), \($0)" } ?? title)
                if let unit {
                    Text(unit).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            if let step {
                Slider(value: clamped, in: range, step: step)
                    .labelsHidden()
                    .accessibilityLabel(title)
                    .accessibilityValue(accessibilityValue(value.wrappedValue))
                    .controlSize(.small)
            } else {
                Slider(value: clamped, in: range)
                    .labelsHidden()
                    .accessibilityLabel(title)
                    .accessibilityValue(accessibilityValue(value.wrappedValue))
                    .controlSize(.small)
            }
        }
        .help(key.map { "\(help)\n\($0)" } ?? help)
        .contextMenu {
            Button("Reset to Default (\(defaultValue.formatted(.number.precision(.fractionLength(fractionDigits)))))") {
                value.wrappedValue = defaultValue
            }
            .disabled(value.wrappedValue == defaultValue)
        }
    }

    private func accessibilityValue(_ value: Double) -> String {
        let number = value.formatted(.number.precision(.fractionLength(fractionDigits)))
        return unit.map { "\(number) \($0)" } ?? number
    }

    /// Typed values outside the slider's range are pulled back into it.
    private func clamped(_ value: Binding<Double>) -> Binding<Double> {
        Binding(get: { value.wrappedValue }, set: { value.wrappedValue = min(max($0, range.lowerBound), range.upperBound) })
    }
}

extension ParameterSlider {
    /// A slider over an integer value.
    init(title: String, value: @autoclosure @escaping () -> Binding<Int>, range: ClosedRange<Int>, defaultValue: Int, unit: String? = nil,
         key: String? = nil, help: String) {
        self.init(
            title: title,
            value: Binding(get: { Double(value().wrappedValue) }, set: { value().wrappedValue = Int($0.rounded()) }),
            range: Double(range.lowerBound)...Double(range.upperBound),
            step: 1, defaultValue: Double(defaultValue), unit: unit, key: key, help: help)
    }
}

/// A strip showing each of a palette's colors.
struct PaletteSwatch: View {
    let colors: [SIMD3<Float>]
    /// A caption under each color, such as its note.
    var labels: [String]? = nil

    var body: some View {
        HStack(spacing: 2) {
            ForEach(colors.indices, id: \.self) { i in
                let c = colors[i]
                VStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(red: Double(c.x), green: Double(c.y), blue: Double(c.z)))
                        .frame(height: 14)
                    if let labels, labels.indices.contains(i) {
                        Text(labels[i])
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// A short "1M" / "64K" label for a pool size.
func poolSizeLabel(_ size: Int) -> String {
    size >= 1 << 20 ? "\(size >> 20)M" : "\(size >> 10)K"
}
