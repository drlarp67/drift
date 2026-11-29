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
                    title: "Pairing-Datei",
                    detail: pairingDetail,
                    state: model.pairingState
                )
                setupRow(
                    title: "LocalDevVPN",
                    detail: tunnelDetail,
                    state: localDevVPNState
                )
                setupRow(
                    title: "Entwickler-Unterstützung",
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
                                Label("Pairing-Datei auswählen", systemImage: "folder")
                            }

                            Button {
                                isSideStoreConfirmationPresented = true
                            } label: {
                                Label("Mit SideStore importieren", systemImage: "arrow.up.forward.app")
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
                    Label("Einrichtungs-Assistent öffnen", systemImage: "wand.and.stars")
                }

                if !model.isLocalDevVPNInstalled {
                    Link(destination: localDevVPNAppStoreURL) {
                        Label("LocalDevVPN installieren", systemImage: "arrow.down.app.fill")
                    }
                }
            } header: {
                Text("Einrichtung")
            } footer: {
                Text(model.isSideStoreAvailable ? "Am besten über die Dateien-App. SideStore ist optional." : "Importiere die Pairing-Datei, die für dieses iPhone erstellt wurde.")
            }

            Section {
                Toggle(
                    "Benachrichtigen, wenn es stoppt",
                    isOn: Binding(
                        get: { model.disconnectAlertsEnabled },
                        set: { model.setDisconnectAlertsEnabled($0) }
                    )
                )
                .disabled(model.isUpdatingDisconnectAlerts)

                if model.disconnectAlertsDenied {
                    Link(destination: URL(string: UIApplication.openNotificationSettingsURLString)!) {
                        Label("Mitteilungs-Einstellungen öffnen", systemImage: "bell.badge")
                    }
                }
            } header: {
                Text("Mitteilungen")
            } footer: {
                Text("Warnt dich, wenn der Fake-Standort nicht mehr bestätigt werden kann.")
            }

            Section {
                Toggle("Im Hintergrund aktiv halten", isOn: $model.backgroundKeepAliveEnabled)
            } header: {
                Text("Hintergrund")
            } footer: {
                Text("Hält den Standort, wenn du die App wechselst. Braucht etwas mehr Akku.")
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
                        diagnosticsCopied ? "Kopiert" : "Diagnose kopieren",
                        systemImage: diagnosticsCopied ? "checkmark.circle.fill" : "doc.on.doc"
                    )
                }

                ShareLink(item: DiagnosticsLog.shared.fileLocation) {
                    Label("Diagnose-Datei teilen", systemImage: "square.and.arrow.up")
                }

                Button("Diagnose löschen", role: .destructive) {
                    DiagnosticsLog.shared.clear()
                    diagnosticsCopied = false
                }
            } header: {
                Text("Diagnose")
            } footer: {
                Text("\(DiagnosticsLog.shared.summary). Protokolliert Netzwerkwechsel und Fehlercodes. Pairing-Schlüssel werden nie gespeichert.")
            }

            Section {
                Button("Support-Dateien zurücksetzen", role: .destructive) {
                    model.resetDeveloperImage()
                }
                .disabled(model.isPreparing || model.simulatedCoordinate != nil)
            } header: {
                Text("Fehlerbehebung")
            } footer: {
                Text("Nur nutzen, wenn die Vorbereitung immer wieder fehlschlägt.")
            }
        }
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Fertig") { dismiss() }
            }
        }
        .fileImporter(
            isPresented: $isChoosingPairingFile,
            allowedContentTypes: pairingTypes,
            allowsMultipleSelection: false,
            onCompletion: model.importPairingFile
        )
        .confirmationDialog(
            "Mit SideStore importieren?",
            isPresented: $isSideStoreConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("SideStore öffnen") {
                model.requestPairingFromSideStore()
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("SideStore übergibt die Pairing-Datei über einen Link, der in Logs auftauchen kann. „Pairing-Datei auswählen“ ist privater.")
        }
    }

    private var pairingImportLabel: some View {
        Label(
            model.pairingState.isReady ? "Pairing-Datei ersetzen" : "Pairing-Datei importieren",
            systemImage: "doc.badge.plus"
        )
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.interaction, Rectangle())
    }

    private var pairingDetail: String {
        detail(for: model.pairingState, ready: "Importiert", required: "Fehlt")
    }

    private var tunnelDetail: String {
        detail(for: localDevVPNState, ready: "Verbunden", required: "Bereit zum Verbinden")
    }

    private var localDevVPNState: SetupCheckState {
        model.isLocalDevVPNInstalled ? model.tunnelState : .failed("Nicht installiert")
    }

    private var developerImageDetail: String {
        detail(for: model.developerImageState, ready: "Bereit", required: "Nicht geprüft")
    }

    private func detail(for state: SetupCheckState, ready: String, required: String) -> String {
        switch state {
        case .required: return required
        case .checking: return "Prüfe …"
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
