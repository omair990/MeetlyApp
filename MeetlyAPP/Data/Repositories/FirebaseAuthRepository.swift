import Foundation
#if canImport(FirebaseAuth)
import FirebaseAuth
#endif

struct FirebaseAuthRepository: AuthRepository {
    func signInAnonymously() async throws -> User {
        #if canImport(FirebaseAuth)
        print("[Meetly] FirebaseAuthRepository.signInAnonymously started")
        let authResult: AuthDataResult = try await withCheckedThrowingContinuation { continuation in
            Auth.auth().signInAnonymously { result, error in
                print("[Meetly] FirebaseAuth signInAnonymously callback received")
                if let error {
                    print("[Meetly] FirebaseAuth signInAnonymously error: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                    return
                }

                guard let result else {
                    print("[Meetly] FirebaseAuth signInAnonymously returned nil result")
                    continuation.resume(throwing: BackendConfigurationError.firebaseNotConfigured(feature: "anonymous auth"))
                    return
                }

                print("[Meetly] FirebaseAuth signInAnonymously succeeded for uid: \(result.user.uid)")
                continuation.resume(returning: result)
            }
        }

        let firebaseUser = authResult.user
        print("[Meetly] FirebaseAuthRepository.signInAnonymously completed")
        return User(
            id: firebaseUser.uid,
            name: firebaseUser.displayName ?? "Anonymous User",
            email: firebaseUser.email ?? "anonymous@meetly.app",
            deviceToken: nil
        )
        #else
        throw BackendConfigurationError.firebaseSDKMissing
        #endif
    }
}
