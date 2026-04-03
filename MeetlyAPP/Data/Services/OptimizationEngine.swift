import CoreLocation
import Foundation

struct OptimizationEngine {
    func findBestPlace(
        participants: [Participant],
        places: [Place]
    ) -> (best: PlaceRecommendation?, ranked: [PlaceRecommendation]) {
        let validParticipants = participants.filter {
            $0.inviteStatus == .accepted &&
            $0.latitude != nil &&
            $0.longitude != nil &&
            $0.travelMode != nil
        }

        guard !validParticipants.isEmpty else {
            return (nil, [])
        }

        let recommendations = places.map { place in
            let travelTimes = validParticipants.map { participant in
                estimatedTravelTime(for: participant, to: place)
            }
            let totalTravelTime = travelTimes.reduce(0, +)
            let maxTravelTime = travelTimes.max() ?? 0
            let minTravelTime = travelTimes.min() ?? 0
            let fairnessGap = maxTravelTime - minTravelTime
            let exceededParticipantLimitCount = zip(validParticipants, travelTimes)
                .reduce(into: 0) { count, pair in
                    let (participant, travelTime) = pair
                    guard let maxTravelTimeMinutes = participant.maxTravelTimeMinutes else { return }
                    if travelTime > maxTravelTimeMinutes {
                        count += 1
                    }
                }

            // Strongly penalize options that violate attendee travel limits.
            let score =
                (0.5 * totalTravelTime) +
                (0.3 * maxTravelTime) +
                (0.2 * fairnessGap) +
                (Double(exceededParticipantLimitCount) * 1_000)

            return PlaceRecommendation(
                place: place,
                score: score,
                totalTravelTime: totalTravelTime,
                maxTravelTime: maxTravelTime,
                fairnessGap: fairnessGap,
                participantCount: validParticipants.count,
                exceededParticipantLimitCount: exceededParticipantLimitCount
            )
        }
        .sorted { $0.score < $1.score }

        let feasibleRecommendations = recommendations.filter(\.isFeasible)
        return (feasibleRecommendations.first ?? recommendations.first, recommendations)
    }

    private func estimatedTravelTime(for participant: Participant, to place: Place) -> Double {
        guard
            let latitude = participant.latitude,
            let longitude = participant.longitude,
            let mode = participant.travelMode
        else {
            return .infinity
        }

        let userLocation = CLLocation(latitude: latitude, longitude: longitude)
        let placeLocation = CLLocation(latitude: place.latitude, longitude: place.longitude)
        let distanceKilometers = userLocation.distance(from: placeLocation) / 1_000
        let hours = distanceKilometers / mode.estimatedSpeedKmPerHour

        return hours * 60
    }
}
