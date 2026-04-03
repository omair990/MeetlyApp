import Combine
import CoreLocation
import Foundation

@MainActor
final class ResultsViewModel: ObservableObject {
    @Published private(set) var rankedPlaces: [PlaceRecommendation] = []
    @Published private(set) var participants: [Participant] = []
    @Published private(set) var mapCenter: CLLocationCoordinate2D?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let fetchCandidatePlacesUseCase: FetchCandidatePlacesUseCase
    private let streamParticipantsUseCase: StreamParticipantsUseCase
    private let optimizeMeetingPointUseCase: OptimizeMeetingPointUseCase
    private var streamTask: Task<Void, Never>?

    init(
        fetchCandidatePlacesUseCase: FetchCandidatePlacesUseCase,
        streamParticipantsUseCase: StreamParticipantsUseCase,
        optimizeMeetingPointUseCase: OptimizeMeetingPointUseCase
    ) {
        self.fetchCandidatePlacesUseCase = fetchCandidatePlacesUseCase
        self.streamParticipantsUseCase = streamParticipantsUseCase
        self.optimizeMeetingPointUseCase = optimizeMeetingPointUseCase
    }

    func startListening(meetupId: String) {
        streamTask?.cancel()
        isLoading = true
        errorMessage = nil

        streamTask = Task { [weak self] in
            guard let self else { return }

            do {
                let stream = await streamParticipantsUseCase.execute(meetupId: meetupId)
                for try await participants in stream {
                    if Task.isCancelled { break }
                    await refreshRecommendations(for: participants)
                }
            } catch {
                if Task.isCancelled { return }
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    func stopListening() {
        streamTask?.cancel()
        streamTask = nil
    }

    deinit {
        streamTask?.cancel()
    }

    private func refreshRecommendations(for participants: [Participant]) async {
        self.participants = participants

        let locatedParticipants = participants.filter {
            $0.inviteStatus == .accepted &&
            $0.latitude != nil &&
            $0.longitude != nil
        }

        guard let center = centerCoordinate(for: locatedParticipants) else {
            rankedPlaces = []
            mapCenter = nil
            isLoading = false
            return
        }

        mapCenter = center

        do {
            let places = try await fetchCandidatePlacesUseCase.execute(category: .cafe, center: center)
            rankedPlaces = optimizeMeetingPointUseCase.execute(
                participants: participants,
                places: Array(places.prefix(5))
            ).ranked
            isLoading = false
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }

    private func centerCoordinate(for participants: [Participant]) -> CLLocationCoordinate2D? {
        guard !participants.isEmpty else { return nil }

        let latitudes = participants.compactMap(\.latitude)
        let longitudes = participants.compactMap(\.longitude)

        guard !latitudes.isEmpty, !longitudes.isEmpty else { return nil }

        let averageLatitude = latitudes.reduce(0, +) / Double(latitudes.count)
        let averageLongitude = longitudes.reduce(0, +) / Double(longitudes.count)

        return CLLocationCoordinate2D(latitude: averageLatitude, longitude: averageLongitude)
    }
}
