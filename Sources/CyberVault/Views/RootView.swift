import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: VaultStore

    var body: some View {
        ZStack {
            CyberTheme.bgVoid.ignoresSafeArea()

            Group {
                switch store.lockState {
                case .needsSetup:
                    SetupMasterPasswordView()
                case .locked:
                    UnlockView()
                case .unlocked:
                    VaultListView()
                }
            }
        }
        .scanlines()
    }
}
