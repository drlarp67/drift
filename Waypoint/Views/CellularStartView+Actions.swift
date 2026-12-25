import SwiftUI
import UIKit

extension CellularStartView {
    var progressDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                Capsule(style: .continuous)
                    .fill(index <= progressIndex ? presentation.color : Color.secondary.opacity(0.18))
                    .frame(width: index == progressIndex ? 22 : 8, height: 8)
            }
        }
        .animation(.easeInOut(duration: 0.24), value: progressIndex)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progress")
        .accessibilityValue("Step \(progressIndex + 1) of 3")
    }

    @ViewBuilder
    var actions: some View {
        switch model.cellularLaunchState {
        case .needsLocalDevVPN:
            VStack(spacing: 11) {
                Link(destination: localDevVPNAppStoreURL) {
                    Label("Install LocalDevVPN", systemImage: "arrow.down.app.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button {
                    model.checkLocalDevVPNInstallation()
                } label: {
                    Label("Check again", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

        case .needsPairing:
            VStack(spacing: 11) {
                Button {
                    isChoosingPairingFile = true
                } label: {
                    Label("Choose pairing file", systemImage: "folder.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(model.isPreparing)

                if model.isSideStoreAvailable {
                    Button {
                        isSideStoreConfirmationPresented = true
                    } label: {
                        Label("Get from SideStore", systemImage: "arrow.up.forward.app.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .disabled(model.isPreparing)
                }

                if model.isPreparing {
                    ProgressView("Importing pairing file …")
                        .font(.footnote)
                }

                Text(model.isSideStoreAvailable
                    ? "Use the pairing file made for this exact iPhone."
                    : "Use the pairing file made for this exact iPhone.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

        case .failed:
            VStack(spacing: 11) {
                Button {
                    model.retryCellularLaunch()
                } label: {
                    Label("Try again", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                if model.canReplacePairingForCellularLaunch {
                    Button {
                        model.replacePairingForCellularLaunch()
                    } label: {
                        Label("Replace pairing file", systemImage: "doc.badge.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }

                Link(destination: localDevVPNAppStoreURL) {
                    Label("LocalDevVPN in the App Store", systemImage: "arrow.up.forward.app")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

        case .succeeded:
            if !model.notificationWarningsEnabled {
                if model.disconnectAlertsDenied {
                    Link(destination: URL(string: UIApplication.openNotificationSettingsURLString)!) {
                        Label("Allow notifications", systemImage: "bell.badge")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                } else {
                    Button {
                        model.setDisconnectAlertsEnabled(true)
                    } label: {
                        Label("Warn me if it stops", systemImage: "bell.badge")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(model.isUpdatingDisconnectAlerts)
                }
            }

        default:
            EmptyView()
        }
    }
}
