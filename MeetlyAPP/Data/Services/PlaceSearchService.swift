import CoreLocation
import Foundation
import MapKit

struct PlaceSearchService {
    func searchPlaces(
        category: MeetupCategory,
        center: CLLocationCoordinate2D
    ) async throws -> [Place] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = category.rawValue
        request.region = MKCoordinateRegion(
            center: center,
            latitudinalMeters: 10_000,
            longitudinalMeters: 10_000
        )

        let response = try await MKLocalSearch(request: request).start()

        return response.mapItems.map { item in
            let coordinate = item.location.coordinate

            return Place(
                id: "\(coordinate.latitude),\(coordinate.longitude)",
                name: item.name ?? "Unknown",
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                category: category
            )
        }
    }
}
