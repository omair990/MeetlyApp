import Foundation

struct Place: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    let category: MeetupCategory
}
