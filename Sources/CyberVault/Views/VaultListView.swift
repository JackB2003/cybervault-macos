import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct VaultListView: View {
    @EnvironmentObject var store: VaultStore
    @State private var searchText = ""
    @State private var selection: UUID?
    @State private var isPresentingNewEntry = false

    @State private var pendingBackupImportData: Data?
    @State private var isPresentingBackupPassword = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var isPresentingAlert = false

    private var filteredEntries: [PasswordEntry] {
        let sorted = store.entries.sorted { $0.name.lowercased() < $1.name.lowercased() }
        guard !searchText.isEmpty else { return sorted }
        let q = searchText.lowercased()
        return sorted.filter {
            $0.name.lowercased().contains(q)
                || $0.url.lowercased().contains(q)
                || $0.username.lowercased().contains(q)
        }
    }

    private var selectedEntry: PasswordEntry? {
        store.entries.first { $0.id == selection }
    }

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            if let entry = selectedEntry {
                EntryDetailView(entryID: entry.id)
            } else {
                emptyState
            }
        }
        .background(CyberTheme.bgVoid)
        .sheet(isPresented: $isPresentingNewEntry) {
            EntryEditView(existingEntry: nil) { newEntry in
                store.addEntry(newEntry)
                selection = newEntry.id
            }
        }
        .sheet(isPresented: $isPresentingBackupPassword) {
            ImportBackupPasswordView { password in
                importEncryptedBackup(password: password)
            }
        }
        .alert(alertTitle, isPresented: $isPresentingAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack {
                Text("CYBERVAULT")
                    .font(CyberTheme.mono(14, weight: .bold))
                    .foregroundColor(CyberTheme.neonCyan)
                Spacer()

                Menu {
                    Button("Encrypted Backup (.cvvault)…") { importEncryptedBackupFlow() }
                    Button("CSV…") { importCSVFlow() }
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .foregroundColor(CyberTheme.neonYellow)
                .help("Import")

                Menu {
                    Button("Encrypted Backup (.cvvault)…") { exportEncryptedBackupFlow() }
                    Button("CSV (plaintext)…") { exportCSVFlow() }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .foregroundColor(CyberTheme.neonYellow)
                .help("Export")

                Button {
                    store.lock()
                } label: {
                    Image(systemName: "lock.fill")
                }
                .buttonStyle(NeonButtonStyle(color: CyberTheme.neonMagenta))
            }
            .padding(12)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(CyberTheme.textDim)
                TextField("SEARCH", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(CyberTheme.mono(12))
                    .foregroundColor(CyberTheme.textPrimary)
            }
            .padding(8)
            .background(CyberTheme.bgField)
            .neonGlow(CyberTheme.neonCyan.opacity(0.4), radius: 3, lineWidth: 1, cornerRadius: 4)
            .padding(.horizontal, 12)
            .padding(.bottom, 10)

            List(selection: $selection) {
                ForEach(filteredEntries) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.name.isEmpty ? "UNTITLED" : entry.name)
                            .font(CyberTheme.mono(13, weight: .semibold))
                            .foregroundColor(CyberTheme.textPrimary)
                        if !entry.username.isEmpty {
                            Text(entry.username)
                                .font(CyberTheme.mono(11))
                                .foregroundColor(CyberTheme.textDim)
                        }
                    }
                    .padding(.vertical, 4)
                    .tag(entry.id)
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .background(CyberTheme.bgVoid)

            Button {
                isPresentingNewEntry = true
            } label: {
                Label("NEW ENTRY", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(NeonButtonStyle(color: CyberTheme.neonCyan))
            .padding(12)
        }
        .background(CyberTheme.bgVoid)
        .navigationSplitViewColumnWidth(min: 220, ideal: 260)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 40))
                .foregroundColor(CyberTheme.neonCyan.opacity(0.5))
            Text("SELECT OR CREATE AN ENTRY")
                .font(CyberTheme.mono(12, weight: .semibold))
                .foregroundColor(CyberTheme.textDim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CyberTheme.bgVoid)
    }

    // MARK: - Export

    private func exportEncryptedBackupFlow() {
        let panel = NSSavePanel()
        panel.title = "Export Encrypted Backup"
        panel.nameFieldStringValue = "CyberVault-Backup.cvvault"
        if let type = UTType(filenameExtension: "cvvault") {
            panel.allowedContentTypes = [type]
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            let data = try store.exportEncryptedBackupData()
            try data.write(to: url, options: .atomic)
            showAlert("Export Complete", "Encrypted backup saved to \(url.lastPathComponent).")
        } catch {
            showAlert("Export Failed", error.localizedDescription)
        }
    }

    private func exportCSVFlow() {
        let warning = NSAlert()
        warning.messageText = "Export Passwords as Plain Text?"
        warning.informativeText = "The CSV file will contain every password in plain, unencrypted text. Anyone with access to that file can read your credentials. Store it somewhere safe and delete it once you're done."
        warning.alertStyle = .warning
        warning.addButton(withTitle: "Export Anyway")
        warning.addButton(withTitle: "Cancel")
        guard warning.runModal() == .alertFirstButtonReturn else { return }

        let panel = NSSavePanel()
        panel.title = "Export CSV"
        panel.nameFieldStringValue = "CyberVault-Export.csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            try VaultStore.writePrivately(store.exportCSVData(), to: url)
            showAlert("Export Complete", "CSV saved to \(url.lastPathComponent).")
        } catch {
            showAlert("Export Failed", error.localizedDescription)
        }
    }

    // MARK: - Import

    private func importEncryptedBackupFlow() {
        let panel = NSOpenPanel()
        panel.title = "Import Encrypted Backup"
        if let type = UTType(filenameExtension: "cvvault") {
            panel.allowedContentTypes = [type]
        }
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        guard let data = try? Data(contentsOf: url) else {
            showAlert("Import Failed", "Couldn't read that file.")
            return
        }
        pendingBackupImportData = data
        isPresentingBackupPassword = true
    }

    private func importEncryptedBackup(password: String) {
        guard let data = pendingBackupImportData else { return }
        pendingBackupImportData = nil
        do {
            let count = try store.importEncryptedBackup(data: data, password: password)
            showAlert("Import Complete", "Imported \(count) \(count == 1 ? "entry" : "entries").")
        } catch {
            showAlert("Import Failed", error.localizedDescription)
        }
    }

    private func importCSVFlow() {
        let panel = NSOpenPanel()
        panel.title = "Import CSV"
        panel.allowedContentTypes = [.commaSeparatedText, .plainText]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        guard let data = try? Data(contentsOf: url) else {
            showAlert("Import Failed", "Couldn't read that file.")
            return
        }
        do {
            let count = try store.importCSVData(data)
            showAlert("Import Complete", "Imported \(count) \(count == 1 ? "entry" : "entries").")
        } catch {
            showAlert("Import Failed", error.localizedDescription)
        }
    }

    private func showAlert(_ title: String, _ message: String) {
        alertTitle = title
        alertMessage = message
        isPresentingAlert = true
    }
}
