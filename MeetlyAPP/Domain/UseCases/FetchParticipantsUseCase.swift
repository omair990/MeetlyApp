import Foundation

struct FetchParticipantsUseCase {
    private let participantRepository: ParticipantRepository

    init(participantRepository: ParticipantRepository) {
        self.participantRepository = participantRepository
    }

    func execute(meetupId: String) async throws -> [Participant] {
        try await participantRepository.fetchParticipants(meetupId: meetupId)
    }
}
