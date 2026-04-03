import Foundation

#if canImport(FirebaseCore)
import FirebaseCore
#endif

enum FirebaseBootstrapper {
    static var hasGoogleServiceInfoPlist: Bool {
        Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
    }

    static var canUseFirebaseBackend: Bool {
        #if canImport(FirebaseCore)
        return hasGoogleServiceInfoPlist
        #else
        return false
        #endif
    }

    static func configureIfAvailable() {
        #if canImport(FirebaseCore)
        guard hasGoogleServiceInfoPlist else { return }

        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
            print("[Meetly] FirebaseApp.configure completed")
        }
        #endif
    }
}
