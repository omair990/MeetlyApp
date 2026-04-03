import SwiftUI

struct InviteListView: View {
    @StateObject private var viewModel: InviteListViewModel
    private let container: AppDIContainer
    private let userId: String
    private var recipientIds: [String] {
        Array(Set(([userId, viewModel.inviteIdentity]).map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty }))
    }

    init(container: AppDIContainer, userId: String) {
        self.container = container
        _viewModel = StateObject(
            wrappedValue: InviteListViewModel(
                fetchInvitesUseCase: FetchInvitesUseCase(inviteRepository: container.inviteRepository),
                streamInvitesUseCase: StreamInvitesUseCase(inviteRepository: container.inviteRepository)
            )
        )
        self.userId = userId
    }

    var body: some View {
        List {
            Section("How Invites Reach You") {
                TextField("Your email or phone", text: Binding(
                    get: { viewModel.inviteIdentity },
                    set: { viewModel.saveInviteIdentity($0) }
                ))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

                Text("Friends can invite you using this email or phone. Meetly also checks your signed-in app ID.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(viewModel.invites) { invite in
                NavigationLink {
                    InviteDetailView(container: container, invite: invite, currentUserId: userId)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Meetup \(invite.meetupId)")
                            .font(.headline)
                        Text("From \(invite.senderId)")
                            .foregroundStyle(.secondary)
                        Text(invite.status.rawValue.capitalized)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.thinMaterial, in: Capsule())
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Invites")
        .task {
            viewModel.startListening(for: recipientIds)
        }
        .onAppear {
            viewModel.startListening(for: recipientIds)
        }
        .onDisappear {
            viewModel.stopListening()
        }
        .refreshable {
            await viewModel.loadInvites(for: recipientIds)
        }
        .overlay {
            if viewModel.invites.isEmpty {
                ContentUnavailableView(
                    "No Invites Yet",
                    systemImage: "tray",
                    description: Text("Invites created in the MVP flow will appear here.")
                )
            }
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView()
            }
        }
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}
