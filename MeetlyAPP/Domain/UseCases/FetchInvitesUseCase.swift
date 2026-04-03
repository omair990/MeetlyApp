import Foundation

struct FetchInvitesUseCase {
    private let inviteRepository: InviteRepository

    init(inviteRepository: InviteRepository) {
        self.inviteRepository = inviteRepository
    }

    func execute(recipientIds: [String]) async throws -> [Invite] {
        try await inviteRepository.fetchInvites(for: recipientIds)
    }
}
