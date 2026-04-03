import CoreLocation
import Foundation

struct FetchCandidatePlacesUseCase {
    private let placeRepository: PlaceRepository

    init(placeRepository: PlaceRepository) {
        self.placeRepository = placeRepository
    }

    func execute(category: MeetupCategory, center: CLLocationCoordinate2D) async throws -> [Place] {
        try await placeRepository.fetchCandidatePlaces(category: category, around: center)
    }
}
