import Foundation

actor InMemoryParticipantRepository: ParticipantRepository {
    private var participantsByMeetup: [String: [Participant]] = [:]
    private var participantContinuations: [UUID: (meetupId: String, continuation: AsyncThrowingStream<[Participant], Error>.Continuation)] = [:]

    init() {
        participantsByMeetup["demo_meetup_001"] = [
            Participant(
                id: "participant_host_001",
                meetupId: "demo_meetup_001",
                userId: "host_001",
                inviteStatus: .accepted,
                travelMode: .car,
                latitude: 37.7749,
                longitude: -122.4194,
                maxTravelTimeMinutes: 30
            ),
            Participant(
                id: "participant_friend_001",
                meetupId: "demo_meetup_001",
                userId: "friend_001",
                inviteStatus: .accepted,
                travelMode: .transit,
                latitude: 37.7849,
                longitude: -122.4094,
                maxTravelTimeMinutes: 35
            )
        ]
    }

    func fetchParticipants(meetupId: String) async throws -> [Participant] {
        participantsByMeetup[meetupId] ?? []
    }

    func streamParticipants(meetupId: String) async -> AsyncThrowingStream<[Participant], Error> {
        AsyncThrowingStream { continuation in
            let token = UUID()
            participantContinuations[token] = (meetupId: meetupId, continuation: continuation)

            Task {
                let currentParticipants = try await fetchParticipants(meetupId: meetupId)
                continuation.yield(currentParticipants)
            }

            continuation.onTermination = { _ in
                Task {
                    await self.removeParticipantContinuation(token: token)
                }
            }
        }
    }

    func upsertParticipant(_ participant: Participant) async throws {
        var participants = participantsByMeetup[participant.meetupId] ?? []

        if let index = participants.firstIndex(where: { $0.id == participant.id || $0.userId == participant.userId }) {
            participants[index] = participant
        } else {
            participants.append(participant)
        }

        participantsByMeetup[participant.meetupId] = participants
        await broadcastParticipantChanges(meetupId: participant.meetupId)
    }

    private func broadcastParticipantChanges(meetupId: String) async {
        let participants = participantsByMeetup[meetupId] ?? []
        for entry in participantContinuations.values where entry.meetupId == meetupId {
            entry.continuation.yield(participants)
        }
    }

    private func removeParticipantContinuation(token: UUID) {
        participantContinuations[token] = nil
    }
}
