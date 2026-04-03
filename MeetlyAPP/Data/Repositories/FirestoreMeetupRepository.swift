import Foundation
#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

struct FirestoreMeetupRepository: MeetupRepository {
    func createMeetup(
        title: String,
        category: MeetupCategory,
        hostId: String,
        scheduledAt: Date
    ) async throws -> Meetup {
        #if canImport(FirebaseFirestore)
        let meetup = Meetup(
            id: UUID().uuidString,
            hostId: hostId,
            title: title,
            category: category,
            createdAt: Date(),
            scheduledAt: scheduledAt,
            status: "active"
        )

        try await collection.document(meetup.id).setData([
            "hostId": meetup.hostId,
            "title": meetup.title,
            "category": meetup.category.rawValue,
            "createdAt": Timestamp(date: meetup.createdAt),
            "scheduledAt": Timestamp(date: meetup.scheduledAt),
            "status": meetup.status
        ])

        return meetup
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "meetup creation")
        #endif
    }

    func fetchMeetups(for userId: String) async throws -> [Meetup] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await collection
            .whereField("hostId", isEqualTo: userId)
            .getDocuments()

        return snapshot.documents.compactMap(Self.makeMeetup)
            .sorted { $0.createdAt > $1.createdAt }
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "meetup fetch")
        #endif
    }

    func deleteMeetup(meetupId: String) async throws {
        #if canImport(FirebaseFirestore)
        try await collection.document(meetupId).delete()
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "meetup delete")
        #endif
    }
}

#if canImport(FirebaseFirestore)
private extension FirestoreMeetupRepository {
    var collection: CollectionReference {
        Firestore.firestore().collection("meetups")
    }

    static func makeMeetup(from document: QueryDocumentSnapshot) -> Meetup? {
        let data = document.data()
        guard
            let hostId = data["hostId"] as? String,
            let title = data["title"] as? String,
            let categoryRawValue = data["category"] as? String,
            let category = MeetupCategory(rawValue: categoryRawValue),
            let status = data["status"] as? String
        else {
            return nil
        }

        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        let scheduledAt = (data["scheduledAt"] as? Timestamp)?.dateValue() ?? createdAt
        return Meetup(
            id: document.documentID,
            hostId: hostId,
            title: title,
            category: category,
            createdAt: createdAt,
            scheduledAt: scheduledAt,
            status: status
        )
    }
}
#endif
