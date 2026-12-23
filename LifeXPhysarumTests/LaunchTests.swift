import AppKit
import SwiftUI
import Testing
@testable import LifeXPhysarum

@Suite(.serialized) struct LaunchTests {
    /// The bounding box of `cells`: its size, and twice its center (so halves stay whole).
    func box(_ cells: [Cell]) throws -> (width: Int, height: Int, doubledCenter: Cell) {
        let minX = try #require(cells.map(\.x).min()), maxX = try #require(cells.map(\.x).max())
        let minY = try #require(cells.map(\.y).min()), maxY = try #require(cells.map(\.y).max())
        return (maxX - minX + 1, maxY - minY + 1, Cell(x: minX + maxX + 1, y: minY + maxY + 1))
    }

    /// Runs the frame loop for up to `seconds`, stopping early once actors are alive. Returns whether any were.
    func runUntilActorsLive(_ model: SimulationModel, seconds: Double) async throws -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            model.advance(dtMs: 150)
            try await Task.sleep(for: .milliseconds(20))
            if model.readouts.alive > 0 { return true }
        }
        return false
    }

    @Test func launchStampsAnRPentominoInTheMiddlePaused() throws {
        let model = try #require(SimulationModel())
        #expect(model.liveCells().isEmpty)
        model.prepareLaunch()
        let cells = model.liveCells()
        #expect(cells.count == 5)
        let box = try box(cells)
        #expect(box.width == 3 && box.height == 3)
        let size = model.settings.lifeSize
        #expect(abs(box.doubledCenter.x - size) <= 2 && abs(box.doubledCenter.y - size) <= 2)
        #expect(Set(cells.map { Cell(x: $0.x - cells[0].x, y: $0.y - cells[0].y) })
            == Set(Pattern.named("rPentomino")!.cells.map { Cell(x: $0.x - 1, y: $0.y) }))
        #expect(model.settings.playing == false)
    }

    @Test func launchStampsAtTheRestoredBoardSize() throws {
        let model = try #require(SimulationModel())
        model.setLifeSize(256)
        model.prepareLaunch()
        let cells = model.liveCells()
        #expect(cells.count == 5)
        let box = try box(cells)
        #expect(box.width == 3 && box.height == 3)
        #expect(abs(box.doubledCenter.x - 256) <= 2 && abs(box.doubledCenter.y - 256) <= 2)
        #expect(cells.allSatisfy { $0.x > 100 && $0.y > 100 })
    }

    @Test func pressingPlayAfterLaunchReleasesActors() async throws {
        let model = try #require(SimulationModel())
        model.prepareLaunch()
        #expect(try await !runUntilActorsLive(model, seconds: 0.5))
        #expect(model.liveCells().count == 5) // paused: still the first generation
        model.togglePlaying()
        #expect(model.settings.playing)
        #expect(try await runUntilActorsLive(model, seconds: 5))
    }

    @Test func spaceRunsTheAppWithoutClickingFirst() async throws {
        let model = try #require(SimulationModel())
        let window = NSWindow(contentRect: NSRect(x: 50, y: 50, width: 1200, height: 800), styleMask: .titled, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: ContentView(model: model, context: gpu))
        window.orderFront(nil)
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(300))
        let space = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                                                  windowNumber: window.windowNumber, context: nil, characters: " ",
                                                  charactersIgnoringModifiers: " ", isARepeat: false, keyCode: 49))
        window.sendEvent(space)
        #expect(model.settings.playing)
    }

    /// Whether any pixel of the trail has color.
    func trailHasColor(_ model: SimulationModel) -> Bool {
        let pixels = readTexture(model.sim.trail).pixels
        return stride(from: 0, to: pixels.count, by: 4).contains { pixels[$0] != 0 || pixels[$0 + 1] != 0 || pixels[$0 + 2] != 0 }
    }

    @Test func clearActorsAndTrailClearsBoth() async throws {
        let model = try #require(SimulationModel())
        model.prepareLaunch()
        model.togglePlaying()
        #expect(try await runUntilActorsLive(model, seconds: 5))
        model.togglePlaying() // paused, so Life releases no more
        try await Task.sleep(for: .milliseconds(100))
        model.advance(dtMs: 40)
        #expect(model.sim.readCounters().aliveCount > 0)
        #expect(trailHasColor(model))

        model.clearActorsAndTrail()
        model.advance(dtMs: 40)
        #expect(model.sim.readCounters().aliveCount == 0)
        #expect(!trailHasColor(model))
    }

    @Test func aDebugScriptCanPressPlayAndSetThePool() async throws {
        let model = try #require(SimulationModel())
        var wait = 3.0
        await DebugSnapshot.perform("play", on: model, wait: &wait)
        #expect(model.settings.playing)
        let pool = try #require(model.poolSizes.first)
        await DebugSnapshot.perform("pool=\(pool)", on: model, wait: &wait)
        #expect(model.settings.poolSize == pool)
        await DebugSnapshot.perform("pool=3", on: model, wait: &wait) // not a pool size
        #expect(model.settings.poolSize == pool)
        #expect(wait == 3)
        await DebugSnapshot.perform("wait=7", on: model, wait: &wait)
        #expect(wait == 7)
    }

    @Test func aDebugScriptCanWiggleASlider() async throws {
        let model = try #require(SimulationModel())
        let start = model.params.directionRandomization
        var seen: Set<Double> = []
        model.params.didChange = { _, new in seen.insert(new.directionRandomization) }
        var wait = 3.0
        await DebugSnapshot.perform("wiggle", on: model, wait: &wait)
        try await Task.sleep(for: .milliseconds(300))
        DebugSnapshot.wiggle?.cancel()
        DebugSnapshot.wiggle = nil
        #expect(seen.count == 2) // back and forth between two values
        #expect(seen.allSatisfy { abs($0 - start) < 0.011 })
    }

    @Test func theHangWatchReportsMainThreadStalls() async throws {
        let watch = HangWatch()
        try await Task.sleep(for: .milliseconds(100))
        usleep(200_000) // a stall
        try await Task.sleep(for: .milliseconds(100))
        let lines = watch.stop().split(separator: "\n")
        let first = try #require(lines.first)
        let fields = first.split(separator: " ").map { $0.split(separator: "=") }
        #expect(fields.map { String($0[0]) } == ["stalls", "worst", "seconds"])
        let stalls = try #require(Int(fields[0][1]))
        let worst = try #require(Int(fields[1][1]))
        #expect(stalls >= 1 && lines.count == stalls + 1)
        #expect(worst >= 190)
        #expect(lines.dropFirst().compactMap { Int($0) }.max() == worst)
    }
}
