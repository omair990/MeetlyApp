import Foundation

struct StreamInvitesUseCase {
    private let inviteRepository: InviteRepository

    init(inviteRepository: InviteRepository) {
        self.inviteRepository = inviteRepository
    }

    func execute(recipientIds: [String]) async -> AsyncThrowingStream<[Invite], Error> {
        await inviteRepository.streamInvites(for: recipientIds)
    }
}
