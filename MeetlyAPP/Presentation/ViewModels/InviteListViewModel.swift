import Combine
import Foundation

@MainActor
final class InviteListViewModel: ObservableObject {
    @Published private(set) var invites: [Invite] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var inviteIdentity = UserDefaults.standard.string(forKey: "meetly.inviteIdentity") ?? ""

    private let fetchInvitesUseCase: FetchInvitesUseCase
    private let streamInvitesUseCase: StreamInvitesUseCase
    private var streamTask: Task<Void, Never>?

    init(
        fetchInvitesUseCase: FetchInvitesUseCase,
        streamInvitesUseCase: StreamInvitesUseCase
    ) {
        self.fetchInvitesUseCase = fetchInvitesUseCase
        self.streamInvitesUseCase = streamInvitesUseCase
    }

    func loadInvites(for recipientIds: [String]) async {
        isLoading = true
        defer { isLoading = false }

        do {
            invites = try await fetchInvitesUseCase.execute(recipientIds: recipientIds)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func startListening(for recipientIds: [String]) {
        streamTask?.cancel()
        isLoading = true
        errorMessage = nil

        streamTask = Task { [weak self] in
            guard let self else { return }

            do {
                let stream = await streamInvitesUseCase.execute(recipientIds: recipientIds)
                for try await invites in stream {
                    if Task.isCancelled { break }
                    self.invites = invites
                    self.isLoading = false
                }
            } catch {
                if Task.isCancelled { return }
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    func stopListening() {
        streamTask?.cancel()
        streamTask = nil
    }

    func saveInviteIdentity(_ value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        inviteIdentity = trimmed
        UserDefaults.standard.set(trimmed, forKey: "meetly.inviteIdentity")
    }

    deinit {
        streamTask?.cancel()
    }
}
