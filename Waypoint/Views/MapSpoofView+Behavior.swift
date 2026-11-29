import CoreLocation
import MapKit
import SwiftUI

extension MapSpoofView {
    func show(_ event: SimulationEvent?) {
        guard let event else { return }
        // Joystick steps fire every second; don't spam a toast for each one.
        if event.kind == .moved, joystickTask != nil { return }
        eventDismissTask?.cancel()

        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            displayedEvent = event
        }

        eventDismissTask = Task {
            let duration: TimeInterval
            switch event.kind {
            case .cellularReady: duration = 5
            case .connectionLost: duration = 4
            case .started, .moved, .stopped: duration = 2.6
            }
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled, displayedEvent?.id == event.id else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                displayedEvent = nil
            }
        }
    }

    func cancelSearch() {
        searchTask?.cancel()
        searchOperationID = nil
        isSearching = false
        isSearchFocused = false
        placeSearch.cancelAll()
        placeSearch.clearSuggestions()
    }

    func searchSubmittedText() {
        guard !model.isCellularHandoffInProgress,
              !model.isCellularLaunchRunning else { return }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }

        if let coordinate = Self.parseCoordinate(query) {
            searchText = ""
            fly(to: coordinate)
            return
        }

        beginSearch(fallbackName: query) {
            try await placeSearch.resolve(query: query, region: visibleRegion)
        }
    }

    func selectSuggestion(_ suggestion: PlaceSuggestion) {
        guard !model.isCellularHandoffInProgress,
              !model.isCellularLaunchRunning else { return }
        let region = visibleRegion
        beginSearch(fallbackName: suggestion.title) {
            try await placeSearch.resolve(suggestion, region: region)
        }
    }

    private func beginSearch(
        fallbackName: String,
        operation: @escaping @MainActor () async throws -> MKMapItem
    ) {
        searchTask?.cancel()
        placeSearch.cancelAll()

        let operationID = UUID()
        searchOperationID = operationID
        isSearching = true

        searchTask = Task { @MainActor in
            defer {
                if searchOperationID == operationID {
                    searchOperationID = nil
                    isSearching = false
                }
            }

            do {
                let item = try await operation()
                try Task.checkCancellation()
                guard searchOperationID == operationID else { return }

                fly(to: SelectedCoordinate(item.placemark.coordinate))
                searchText = ""
                placeSearch.clearSuggestions()
            } catch {
                guard !Task.isCancelled else { return }
                model.showError(title: "Suche fehlgeschlagen", error: error)
            }
        }
    }

    /// Select a coordinate and animate the camera there.
    func fly(to coordinate: SelectedCoordinate) {
        isSearchFocused = false
        guard coordinate.isValid else { return }
        select(coordinate.coreLocationCoordinate)
        withAnimation(.easeInOut(duration: 0.9)) {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate.coreLocationCoordinate,
                    latitudinalMeters: 2_500,
                    longitudinalMeters: 2_500
                )
            )
        }
    }

    func select(_ coordinate: CLLocationCoordinate2D) {
        guard !model.isCellularHandoffInProgress,
              !model.isCellularLaunchRunning else { return }
        let value = SelectedCoordinate(coordinate)
        guard value.isValid else { return }
        selection = value
    }

    /// Debounced reverse geocoding so the card can show a readable place name.
    func lookUpPlaceName(for coordinate: SelectedCoordinate) {
        geocodeTask?.cancel()
        geocodeTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(joystickTask == nil ? 450 : 2_500))
            guard !Task.isCancelled else { return }
            let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            let placemarks = try? await CLGeocoder().reverseGeocodeLocation(location)
            guard !Task.isCancelled, let mark = placemarks?.first else { return }
            let parts = [mark.name ?? mark.thoroughfare, mark.locality ?? mark.administrativeArea ?? mark.country]
                .compactMap { $0 }
                .filter { !$0.isEmpty }
            var unique: [String] = []
            for part in parts where !unique.contains(part) { unique.append(part) }
            withAnimation(.easeInOut(duration: 0.2)) {
                placeName = unique.joined(separator: ", ")
            }
        }
    }

    /// Accepts "48.8584, 2.2945" style input in the search field.
    static func parseCoordinate(_ text: String) -> SelectedCoordinate? {
        let cleaned = text.replacingOccurrences(of: ";", with: ",")
        let parts = cleaned.split(whereSeparator: { $0 == "," || $0 == " " }).map(String.init)
        guard parts.count == 2,
              let lat = Double(parts[0]),
              let lon = Double(parts[1]) else { return nil }
        let coordinate = SelectedCoordinate(latitude: lat, longitude: lon)
        return coordinate.isValid ? coordinate : nil
    }
}
