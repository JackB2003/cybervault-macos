import SwiftUI
import AppKit

struct EntryDetailView: View {
    @EnvironmentObject var store: VaultStore
    let entryID: UUID

    @State private var isPasswordVisible = false
    @State private var isPresentingEdit = false
    @State private var isPresentingDeleteConfirm = false

    private var entry: PasswordEntry? {
        store.entries.first { $0.id == entryID }
    }

    var body: some View {
        if let entry {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text(entry.name.isEmpty ? "UNTITLED" : entry.name)
                            .font(CyberTheme.mono(22, weight: .bold))
                            .foregroundColor(CyberTheme.textPrimary)
                        Spacer()
                        Button {
                            isPresentingEdit = true
                        } label: {
                            Label("EDIT", systemImage: "pencil")
                        }
                        .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))

                        Button {
                            isPresentingDeleteConfirm = true
                        } label: {
                            Label("DELETE", systemImage: "trash")
                        }
                        .buttonStyle(NeonButtonStyle(color: CyberTheme.neonMagenta))
                    }

                    fieldRow(label: "URL", value: entry.url) {
                        Button {
                            openURL(entry.url)
                            store.noteActivity()
                        } label: {
                            Label("OPEN", systemImage: "arrow.up.right.square")
                        }
                        .buttonStyle(NeonButtonStyle(color: CyberTheme.neonYellow))
                        .disabled(entry.url.isEmpty)
                        copyButton(entry.url)
                    }

                    fieldRow(label: "USERNAME / EMAIL", value: entry.username) {
                        copyButton(entry.username)
                    }

                    fieldRow(label: "PASSWORD", value: isPasswordVisible ? entry.password : String(repeating: "•", count: 12)) {
                        Button {
                            isPasswordVisible.toggle()
                            store.noteActivity()
                        } label: {
                            Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                        }
                        .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))
                        copyButton(entry.password)
                    }

                    fieldRow(label: "NOTES", value: entry.notes.isEmpty ? "—" : entry.notes, multiline: true) {
                        copyButton(entry.notes)
                    }

                    Spacer()
                }
                .padding(28)
            }
            .background(CyberTheme.bgVoid)
            .sheet(isPresented: $isPresentingEdit) {
                EntryEditView(existingEntry: entry) { updated in
                    store.updateEntry(updated)
                }
            }
            .alert("Delete this entry?", isPresented: $isPresentingDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    store.deleteEntry(entry)
                }
            } message: {
                Text("This cannot be undone.")
            }
        } else {
            Color.clear
        }
    }

    @ViewBuilder
    private func fieldRow<Actions: View>(label: String, value: String, multiline: Bool = false, @ViewBuilder actions: () -> Actions) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(CyberTheme.mono(10, weight: .semibold))
                .foregroundColor(CyberTheme.neonCyan)
                .tracking(2)
            HStack(alignment: .top) {
                Text(value.isEmpty ? "—" : value)
                    .font(CyberTheme.mono(13))
                    .foregroundColor(CyberTheme.textPrimary)
                    .lineLimit(multiline ? nil : 1)
                    .truncationMode(.tail)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                actions()
            }
            .padding(12)
            .background(CyberTheme.bgPanel)
            .neonGlow(CyberTheme.neonCyan.opacity(0.25), radius: 3, lineWidth: 1, cornerRadius: 6)
        }
    }

    private func copyButton(_ value: String) -> some View {
        Button {
            ClipboardService.copy(value)
            store.noteActivity()
        } label: {
            Label("COPY", systemImage: "doc.on.doc")
        }
        .buttonStyle(NeonButtonStyle(color: CyberTheme.neonMagenta))
        .disabled(value.isEmpty)
    }

    private func openURL(_ raw: String) {
        guard !raw.isEmpty else { return }
        var urlString = raw
        if !urlString.lowercased().hasPrefix("http://") && !urlString.lowercased().hasPrefix("https://") {
            urlString = "https://" + urlString
        }
        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }
}
