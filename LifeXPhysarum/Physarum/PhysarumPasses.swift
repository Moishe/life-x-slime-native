import Metal

/// The Physarum GPU passes, each encoded into a caller's command buffer.
/// `PhysarumSim` strings them together into a step; tests run them one at a time.
final class PhysarumPasses {
    private let context: MetalContext
    private let agentPipeline: MTLComputePipelineState
    private let injectPipeline: MTLComputePipelineState
    private let diffusePipeline: MTLComputePipelineState
    private let depositPipeline: MTLComputePipelineState
    private let heightPipeline: MTLComputePipelineState

    init(context: MetalContext) {
        self.context = context
        agentPipeline = context.computePipeline("agent_step")
        injectPipeline = context.computePipeline("inject")
        diffusePipeline = context.computePipeline("diffuse")
        depositPipeline = context.computePipeline("deposit")
        heightPipeline = context.computePipeline("fold_height")
    }

    /// Blurs and fades `source` into `target` (ping-pong).
    func encodeDiffuse(_ commandBuffer: MTLCommandBuffer, fade: FadeParams, source: MTLTexture, target: MTLTexture) {
        var fade = fade
        let encoder = commandBuffer.makeComputeCommandEncoder()!
        encoder.label = "diffuse"
        encoder.setComputePipelineState(diffusePipeline)
        encoder.setBytes(&fade, length: MemoryLayout<FadeParams>.stride, index: 0)
        encoder.setTexture(source, index: 0)
        encoder.setTexture(target, index: 1)
        encoder.dispatchThreads(MTLSize(width: source.width, height: source.height, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
        encoder.endEncoding()
    }

    /// Moves, kills/respawns, steers and reproduces every actor slot. `density`
    /// holds a UInt32 per field pixel, zeroed when `params.crowdingLimit` is on.
    func encodeAgents(
        _ commandBuffer: MTLCommandBuffer, params: SimParams, actors: MTLBuffer, children: MTLBuffer,
        counters: MTLBuffer, density: MTLBuffer, trail: MTLTexture
    ) {
        var params = params
        let encoder = commandBuffer.makeComputeCommandEncoder()!
        encoder.label = "agents"
        encoder.setComputePipelineState(agentPipeline)
        encoder.setBytes(&params, length: MemoryLayout<SimParams>.stride, index: 0)
        encoder.setBuffer(actors, offset: 0, index: 1)
        encoder.setBuffer(children, offset: 0, index: 2)
        encoder.setBuffer(counters, offset: 0, index: 3)
        encoder.setBuffer(density, offset: 0, index: 4)
        encoder.setTexture(trail, index: 0)
        encoder.dispatchThreads(MTLSize(width: Int(params.poolSize), height: 1, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: 256, height: 1, depth: 1))
        encoder.endEncoding()
    }

    /// Copies `params.spawnCount` spawns and this step's queued children into the ring.
    func encodeInject(
        _ commandBuffer: MTLCommandBuffer, params: SimParams, actors: MTLBuffer, spawns: MTLBuffer,
        children: MTLBuffer, counters: MTLBuffer
    ) {
        let items = Int(params.spawnCount + params.maxChildren)
        guard items > 0 else { return }
        var params = params
        let encoder = commandBuffer.makeComputeCommandEncoder()!
        encoder.label = "inject"
        encoder.setComputePipelineState(injectPipeline)
        encoder.setBytes(&params, length: MemoryLayout<SimParams>.stride, index: 0)
        encoder.setBuffer(actors, offset: 0, index: 1)
        encoder.setBuffer(spawns, offset: 0, index: 2)
        encoder.setBuffer(children, offset: 0, index: 3)
        encoder.setBuffer(counters, offset: 0, index: 4)
        encoder.dispatchThreads(MTLSize(width: items, height: 1, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: 256, height: 1, depth: 1))
        encoder.endEncoding()
    }

    /// Writes each alive actor's deposit color into the trail, replacing what was
    /// there, and adds one per actor to `pile` (a UInt32 per field pixel, which
    /// the caller zeroes before the step).
    /// (A compute pass: rasterizing a million scattered points is far slower on tile-based GPUs.)
    func encodeDeposit(_ commandBuffer: MTLCommandBuffer, params: SimParams, actors: MTLBuffer, target: MTLTexture, pile: MTLBuffer) {
        var params = params
        let encoder = commandBuffer.makeComputeCommandEncoder()!
        encoder.label = "deposit"
        encoder.setComputePipelineState(depositPipeline)
        encoder.setBytes(&params, length: MemoryLayout<SimParams>.stride, index: 0)
        encoder.setBuffer(actors, offset: 0, index: 1)
        encoder.setBuffer(pile, offset: 0, index: 2)
        encoder.setTexture(target, index: 0)
        encoder.dispatchThreads(MTLSize(width: Int(params.poolSize), height: 1, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: 256, height: 1, depth: 1))
        encoder.endEncoding()
    }

    /// Folds a step's pile counts into the persistent, decaying height field
    /// (one Float per field pixel, row-major).
    func encodeHeight(_ commandBuffer: MTLCommandBuffer, params: HeightParams, pile: MTLBuffer, height: MTLBuffer) {
        var params = params
        let encoder = commandBuffer.makeComputeCommandEncoder()!
        encoder.label = "height"
        encoder.setComputePipelineState(heightPipeline)
        encoder.setBytes(&params, length: MemoryLayout<HeightParams>.stride, index: 0)
        encoder.setBuffer(pile, offset: 0, index: 1)
        encoder.setBuffer(height, offset: 0, index: 2)
        encoder.dispatchThreads(MTLSize(width: Int(params.width), height: Int(params.height), depth: 1),
                                threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
        encoder.endEncoding()
    }
}
