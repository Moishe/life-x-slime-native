/// The values a style holds (World, Colony and Look), for telling whether any
/// has changed. A style never holds the source's settings.
struct StyleValues: Equatable {
    private var poolSize: Int
    private var palette: String
    private var colorCount: Int
    private var physarumOpacity: Double
    private var lifeOpacity: Double
    private var relief: Double
    private var reliefHeight: Double
    private var lightAngle: Double
    private var lightElevation: Double
    private var heightGain: Double
    private var heightDecay: Double
    private var physarum: PhysarumParams

    init(_ s: AppSettings, _ p: PhysarumParams) {
        poolSize = s.poolSize
        palette = s.palette
        colorCount = s.colorCount
        physarumOpacity = s.physarumOpacity
        lifeOpacity = s.lifeOpacity
        relief = s.relief
        reliefHeight = s.reliefHeight
        lightAngle = s.lightAngle
        lightElevation = s.lightElevation
        heightGain = s.heightGain
        heightDecay = s.heightDecay
        physarum = p
    }
}
