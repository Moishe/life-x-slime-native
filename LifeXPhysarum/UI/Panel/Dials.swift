import SwiftUI

/// The lit cream face the panel's two dials share.
private struct DialFace: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity)
            .frame(height: 112)
            .background(RadialGradient(colors: [Color(red: 1, green: 0.91, blue: 0.72), Color(red: 0.95, green: 0.74, blue: 0.38)],
                                       center: UnitPoint(x: 0.5, y: 1.1), startRadius: 0, endRadius: 170))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.black, lineWidth: 3).padding(-1.5))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(PanelTheme.line, lineWidth: 1).padding(-3.5))
            .shadow(color: PanelTheme.amber.opacity(0.22), radius: 14)
            .padding(4)
    }
}

/// The audio input's level on a needle. Its own view, so only it updates as the
/// level moves, and only the needle's rotation changes, which needs no layout.
struct LevelDial: View {
    let model: SimulationModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let swing = 50.0

    var body: some View {
        let level = min(1, max(0, Double(model.audioLevel)))
        ZStack {
            Canvas { context, size in
                let pivot = CGPoint(x: size.width / 2, y: size.height + 6)
                for i in 0...10 {
                    let degrees = -Self.swing + 2 * Self.swing * Double(i) / 10
                    let angle = degrees * .pi / 180
                    var path = Path()
                    path.move(to: CGPoint(x: pivot.x + 90 * sin(angle), y: pivot.y - 90 * cos(angle)))
                    path.addLine(to: CGPoint(x: pivot.x + 100 * sin(angle), y: pivot.y - 100 * cos(angle)))
                    context.stroke(path, with: .color(i > 7 ? Color(red: 0.76, green: 0.2, blue: 0.07) : PanelTheme.dialInk), lineWidth: 2)
                }
                context.draw(Text("Level").font(PanelTheme.font(13)).foregroundStyle(PanelTheme.dialInk),
                             at: CGPoint(x: 16, y: size.height - 16), anchor: .leading)
            }
            Capsule()
                .fill(Color(red: 0.11, green: 0.08, blue: 0.04))
                .frame(width: 2, height: 96)
                .rotationEffect(.degrees(-Self.swing + 2 * Self.swing * level), anchor: .bottom)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: level)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .offset(y: 6)
            Circle()
                .fill(Color(red: 0.11, green: 0.08, blue: 0.04))
                .frame(width: 26, height: 26)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .offset(y: 17)
        }
        .modifier(DialFace())
        .help("The input’s peak level, before gain. If it stays at rest while sound plays, check the input, and in System Settings → Privacy & Security, that Physarum Machine may use the microphone or record system audio")
        .accessibilityElement()
        .accessibilityLabel("Input level")
        .accessibilityValue(Text(level, format: .percent.precision(.fractionLength(0))))
    }
}

/// The tool a click on the field uses, drawn on a lit dial. Click it to choose another.
struct ToolDial: View {
    let model: SimulationModel
    @State private var isChoosing = false

    var body: some View {
        Button { isChoosing = true } label: {
            Canvas { context, size in
                draw(in: context, size: size)
            }
            .modifier(DialFace())
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("What a click on the field does: paint cells, or place this pattern. Click to choose; R turns a pattern")
        .accessibilityLabel("Tool")
        .accessibilityValue(name)
        .popover(isPresented: $isChoosing, arrowEdge: .trailing) {
            PatternSidebar(model: model)
                .frame(width: 260, height: 460)
        }
    }

    private var name: String { model.tool.pattern?.name ?? "Paint Cells" }

    private func draw(in context: GraphicsContext, size: CGSize) {
        let lit = model.tool.pattern.map { rotateCells($0.cells, quarterTurns: model.quarterTurns) } ?? [Cell(x: 0, y: 0)]
        let width = (lit.map(\.x).max() ?? 0) + 1, height = (lit.map(\.y).max() ?? 0) + 1
        let area = CGRect(x: 10, y: 8, width: size.width - 20, height: size.height - 34)
        // Small patterns sit among empty holes; the biggest fill the dial.
        let pitch = min(10, area.width / CGFloat(width), area.height / CGFloat(height))
        let columns = Int(area.width / pitch), rows = Int(area.height / pitch)
        let origin = CGPoint(x: area.midX - CGFloat(columns) * pitch / 2, y: area.midY - CGFloat(rows) * pitch / 2)
        let left = (columns - width) / 2, top = (rows - height) / 2
        func hole(_ x: Int, _ y: Int, _ fill: Double) -> Path {
            let inset = pitch * (1 - fill) / 2
            return Path(ellipseIn: CGRect(x: origin.x + CGFloat(x) * pitch, y: origin.y + CGFloat(y) * pitch, width: pitch, height: pitch)
                .insetBy(dx: inset, dy: inset))
        }
        var empty = Path(), full = Path()
        for y in 0..<rows { for x in 0..<columns { empty.addPath(hole(x, y, 0.36)) } }
        for c in lit { full.addPath(hole(c.x + left, c.y + top, 0.86)) }
        context.fill(empty, with: .color(PanelTheme.dialInk.opacity(0.28)))
        context.fill(full, with: .color(PanelTheme.dialInk))
        context.draw(Text(name).font(PanelTheme.font(13)).foregroundStyle(PanelTheme.dialInk),
                     at: CGPoint(x: 16, y: size.height - 14), anchor: .leading)
        if model.tool.pattern != nil {
            context.draw(Text("\(model.quarterTurns * 90)°").font(PanelTheme.font(13)).foregroundStyle(PanelTheme.dialInk),
                         at: CGPoint(x: size.width - 16, y: size.height - 14), anchor: .trailing)
        }
    }
}

/// The field in its bezel, behind a faintly lit scale like an oscilloscope's.
struct Screen: View {
    let model: SimulationModel
    let context: MetalContext
    @AppStorage("showGraticule") private var showGraticule = true

    var body: some View {
        FieldView(model: model, context: context)
            .overlay {
                if showGraticule { Graticule() }
            }
            .overlay(alignment: .bottom) { StartHint(model: model) }
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.1), lineWidth: 1).allowsHitTesting(false))
            .padding(15)
            .background(Color(red: 0.043, green: 0.039, blue: 0.035), in: RoundedRectangle(cornerRadius: 36))
            .overlay(RoundedRectangle(cornerRadius: 36).strokeBorder(PanelTheme.line, lineWidth: 1.5).allowsHitTesting(false))
            .aspectRatio(1, contentMode: .fit)
    }
}

/// Says how to start, from launch until the first time the app runs.
private struct StartHint: View {
    let model: SimulationModel
    @State private var hasRun = false

    var body: some View {
        ZStack {
            if !hasRun && !model.settings.playing {
                VStack(spacing: 6) {
                    Text("Press Run to begin").font(PanelTheme.font(20)).foregroundStyle(PanelTheme.amber)
                    Text("or the Space bar").font(PanelTheme.font(14)).foregroundStyle(PanelTheme.dimInk)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
                .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 8))
                .padding(.bottom, 56)
                .accessibilityElement(children: .combine)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: model.settings.playing, initial: true) { _, playing in
            if playing { hasRun = true }
        }
    }
}

/// Ten divisions each way, with fifths marked along the center lines. Only on screen: images and movies leave it out.
private struct Graticule: View {
    var body: some View {
        Canvas { context, size in
            var lines = Path(), axes = Path()
            for i in 1..<10 {
                let x = size.width * CGFloat(i) / 10, y = size.height * CGFloat(i) / 10
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0)); path.addLine(to: CGPoint(x: x, y: size.height))
                path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: size.width, y: y))
                if i == 5 { axes.addPath(path) } else { lines.addPath(path) }
            }
            for i in 1..<50 {
                let x = size.width * CGFloat(i) / 50, y = size.height * CGFloat(i) / 50
                axes.move(to: CGPoint(x: x, y: size.height / 2 - 4)); axes.addLine(to: CGPoint(x: x, y: size.height / 2 + 4))
                axes.move(to: CGPoint(x: size.width / 2 - 4, y: y)); axes.addLine(to: CGPoint(x: size.width / 2 + 4, y: y))
            }
            context.stroke(lines, with: .color(PanelTheme.amber.opacity(0.13)), lineWidth: 1)
            context.stroke(axes, with: .color(PanelTheme.amber.opacity(0.22)), lineWidth: 1)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
