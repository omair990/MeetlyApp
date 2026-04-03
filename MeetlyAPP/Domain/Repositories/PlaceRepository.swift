import CoreLocation
import Foundation

protocol PlaceRepository {
    func fetchCandidatePlaces(
        category: MeetupCategory,
        around coordinate: CLLocationCoordinate2D
    ) async throws -> [Place]
}
