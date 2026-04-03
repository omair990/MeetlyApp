import SwiftUI

struct CreateMeetupView: View {
    @StateObject private var viewModel: CreateMeetupViewModel
    @State private var isPresentingContactPicker = false
    private let hostId: String
    private let onMeetupCreated: ((Meetup) -> Void)?

    init(container: AppDIContainer, hostId: String, onMeetupCreated: ((Meetup) -> Void)? = nil) {
        _viewModel = StateObject(
            wrappedValue: CreateMeetupViewModel(
                createMeetupUseCase: CreateMeetupUseCase(meetupRepository: container.meetupRepository),
                sendInviteUseCase: SendInviteUseCase(inviteRepository: container.inviteRepository)
            )
        )
        self.hostId = hostId
        self.onMeetupCreated = onMeetupCreated
    }

    var body: some View {
        Form {
            Section("Details") {
                TextField("Team dinner, coffee catch-up...", text: $viewModel.meetupTitle)

                DatePicker(
                    "When",
                    selection: $viewModel.scheduledAt,
                    in: Date()...,
                    displayedComponents: [.date, .hourAndMinute]
                )
            }

            Section("Category") {
                Picker("Meetup Type", selection: $viewModel.selectedCategory) {
                    ForEach(MeetupCategory.allCases) { category in
                        Text(category.title).tag(category)
                    }
                }
            }

            Section("Invitees") {
                Button("Pick From Contacts") {
                    isPresentingContactPicker = true
                }

                if viewModel.selectedInvitees.isEmpty {
                    Text("No invitees selected yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.selectedInvitees) { invitee in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(invitee.displayName)
                                    .font(.headline)
                                Text(invitee.recipientValue)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Remove", role: .destructive) {
                                viewModel.removeInvitee(invitee)
                            }
                            .font(.caption)
                        }
                    }
                }
            }

            Section {
                Button {
                    Task {
                        if let meetup = await viewModel.createMeetup(hostId: hostId) {
                            onMeetupCreated?(meetup)
                        }
                    }
                } label: {
                    if viewModel.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Create Meetup")
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(viewModel.isLoading)
            }

            if let meetup = viewModel.lastCreatedMeetup {
                Section("Last Created") {
                    Text(meetup.title)
                        .font(.headline)
                    Text("Meetup ID: \(meetup.id)")
                        .font(.caption)
                    Text("Category: \(meetup.category.title)")
                    Text("Scheduled: \(meetup.scheduledAt.formatted(date: .abbreviated, time: .shortened))")
                    Text("Status: \(meetup.status)")
                    if let calendarStatusMessage = viewModel.calendarStatusMessage {
                        Text(calendarStatusMessage)
                            .foregroundStyle(calendarStatusMessage == "Added to Calendar." ? .green : .secondary)
                    }
                }
            }
        }
        .navigationTitle("Create Meetup")
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .sheet(isPresented: $isPresentingContactPicker) {
            ContactPickerView { invitees in
                viewModel.addInvitees(invitees)
            }
        }
    }
}
