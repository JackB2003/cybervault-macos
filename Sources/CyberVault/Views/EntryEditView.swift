import SwiftUI

struct EntryEditView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: VaultStore

    let existingEntry: PasswordEntry?
    let onSave: (PasswordEntry) -> Void

    @State private var name: String
    @State private var url: String
    @State private var username: String
    @State private var password: String
    @State private var notes: String
    @State private var isPasswordVisible = false

    init(existingEntry: PasswordEntry?, onSave: @escaping (PasswordEntry) -> Void) {
        self.existingEntry = existingEntry
        self.onSave = onSave
        _name = State(initialValue: existingEntry?.name ?? "")
        _url = State(initialValue: existingEntry?.url ?? "")
        _username = State(initialValue: existingEntry?.username ?? "")
        _password = State(initialValue: existingEntry?.password ?? "")
        _notes = State(initialValue: existingEntry?.notes ?? "")
    }

    private var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(existingEntry == nil ? "NEW ENTRY" : "EDIT ENTRY")
                .font(CyberTheme.mono(16, weight: .bold))
                .foregroundColor(CyberTheme.neonCyan)

            labeledField("NAME") {
                TextField("", text: $name)
                    .textFieldStyle(NeonFieldStyle())
            }
            labeledField("URL") {
                TextField("", text: $url)
                    .textFieldStyle(NeonFieldStyle())
            }
            labeledField("USERNAME / EMAIL") {
                TextField("", text: $username)
                    .textFieldStyle(NeonFieldStyle())
            }
            labeledField("PASSWORD") {
                HStack {
                    Group {
                        if isPasswordVisible {
                            TextField("", text: $password)
                        } else {
                            SecureField("", text: $password)
                        }
                    }
                    .textFieldStyle(NeonFieldStyle())

                    Button {
                        isPasswordVisible.toggle()
                    } label: {
                        Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                    }
                    .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))
                }
            }
            labeledField("NOTES") {
                TextEditor(text: $notes)
                    .font(CyberTheme.mono)
                    .foregroundColor(CyberTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .frame(height: 100)
                    .background(CyberTheme.bgField)
                    .neonGlow(CyberTheme.neonCyan.opacity(0.6), radius: 4, lineWidth: 1, cornerRadius: 4)
            }

            HStack {
                Spacer()
                Button("CANCEL") { dismiss() }
                    .buttonStyle(NeonButtonStyle(color: CyberTheme.textDim))
                Button("SAVE") { save() }
                    .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : 0.4)
            }
        }
        .padding(24)
        .frame(width: 460)
        .background(CyberTheme.bgVoid)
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

    private func save() {
        var entry = existingEntry ?? PasswordEntry()
        entry.name = name
        entry.url = url
        entry.username = username
        entry.password = password
        entry.notes = notes
        onSave(entry)
        dismiss()
    }
}
