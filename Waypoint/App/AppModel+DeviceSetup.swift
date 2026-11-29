import Foundation

extension AppModel {
    func prepareDevice() async {
        guard !isPreparing else { return }
        guard cellularLaunchOperationID == nil else { return }
        guard simulatedCoordinate == nil else {
            presentError(title: "Fake-Standort läuft", message: "Stoppe den Fake-Standort zuerst.")
            return
        }

        do {
            try await prepareDeviceCore()
        } catch {
            await recordPreparationFailure(error)
            presentError(title: "Vorbereitung fehlgeschlagen", error: error)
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
                preparationMessage = "Support-Dateien gelöscht"
            } catch {
                presentError(title: "Zurücksetzen fehlgeschlagen", error: error)
            }
        }
    }


    func prepareDeviceCore() async throws {
        guard !isPreparing else {
            throw DeviceBridgeError.message("Die Vorbereitung läuft schon.")
        }
        guard PairingFileStore.exists else {
            pairingState = .required
            throw DeviceBridgeError.message("Importiere zuerst die Pairing-Datei (Einstellungen → Pairing-Datei).")
        }

        isPreparing = true
        defer { isPreparing = false }

        pairingState = .ready
        tunnelState = .checking
        developerImageState = .required
        preparationMessage = "Verbinde über LocalDevVPN …"

        try await bridge.connect(pairingFile: PairingFileStore.fileURL)
        try Task.checkCancellation()
        tunnelState = .ready
        developerImageState = .checking
        preparationMessage = "Prüfe Support-Dateien …"

        if try await bridge.isDeveloperImageMounted() {
            try Task.checkCancellation()
            developerImageState = .ready
            preparationMessage = "Bereit"
            return
        }

        for artifact in DeveloperImageStore.artifacts where !DeveloperImageStore.isPresent(artifact) {
            preparationMessage = "Lade \(artifact.label) …"
            try await DeveloperImageStore.download(artifact)
            try Task.checkCancellation()
        }

        preparationMessage = "Richte iPhone ein …"
        try await bridge.mountDeveloperImage(DeveloperImageStore.paths)
        try Task.checkCancellation()

        guard try await bridge.isDeveloperImageMounted() else {
            throw DeviceBridgeError.message("iOS hat die Support-Dateien nicht bestätigt. Starte das iPhone neu und versuch es nochmal.")
        }

        developerImageState = .ready
        preparationMessage = "Bereit"
    }

    func recordPreparationFailure(_ error: Error) async {
        await bridge.disconnect()
        if !tunnelState.isReady {
            tunnelState = .failed(error.localizedDescription)
        } else {
            tunnelState = .required
            developerImageState = .failed(error.localizedDescription)
        }
        preparationMessage = "Einrichtung prüfen"
    }
}

