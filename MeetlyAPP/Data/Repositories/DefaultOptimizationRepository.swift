import Foundation

struct DefaultOptimizationRepository: OptimizationRepository {
    private let optimizationEngine: OptimizationEngine

    init(optimizationEngine: OptimizationEngine) {
        self.optimizationEngine = optimizationEngine
    }

    func findBestPlace(
        participants: [Participant],
        places: [Place]
    ) -> (best: PlaceRecommendation?, ranked: [PlaceRecommendation]) {
        optimizationEngine.findBestPlace(participants: participants, places: places)
    }
}
