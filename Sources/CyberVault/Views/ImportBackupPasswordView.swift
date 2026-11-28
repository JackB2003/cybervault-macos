import SwiftUI

struct ImportBackupPasswordView: View {
    @Environment(\.dismiss) private var dismiss

    let onSubmit: (String) -> Void

    @State private var password = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 16) {
            Text("BACKUP PASSWORD")
                .font(CyberTheme.mono(14, weight: .bold))
                .foregroundColor(CyberTheme.neonCyan)

            Text("Enter the master password for the backup you're importing.")
                .font(CyberTheme.mono(11))
                .foregroundColor(CyberTheme.textDim)
                .multilineTextAlignment(.center)

            SecureField("BACKUP PASSWORD", text: $password)
                .textFieldStyle(NeonFieldStyle())
                .focused($focused)
                .onSubmit { submit() }

            HStack {
                Spacer()
                Button("CANCEL") { dismiss() }
                    .buttonStyle(NeonButtonStyle(color: CyberTheme.textDim))
                Button("IMPORT") { submit() }
                    .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))
                    .disabled(password.isEmpty)
                    .opacity(password.isEmpty ? 0.4 : 1)
            }
        }
        .padding(24)
        .frame(width: 380)
        .background(CyberTheme.bgVoid)
        .onAppear { focused = true }
    }

    private func submit() {
        guard !password.isEmpty else { return }
        onSubmit(password)
        dismiss()
    }
}
