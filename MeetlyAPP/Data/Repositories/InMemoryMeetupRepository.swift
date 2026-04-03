import Foundation

actor InMemoryMeetupRepository: MeetupRepository {
    private var meetups: [Meetup] = [
        Meetup(
            id: "demo_meetup_001",
            hostId: "host_001",
            title: "Coffee Catch-up",
            category: .cafe,
            createdAt: Date(),
            scheduledAt: Date().addingTimeInterval(60 * 60 * 24),
            status: "active"
        )
    ]

    func createMeetup(
        title: String,
        category: MeetupCategory,
        hostId: String,
        scheduledAt: Date
    ) async throws -> Meetup {
        let meetup = Meetup(
            id: UUID().uuidString,
            hostId: hostId,
            title: title,
            category: category,
            createdAt: Date(),
            scheduledAt: scheduledAt,
            status: "active"
        )
        meetups.append(meetup)
        return meetup
    }

    func fetchMeetups(for userId: String) async throws -> [Meetup] {
        meetups
            .filter { $0.hostId == userId }
            .sorted { $0.scheduledAt < $1.scheduledAt }
    }

    func deleteMeetup(meetupId: String) async throws {
        meetups.removeAll { $0.id == meetupId }
    }
}
