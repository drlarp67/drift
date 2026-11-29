import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @AppStorage("drift.onboardingDone") private var onboardingDone = false

    var body: some View {
        NavigationStack {
            MapSpoofView()
        }
        .sheet(isPresented: $model.isSetupPresented) {
            NavigationStack {
                SetupView()
            }
            .presentationBackground(.ultraThinMaterial)
        }
        .fullScreenCover(isPresented: Binding(
            get: { !onboardingDone },
            set: { onboardingDone = !$0 }
        )) {
            SetupWizardView()
                .environmentObject(model)
        }
        .alert(item: $model.alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
        .preferredColorScheme(.dark)
        .tint(Theme.pink)
    }
}
