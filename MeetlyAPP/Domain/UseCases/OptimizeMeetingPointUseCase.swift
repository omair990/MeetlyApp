import Foundation

struct OptimizeMeetingPointUseCase {
    private let optimizationRepository: OptimizationRepository

    init(optimizationRepository: OptimizationRepository) {
        self.optimizationRepository = optimizationRepository
    }

    func execute(
        participants: [Participant],
        places: [Place]
    ) -> (best: PlaceRecommendation?, ranked: [PlaceRecommendation]) {
        optimizationRepository.findBestPlace(participants: participants, places: places)
    }
}
