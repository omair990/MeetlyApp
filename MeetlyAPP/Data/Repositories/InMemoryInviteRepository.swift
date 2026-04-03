import Foundation

actor InMemoryInviteRepository: InviteRepository {
    private var invites: [Invite] = [
        Invite(
            id: UUID().uuidString,
            meetupId: "demo_meetup_001",
            senderId: "host_001",
            recipientId: "host_001",
            status: .pending,
            createdAt: Date()
        )
    ]
    private var inviteContinuations: [UUID: (recipientIds: [String], continuation: AsyncThrowingStream<[Invite], Error>.Continuation)] = [:]

    func sendInvites(meetupId: String, senderId: String, recipientIds: [String]) async throws {
        let newInvites = recipientIds.map { recipientId in
            Invite(
                id: UUID().uuidString,
                meetupId: meetupId,
                senderId: senderId,
                recipientId: recipientId,
                status: .pending,
                createdAt: Date()
            )
        }

        invites.append(contentsOf: newInvites)
        await broadcastInviteChanges()
    }

    func fetchInvites(for recipientIds: [String]) async throws -> [Invite] {
        invites
            .filter { recipientIds.contains($0.recipientId) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func streamInvites(for recipientIds: [String]) async -> AsyncThrowingStream<[Invite], Error> {
        AsyncThrowingStream { continuation in
            let token = UUID()
            inviteContinuations[token] = (recipientIds: recipientIds, continuation: continuation)

            Task {
                let currentInvites = try await fetchInvites(for: recipientIds)
                continuation.yield(currentInvites)
            }

            continuation.onTermination = { _ in
                Task {
                    await self.removeInviteContinuation(token: token)
                }
            }
        }
    }

    func updateInviteStatus(inviteId: String, meetupId: String, status: InviteStatus) async throws {
        guard let index = invites.firstIndex(where: { $0.id == inviteId && $0.meetupId == meetupId }) else {
            return
        }

        let invite = invites[index]
        invites[index] = Invite(
            id: invite.id,
            meetupId: invite.meetupId,
            senderId: invite.senderId,
            recipientId: invite.recipientId,
            status: status,
            createdAt: invite.createdAt
        )
        await broadcastInviteChanges()
    }

    private func broadcastInviteChanges() async {
        for entry in inviteContinuations.values {
            let userInvites = invites
                .filter { entry.recipientIds.contains($0.recipientId) }
                .sorted { $0.createdAt > $1.createdAt }
            entry.continuation.yield(userInvites)
        }
    }

    private func removeInviteContinuation(token: UUID) {
        inviteContinuations[token] = nil
    }
}
