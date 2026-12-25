import MapKit
import SwiftUI

@MainActor
struct MapSpoofView: View {
    @EnvironmentObject var model: AppModel

    @ObservedObject var pathMonitor = CellularPathMonitor.shared
    @ObservedObject var favorites = FavoritesStore.shared
    @StateObject var placeSearch = PlaceSearchController()
    @State var selection: SelectedCoordinate
    @State var cameraPosition: MapCameraPosition
    @State var visibleRegion: MKCoordinateRegion
    @State var searchText = ""
    @State var isSearching = false
    @FocusState var isSearchFocused: Bool
    @State var searchTask: Task<Void, Never>?
    @State var searchOperationID: UUID?
    @State var displayedEvent: SimulationEvent?
    @State var eventDismissTask: Task<Void, Never>?
    @State var isCellularHandoffConfirmationPresented = false
    @State var isKeepaliveResumeConfirmationPresented = false
    @State var placeName = ""
    @State var geocodeTask: Task<Void, Never>?
    @State var isJoystickVisible = false
    @State var joystickVector: CGVector = .zero
    @State var joystickSpeed: JoystickSpeed = .walk
    @State var joystickTask: Task<Void, Never>?
    @State var isFavoritesPresented = false

    private static let storedCoordinateKey = "selectedCoordinate"
    private static let defaultCoordinate = QuickCity.all[0].coordinate

    init() {
        let initial = Self.loadStoredCoordinate() ?? Self.defaultCoordinate
        let region = MKCoordinateRegion(
            center: initial.coreLocationCoordinate,
            latitudinalMeters: 4_000,
            longitudinalMeters: 4_000
        )

        _selection = State(initialValue: initial)
        _cameraPosition = State(initialValue: .region(region))
        _visibleRegion = State(initialValue: region)
    }

    var body: some View {
        ZStack(alignment: .top) {
            map
                .ignoresSafeArea()

            // Soft vignette so the glass panels read well on bright map tiles.
            LinearGradient(
                colors: [.black.opacity(0.55), .clear, .clear, .black.opacity(0.6)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 10) {
                topBar
                if isSearchFocused {
                    suggestionList
                        .transition(.opacity.combined(with: .move(edge: .top)))
                } else {
                    cityChips
                    if let event = displayedEvent {
                        eventToast(event)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                Spacer(minLength: 0)
                if isJoystickVisible && !isSearchFocused {
                    joystickPanel
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
                if !isSearchFocused {
                    bottomCard
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: isSearchFocused)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: isJoystickVisible)
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $model.isCellularStartPresented) {
            CellularStartView()
                .environmentObject(model)
        }
        .sheet(isPresented: $isFavoritesPresented) {
            FavoritesView { place in
                isFavoritesPresented = false
                fly(to: place.coordinate)
            }
            .presentationDetents([.medium, .large])
            .presentationBackground(.ultraThinMaterial)
        }
        .modifier(HandoffDialogs(
            isHandoffPresented: $isCellularHandoffConfirmationPresented,
            isResumePresented: $isKeepaliveResumeConfirmationPresented
        ))
        .onChange(of: selection) { _, coordinate in
            Self.store(coordinate)
            lookUpPlaceName(for: coordinate)
        }
        .onChange(of: model.simulationEvent) { _, event in
            show(event)
        }
        .onChange(of: model.isCellularHandoffInProgress) { _, isInProgress in
            if isInProgress { cancelSearch() }
        }
        .onChange(of: model.isCellularLaunchRunning) { _, isRunning in
            if isRunning { cancelSearch() }
        }
        .onChange(of: searchText) { _, query in
            guard isSearchFocused else { return }
            if isSearching {
                searchTask?.cancel()
                placeSearch.cancelAll()
                searchOperationID = nil
                isSearching = false
            }
            placeSearch.update(query: query, region: visibleRegion)
        }
        .onChange(of: isSearchFocused) { _, focused in
            if focused {
                placeSearch.update(query: searchText, region: visibleRegion)
            } else {
                placeSearch.clearSuggestions()
            }
        }
        .onAppear {
            lookUpPlaceName(for: selection)
        }
        .onDisappear {
            searchTask?.cancel()
            eventDismissTask?.cancel()
            geocodeTask?.cancel()
            stopJoystick()
            placeSearch.cancelAll()
        }
    }

    private static func loadStoredCoordinate() -> SelectedCoordinate? {
        guard let data = UserDefaults.standard.data(forKey: storedCoordinateKey),
              let coordinate = try? JSONDecoder().decode(SelectedCoordinate.self, from: data),
              coordinate.isValid else {
            return nil
        }
        return coordinate
    }

    private static func store(_ coordinate: SelectedCoordinate) {
        guard let data = try? JSONEncoder().encode(coordinate) else { return }
        UserDefaults.standard.set(data, forKey: storedCoordinateKey)
    }
}

/// Confirmation dialogs for the mobile-data handoff, kept from the original flow.
private struct HandoffDialogs: ViewModifier {
    @EnvironmentObject var model: AppModel
    @Binding var isHandoffPresented: Bool
    @Binding var isResumePresented: Bool

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                "Switch to mobile data?",
                isPresented: $isHandoffPresented,
                titleVisibility: .visible
            ) {
                Button("Prepare switch") {
                    model.armCellularHandoff()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("LocalDevVPN must stay connected, with Airplane Mode ON and Wi-Fi OFF. Tap “Prepare switch”, wait until “Turn off Airplane Mode now” appears, then turn it off in Control Center. Keep Wi-Fi off.")
            }
            .confirmationDialog(
                "Resume location updates?",
                isPresented: $isResumePresented,
                titleVisibility: .visible
            ) {
                Button("Resume") {
                    model.resumeSimulationAfterHandoffFailure()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("First turn Airplane Mode back on (Wi-Fi off) or connect to Wi-Fi. On mobile data alone, the connection may drop.")
            }
    }
}
