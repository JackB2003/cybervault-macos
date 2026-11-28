import Foundation

struct Vault: Codable, Equatable {
    var entries: [PasswordEntry]

    init(entries: [PasswordEntry] = []) {
        self.entries = entries
    }
}
