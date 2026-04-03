import Foundation

struct MockAuthRepository: AuthRepository {
    func signInAnonymously() async throws -> User {
        User(
            id: "host_001",
            name: "Demo Host",
            email: "demo@meetly.app",
            deviceToken: nil
        )
    }
}
