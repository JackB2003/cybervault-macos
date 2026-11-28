import Foundation
import CryptoKit
import Combine

enum LockState: Equatable {
    case needsSetup
    case locked
    case unlocked
}

private struct VaultFile: Codable {
    var salt: Data
    var sealed: Data
}

enum VaultTransferError: Error, LocalizedError, Equatable {
    case invalidBackupFile
    case incorrectBackupPassword
    case invalidCSV

    var errorDescription: String? {
        switch self {
        case .invalidBackupFile:
            return "That file isn't a valid CyberVault backup."
        case .incorrectBackupPassword:
            return "Incorrect password for this backup."
        case .invalidCSV:
            return "That file isn't a valid CSV export, or has no recognizable columns."
        }
    }
}

@MainActor
final class VaultStore: ObservableObject {
    @Published private(set) var lockState: LockState
    @Published var entries: [PasswordEntry] = []
    @Published var unlockErrorMessage: String?

    static let idleTimeout: TimeInterval = 5 * 60
    private static let idleCheckInterval: TimeInterval = 15

    private var key: SymmetricKey?
    private var salt: Data?
    private var lastActivity: Date = Date()
    private var idleTimer: Timer?

    private let vaultURL: URL

    init() {
        let supportDir = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CyberVault", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: supportDir,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        self.vaultURL = supportDir.appendingPathComponent("vault.dat")
        self.lockState = FileManager.default.fileExists(atPath: vaultURL.path) ? .locked : .needsSetup

        startIdleTimer()
    }

    // MARK: - Setup / Unlock / Lock

    func createVault(password: String) throws {
        let salt = VaultCrypto.generateSalt()
        let key = try VaultCrypto.deriveKey(password: password, salt: salt)
        self.salt = salt
        self.key = key
        self.entries = []
        try persist()
        lockState = .unlocked
        noteActivity()
    }

    func unlock(password: String) {
        unlockErrorMessage = nil
        do {
            let data = try Data(contentsOf: vaultURL)
            let file = try JSONDecoder().decode(VaultFile.self, from: data)
            let key = try VaultCrypto.deriveKey(password: password, salt: file.salt)
            let plaintext = try VaultCrypto.decrypt(file.sealed, key: key)
            let vault = try JSONDecoder().decode(Vault.self, from: plaintext)

            self.salt = file.salt
            self.key = key
            self.entries = vault.entries
            lockState = .unlocked
            noteActivity()
        } catch {
            unlockErrorMessage = "Incorrect master password."
        }
    }

    func lock() {
        key = nil
        entries = []
        unlockErrorMessage = nil
        lockState = .locked
    }

    func noteActivity() {
        lastActivity = Date()
    }

    // MARK: - Entry mutation

    func addEntry(_ entry: PasswordEntry) {
        entries.append(entry)
        try? persist()
        noteActivity()
    }

    func updateEntry(_ entry: PasswordEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        var updated = entry
        updated.updatedAt = Date()
        entries[index] = updated
        try? persist()
        noteActivity()
    }

    func deleteEntry(_ entry: PasswordEntry) {
        entries.removeAll { $0.id == entry.id }
        try? persist()
        noteActivity()
    }

    // MARK: - Export

    /// The vault file on disk is already encrypted with the current session's key and salt,
    /// so exporting it is just handing back its bytes.
    func exportEncryptedBackupData() throws -> Data {
        try Data(contentsOf: vaultURL)
    }

    func exportCSVData() -> Data {
        var lines = ["name,url,username,password,notes"]
        for entry in entries.sorted(by: { $0.name.lowercased() < $1.name.lowercased() }) {
            let fields = [entry.name, entry.url, entry.username, entry.password, entry.notes]
            lines.append(fields.map(CSVParser.field).joined(separator: ","))
        }
        return lines.joined(separator: "\r\n").data(using: .utf8) ?? Data()
    }

    // MARK: - Import

    @discardableResult
    func importEncryptedBackup(data: Data, password: String) throws -> Int {
        guard let file = try? JSONDecoder().decode(VaultFile.self, from: data) else {
            throw VaultTransferError.invalidBackupFile
        }
        guard let key = try? VaultCrypto.deriveKey(password: password, salt: file.salt),
              let plaintext = try? VaultCrypto.decrypt(file.sealed, key: key),
              let vault = try? JSONDecoder().decode(Vault.self, from: plaintext)
        else {
            throw VaultTransferError.incorrectBackupPassword
        }

        let imported = vault.entries.map { entry -> PasswordEntry in
            var copy = entry
            copy.id = UUID()
            return copy
        }
        entries.append(contentsOf: imported)
        try persist()
        noteActivity()
        return imported.count
    }

    @discardableResult
    func importCSVData(_ data: Data) throws -> Int {
        guard let text = String(data: data, encoding: .utf8) else {
            throw VaultTransferError.invalidCSV
        }
        let rows = CSVParser.parse(text)
        guard let header = rows.first else {
            throw VaultTransferError.invalidCSV
        }
        let columns = header.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }

        func columnIndex(for aliases: [String]) -> Int? {
            columns.firstIndex { aliases.contains($0) }
        }

        let nameIdx = columnIndex(for: ["name", "title"])
        let urlIdx = columnIndex(for: ["url", "website", "login_uri", "uri"])
        let usernameIdx = columnIndex(for: ["username", "login_username", "email"])
        let passwordIdx = columnIndex(for: ["password", "login_password"])
        let notesIdx = columnIndex(for: ["notes", "note", "extra"])

        guard nameIdx != nil || usernameIdx != nil || passwordIdx != nil else {
            throw VaultTransferError.invalidCSV
        }

        func field(_ row: [String], _ index: Int?) -> String {
            guard let index, index < row.count else { return "" }
            return row[index]
        }

        let imported = rows.dropFirst()
            .filter { !$0.allSatisfy(\.isEmpty) }
            .map { row in
                PasswordEntry(
                    name: field(row, nameIdx),
                    url: field(row, urlIdx),
                    username: field(row, usernameIdx),
                    password: field(row, passwordIdx),
                    notes: field(row, notesIdx)
                )
            }
        guard !imported.isEmpty else {
            throw VaultTransferError.invalidCSV
        }

        entries.append(contentsOf: imported)
        try persist()
        noteActivity()
        return imported.count
    }

    // MARK: - Persistence

    private func persist() throws {
        guard let key, let salt else { return }
        let vault = Vault(entries: entries)
        let plaintext = try JSONEncoder().encode(vault)
        let sealed = try VaultCrypto.encrypt(plaintext, key: key)
        let file = VaultFile(salt: salt, sealed: sealed)
        let data = try JSONEncoder().encode(file)
        try data.write(to: vaultURL, options: .atomic)
        // Readable by the current user only, even on a shared Mac.
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: vaultURL.path)
    }

    /// Writes `data` to `url` so that only the current user can read it, from the moment it exists.
    /// Used for the plain-text CSV export.
    static func writePrivately(_ data: Data, to url: URL) throws {
        let created = FileManager.default.createFile(
            atPath: url.path,
            contents: data,
            attributes: [.posixPermissions: 0o600]
        )
        if !created { throw CocoaError(.fileWriteUnknown) }
    }

    // MARK: - Idle auto-lock

    private func startIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: Self.idleCheckInterval, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.checkIdle()
            }
        }
    }

    private func checkIdle() {
        guard lockState == .unlocked else { return }
        if Date().timeIntervalSince(lastActivity) >= Self.idleTimeout {
            lock()
        }
    }
}
