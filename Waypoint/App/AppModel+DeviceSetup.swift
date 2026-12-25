import Foundation

extension AppModel {
    func prepareDevice() async {
        guard !isPreparing else { return }
        guard cellularLaunchOperationID == nil else { return }
        guard simulatedCoordinate == nil else {
            presentError(title: "Simulated location is active", message: "Stop the simulated location first.")
            return
        }

        do {
            try await prepareDeviceCore()
        } catch {
            await recordPreparationFailure(error)
            presentError(title: "Preparation failed", error: error)
        }
    }

    func showError(title: String, error: Error) {
        presentError(title: title, error: error)
    }

    func resetDeveloperImage() {
        guard simulatedCoordinate == nil,
              cellularLaunchOperationID == nil,
              !isPreparing else { return }
        isPreparing = true
        Task {
            defer { isPreparing = false }
            await bridge.disconnect()
            do {
                try DeveloperImageStore.removeAll()
                tunnelState = .required
                developerImageState = .required
                preparationMessage = "Support files deleted"
            } catch {
                presentError(title: "Reset failed", error: error)
            }
        }
    }


    func prepareDeviceCore() async throws {
        guard !isPreparing else {
            throw DeviceBridgeError.message("Preparation is already running.")
        }
        guard PairingFileStore.exists else {
            pairingState = .required
            throw DeviceBridgeError.message("Import the pairing file first (Settings → Pairing file).")
        }

        isPreparing = true
        defer { isPreparing = false }

        pairingState = .ready
        tunnelState = .checking
        developerImageState = .required
        preparationMessage = "Connecting through LocalDevVPN …"

        try await bridge.connect(pairingFile: PairingFileStore.fileURL)
        try Task.checkCancellation()
        tunnelState = .ready
        developerImageState = .checking
        preparationMessage = "Checking support files …"

        if try await bridge.isDeveloperImageMounted() {
            try Task.checkCancellation()
            developerImageState = .ready
            preparationMessage = "Ready"
            return
        }

        for artifact in DeveloperImageStore.artifacts where !DeveloperImageStore.isPresent(artifact) {
            preparationMessage = "Downloading \(artifact.label) …"
            try await DeveloperImageStore.download(artifact)
            try Task.checkCancellation()
        }

        preparationMessage = "Setting up iPhone …"
        try await bridge.mountDeveloperImage(DeveloperImageStore.paths)
        try Task.checkCancellation()

        guard try await bridge.isDeveloperImageMounted() else {
            throw DeviceBridgeError.message("iOS did not confirm the support files. Restart the iPhone and try again.")
        }

        developerImageState = .ready
        preparationMessage = "Ready"
    }

    func recordPreparationFailure(_ error: Error) async {
        await bridge.disconnect()
        if !tunnelState.isReady {
            tunnelState = .failed(error.localizedDescription)
        } else {
            tunnelState = .required
            developerImageState = .failed(error.localizedDescription)
        }
        preparationMessage = "Check setup"
    }
}

