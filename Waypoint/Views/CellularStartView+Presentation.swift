import SwiftUI

extension CellularStartView {
    @ViewBuilder
    var toolbarAction: some View {
        if model.canCancelCellularLaunch {
            Button("Cancel") {
                model.cancelCellularLaunch()
            }
        } else {
            switch model.cellularLaunchState {
            case .failed:
                Button("Close") {
                    model.closeCellularLaunch()
                }
            case .succeeded:
                Button("Close") {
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
                title: "One moment …",
                message: "Drift is getting ready to start.",
                showsActivity: true
            )

        case .needsLocalDevVPN:
            return StepPresentation(
                symbol: "network.badge.shield.half.filled",
                color: .blue,
                title: "Install LocalDevVPN",
                message: "Drift needs the free app LocalDevVPN to talk to your iPhone. Install it and come back. Drift continues automatically.",
                showsActivity: false
            )

        case .needsPairing:
            return StepPresentation(
                symbol: "doc.badge.plus",
                color: .blue,
                title: "One-time setup",
                message: "Get your iPhone's pairing file. Developer Mode must be on in Settings.",
                showsActivity: false
            )

        case .cachingSupportFiles(let message):
            return StepPresentation(
                symbol: "arrow.down.circle.fill",
                color: .blue,
                title: "Preparing Drift",
                message: model.isLaunchingOnWiFi
                    ? "\(message) Keep Wi-Fi connected. The first download is about 17 MB."
                    : "\(message) Keep mobile data on. The first download is about 17 MB.",
                showsActivity: true
            )

        case .openingLocalDevVPN:
            return StepPresentation(
                symbol: "network.badge.shield.half.filled",
                color: .blue,
                title: "Turning on LocalDevVPN",
                message: "Drift returns automatically once the VPN is running.",
                showsActivity: true
            )

        case .settlingLocalDevVPN:
            return StepPresentation(
                symbol: "network.badge.shield.half.filled",
                color: .blue,
                title: "Waiting for LocalDevVPN",
                message: model.isLaunchingOnWiFi
                    ? "Keep Wi-Fi connected a little longer."
                    : "Keep mobile data on a little longer.",
                showsActivity: true
            )

        case .waitingForAirplaneMode:
            return StepPresentation(
                symbol: "airplane",
                color: .blue,
                title: "Turn on Airplane Mode",
                message: "Open Control Center → Airplane Mode ON, keep Wi-Fi OFF. Drift continues automatically once the iPhone is offline.",
                showsActivity: true,
                activityLabel: "Waiting for Airplane Mode"
            )

        case .preparingDevice:
            return StepPresentation(
                symbol: "iphone",
                color: .blue,
                title: "Preparing iPhone",
                message: model.isLaunchingOnWiFi
                    ? "Keep Drift open for a moment."
                    : "Keep Airplane Mode on and Wi-Fi off.",
                showsActivity: true
            )

        case .startingSpoof:
            return StepPresentation(
                symbol: "location.fill",
                color: .blue,
                title: "Setting location",
                message: model.isLaunchingOnWiFi
                    ? "Using your current Wi-Fi."
                    : "Stay in Airplane Mode a little longer.",
                showsActivity: true
            )

        case .handoff:
            return handoffPresentation

        case .succeeded:
            return StepPresentation(
                symbol: "checkmark.circle.fill",
                color: .green,
                title: model.isLaunchingOnWiFi ? "You're there! 🎉" : "Running on mobile data! 🎉",
                message: model.notificationWarningsEnabled
                    ? (model.isLaunchingOnWiFi ? "You can use other apps now." : "You can use other apps on 4G/5G now.")
                    : "The simulated location is active.",
                showsActivity: false
            )

        case .failed(let message):
            return StepPresentation(
                symbol: "exclamationmark.triangle.fill",
                color: .orange,
                title: "That didn't work",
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
                title: "Preparing mobile data",
                message: "Keep Airplane Mode on and Wi-Fi off a little longer.",
                showsActivity: true
            )

        case .waiting(let secondsRemaining):
            return StepPresentation(
                symbol: "antenna.radiowaves.left.and.right",
                color: .blue,
                title: "Turn Airplane Mode OFF now",
                message: "Keep Wi-Fi off. Drift waits up to \(secondsRemaining) seconds for 4G/5G.",
                showsActivity: true,
                activityLabel: "Waiting for mobile data"
            )

        case .verifying:
            return StepPresentation(
                symbol: "antenna.radiowaves.left.and.right",
                color: .blue,
                title: "Checking mobile data",
                message: "Keep Wi-Fi off and Drift open.",
                showsActivity: true
            )

        case .succeeded:
            return StepPresentation(
                symbol: "checkmark.circle.fill",
                color: .green,
                title: "Running on mobile data! 🎉",
                message: "You can use other apps on 4G/5G now.",
                showsActivity: false
            )

        case .failed(let message):
            return StepPresentation(
                symbol: "exclamationmark.triangle.fill",
                color: .orange,
                title: "Switching to mobile data didn't work",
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
    var activityLabel: String = "Loading"
}
