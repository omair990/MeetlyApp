import Foundation

struct MeetupResult: Identifiable, Codable {
    let id: String
    let meetupId: String
    let selectedPlace: Place
    let alternatives: [Place]
    let score: Double
}
