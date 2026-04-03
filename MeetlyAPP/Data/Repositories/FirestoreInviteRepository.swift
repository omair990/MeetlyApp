import Foundation
#if canImport(FirebaseFirestore)
@preconcurrency import FirebaseFirestore
#endif

struct FirestoreInviteRepository: InviteRepository {
    private let pushNotificationService: PushNotificationService

    init(pushNotificationService: PushNotificationService) {
        self.pushNotificationService = pushNotificationService
    }

    func sendInvites(meetupId: String, senderId: String, recipientIds: [String]) async throws {
        #if canImport(FirebaseFirestore)
        let batch = database.batch()

        for recipientId in recipientIds {
            let inviteId = UUID().uuidString
            let document = invitesCollection.document(inviteId)
            batch.setData([
                "meetupId": meetupId,
                "senderId": senderId,
                "recipientId": recipientId,
                "status": InviteStatus.pending.rawValue,
                "createdAt": Timestamp(date: Date())
            ], forDocument: document)
        }

        try await batch.commit()
        try await pushNotificationService.sendInviteNotification(
            meetupId: meetupId,
            recipientIds: recipientIds,
            category: .custom
        )
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "invite persistence")
        #endif
    }

    func fetchInvites(for recipientIds: [String]) async throws -> [Invite] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await inviteQuery(for: recipientIds).getDocuments()

        return snapshot.documents.compactMap(Self.makeInvite)
            .sorted { $0.createdAt > $1.createdAt }
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "invite fetch")
        #endif
    }

    func streamInvites(for recipientIds: [String]) async -> AsyncThrowingStream<[Invite], Error> {
        #if canImport(FirebaseFirestore)
        AsyncThrowingStream { continuation in
            let listener = inviteQuery(for: recipientIds)
                .addSnapshotListener { snapshot, error in
                    if let error {
                        continuation.finish(throwing: error)
                        return
                    }

                    guard let snapshot else {
                        continuation.finish(throwing: BackendConfigurationError.firebaseNotConfigured(feature: "invite listener"))
                        return
                    }

                    let invites = snapshot.documents
                        .compactMap(Self.makeInvite)
                        .sorted { $0.createdAt > $1.createdAt }
                    continuation.yield(invites)
                }

            continuation.onTermination = { _ in
                listener.remove()
            }
        }
        #else
        AsyncThrowingStream { continuation in
            continuation.finish(throwing: BackendConfigurationError.firebaseNotConfigured(feature: "invite listener"))
        }
        #endif
    }

    func updateInviteStatus(inviteId: String, meetupId: String, status: InviteStatus) async throws {
        #if canImport(FirebaseFirestore)
        try await invitesCollection
            .document(inviteId)
            .updateData(["status": status.rawValue])
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "invite status updates")
        #endif
    }
}

#if canImport(FirebaseFirestore)
private extension FirestoreInviteRepository {
    var database: Firestore {
        Firestore.firestore()
    }

    var invitesCollection: CollectionReference {
        database.collection("invites")
    }

    func inviteQuery(for recipientIds: [String]) -> Query {
        let uniqueRecipientIds = Array(Set(recipientIds)).filter { !$0.isEmpty }
        if uniqueRecipientIds.count <= 1, let recipientId = uniqueRecipientIds.first {
            return invitesCollection.whereField("recipientId", isEqualTo: recipientId)
        }
        return invitesCollection.whereField("recipientId", in: uniqueRecipientIds)
    }

    nonisolated static func makeInvite(from document: QueryDocumentSnapshot) -> Invite? {
        let data = document.data()
        guard
            let meetupId = data["meetupId"] as? String,
            let senderId = data["senderId"] as? String,
            let recipientId = data["recipientId"] as? String,
            let statusRawValue = data["status"] as? String,
            let status = InviteStatus(rawValue: statusRawValue)
        else {
            return nil
        }

        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        return Invite(
            id: document.documentID,
            meetupId: meetupId,
            senderId: senderId,
            recipientId: recipientId,
            status: status,
            createdAt: createdAt
        )
    }
}
#endif
