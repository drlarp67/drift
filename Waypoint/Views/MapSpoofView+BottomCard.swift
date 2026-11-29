import SwiftUI

extension MapSpoofView {
    var bottomCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        if model.simulatedCoordinate != nil {
                            LiveBadge()
                        }
                        Text(model.simulatedCoordinate != nil ? "Du bist hier" : "Ziel")
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .textCase(.uppercase)
                            .tracking(1)
                            .foregroundStyle(Theme.secondaryText)
                    }

                    Text(placeName.isEmpty ? "Unbekannter Ort" : placeName)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .contentTransition(.opacity)

                    Text(selection.shortText)
                        .font(.system(.footnote, design: .monospaced, weight: .medium))
                        .foregroundStyle(Theme.secondaryText)
                        .contentTransition(.numericText())
                }

                Spacer(minLength: 0)

                Button {
                    favorites.toggle(selection, name: placeName.isEmpty ? selection.shortText : placeName)
                } label: {
                    Image(systemName: favorites.contains(selection) ? "star.fill" : "star")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(favorites.contains(selection) ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Color.white))
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Als Favorit speichern")
            }

            HStack(spacing: 10) {
                Button {
                    if model.simulatedCoordinate != nil {
                        Task { await model.startSimulation(at: selection) }
                    } else {
                        model.beginAdaptiveLaunch(at: selection)
                    }
                } label: {
                    HStack(spacing: 8) {
                        if model.isChangingSimulation || model.isPreparing {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: primaryButtonSymbol)
                        }
                        Text(primaryButtonTitle)
                    }
                }
                .buttonStyle(GradientButtonStyle())
                .disabled(isPrimaryDisabled)

                Button {
                    toggleJoystick()
                } label: {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 18, weight: .semibold))
                }
                .buttonStyle(GlassButtonStyle(tint: isJoystickVisible ? Theme.pink : .white))
                .accessibilityLabel("Joystick")
            }

            if model.simulatedCoordinate != nil {
                stopButton
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if model.simulatedCoordinate != nil {
                cellularHandoffControl
            } else if !model.preparationMessage.isEmpty && model.isPreparing {
                Text(model.preparationMessage)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(18)
        .glass(cornerRadius: 28)
    }

    /// Full-width red button: ends the simulation and gives the iPhone its real GPS back.
    private var stopButton: some View {
        Button {
            stopJoystick()
            Task { await model.stopSimulation() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "stop.fill")
                Text("Spoofing stoppen")
            }
            .font(.system(.headline, design: .rounded, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.danger.opacity(0.9))
            )
            .shadow(color: Theme.danger.opacity(0.45), radius: 14, y: 5)
        }
        .buttonStyle(.plain)
        .disabled(model.isChangingSimulation || model.isCellularLaunchRunning)
        .opacity(model.isChangingSimulation || model.isCellularLaunchRunning ? 0.5 : 1)
        .accessibilityLabel("Spoofing stoppen und echten Standort wiederherstellen")
    }

    private var isPrimaryDisabled: Bool {
        model.isChangingSimulation ||
        model.isPreparing ||
        (model.simulatedCoordinate == nil && !hasUsableConnection) ||
        model.areLocationWritesPausedForCellularHandoff ||
        model.isCellularLaunchRunning
    }

    @ViewBuilder
    private var cellularHandoffControl: some View {
        switch model.cellularHandoffState {
        case .idle:
            Button {
                isCellularHandoffConfirmationPresented = true
            } label: {
                Label("Auf mobile Daten wechseln", systemImage: "antenna.radiowaves.left.and.right")
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
            .buttonStyle(.plain)
            .disabled(model.isChangingSimulation)

        case .arming:
            handoffProgress("Wechsel wird vorbereitet …", detail: "Flugmodus an lassen, WLAN aus")

        case .waiting(let secondsRemaining):
            handoffProgress("Flugmodus jetzt ausschalten", detail: "WLAN aus lassen • noch \(secondsRemaining)s")

        case .verifying:
            handoffProgress("Verbindung wird geprüft …", detail: nil)

        case .succeeded:
            Label("Läuft jetzt über mobile Daten", systemImage: "checkmark.circle.fill")
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.live)

        case .failed(let message):
            VStack(alignment: .leading, spacing: 8) {
                Label(message, systemImage: "antenna.radiowaves.left.and.right.slash")
                    .font(.caption)
                    .foregroundStyle(Theme.orange)
                HStack(spacing: 8) {
                    Button("Nochmal versuchen") {
                        isCellularHandoffConfirmationPresented = true
                    }
                    Button("Normal fortsetzen") {
                        isKeepaliveResumeConfirmationPresented = true
                    }
                }
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .buttonStyle(.bordered)
                .tint(.white)
            }
        }
    }

    private func handoffProgress(_ title: String, detail: String?) -> some View {
        HStack(spacing: 12) {
            ProgressView().tint(.white)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(.white)
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            Spacer(minLength: 0)
            if model.cellularHandoffState != .verifying {
                Button("Abbrechen") {
                    model.cancelCellularHandoff()
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.pink)
            }
        }
    }

    private var primaryButtonTitle: String {
        if model.simulatedCoordinate != nil { return "Hierhin verschieben" }
        switch pathMonitor.activeConnection {
        case .wifi: return "Teleportieren"
        case .cellular: return "Mit mobilen Daten starten"
        case .unknown: return "Prüfe Verbindung …"
        case .offline: return "Keine Verbindung"
        }
    }

    private var primaryButtonSymbol: String {
        if model.simulatedCoordinate != nil { return "arrow.triangle.turn.up.right.diamond.fill" }
        switch pathMonitor.activeConnection {
        case .wifi: return "sparkles"
        case .cellular: return "antenna.radiowaves.left.and.right"
        case .unknown: return "network"
        case .offline: return "wifi.slash"
        }
    }

    private var hasUsableConnection: Bool {
        switch pathMonitor.activeConnection {
        case .wifi, .cellular: return true
        case .unknown, .offline: return false
        }
    }
}
