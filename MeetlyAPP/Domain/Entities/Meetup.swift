import Foundation

struct Meetup: Identifiable, Codable {
    let id: String
    let hostId: String
    let title: String
    let category: MeetupCategory
    let createdAt: Date
    let scheduledAt: Date
    let status: String
}
