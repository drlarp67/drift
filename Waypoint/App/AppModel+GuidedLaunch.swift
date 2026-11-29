import Foundation
import UIKit

extension AppModel {
    func beginAdaptiveLaunch(at coordinate: SelectedCoordinate) {
        let route: GuidedLaunchRoute
        switch CellularPathMonitor.shared.activeConnection {
        case .wifi:
            route = .wifi
        case .cellular:
            route = .cellular
        case .unknown, .offline:
            DiagnosticsLog.shared.record(
                "guided",
                "adaptive route unavailable",
                metadata: ["path": CellularPathMonitor.shared.diagnosticSummary]
            )
            return
        }
        DiagnosticsLog.shared.record(
            "guided",
            "adaptive route selected",
            metadata: [
                "route": route == .wifi ? "wifi" : "cellular",
                "path": CellularPathMonitor.shared.diagnosticSummary
            ]
        )
        beginGuidedLaunch(at: coordinate, route: route)
    }

    func continueGuidedLaunchAfterLocalDevVPNIfNeeded() {
        guard let operationID = cellularLaunchOperationID,
              case .needsLocalDevVPN = cellularLaunchState else {
            return
        }

        refreshLocalDevVPNAvailability()
        guard isLocalDevVPNInstalled else { return }

        if PairingFileStore.exists {
            startCellularPreflight(operationID: operationID)
        } else {
            cellularLaunchState = .needsPairing
        }
    }

    private func beginGuidedLaunch(at coordinate: SelectedCoordinate, route: GuidedLaunchRoute) {
        guard coordinate.isValid,
              simulatedCoordinate == nil,
              !isChangingSimulation,
              !isPreparing,
              cellularLaunchOperationID == nil else {
            return
        }

        let operationID = UUID()
        refreshLocalDevVPNAvailability()
        cellularLaunchOperationID = operationID
        pendingCellularCoordinate = coordinate
        pendingLaunchRoute = route
        DiagnosticsLog.shared.record(
            "guided",
            "launch started",
            metadata: [
                "operation": operationID.uuidString,
                "route": route == .wifi ? "wifi" : "cellular",
                "lat": String(format: "%.6f", coordinate.latitude),
                "lon": String(format: "%.6f", coordinate.longitude),
                "path": CellularPathMonitor.shared.diagnosticSummary
            ]
        )
        if !isLocalDevVPNInstalled {
            cellularLaunchState = .needsLocalDevVPN
        } else {
            cellularLaunchState = PairingFileStore.exists
                ? .cachingSupportFiles("Prüfe einmalige Dateien …")
                : .needsPairing
        }
        isCellularStartPresented = true
        isSetupPresented = false
        didLeaveForLocalDevVPN = false
        _ = CellularPathMonitor.shared

        if isLocalDevVPNInstalled, PairingFileStore.exists {
            startCellularPreflight(operationID: operationID)
        }
    }

    func cancelCellularLaunch() {
        guard canCancelCellularLaunch else { return }
        let operationID = cellularLaunchOperationID
        DiagnosticsLog.shared.record(
            "guided",
            "launch cancel requested",
            metadata: [
                "operation": operationID?.uuidString ?? "-",
                "state": String(describing: cellularLaunchState)
            ]
        )
        let needsBridgeCleanup: Bool
        if case .preparingDevice = cellularLaunchState {
            needsBridgeCleanup = true
        } else {
            needsBridgeCleanup = false
        }

        cellularLaunchTask?.cancel()

        if needsBridgeCleanup, let operationID {
            pendingCellularCoordinate = nil
            pendingLaunchRoute = nil
            cellularLaunchState = .idle
            isCellularStartPresented = false
            didLeaveForLocalDevVPN = false
            cellularLaunchTask = Task { [weak self] in
                guard let self else { return }
                await bridge.disconnect()
                guard cellularLaunchOperationID == operationID else { return }
                invalidateConnectionReadiness()
                cellularLaunchTask = nil
                cellularLaunchOperationID = nil
            }
            return
        }

        cellularLaunchTask = nil
        cellularLaunchOperationID = nil
        pendingCellularCoordinate = nil
        pendingLaunchRoute = nil
        cellularLaunchState = .idle
        isCellularStartPresented = false
        didLeaveForLocalDevVPN = false
    }

    func retryCellularLaunch() {
        guard case .failed = cellularLaunchState,
              let operationID = cellularLaunchOperationID,
              pendingCellularCoordinate != nil else {
            return
        }

        DiagnosticsLog.shared.record(
            "guided",
            "launch retry requested",
            metadata: [
                "operation": operationID.uuidString,
                "has_session": String(simulationSessionID != nil),
                "path": CellularPathMonitor.shared.diagnosticSummary
            ]
        )
        if simulatedCoordinate != nil, simulationSessionID != nil {
            waitForOfflineThenRetryHandoff(operationID: operationID)
        } else if PairingFileStore.exists {
            startCellularPreflight(operationID: operationID)
        } else {
            cellularLaunchState = .needsPairing
        }
    }

    func replacePairingForCellularLaunch() {
        guard canReplacePairingForCellularLaunch else { return }
        cellularLaunchTask?.cancel()
        cellularLaunchTask = nil
        pairingState = .required
        tunnelState = .required
        developerImageState = .required
        preparationMessage = "Wähle eine neue Pairing-Datei"
        cellularLaunchState = .needsPairing
    }

    func closeCellularLaunch() {
        cellularLaunchTask?.cancel()
        cellularLaunchTask = nil
        cellularLaunchOperationID = nil
        pendingCellularCoordinate = nil
        pendingLaunchRoute = nil
        cellularLaunchState = .idle
        isCellularStartPresented = false
        didLeaveForLocalDevVPN = false
    }

    func finishCellularLaunch() {
        guard case .succeeded = cellularLaunchState else { return }
        closeCellularLaunch()
    }


    func continueCellularLaunchAfterPairingIfNeeded() {
        guard let operationID = cellularLaunchOperationID,
              case .needsPairing = cellularLaunchState else {
            return
        }
        startCellularPreflight(operationID: operationID)
    }

    private func startCellularPreflight(operationID: UUID) {
        cellularLaunchTask?.cancel()
        cellularLaunchTask = nil
        refreshLocalDevVPNAvailability()
        guard isLocalDevVPNInstalled else {
            cellularLaunchState = .needsLocalDevVPN
            return
        }
        DiagnosticsLog.shared.record(
            "guided",
            "preflight started",
            metadata: [
                "operation": operationID.uuidString,
                "route": pendingLaunchRoute == .wifi ? "wifi" : "cellular",
                "path": CellularPathMonitor.shared.diagnosticSummary
            ]
        )
        cancelCellularHandoffWork(resetState: simulatedCoordinate == nil)
        cellularLaunchState = .cachingSupportFiles("Prüfe einmalige Dateien …")

        cellularLaunchTask = Task { [weak self] in
            guard let self else { return }

            do {
                for artifact in DeveloperImageStore.artifacts where !DeveloperImageStore.isPresent(artifact) {
                    guard cellularLaunchOperationID == operationID else { return }
                    cellularLaunchState = .cachingSupportFiles("Lade \(artifact.label) …")
                    try await DeveloperImageStore.download(artifact)
                    try Task.checkCancellation()
                }

                guard cellularLaunchOperationID == operationID else { return }
                cellularLaunchState = .cachingSupportFiles("Schließe Einrichtung ab …")
                guard cellularLaunchOperationID == operationID else { return }
                cellularLaunchState = .openingLocalDevVPN
                didLeaveForLocalDevVPN = false
                let didOpen = await openLocalDevVPN()
                try Task.checkCancellation()

                guard cellularLaunchOperationID == operationID else { return }
                cellularLaunchTask = nil
                DiagnosticsLog.shared.record(
                    "guided",
                    "localdevvpn open result",
                    metadata: [
                        "operation": operationID.uuidString,
                        "opened": String(didOpen),
                        "path": CellularPathMonitor.shared.diagnosticSummary
                    ]
                )
                if !didOpen {
                    if isLocalDevVPNInstalled {
                        failCellularLaunch(
                            "LocalDevVPN konnte nicht geöffnet werden. Aktualisiere sie im App Store und versuch es nochmal.",
                            operationID: operationID
                        )
                    } else {
                        cellularLaunchState = .needsLocalDevVPN
                    }
                }
            } catch is CancellationError {
                return
            } catch {
                let connectionAdvice = pendingLaunchRoute == .wifi
                    ? "Prüfe dein WLAN und versuch es nochmal."
                    : "Schalte mobile Daten an und versuch es nochmal."
                failCellularLaunch(
                    "Drift konnte die einmaligen Support-Dateien nicht laden. \(connectionAdvice)\n\n\(error.localizedDescription)",
                    operationID: operationID
                )
            }
        }
    }

    private func openLocalDevVPN() async -> Bool {
        guard let url = localDevVPNEnableURL(),
              UIApplication.shared.canOpenURL(url) else {
            isLocalDevVPNInstalled = false
            return false
        }

        return await withCheckedContinuation { continuation in
            UIApplication.shared.open(url) { didOpen in
                continuation.resume(returning: didOpen)
            }
        }
    }


    private func waitForOfflineThenRetryHandoff(operationID: UUID) {
        cellularLaunchTask?.cancel()
        cellularLaunchState = .waitingForAirplaneMode
        DiagnosticsLog.shared.record(
            "guided",
            "retry waiting for airplane mode",
            metadata: [
                "operation": operationID.uuidString,
                "path": CellularPathMonitor.shared.diagnosticSummary
            ]
        )
        cellularLaunchTask = Task { [weak self] in
            guard let self else { return }

            while cellularLaunchOperationID == operationID {
                if isApplicationActive,
                   CellularPathMonitor.shared.isOffline(stableFor: 1) {
                    break
                }

                do {
                    try await Task.sleep(for: .milliseconds(250))
                } catch {
                    return
                }
            }

            guard !Task.isCancelled,
                  cellularLaunchOperationID == operationID,
                  simulatedCoordinate != nil,
                  simulationSessionID != nil else {
                return
            }

            DiagnosticsLog.shared.record(
                "guided",
                "retry offline confirmed; arming handoff",
                metadata: [
                    "operation": operationID.uuidString,
                    "path": CellularPathMonitor.shared.diagnosticSummary
                ]
            )
            cellularLaunchState = .handoff
            cellularLaunchTask = nil
            armCellularHandoff()
        }
    }
}

