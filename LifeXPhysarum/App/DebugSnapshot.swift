#if DEBUG
import AppKit

/// Development aid: with LXP_DEBUG_SNAPSHOT set, sets up a scene, then saves
/// the window and the field as PNGs into the app container's tmp directory.
/// LXP_DEBUG_SNAPSHOT is a comma-separated list of steps: "fill", "glider",
/// "big", "huge", "tool=<pattern>", "wait=<seconds>", "audio=<style>" (seeds
/// from a generated tune), "autotempo", "colors=<pitch|loudness>", "palette=<name>",
/// "distance=<pitch|loudness>", "play" (the app starts paused, and the camera and
/// sound release actors only while playing), "pool=<actors>", "wiggle" (a
/// simulated slider drag: 60 times a second, nudges Wander back and forth by 0.01
/// for as long as the app runs), "hangwatch" (records every main-thread stall over
/// 40 ms, and when the wait ends writes hangs.txt next to the PNGs: a line
/// "stalls=<n> worst=<ms> seconds=<s>", then one line per stall in ms).
enum DebugSnapshot {
    static var wiggle: DispatchSourceTimer?
    private static var hangWatch: HangWatch?

    static func runIfRequested(_ model: SimulationModel) {
        guard let script = ProcessInfo.processInfo.environment["LXP_DEBUG_SNAPSHOT"] else { return }
        Task { @MainActor in
            var wait = 3.0
            for step in script.split(separator: ",").map(String.init) {
                await perform(step, on: model, wait: &wait)
            }
            try? await Task.sleep(for: .seconds(wait))
            let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            // Before the window capture and the image export, so they are not counted as stalls.
            if let hangWatch {
                try? hangWatch.stop().write(to: directory.appending(path: "hangs.txt"), atomically: true, encoding: .utf8)
            }
            let r = model.readouts
            let summary = "fps=\(Int(r.fps)) steps=\(Int(r.physStepsPerSec)) alive=\(r.alive) organisms=\(r.organisms) life=\(Int(r.lifeInsertsPerSec)) children=\(Int(r.childInsertsPerSec))\n"
            try? summary.write(to: directory.appending(path: "readouts.txt"), atomically: true, encoding: .utf8)
            if let window = NSApp.windows.first(where: { $0.isVisible }), let view = window.contentView?.superview {
                if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: directory.appending(path: "window.png"))
                }
            }
            await model.exportImages(to: directory.appending(path: "debug"))
        }
    }

    /// Does one step of the script; "wait=<seconds>" sets `wait`.
    static func perform(_ step: String, on model: SimulationModel, wait: inout Double) async {
        switch step {
        case "wiggle":
            var up = false
            wiggle = every60th {
                up.toggle()
                model.params.directionRandomization += up ? 0.01 : -0.01
            }
        case "hangwatch": hangWatch = HangWatch()
        case "fill": model.randomFill()
        case "glider": model.click(Cell(x: 10, y: 10))
        case "big": model.setLifeSize(256); model.randomFill()
        case "huge": model.setLifeSize(1024); model.randomFill()
        case "play": model.settings.playing = true
        case let s where s.hasPrefix("pool="):
            if let pool = Int(s.dropFirst(5)), model.poolSizes.contains(pool) { model.setPoolSize(pool) }
        case let s where s.hasPrefix("tool="):
            if let p = Pattern.named(String(s.dropFirst(5))) { model.tool = .pattern(p); model.setHover(Cell(x: 30, y: 30)) }
        case let s where s.hasPrefix("wait="): wait = Double(s.dropFirst(5)) ?? wait
        case "autotempo": model.audioSettings.autoTempo = true
        case let s where s.hasPrefix("colors="):
            if let colors = AudioColors(rawValue: String(s.dropFirst(7))) { model.audioSettings.colors = colors }
        case let s where s.hasPrefix("distance="):
            if let distance = AudioDistance(rawValue: String(s.dropFirst(9))) { model.audioSettings.distance = distance }
        case let s where s.hasPrefix("palette="): model.settings.palette = String(s.dropFirst(8))
        case let s where s.hasPrefix("audio="):
            if let style = AudioStyle(rawValue: String(s.dropFirst(6))) {
                model.audioSettings.style = style
                await model.startTestTune()
            }
        default: break
        }
    }

    /// Runs `action` on the main queue 60 times a second until the timer is cancelled.
    static func every60th(_ action: @escaping () -> Void) -> DispatchSourceTimer {
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: 1.0 / 60)
        timer.setEventHandler { MainActor.assumeIsolated(action) }
        timer.resume()
        return timer
    }
}

/// Notices when the main thread is busy: a 60 Hz main-queue timer that records
/// every gap between its firings over 40 ms.
final class HangWatch {
    private let started = ContinuousClock.now
    /// When the timer last fired; nil until it first does, so that whatever the
    /// main thread was finishing when the watch began is not counted.
    private var last: ContinuousClock.Instant?
    private var stalls: [Double] = []
    private var timer: DispatchSourceTimer?

    init() {
        timer = DebugSnapshot.every60th { [unowned self] in
            let now = ContinuousClock.now
            if let last {
                let gap = (now - last) / .milliseconds(1)
                if gap > 40 { stalls.append(gap) }
            }
            last = now
        }
    }

    /// Stops watching and reports: "stalls=<n> worst=<ms> seconds=<s>", then one line per stall in ms.
    func stop() -> String {
        timer?.cancel()
        let seconds = (ContinuousClock.now - started) / .seconds(1)
        let lines = ["stalls=\(stalls.count) worst=\(Int((stalls.max() ?? 0).rounded())) seconds=\(Int(seconds.rounded()))"]
            + stalls.map { String(Int($0.rounded())) }
        return lines.joined(separator: "\n") + "\n"
    }
}
#endif
