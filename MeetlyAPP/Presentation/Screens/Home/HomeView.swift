import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel: HomeViewModel
    private let container: AppDIContainer

    init(container: AppDIContainer) {
        _viewModel = StateObject(
            wrappedValue: HomeViewModel(
                authRepository: container.authRepository,
                fetchMeetupsUseCase: FetchMeetupsUseCase(meetupRepository: container.meetupRepository),
                deleteMeetupUseCase: DeleteMeetupUseCase(meetupRepository: container.meetupRepository)
            )
        )
        self.container = container
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Environment") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(container.runtimeMode.title)
                            .font(.headline)
                        Text(container.runtimeMode.subtitle)
                            .foregroundStyle(.secondary)
                        if container.runtimeMode == .demo {
                            Text("Add Firebase packages and `GoogleService-Info.plist` to enable live backend mode.")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("Profile") {
                    if let user = viewModel.signedInUser {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(user.name)
                                .font(.headline)
                            Text(user.email)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text(container.runtimeMode == .demo ? "Signing in with demo account..." : "Connecting to backend...")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Start") {
                    NavigationLink("Create Meetup") {
                        CreateMeetupView(
                            container: container,
                            hostId: viewModel.signedInUser?.id ?? "host_001"
                        ) { _ in
                            Task {
                                if let userId = viewModel.signedInUser?.id {
                                    await viewModel.loadMeetups(for: userId)
                                }
                            }
                        }
                    }

                    NavigationLink("Invites") {
                        InviteListView(container: container, userId: viewModel.signedInUser?.id ?? "host_001")
                    }

                    NavigationLink("Results Preview") {
                        ResultsMapView(container: container)
                    }
                }

                if !viewModel.meetups.isEmpty {
                    Section("Your Meetups") {
                        ForEach(viewModel.meetups) { meetup in
                            NavigationLink {
                                ResultsMapView(container: container, meetupId: meetup.id)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(meetup.title)
                                        .font(.headline)
                                    Text("\(meetup.category.title) • \(meetup.scheduledAt.formatted(date: .abbreviated, time: .shortened))")
                                        .foregroundStyle(.secondary)
                                    Text("Status: \(meetup.status)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                let meetup = viewModel.meetups[index]
                                Task {
                                    await viewModel.deleteMeetup(meetup)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Meetly")
            .task {
                await viewModel.loadUser()
            }
            .onAppear {
                Task {
                    if let userId = viewModel.signedInUser?.id {
                        await viewModel.loadMeetups(for: userId)
                    }
                }
            }
            .refreshable {
                if let userId = viewModel.signedInUser?.id {
                    await viewModel.loadMeetups(for: userId)
                }
            }
            .overlay {
                if viewModel.isDeleting {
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
}

#Preview {
    HomeView(container: AppDIContainer())
}
