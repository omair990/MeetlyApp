import Foundation

protocol OptimizationRepository {
    func findBestPlace(
        participants: [Participant],
        places: [Place]
    ) -> (best: PlaceRecommendation?, ranked: [PlaceRecommendation])
}
