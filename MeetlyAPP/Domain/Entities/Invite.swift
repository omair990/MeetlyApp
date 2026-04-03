import Foundation

struct Invite: Identifiable, Codable {
    let id: String
    let meetupId: String
    let senderId: String
    let recipientId: String
    let status: InviteStatus
    let createdAt: Date
}
