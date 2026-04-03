import Foundation

struct FetchMeetupsUseCase {
    private let meetupRepository: MeetupRepository

    init(meetupRepository: MeetupRepository) {
        self.meetupRepository = meetupRepository
    }

    func execute(userId: String) async throws -> [Meetup] {
        try await meetupRepository.fetchMeetups(for: userId)
    }
}
