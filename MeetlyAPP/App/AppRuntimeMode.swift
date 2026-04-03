import Foundation

enum AppRuntimeMode: String {
    case demo
    case firebase

    static var `default`: AppRuntimeMode {
        FirebaseBootstrapper.canUseFirebaseBackend ? .firebase : .demo
    }

    var title: String {
        switch self {
        case .demo:
            "Demo Data"
        case .firebase:
            "Firebase Backend"
        }
    }

    var subtitle: String {
        switch self {
        case .demo:
            "Uses local in-memory repositories until Firebase is configured."
        case .firebase:
            "Uses production r???epository implementations backed by Firebase."
        }
    }
}
