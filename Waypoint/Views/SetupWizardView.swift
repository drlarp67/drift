import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// First-run assistant: walks through Developer Mode, LocalDevVPN and the pairing file in German.
struct SetupWizardView: View {
    @EnvironmentObject private var model: AppModel
    @AppStorage("drift.onboardingDone") private var onboardingDone = false
    @AppStorage("drift.devModeConfirmed") private var devModeConfirmed = false
    @State private var step: WizardStep = .welcome
    @State private var isChoosingPairingFile = false

    private let localDevVPNAppStoreURL = URL(string: "https://apps.apple.com/app/id6755608044")!

    private let pairingTypes: [UTType] = [
        UTType(filenameExtension: "mobiledevicepairing", conformingTo: .data)!,
        UTType(filenameExtension: "mobiledevicepair", conformingTo: .data)!,
        .propertyList,
        .json,
        .data
    ]

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                header
                    .padding(.top, 12)

                ScrollView {
                    VStack(spacing: 22) {
                        WizardHero(symbol: step.symbol, isDone: isStepDone)
                            .padding(.top, 28)

                        VStack(spacing: 10) {
                            Text(step.title)
                                .font(.system(.title, design: .rounded, weight: .bold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                            Text(step.message)
                                .font(.system(.body, design: .rounded))
                                .foregroundStyle(Theme.secondaryText)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        stepContent
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }

                footer
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
            }
        }
        .preferredColorScheme(.dark)
        .fileImporter(
            isPresented: $isChoosingPairingFile,
            allowedContentTypes: pairingTypes,
            allowsMultipleSelection: false,
            onCompletion: model.importPairingFile
        )
        .onAppear {
            model.refreshLocalState()
        }
        .alert(item: $model.alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    // MARK: - Layout

    private var background: some View {
        ZStack {
            Color(red: 0.05, green: 0.04, blue: 0.10)
            Circle()
                .fill(Theme.violet.opacity(0.45))
                .frame(width: 420, height: 420)
                .blur(radius: 120)
                .offset(x: -140, y: -300)
            Circle()
                .fill(Theme.pink.opacity(0.35))
                .frame(width: 380, height: 380)
                .blur(radius: 120)
                .offset(x: 160, y: 320)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(spacing: 6) {
            ForEach(WizardStep.allCases, id: \.self) { item in
                Capsule()
                    .fill(item.rawValue <= step.rawValue ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Color.white.opacity(0.15)))
                    .frame(height: 5)
            }
        }
        .padding(.horizontal, 24)
        .animation(.easeInOut(duration: 0.25), value: step)
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button {
                advance()
            } label: {
                Text(step == .done ? "Los geht's 🚀" : "Weiter")
            }
            .buttonStyle(GradientButtonStyle())
            .disabled(!canContinue)

            if step != .welcome && step != .done {
                Button("Zurück") {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        step = WizardStep(rawValue: step.rawValue - 1) ?? .welcome
                    }
                }
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.secondaryText)
            }
        }
    }

    // MARK: - Step content

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case .welcome:
            VStack(alignment: .leading, spacing: 12) {
                bullet("1", "Entwicklermodus am iPhone einschalten")
                bullet("2", "Gratis-App LocalDevVPN laden")
                bullet("3", "Pairing-Datei holen")
            }
            .padding(18)
            .glass(cornerRadius: 22)

        case .developerMode:
            VStack(spacing: 12) {
                instruction([
                    "Öffne die **Einstellungen**-App",
                    "**Datenschutz & Sicherheit** → ganz nach unten",
                    "**Entwicklermodus** einschalten → iPhone startet neu",
                    "Nach dem Neustart **Aktivieren** tippen"
                ])
                Button {
                    devModeConfirmed.toggle()
                } label: {
                    Label(
                        devModeConfirmed ? "Entwicklermodus ist an" : "Hab ich gemacht",
                        systemImage: devModeConfirmed ? "checkmark.circle.fill" : "circle"
                    )
                }
                .buttonStyle(GlassButtonStyle(tint: devModeConfirmed ? Theme.live : .white))
            }

        case .localDevVPN:
            VStack(spacing: 12) {
                statusRow(
                    done: model.isLocalDevVPNInstalled,
                    doneText: "LocalDevVPN ist installiert",
                    todoText: "LocalDevVPN fehlt noch"
                )
                if !model.isLocalDevVPNInstalled {
                    Link(destination: localDevVPNAppStoreURL) {
                        Label("Im App Store laden (gratis)", systemImage: "arrow.down.app.fill")
                    }
                    .buttonStyle(GradientButtonStyle())
                    Button {
                        model.refreshLocalDevVPNAvailability()
                    } label: {
                        Label("Nochmal prüfen", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(GlassButtonStyle())
                } else {
                    Button {
                        if let url = model.localDevVPNEnableURL() {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Einmal öffnen & VPN erlauben", systemImage: "network.badge.shield.half.filled")
                    }
                    .buttonStyle(GlassButtonStyle())
                    Text("Wenn iOS fragt „VPN-Konfiguration hinzufügen?“, tippe auf **Erlauben**. Danach schaltet Drift LocalDevVPN immer selbst an – du musst die App nie wieder öffnen.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .multilineTextAlignment(.center)
                }
            }

        case .pairing:
            VStack(spacing: 12) {
                statusRow(
                    done: model.pairingState.isReady,
                    doneText: "Pairing-Datei ist da",
                    todoText: "Pairing-Datei fehlt noch"
                )
                if model.isSideStoreAvailable {
                    Button {
                        model.requestPairingFromSideStore()
                    } label: {
                        Label("Von SideStore holen", systemImage: "arrow.up.forward.app.fill")
                    }
                    .buttonStyle(GradientButtonStyle())
                    .disabled(model.isPreparing)
                }
                Button {
                    isChoosingPairingFile = true
                } label: {
                    Label("Datei auswählen", systemImage: "folder.fill")
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(model.isPreparing)

                Text(model.isSideStoreAvailable
                    ? "Am einfachsten: „Von SideStore holen“. SideStore öffnet sich kurz und schickt die Datei zurück."
                    : "Die Pairing-Datei erstellst du einmal am PC (siehe Anleitung) und legst sie in die Dateien-App.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }

        case .done:
            VStack(alignment: .leading, spacing: 12) {
                bullet("📍", "Stadt antippen oder Ort suchen")
                bullet("✨", "Auf **Teleportieren** tippen")
                bullet("📶", "Ohne WLAN? Drift führt dich durch den Flugmodus-Trick")
                bullet("🔴", "Roter Knopf = echtes GPS zurück")
            }
            .padding(18)
            .glass(cornerRadius: 22)
        }
    }

    private func bullet(_ badge: String, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 14) {
            Text(badge)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Theme.accent, in: Circle())
            Text(text)
                .font(.system(.body, design: .rounded, weight: .medium))
                .foregroundStyle(.white)
            Spacer(minLength: 0)
        }
    }

    private func instruction(_ lines: [LocalizedStringKey]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                bullet("\(index + 1)", line)
            }
        }
        .padding(18)
        .glass(cornerRadius: 22)
    }

    private func statusRow(done: Bool, doneText: String, todoText: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundStyle(done ? Theme.live : Theme.orange)
            Text(done ? doneText : todoText)
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(.white)
            Spacer(minLength: 0)
        }
        .padding(14)
        .glass(cornerRadius: 16)
        .animation(.easeInOut, value: done)
    }

    // MARK: - Logic

    private var isStepDone: Bool {
        switch step {
        case .welcome, .done: return true
        case .developerMode: return devModeConfirmed
        case .localDevVPN: return model.isLocalDevVPNInstalled
        case .pairing: return model.pairingState.isReady
        }
    }

    private var canContinue: Bool {
        switch step {
        case .welcome, .done: return true
        case .developerMode: return devModeConfirmed
        case .localDevVPN: return model.isLocalDevVPNInstalled
        case .pairing: return model.pairingState.isReady
        }
    }

    private func advance() {
        if step == .done {
            onboardingDone = true
            return
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            step = WizardStep(rawValue: step.rawValue + 1) ?? .done
        }
    }
}

enum WizardStep: Int, CaseIterable {
    case welcome, developerMode, localDevVPN, pairing, done

    var symbol: String {
        switch self {
        case .welcome: return "sparkles"
        case .developerMode: return "hammer.fill"
        case .localDevVPN: return "network.badge.shield.half.filled"
        case .pairing: return "key.fill"
        case .done: return "checkmark.seal.fill"
        }
    }

    var title: String {
        switch self {
        case .welcome: return "Willkommen bei Drift"
        case .developerMode: return "Entwicklermodus"
        case .localDevVPN: return "LocalDevVPN"
        case .pairing: return "Pairing-Datei"
        case .done: return "Alles bereit!"
        }
    }

    var message: String {
        switch self {
        case .welcome:
            return "Einmal einrichten, dann bist du mit einem Tipp überall auf der Welt. Dauert ca. 2 Minuten."
        case .developerMode:
            return "Damit Drift deinen Standort ändern darf, muss der Entwicklermodus an sein."
        case .localDevVPN:
            return "Eine kleine Gratis-App, über die Drift mit deinem iPhone redet. Du musst sie nur installieren."
        case .pairing:
            return "Ein digitaler Schlüssel, der Drift erlaubt, dein iPhone zu steuern. Nur einmal nötig."
        case .done:
            return "So funktioniert's:"
        }
    }
}

private struct WizardHero: View {
    let symbol: String
    let isDone: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.glow)
                .frame(width: 112, height: 112)
                .shadow(color: Theme.pink.opacity(0.6), radius: 30)
            Image(systemName: isDone ? symbol : symbol)
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
        }
    }
}
