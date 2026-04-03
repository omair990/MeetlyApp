import Combine
import Contacts
import SwiftUI

struct SelectedInvitee: Identifiable, Hashable {
    let id: String
    let displayName: String
    let recipientValue: String
}

struct ContactPickerView: View {
    let onSelectContacts: ([SelectedInvitee]) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ContactPickerViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    ProgressView("Loading contacts...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let errorMessage = viewModel.errorMessage {
                    ContentUnavailableView(
                        "Contacts Unavailable",
                        systemImage: "person.crop.circle.badge.exclamationmark",
                        description: Text(errorMessage)
                    )
                } else if viewModel.filteredContacts.isEmpty {
                    ContentUnavailableView(
                        viewModel.searchText.isEmpty ? "No Contacts Found" : "No Search Results",
                        systemImage: "person.2.slash",
                        description: Text(viewModel.searchText.isEmpty ? "Contacts with an email or phone number will appear here." : "Try a different name, email, or phone number.")
                    )
                } else {
                    List(viewModel.filteredContacts) { invitee in
                        Button {
                            viewModel.toggleSelection(for: invitee)
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(invitee.displayName)
                                        .foregroundStyle(.primary)
                                    Text(invitee.recipientValue)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Image(systemName: viewModel.isSelected(invitee) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(viewModel.isSelected(invitee) ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.tertiary))
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Select Contacts")
            .searchable(text: $viewModel.searchText, prompt: "Search contacts")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onSelectContacts(viewModel.selectedInvitees)
                        dismiss()
                    }
                    .disabled(viewModel.selectedInvitees.isEmpty)
                }
            }
        }
        .task {
            await viewModel.loadContactsIfNeeded()
        }
    }
}

@MainActor
private final class ContactPickerViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var contacts: [SelectedInvitee] = []
    @Published var selectedInviteeIDs: Set<String> = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var hasLoadedContacts = false

    var filteredContacts: [SelectedInvitee] {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return contacts
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).localizedLowercase
        return contacts.filter { invitee in
            invitee.displayName.localizedLowercase.contains(query)
                || invitee.recipientValue.localizedLowercase.contains(query)
        }
    }

    var selectedInvitees: [SelectedInvitee] {
        contacts.filter { selectedInviteeIDs.contains($0.id) }
    }

    func loadContactsIfNeeded() async {
        guard !hasLoadedContacts else { return }
        hasLoadedContacts = true
        await loadContacts()
    }

    func toggleSelection(for invitee: SelectedInvitee) {
        if selectedInviteeIDs.contains(invitee.id) {
            selectedInviteeIDs.remove(invitee.id)
        } else {
            selectedInviteeIDs.insert(invitee.id)
        }
    }

    func isSelected(_ invitee: SelectedInvitee) -> Bool {
        selectedInviteeIDs.contains(invitee.id)
    }

    private func loadContacts() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let store = CNContactStore()
        do {
            let contacts = try await Self.fetchInvitees(with: store)
            self.contacts = contacts
        } catch ContactPickerError.accessDenied {
            errorMessage = "Allow Contacts access in Settings to invite friends from your address book."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func fetchInvitees(with store: CNContactStore) async throws -> [SelectedInvitee] {
        let isAuthorized = try await requestAccessIfNeeded(with: store)
        guard isAuthorized else {
            throw ContactPickerError.accessDenied
        }

        return try await Task.detached(priority: .userInitiated) {
            let keysToFetch: [CNKeyDescriptor] = [
                CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
                CNContactEmailAddressesKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor
            ]

            let request = CNContactFetchRequest(keysToFetch: keysToFetch)
            request.sortOrder = .userDefault

            var invitees: [SelectedInvitee] = []
            try store.enumerateContacts(with: request) { contact, _ in
                if let invitee = makeInvitee(from: contact) {
                    invitees.append(invitee)
                }
            }

            return invitees.sorted {
                $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
            }
        }.value
    }

    private static func requestAccessIfNeeded(with store: CNContactStore) async throws -> Bool {
        switch CNContactStore.authorizationStatus(for: .contacts) {
        case .authorized, .limited:
            return true
        case .denied, .restricted:
            return false
        case .notDetermined:
            return try await withCheckedThrowingContinuation { continuation in
                store.requestAccess(for: .contacts) { granted, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: granted)
                    }
                }
            }
        @unknown default:
            return false
        }
    }

    nonisolated private static func makeInvitee(from contact: CNContact) -> SelectedInvitee? {
        let fullName = CNContactFormatter.string(from: contact, style: .fullName)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = (fullName?.isEmpty == false ? fullName : nil) ?? "Unknown Contact"

        if let email = contact.emailAddresses.first?.value as String? {
            return SelectedInvitee(
                id: "email-\(contact.identifier)-\(email)",
                displayName: displayName,
                recipientValue: email
            )
        }

        if let phoneNumber = contact.phoneNumbers.first?.value.stringValue {
            let normalized = phoneNumber.filter { $0.isNumber || $0 == "+" }
            guard !normalized.isEmpty else { return nil }
            return SelectedInvitee(
                id: "phone-\(contact.identifier)-\(normalized)",
                displayName: displayName,
                recipientValue: normalized
            )
        }

        return nil
    }
}

private enum ContactPickerError: LocalizedError {
    case accessDenied

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            "Contacts access was denied."
        }
    }
}
