import Foundation

struct DeleteMeetupUseCase {
    private let meetupRepository: MeetupRepository

    init(meetupRepository: MeetupRepository) {
        self.meetupRepository = meetupRepository
    }

    func execute(meetupId: String) async throws {
        try await meetupRepository.deleteMeetup(meetupId: meetupId)
    }
}
