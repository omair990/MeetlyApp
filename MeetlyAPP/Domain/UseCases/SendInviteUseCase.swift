import Foundation

struct SendInviteUseCase {
    private let inviteRepository: InviteRepository

    init(inviteRepository: InviteRepository) {
        self.inviteRepository = inviteRepository
    }

    func execute(meetupId: String, senderId: String, recipientIds: [String]) async throws {
        try await inviteRepository.sendInvites(
            meetupId: meetupId,
            senderId: senderId,
            recipientIds: recipientIds
        )
    }
}
