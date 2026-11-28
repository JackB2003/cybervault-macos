import Foundation
import CryptoKit
import CommonCrypto
import Security

enum VaultCryptoError: Error, Equatable {
    case keyDerivationFailed
    case decryptionFailed
}

enum VaultCrypto {
    static let saltLength = 16
    static let keyLength = 32
    static let pbkdf2Iterations = 600_000

    static func generateSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: saltLength)
        let status = SecRandomCopyBytes(kSecRandomDefault, saltLength, &bytes)
        precondition(status == errSecSuccess, "Failed to generate secure random salt")
        return Data(bytes)
    }

    static func deriveKey(password: String, salt: Data, iterations: Int = pbkdf2Iterations) throws -> SymmetricKey {
        var derivedKeyData = Data(repeating: 0, count: keyLength)
        let passwordBytes = Array(password.utf8)

        let status = derivedKeyData.withUnsafeMutableBytes { derivedKeyBytes -> Int32 in
            salt.withUnsafeBytes { saltBytes -> Int32 in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2),
                    passwordBytes,
                    passwordBytes.count,
                    saltBytes.bindMemory(to: UInt8.self).baseAddress,
                    saltBytes.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                    UInt32(iterations),
                    derivedKeyBytes.bindMemory(to: UInt8.self).baseAddress,
                    keyLength
                )
            }
        }

        guard status == kCCSuccess else {
            throw VaultCryptoError.keyDerivationFailed
        }

        return SymmetricKey(data: derivedKeyData)
    }

    static func encrypt(_ plaintext: Data, key: SymmetricKey) throws -> Data {
        let sealedBox = try AES.GCM.seal(plaintext, using: key)
        guard let combined = sealedBox.combined else {
            throw VaultCryptoError.decryptionFailed
        }
        return combined
    }

    static func decrypt(_ combined: Data, key: SymmetricKey) throws -> Data {
        do {
            let sealedBox = try AES.GCM.SealedBox(combined: combined)
            return try AES.GCM.open(sealedBox, using: key)
        } catch {
            throw VaultCryptoError.decryptionFailed
        }
    }
}
