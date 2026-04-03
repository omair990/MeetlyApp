import Foundation

struct CreateMeetupUseCase {
    private let meetupRepository: MeetupRepository

    init(meetupRepository: MeetupRepository) {
        self.meetupRepository = meetupRepository
    }

    func execute(
        title: String,
        category: MeetupCategory,
        hostId: String,
        scheduledAt: Date
    ) async throws -> Meetup {
        try await meetupRepository.createMeetup(
            title: title,
            category: category,
            hostId: hostId,
            scheduledAt: scheduledAt
        )
    }
}
