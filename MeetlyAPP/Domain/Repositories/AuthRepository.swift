import Foundation

protocol AuthRepository {
    func signInAnonymously() async throws -> User
}
