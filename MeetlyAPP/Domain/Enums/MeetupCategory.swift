import Foundation

enum MeetupCategory: String, Codable, CaseIterable, Identifiable {
    case restaurant
    case cafe
    case park
    case mall
    case office
    case custom

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized
    }
}
