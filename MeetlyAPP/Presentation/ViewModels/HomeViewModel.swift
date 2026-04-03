import Combine
import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var signedInUser: User?
    @Published private(set) var meetups: [Meetup] = []
    @Published var isDeleting = false
    @Published var errorMessage: String?

    private let authRepository: AuthRepository
    private let fetchMeetupsUseCase: FetchMeetupsUseCase
    private let deleteMeetupUseCase: DeleteMeetupUseCase

    init(
        authRepository: AuthRepository,
        fetchMeetupsUseCase: FetchMeetupsUseCase,
        deleteMeetupUseCase: DeleteMeetupUseCase
    ) {
        self.authRepository = authRepository
        self.fetchMeetupsUseCase = fetchMeetupsUseCase
        self.deleteMeetupUseCase = deleteMeetupUseCase
    }

    func loadUser() async {
        guard signedInUser == nil else { return }

        do {
            let user = try await authRepository.signInAnonymously()
            signedInUser = user
            await loadMeetups(for: user.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadMeetups(for userId: String) async {
        do {
            meetups = try await fetchMeetupsUseCase.execute(userId: userId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteMeetup(_ meetup: Meetup) async {
        isDeleting = true
        defer { isDeleting = false }

        do {
            try await deleteMeetupUseCase.execute(meetupId: meetup.id)
            meetups.removeAll { $0.id == meetup.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
