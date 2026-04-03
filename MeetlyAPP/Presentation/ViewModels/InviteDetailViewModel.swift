import Combine
import CoreLocation
import Foundation

@MainActor
final class InviteDetailViewModel: ObservableObject {
    @Published var selectedTravelMode: TravelMode = .car
    @Published var maxTravelTimeMinutes: Double = 30
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var statusMessage: String?

    private let updateInviteStatusUseCase: UpdateInviteStatusUseCase
    private let saveParticipantPreferencesUseCase: SaveParticipantPreferencesUseCase
    private let fetchParticipantsUseCase: FetchParticipantsUseCase

    init(
        updateInviteStatusUseCase: UpdateInviteStatusUseCase,
        saveParticipantPreferencesUseCase: SaveParticipantPreferencesUseCase,
        fetchParticipantsUseCase: FetchParticipantsUseCase
    ) {
        self.updateInviteStatusUseCase = updateInviteStatusUseCase
        self.saveParticipantPreferencesUseCase = saveParticipantPreferencesUseCase
        self.fetchParticipantsUseCase = fetchParticipantsUseCase
    }

    func acceptInvite(
        invite: Invite,
        currentUserId: String,
        coordinate: CLLocationCoordinate2D?
    ) async {
        guard let coordinate else {
            errorMessage = "Location is required before accepting an invite."
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await updateInviteStatusUseCase.execute(
                inviteId: invite.id,
                meetupId: invite.meetupId,
                status: .accepted
            )

            let existingParticipant = try await fetchParticipantsUseCase.execute(meetupId: invite.meetupId)
                .first(where: { $0.userId == currentUserId })

            let participant = Participant(
                id: existingParticipant?.id ?? "participant_\(currentUserId)",
                meetupId: invite.meetupId,
                userId: currentUserId,
                inviteStatus: .accepted,
                travelMode: selectedTravelMode,
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                maxTravelTimeMinutes: maxTravelTimeMinutes
            )

            try await saveParticipantPreferencesUseCase.execute(participant: participant)
            statusMessage = "Invite accepted and participant preferences saved."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func rejectInvite(invite: Invite) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await updateInviteStatusUseCase.execute(
                inviteId: invite.id,
                meetupId: invite.meetupId,
                status: .rejected
            )
            statusMessage = "Invite rejected."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
