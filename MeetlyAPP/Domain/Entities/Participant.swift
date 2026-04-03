import Foundation

struct Participant: Identifiable, Codable {
    let id: String
    let meetupId: String
    let userId: String
    var inviteStatus: InviteStatus
    var travelMode: TravelMode?
    var latitude: Double?
    var longitude: Double?
    var maxTravelTimeMinutes: Double?
}
