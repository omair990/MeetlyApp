import Foundation

struct StreamParticipantsUseCase {
    private let participantRepository: ParticipantRepository

    init(participantRepository: ParticipantRepository) {
        self.participantRepository = participantRepository
    }

    func execute(meetupId: String) async -> AsyncThrowingStream<[Participant], Error> {
        await participantRepository.streamParticipants(meetupId: meetupId)
    }
}
