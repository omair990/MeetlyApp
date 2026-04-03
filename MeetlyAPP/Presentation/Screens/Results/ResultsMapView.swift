import MapKit
import SwiftUI

struct ResultsMapView: View {
    @StateObject private var viewModel: ResultsViewModel
    private let meetupId: String
    @State private var position = MapCameraPosition.region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
            span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
        )
    )

    init(container: AppDIContainer, meetupId: String = "demo_meetup_001") {
        self.meetupId = meetupId
        _viewModel = StateObject(
            wrappedValue: ResultsViewModel(
                fetchCandidatePlacesUseCase: FetchCandidatePlacesUseCase(placeRepository: container.placeRepository),
                streamParticipantsUseCase: StreamParticipantsUseCase(
                    participantRepository: container.participantRepository
                ),
                optimizeMeetingPointUseCase: OptimizeMeetingPointUseCase(
                    optimizationRepository: container.optimizationRepository
                )
            )
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            Map(position: $position) {
                ForEach(viewModel.participants.filter { $0.latitude != nil && $0.longitude != nil }, id: \.id) { participant in
                    Annotation(participant.userId, coordinate: CLLocationCoordinate2D(
                        latitude: participant.latitude ?? 0,
                        longitude: participant.longitude ?? 0
                    )) {
                        VStack(spacing: 4) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.teal)
                            Text(participant.userId)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                    }
                }

                ForEach(viewModel.rankedPlaces) { item in
                    Annotation(item.place.name, coordinate: CLLocationCoordinate2D(
                        latitude: item.place.latitude,
                        longitude: item.place.longitude
                    )) {
                        VStack(spacing: 4) {
                            Image(systemName: item.isFeasible ? "mappin.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.title2)
                                .foregroundStyle(item.isFeasible ? .blue : .orange)
                            Text(item.place.name)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                    }
                }
            }
            .frame(height: 280)

            List {
                if let best = viewModel.rankedPlaces.first(where: \.isFeasible) ?? viewModel.rankedPlaces.first {
                    Section("Recommended") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(best.place.name)
                                .font(.headline)
                            Text(best.isFeasible ? "All participant limits satisfied" : "Best available fallback with limit violations")
                                .foregroundStyle(best.isFeasible ? .green : .orange)
                            metricsRow(for: best)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Participants") {
                    ForEach(viewModel.participants, id: \.id) { participant in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(participant.userId)
                                .font(.headline)
                            Text(participant.inviteStatus.rawValue.capitalized)
                                .foregroundStyle(.secondary)
                            if let travelMode = participant.travelMode {
                                Text("Mode: \(travelMode.title)")
                                    .font(.caption)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Ranked Options") {
                    ForEach(viewModel.rankedPlaces) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.place.name)
                                        .font(.headline)
                                    Text(item.place.category.title)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(item.isFeasible ? "Fit" : "Review")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(item.isFeasible ? Color.green.opacity(0.15) : Color.orange.opacity(0.18), in: Capsule())
                            }

                            metricsRow(for: item)

                            Text(limitMessage(for: item))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
        .navigationTitle("Best Meeting Point")
        .task {
            viewModel.startListening(meetupId: meetupId)
        }
        .onDisappear {
            viewModel.stopListening()
        }
        .onChange(of: viewModel.mapCenter?.latitude) { _, _ in
            guard let center = viewModel.mapCenter else { return }
            position = .region(
                MKCoordinateRegion(
                    center: center,
                    span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
                )
            )
        }
        .onChange(of: viewModel.rankedPlaces.map(\.id)) { _, _ in
            if let first = viewModel.rankedPlaces.first {
                position = .region(
                    MKCoordinateRegion(
                        center: CLLocationCoordinate2D(
                            latitude: first.place.latitude,
                            longitude: first.place.longitude
                        ),
                        span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
                    )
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

    @ViewBuilder
    private func metricsRow(for item: PlaceRecommendation) -> some View {
        HStack(spacing: 12) {
            metricChip(title: "Score", value: String(format: "%.1f", item.score))
            metricChip(title: "Total", value: "\(Int(item.totalTravelTime.rounded())) min")
            metricChip(title: "Max", value: "\(Int(item.maxTravelTime.rounded())) min")
            metricChip(title: "Gap", value: "\(Int(item.fairnessGap.rounded())) min")
        }
    }

    private func metricChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
    }

    private func limitMessage(for item: PlaceRecommendation) -> String {
        if item.exceededParticipantLimitCount == 0 {
            return "No participant exceeds their max travel time."
        }

        return "\(item.exceededParticipantLimitCount) participant(s) exceed their configured max travel time."
    }
}
