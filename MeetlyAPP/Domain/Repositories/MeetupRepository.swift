import Foundation

protocol MeetupRepository {
    func createMeetup(
        title: String,
        category: MeetupCategory,
        hostId: String,
        scheduledAt: Date
    ) async throws -> Meetup
    func fetchMeetups(for userId: String) async throws -> [Meetup]
    func deleteMeetup(meetupId: String) async throws
}
