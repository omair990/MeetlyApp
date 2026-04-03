import Combine
import Foundation

@MainActor
final class AppDIContainer: ObservableObject {
    let runtimeMode: AppRuntimeMode
    let authRepository: AuthRepository
    let meetupRepository: MeetupRepository
    let inviteRepository: InviteRepository
    let participantRepository: ParticipantRepository
    let placeRepository: PlaceRepository
    let optimizationRepository: OptimizationRepository
    let locationManager: AppLocationManager

    init(runtimeMode: AppRuntimeMode? = nil) {
        let runtimeMode = runtimeMode ?? .default
        self.runtimeMode = runtimeMode

        let authRepository: AuthRepository
        let meetupRepository: MeetupRepository
        let inviteRepository: InviteRepository
        let participantRepository: ParticipantRepository
        let placeSearchService = PlaceSearchService()
        let optimizationEngine = OptimizationEngine()
        let pushNotificationService = FCMNotificationService()

        switch runtimeMode {
        case .demo:
            authRepository = MockAuthRepository()
            meetupRepository = InMemoryMeetupRepository()
            inviteRepository = InMemoryInviteRepository()
            participantRepository = InMemoryParticipantRepository()
        case .firebase:
            authRepository = FirebaseAuthRepository()
            meetupRepository = FirestoreMeetupRepository()
            inviteRepository = FirestoreInviteRepository(pushNotificationService: pushNotificationService)
            participantRepository = FirestoreParticipantRepository()
        }

        self.meetupRepository = meetupRepository
        self.inviteRepository = inviteRepository
        self.participantRepository = participantRepository
        self.authRepository = authRepository
        placeRepository = MapKitPlaceRepository(placeSearchService: placeSearchService)
        optimizationRepository = DefaultOptimizationRepository(optimizationEngine: optimizationEngine)
        locationManager = AppLocationManager()
    }
}
