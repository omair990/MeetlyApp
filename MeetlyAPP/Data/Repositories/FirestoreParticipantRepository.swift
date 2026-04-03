import Foundation
#if canImport(FirebaseFirestore)
@preconcurrency import FirebaseFirestore
#endif

struct FirestoreParticipantRepository: ParticipantRepository {
    func fetchParticipants(meetupId: String) async throws -> [Participant] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await participantsCollection(meetupId: meetupId).getDocuments()
        return snapshot.documents.compactMap(Self.makeParticipant)
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "participant fetch")
        #endif
    }

    func streamParticipants(meetupId: String) async -> AsyncThrowingStream<[Participant], Error> {
        #if canImport(FirebaseFirestore)
        AsyncThrowingStream { continuation in
            let listener = participantsCollection(meetupId: meetupId)
                .addSnapshotListener { snapshot, error in
                    if let error {
                        continuation.finish(throwing: error)
                        return
                    }

                    guard let snapshot else {
                        continuation.finish(throwing: BackendConfigurationError.firebaseNotConfigured(feature: "participant listener"))
                        return
                    }

                    continuation.yield(snapshot.documents.compactMap(Self.makeParticipant))
                }

            continuation.onTermination = { _ in
                listener.remove()
            }
        }
        #else
        AsyncThrowingStream { continuation in
            continuation.finish(throwing: BackendConfigurationError.firebaseNotConfigured(feature: "participant listener"))
        }
        #endif
    }

    func upsertParticipant(_ participant: Participant) async throws {
        #if canImport(FirebaseFirestore)
        try await participantsCollection(meetupId: participant.meetupId)
            .document(participant.id)
            .setData([
                "meetupId": participant.meetupId,
                "userId": participant.userId,
                "inviteStatus": participant.inviteStatus.rawValue,
                "travelMode": participant.travelMode?.rawValue as Any,
                "latitude": participant.latitude as Any,
                "longitude": participant.longitude as Any,
                "maxTravelTimeMinutes": participant.maxTravelTimeMinutes as Any
            ], merge: true)
        #else
        throw BackendConfigurationError.firebaseNotConfigured(feature: "participant persistence")
        #endif
    }
}

#if canImport(FirebaseFirestore)
private extension FirestoreParticipantRepository {
    func participantsCollection(meetupId: String) -> CollectionReference {
        Firestore.firestore()
            .collection("meetups")
            .document(meetupId)
            .collection("participants")
    }

    nonisolated static func makeParticipant(from document: QueryDocumentSnapshot) -> Participant? {
        let data = document.data()
        guard
            let meetupId = data["meetupId"] as? String,
            let userId = data["userId"] as? String,
            let inviteStatusRawValue = data["inviteStatus"] as? String,
            let inviteStatus = InviteStatus(rawValue: inviteStatusRawValue)
        else {
            return nil
        }

        let travelMode = (data["travelMode"] as? String).flatMap(TravelMode.init(rawValue:))
        return Participant(
            id: document.documentID,
            meetupId: meetupId,
            userId: userId,
            inviteStatus: inviteStatus,
            travelMode: travelMode,
            latitude: data["latitude"] as? Double,
            longitude: data["longitude"] as? Double,
            maxTravelTimeMinutes: data["maxTravelTimeMinutes"] as? Double
        )
    }
}
#endif
