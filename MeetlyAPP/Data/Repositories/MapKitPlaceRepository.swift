import CoreLocation
import Foundation

struct MapKitPlaceRepository: PlaceRepository {
    private let placeSearchService: PlaceSearchService

    init(placeSearchService: PlaceSearchService) {
        self.placeSearchService = placeSearchService
    }

    func fetchCandidatePlaces(
        category: MeetupCategory,
        around coordinate: CLLocationCoordinate2D
    ) async throws -> [Place] {
        try await placeSearchService.searchPlaces(category: category, center: coordinate)
    }
}
