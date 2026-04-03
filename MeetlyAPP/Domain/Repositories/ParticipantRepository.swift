import Foundation

protocol ParticipantRepository {
    func fetchParticipants(meetupId: String) async throws -> [Participant]
    func streamParticipants(meetupId: String) async -> AsyncThrowingStream<[Participant], Error>
    func upsertParticipant(_ participant: Participant) async throws
}
