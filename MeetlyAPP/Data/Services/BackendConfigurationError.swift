import Foundation

enum BackendConfigurationError: LocalizedError {
    case firebaseSDKMissing
    case firebaseNotConfigured(feature: String)

    var errorDescription: String? {
        switch self {
        case .firebaseSDKMissing:
            "Firebase SDK is not installed in this project yet."
        case let .firebaseNotConfigured(feature):
            "Firebase backend is not configured for \(feature)."
        }
    }
}
