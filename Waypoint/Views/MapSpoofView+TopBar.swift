import SwiftUI

extension MapSpoofView {
    var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)

                TextField(
                    "",
                    text: $searchText,
                    prompt: Text("Wohin willst du?").foregroundColor(Theme.secondaryText)
                )
                .focused($isSearchFocused)
                .submitLabel(.search)
                .onSubmit { searchSubmittedText() }
                .font(.system(.body, design: .rounded, weight: .medium))
                .foregroundStyle(.white)
                .autocorrectionDisabled()

                if isSearching {
                    ProgressView()
                        .tint(.white)
                } else if isSearchFocused || !searchText.isEmpty {
                    Button {
                        searchText = ""
                        isSearchFocused = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.secondaryText)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 48)
            .glass(cornerRadius: 24)

            if !isSearchFocused {
                CircleIconButton(systemName: "star.fill") {
                    isFavoritesPresented = true
                }
                .accessibilityLabel("Favoriten")

                CircleIconButton(
                    systemName: model.isReady ? "checkmark.shield.fill" : "gearshape.fill",
                    isActive: model.isReady
                ) {
                    model.isSetupPresented = true
                }
                .accessibilityLabel("Einstellungen")
            }
        }
        .padding(.top, 4)
    }

    var cityChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(QuickCity.all) { city in
                    Button {
                        searchText = ""
                        fly(to: city.coordinate)
                    } label: {
                        HStack(spacing: 6) {
                            Text(city.flag)
                            Text(city.name)
                                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(Theme.stroke, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
        .scrollClipDisabled()
    }

    var suggestionList: some View {
        VStack(alignment: .leading, spacing: 0) {
            if placeSearch.isCompleting && placeSearch.suggestions.isEmpty {
                HStack(spacing: 10) {
                    ProgressView().tint(.white)
                    Text("Suche Orte …")
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(16)
            }

            if searchText.isEmpty {
                Text("Tippe einen Ort, eine Adresse oder eine Stadt ein.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(16)
            }

            ForEach(Array(placeSearch.suggestions.prefix(7))) { suggestion in
                Button {
                    selectSuggestion(suggestion)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Theme.accent)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(suggestion.title)
                                .font(.system(.body, design: .rounded, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            if !suggestion.subtitle.isEmpty {
                                Text(suggestion.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Theme.secondaryText)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(model.isCellularHandoffInProgress)
            }

            if placeSearch.completionFailed, !searchText.isEmpty, placeSearch.suggestions.isEmpty {
                Label("Vorschläge gerade nicht verfügbar", systemImage: "wifi.exclamationmark")
                    .foregroundStyle(Theme.secondaryText)
                    .padding(16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(cornerRadius: 22)
    }

    func eventToast(_ event: SimulationEvent) -> some View {
        HStack(spacing: 12) {
            Image(systemName: eventSymbol(event.kind))
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(eventColor(event.kind), in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(eventTitle(event.kind))
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)
                Text(eventDetail(event))
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .glass(cornerRadius: 20)
        .accessibilityElement(children: .combine)
    }

    private func eventTitle(_ kind: SimulationEventKind) -> String {
        switch kind {
        case .started: return "Teleportiert"
        case .moved: return "Standort verschoben"
        case .cellularReady: return "Mobile Daten aktiv"
        case .stopped: return "Echter Standort zurück"
        case .connectionLost: return "Verbindung verloren"
        }
    }

    private func eventDetail(_ event: SimulationEvent) -> String {
        if event.kind == .connectionLost { return "Öffne die App, um neu zu verbinden" }
        if event.kind == .stopped { return "Dein iPhone nutzt wieder echtes GPS" }
        if let coordinate = event.coordinate {
            return placeName.isEmpty ? coordinate.shortText : placeName
        }
        return "Standort aktualisiert"
    }

    private func eventSymbol(_ kind: SimulationEventKind) -> String {
        switch kind {
        case .started: return "sparkles"
        case .moved: return "arrow.triangle.turn.up.right.diamond.fill"
        case .cellularReady: return "antenna.radiowaves.left.and.right"
        case .stopped: return "location.slash.fill"
        case .connectionLost: return "exclamationmark.triangle.fill"
        }
    }

    private func eventColor(_ kind: SimulationEventKind) -> Color {
        switch kind {
        case .started, .moved: return Theme.pink
        case .cellularReady: return Theme.live
        case .stopped: return .gray
        case .connectionLost: return Theme.danger
        }
    }
}

extension SelectedCoordinate {
    var shortText: String {
        String(format: "%.5f, %.5f", latitude, longitude)
    }
}
