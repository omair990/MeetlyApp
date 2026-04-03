import UIKit
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        print("[Meetly] App launch started")
        print("[Meetly] GoogleService-Info present: \(FirebaseBootstrapper.hasGoogleServiceInfoPlist)")
        print("[Meetly] Firebase backend available: \(FirebaseBootstrapper.canUseFirebaseBackend)")
        FirebaseBootstrapper.configureIfAvailable()
        print("[Meetly] Firebase configureIfAvailable completed")
        return true
    }
}
