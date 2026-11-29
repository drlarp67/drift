import SwiftUI

extension CellularStartView {
    @ViewBuilder
    var toolbarAction: some View {
        if model.canCancelCellularLaunch {
            Button("Abbrechen") {
                model.cancelCellularLaunch()
            }
        } else {
            switch model.cellularLaunchState {
            case .failed:
                Button("Schließen") {
                    model.closeCellularLaunch()
                }
            case .succeeded:
                Button("Schließen") {
                    model.finishCellularLaunch()
                }
            default:
                EmptyView()
            }
        }
    }

    var presentation: StepPresentation {
        switch model.cellularLaunchState {
        case .idle:
            return StepPresentation(
                symbol: "antenna.radiowaves.left.and.right",
                color: .blue,
                title: "Einen Moment …",
                message: "Drift bereitet den Start vor.",
                showsActivity: true
            )

        case .needsLocalDevVPN:
            return StepPresentation(
                symbol: "network.badge.shield.half.filled",
                color: .blue,
                title: "LocalDevVPN installieren",
                message: "Drift braucht die Gratis-App LocalDevVPN, um mit deinem iPhone zu reden. Installier sie und komm zurück – es geht automatisch weiter.",
                showsActivity: false
            )

        case .needsPairing:
            return StepPresentation(
                symbol: "doc.badge.plus",
                color: .blue,
                title: "Einmalige Einrichtung",
                message: "Hol dir die Pairing-Datei deines iPhones. Der Entwicklermodus muss in den Einstellungen an sein.",
                showsActivity: false
            )

        case .cachingSupportFiles(let message):
            return StepPresentation(
                symbol: "arrow.down.circle.fill",
                color: .blue,
                title: "Drift wird vorbereitet",
                message: model.isLaunchingOnWiFi
                    ? "\(message) WLAN verbunden lassen. Der erste Download ist ca. 17 MB groß."
                    : "\(message) Mobile Daten an lassen. Der erste Download ist ca. 17 MB groß.",
                showsActivity: true
            )

        case .openingLocalDevVPN:
            return StepPresentation(
                symbol: "network.badge.shield.half.filled",
                color: .blue,
                title: "LocalDevVPN wird eingeschaltet",
                message: "Drift kommt automatisch zurück, sobald das VPN läuft.",
                showsActivity: true
            )

        case .settlingLocalDevVPN:
            return StepPresentation(
                symbol: "network.badge.shield.half.filled",
                color: .blue,
                title: "Warte auf LocalDevVPN",
                message: model.isLaunchingOnWiFi
                    ? "WLAN noch kurz verbunden lassen."
                    : "Mobile Daten noch kurz an lassen.",
                showsActivity: true
            )

        case .waitingForAirplaneMode:
            return StepPresentation(
                symbol: "airplane",
                color: .blue,
                title: "Flugmodus einschalten",
                message: "Kontrollzentrum öffnen → Flugmodus AN, WLAN AUS lassen. Drift macht automatisch weiter, sobald das iPhone offline ist.",
                showsActivity: true,
                activityLabel: "Warte auf Flugmodus"
            )

        case .preparingDevice:
            return StepPresentation(
                symbol: "iphone",
                color: .blue,
                title: "iPhone wird vorbereitet",
                message: model.isLaunchingOnWiFi
                    ? "Drift kurz offen lassen."
                    : "Flugmodus an und WLAN aus lassen.",
                showsActivity: true
            )

        case .startingSpoof:
            return StepPresentation(
                symbol: "location.fill",
                color: .blue,
                title: "Standort wird gesetzt",
                message: model.isLaunchingOnWiFi
                    ? "Über dein aktuelles WLAN."
                    : "Noch kurz im Flugmodus bleiben.",
                showsActivity: true
            )

        case .handoff:
            return handoffPresentation

        case .succeeded:
            return StepPresentation(
                symbol: "checkmark.circle.fill",
                color: .green,
                title: model.isLaunchingOnWiFi ? "Du bist da! 🎉" : "Läuft über mobile Daten! 🎉",
                message: model.notificationWarningsEnabled
                    ? (model.isLaunchingOnWiFi ? "Du kannst jetzt andere Apps benutzen." : "Du kannst jetzt andere Apps mit 4G/5G benutzen.")
                    : "Der Fake-Standort ist aktiv.",
                showsActivity: false
            )

        case .failed(let message):
            return StepPresentation(
                symbol: "exclamationmark.triangle.fill",
                color: .orange,
                title: "Hat nicht geklappt",
                message: message,
                showsActivity: false
            )
        }
    }

    private var handoffPresentation: StepPresentation {
        switch model.cellularHandoffState {
        case .idle, .arming:
            return StepPresentation(
                symbol: "antenna.radiowaves.left.and.right",
                color: .blue,
                title: "Mobile Daten werden vorbereitet",
                message: "Flugmodus noch kurz an und WLAN aus lassen.",
                showsActivity: true
            )

        case .waiting(let secondsRemaining):
            return StepPresentation(
                symbol: "antenna.radiowaves.left.and.right",
                color: .blue,
                title: "Flugmodus jetzt AUSschalten",
                message: "WLAN aus lassen. Drift wartet bis zu \(secondsRemaining) Sekunden auf 4G/5G.",
                showsActivity: true,
                activityLabel: "Warte auf mobile Daten"
            )

        case .verifying:
            return StepPresentation(
                symbol: "antenna.radiowaves.left.and.right",
                color: .blue,
                title: "Mobile Daten werden geprüft",
                message: "WLAN aus lassen und Drift offen lassen.",
                showsActivity: true
            )

        case .succeeded:
            return StepPresentation(
                symbol: "checkmark.circle.fill",
                color: .green,
                title: "Läuft über mobile Daten! 🎉",
                message: "Du kannst jetzt andere Apps mit 4G/5G benutzen.",
                showsActivity: false
            )

        case .failed(let message):
            return StepPresentation(
                symbol: "exclamationmark.triangle.fill",
                color: .orange,
                title: "Wechsel auf mobile Daten hat nicht geklappt",
                message: message,
                showsActivity: false
            )
        }
    }

    var progressIndex: Int {
        switch model.cellularLaunchState {
        case .idle, .needsLocalDevVPN, .needsPairing, .cachingSupportFiles, .openingLocalDevVPN,
             .settlingLocalDevVPN:
            return 0
        case .waitingForAirplaneMode, .preparingDevice, .startingSpoof:
            return 1
        case .handoff, .succeeded:
            return 2
        case .failed:
            return model.simulatedCoordinate == nil ? 0 : 2
        }
    }
}

struct StepPresentation {
    let symbol: String
    let color: Color
    let title: String
    let message: String
    let showsActivity: Bool
    var activityLabel: String = "Lädt"
}
