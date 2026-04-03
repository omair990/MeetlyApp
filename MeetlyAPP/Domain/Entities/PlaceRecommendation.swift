import Foundation

struct PlaceRecommendation: Identifiable {
    let place: Place
    let score: Double
    let totalTravelTime: Double
    let maxTravelTime: Double
    let fairnessGap: Double
    let participantCount: Int
    let exceededParticipantLimitCount: Int

    var id: String { place.id }

    var isFeasible: Bool {
        exceededParticipantLimitCount == 0
    }
}
