import Foundation

struct SaveParticipantPreferencesUseCase {
    private let participantRepository: ParticipantRepository

    init(participantRepository: ParticipantRepository) {
        self.participantRepository = participantRepository
    }

    func execute(participant: Participant) async throws {
        try await participantRepository.upsertParticipant(participant)
    }
}
