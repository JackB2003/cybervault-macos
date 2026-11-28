import SwiftUI

struct SetupMasterPasswordView: View {
    @EnvironmentObject var store: VaultStore

    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var acknowledgedNoRecovery: Bool = false
    @State private var errorMessage: String?

    private var canCreate: Bool {
        password.count >= 8 && password == confirmPassword && acknowledgedNoRecovery
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            GlitchText(text: "CYBERVAULT")
            Text("INITIALIZE ENCRYPTED VAULT")
                .font(CyberTheme.mono(12, weight: .semibold))
                .foregroundColor(CyberTheme.textDim)
                .tracking(4)

            VStack(alignment: .leading, spacing: 14) {
                labeledField("MASTER PASSWORD") {
                    SecureField("", text: $password)
                        .textFieldStyle(NeonFieldStyle())
                }
                labeledField("CONFIRM PASSWORD") {
                    SecureField("", text: $confirmPassword)
                        .textFieldStyle(NeonFieldStyle())
                }

                Toggle(isOn: $acknowledgedNoRecovery) {
                    Text("I understand this password cannot be recovered. If I forget it, my vault is permanently inaccessible.")
                        .font(CyberTheme.mono(11))
                        .foregroundColor(CyberTheme.neonYellow)
                }
                .toggleStyle(.checkbox)

                if let errorMessage {
                    Text(errorMessage)
                        .font(CyberTheme.mono(11))
                        .foregroundColor(CyberTheme.neonMagenta)
                }

                Button("CREATE VAULT") {
                    createVault()
                }
                .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))
                .disabled(!canCreate)
                .opacity(canCreate ? 1 : 0.4)
                .frame(maxWidth: .infinity)
            }
            .padding(28)
            .background(CyberTheme.bgPanel)
            .neonGlow(CyberTheme.neonMagenta.opacity(0.5), radius: 10, cornerRadius: 8)
            .frame(width: 420)

            Spacer()
        }
    }

    @ViewBuilder
    private func labeledField<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(CyberTheme.mono(10, weight: .semibold))
                .foregroundColor(CyberTheme.neonCyan)
                .tracking(2)
            content()
        }
    }

    private func createVault() {
        guard password.count >= 8 else {
            errorMessage = "Password must be at least 8 characters."
            return
        }
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return
        }
        do {
            try store.createVault(password: password)
        } catch {
            errorMessage = "Failed to create vault: \(error.localizedDescription)"
        }
    }
}
