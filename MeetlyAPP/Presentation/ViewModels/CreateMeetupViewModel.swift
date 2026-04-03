import Combine
import EventKit
import Foundation

@MainActor
final class CreateMeetupViewModel: ObservableObject {
    @Published var meetupTitle = ""
    @Published var selectedCategory: MeetupCategory = .cafe
    @Published var scheduledAt = Date().addingTimeInterval(60 * 60 * 24)
    @Published var selectedInvitees: [SelectedInvitee] = []
    @Published var isLoading = false
    @Published var lastCreatedMeetup: Meetup?
    @Published var errorMessage: String?
    @Published var calendarStatusMessage: String?

    private let createMeetupUseCase: CreateMeetupUseCase
    private let sendInviteUseCase: SendInviteUseCase
    private let calendarEventService: CalendarEventService

    init(
        createMeetupUseCase: CreateMeetupUseCase,
        sendInviteUseCase: SendInviteUseCase,
        calendarEventService: CalendarEventService = CalendarEventService()
    ) {
        self.createMeetupUseCase = createMeetupUseCase
        self.sendInviteUseCase = sendInviteUseCase
        self.calendarEventService = calendarEventService
    }

    func createMeetup(hostId: String) async -> Meetup? {
        let invitees = selectedInvitees.map(\.recipientValue)
        guard !meetupTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Enter a meetup title."
            return nil
        }

        guard !invitees.isEmpty else {
            errorMessage = "Add at least one invitee."
            return nil
        }

        isLoading = true
        errorMessage = nil
        calendarStatusMessage = nil
        defer { isLoading = false }

        do {
            let meetup = try await createMeetupUseCase.execute(
                title: meetupTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                category: selectedCategory,
                hostId: hostId,
                scheduledAt: scheduledAt
            )
            try await sendInviteUseCase.execute(
                meetupId: meetup.id,
                senderId: hostId,
                recipientIds: invitees
            )

            do {
                try await calendarEventService.saveMeetup(meetup)
                calendarStatusMessage = "Added to Calendar."
            } catch {
                calendarStatusMessage = "Meetup created, but Calendar save failed: \(error.localizedDescription)"
            }

            lastCreatedMeetup = meetup
            return meetup
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func addInvitees(_ invitees: [SelectedInvitee]) {
        let existing = Set(selectedInvitees.map(\.recipientValue))
        selectedInvitees.append(contentsOf: invitees.filter { !existing.contains($0.recipientValue) })
    }

    func removeInvitee(_ invitee: SelectedInvitee) {
        selectedInvitees.removeAll { $0.id == invitee.id }
    }
}

actor CalendarEventService {
    private let eventStore = EKEventStore()

    func saveMeetup(_ meetup: Meetup) async throws {
        let hasAccess = try await requestAccessIfNeeded()
        guard hasAccess else {
            throw CalendarEventError.accessDenied
        }

        guard let calendar = eventStore.defaultCalendarForNewEvents else {
            throw CalendarEventError.noWritableCalendar
        }

        let event = EKEvent(eventStore: eventStore)
        event.calendar = calendar
        event.title = meetup.title
        event.startDate = meetup.scheduledAt
        event.endDate = meetup.scheduledAt.addingTimeInterval(60 * 60 * 2)
        event.notes = """
        Meetly meetup
        Category: \(meetup.category.rawValue.capitalized)
        Meetup ID: \(meetup.id)
        """

        try eventStore.save(event, span: .thisEvent, commit: true)
    }

    private func requestAccessIfNeeded() async throws -> Bool {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .authorized, .fullAccess, .writeOnly:
            return true
        case .denied, .restricted:
            return false
        case .notDetermined:
            if #available(iOS 17.0, *) {
                return try await eventStore.requestWriteOnlyAccessToEvents()
            } else {
                return try await withCheckedThrowingContinuation { continuation in
                    eventStore.requestAccess(to: .event) { granted, error in
                        if let error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume(returning: granted)
                        }
                    }
                }
            }
        @unknown default:
            return false
        }
    }
}

private enum CalendarEventError: LocalizedError {
    case accessDenied
    case noWritableCalendar

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            "Calendar access was denied."
        case .noWritableCalendar:
            "No writable calendar is available on this device."
        }
    }
}
