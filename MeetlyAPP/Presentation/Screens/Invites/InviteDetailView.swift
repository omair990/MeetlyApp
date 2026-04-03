import CoreLocation
import SwiftUI

struct InviteDetailView: View {
    @ObservedObject private var locationManager: AppLocationManager
    @StateObject private var viewModel: InviteDetailViewModel
    @Environment(\.dismiss) private var dismiss

    private let invite: Invite
    private let currentUserId: String

    init(container: AppDIContainer, invite: Invite, currentUserId: String) {
        self.invite = invite
        self.currentUserId = currentUserId
        self.locationManager = container.locationManager
        _viewModel = StateObject(
            wrappedValue: InviteDetailViewModel(
                updateInviteStatusUseCase: UpdateInviteStatusUseCase(inviteRepository: container.inviteRepository),
                saveParticipantPreferencesUseCase: SaveParticipantPreferencesUseCase(
                    participantRepository: container.participantRepository
                ),
                fetchParticipantsUseCase: FetchParticipantsUseCase(
                    participantRepository: container.participantRepository
                )
            )
        )
    }

    var body: some View {
        Form {
            Section("Invite") {
                LabeledContent("Meetup") {
                    Text(invite.meetupId)
                }
                LabeledContent("Sender") {
                    Text(invite.senderId)
                }
                LabeledContent("Status") {
                    Text(invite.status.rawValue.capitalized)
                }
            }

            Section("Travel Preferences") {
                Picker("Travel Mode", selection: $viewModel.selectedTravelMode) {
                    ForEach(TravelMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent("Max Travel Time") {
                        Text("\(Int(viewModel.maxTravelTimeMinutes.rounded())) min")
                    }
                    Slider(value: $viewModel.maxTravelTimeMinutes, in: 10...90, step: 5)
                }
            }

            Section("Location") {
                if let coordinate = locationManager.currentLocation {
                    Text(String(format: "Lat %.4f, Lon %.4f", coordinate.latitude, coordinate.longitude))
                        .font(.caption)
                } else {
                    Text("Location not available yet")
                        .foregroundStyle(.secondary)
                }

                Button("Use Current Location") {
                    locationManager.requestPermission()
                    locationManager.startUpdating()
                }
            }

            Section {
                Button {
                    Task {
                        await viewModel.acceptInvite(
                            invite: invite,
                            currentUserId: currentUserId,
                            coordinate: locationManager.currentLocation
                        )
                    }
                } label: {
                    if viewModel.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Accept Invite")
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(viewModel.isLoading)

                Button("Reject Invite", role: .destructive) {
                    Task {
                        await viewModel.rejectInvite(invite: invite)
                    }
                }
                .disabled(viewModel.isLoading)
            }
        }
        .navigationTitle("Invite Detail")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if locationManager.currentLocation == nil {
                locationManager.requestPermission()
                locationManager.startUpdating()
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
        .alert("Updated", isPresented: Binding(
            get: { viewModel.statusMessage != nil },
            set: { if !$0 { viewModel.statusMessage = nil } }
        )) {
            Button("Done") {
                dismiss()
            }
        } message: {
            Text(viewModel.statusMessage ?? "")
        }
    }
}
