import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SetupView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var isChoosingPairingFile = false
    @State private var isSideStoreConfirmationPresented = false
    @State private var diagnosticsCopied = false

    private let localDevVPNAppStoreURL = URL(string: "https://apps.apple.com/app/id6755608044")!

    private let pairingTypes: [UTType] = [
        UTType(filenameExtension: "mobiledevicepairing", conformingTo: .data)!,
        UTType(filenameExtension: "mobiledevicepair", conformingTo: .data)!,
        .propertyList,
        .json,
        .data
    ]

    var body: some View {
        List {
            Section {
                setupRow(
                    title: "Pairing file",
                    detail: pairingDetail,
                    state: model.pairingState
                )
                setupRow(
                    title: "LocalDevVPN",
                    detail: tunnelDetail,
                    state: localDevVPNState
                )
                setupRow(
                    title: "Developer support",
                    detail: developerImageDetail,
                    state: model.developerImageState
                )
            } header: {
                Text("Status")
            }

            Section {
                Group {
                    if model.isSideStoreAvailable {
                        Menu {
                            Button {
                                isChoosingPairingFile = true
                            } label: {
                                Label("Choose pairing file", systemImage: "folder")
                            }

                            Button {
                                isSideStoreConfirmationPresented = true
                            } label: {
                                Label("Import with SideStore", systemImage: "arrow.up.forward.app")
                            }
                        } label: {
                            pairingImportLabel
                        }
                    } else {
                        Button {
                            isChoosingPairingFile = true
                        } label: {
                            pairingImportLabel
                        }
                    }
                }
                .disabled(model.isPreparing || model.simulatedCoordinate != nil)

                Button {
                    dismiss()
                    UserDefaults.standard.set(false, forKey: "drift.onboardingDone")
                } label: {
                    Label("Open setup assistant", systemImage: "wand.and.stars")
                }

                if !model.isLocalDevVPNInstalled {
                    Link(destination: localDevVPNAppStoreURL) {
                        Label("Install LocalDevVPN", systemImage: "arrow.down.app.fill")
                    }
                }
            } header: {
                Text("Setup")
            } footer: {
                Text(model.isSideStoreAvailable ? "The Files app works best. SideStore is optional." : "Import the pairing file created for this iPhone.")
            }

            Section {
                Toggle(
                    "Notify me if it stops",
                    isOn: Binding(
                        get: { model.disconnectAlertsEnabled },
                        set: { model.setDisconnectAlertsEnabled($0) }
                    )
                )
                .disabled(model.isUpdatingDisconnectAlerts)

                if model.disconnectAlertsDenied {
                    Link(destination: URL(string: UIApplication.openNotificationSettingsURLString)!) {
                        Label("Open notification settings", systemImage: "bell.badge")
                    }
                }
            } header: {
                Text("Notifications")
            } footer: {
                Text("Warns you when the simulated location can no longer be confirmed.")
            }

            Section {
                Toggle("Keep active in the background", isOn: $model.backgroundKeepAliveEnabled)
            } header: {
                Text("Background")
            } footer: {
                Text("Keeps the location when you switch apps. Uses a little more battery.")
            }

            Section {
                Button {
                    UIPasteboard.general.string = DiagnosticsLog.shared.exportText()
                    diagnosticsCopied = true
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        diagnosticsCopied = false
                    }
                } label: {
                    Label(
                        diagnosticsCopied ? "Copied" : "Copy diagnostics",
                        systemImage: diagnosticsCopied ? "checkmark.circle.fill" : "doc.on.doc"
                    )
                }

                ShareLink(item: DiagnosticsLog.shared.fileLocation) {
                    Label("Share diagnostics file", systemImage: "square.and.arrow.up")
                }

                Button("Delete diagnostics", role: .destructive) {
                    DiagnosticsLog.shared.clear()
                    diagnosticsCopied = false
                }
            } header: {
                Text("Diagnostics")
            } footer: {
                Text("\(DiagnosticsLog.shared.summary). Logs network changes and error codes. Pairing keys are never saved.")
            }

            Section {
                Button("Reset support files", role: .destructive) {
                    model.resetDeveloperImage()
                }
                .disabled(model.isPreparing || model.simulatedCoordinate != nil)
            } header: {
                Text("Troubleshooting")
            } footer: {
                Text("Only use this if preparation keeps failing.")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .fileImporter(
            isPresented: $isChoosingPairingFile,
            allowedContentTypes: pairingTypes,
            allowsMultipleSelection: false,
            onCompletion: model.importPairingFile
        )
        .confirmationDialog(
            "Import with SideStore?",
            isPresented: $isSideStoreConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Open SideStore") {
                model.requestPairingFromSideStore()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("SideStore passes the pairing file through a link that can show up in logs. “Choose pairing file” is more private.")
        }
    }

    private var pairingImportLabel: some View {
        Label(
            model.pairingState.isReady ? "Replace pairing file" : "Import pairing file",
            systemImage: "doc.badge.plus"
        )
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.interaction, Rectangle())
    }

    private var pairingDetail: String {
        detail(for: model.pairingState, ready: "Imported", required: "Missing")
    }

    private var tunnelDetail: String {
        detail(for: localDevVPNState, ready: "Connected", required: "Ready to connect")
    }

    private var localDevVPNState: SetupCheckState {
        model.isLocalDevVPNInstalled ? model.tunnelState : .failed("Not installed")
    }

    private var developerImageDetail: String {
        detail(for: model.developerImageState, ready: "Ready", required: "Not checked")
    }

    private func detail(for state: SetupCheckState, ready: String, required: String) -> String {
        switch state {
        case .required: return required
        case .checking: return "Checking …"
        case .ready: return ready
        case .failed(let message): return message
        }
    }

    private func setupRow(title: String, detail: String, state: SetupCheckState) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol(for: state))
                .foregroundStyle(color(for: state))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
            }
        }
        .padding(.vertical, 2)
    }

    private func symbol(for state: SetupCheckState) -> String {
        switch state {
        case .required: return "circle"
        case .checking: return "arrow.triangle.2.circlepath"
        case .ready: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }

    private func color(for state: SetupCheckState) -> Color {
        switch state {
        case .required: return .secondary
        case .checking: return .blue
        case .ready: return .green
        case .failed: return .orange
        }
    }
}
