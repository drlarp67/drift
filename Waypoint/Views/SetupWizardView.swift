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
                Text(step == .done ? "Let's go 🚀" : "Next")
            }
            .buttonStyle(GradientButtonStyle())
            .disabled(!canContinue)

            if step != .welcome && step != .done {
                Button("Back") {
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
                bullet("1", "Turn on Developer Mode on the iPhone")
                bullet("2", "Get the free app LocalDevVPN")
                bullet("3", "Get the pairing file")
            }
            .padding(18)
            .glass(cornerRadius: 22)

        case .developerMode:
            VStack(spacing: 12) {
                instruction([
                    "Open the **Settings** app",
                    "**Privacy & Security** → scroll to the bottom",
                    "Turn on **Developer Mode** → iPhone restarts",
                    "After the restart, tap **Turn On**"
                ])
                Button {
                    devModeConfirmed.toggle()
                } label: {
                    Label(
                        devModeConfirmed ? "Developer Mode is on" : "I've done this",
                        systemImage: devModeConfirmed ? "checkmark.circle.fill" : "circle"
                    )
                }
                .buttonStyle(GlassButtonStyle(tint: devModeConfirmed ? Theme.live : .white))
            }

        case .localDevVPN:
            VStack(spacing: 12) {
                statusRow(
                    done: model.isLocalDevVPNInstalled,
                    doneText: "LocalDevVPN is installed",
                    todoText: "LocalDevVPN is still missing"
                )
                if !model.isLocalDevVPNInstalled {
                    Link(destination: localDevVPNAppStoreURL) {
                        Label("Get it from the App Store (free)", systemImage: "arrow.down.app.fill")
                    }
                    .buttonStyle(GradientButtonStyle())
                    Button {
                        model.refreshLocalDevVPNAvailability()
                    } label: {
                        Label("Check again", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(GlassButtonStyle())
                } else {
                    Button {
                        if let url = model.localDevVPNEnableURL() {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Open once & allow VPN", systemImage: "network.badge.shield.half.filled")
                    }
                    .buttonStyle(GlassButtonStyle())
                    Text("When iOS asks to add VPN configurations, tap **Allow**. After that, Drift always turns on LocalDevVPN by itself. You never have to open that app again.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .multilineTextAlignment(.center)
                }
            }

        case .pairing:
            VStack(spacing: 12) {
                statusRow(
                    done: model.pairingState.isReady,
                    doneText: "Pairing file is ready",
                    todoText: "Pairing file is still missing"
                )
                if model.isSideStoreAvailable {
                    Button {
                        model.requestPairingFromSideStore()
                    } label: {
                        Label("Get from SideStore", systemImage: "arrow.up.forward.app.fill")
                    }
                    .buttonStyle(GradientButtonStyle())
                    .disabled(model.isPreparing)
                }
                Button {
                    isChoosingPairingFile = true
                } label: {
                    Label("Choose file", systemImage: "folder.fill")
                }
                .buttonStyle(GlassButtonStyle())
                .disabled(model.isPreparing)

                Text(model.isSideStoreAvailable
                    ? "Easiest: “Get from SideStore”. SideStore opens briefly and sends the file back."
                    : "Create the pairing file once on your PC (see the guide) and save it to the Files app.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }

        case .done:
            VStack(alignment: .leading, spacing: 12) {
                bullet("📍", "Tap a city or search for a place")
                bullet("✨", "Tap **Teleport**")
                bullet("📶", "No Wi-Fi? Drift guides you through the Airplane Mode trick")
                bullet("🔴", "Red button = back to real GPS")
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
        case .welcome: return "Welcome to Drift"
        case .developerMode: return "Developer Mode"
        case .localDevVPN: return "LocalDevVPN"
        case .pairing: return "Pairing file"
        case .done: return "All set!"
        }
    }

    var message: String {
        switch self {
        case .welcome:
            return "Set it up once, then go anywhere in the world with one tap. Takes about 2 minutes."
        case .developerMode:
            return "Developer Mode must be on so Drift can change your location."
        case .localDevVPN:
            return "A small free app that Drift uses to talk to your iPhone. You only have to install it."
        case .pairing:
            return "A digital key that allows Drift to control your iPhone. Needed only once."
        case .done:
            return "How it works:"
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
