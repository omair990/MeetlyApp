import Foundation

enum TravelMode: String, Codable, CaseIterable, Identifiable {
    case walking
    case car
    case bike
    case transit

    var id: String { rawValue }

    var estimatedSpeedKmPerHour: Double {
        switch self {
        case .walking:
            5
        case .car:
            40
        case .bike:
            15
        case .transit:
            25
        }
    }

    var title: String {
        rawValue.capitalized
    }
}
