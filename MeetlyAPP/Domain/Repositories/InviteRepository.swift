import Foundation

protocol InviteRepository {
    func sendInvites(meetupId: String, senderId: String, recipientIds: [String]) async throws
    func fetchInvites(for recipientIds: [String]) async throws -> [Invite]
    func streamInvites(for recipientIds: [String]) async -> AsyncThrowingStream<[Invite], Error>
    func updateInviteStatus(inviteId: String, meetupId: String, status: InviteStatus) async throws
}
