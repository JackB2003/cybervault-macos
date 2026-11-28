import SwiftUI

struct UnlockView: View {
    @EnvironmentObject var store: VaultStore
    @State private var password: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            GlitchText(text: "CYBERVAULT")
            Text("VAULT LOCKED")
                .font(CyberTheme.mono(12, weight: .semibold))
                .foregroundColor(CyberTheme.textDim)
                .tracking(4)

            VStack(spacing: 14) {
                SecureField("MASTER PASSWORD", text: $password)
                    .textFieldStyle(NeonFieldStyle())
                    .focused($focused)
                    .onSubmit { unlock() }

                if let error = store.unlockErrorMessage {
                    Text(error)
                        .font(CyberTheme.mono(11))
                        .foregroundColor(CyberTheme.neonMagenta)
                }

                Button("UNLOCK") { unlock() }
                    .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))
                    .frame(maxWidth: .infinity)
            }
            .padding(28)
            .background(CyberTheme.bgPanel)
            .neonGlow(CyberTheme.neonCyan.opacity(0.5), radius: 10, cornerRadius: 8)
            .frame(width: 380)

            Spacer()
        }
        .onAppear { focused = true }
    }

    private func unlock() {
        store.unlock(password: password)
        password = ""
    }
}
