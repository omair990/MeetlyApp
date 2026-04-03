import Foundation
#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

protocol PushNotificationService {
    func sendInviteNotification(meetupId: String, recipientIds: [String], category: MeetupCategory) async throws
}

struct FCMNotificationService: PushNotificationService {
    func sendInviteNotification(
        meetupId: String,
        recipientIds: [String],
        category: MeetupCategory
    ) async throws {
        #if canImport(FirebaseFirestore)
        let payload: [String: Any] = [
            "type": "invite",
            "meetupId": meetupId,
            "recipientIds": recipientIds,
            "category": category.rawValue,
            "createdAt": Timestamp(date: Date())
        ]

        try await Firestore.firestore()
            .collection("notificationRequests")
            .document(UUID().uuidString)
            .setData(payload)
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "push notifications")
        #endif
    }
}
