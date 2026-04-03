import Foundation

struct UpdateInviteStatusUseCase {
    private let inviteRepository: InviteRepository

    init(inviteRepository: InviteRepository) {
        self.inviteRepository = inviteRepository
    }

    func execute(inviteId: String, meetupId: String, status: InviteStatus) async throws {
        try await inviteRepository.updateInviteStatus(inviteId: inviteId, meetupId: meetupId, status: status)
    }
}
